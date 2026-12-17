local ADDON, ns = ...
local UI = ns.UI

local frame, driver
local iconTex, holder, cooldown, keyText, nameText
local pips = {}
local acc = 0

local ICON = 56
local PIP = 8
local PIP_GAP = 4
local NAME_H = 14
local NAME_GAP = 4

-- ---------------------------------------------------------------------------
-- Tecla asignada: busca el hechizo en las barras de accion visibles
-- ---------------------------------------------------------------------------
local BAR_PREFIXES = {
    "ActionButton", "MultiBarBottomLeftButton", "MultiBarBottomRightButton",
    "MultiBarRightButton", "MultiBarLeftButton", "MultiBar5Button",
    "MultiBar6Button", "MultiBar7Button",
}
local keyCache, keyCacheTime = {}, 0

local function ButtonMatches(b, name)
    local action = b.action
    if not action or not HasAction(action) then return false end
    local t, id = GetActionInfo(action)
    if t == "macro" and GetMacroSpell and id then
        id = GetMacroSpell(id)
        t = id and "spell" or t
    end
    if t == "spell" and id then
        local info = ns.SpellInfo(id)
        return info and info.name == name
    end
    return false
end

function ns.GetKeybind(entry)
    if not entry or not entry.name then return "" end
    local now = GetTime()
    if now - keyCacheTime > 1 then
        wipe(keyCache)
        keyCacheTime = now
    end
    if keyCache[entry.name] ~= nil then return keyCache[entry.name] end
    local found = ""
    for _, prefix in ipairs(BAR_PREFIXES) do
        for i = 1, 12 do
            local b = _G[prefix .. i]
            if b and b:IsVisible() then
                local ok, match = pcall(ButtonMatches, b, entry.name)
                if ok and match and b.HotKey then
                    local hk = b.HotKey:GetText()
                    if hk and hk ~= "" and hk ~= (RANGE_INDICATOR or "•") then
                        found = hk
                        break
                    end
                end
            end
        end
        if found ~= "" then break end
    end
    keyCache[entry.name] = found
    return found
end

-- ---------------------------------------------------------------------------
-- Construccion: solo el icono y los puntos de combo debajo, sin fondo
-- ---------------------------------------------------------------------------
local function Build()
    frame = CreateFrame("Frame", "PvPCompassFrame", UIParent)
    frame:SetSize(ICON, ICON + NAME_GAP + NAME_H + NAME_GAP + PIP)
    frame:SetFrameStrata("MEDIUM")
    UI.MakeMovable(frame, "iconPos")

    holder = CreateFrame("Frame", nil, frame)
    holder:SetSize(ICON, ICON)
    holder:SetPoint("TOP", frame, "TOP", 0, 0)
    UI.SkinPanel(holder, { 0, 0, 0, 0 }, UI.border)   -- sin fondo: solo el borde de estado
    iconTex = holder:CreateTexture(nil, "ARTWORK")
    iconTex:SetPoint("TOPLEFT", 1, -1)
    iconTex:SetPoint("BOTTOMRIGHT", -1, 1)
    iconTex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    cooldown = CreateFrame("Cooldown", nil, holder, "CooldownFrameTemplate")
    cooldown:SetAllPoints(iconTex)
    if cooldown.SetDrawEdge then cooldown:SetDrawEdge(false) end
    if cooldown.SetHideCountdownNumbers then cooldown:SetHideCountdownNumbers(true) end
    keyText = holder:CreateFontString(nil, "OVERLAY")
    keyText:SetFont(UI.font, 11, "OUTLINE")
    keyText:SetPoint("TOPRIGHT", -3, -3)

    -- Nombre de la habilidad justo bajo el icono (sin fondo, con contorno para leerse)
    nameText = holder:CreateFontString(nil, "OVERLAY")
    nameText:SetFont(UI.font, 12, "OUTLINE")
    nameText:SetPoint("TOP", holder, "BOTTOM", 0, -NAME_GAP)
    nameText:SetWidth(170)
    nameText:SetJustifyH("CENTER")

    -- Puntos de combo centrados bajo el nombre
    for i = 1, 5 do
        local p = CreateFrame("Frame", nil, frame)
        p:SetSize(PIP, PIP)
        p:SetPoint("TOPLEFT", holder, "BOTTOMLEFT", (i - 1) * (PIP + PIP_GAP), -(NAME_GAP + NAME_H + NAME_GAP))
        UI.SkinPanel(p, { 0.25, 0.27, 0.32, 0.75 }, { 0, 0, 0, 1 })
        pips[i] = p
    end

    UI.ApplyPos(frame, "iconPos")
end

local function SetPips(n, show)
    for i = 1, 5 do
        local c = pips[i]
        if show then
            c:Show()
            if i <= n then
                c.bgTex:SetColorTexture(UI.accent[1], UI.accent[2], UI.accent[3], 1)
            else
                c.bgTex:SetColorTexture(0.25, 0.27, 0.32, 0.75)
            end
        else
            c:Hide()
        end
    end
end

-- ---------------------------------------------------------------------------
-- Pintado
-- ---------------------------------------------------------------------------
local function ShowPlaceholder()
    local cls = ns.ActiveClass and ns.ActiveClass()
    iconTex:SetTexture((cls and cls.icon) or "Interface\\Icons\\Ability_Druid_CatForm")
    iconTex:SetDesaturated(false)
    keyText:SetText("")
    nameText:SetText("")
    cooldown:Clear()
    SetPips(0, cls and cls.usesCombo)
    holder:SetBorderColor(UI.border[1], UI.border[2], UI.border[3], 1)
    frame:SetAlpha(0.55 * ns.db.alpha)
    frame:Show()
end

local function Render()
    local db = ns.db
    if not db.showIcon or not ns.supportedClass then
        frame:Hide()
        return
    end
    frame:SetScale(db.scale)

    local res = ns.Compute()
    local top = res and res.queue[1]
    if not top then
        -- Sin sugerencia: si esta desbloqueado se muestra el icono tenue para poder moverlo
        if db.locked then frame:Hide() else ShowPlaceholder() end
        return
    end

    local s = res.state
    frame:Show()
    frame:SetAlpha(db.alpha)

    local e = top.entry
    iconTex:SetTexture(e.icon)
    iconTex:SetDesaturated(not top.usable)
    keyText:SetText(db.showKeybind and ns.GetKeybind(e) or "")
    nameText:SetText(e.name or "")
    if top.usable then nameText:SetTextColor(1, 1, 1) else nameText:SetTextColor(0.6, 0.62, 0.68) end

    if top.dur and top.dur > 0 and top.start and top.start > 0 then
        cooldown:SetCooldown(top.start, top.dur)
    else
        cooldown:Clear()
    end

    -- Borde del icono segun estado
    if s.stealth then
        holder:SetBorderColor(0.62, 0.45, 0.95, 1)
    elseif top.usable then
        holder:SetBorderColor(UI.accent[1], UI.accent[2], UI.accent[3], 1)
    else
        holder:SetBorderColor(0.45, 0.45, 0.5, 1)
    end

    SetPips(s.cp or 0, res.cls and res.cls.usesCombo)
end

function ns.ApplyPositions()
    if frame then UI.ApplyPos(frame, "iconPos") end
    if ns.ApplyEnemyPosition then ns.ApplyEnemyPosition() end
end

ns.OnInit(function()
    Build()
    -- El conductor va aparte para seguir actualizando aunque el panel este oculto
    driver = CreateFrame("Frame")
    driver:SetScript("OnUpdate", function(_, elapsed)
        acc = acc + elapsed
        if acc < 0.08 then return end
        acc = 0
        local ok, err = pcall(Render)
        if not ok then
            driver:SetScript("OnUpdate", nil) -- evita inundar de errores
            geterrorhandler()(err)
        end
    end)
end)

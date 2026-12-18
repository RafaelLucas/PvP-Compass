local ADDON, ns = ...
local UI = ns.UI

local panel, title, hint, alertFrame, alertText, alertSub
local rows = {}
local MAX_ROWS = 8
local ROW_H = 18
local WIDTH = 306
local NAME_MAX = 132   -- ancho maximo del nombre; si no cabe se corta con "..."
local acc = 0
local lastNewAlert, lastTargetAlert, lastPotionAlert = 0, 0, 0
local lowHealthWarned = false
local prevNames, prevTargeting = {}, {}
local alertToken = 0
local alertActive = false

local CLASS_TEX = "Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES"

local function ClassColor(class)
    local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if c then
        if UI.lightBg then return c.r * 0.55, c.g * 0.55, c.b * 0.55 end
        return c.r, c.g, c.b
    end
    if UI.lightBg then return 0.20, 0.12, 0.05 end
    return 0.8, 0.8, 0.8
end

local function Hex(r, g, b)
    return string.format("|cff%02x%02x%02x", math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5))
end

local function SafeString(fn, unit)
    local ok, v = pcall(fn, unit)
    if ok and type(v) == "string" and not ns.isSecret(v) and v ~= "" then return v end
    return nil
end

local function LevelText(lv)
    if lv and lv > 0 then return tostring(lv) end
    return "??"
end

local function ClassName(e)
    return e.className or (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[e.class]) or nil
end

local function DisplayName(e)
    if e.name then return e.name end
    return ClassName(e) or ns.T("Enemigo")
end

-- Icono de clase dentro del texto (hoja de iconos de creacion de personaje, 256x256)
local function ClassIcon(class, size)
    local c = CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class]
    if not c then return "" end
    return string.format("|T%s:%d:%d:0:0:256:256:%d:%d:%d:%d|t ", CLASS_TEX, size, size,
        math.floor(c[1] * 256 + 0.5), math.floor(c[2] * 256 + 0.5),
        math.floor(c[3] * 256 + 0.5), math.floor(c[4] * 256 + 0.5))
end

-- Nivel con el color de dificultad del juego (rojo si te supera, gris si es muy bajo)
local function LevelHex(lv)
    if not lv or lv <= 0 then return "|cffaaaaaa" end
    if GetQuestDifficultyColor then
        local ok, c = pcall(GetQuestDifficultyColor, lv)
        if ok and type(c) == "table" and c.r then return Hex(c.r, c.g, c.b) end
    end
    local okM, mine = pcall(UnitLevel, "player")
    mine = okM and ns.num(mine) or lv
    if lv > mine then return "|cffff4b3a" end
    if lv >= mine - 2 then return "|cffffd100" end
    return "|cff40c040"
end

-- Segunda linea del aviso: "Cazador · Nv 34 · <Hermandad>"
local function Details(e, withName)
    local parts = {}
    if withName then
        local r, g, b = ClassColor(e.class)
        parts[#parts + 1] = ClassIcon(e.class, 20) .. Hex(r, g, b) .. DisplayName(e) .. "|r"
    end
    local cls = ClassName(e)
    if cls and cls ~= DisplayName(e) then parts[#parts + 1] = cls end
    parts[#parts + 1] = LevelHex(e.level) .. ns.T("Nv") .. " " .. LevelText(e.level) .. "|r"
    if e.guild then parts[#parts + 1] = "<" .. e.guild .. ">" end
    return table.concat(parts, " · ")
end

local function UpdateAlertMover()
    if not alertFrame or not ns.db then return end
    local unlocked = not ns.db.locked
    alertFrame:EnableMouse(unlocked)
    if alertActive then
        alertFrame:SetBgColor(0, 0, 0, 0)
        alertFrame:SetBorderColor(0, 0, 0, 0)
        return
    end
    if unlocked and ns.db.showEnemies then
        alertText:SetText(ns.T("Avisos de enemigos (arrastrar)"))
        alertSub:SetText("")
        alertText:SetTextColor(UI.accent[1], UI.accent[2], UI.accent[3])
        alertFrame:SetBgColor(UI.enemyBg[1], UI.enemyBg[2], UI.enemyBg[3], 0.85)
        alertFrame:SetBorderColor(UI.accent[1], UI.accent[2], UI.accent[3], 0.9)
        alertFrame:Show()
    else
        alertFrame:Hide()
    end
end
ns.UpdateAlertMover = UpdateAlertMover

-- sub: segunda linea opcional, mas pequena (clase, nivel, hermandad)
function ns.Alert(text, r, g, b, sub)
    if not alertFrame then return end
    alertToken = alertToken + 1
    local token = alertToken
    alertActive = true
    alertText:SetText(text)
    alertText:SetTextColor(r or 1, g or 0.35, b or 0.35)
    alertSub:SetText(sub or "")
    alertFrame:SetBgColor(0, 0, 0, 0)
    alertFrame:SetBorderColor(0, 0, 0, 0)
    alertFrame:EnableMouse(not (ns.db and ns.db.locked))
    alertFrame:SetAlpha(1)
    alertFrame:Show()
    C_Timer.After(2.8, function()
        if token == alertToken then
            alertActive = false
            UpdateAlertMover()
        end
    end)
end

local function PlayAlertSound()
    if ns.db.enemySound then
        PlaySound((SOUNDKIT and SOUNDKIT.RAID_WARNING) or 8959)
    end
end

-- ---------------------------------------------------------------------------
-- Marcar con calavera al hacer clic en un enemigo de la lista
-- ---------------------------------------------------------------------------
local SKULL = 8

-- Las placas se reciclan, asi que se vuelve a buscar al jugador por nombre
local function ResolveUnit(unit, name)
    if not name then return unit end
    if UnitExists(unit) and ns.UnitFullName(unit) == name then return unit end
    for i = 1, 40 do
        local u = "nameplate" .. i
        if UnitExists(u) and ns.UnitFullName(u) == name then return u end
    end
    return nil
end

local function GroupInfo()
    local inGroup = IsInGroup and IsInGroup()
    local inRaid = IsInRaid and IsInRaid()
    local lead = UnitIsGroupLeader and UnitIsGroupLeader("player")
    local assist = UnitIsGroupAssistant and UnitIsGroupAssistant("player")
    return inGroup and true or false, inRaid and true or false, lead and true or false, assist and true or false
end

-- Pone (o quita) la calavera y comprueba despues si el juego la ha aplicado de verdad
local function ApplyMark(unit, verbose, name)
    local L = ns.L
    local inGroup, inRaid, lead, assist = GroupInfo()
    if inRaid and not lead and not assist then
        ns.Print(ns.T("Para marcar en banda necesitas ser líder o ayudante."))
        return
    end
    local okI, current = pcall(GetRaidTargetIndex, unit)
    current = okI and ns.num(current) or nil
    local wanted = (current == SKULL) and 0 or SKULL
    local ok, err = pcall(SetRaidTarget, unit, wanted)
    if verbose then
        ns.Print(L("Marcando ", "Marking ") .. unit .. ": " ..
            L("en grupo", "in group") .. "=" .. tostring(inGroup) .. ", " ..
            L("en banda", "in raid") .. "=" .. tostring(inRaid) .. ", " ..
            L("líder", "leader") .. "=" .. tostring(lead) .. ", " ..
            L("ayudante", "assistant") .. "=" .. tostring(assist) .. ", " ..
            L("marca actual", "current mark") .. "=" .. tostring(current) .. ", " ..
            L("pedida", "requested") .. "=" .. wanted .. ", " ..
            (ok and L("llamada sin error", "call succeeded") or (L("llamada con error: ", "call failed: ") .. tostring(err))))
    end
    C_Timer.After(0.4, function()
        -- La placa puede haberse reciclado para otro jugador: se vuelve a buscar por nombre
        local check = ResolveUnit(unit, name)
        if not check or not UnitExists(check) then return end
        local ok2, now = pcall(GetRaidTargetIndex, check)
        now = ok2 and ns.num(now) or nil
        local applied = (wanted == 0 and not now) or (now == wanted)
        if not ok then
            ns.Print(ns.T("No se pudo marcar: ") .. tostring(err))
        elseif not applied then
            ns.Print(inGroup and ns.T("El juego no ha aplicado la marca.")
                or ns.T("El juego no ha aplicado la marca (no estás en grupo: puede que Forever solo permita marcar en grupo)."))
        elseif verbose then
            ns.Print(ns.T("Marca aplicada correctamente."))
        end
    end)
end

function ns.MarkEnemy(unit, name)
    unit = unit and ResolveUnit(unit, name)
    if not unit then return end
    ApplyMark(unit, false, name)
end

-- /pvpc marcar: prueba el marcado directamente sobre tu objetivo actual
function ns.MarkTest()
    if not UnitExists("target") then
        ns.Print(ns.T("Selecciona un enemigo y vuelve a escribir /pvpc marcar."))
        return
    end
    ApplyMark("target", true)
end

-- ---------------------------------------------------------------------------
-- Deteccion por placas de nombre (solo jugadores enemigos vivos)
-- ---------------------------------------------------------------------------
local function Scan()
    local list = {}
    for i = 1, 40 do
        local unit = "nameplate" .. i
        if UnitExists(unit) then
            local ok, isEnemy = pcall(function()
                return UnitCanAttack("player", unit) and UnitIsPlayer(unit) and not UnitIsDeadOrGhost(unit)
            end)
            if ok and not ns.isSecret(isEnemy) and isEnemy then
                local okC, className, class = pcall(UnitClass, unit)
                if not okC or ns.isSecret(class) then className, class = nil, nil end
                if ns.isSecret(className) then className = nil end
                local okL, lv = pcall(UnitLevel, unit)
                lv = okL and ns.num(lv) or nil
                local okT, t = pcall(UnitIsUnit, unit .. "target", "player")
                local targeting = okT and not ns.isSecret(t) and (t == true or t == 1)
                list[#list + 1] = {
                    unit = unit,
                    class = class or "UNKNOWN",
                    className = className,
                    name = ns.UnitFullName(unit),
                    guild = SafeString(GetGuildInfo, unit),
                    level = lv,
                    targeting = targeting and true or false,
                }
            end
        end
    end
    table.sort(list, function(a, b)
        if a.targeting ~= b.targeting then return a.targeting end
        return (a.level or 0) > (b.level or 0)
    end)
    return list
end

-- ---------------------------------------------------------------------------
-- Construccion
-- ---------------------------------------------------------------------------
local function Build()
    panel = CreateFrame("Frame", "PvPCompassEnemies", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    panel:SetSize(WIDTH, 30)
    panel:SetFrameStrata("MEDIUM")
    UI.SkinPanel(panel, UI.enemyBg, UI.border)
    UI.MakeMovable(panel, "enemyPos")

    title = UI.Text(panel, 11, UI.muted)
    title:SetPoint("TOPLEFT", 8, -6)
    UI.OnTheme(function()
        panel:SetBgColor(UI.enemyBg[1], UI.enemyBg[2], UI.enemyBg[3], UI.enemyBg[4] or 1)
        panel:SetBorderColor(UI.border[1], UI.border[2], UI.border[3], 1)
        title:SetTextColor(UI.muted[1], UI.muted[2], UI.muted[3])
    end)

    hint = UI.Text(panel, 10, { 0.95, 0.7, 0.3 })
    hint:SetPoint("TOPLEFT", 8, -22)
    hint:SetText(ns.T("Activa las placas enemigas (tecla V)"))
    hint:Hide()

    for i = 1, MAX_ROWS do
        local r = CreateFrame("Button", nil, panel)
        r:SetSize(WIDTH - 12, ROW_H)
        r:SetPoint("TOPLEFT", panel, "TOPLEFT", 6, -22 - (i - 1) * ROW_H)
        r.hl = r:CreateTexture(nil, "BACKGROUND")
        r.hl:SetAllPoints()
        r.hl:SetColorTexture(0.85, 0.1, 0.1, 0.35)
        r.hl:Hide()
        -- rol (tanque, sanador o DPS) delante del icono de clase; su hueco se mantiene aunque no se muestre
        r.role = r:CreateTexture(nil, "ARTWORK")
        r.role:SetSize(14, 14)
        r.role:SetPoint("LEFT", 3, 0)
        r.role:SetTexture(ns.ROLE_TEXTURE or "Interface\\LFGFrame\\UI-LFG-ICON-ROLES")
        r.role:Hide()
        r.icon = r:CreateTexture(nil, "ARTWORK")
        r.icon:SetSize(14, 14)
        r.icon:SetPoint("LEFT", r.role, "RIGHT", 2, 0)
        r.icon:SetTexture(CLASS_TEX)
        -- nombre y nivel en una sola linea: el nombre se corta si es largo y el nivel va justo detras
        r.text = UI.Text(r, 12)
        r.text:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
        r.text:SetWidth(NAME_MAX)
        r.text:SetJustifyH("LEFT")
        if r.text.SetWordWrap then r.text:SetWordWrap(false) end
        if r.text.SetMaxLines then r.text:SetMaxLines(1) end
        r.level = UI.Text(r, 12)
        r.level:SetPoint("LEFT", r.text, "RIGHT", 4, 0)
        r.level:SetJustifyH("LEFT")
        if r.level.SetWordWrap then r.level:SetWordWrap(false) end
        r.tag = UI.Text(r, 10, { 1, 0.35, 0.35 })
        r.tag:SetPoint("RIGHT", -4, 0)
        r.tag:SetText(ns.T("¡TE TARGETEA!"))
        r.tag:Hide()
        r.mark = r:CreateTexture(nil, "OVERLAY")
        r.mark:SetSize(14, 14)
        r.mark:SetPoint("LEFT", r.level, "RIGHT", 4, 0)
        r.mark:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
        r.mark:Hide()
        local hover = r:CreateTexture(nil, "HIGHLIGHT")
        hover:SetAllPoints()
        hover:SetColorTexture(1, 1, 1, 0.08)

        r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        r:RegisterForDrag("LeftButton")
        r:SetScript("OnDragStart", function()
            if not ns.db.locked then panel:StartMoving() end
        end)
        r:SetScript("OnDragStop", function()
            panel:StopMovingOrSizing()
            local p, _, rp, x, y = panel:GetPoint()
            ns.db.enemyPos = { p, rp, x, y }
        end)
        r:SetScript("OnClick", function(self, button)
            if button == "RightButton" then
                if ns.ToggleOptions then ns.ToggleOptions() end
            else
                ns.MarkEnemy(self.unit, self.enemyName)
            end
        end)
        r:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(ns.T("Clic: marcar con calavera"), 1, 1, 1)
            GameTooltip:AddLine(ns.T("Otro clic para quitar la marca"), 0.6, 0.65, 0.72)
            GameTooltip:Show()
        end)
        r:SetScript("OnLeave", function() GameTooltip:Hide() end)

        r:Hide()
        rows[i] = r
    end

    alertFrame = CreateFrame("Frame", "PvPCompassAlert", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    alertFrame:SetSize(560, 64)
    alertFrame:SetFrameStrata("HIGH")
    UI.SkinPanel(alertFrame, { 0, 0, 0, 0 }, { 0, 0, 0, 0 }, nil, 10)
    UI.MakeMovable(alertFrame, "alertPos")
    alertText = alertFrame:CreateFontString(nil, "OVERLAY")
    alertText:SetFont(UI.font, 26, "OUTLINE")
    alertText:SetPoint("TOP", 0, -6)
    alertSub = alertFrame:CreateFontString(nil, "OVERLAY")
    alertSub:SetFont(UI.font, 15, "OUTLINE")
    alertSub:SetPoint("TOP", alertText, "BOTTOM", 0, -4)
    alertSub:SetTextColor(0.95, 0.9, 0.78)
    alertFrame:Hide()

    UI.ApplyPos(panel, "enemyPos")
    UI.ApplyPos(alertFrame, "alertPos")
end

-- ---------------------------------------------------------------------------
-- Pintado y avisos
-- ---------------------------------------------------------------------------
local function CheckAlerts(list)
    local db = ns.db
    local now = GetTime()
    local curNames, curTargeting = {}, {}
    local newEntry, targetEntry
    for _, e in ipairs(list) do
        local key = e.name or e.unit
        curNames[key] = true
        if e.targeting then curTargeting[key] = true end
        if not prevNames[key] and not newEntry then newEntry = e end
        if e.targeting and not prevTargeting[key] and not targetEntry then targetEntry = e end
    end
    prevNames, prevTargeting = curNames, curTargeting

    -- El aviso de pocion tiene prioridad: mientras se ve, no lo tapan los de enemigos
    if lastPotionAlert > 0 and now - lastPotionAlert < 2.8 then return end

    if targetEntry and db.targetAlert and now - lastTargetAlert > 2 then
        lastTargetAlert = now
        -- "⚠ TE ESTÁ TARGETEANDO ⚠" y debajo quien: icono, nombre en color de clase, clase y nivel
        local warn = "|TInterface\\DialogFrame\\UI-Dialog-Icon-AlertNew:24:24|t"
        ns.Alert(warn .. " " .. ns.T("TE ESTÁ TARGETEANDO") .. " " .. warn, 1, 0.23, 0.18,
            Details(targetEntry, true))
        PlayAlertSound()
    elseif newEntry and db.nearbyAlert and now - lastNewAlert > 6 then
        lastNewAlert = now
        -- icono + nombre en color de clase + "cerca"; debajo clase, nivel y hermandad
        local r, g, b = ClassColor(newEntry.class)
        ns.Alert(ClassIcon(newEntry.class, 22) .. Hex(r, g, b) .. DisplayName(newEntry) .. "|r " ..
            ns.T("cerca"), 1, 0.6, 0.2, Details(newEntry, false))
        PlayAlertSound()
    end
end

-- Ultima comprobacion del aviso de pocion, para /pvpc debug
local potionState = { reason = "never" }
function ns.PotionState() return potionState end

-- Aviso de pocion: icono de pocion de vida a cada lado y, debajo, la vida si se puede leer
local POTION_ICON = "|TInterface\\Icons\\INV_Potion_51:32:32:0:0:64:64:5:59:5:59|t"
local function PotionAlert(pct)
    local sub
    if pct then
        sub = ns.L("Vida ", "Health ") .. "|cffff4b3a" .. math.floor(pct + 0.5) .. "%|r"
    end
    ns.Alert(POTION_ICON .. " " .. ns.T("¡Tómate la Poti!") .. " " .. POTION_ICON, 1, 0.25, 0.2, sub)
end

local function CheckHealthPotion()
    local db = ns.db
    potionState.time = GetTime()
    if not db or not db.potionAlert then
        lowHealthWarned = false
        potionState.reason = "off"
        return
    end
    if UnitIsDeadOrGhost and UnitIsDeadOrGhost("player") then
        lowHealthWarned = false
        potionState.reason = "dead"
        return
    end
    local okH, hp = pcall(UnitHealth, "player")
    local okM, maxHp = pcall(UnitHealthMax, "player")
    potionState.hpSecret = okH and ns.isSecret(hp) or false
    potionState.maxSecret = okM and ns.isSecret(maxHp) or false
    hp = okH and ns.num(hp) or nil
    maxHp = okM and ns.num(maxHp) or nil
    if not hp or not maxHp or maxHp <= 0 then
        potionState.reason = "unreadable"
        return
    end

    local pct = (hp / maxHp) * 100
    local threshold = db.potionThreshold or 35
    potionState.reason, potionState.pct = "ok", pct
    if pct <= threshold then
        local now = GetTime()
        if not lowHealthWarned or (now - lastPotionAlert >= 12) then
            lowHealthWarned = true
            lastPotionAlert = now
            PotionAlert(pct)
            PlayAlertSound()
        end
    elseif pct > threshold + 5 then
        lowHealthWarned = false
    end
end

local function Render()
    local db = ns.db
    UpdateAlertMover()
    CheckHealthPotion()
    if not db.showEnemies then
        panel:Hide()
        return
    end
    local list = Scan()
    local n = #list
    CheckAlerts(list)

    if n == 0 and db.locked then
        panel:Hide()
        return
    end
    panel:Show()

    local shown = math.min(n, MAX_ROWS)
    local anyTargeting = false
    for i = 1, MAX_ROWS do
        local row, e = rows[i], list[i]
        if i <= shown and e then
            local r, g, b = ClassColor(e.class)
            local coords = CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[e.class]
            if coords then row.icon:SetTexCoord(unpack(coords)) else row.icon:SetTexCoord(0, 1, 0, 1) end
            -- en la lista el icono va siempre nitido, sin transparencia (tambien si el rol es una suposicion)
            local role
            if db.showRoles and ns.RoleGet then role = ns.RoleGet(e.name, e.class) end
            if role and ns.RoleIconCoords then
                row.role:SetTexCoord(ns.RoleIconCoords(role))
                row.role:SetAlpha(1)
                row.role:Show()
            else
                row.role:Hide()
            end
            row.text:SetWidth(NAME_MAX)
            row.text:SetText(Hex(r, g, b) .. DisplayName(e) .. "|r")
            row.text:SetWidth(math.min(NAME_MAX, (row.text:GetStringWidth() or NAME_MAX) + 2))
            row.level:SetText("|cff" .. (UI.lightBg and "6b4a2b" or "bbbbbb") .. ns.T("Nv") .. " " .. LevelText(e.level) .. "|r")
            row.unit, row.enemyName = e.unit, e.name
            local okM, idx = pcall(GetRaidTargetIndex, e.unit)
            idx = okM and ns.num(idx) or nil
            if idx and idx >= 1 and idx <= 8 then
                local col, rw = (idx - 1) % 4, math.floor((idx - 1) / 4)
                row.mark:SetTexCoord(col * 0.25, col * 0.25 + 0.25, rw * 0.25, rw * 0.25 + 0.25)
                row.mark:Show()
            else
                row.mark:Hide()
            end
            if e.targeting then
                anyTargeting = true
                row.hl:Show()
                row.tag:Show()
            else
                row.hl:Hide()
                row.tag:Hide()
            end
            row:Show()
        else
            row:Hide()
        end
    end

    if n > 0 then
        title:SetText(ns.T("Enemigos cerca:") .. " |cffffffff" .. n .. "|r")
        if anyTargeting then
            panel:SetBorderColor(1, 0.25, 0.25, 1)
        else
            panel:SetBorderColor(0.75, 0.3, 0.3, 1)
        end
    else
        title:SetText(ns.T("Sin enemigos cerca"))
        panel:SetBorderColor(UI.border[1], UI.border[2], UI.border[3], 1)
    end

    local plates = GetCVar and GetCVar("nameplateShowEnemies")
    local showHint = (n == 0 and plates == "0")
    if showHint then hint:Show() else hint:Hide() end
    panel:SetSize(WIDTH, 24 + (showHint and 16 or 0) + shown * ROW_H + 6)
end

function ns.ApplyEnemyPosition()
    if panel then UI.ApplyPos(panel, "enemyPos") end
    if alertFrame then UI.ApplyPos(alertFrame, "alertPos") end
end

ns.OnInit(function()
    Build()
    local driver = CreateFrame("Frame")
    driver:SetScript("OnUpdate", function(_, elapsed)
        acc = acc + elapsed
        if acc < 0.4 then return end
        acc = 0
        local ok, err = pcall(Render)
        if not ok then
            driver:SetScript("OnUpdate", nil)
            ns.radarError = tostring(err)   -- visible en /pvpc debug
            geterrorhandler()(err)
        end
    end)
end)

-- /pvpc poti: muestra el aviso tal cual, para comprobar que se ve y donde
function ns.TestPotionAlert()
    local okH, hp = pcall(UnitHealth, "player")
    local okM, maxHp = pcall(UnitHealthMax, "player")
    hp = okH and ns.num(hp) or nil
    maxHp = okM and ns.num(maxHp) or nil
    PotionAlert((hp and maxHp and maxHp > 0) and (hp / maxHp * 100) or nil)
    PlayAlertSound()
end

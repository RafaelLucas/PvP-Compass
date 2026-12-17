local ADDON, ns = ...

-- Controles con el aspecto nativo de WoW: se dibujan con las texturas originales
-- de Blizzard en lugar de heredar plantillas XML, que cambian entre versiones
-- del cliente.
local B = {}
ns.Blizz = B

local BACKDROP = BackdropTemplateMixin and "BackdropTemplate" or nil

function B.Sound(key)
    local id = SOUNDKIT and SOUNDKIT[key]
    if id and PlaySound then pcall(PlaySound, id) end
end

-- Tooltip al estilo Blizzard: titulo en dorado y explicacion en blanco
function B.Tooltip(owner, title, text)
    if not title then return end
    owner:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(title, 1, 0.82, 0)
        if text then GameTooltip:AddLine(text, 1, 1, 1, true) end
        GameTooltip:Show()
    end)
    owner:HookScript("OnLeave", function() GameTooltip:Hide() end)
end

-- ---------------------------------------------------------------------------
-- Ventana de dialogo con borde de piedra y cartel con el titulo
-- ---------------------------------------------------------------------------
function B.Dialog(name, w, h, title)
    local f = CreateFrame("Frame", name, UIParent, BACKDROP)
    f:SetSize(w, h)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:SetToplevel(true)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:SetBackdrop({
        bgFile   = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 32, edgeSize = 32,
        insets = { left = 11, right = 12, top = 12, bottom = 11 },
    })

    local header = f:CreateTexture(nil, "ARTWORK")
    header:SetTexture("Interface\\DialogFrame\\UI-DialogBox-Header")
    header:SetPoint("TOP", 0, 12)
    local text = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    text:SetPoint("TOP", header, "TOP", 0, -14)
    text:SetText(title)
    header:SetSize(math.max(256, text:GetStringWidth() + 140), 64)

    local close = CreateFrame("Button", nil, f)
    close:SetSize(32, 32)
    close:SetPoint("TOPRIGHT", -4, -4)
    close:SetNormalTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Up")
    close:SetPushedTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Down")
    close:SetHighlightTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight", "ADD")
    close:SetScript("OnClick", function() f:Hide() end)

    f.header, f.titleText, f.closeButton = header, text, close
    return f
end

-- Caja con el borde fino de los tooltips (paneles interiores)
function B.Box(parent)
    local b = CreateFrame("Frame", nil, parent, BACKDROP)
    b:SetBackdrop({
        bgFile   = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 16,
        insets = { left = 4, right = 4, top = 4, bottom = 4 },
    })
    b:SetBackdropColor(0.04, 0.04, 0.06, 0.75)
    b:SetBackdropBorderColor(0.6, 0.6, 0.6, 1)
    return b
end

-- ---------------------------------------------------------------------------
-- Boton rojo (tres piezas para que los extremos no se deformen al estirarlo)
-- ---------------------------------------------------------------------------
local BTN = "Interface\\Buttons\\UI-Panel-Button-"

function B.Button(parent, text, w, h, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w, h or 22)

    local L = b:CreateTexture(nil, "BACKGROUND")
    L:SetPoint("TOPLEFT"); L:SetPoint("BOTTOMLEFT"); L:SetWidth(12)
    L:SetTexCoord(0, 0.09375, 0, 0.6875)
    local R = b:CreateTexture(nil, "BACKGROUND")
    R:SetPoint("TOPRIGHT"); R:SetPoint("BOTTOMRIGHT"); R:SetWidth(12)
    R:SetTexCoord(0.53125, 0.625, 0, 0.6875)
    local M = b:CreateTexture(nil, "BACKGROUND")
    M:SetPoint("TOPLEFT", L, "TOPRIGHT"); M:SetPoint("BOTTOMRIGHT", R, "BOTTOMLEFT")
    M:SetTexCoord(0.09375, 0.53125, 0, 0.6875)

    local function SetState(state)
        L:SetTexture(BTN .. state); M:SetTexture(BTN .. state); R:SetTexture(BTN .. state)
    end
    SetState("Up")

    b:SetHighlightTexture(BTN .. "Highlight", "ADD")
    b:GetHighlightTexture():SetTexCoord(0, 0.625, 0, 0.6875)
    b:SetNormalFontObject(GameFontNormal)
    b:SetHighlightFontObject(GameFontHighlight)
    b:SetDisabledFontObject(GameFontDisable)
    b:SetText(text)

    b:SetScript("OnMouseDown", function(self) if self:IsEnabled() then SetState("Down") end end)
    b:SetScript("OnMouseUp", function(self) if self:IsEnabled() then SetState("Up") end end)
    b:SetScript("OnShow", function() SetState("Up") end)
    b:SetScript("OnClick", function(self)
        B.Sound("IG_MAINMENU_OPTION")
        if onClick then onClick(self) end
    end)
    return b
end

-- ---------------------------------------------------------------------------
-- Casilla con la marca amarilla
-- ---------------------------------------------------------------------------
function B.Check(parent, text, tip, get, set, maxWidth)
    local c = CreateFrame("CheckButton", nil, parent)
    c:SetSize(26, 26)
    c:SetNormalTexture("Interface\\Buttons\\UI-CheckBox-Up")
    c:SetPushedTexture("Interface\\Buttons\\UI-CheckBox-Down")
    c:SetHighlightTexture("Interface\\Buttons\\UI-CheckBox-Highlight", "ADD")
    c:SetCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check")
    c:SetDisabledCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check-Disabled")

    local label = c:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    label:SetPoint("LEFT", c, "RIGHT", 2, 1)
    label:SetJustifyH("LEFT")
    label:SetText(text)
    if maxWidth then label:SetWidth(maxWidth) end
    c.label = label
    -- el texto tambien responde al clic
    c:SetHitRectInsets(0, -math.min(label:GetStringWidth() + 6, maxWidth or 400), 0, 0)

    function c:Refresh()
        self:SetChecked(get() and true or false)
    end
    c:SetScript("OnClick", function(self)
        local on = self:GetChecked() and true or false
        B.Sound(on and "IG_MAINMENU_OPTION_CHECKBOX_ON" or "IG_MAINMENU_OPTION_CHECKBOX_OFF")
        set(on)
    end)
    B.Tooltip(c, text, tip)
    c:Refresh()
    return c
end

-- ---------------------------------------------------------------------------
-- Deslizador plateado con titulo y valores minimo/maximo
-- ---------------------------------------------------------------------------
function B.Slider(parent, label, minV, maxV, step, get, set, fmt, width)
    local s = CreateFrame("Slider", nil, parent, BACKDROP)
    s:SetOrientation("HORIZONTAL")
    s:SetSize(width or 220, 17)
    s:SetHitRectInsets(0, 0, -10, -10)
    s:SetBackdrop({
        bgFile   = "Interface\\Buttons\\UI-SliderBar-Background",
        edgeFile = "Interface\\Buttons\\UI-SliderBar-Border",
        tile = true, tileSize = 8, edgeSize = 8,
        insets = { left = 3, right = 3, top = 6, bottom = 6 },
    })
    s:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
    s:GetThumbTexture():SetSize(32, 32)
    s:SetMinMaxValues(minV, maxV)
    s:SetValueStep(step)
    if s.SetObeyStepOnDrag then s:SetObeyStepOnDrag(true) end

    local format = fmt or tostring
    local title = s:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    title:SetPoint("BOTTOM", s, "TOP", 0, 3)
    local low = s:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    low:SetPoint("TOPLEFT", s, "BOTTOMLEFT", 2, 3)
    low:SetText(format(minV))
    local high = s:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    high:SetPoint("TOPRIGHT", s, "BOTTOMRIGHT", -2, 3)
    high:SetText(format(maxV))

    local function SetTitle(v)
        title:SetText(label .. ": |cffffffff" .. format(v) .. "|r")
    end

    local updating = false
    s:SetScript("OnValueChanged", function(_, v)
        v = math.floor(v / step + 0.5) * step
        SetTitle(v)
        if not updating then set(v) end
    end)
    function s:Refresh()
        updating = true
        local v = get()
        self:SetValue(v)
        SetTitle(v)
        updating = false
    end
    s:Refresh()
    return s
end

-- ---------------------------------------------------------------------------
-- Desplegable con el boton dorado redondo
-- ---------------------------------------------------------------------------
local menu, catcher

function B.CloseMenu()
    if menu then menu:Hide() end
    if catcher then catcher:Hide() end
end

local function EnsureMenu()
    if menu then return end
    -- capa invisible: un clic fuera de la lista la cierra
    catcher = CreateFrame("Button", nil, UIParent)
    catcher:SetAllPoints(UIParent)
    catcher:SetFrameStrata("FULLSCREEN_DIALOG")
    catcher:RegisterForClicks("AnyUp")
    catcher:SetScript("OnClick", B.CloseMenu)
    catcher:Hide()

    menu = CreateFrame("Frame", nil, UIParent, BACKDROP)
    menu:SetFrameStrata("FULLSCREEN_DIALOG")
    menu:SetFrameLevel(catcher:GetFrameLevel() + 10)
    menu:SetBackdrop({
        bgFile   = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 32, edgeSize = 32,
        insets = { left = 11, right = 12, top = 12, bottom = 11 },
    })
    menu:EnableMouse(true)
    menu.items = {}
    menu:Hide()
end

local ITEM_H = 18

local function OpenMenu(dd)
    EnsureMenu()
    if menu:IsShown() and menu.owner == dd then
        B.CloseMenu()
        return
    end
    menu.owner = dd
    local current = dd.get()
    for i, opt in ipairs(dd.options) do
        local it = menu.items[i]
        if not it then
            it = CreateFrame("Button", nil, menu)
            it:SetHeight(ITEM_H)
            it:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
            it.check = it:CreateTexture(nil, "ARTWORK")
            it.check:SetSize(16, 16)
            it.check:SetPoint("LEFT", 0, 0)
            it.check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
            it.text = it:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
            it.text:SetPoint("LEFT", 18, 0)
            it:SetScript("OnClick", function(self)
                local owner = menu.owner
                B.CloseMenu()
                B.Sound("IG_MAINMENU_OPTION_CHECKBOX_ON")
                owner.set(self.value)
                owner:Refresh()
            end)
            menu.items[i] = it
        end
        it.value = opt.value
        it.text:SetText(opt.text)
        if opt.value == current then it.check:Show() else it.check:Hide() end
        it:ClearAllPoints()
        it:SetPoint("TOPLEFT", menu, "TOPLEFT", 16, -16 - (i - 1) * ITEM_H)
        it:SetPoint("RIGHT", menu, "RIGHT", -16, 0)
        it:Show()
    end
    for i = #dd.options + 1, #menu.items do menu.items[i]:Hide() end
    menu:SetSize(dd.boxWidth + 20, 32 + #dd.options * ITEM_H)
    menu:ClearAllPoints()
    menu:SetPoint("TOPLEFT", dd, "BOTTOMLEFT", 6, 6)
    catcher:Show()
    menu:Show()
end

-- options = { { value = ..., text = ... }, ... }
function B.Dropdown(parent, label, width, options, get, set, tip)
    local dd = CreateFrame("Frame", nil, parent)
    dd:SetSize(width + 50, 32)
    dd.options, dd.get, dd.set, dd.boxWidth = options, get, set, width

    local tex = "Interface\\Glues\\CharacterCreate\\CommonParts"
    local L = dd:CreateTexture(nil, "ARTWORK")
    L:SetTexture(tex); L:SetTexCoord(0, 0.1953125, 0, 1)
    L:SetSize(25, 64); L:SetPoint("TOPLEFT", 0, 17)
    local M = dd:CreateTexture(nil, "ARTWORK")
    M:SetTexture(tex); M:SetTexCoord(0.1953125, 0.8046875, 0, 1)
    M:SetSize(width, 64); M:SetPoint("LEFT", L, "RIGHT")
    local R = dd:CreateTexture(nil, "ARTWORK")
    R:SetTexture(tex); R:SetTexCoord(0.8046875, 1, 0, 1)
    R:SetSize(25, 64); R:SetPoint("LEFT", M, "RIGHT")

    local button = CreateFrame("Button", nil, dd)
    button:SetSize(24, 24)
    button:SetPoint("TOPRIGHT", R, "TOPRIGHT", -16, -18)
    button:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up")
    button:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Down")
    button:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
    button:SetScript("OnClick", function()
        B.Sound("IG_MAINMENU_OPTION_CHECKBOX_ON")
        OpenMenu(dd)
    end)

    local text = dd:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    text:SetPoint("LEFT", L, "LEFT", 27, 2)
    text:SetPoint("RIGHT", button, "LEFT", -4, 0)
    text:SetJustifyH("LEFT")

    local title = dd:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    title:SetPoint("BOTTOMLEFT", dd, "TOPLEFT", 16, 3)
    title:SetText(label)

    -- un clic en cualquier parte de la caja abre la lista
    dd:EnableMouse(true)
    dd:SetScript("OnMouseDown", function() OpenMenu(dd) end)
    B.Tooltip(dd, label, tip)

    function dd:Refresh()
        local v = self.get()
        for _, opt in ipairs(self.options) do
            if opt.value == v then text:SetText(opt.text); return end
        end
        text:SetText(self.options[1] and self.options[1].text or "")
    end
    dd:Refresh()
    return dd
end

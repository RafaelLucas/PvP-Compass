local ADDON, ns = ...

local UI = {}
ns.UI = UI

ns.themeOrder = { "classic", "gold", "feral", "modern" }
ns.themes = {
    classic = {
        label    = "Blizzard Clásico",
        bg       = { 0.055, 0.045, 0.038, 0.96 },
        headTop  = { 0.23, 0.18, 0.125, 1 },
        head     = { 0.14, 0.105, 0.075, 1 },
        border   = { 0.62, 0.48, 0.28, 1 },
        inner    = { 0.17, 0.13, 0.08, 1 },
        accent   = { 1.00, 0.82, 0.00 },
        title    = { 1.00, 0.82, 0.00 },
        text     = { 0.96, 0.92, 0.84 },
        muted    = { 0.72, 0.66, 0.54 },
        btnTop   = { 0.57, 0.095, 0.095, 1 },
        btnBg    = { 0.37, 0.05, 0.05, 1 },
        btnHoverTop = { 0.70, 0.13, 0.13, 1 },
        btnHover = { 0.46, 0.07, 0.07, 1 },
        btnText  = { 1.00, 0.85, 0.25 },
        rowAlt   = { 1.00, 0.84, 0.51, 0.05 },
        checkBg  = { 0.04, 0.03, 0.025, 1 },
        enemyBg  = { 0.06, 0.05, 0.04, 0.92 },
    },
    gold = {
        label    = "Forever Oscuro & Dorado",
        bg       = { 0.045, 0.045, 0.06, 0.96 },
        headTop  = { 0.14, 0.12, 0.09, 1 },
        head     = { 0.08, 0.07, 0.055, 1 },
        border   = { 0.65, 0.51, 0.25, 1 },
        inner    = { 0.12, 0.10, 0.07, 1 },
        accent   = { 0.94, 0.75, 0.25 },
        title    = { 1.00, 0.82, 0.00 },
        text     = { 0.95, 0.93, 0.89 },
        muted    = { 0.65, 0.61, 0.53 },
        btnTop   = { 0.16, 0.14, 0.11, 1 },
        btnBg    = { 0.09, 0.08, 0.065, 1 },
        btnHoverTop = { 0.23, 0.195, 0.15, 1 },
        btnHover = { 0.13, 0.11, 0.09, 1 },
        btnText  = { 0.94, 0.75, 0.25 },
        rowAlt   = { 0.94, 0.75, 0.25, 0.04 },
        checkBg  = { 0.03, 0.03, 0.04, 1 },
        enemyBg  = { 0.045, 0.045, 0.06, 0.90 },
    },
    feral = {
        label    = "Druida Feral",
        bg       = { 0.045, 0.06, 0.045, 0.96 },
        headTop  = { 0.14, 0.18, 0.12, 1 },
        head     = { 0.08, 0.105, 0.07, 1 },
        border   = { 0.52, 0.41, 0.22, 1 },
        inner    = { 0.11, 0.13, 0.10, 1 },
        accent   = { 1.00, 0.55, 0.14 },
        title    = { 1.00, 0.61, 0.23 },
        text     = { 0.91, 0.94, 0.90 },
        muted    = { 0.60, 0.66, 0.58 },
        btnTop   = { 0.17, 0.22, 0.15, 1 },
        btnBg    = { 0.10, 0.13, 0.09, 1 },
        btnHoverTop = { 0.23, 0.29, 0.20, 1 },
        btnHover = { 0.14, 0.18, 0.12, 1 },
        btnText  = { 1.00, 0.61, 0.23 },
        rowAlt   = { 0.47, 0.78, 0.43, 0.045 },
        checkBg  = { 0.03, 0.04, 0.03, 1 },
        enemyBg  = { 0.045, 0.06, 0.045, 0.90 },
    },
    modern = {
        label    = "Minimalista (v0.8.1)",
        bg       = { 0.06, 0.07, 0.09, 0.94 },
        headTop  = { 0.10, 0.12, 0.16, 1 },
        head     = { 0.08, 0.10, 0.13, 1 },
        border   = { 0.22, 0.25, 0.31, 1 },
        inner    = nil,
        accent   = { 0.20, 0.84, 0.78 },
        title    = { 0.20, 0.84, 0.78 },
        text     = { 0.92, 0.94, 0.97 },
        muted    = { 0.62, 0.66, 0.73 },
        btnTop   = { 0.13, 0.16, 0.21, 1 },
        btnBg    = { 0.09, 0.11, 0.15, 1 },
        btnHoverTop = { 0.18, 0.21, 0.28, 1 },
        btnHover = { 0.12, 0.15, 0.20, 1 },
        btnText  = { 0.92, 0.94, 0.97 },
        rowAlt   = { 1.00, 1.00, 1.00, 0.035 },
        checkBg  = { 0.03, 0.03, 0.04, 1 },
        enemyBg  = { 0.05, 0.06, 0.08, 0.85 },
    },
}

local FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
UI.font = FONT

local themeListeners = {}
local themedPanels = {}

function UI.OnTheme(fn)
    themeListeners[#themeListeners + 1] = fn
end

local function SyncThemeTable(key)
    local t = ns.themes[key] or ns.themes.classic
    UI.lightBg = false
    UI.inner = nil
    for k, v in pairs(t) do UI[k] = v end
end
SyncThemeTable("classic")

local function ApplyPanelInner(f)
    if not f.innerEdges then return end
    if UI.inner then
        for i = 1, 4 do
            f.innerEdges[i]:SetColorTexture(UI.inner[1], UI.inner[2], UI.inner[3], UI.inner[4] or 1)
            f.innerEdges[i]:Show()
        end
    else
        for i = 1, 4 do f.innerEdges[i]:Hide() end
    end
end

local themedTexts = {}

function ns.ApplyTheme(key)
    if not ns.themes[key] then key = "classic" end
    if ns.db then ns.db.theme = key end
    SyncThemeTable(key)
    for _, f in ipairs(themedPanels) do
        f:SetBgColor(UI.bg[1], UI.bg[2], UI.bg[3], UI.bg[4] or 1)
        f:SetBorderColor(UI.border[1], UI.border[2], UI.border[3], UI.border[4] or 1)
        ApplyPanelInner(f)
    end
    for _, fs in ipairs(themedTexts) do
        if UI.lightBg then
            fs:SetShadowOffset(0, 0)
        else
            fs:SetShadowOffset(1, -1)
            fs:SetShadowColor(0, 0, 0, 0.9)
        end
        if fs._defaultTextColor then
            fs:SetTextColor(UI.text[1], UI.text[2], UI.text[3])
        end
    end
    for _, fn in ipairs(themeListeners) do
        local ok, err = pcall(fn)
        if not ok then geterrorhandler()(err) end
    end
end

-- Panel con esquinas redondeadas (UI-Tooltip-Border) si tiene BackdropTemplate, o borde plano de respaldo
function UI.SkinPanel(f, bg, bd, th, edgeSize)
    local isThemed = (bg == nil and bd == nil and th == nil)
    th = th or 1
    bg = bg or UI.bg
    bd = bd or UI.border

    if f.SetBackdrop then
        local es = edgeSize or 14
        local ins = (es <= 10) and 2 or 3
        f:SetBackdrop({
            bgFile   = "Interface\\Buttons\\WHITE8x8",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile     = false,
            edgeSize = es,
            insets   = { left = ins, right = ins, top = ins, bottom = ins },
        })
        f.SetBgColor = function(self, r, g, b, a)
            self:SetBackdropColor(r, g, b, a or 1)
        end
        f.SetBorderColor = function(self, r, g, b, a)
            self:SetBackdropBorderColor(r, g, b, a or 1)
        end
        f:SetBgColor(bg[1], bg[2], bg[3], bg[4] or 1)
        f:SetBorderColor(bd[1], bd[2], bd[3], bd[4] or 1)
        if isThemed and not f._themeRegistered then
            f._themeRegistered = true
            themedPanels[#themedPanels + 1] = f
        end
        return
    end

    if not f.bgTex then
        f.bgTex = f:CreateTexture(nil, "BACKGROUND")
        f.bgTex:SetAllPoints()
    end
    f.SetBgColor = function(self, r, g, b, a)
        self.bgTex:SetColorTexture(r, g, b, a or 1)
    end
    f:SetBgColor(bg[1], bg[2], bg[3], bg[4] or 1)
    if not f.edges then
        local e = {}
        for i = 1, 4 do e[i] = f:CreateTexture(nil, "BORDER") end
        e[1]:SetPoint("TOPLEFT");     e[1]:SetPoint("TOPRIGHT");     e[1]:SetHeight(th)
        e[2]:SetPoint("BOTTOMLEFT");  e[2]:SetPoint("BOTTOMRIGHT");  e[2]:SetHeight(th)
        e[3]:SetPoint("TOPLEFT");     e[3]:SetPoint("BOTTOMLEFT");   e[3]:SetWidth(th)
        e[4]:SetPoint("TOPRIGHT");    e[4]:SetPoint("BOTTOMRIGHT");  e[4]:SetWidth(th)
        f.edges = e
    end
    if isThemed and not f.innerEdges then
        local ie = {}
        for i = 1, 4 do ie[i] = f:CreateTexture(nil, "BORDER") end
        ie[1]:SetPoint("TOPLEFT", 1, -1);     ie[1]:SetPoint("TOPRIGHT", -1, -1);     ie[1]:SetHeight(1)
        ie[2]:SetPoint("BOTTOMLEFT", 1, 1);   ie[2]:SetPoint("BOTTOMRIGHT", -1, 1);   ie[2]:SetHeight(1)
        ie[3]:SetPoint("TOPLEFT", 1, -1);     ie[3]:SetPoint("BOTTOMLEFT", 1, 1);     ie[3]:SetWidth(1)
        ie[4]:SetPoint("TOPRIGHT", -1, -1);   ie[4]:SetPoint("BOTTOMRIGHT", -1, 1);   ie[4]:SetWidth(1)
        f.innerEdges = ie
    end
    f.SetBorderColor = function(self, r, g, b, a)
        for i = 1, 4 do self.edges[i]:SetColorTexture(r, g, b, a or 1) end
    end
    f:SetBorderColor(bd[1], bd[2], bd[3], bd[4] or 1)
    if isThemed then
        ApplyPanelInner(f)
        if not f._themeRegistered then
            f._themeRegistered = true
            themedPanels[#themedPanels + 1] = f
        end
    end
end

function UI.Text(parent, size, color, layer)
    local fs = parent:CreateFontString(nil, layer or "OVERLAY")
    fs:SetFont(FONT, size or 12, "")
    if UI.lightBg then
        fs:SetShadowOffset(0, 0)
    else
        fs:SetShadowOffset(1, -1)
        fs:SetShadowColor(0, 0, 0, 0.9)
    end
    if not color then
        fs._defaultTextColor = true
        color = UI.text
    end
    fs:SetTextColor(color[1], color[2], color[3])
    themedTexts[#themedTexts + 1] = fs
    return fs
end

-- Hace arrastrable un panel y guarda su posicion en ns.db[key]
function UI.MakeMovable(f, key)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self)
        if not ns.db.locked then self:StartMoving() end
    end)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local p, _, rp, x, y = self:GetPoint()
        ns.db[key] = { p, rp, x, y }
    end)
    f:SetScript("OnMouseUp", function(_, btn)
        if btn == "RightButton" and ns.ToggleOptions then ns.ToggleOptions() end
    end)
end

function UI.ApplyPos(f, key)
    local t = ns.db[key]
    f:ClearAllPoints()
    f:SetPoint(t[1], UIParent, t[2], t[3], t[4])
end

function UI.SetGradient(tex, top, bot)
    tex:SetColorTexture(1, 1, 1, 1)
    if CreateColor and tex.SetGradient then
        local ok = pcall(tex.SetGradient, tex, "VERTICAL",
            CreateColor(bot[1], bot[2], bot[3], bot[4] or 1),
            CreateColor(top[1], top[2], top[3], top[4] or 1))
        if ok then return end
    end
    if tex.SetGradientAlpha then
        local ok = pcall(tex.SetGradientAlpha, tex, "VERTICAL",
            bot[1], bot[2], bot[3], bot[4] or 1,
            top[1], top[2], top[3], top[4] or 1)
        if ok then return end
    end
    tex:SetColorTexture((top[1] + bot[1]) * 0.5, (top[2] + bot[2]) * 0.5, (top[3] + bot[3]) * 0.5, top[4] or 1)
end

function UI.MakeButton(parent, text, w, h, onClick)
    local b = CreateFrame("Button", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    b:SetSize(w, h)
    UI.SkinPanel(b, UI.btnBg, UI.border, nil, 10)
    b.grad = b:CreateTexture(nil, "BACKGROUND", nil, 1)
    b.grad:SetPoint("TOPLEFT", 2, -2)
    b.grad:SetPoint("BOTTOMRIGHT", -2, 2)
    b.bevel = b:CreateTexture(nil, "ARTWORK")
    b.bevel:SetPoint("TOPLEFT", 3, -2)
    b.bevel:SetPoint("TOPRIGHT", -3, -2)
    b.bevel:SetHeight(1)
    b.bevel:SetColorTexture(1, 0.92, 0.72, 0.16)

    local label = UI.Text(b, 12, UI.btnText)
    label:SetShadowOffset(1, -1)
    label:SetShadowColor(0, 0, 0, 0.85)
    label:SetPoint("CENTER")
    label:SetText(text)
    b.label = label

    local function ApplyColors(self)
        if self.hovered then
            self:SetBgColor(UI.btnHover[1], UI.btnHover[2], UI.btnHover[3], UI.btnHover[4] or 1)
            UI.SetGradient(self.grad, UI.btnHoverTop or UI.btnHover, UI.btnHover)
            self:SetBorderColor(UI.accent[1], UI.accent[2], UI.accent[3], 1)
        else
            self:SetBgColor(UI.btnBg[1], UI.btnBg[2], UI.btnBg[3], UI.btnBg[4] or 1)
            UI.SetGradient(self.grad, UI.btnTop or UI.btnBg, UI.btnBg)
            if self.selected then
                self:SetBorderColor(UI.accent[1], UI.accent[2], UI.accent[3], 1)
            else
                self:SetBorderColor(UI.border[1], UI.border[2], UI.border[3], 1)
            end
        end
        if self.selected then
            self.label:SetTextColor(UI.accent[1], UI.accent[2], UI.accent[3])
        else
            self.label:SetTextColor(UI.btnText[1], UI.btnText[2], UI.btnText[3])
        end
    end
    ApplyColors(b)

    b:SetScript("OnEnter", function(self)
        self.hovered = true
        ApplyColors(self)
    end)
    b:SetScript("OnLeave", function(self)
        self.hovered = false
        ApplyColors(self)
    end)
    b:SetScript("OnClick", function(self) if onClick then onClick(self) end end)
    function b:SetSelected(v)
        self.selected = v
        ApplyColors(self)
    end
    UI.OnTheme(function() ApplyColors(b) end)
    return b
end

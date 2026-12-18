local ADDON, ns = ...
local UI = ns.UI

local WIN_W, WIN_H = 800, 540
local VISIBLE, ROW_H = 15, 26
local TOP = 112  -- y de la primera fila

local COLS = {
    { key = "name",   title = "Oponente",    x = 34,  w = 140, left = true },
    { key = "level",  title = "Nv",          x = 178, w = 36 },
    { key = "class",  title = "Clase",       x = 218, w = 90, left = true },
    { key = "guild",  title = "Hermandad",   x = 312, w = 160, left = true },
    { key = "wins",   title = "V",           x = 476, w = 40 },
    { key = "losses", title = "D",           x = 520, w = 40 },
    { key = "pct",    title = "% victorias", x = 564, w = 130, left = true },
    { key = "last",   title = "Último",      x = 698, w = 70 },
}

local GREEN  = { 0.35, 0.85, 0.40 }
local RED    = { 0.95, 0.35, 0.35 }
local YELLOW = { 1.00, 0.82, 0.20 }

local function ResGreen() return UI.lightBg and { 0.09, 0.45, 0.15 } or GREEN end
local function ResRed()   return UI.lightBg and { 0.68, 0.11, 0.09 } or RED end
local function PctColor(p)
    if p >= 0.6 then return ResGreen() end
    if p >= 0.4 then return UI.lightBg and { 0.65, 0.40, 0.02 } or YELLOW end
    return ResRed()
end

local win, summaryText, summaryBar, summaryFill, emptyText, countText, scroll, clearBtn
local fightsPane, bgPane, tabFights, tabBG
local view = "fights"
local backBtn
local cameFromOptions = false
local rows, headers = {}, {}
local data = {}
local offset = 0
local sortKey, sortAsc = "last", false
local clearArmed = false

local function ClassName(class)
    return (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[class]) or ""
end

local function ClassRGB(class)
    local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if c then
        if UI.lightBg then return c.r * 0.55, c.g * 0.55, c.b * 0.55 end
        return c.r, c.g, c.b
    end
    if UI.lightBg then return 0.20, 0.12, 0.05 end
    return 0.85, 0.85, 0.85
end

local function SortValue(d, k)
    if k == "name" then return (d.name or ""):lower() end
    if k == "class" then return ClassName(d.class):lower() end
    if k == "guild" then return (d.guild or ""):lower() end
    return d[k] or 0
end

local function BuildData()
    wipe(data)
    for key, o in pairs(ns.db.history.opponents) do
        local w, l = o.wins or 0, o.losses or 0
        local total = w + l
        data[#data + 1] = {
            key = key, name = o.name or key, level = o.level or 0, class = o.class or "",
            guild = o.guild or "", wins = w, losses = l, total = total,
            pct = total > 0 and (w / total) or 0, last = o.last or 0, zone = o.zone,
        }
    end
    table.sort(data, function(a, b)
        local va, vb = SortValue(a, sortKey), SortValue(b, sortKey)
        if va == vb then
            if a.total ~= b.total then return a.total > b.total end
            return (a.name or ""):lower() < (b.name or ""):lower()
        end
        if sortAsc then return va < vb end
        return va > vb
    end)
end

-- ---------------------------------------------------------------------------
-- Filas
-- ---------------------------------------------------------------------------
local function FillRows()
    for i = 1, VISIBLE do
        local row, d = rows[i], data[offset + i]
        if not d then
            row:Hide()
        else
            row.entry = d
            local r, g, b = ClassRGB(d.class)
            local coords = CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[d.class]
            if coords then
                row.icon:SetTexCoord(unpack(coords))
                row.icon:Show()
            else
                row.icon:Hide()
            end
            row.name:SetText(d.name)
            row.name:SetTextColor(r, g, b)
            row.level:SetText(d.level > 0 and tostring(d.level) or "??")
            row.class:SetText(ClassName(d.class) ~= "" and ClassName(d.class) or "—")
            row.class:SetTextColor(r, g, b)
            row.guild:SetText(d.guild ~= "" and d.guild or "—")
            row.wins:SetText(tostring(d.wins))
            row.losses:SetText(tostring(d.losses))
            local pc = PctColor(d.pct)
            row.pct:SetText(string.format("%d%%", math.floor(d.pct * 100 + 0.5)))
            row.pct:SetTextColor(pc[1], pc[2], pc[3])
            row.barFill:SetWidth(math.max(1, 64 * d.pct))
            row.barFill:SetColorTexture(pc[1], pc[2], pc[3], 1)
            if d.pct <= 0 then row.barFill:Hide() else row.barFill:Show() end
            row.last:SetText(d.last > 0 and date("%d/%m", d.last) or "—")
            row:Show()
        end
    end
end

local function RefreshFights()
    if not win then return end
    BuildData()

    local maxOffset = math.max(0, #data - VISIBLE)
    if offset > maxOffset then offset = maxOffset end
    scroll:SetMinMaxValues(0, math.max(1, maxOffset))
    scroll:SetValue(offset)
    if maxOffset > 0 then scroll:Show() else scroll:Hide() end

    -- Resumen
    local w, l = ns.HistoryTotals()
    local total = w + l
    local p = total > 0 and (w / total) or 0
    local pc = total > 0 and PctColor(p) or { 0.6, 0.62, 0.68 }
    summaryText:SetText(string.format(
        "|cff%s" .. ns.T("Victorias") .. " %d|r    |cff%s" .. ns.T("Derrotas") .. " %d|r    " .. ns.T("Combates") .. " %d    |cff%02x%02x%02x%s|r",
        UI.lightBg and "177326" or "59d966", w,
        UI.lightBg and "ad1c17" or "f25959", l, total,
        math.floor(pc[1] * 255 + 0.5), math.floor(pc[2] * 255 + 0.5), math.floor(pc[3] * 255 + 0.5),
        total > 0 and string.format("%.1f%% " .. ns.T("de victorias"), p * 100) or ns.T("sin combates todavía")))
    summaryFill:SetWidth(math.max(1, (WIN_W - 40) * p))
    if total > 0 and p > 0 then summaryFill:Show() else summaryFill:Hide() end

    countText:SetText(#data .. (#data == 1 and " " .. ns.T("oponente") or " " .. ns.T("oponentes")))
    if #data == 0 then emptyText:Show() else emptyText:Hide() end

    -- Flechas de orden
    for _, h in ipairs(headers) do
        if h.key == sortKey then
            h.label:SetTextColor(UI.accent[1], UI.accent[2], UI.accent[3])
            h.arrow:Show()
            if sortAsc then h.arrow:SetTexCoord(0, 0.5625, 0, 1) else h.arrow:SetTexCoord(0, 0.5625, 1, 0) end
        else
            h.label:SetTextColor(UI.muted[1], UI.muted[2], UI.muted[3])
            h.arrow:Hide()
        end
    end
    FillRows()
end

local RefreshBG  -- se define mas abajo

local function Refresh()
    if view == "bg" then RefreshBG() else RefreshFights() end
end

function ns.HistoryChanged()
    if win and win:IsShown() then Refresh() end
end

-- ---------------------------------------------------------------------------
-- Construccion
-- ---------------------------------------------------------------------------
local function OnWheel(_, delta)
    local maxOffset = math.max(0, #data - VISIBLE)
    offset = math.min(maxOffset, math.max(0, offset - delta * 3))
    scroll:SetValue(offset)
    FillRows()
end

local function BuildRow(i)
    local row = CreateFrame("Button", nil, fightsPane)
    row:SetSize(WIN_W - 52, ROW_H)
    row:SetPoint("TOPLEFT", win, "TOPLEFT", 14, -(TOP + (i - 1) * ROW_H))
    row:EnableMouseWheel(true)
    row:SetScript("OnMouseWheel", OnWheel)

    row.bg = row:CreateTexture(nil, "BACKGROUND")
    row.bg:SetAllPoints()
    if i % 2 == 0 then row.bg:SetColorTexture(UI.rowAlt[1], UI.rowAlt[2], UI.rowAlt[3], UI.rowAlt[4]) else row.bg:SetColorTexture(0, 0, 0, 0) end
    local hover = row:CreateTexture(nil, "HIGHLIGHT")
    hover:SetAllPoints()
    hover:SetColorTexture(UI.accent[1], UI.accent[2], UI.accent[3], 0.10)
    UI.OnTheme(function()
        if i % 2 == 0 then row.bg:SetColorTexture(UI.rowAlt[1], UI.rowAlt[2], UI.rowAlt[3], UI.rowAlt[4]) end
        hover:SetColorTexture(UI.accent[1], UI.accent[2], UI.accent[3], 0.10)
        row.last:SetTextColor(UI.muted[1], UI.muted[2], UI.muted[3])
    end)

    local function text(col, size)
        local fs = UI.Text(row, size or 12)
        fs:SetPoint("LEFT", row, "LEFT", col.x - 14, 0)
        fs:SetWidth(col.w)
        fs:SetJustifyH(col.left and "LEFT" or "CENTER")
        if fs.SetWordWrap then fs:SetWordWrap(false) end
        return fs
    end

    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(16, 16)
    row.icon:SetPoint("LEFT", row, "LEFT", 0, 0)
    row.icon:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES")

    row.name   = text(COLS[1])
    row.level  = text(COLS[2])
    row.class  = text(COLS[3])
    row.guild  = text(COLS[4])
    row.guild:SetTextColor(0.72, 0.75, 0.82)
    row.wins   = text(COLS[5]); row.wins:SetTextColor(GREEN[1], GREEN[2], GREEN[3])
    row.losses = text(COLS[6]); row.losses:SetTextColor(RED[1], RED[2], RED[3])
    row.last   = text(COLS[8]); row.last:SetTextColor(UI.muted[1], UI.muted[2], UI.muted[3])

    -- % con barra
    local px = COLS[7].x - 14
    row.barBG = row:CreateTexture(nil, "ARTWORK")
    row.barBG:SetSize(64, 6)
    row.barBG:SetPoint("LEFT", row, "LEFT", px, 0)
    row.barBG:SetColorTexture(0.30, 0.12, 0.12, 1)
    row.barFill = row:CreateTexture(nil, "OVERLAY")
    row.barFill:SetSize(1, 6)
    row.barFill:SetPoint("LEFT", row.barBG, "LEFT", 0, 0)
    row.pct = UI.Text(row, 12)
    row.pct:SetPoint("LEFT", row.barBG, "RIGHT", 8, 0)
    row.pct:SetWidth(50)
    row.pct:SetJustifyH("LEFT")

    row:SetScript("OnEnter", function(self)
        local d = self.entry
        if not d then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        local r, g, b = ClassRGB(d.class)
        GameTooltip:AddLine(d.name, r, g, b)
        GameTooltip:AddLine(ns.T("Nivel") .. " " .. (d.level > 0 and d.level or "??") .. "  " .. ClassName(d.class), 1, 1, 1)
        if d.guild ~= "" then GameTooltip:AddLine("<" .. d.guild .. ">", 0.72, 0.75, 0.82) end
        GameTooltip:AddLine(string.format(ns.T("Victorias %d · Derrotas %d"), d.wins, d.losses), 1, 1, 1)
        if d.last > 0 then
            GameTooltip:AddLine(ns.T("Último:") .. " " .. date("%d/%m/%Y %H:%M", d.last) ..
                ((d.zone and d.zone ~= "") and (" " .. ns.T("en") .. " " .. d.zone) or ""), 0.6, 0.65, 0.72)
        end
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    row:Hide()
    return row
end


-- ---------------------------------------------------------------------------
-- Vista de campos de batalla: resumen global arriba y una fila por campo
-- ---------------------------------------------------------------------------
local BG_VISIBLE, BG_ROW_H, BG_TOP = 11, 28, 150
local BG_COLS = {
    { title = "Campo de batalla", x = 34,  w = 250, left = true },
    { title = "Jugadas",          x = 290, w = 70 },
    { title = "V",                x = 364, w = 70 },
    { title = "D",                x = 438, w = 70 },
    { title = "% victorias",      x = 512, w = 190, left = true },
    { title = "Última partida",   x = 700, w = 84 },
}
local bgRows = {}
local bgBigPct, bgSummaryText, bgSubText, bgFill, bgEmpty

local function BuildBG()
    bgBigPct = UI.Text(bgPane, 34)
    bgBigPct:SetPoint("TOPLEFT", 22, -44)
    bgSummaryText = UI.Text(bgPane, 14)
    bgSummaryText:SetPoint("TOPLEFT", 140, -52)
    bgSubText = UI.Text(bgPane, 11, UI.muted)
    bgSubText:SetPoint("TOPLEFT", 140, -74)
    bgSubText:SetText(ns.T("de victorias en campos de batalla (global)"))

    local bar = bgPane:CreateTexture(nil, "ARTWORK")
    bar:SetPoint("TOPLEFT", 20, -104)
    bar:SetSize(WIN_W - 40, 8)
    bar:SetColorTexture(0.30, 0.12, 0.12, 1)
    bgFill = bgPane:CreateTexture(nil, "OVERLAY")
    bgFill:SetPoint("TOPLEFT", 20, -104)
    bgFill:SetSize(1, 8)
    bgFill:SetColorTexture(GREEN[1], GREEN[2], GREEN[3], 1)

    for _, col in ipairs(BG_COLS) do
        local h = UI.Text(bgPane, 11, UI.muted)
        h:SetPoint("TOPLEFT", bgPane, "TOPLEFT", col.x, -(BG_TOP - 28))
        h:SetWidth(col.w)
        h:SetJustifyH(col.left and "LEFT" or "CENTER")
        h:SetText(ns.T(col.title))
        UI.OnTheme(function() h:SetTextColor(UI.muted[1], UI.muted[2], UI.muted[3]) end)
    end
    local line = bgPane:CreateTexture(nil, "ARTWORK")
    line:SetPoint("TOPLEFT", 14, -(BG_TOP - 4))
    line:SetPoint("TOPRIGHT", -14, -(BG_TOP - 4))
    line:SetHeight(1)
    line:SetColorTexture(UI.border[1], UI.border[2], UI.border[3], 1)
    UI.OnTheme(function()
        line:SetColorTexture(UI.border[1], UI.border[2], UI.border[3], 1)
        bgSubText:SetTextColor(UI.muted[1], UI.muted[2], UI.muted[3])
        bgEmpty:SetTextColor(UI.muted[1], UI.muted[2], UI.muted[3])
    end)

    for i = 1, BG_VISIBLE do
        local row = CreateFrame("Button", nil, bgPane)
        row:SetSize(WIN_W - 28, BG_ROW_H)
        row:SetPoint("TOPLEFT", bgPane, "TOPLEFT", 14, -(BG_TOP + (i - 1) * BG_ROW_H))
        local bgTex = row:CreateTexture(nil, "BACKGROUND")
        bgTex:SetAllPoints()
        if i % 2 == 0 then bgTex:SetColorTexture(UI.rowAlt[1], UI.rowAlt[2], UI.rowAlt[3], UI.rowAlt[4]) else bgTex:SetColorTexture(0, 0, 0, 0) end
        local hover = row:CreateTexture(nil, "HIGHLIGHT")
        hover:SetAllPoints()
        hover:SetColorTexture(UI.accent[1], UI.accent[2], UI.accent[3], 0.10)
        UI.OnTheme(function()
            if i % 2 == 0 then bgTex:SetColorTexture(UI.rowAlt[1], UI.rowAlt[2], UI.rowAlt[3], UI.rowAlt[4]) end
            hover:SetColorTexture(UI.accent[1], UI.accent[2], UI.accent[3], 0.10)
            row.last:SetTextColor(UI.muted[1], UI.muted[2], UI.muted[3])
        end)

        local function text(col, size)
            local fs = UI.Text(row, size or 13)
            fs:SetPoint("LEFT", row, "LEFT", col.x - 14, 0)
            fs:SetWidth(col.w)
            fs:SetJustifyH(col.left and "LEFT" or "CENTER")
            if fs.SetWordWrap then fs:SetWordWrap(false) end
            return fs
        end
        row.name   = text(BG_COLS[1])
        row.played = text(BG_COLS[2])
        row.wins   = text(BG_COLS[3]); row.wins:SetTextColor(GREEN[1], GREEN[2], GREEN[3])
        row.losses = text(BG_COLS[4]); row.losses:SetTextColor(RED[1], RED[2], RED[3])
        row.last   = text(BG_COLS[6], 12); row.last:SetTextColor(UI.muted[1], UI.muted[2], UI.muted[3])

        row.barBG = row:CreateTexture(nil, "ARTWORK")
        row.barBG:SetSize(110, 7)
        row.barBG:SetPoint("LEFT", row, "LEFT", BG_COLS[5].x - 14, 0)
        row.barBG:SetColorTexture(0.30, 0.12, 0.12, 1)
        row.barFill = row:CreateTexture(nil, "OVERLAY")
        row.barFill:SetSize(1, 7)
        row.barFill:SetPoint("LEFT", row.barBG, "LEFT", 0, 0)
        row.pct = UI.Text(row, 13)
        row.pct:SetPoint("LEFT", row.barBG, "RIGHT", 10, 0)
        row.pct:SetWidth(60)
        row.pct:SetJustifyH("LEFT")

        row:SetScript("OnEnter", function(self)
            local d = self.entry
            if type(d) ~= "table" then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(d.name, 1, 1, 1)
            GameTooltip:AddLine(string.format(ns.T("Victorias %d · Derrotas %d"), d.wins, d.losses), 1, 1, 1)
            if d.last > 0 then
                GameTooltip:AddLine(ns.T("Última partida:") .. " " .. date("%d/%m/%Y %H:%M", d.last), 0.6, 0.65, 0.72)
            end
            GameTooltip:Show()
        end)
        row:SetScript("OnLeave", function() GameTooltip:Hide() end)
        row:Hide()
        bgRows[i] = row
    end

    bgEmpty = UI.Text(bgPane, 13, UI.muted)
    bgEmpty:SetPoint("CENTER", win, "CENTER", 0, -40)
    bgEmpty:SetWidth(520)
    bgEmpty:SetText(ns.T("Todavía no hay campos de batalla guardados.\nSe anotan al terminar cada partida."))
end

RefreshBG = function()
    if not win then return end
    local list = {}
    for key, b in pairs(ns.db.history.bgs) do
        local w, l = b.wins or 0, b.losses or 0
        local played = w + l
        list[#list + 1] = {
            key = key, name = b.name or key, wins = w, losses = l, played = played,
            pct = played > 0 and (w / played) or 0, last = b.last or 0,
        }
    end
    table.sort(list, function(a, b)
        if a.played ~= b.played then return a.played > b.played end
        return a.name:lower() < b.name:lower()
    end)

    local w, l = ns.BGTotals()
    local total = w + l
    local p = total > 0 and (w / total) or 0
    local pc = total > 0 and PctColor(p) or { 0.6, 0.62, 0.68 }
    bgBigPct:SetText(total > 0 and string.format("%d%%", math.floor(p * 100 + 0.5)) or "—")
    bgBigPct:SetTextColor(pc[1], pc[2], pc[3])
    bgSummaryText:SetText(string.format("|cff59d966" .. ns.T("Victorias") .. " %d|r    |cfff25959" .. ns.T("Derrotas") .. " %d|r    " .. ns.T("Partidas") .. " %d", w, l, total))
    bgFill:SetWidth(math.max(1, (WIN_W - 40) * p))
    if total > 0 and p > 0 then bgFill:Show() else bgFill:Hide() end

    for i = 1, BG_VISIBLE do
        local row, d = bgRows[i], list[i]
        if not d then
            row:Hide()
        else
            row.entry = d
            row.name:SetText(d.name)
            row.played:SetText(tostring(d.played))
            row.wins:SetText(tostring(d.wins))
            row.losses:SetText(tostring(d.losses))
            local c = PctColor(d.pct)
            row.pct:SetText(string.format("%d%%", math.floor(d.pct * 100 + 0.5)))
            row.pct:SetTextColor(c[1], c[2], c[3])
            row.barFill:SetWidth(math.max(1, 110 * d.pct))
            row.barFill:SetColorTexture(c[1], c[2], c[3], 1)
            if d.pct <= 0 then row.barFill:Hide() else row.barFill:Show() end
            row.last:SetText(d.last > 0 and date("%d/%m %H:%M", d.last) or "—")
            row:Show()
        end
    end
    if #list == 0 then bgEmpty:Show() else bgEmpty:Hide() end
end

local function SetView(v)
    if v == nil then v = view end
    view = (v == "bg") and "bg" or "fights"
    if view == "bg" then
        fightsPane:Hide(); bgPane:Show()
    else
        bgPane:Hide(); fightsPane:Show()
    end
    tabFights:SetSelected(view == "fights")
    tabBG:SetSelected(view == "bg")
    clearBtn.label:SetText(win.ClearLabel())
    clearArmed = false
    Refresh()
end

-- fromOptions = true cuando se abre desde la pantalla de ajustes: entonces aparece "Volver"
function ns.OpenHistory(v, fromOptions)
    if not win then return end
    if fromOptions == true then cameFromOptions = true end
    if not win:IsShown() then win:Show() end
    if cameFromOptions then backBtn:Show() else backBtn:Hide() end
    SetView(v)
end

local function Build()
    win = CreateFrame("Frame", "PvPCompassHistory", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    win:SetSize(WIN_W, WIN_H)
    win:SetPoint("CENTER")
    win:SetFrameStrata("DIALOG")
    win:SetMovable(true)
    win:SetClampedToScreen(true)
    win:EnableMouse(true)
    win:EnableMouseWheel(true)
    win:SetScript("OnMouseWheel", OnWheel)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", win.StartMoving)
    win:SetScript("OnDragStop", win.StopMovingOrSizing)
    UI.SkinPanel(win)
    win:Hide()

    fightsPane = CreateFrame("Frame", nil, win)
    fightsPane:SetAllPoints()
    bgPane = CreateFrame("Frame", nil, win)
    bgPane:SetAllPoints()
    bgPane:Hide()

    local head = win:CreateTexture(nil, "ARTWORK")
    head:SetPoint("TOPLEFT", 3, -3)
    head:SetPoint("TOPRIGHT", -3, -3)
    head:SetHeight(32)
    UI.SetGradient(head, UI.headTop or UI.head, UI.head)

    local headLine = win:CreateTexture(nil, "ARTWORK")
    headLine:SetPoint("TOPLEFT", 3, -35)
    headLine:SetPoint("TOPRIGHT", -3, -35)
    headLine:SetHeight(1)
    headLine:SetColorTexture(UI.border[1], UI.border[2], UI.border[3], 1)

    local title = UI.Text(win, 15, UI.title)
    title:SetPoint("TOPLEFT", 16, -11)
    title:SetText(ns.T("Historial PvP"))

    local close = UI.MakeButton(win, "X", 24, 22, function() win:Hide() end)
    close:SetPoint("TOPRIGHT", -8, -7)

    local function ClearLabel()
        return view == "bg" and ns.T("Borrar campos") or ns.T("Borrar combates")
    end
    clearBtn = UI.MakeButton(win, ClearLabel(), 120, 22, function()
        if clearArmed then
            clearArmed = false
            clearBtn.label:SetText(ClearLabel())
            if view == "bg" then ns.BGClear() else ns.HistoryClear() end
        else
            clearArmed = true
            clearBtn.label:SetText(ns.T("¿Seguro? Otra vez"))
            C_Timer.After(3, function()
                if clearArmed then
                    clearArmed = false
                    clearBtn.label:SetText(ClearLabel())
                end
            end)
        end
    end)
    win.ClearLabel = ClearLabel
    clearBtn:HookScript("OnEnter", function(self)
        if view == "bg" then return end
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:AddLine(ClearLabel(), 1, 1, 1)
        GameTooltip:AddLine(ns.T("Borra también las calaveras del mapa"), 1, 0.45, 0.45)
        GameTooltip:Show()
    end)
    clearBtn:HookScript("OnLeave", function() GameTooltip:Hide() end)

    backBtn = UI.MakeButton(win, ns.T("Volver"), 80, 22, function()
        win:Hide()
        if ns.ShowOptions then ns.ShowOptions() end
    end)
    backBtn:SetPoint("RIGHT", clearBtn, "LEFT", -8, 0)
    backBtn:Hide()
    clearBtn:SetPoint("RIGHT", close, "LEFT", -8, 0)

    -- Resumen y barra global
    summaryText = UI.Text(fightsPane, 13)
    summaryText:SetPoint("TOPLEFT", 20, -46)
    summaryBar = fightsPane:CreateTexture(nil, "ARTWORK")
    summaryBar:SetPoint("TOPLEFT", 20, -68)
    summaryBar:SetSize(WIN_W - 40, 8)
    summaryBar:SetColorTexture(0.30, 0.12, 0.12, 1)
    summaryFill = fightsPane:CreateTexture(nil, "OVERLAY")
    summaryFill:SetPoint("TOPLEFT", 20, -68)
    summaryFill:SetSize(1, 8)
    summaryFill:SetColorTexture(GREEN[1], GREEN[2], GREEN[3], 1)

    -- Cabecera de columnas (clicables para ordenar)
    for _, col in ipairs(COLS) do
        local h = CreateFrame("Button", nil, fightsPane)
        h:SetSize(col.w, 22)
        h:SetPoint("TOPLEFT", win, "TOPLEFT", col.x, -86)
        h.key = col.key
        h.label = UI.Text(h, 11, UI.muted)
        h.label:SetText(ns.T(col.title))
        if col.left then
            h.label:SetPoint("LEFT", 0, 0)
        else
            h.label:SetPoint("CENTER", 0, 0)
        end
        h.arrow = h:CreateTexture(nil, "OVERLAY")
        h.arrow:SetSize(9, 8)
        h.arrow:SetTexture("Interface\\Buttons\\UI-SortArrow")
        h.arrow:SetPoint("LEFT", h.label, "RIGHT", 4, 0)
        h.arrow:Hide()
        h:SetScript("OnClick", function()
            if sortKey == col.key then
                sortAsc = not sortAsc
            else
                sortKey = col.key
                sortAsc = (col.key == "name" or col.key == "class" or col.key == "guild")
            end
            offset = 0
            Refresh()
        end)
        headers[#headers + 1] = h
    end
    local line = fightsPane:CreateTexture(nil, "ARTWORK")
    line:SetPoint("TOPLEFT", 14, -(TOP - 3))
    line:SetPoint("TOPRIGHT", -14, -(TOP - 3))
    line:SetHeight(1)
    line:SetColorTexture(UI.border[1], UI.border[2], UI.border[3], 1)

    for i = 1, VISIBLE do rows[i] = BuildRow(i) end

    -- Barra de desplazamiento
    scroll = CreateFrame("Slider", nil, fightsPane)
    scroll:SetOrientation("VERTICAL")
    scroll:SetPoint("TOPRIGHT", -10, -TOP)
    scroll:SetSize(8, VISIBLE * ROW_H)
    local track = scroll:CreateTexture(nil, "BACKGROUND")
    track:SetAllPoints()
    track:SetColorTexture(0.14, 0.16, 0.20, 1)
    scroll:SetThumbTexture("Interface\\Buttons\\WHITE8x8")
    local thumb = scroll:GetThumbTexture()
    thumb:SetSize(8, 36)
    thumb:SetVertexColor(UI.accent[1], UI.accent[2], UI.accent[3])
    scroll:SetMinMaxValues(0, 1)
    scroll:SetValueStep(1)
    if scroll.SetObeyStepOnDrag then scroll:SetObeyStepOnDrag(true) end
    scroll:SetScript("OnValueChanged", function(_, v)
        local nv = math.floor(v + 0.5)
        if nv ~= offset then
            offset = nv
            FillRows()
        end
    end)

    emptyText = UI.Text(fightsPane, 13, UI.muted)
    emptyText:SetPoint("CENTER", win, "CENTER", 0, -20)
    emptyText:SetWidth(520)
    emptyText:SetText(ns.T("Todavía no hay combates guardados.\nSe registran las victorias y derrotas contra jugadores enemigos mientras juegas."))

    countText = UI.Text(fightsPane, 11, UI.muted)
    countText:SetPoint("BOTTOMLEFT", 20, 12)

    BuildBG()

    tabFights = UI.MakeButton(win, ns.T("Combates"), 100, 22, function() ns.OpenHistory("fights") end)
    tabFights:SetPoint("TOPLEFT", 170, -7)
    tabBG = UI.MakeButton(win, ns.T("Campos de batalla"), 140, 22, function() ns.OpenHistory("bg") end)
    tabBG:SetPoint("LEFT", tabFights, "RIGHT", 6, 0)
    local rankBtn = UI.MakeButton(win, "Ranking", 90, 22, function()
        win:Hide()
        if ns.OpenRanking then ns.OpenRanking("history") end
    end)
    rankBtn:SetPoint("LEFT", tabBG, "RIGHT", 6, 0)

    win:SetScript("OnShow", function() Refresh() end)
    win:SetScript("OnHide", function()
        cameFromOptions = false
        backBtn:Hide()
    end)
    if UISpecialFrames then table.insert(UISpecialFrames, "PvPCompassHistory") end
    UI.OnTheme(function()
        UI.SetGradient(head, UI.headTop or UI.head, UI.head)
        headLine:SetColorTexture(UI.border[1], UI.border[2], UI.border[3], 1)
        title:SetTextColor(UI.title[1], UI.title[2], UI.title[3])
        line:SetColorTexture(UI.border[1], UI.border[2], UI.border[3], 1)
        thumb:SetVertexColor(UI.accent[1], UI.accent[2], UI.accent[3])
        emptyText:SetTextColor(UI.muted[1], UI.muted[2], UI.muted[3])
        countText:SetTextColor(UI.muted[1], UI.muted[2], UI.muted[3])
        local g, r = ResGreen(), ResRed()
        for _, rw in ipairs(rows) do
            rw.wins:SetTextColor(g[1], g[2], g[3])
            rw.losses:SetTextColor(r[1], r[2], r[3])
            rw.guild:SetTextColor(UI.muted[1], UI.muted[2], UI.muted[3])
        end
        for _, rw in ipairs(bgRows) do
            rw.wins:SetTextColor(g[1], g[2], g[3])
            rw.losses:SetTextColor(r[1], r[2], r[3])
        end
        if win:IsShown() then Refresh() end
    end)
    SetView("fights")
end

function ns.ToggleHistory()
    if not win then return end
    if win:IsShown() then win:Hide() else win:Show() end
end

ns.OnInit(Build)

local ADDON, ns = ...

-- ---------------------------------------------------------------------------
-- Ventana del ranking PvP de hermandad: podio Top 5, categorias y tabla
-- ---------------------------------------------------------------------------
local B = ns.Blizz
local T = ns.T

local UI = {}
ns.RankingUI = UI

local W, H = 720, 500
local VISIBLE_ROWS = 14
local ROW_H = 16
local MAX_ZONE_COLS = 6
local PODIUM_ORDER = { 4, 2, 1, 3, 5 }                 -- de izquierda a derecha
local BAR_H = { 62, 48, 40, 30, 30 }                   -- alto de la barra por puesto
local BAR_COLOR = {
    { 0.86, 0.70, 0.18 }, { 0.75, 0.76, 0.80 }, { 0.72, 0.45, 0.25 }, { 0.42, 0.42, 0.46 }, { 0.42, 0.42, 0.46 },
}
local CLASS_TEX = "Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Classes"
local CLASS_ORDER = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }

local state = { period = "all", category = "k", sort = "k", class = "" }
local win
local origin   -- "history" u "options": desde donde se abrio (para "Volver")
local offset = 0

local function ShowSurname()
    return not (ns.db and ns.db.rankingSurname == false)
end

local function ClassHex(class)
    local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if not c then return "|cffffffff" end
    return string.format("|cff%02x%02x%02x", math.floor(c.r * 255 + 0.5), math.floor(c.g * 255 + 0.5), math.floor(c.b * 255 + 0.5))
end

local function ClassName(class)
    return (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[class]) or class or "?"
end

local function DisplayName(r)
    if ShowSurname() then return r.name or "?" end
    return r.short or r.name or "?"
end

local function Age(seconds)
    seconds = math.max(0, math.floor(seconds or 0))
    if seconds < 60 then return seconds .. " s" end
    if seconds < 3600 then return math.floor(seconds / 60) .. " min" end
    if seconds < 86400 then return math.floor(seconds / 3600) .. " h" end
    return math.floor(seconds / 86400) .. " d"
end

-- "Garganta Grito de Guerra" -> "GGG"; nombres de una palabra -> primeras letras
local function Abbrev(name)
    local out = ""
    for word in tostring(name):gmatch("[^%s%-]+") do
        if #word > 2 then out = out .. word:sub(1, 1):upper() end
    end
    if #out < 2 then out = tostring(name):sub(1, 4) end
    return out:sub(1, 4)
end

local function Value(r, metric)
    if type(metric) == "number" then return r.z[metric] or 0 end
    return r[metric] or 0
end

-- Mismos colores que el historial: verde desde 60 %, amarillo desde 40 %, rojo por debajo
local function PctHex(p)
    if p >= 0.6 then return "|cff59d966" end
    if p >= 0.4 then return "|cffffd100" end
    return "|cfff25959"
end

local function Format(v, metric, row)
    if metric == "kd" then return string.format("%.1f", v) end
    if metric == "pct" then
        local p = row and row.pct
        if not p then return "|cff9a9a9a—|r" end
        return PctHex(p) .. math.floor(p * 100 + 0.5) .. "%|r"
    end
    return tostring(v)
end

local function CategoryLabel(metric)
    if metric == "k" then return T("Total") end
    if metric == "w" then return T("Mundo") end
    if metric == "b" then return "BG" end
    for _, col in ipairs(ns.RankingColumns()) do
        if col.id == metric then return col.name end
    end
    return tostring(metric)
end

local Refresh

-- ---------------------------------------------------------------------------
-- Construccion
-- ---------------------------------------------------------------------------
local function Mark(button)
    local m = button:CreateTexture(nil, "OVERLAY")
    m:SetColorTexture(1, 0.82, 0, 0.9)
    m:SetHeight(2)
    m:SetPoint("BOTTOMLEFT", 6, 1)
    m:SetPoint("BOTTOMRIGHT", -6, 1)
    m:Hide()
    button.mark = m
end

local function BuildPodium()
    local box = B.Box(win)
    box:SetPoint("TOPLEFT", 16, -70)
    box:SetPoint("TOPRIGHT", -16, -70)
    box:SetHeight(150)
    UI.podiumBox = box

    local title = box:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOPLEFT", 10, -8)
    UI.podiumTitle = title

    UI.podium = {}
    local slotW = (W - 32) / 5
    for i, place in ipairs(PODIUM_ORDER) do
        local slot = CreateFrame("Frame", nil, box)
        slot:SetSize(slotW - 10, 140)
        slot:SetPoint("BOTTOMLEFT", 5 + (i - 1) * slotW + 5, 6)
        slot:EnableMouse(true)

        local bar = slot:CreateTexture(nil, "ARTWORK")
        bar:SetColorTexture(BAR_COLOR[place][1], BAR_COLOR[place][2], BAR_COLOR[place][3], 0.85)
        bar:SetPoint("BOTTOMLEFT", 6, 0)
        bar:SetPoint("BOTTOMRIGHT", -6, 0)
        bar:SetHeight(BAR_H[place])
        local num = slot:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
        num:SetPoint("CENTER", bar, "CENTER", 0, 0)
        num:SetText(place)
        num:SetTextColor(0.1, 0.08, 0.05)

        local value = slot:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        value:SetPoint("BOTTOM", bar, "TOP", 0, 4)
        local name = slot:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        name:SetPoint("BOTTOM", value, "TOP", 0, 2)
        name:SetWidth(slotW - 14)
        local icon = slot:CreateTexture(nil, "ARTWORK")
        icon:SetSize(30, 30)
        icon:SetPoint("BOTTOM", name, "TOP", 0, 3)
        icon:SetTexture(CLASS_TEX)

        slot:SetScript("OnEnter", function(self)
            if not self.data then return end
            local r = self.data
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine(ClassHex(r.class) .. (r.name or "?") .. "|r")
            GameTooltip:AddLine(T("Nivel") .. " " .. (r.level or "?") .. " · " .. ClassName(r.class), 1, 1, 1)
            GameTooltip:Show()
        end)
        slot:SetScript("OnLeave", function() GameTooltip:Hide() end)

        UI.podium[place] = { slot = slot, name = name, value = value, icon = icon, bar = bar }
    end
end

local function BuildTable()
    local tbl = B.Box(win)
    tbl:SetPoint("TOPLEFT", 16, -258)
    tbl:SetPoint("BOTTOMRIGHT", -16, 16)
    tbl:EnableMouseWheel(true)
    tbl:SetScript("OnMouseWheel", function(_, delta)
        offset = offset - delta * 3
        Refresh()
    end)
    UI.table = tbl

    UI.headers = {}
    UI.rows = {}
    for i = 1, VISIBLE_ROWS do
        local row = CreateFrame("Button", nil, tbl)
        row:SetHeight(ROW_H)
        row:SetPoint("TOPLEFT", 8, -26 - (i - 1) * ROW_H)
        row:SetPoint("TOPRIGHT", -30, -26 - (i - 1) * ROW_H)
        local bg = row:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(1, 0.82, 0, 0.12)
        bg:Hide()
        row.bg = bg
        row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
        row.rank = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.name:SetJustifyH("LEFT")
        row.cells = {}
        row:SetScript("OnEnter", function(self)
            local r = self.data
            if not r then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(ClassHex(r.class) .. (r.name or "?") .. "|r")
            GameTooltip:AddLine(T("Nivel") .. " " .. (r.level or "?") .. " · " .. ClassName(r.class), 1, 1, 1)
            if not r.isMe and r.updated then
                GameTooltip:AddLine(string.format(T("Datos de hace %s"), Age(time() - r.updated)), 0.7, 0.7, 0.7)
            end
            GameTooltip:Show()
        end)
        row:SetScript("OnLeave", function() GameTooltip:Hide() end)
        UI.rows[i] = row
    end

    local up = CreateFrame("Button", nil, tbl)
    up:SetSize(22, 22)
    up:SetPoint("TOPRIGHT", -5, -24)
    up:SetNormalTexture("Interface\\Buttons\\UI-ScrollBar-ScrollUpButton-Up")
    up:SetPushedTexture("Interface\\Buttons\\UI-ScrollBar-ScrollUpButton-Down")
    up:SetHighlightTexture("Interface\\Buttons\\UI-ScrollBar-ScrollUpButton-Highlight", "ADD")
    up:SetScript("OnClick", function() offset = offset - VISIBLE_ROWS; Refresh() end)
    local down = CreateFrame("Button", nil, tbl)
    down:SetSize(22, 22)
    down:SetPoint("BOTTOMRIGHT", -5, 6)
    down:SetNormalTexture("Interface\\Buttons\\UI-ScrollBar-ScrollDownButton-Up")
    down:SetPushedTexture("Interface\\Buttons\\UI-ScrollBar-ScrollDownButton-Down")
    down:SetHighlightTexture("Interface\\Buttons\\UI-ScrollBar-ScrollDownButton-Highlight", "ADD")
    down:SetScript("OnClick", function() offset = offset + VISIBLE_ROWS; Refresh() end)
end

local function Build()
    if win then return end
    win = B.Dialog("PvPCompassRanking", W, H, T("Ranking PvP de hermandad"))
    win:Hide()
    if UISpecialFrames then table.insert(UISpecialFrames, "PvPCompassRanking") end

    UI.countText = win:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    UI.countText:SetPoint("TOPRIGHT", -40, -22)

    UI.periodButtons = {}
    local periods = { { "all", T("Siempre") }, { "mo", T("Este mes") }, { "wk", T("Esta semana") } }
    for i, p in ipairs(periods) do
        local b = B.Button(win, p[2], 104, 22, function()
            state.period = p[1]
            offset = 0
            Refresh()
        end)
        b:SetPoint("TOPLEFT", 20 + (i - 1) * 108, -34)
        Mark(b)
        UI.periodButtons[p[1]] = b
    end

    UI.surnameCheck = B.Check(win, T("Mostrar apellido"), nil,
        function() return ShowSurname() end,
        function(on) ns.db.rankingSurname = on; Refresh() end)
    UI.surnameCheck:SetPoint("TOPLEFT", 356, -32)

    local options = { { value = "", text = T("Clase: todas") } }
    for _, class in ipairs(CLASS_ORDER) do
        options[#options + 1] = { value = class, text = ClassHex(class) .. ClassName(class) .. "|r" }
    end
    UI.classDropdown = B.Dropdown(win, "", 120, options,
        function() return state.class end,
        function(v) state.class = v or ""; offset = 0; Refresh() end)
    UI.classDropdown:SetPoint("TOPRIGHT", -24, -30)

    BuildPodium()
    UI.categoryButtons = {}
    BuildTable()

    UI.backButton = B.Button(win, T("Volver"), 84, 22, function()
        local from = origin
        origin = nil
        win:Hide()
        if from == "history" and ns.ToggleHistory then
            local h = _G.PvPCompassHistory
            if not (h and h:IsShown()) then ns.ToggleHistory() end
        elseif from == "options" and ns.ShowOptions then
            ns.ShowOptions()
        end
    end)
    UI.backButton:SetPoint("TOPRIGHT", -20, -226)
    UI.backButton:Hide()

    UI.noGuild = win:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    UI.noGuild:SetPoint("CENTER", 0, -20)
    UI.noGuild:SetText(T("No estás en una hermandad."))
    UI.noGuild:Hide()

    win:SetScript("OnHide", function() GameTooltip:Hide() end)
end

-- ---------------------------------------------------------------------------
-- Pintado
-- ---------------------------------------------------------------------------
local function CategoryButton(i)
    local b = UI.categoryButtons[i]
    if b then return b end
    b = B.Button(win, "", 80, 22, function(self)
        state.category = self.metric
        state.sort = self.metric
        offset = 0
        Refresh()
    end)
    Mark(b)
    UI.categoryButtons[i] = b
    return b
end

local function HeaderButton(i)
    local h = UI.headers[i]
    if h then return h end
    h = CreateFrame("Button", nil, UI.table)
    h:SetHeight(18)
    h.text = h:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    h.text:SetAllPoints()
    h:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    h:SetScript("OnClick", function(self)
        if self.metric then state.sort = self.metric; offset = 0; Refresh() end
    end)
    h:SetScript("OnEnter", function(self)
        if not self.tip then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(self.tipTitle or "", 1, 0.82, 0)
        GameTooltip:AddLine(self.tip, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    h:SetScript("OnLeave", function() GameTooltip:Hide() end)
    UI.headers[i] = h
    return h
end

-- Columnas de la tabla segun los campos con kills
local function Columns(zoneCols)
    local cols = {
        { label = "#", width = 26 },
        { label = T("Nombre"), width = 150, justify = "LEFT" },
        { label = T("Total"), width = 48, metric = "k",
          tip = T("Incluye tu historial anterior a esta versión; las columnas por zona empiezan a contar ahora.") },
        { label = T("Mundo"), width = 48, metric = "w" },
        { label = "BG", width = 42, metric = "b" },
    }
    for i = 1, math.min(#zoneCols, MAX_ZONE_COLS) do
        local z = zoneCols[i]
        cols[#cols + 1] = { label = Abbrev(z.name), width = 44, metric = z.id, tip = z.name }
    end
    cols[#cols + 1] = { label = T("Muertes"), width = 58, metric = "d" }
    cols[#cols + 1] = { label = "K/D", width = 40, metric = "kd" }
    cols[#cols + 1] = { label = "%", width = 44, metric = "pct",
        tip = T("Victorias / (victorias + muertes)"), tipTitle = T("% victorias") }
    return cols
end

function Refresh()
    if not win or not win:IsShown() then return end
    for p, b in pairs(UI.periodButtons) do b.mark:SetShown(p == state.period) end

    if not ns.RankingStore() then
        UI.noGuild:Show()
        UI.podiumBox:Hide()
        UI.table:Hide()
        for _, b in ipairs(UI.categoryButtons) do b:Hide() end
        UI.countText:SetText("")
        return
    end
    UI.noGuild:Hide()
    UI.podiumBox:Show()
    UI.table:Show()

    local classFilter = (state.class ~= "" and state.class) or nil
    local zoneCols = ns.RankingColumns()

    -- la categoria elegida puede haber desaparecido (sin kills en ese campo)
    local valid = { k = true, w = true, b = true, d = true, kd = true, pct = true }
    for _, z in ipairs(zoneCols) do valid[z.id] = true end
    if not valid[state.category] then state.category = "k" end
    if not valid[state.sort] then state.sort = state.category end

    local everyone = ns.RankingRows(state.period, "k")
    local n = #everyone
    UI.countText:SetText(n == 1 and ns.L("1 jugador", "1 player") or ns.L(n .. " jugadores", n .. " players"))

    -- Podio
    local top = ns.RankingRows(state.period, state.category, classFilter)
    UI.podiumTitle:SetText("Top 5 · " .. CategoryLabel(state.category))
    for place = 1, 5 do
        local p, r = UI.podium[place], top[place]
        p.slot.data = r
        if r then
            p.name:SetText(ClassHex(r.class) .. DisplayName(r) .. "|r")
            p.value:SetText(Format(Value(r, state.category), state.category))
            local coords = CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[r.class]
            if coords then p.icon:SetTexCoord(unpack(coords)) end
            p.icon:Show()
        else
            p.name:SetText("")
            p.value:SetText("")
            p.icon:Hide()
        end
    end

    -- Botones de categoria
    local cats = { { "k", T("Total") }, { "w", T("Mundo") }, { "b", "BG" } }
    for _, z in ipairs(zoneCols) do cats[#cats + 1] = { z.id, z.name } end
    local x, maxX = 20, W - 20 - (UI.backButton:IsShown() and 92 or 0)
    for i, cat in ipairs(cats) do
        local b = CategoryButton(i)
        local width = math.max(56, #cat[2] * 7 + 24)
        if x + width > maxX then
            b:Hide()
        else
            b.metric = cat[1]
            b:SetText(cat[2])
            b:SetWidth(width)
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", x, -226)
            b.mark:SetShown(cat[1] == state.category)
            b:Show()
            x = x + width + 4
        end
    end
    for i = #cats + 1, #UI.categoryButtons do UI.categoryButtons[i]:Hide() end

    -- Encabezados
    local cols = Columns(zoneCols)
    local cx = 8
    for i, col in ipairs(cols) do
        local h = HeaderButton(i)
        h:ClearAllPoints()
        h:SetPoint("TOPLEFT", cx, -6)
        h:SetWidth(col.width)
        h.metric = col.metric
        h.tip, h.tipTitle = col.tip, col.tipTitle or col.label
        h.text:SetJustifyH(col.justify or "CENTER")
        local active = col.metric ~= nil and col.metric == state.sort
        h.text:SetText((active and "|cffffd100" or "|cffc8b89a") .. col.label .. "|r")
        h:Show()
        col.x = cx
        cx = cx + col.width
    end
    for i = #cols + 1, #UI.headers do UI.headers[i]:Hide() end

    -- Filas
    local rows = ns.RankingRows(state.period, state.sort, classFilter)
    local maxOffset = math.max(0, #rows - VISIBLE_ROWS)
    offset = math.max(0, math.min(offset, maxOffset))
    for i, row in ipairs(UI.rows) do
        local idx = offset + i
        local r = rows[idx]
        row.data = r
        if r then
            row.rank:ClearAllPoints()
            row.rank:SetPoint("LEFT", cols[1].x - 8, 0)
            row.rank:SetWidth(cols[1].width)
            row.rank:SetText(idx .. ".")
            row.name:ClearAllPoints()
            row.name:SetPoint("LEFT", cols[2].x - 8, 0)
            row.name:SetWidth(cols[2].width)
            row.name:SetText(ClassHex(r.class) .. DisplayName(r) .. "|r")
            for c = 3, #cols do
                local cell = row.cells[c]
                if not cell then
                    cell = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                    row.cells[c] = cell
                end
                local col = cols[c]
                cell:ClearAllPoints()
                cell:SetPoint("LEFT", col.x - 8, 0)
                cell:SetWidth(col.width)
                local text = Format(Value(r, col.metric), col.metric, r)
                if col.metric == state.sort and col.metric ~= "pct" then text = "|cffffd100" .. text .. "|r" end
                cell:SetText(text)
                cell:Show()
            end
            for c = #cols + 1, #row.cells do if row.cells[c] then row.cells[c]:Hide() end end
            row.bg:SetShown(r.isMe)
            row:Show()
        else
            row:Hide()
        end
    end
end

-- ---------------------------------------------------------------------------
-- Apertura y refresco
-- ---------------------------------------------------------------------------
-- from: "history" u "options" para mostrar "Volver"; nil desde comando o minimapa
function ns.OpenRanking(from)
    Build()
    origin = from
    UI.backButton:SetShown(from ~= nil)
    if C_GuildInfo and C_GuildInfo.GuildRoster then pcall(C_GuildInfo.GuildRoster) end
    if ns.RankingPrune then ns.RankingPrune(time()) end
    if ns.RankingHello then ns.RankingHello() end
    win:Show()
    Refresh()
end

function ns.ToggleRanking()
    if win and win:IsShown() then
        win:Hide()
    else
        ns.OpenRanking()
    end
end

-- Datos nuevos (propios o recibidos): refresco agrupado, como mucho una vez por segundo
local refreshPending = false
function ns.RankingOnData()
    if not win or not win:IsShown() or refreshPending then return end
    refreshPending = true
    C_Timer.After(1, function()
        refreshPending = false
        Refresh()
    end)
end

ns.On("GUILD_ROSTER_UPDATE", function()
    if win and win:IsShown() then
        if ns.RankingPrune then ns.RankingPrune(time()) end
        ns.RankingOnData()
    end
end)

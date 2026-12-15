local ADDON, ns = ...
local UI = ns.UI

local win
local tabs, pages, refreshables = {}, {}, {}

local function Add(page, widget, y)
    widget:SetParent(page)
    widget:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -y)
    refreshables[#refreshables + 1] = widget
end

local function SelectTab(name)
    for key, page in pairs(pages) do
        if key == name then page:Show() else page:Hide() end
    end
    for key, t in pairs(tabs) do t:SetSelected(key == name) end
    if name == "spells" and win.RefreshSpells then win.RefreshSpells() end
end

local function BuildGeneral(page)
    local db = ns.db
    local y = 0
    local function check(text, key, after)
        local c = UI.MakeCheck(page, text,
            function() return db[key] end,
            function(v) db[key] = v; if after then after() end end)
        Add(page, c, y)
        y = y + 28
    end
    check("Mostrar el panel de acción", "showIcon")
    check("Bloquear la posición de los paneles", "locked")
    check("Mostrar la tecla asignada", "showKeybind")
    -- el botón del minimapa guarda el valor invertido
    local mm = UI.MakeCheck(page, "Mostrar el botón del minimapa",
        function() return not db.minimapHide end,
        function(v) db.minimapHide = not v; ns.UpdateMinimapButton() end)
    Add(page, mm, y); y = y + 36

    Add(page, UI.MakeSlider(page, "Tamaño del panel", 0.6, 2, 0.05,
        function() return db.scale end,
        function(v) db.scale = v end,
        function(v) return string.format("%d%%", math.floor(v * 100 + 0.5)) end), y)
    y = y + 50
    Add(page, UI.MakeSlider(page, "Opacidad", 0.3, 1, 0.05,
        function() return db.alpha end,
        function(v) db.alpha = v end,
        function(v) return string.format("%d%%", math.floor(v * 100 + 0.5)) end), y)
    y = y + 56

    local reset = UI.MakeButton(page, "Restablecer posiciones", 190, 26, function() ns.ResetPositions() end)
    reset:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -y)
    local hist = UI.MakeButton(page, "Abrir historial", 190, 26, function()
        win:Hide()                      -- los ajustes se cierran; el historial tiene "Volver"
        ns.OpenHistory(nil, true)
    end)
    hist:SetPoint("TOPLEFT", page, "TOPLEFT", 200, -y)
end

local function BuildPvP(page)
    local db = ns.db
    local y = 0
    local function check(text, key)
        local c = UI.MakeCheck(page, text,
            function() return db[key] end,
            function(v) db[key] = v end)
        Add(page, c, y)
        y = y + 28
    end
    check("Sugerir solo contra jugadores (ignorar mobs)", "onlyPlayers")
    check("Mostrar el panel aunque no haya objetivo", "alwaysShow")
    check("Panel de enemigos cercanos", "showEnemies")
    check("Avisar cuando un enemigo me targetea", "targetAlert")
    check("Sonido en los avisos de enemigos", "enemySound")
    check("Mostrar calaveras de combate en el mapa", "showMapMarks")
    y = y + 8
    Add(page, UI.MakeSlider(page, "Puntos de combo para finalizar", 3, 5, 1,
        function() return db.finisherCP end,
        function(v) db.finisherCP = v end), y)
    y = y + 56

    local note = UI.Text(page, 11, UI.muted)
    note:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -y)
    note:SetWidth(390)
    note:SetJustifyH("LEFT")
    note:SetText("Forever oculta los casteos y bufos enemigos en combate, así que el panel solo usa tu propio estado: forma, sigilo, energía, puntos de combo y cooldowns. Los enemigos cercanos se detectan por las placas de nombre, que deben estar activadas (tecla V).")
end

local function BuildSpells(page)
    local text = UI.Text(page, 12)
    text:SetPoint("TOPLEFT", page, "TOPLEFT", 0, 0)
    text:SetWidth(390)
    text:SetJustifyH("LEFT")
    text:SetSpacing(4)

    local btn = UI.MakeButton(page, "Comprobar de nuevo", 160, 26, function() win.RefreshSpells() end)
    btn:SetPoint("BOTTOMLEFT", page, "BOTTOMLEFT", 0, 0)

    function win.RefreshSpells()
        ns.RefreshSpells()
        local lines = {}
        for _, key in ipairs(ns.spellOrder) do
            local e, def = ns.spells[key], ns.spellDefs[key]
            local mark, extra
            if e and e.known then
                mark, extra = "|cff55ff55✔|r", " " .. tostring(e.name)
            elseif e and e.name then
                mark, extra = "|cff888888–|r", " |cff888888" .. tostring(e.name) .. " (aún no aprendido)|r"
            else
                mark, extra = "|cffff5555✘|r", " |cffff5555no encontrado|r"
            end
            lines[#lines + 1] = mark .. " " .. def.label .. extra
        end
        text:SetText(table.concat(lines, "\n"))
    end
end

local function Build()
    win = CreateFrame("Frame", "PvPCompassOptions", UIParent)
    win:SetSize(440, 470)
    win:SetPoint("CENTER")
    win:SetFrameStrata("DIALOG")
    win:SetMovable(true)
    win:SetClampedToScreen(true)
    win:EnableMouse(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", win.StartMoving)
    win:SetScript("OnDragStop", win.StopMovingOrSizing)
    UI.SkinPanel(win)
    win:Hide()

    local head = win:CreateTexture(nil, "ARTWORK")
    head:SetPoint("TOPLEFT", 1, -1)
    head:SetPoint("TOPRIGHT", -1, -1)
    head:SetHeight(34)
    head:SetColorTexture(0.09, 0.11, 0.14, 1)

    local title = UI.Text(win, 15, UI.accent)
    title:SetPoint("TOPLEFT", 16, -11)
    title:SetText("PvP Compass")
    local ver = UI.Text(win, 11, UI.muted)
    ver:SetPoint("LEFT", title, "RIGHT", 8, -1)
    ver:SetText("v" .. ns.version .. " · druida feral")

    local close = UI.MakeButton(win, "X", 24, 22, function() win:Hide() end)
    close:SetPoint("TOPRIGHT", -8, -7)

    local defs = { { "general", "Ajustes" }, { "pvp", "PvP" }, { "spells", "Hechizos" } }
    for i, d in ipairs(defs) do
        local t = UI.MakeButton(win, d[2], 100, 26, function() SelectTab(d[1]) end)
        t:SetPoint("TOPLEFT", 16 + (i - 1) * 106, -46)
        tabs[d[1]] = t
        local page = CreateFrame("Frame", nil, win)
        page:SetPoint("TOPLEFT", 16, -88)
        page:SetPoint("BOTTOMRIGHT", -16, 16)
        pages[d[1]] = page
    end
    BuildGeneral(pages.general)
    BuildPvP(pages.pvp)
    BuildSpells(pages.spells)

    win:SetScript("OnShow", function()
        for _, w in ipairs(refreshables) do
            if w.Refresh then w:Refresh() end
        end
    end)

    if UISpecialFrames then table.insert(UISpecialFrames, "PvPCompassOptions") end
    SelectTab("general")
end

function ns.ShowOptions()
    if win and not win:IsShown() then win:Show() end
end

function ns.ToggleOptions()
    if not win then return end
    if win:IsShown() then win:Hide() else win:Show() end
end

ns.OnInit(Build)

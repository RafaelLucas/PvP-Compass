local ADDON, ns = ...
local B = ns.Blizz

-- Ventana de ajustes con el aspecto nativo de WoW: categorias a la izquierda y
-- la pagina elegida a la derecha. Las explicaciones van en el tooltip.
local W, H = 780, 560
local COL2_X = 280
local TOP_Y = 70           -- primera fila de contenido bajo el titulo de la pagina
local LABEL_W = 220

local win, catBox, pageBox
local cats, pages, order, refreshables = {}, {}, {}, {}
local current = "general"

local function T(s) return ns.T(s) end

local function Track(w)
    refreshables[#refreshables + 1] = w
    return w
end

local function RefreshAll()
    for _, w in ipairs(refreshables) do
        if w.Refresh then w:Refresh() end
    end
end

local function Pct(v) return string.format("%d%%", math.floor(v * 100 + 0.5)) end
local function PctInt(v) return string.format("%d%%", math.floor(v + 0.5)) end

-- ---------------------------------------------------------------------------
-- Maquetacion de una pagina en dos columnas
-- ---------------------------------------------------------------------------
local function NewPage(key, title, subtitle)
    local p = CreateFrame("Frame", nil, pageBox)
    p:SetAllPoints(pageBox)
    p:Hide()
    local t = p:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    t:SetPoint("TOPLEFT", 18, -16)
    t:SetText(title)
    local s = p:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    s:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -6)
    s:SetWidth(500)
    s:SetJustifyH("LEFT")
    s:SetText(subtitle)
    p.cols = { { x = 18, y = TOP_Y }, { x = COL2_X, y = TOP_Y } }
    pages[key] = p
    return p
end

local function Place(p, col, widget, height, dx)
    local c = p.cols[col]
    widget:SetPoint("TOPLEFT", p, "TOPLEFT", c.x + (dx or 0), -c.y)
    c.y = c.y + height
    return widget
end

local function Header(p, col, text)
    local c = p.cols[col]
    if c.y > TOP_Y then c.y = c.y + 10 end
    local h = p:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    h:SetText(text)
    Place(p, col, h, 20)
end

local function CheckCustom(p, col, text, tip, get, set)
    return Place(p, col, Track(B.Check(p, text, tip, get, set, LABEL_W)), 28)
end

local function Check(p, col, key, text, tip, after)
    local db = ns.db
    return CheckCustom(p, col, text, tip,
        function() return db[key] end,
        function(v)
            db[key] = v
            if after then after() end
        end)
end

local function Slider(p, col, label, minV, maxV, step, get, set, fmt)
    p.cols[col].y = p.cols[col].y + 22  -- hueco para el titulo del deslizador
    return Place(p, col, Track(B.Slider(p, label, minV, maxV, step, get, set, fmt, 220)), 42, 6)
end

local function Dropdown(p, col, label, options, get, set, tip)
    p.cols[col].y = p.cols[col].y + 20  -- hueco para el titulo del desplegable
    -- la textura del desplegable tiene 16 px de margen a la izquierda
    return Place(p, col, Track(B.Dropdown(p, label, 170, options, get, set, tip)), 40, -16)
end

local function PageButton(p, col, text, w, onClick)
    p.cols[col].y = p.cols[col].y + 6
    return Place(p, col, B.Button(p, text, w, 22, onClick), 30, 4)
end

local function Note(p, col, text)
    local fs = p:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    fs:SetWidth(230)
    fs:SetJustifyH("LEFT")
    fs:SetText(text)
    Place(p, col, fs, fs:GetStringHeight() + 6, 4)
    return fs
end

-- ---------------------------------------------------------------------------
-- Paginas
-- ---------------------------------------------------------------------------
local function BuildGeneral()
    local db = ns.db
    local p = NewPage("general", T("General"), T("Idioma, estilo, minimapa, historial y posición de los paneles."))

    Header(p, 1, T("Interfaz"))
    CheckCustom(p, 1, T("Mostrar el botón del minimapa"),
        T("Botón para abrir los ajustes y el historial desde el minimapa."),
        function() return not db.minimapHide end,
        function(v)
            db.minimapHide = not v
            ns.UpdateMinimapButton()
        end)

    Header(p, 1, T("Historial"))
    PageButton(p, 1, T("Abrir historial de combates"), 220, function()
        win:Hide()   -- el historial tiene "Volver" para regresar aqui
        ns.OpenHistory("fights", true)
    end)

    Header(p, 1, T("Posición de los paneles"))
    local lockBtn
    lockBtn = PageButton(p, 1, T("Desbloquear paneles"), 220, function()
        ns.SetLocked(not db.locked)
    end)
    lockBtn.Refresh = function()
        lockBtn:SetText(db.locked and T("Desbloquear paneles") or T("Bloquear paneles"))
    end
    Track(lockBtn)
    Note(p, 1, T("Arrastra el panel de acción, la lista de enemigos y los avisos."))
    PageButton(p, 1, T("Restablecer posiciones"), 220, function() ns.ResetPositions() end)

    Dropdown(p, 2, T("Idioma"),
        { { value = "es", text = "Español" }, { value = "en", text = "English" } },
        function() return db.language end,
        function(v)
            if v == db.language then return end
            ns.SetLanguage(v)
            ns.Print(v == "en" and "English selected. Reloading interface..." or "Español seleccionado. Recargando la interfaz...")
            C_Timer.After(0.2, function() ReloadUI() end)
        end,
        T("Cambiar el idioma recarga la interfaz."))

    local themes = {}
    for _, key in ipairs(ns.themeOrder) do
        themes[#themes + 1] = { value = key, text = T(ns.themes[key].label) }
    end
    Dropdown(p, 2, T("Estilo de los paneles"), themes,
        function() return db.theme end,
        function(v) ns.ApplyTheme(v) end,
        T("Colores del panel de enemigos, los avisos y el historial."))
end

local function BuildAction()
    local db = ns.db
    local p = NewPage("action", T("Panel de acción"), T("El icono que te sugiere la siguiente habilidad."))

    Header(p, 1, T("Mostrar"))
    Check(p, 1, "showIcon", T("Mostrar el botón de rotación"),
        T("Muestra el icono con la siguiente habilidad recomendada."))
    Check(p, 1, "showKeybind", T("Mostrar la tecla asignada"),
        T("Muestra en el icono la tecla de la barra de acción donde está la habilidad."))
    Check(p, 1, "alwaysShow", T("Mostrar el panel aunque no haya objetivo"),
        T("Si está desactivado, el panel solo aparece con un objetivo hostil o en combate."))
    Check(p, 1, "onlyPlayers", T("Sugerir solo contra jugadores (ignorar mobs)"),
        T("No sugiere habilidades cuando tu objetivo es un PNJ o un monstruo."))

    Header(p, 2, T("Aspecto"))
    Slider(p, 2, T("Tamaño del panel"), 0.6, 2, 0.05,
        function() return db.scale end, function(v) db.scale = v end, Pct)
    Slider(p, 2, T("Opacidad"), 0.3, 1, 0.05,
        function() return db.alpha end, function(v) db.alpha = v end, Pct)

    local cls = ns.ActiveClass and ns.ActiveClass()
    if cls and cls.usesCombo then
        Header(p, 2, T("Combate"))
        Slider(p, 2, T("Puntos de combo para finalizar"), 3, 5, 1,
            function() return db.finisherCP end, function(v) db.finisherCP = v end)
    end
end

-- Placa de ejemplo para colocar el icono de rol: imita la placa de un enemigo de Forever
-- (nombre, hermandad, barra de vida con la cifra, emblema de faccion y nivel).
-- Usa el mismo anclaje que las placas reales (ns.RoleAnchor); el icono se arrastra para afinar.
local previewIcon
function ns.RolePreviewIcon() return previewIcon end

local function BuildRolePreview(p, col)
    local db = ns.db
    local box = B.Box(p)
    box:SetSize(240, 116)
    Place(p, col, box, 122)

    local ex = box:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    ex:SetPoint("TOPLEFT", 8, -6)
    ex:SetText(T("Ejemplo"))

    local bar = CreateFrame("StatusBar", nil, box)
    bar:SetSize(124, 14)
    bar:SetPoint("CENTER", box, "CENTER", 0, -26)
    bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    bar:SetStatusBarColor(0.93, 0.6, 0.78)
    bar:SetMinMaxValues(0, 1)
    bar:SetValue(1)
    local barBg = bar:CreateTexture(nil, "BACKGROUND")
    barBg:SetPoint("TOPLEFT", -1, 1)
    barBg:SetPoint("BOTTOMRIGHT", 1, -1)
    barBg:SetColorTexture(0, 0, 0, 0.8)
    local hp = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    hp:SetPoint("CENTER")
    hp:SetText("2.6mil")

    local guild = box:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    guild:SetPoint("BOTTOM", bar, "TOP", 0, 3)
    guild:SetText("<Amentius Cultui>")
    local name = box:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    name:SetPoint("BOTTOM", guild, "TOP", 0, 1)
    name:SetText("Calcicus Luminicus")
    name:SetTextColor(0.96, 0.55, 0.73)

    local emblem = box:CreateTexture(nil, "ARTWORK")
    emblem:SetSize(18, 18)
    emblem:SetPoint("RIGHT", bar, "LEFT", -2, 0)
    emblem:SetTexture("Interface\\TargetingFrame\\UI-PVP-Horde")
    emblem:SetTexCoord(0.08, 0.58, 0.05, 0.6)

    local lvl = B.Box(box)
    lvl:SetSize(22, 18)
    lvl:SetPoint("LEFT", bar, "RIGHT", 3, 0)
    local lvlText = lvl:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    lvlText:SetPoint("CENTER")
    lvlText:SetText("38")

    -- icono de sanador (el mas grande), arrastrable
    local icon = CreateFrame("Frame", nil, box)
    icon:SetSize(30, 30)
    icon:SetFrameLevel(box:GetFrameLevel() + 5)
    local glow = icon:CreateTexture(nil, "BACKGROUND")
    glow:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
    glow:SetBlendMode("ADD")
    glow:SetVertexColor(0.2, 1, 0.3)
    glow:SetSize(56, 56)
    glow:SetPoint("CENTER")
    local tex = icon:CreateTexture(nil, "ARTWORK")
    tex:SetAllPoints()
    tex:SetTexture(ns.ROLE_TEXTURE)
    tex:SetTexCoord(ns.RoleIconCoords("HEALER"))
    previewIcon = icon

    local fakePlate = { UnitFrame = { name = name, healthBar = bar } }
    local function Position()
        local target, point, rel, x, y = ns.RoleAnchor(fakePlate)
        icon:ClearAllPoints()
        icon:SetPoint(point, target, rel, x, y)
    end
    local function Changed()
        Position()
        RefreshAll()   -- las barras X / Y siguen al arrastre y a los botones
        if ns.RolePlatesRefresh then ns.RolePlatesRefresh() end
    end

    -- arrastre: el desplazamiento se guarda en roleX / roleY, entre -100 y 100
    local limit = ns.ROLE_OFFSET_LIMIT or 100
    local drag
    local function Clamp(v) return math.max(-limit, math.min(limit, math.floor(v + 0.5))) end
    local function ApplyDrag()
        if not drag then return end
        local cx, cy = GetCursorPosition()
        if type(cx) ~= "number" or type(cy) ~= "number" then return end
        local scale = icon:GetEffectiveScale() or 1
        if scale == 0 then scale = 1 end
        db.roleX = Clamp(drag.x + (cx - drag.cx) / scale)
        db.roleY = Clamp(drag.y + (cy - drag.cy) / scale)
        Position()
    end
    icon:EnableMouse(true)
    icon:RegisterForDrag("LeftButton")
    icon:SetScript("OnDragStart", function()
        local cx, cy = GetCursorPosition()
        if type(cx) ~= "number" or type(cy) ~= "number" then return end
        drag = { cx = cx, cy = cy, x = tonumber(db.roleX) or 0, y = tonumber(db.roleY) or 0 }
    end)
    icon:SetScript("OnUpdate", function() if drag then ApplyDrag() end end)
    icon:SetScript("OnDragStop", function()
        ApplyDrag()
        drag = nil
        Changed()
    end)
    icon:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(T("Arrastra el icono para afinar la posición."), 1, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    icon:SetScript("OnLeave", function() GameTooltip:Hide() end)

    -- botones de posicion
    local function SetPos(pos)
        db.rolePos, db.roleX, db.roleY = pos, 0, 0
        Changed()
    end
    p.cols[col].y = p.cols[col].y + 2
    local up = Place(p, col, B.Button(p, T("Arriba"), 76, 22, function() SetPos("top") end), 26)
    local left = B.Button(p, T("Izquierda"), 80, 22, function() SetPos("left") end)
    left:SetPoint("LEFT", up, "RIGHT", 4, 0)
    local right = B.Button(p, T("Derecha"), 76, 22, function() SetPos("right") end)
    right:SetPoint("LEFT", left, "RIGHT", 4, 0)
    Place(p, col, B.Button(p, T("Restablecer"), 110, 22, function() SetPos("top") end), 28)
    local function Px(v) return string.format("%d px", v) end
    Slider(p, col, T("Posición X"), -limit, limit, 1,
        function() return tonumber(db.roleX) or 0 end,
        function(v) db.roleX = v; Position(); if ns.RolePlatesRefresh then ns.RolePlatesRefresh() end end, Px)
    Slider(p, col, T("Posición Y"), -limit, limit, 1,
        function() return tonumber(db.roleY) or 0 end,
        function(v) db.roleY = v; Position(); if ns.RolePlatesRefresh then ns.RolePlatesRefresh() end end, Px)
    Note(p, col, T("Arrastra el icono para afinar la posición. Prueba en el juego con /pvpc rolestest."))

    Track({ Refresh = Position })
    Position()
end

local function BuildEnemies()
    local db = ns.db
    local p = NewPage("enemies", T("Enemigos"), T("Detecta jugadores enemigos por sus placas de nombre (tecla V)."))

    Header(p, 1, T("Panel"))
    Check(p, 1, "showEnemies", T("Panel de enemigos cercanos"),
        T("Lista de jugadores enemigos visibles. Clic en un nombre para marcarlo con calavera."))
    Check(p, 1, "showRoles", T("Mostrar el rol (tanque, sanador o DPS)"),
        T("Icono encima de la placa de cada jugador enemigo. Con \"?\" cuando es una suposición por su clase."),
        function() if ns.RolePlatesRefresh then ns.RolePlatesRefresh() end end)
    Check(p, 1, "guildKillAnnounce", T("Anunciar kills en chat de hermandad"),
        T("Envía un mensaje al chat de hermandad cada vez que ganas un combate."))

    Header(p, 1, T("Avisos"))
    Check(p, 1, "nearbyAlert", T("Avisar cuando aparece un enemigo cerca"),
        T("Aviso en pantalla cuando aparece un jugador enemigo nuevo."))
    Check(p, 1, "targetAlert", T("Avisar cuando un enemigo me targetea"),
        T("Aviso rojo cuando un jugador enemigo te pone como objetivo."))
    Check(p, 1, "enemySound", T("Sonido en los avisos de enemigos"),
        T("Reproduce el sonido de alerta de banda con cada aviso."))
    PageButton(p, 1, T("Mover avisos"), 150, function()
        ns.SetLocked(false)
        if ns.Alert then
            local ac = ns.UI.accent
            ns.Alert(T("Arrastra este aviso donde quieras"), ac[1], ac[2], ac[3])
        end
    end)

    Header(p, 2, T("Posición del icono de rol"))
    BuildRolePreview(p, 2)

    Header(p, 1, T("Consejo"))
    Note(p, 1, T("Activa las placas de nombre (V) para detectar enemigos. Forever oculta sus casteos y bufos en combate; el panel se guía por tu estado y objetivo."))
end

local function BuildPotion()
    local db = ns.db
    local p = NewPage("potion", T("Poción"), T("Aviso en pantalla cuando tu vida baja del límite."))
    Header(p, 1, T("Aviso"))
    Check(p, 1, "potionAlert", T("Avisar poción de salud con poca vida"),
        T("Te recuerda tomar una poción cuando tu vida baja del límite."))
    Slider(p, 1, T("Vida mínima para poción"), 10, 75, 5,
        function() return db.potionThreshold end, function(v) db.potionThreshold = v end, PctInt)
end

local function BuildMap()
    local db = ns.db
    local p = NewPage("map", T("Mapa"), T("Calaveras en el mapa del mundo donde acaba cada combate."))
    local refresh = function() if ns.RefreshMapMarks then ns.RefreshMapMarks() end end

    Header(p, 1, T("Calaveras"))
    Check(p, 1, "showMapMarks", T("Mostrar calaveras de combate en el mapa"),
        T("Verde si ganaste y roja si moriste, en el punto donde acabó el combate."), refresh)
    Check(p, 1, "showWinMarks", T("Mostrar victorias (verde)"), nil, refresh)
    Check(p, 1, "showLossMarks", T("Mostrar derrotas (rojo)"), nil, refresh)

    Dropdown(p, 2, T("Periodo de calaveras"), {
        { value = "all",   text = T("todas") },
        { value = "day",   text = T("últimas 24 h") },
        { value = "week",  text = T("última semana") },
        { value = "month", text = T("último mes") },
    }, function() return db.mapMarkPeriod end, function(v)
        db.mapMarkPeriod = v
        refresh()
    end)
end

local function Summary(w, l)
    local total = w + l
    if total == 0 then return T("sin combates todavía") end
    return string.format(T("Victorias %d · Derrotas %d"), w, l) ..
        "\n" .. string.format("%.1f%% ", w / total * 100) .. T("de victorias")
end

local function BuildHistory()
    local p = NewPage("history", T("Historial"), T("Tus victorias y derrotas contra jugadores y en campos de batalla."))

    Header(p, 1, T("Combates contra jugadores"))
    local fights = Note(p, 1, " \n ")
    PageButton(p, 1, T("Abrir historial de combates"), 220, function()
        win:Hide()   -- el historial tiene "Volver" para regresar aqui
        ns.OpenHistory("fights", true)
    end)

    Header(p, 2, T("Campos de batalla"))
    local bgs = Note(p, 2, " \n ")
    PageButton(p, 2, T("Abrir campos de batalla"), 220, function()
        win:Hide()
        ns.OpenHistory("bg", true)
    end)

    Header(p, 1, T("Ranking de hermandad"))
    Check(p, 1, "rankingShare", T("Compartir mis datos con la hermandad"),
        T("Envía tus números del ranking a la hermandad. Aunque lo desactives, verás y reenviarás los de los demás."))
    PageButton(p, 1, T("Abrir ranking de hermandad"), 220, function()
        win:Hide()
        if ns.OpenRanking then ns.OpenRanking("options") end
    end)

    p.OnShowPage = function()
        fights:SetText(Summary(ns.HistoryTotals()))
        bgs:SetText(Summary(ns.BGTotals()))
    end
end

local function BuildSpells()
    local p = NewPage("spells", T("Hechizos"), T("Habilidades de tu clase que usa el panel de acción."))
    local rows = {}

    local function Row(i)
        local r = rows[i]
        if r then return r end
        r = CreateFrame("Frame", nil, p)
        r:SetSize(500, 22)
        r:SetPoint("TOPLEFT", p, "TOPLEFT", 18, -(TOP_Y + (i - 1) * 24))
        r.icon = r:CreateTexture(nil, "ARTWORK")
        r.icon:SetSize(20, 20)
        r.icon:SetPoint("LEFT")
        r.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        r.name = r:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        r.name:SetPoint("LEFT", r.icon, "RIGHT", 8, 0)
        r.status = r:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        r.status:SetPoint("LEFT", r, "LEFT", 260, 0)
        rows[i] = r
        return r
    end

    p.OnShowPage = function()
        ns.RefreshSpells()
        local cls = ns.ActiveClass and ns.ActiveClass()
        local n = 0
        for _, key in ipairs((cls and cls.spellOrder) or {}) do
            n = n + 1
            local e, def = ns.spells[key], cls.spellDefs[key]
            local r = Row(n)
            r.icon:SetTexture((e and e.icon) or "Interface\\Icons\\INV_Misc_QuestionMark")
            r.name:SetText(def.label)
            if e and e.known then
                r.icon:SetDesaturated(false)
                r.name:SetTextColor(1, 1, 1)
                r.status:SetText("|cff55ff55" .. tostring(e.name) .. "|r")
            elseif e and e.name then
                r.icon:SetDesaturated(true)
                r.name:SetTextColor(0.6, 0.6, 0.6)
                r.status:SetText("|cff888888" .. T("(aún no aprendido)") .. "|r")
            else
                r.icon:SetDesaturated(true)
                r.name:SetTextColor(0.6, 0.6, 0.6)
                r.status:SetText("|cffff5555" .. T("no encontrado") .. "|r")
            end
            r:Show()
        end
        for i = n + 1, #rows do rows[i]:Hide() end
    end

    local btn = B.Button(p, T("Comprobar de nuevo"), 170, 22, function() p.OnShowPage() end)
    btn:SetPoint("BOTTOMLEFT", p, "BOTTOMLEFT", 18, 14)
end

-- ---------------------------------------------------------------------------
-- Categorias
-- ---------------------------------------------------------------------------
local function SelectCategory(key)
    if not pages[key] then key = "general" end
    current = key
    B.CloseMenu()
    for k, p in pairs(pages) do
        if k == key then p:Show() else p:Hide() end
    end
    for k, b in pairs(cats) do
        if k == key then
            b:LockHighlight()
            b.text:SetFontObject(GameFontHighlight)
        else
            b:UnlockHighlight()
            b.text:SetFontObject(GameFontNormal)
        end
    end
    local p = pages[key]
    if p.OnShowPage then p.OnShowPage() end
end

local function AddCategory(key, text)
    local i = #order + 1
    order[i] = key
    local b = CreateFrame("Button", nil, catBox)
    b:SetSize(164, 22)
    b:SetPoint("TOPLEFT", catBox, "TOPLEFT", 8, -10 - (i - 1) * 24)
    b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    b.text = b:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    b.text:SetPoint("LEFT", 8, 0)
    b.text:SetText(text)
    b:SetScript("OnClick", function()
        B.Sound("IG_MAINMENU_OPTION")
        SelectCategory(key)
    end)
    cats[key] = b
end

-- ---------------------------------------------------------------------------
-- Ventana
-- ---------------------------------------------------------------------------
local function Build()
    win = B.Dialog("PvPCompassOptions", W, H, "PvP Compass")
    win:Hide()

    catBox = B.Box(win)
    catBox:SetPoint("TOPLEFT", 22, -34)
    catBox:SetPoint("BOTTOMLEFT", 22, 52)
    catBox:SetWidth(180)

    pageBox = B.Box(win)
    pageBox:SetPoint("TOPLEFT", catBox, "TOPRIGHT", 10, 0)
    pageBox:SetPoint("BOTTOMRIGHT", -22, 52)

    AddCategory("general", T("General"))
    AddCategory("action", T("Panel de acción"))
    AddCategory("enemies", T("Enemigos"))
    AddCategory("potion", T("Poción"))
    AddCategory("map", T("Mapa"))
    AddCategory("history", T("Historial"))
    AddCategory("spells", T("Hechizos"))

    BuildGeneral()
    BuildAction()
    BuildEnemies()
    BuildPotion()
    BuildMap()
    BuildHistory()
    BuildSpells()

    local cls = ns.ActiveClass and ns.ActiveClass()
    local ver = catBox:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    ver:SetPoint("BOTTOMLEFT", 12, 10)
    ver:SetPoint("RIGHT", -8, 0)
    ver:SetJustifyH("LEFT")
    ver:SetText("v" .. ns.version .. ((cls and cls.label) and ("\n" .. cls.label) or ""))

    local close = B.Button(win, T("Cerrar"), 110, 22, function() win:Hide() end)
    close:SetPoint("BOTTOMRIGHT", -22, 18)

    win:SetScript("OnShow", function()
        B.Sound("IG_MAINMENU_OPEN")
        RefreshAll()
        SelectCategory(current)
    end)
    win:SetScript("OnHide", function()
        B.CloseMenu()
        B.Sound("IG_MAINMENU_CLOSE")
    end)

    if UISpecialFrames then table.insert(UISpecialFrames, "PvPCompassOptions") end
end

function ns.RefreshOptions()
    if win then RefreshAll() end
end

function ns.ShowOptions()
    if win and not win:IsShown() then win:Show() end
end

function ns.ToggleOptions()
    if not win then return end
    if win:IsShown() then win:Hide() else win:Show() end
end

ns.OnInit(Build)

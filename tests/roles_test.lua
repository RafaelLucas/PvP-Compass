-- Rol del enemigo: deduccion, memoria y icono en la placa

-- Pone un jugador enemigo en nameplate1 con la clase, nombre y beneficios indicados
local function Enemy(c, class, name, auras, opts)
    opts = opts or {}
    c.__enemy = { class = class, name = name, auras = auras or {} }
    c.UnitExists = function(u) return u == "nameplate1" or u == "player" end
    c.UnitIsPlayer = function() return opts.player ~= false end
    c.UnitCanAttack = function() return opts.attack ~= false end
    c.UnitClass = function(u)
        if u == "nameplate1" then return c.__enemy.class, c.__enemy.class end
        return "Druida", "DRUID"
    end
    c.GetUnitName = function(u) if u == "nameplate1" then return c.__enemy.name end return "Yo Mismo" end
    c.UnitIsUnit = opts.isUnit or function(a, b) return a == b end
    c.C_UnitAuras = { GetAuraDataByIndex = function(u, i)
        if u ~= "nameplate1" then return nil end
        return c.__enemy.auras[i]
    end }
end

local function Ticks(c, n, dt)
    for _ = 1, n or 1 do
        for _, f in ipairs(c.__allFrames) do local fn = f._scripts.OnUpdate if fn then fn(f, dt or 1) end end
    end
end

-- ---------------------------------------------------------------------------
-- Tarea 1: deduccion y memoria
-- ---------------------------------------------------------------------------
test("por clase", function()
    local c = Fresh()
    local ns = c.NS
    eq({ ns.RoleClassDefault("MAGE") }, { "DAMAGER", true })
    eq({ ns.RoleClassDefault("WARRIOR") }, { "DAMAGER", false })
    eq({ ns.RoleClassDefault("PRIEST") }, { "HEALER", false })
    eq(ns.RoleClassDefault("UNKNOWN"), nil)
end)

test("pista por id y por nombre", function()
    local ns = Fresh().NS
    eq({ ns.RoleEvidence("DRUID", nil, 9634) }, { "TANK", false, false })
    eq({ ns.RoleEvidence("PRIEST", "Shadowform", nil) }, { "DAMAGER", true, false })
    eq({ ns.RoleEvidence("SHAMAN", "Presteza de la naturaleza", nil) }, { "HEALER", true, false })
end)

test("pista de otra clase se ignora", function()
    local ns = Fresh().NS
    eq(ns.RoleEvidence("MAGE", nil, 10060), nil)
end)

test("observar talento", function()
    local c = Fresh()
    Enemy(c, "DRUID", "Rok Tal", { { spellId = 17116, name = "Presteza de la naturaleza" } })
    eq({ c.NS.RoleObserve("nameplate1") }, { "HEALER", true })
    eq(c.PvPCompassDB.roles["Rok Tal"], { class = "DRUID", role = "HEALER", sure = true, talent = true, seen = c.time() })
end)

test("basica no pisa talento", function()
    local c = Fresh()
    Enemy(c, "DRUID", "Rok Tal", { { spellId = 17116 } })
    c.NS.RoleObserve("nameplate1")
    c.__enemy.auras = { { spellId = 768 } }
    c.NS.RoleObserve("nameplate1")
    eq({ c.NS.RoleGet("Rok Tal", "DRUID") }, { "HEALER", true })
end)

test("basica sin talento", function()
    local c = Fresh()
    Enemy(c, "DRUID", "Gato Nuevo", { { spellId = 768 } })
    eq({ c.NS.RoleObserve("nameplate1") }, { "DAMAGER", false })
    eq({ c.NS.RoleGet("Gato Nuevo", "DRUID") }, { "DAMAGER", false })
end)

test("talento mas reciente manda", function()
    local c = Fresh()
    Enemy(c, "PRIEST", "Cura Sombra", { { spellId = 14751 } })
    eq({ c.NS.RoleObserve("nameplate1") }, { "HEALER", true })
    c.__enemy.auras = { { name = "Forma de las Sombras" } }
    eq({ c.NS.RoleObserve("nameplate1") }, { "DAMAGER", true })
end)

test("infusion ajena no cuenta", function()
    local c = Fresh()
    Enemy(c, "PRIEST", "Sombrio Prestado", { { spellId = 10060, sourceUnit = "raid3" } },
        { isUnit = function(a, b) return a == b end })
    eq({ c.NS.RoleObserve("nameplate1") }, { "HEALER", false })
    c.__enemy.auras = { { spellId = 10060, sourceUnit = "nameplate1" } }
    eq({ c.NS.RoleObserve("nameplate1") }, { "HEALER", true })
end)

test("aura secreta", function()
    local c = Fresh()
    Enemy(c, "DRUID", "Rok Tal", { { spellId = 17116 } })
    c.NS.RoleObserve("nameplate1")
    c.issecretvalue = function(v) return v == "SECRETO" or v == -7 end
    c.__enemy.auras = { { spellId = -7, name = "SECRETO" } }
    eq({ c.NS.RoleObserve("nameplate1") }, { "HEALER", true })
    Enemy(c, "SHAMAN", "Desconocido Total", { { spellId = -7, name = "SECRETO" } })
    eq({ c.NS.RoleObserve("nameplate1") }, { "HEALER", false })
end)

test("memoria entre sesiones", function()
    local c = Fresh({ roles = { ["Rok Tal"] = { class = "DRUID", role = "HEALER", sure = true, talent = true, seen = 1797811200 } } })
    eq({ c.NS.RoleGet("Rok Tal", "DRUID") }, { "HEALER", true })
    eq({ c.NS.RoleGet("Otro Druida", "DRUID") }, { "HEALER", false })
end)

test("caducidad y limite", function()
    local c = Fresh()
    local now = c.time()
    local store = c.NS.RoleStore()
    store["Viejo Viejo"] = { class = "MAGE", role = "DAMAGER", sure = true, talent = false, seen = now - 61 * 86400 }
    c.NS.RolePrune(now)
    eq(store["Viejo Viejo"], nil, "caducado")
    for i = 1, 2005 do
        store["E" .. i] = { class = "MAGE", role = "DAMAGER", sure = true, talent = false, seen = now - 3000 + i }
    end
    c.NS.RolePrune(now)
    local n = 0
    for _ in pairs(store) do n = n + 1 end
    eq(n, 2000, "limite")
    for i = 1, 5 do eq(store["E" .. i], nil, "borra los mas antiguos") end
    ok(store.E6 and store.E2005, "mantiene los recientes")
end)

-- ---------------------------------------------------------------------------
-- Tarea 2: icono en la placa
-- ---------------------------------------------------------------------------
local function WithPlate(c)
    local plate = c.CreateFrame("Frame", nil, c.UIParent)
    c.C_NamePlate = { GetNamePlateForUnit = function(u) if u == "nameplate1" then return plate end end }
    return plate
end

test("icono al aparecer la placa", function()
    local c = Fresh()
    Enemy(c, "MAGE", "Mago Malo")
    WithPlate(c)
    c.FireEvent("NAME_PLATE_UNIT_ADDED", "nameplate1")
    local f = c.NS.RolePlateFor("nameplate1")
    ok(f and f:IsShown(), "visible")
    eq(f._role, "DAMAGER"); eq(f._sure, true)
    eq(f.icon:GetWidth(), 17)
    eq(f.q:IsShown(), false)
end)

test("sanador posible", function()
    local c = Fresh()
    Enemy(c, "SHAMAN", "Chaman Raro")
    WithPlate(c)
    c.FireEvent("NAME_PLATE_UNIT_ADDED", "nameplate1")
    local f = c.NS.RolePlateFor("nameplate1")
    eq(f._role, "HEALER"); eq(f._sure, false)
    eq(f.icon:GetWidth(), 30)
    eq(f.q:IsShown(), true)
    eq(f.glow:IsShown(), false)
end)

test("sanador seguro", function()
    local c = Fresh()
    Enemy(c, "SHAMAN", "Chaman Cura", { { spellId = 16188 } })
    WithPlate(c)
    c.FireEvent("NAME_PLATE_UNIT_ADDED", "nameplate1")
    local f = c.NS.RolePlateFor("nameplate1")
    eq(f._sure, true)
    eq(f.glow:IsShown(), true)
    eq(f.q:IsShown(), false)
end)

test("al quitar la placa", function()
    local c = Fresh()
    Enemy(c, "MAGE", "Mago Malo")
    WithPlate(c)
    c.FireEvent("NAME_PLATE_UNIT_ADDED", "nameplate1")
    c.FireEvent("NAME_PLATE_UNIT_REMOVED", "nameplate1")
    eq(c.NS.RolePlateFor("nameplate1"):IsShown(), false)
end)

test("no en aliados ni PNJ", function()
    local c = Fresh()
    Enemy(c, "MAGE", "Amigo Bueno", nil, { attack = false })
    WithPlate(c)
    c.FireEvent("NAME_PLATE_UNIT_ADDED", "nameplate1")
    local f = c.NS.RolePlateFor("nameplate1")
    ok(not f or not f:IsShown(), "aliado")
    Enemy(c, "MAGE", "Lobo Feroz", nil, { player = false })
    c.FireEvent("NAME_PLATE_UNIT_ADDED", "nameplate1")
    f = c.NS.RolePlateFor("nameplate1")
    ok(not f or not f:IsShown(), "PNJ")
end)

test("placa reutilizada", function()
    local c = Fresh()
    Enemy(c, "MAGE", "Mago Malo")
    WithPlate(c)
    c.FireEvent("NAME_PLATE_UNIT_ADDED", "nameplate1")
    c.UnitExists = function(u) return u == "player" end
    Ticks(c, 2, 0.6)
    eq(c.NS.RolePlateFor("nameplate1"):IsShown(), false)
end)

test("el repaso actualiza el rol", function()
    local c = Fresh()
    Enemy(c, "DRUID", "Druida Cambia")
    WithPlate(c)
    c.FireEvent("NAME_PLATE_UNIT_ADDED", "nameplate1")
    eq(c.NS.RolePlateFor("nameplate1")._sure, false)
    c.__enemy.auras = { { spellId = 24858 } }
    Ticks(c, 2, 0.6)
    eq(c.NS.RolePlateFor("nameplate1")._role, "DAMAGER")
    eq(c.NS.RolePlateFor("nameplate1")._sure, true)
end)

test("opcion apagada oculta", function()
    local c = Fresh()
    Enemy(c, "MAGE", "Mago Malo")
    WithPlate(c)
    c.FireEvent("NAME_PLATE_UNIT_ADDED", "nameplate1")
    c.PvPCompassDB.showRoles = false
    c.NS.RolePlatesRefresh()
    eq(c.NS.RolePlateFor("nameplate1"):IsShown(), false)
    c.PvPCompassDB.showRoles = true
    c.NS.RolePlatesRefresh()
    eq(c.NS.RolePlateFor("nameplate1"):IsShown(), true)
end)

test("casilla en Ajustes", function()
    local c = Fresh()
    c.NS.ToggleOptions()
    local box
    for _, f in ipairs(c.__allFrames) do
        if f._kind == "CheckButton" and f.label and f.label._text == "Mostrar el rol (tanque, sanador o DPS)" then box = f end
    end
    ok(box, "casilla")
    local before = c.PvPCompassDB.showRoles
    box:Click()
    eq(c.PvPCompassDB.showRoles, not before)
end)

test("diagnostico de roles en /pvpc debug", function()
    local c = Fresh()
    Enemy(c, "PALADIN", "Calcicus Luminicus")
    WithPlate(c)
    c.FireEvent("NAME_PLATE_UNIT_ADDED", "nameplate1")
    c.SlashCmdList.PVPCOMPASS("debug")
    local found
    for _, m in ipairs(c.__chat) do
        if m:find("nameplate1", 1, true) and m:find("Calcicus Luminicus", 1, true) then found = m end
    end
    ok(found, "linea por placa")
    ok(found:find("HEALER", 1, true), "rol: " .. found)
    ok(found:find("icono puesto", 1, true), "estado del icono: " .. found)
end)

test("diagnostico con posicion de placa secreta", function()
    local c = Fresh()
    local SECRET = setmetatable({}, {
        __concat = function() error("secreto: concatenar") end,
        __eq = function() error("secreto: comparar") end,
        __lt = function() error("secreto: comparar") end,
        __le = function() error("secreto: comparar") end,
        __tostring = function() error("secreto: tostring") end,
    })
    c.issecretvalue = function(v) return rawequal(v, SECRET) end
    Enemy(c, "PALADIN", "Calcicus Luminicus")
    local plate = WithPlate(c)
    plate.GetCenter = function() return SECRET, SECRET end
    c.FireEvent("NAME_PLATE_UNIT_ADDED", "nameplate1")
    local okDbg, err = pcall(c.SlashCmdList.PVPCOMPASS, "debug")
    ok(okDbg, "debug no se rompe: " .. tostring(err))
    local roles, plateLine, after
    for _, m in ipairs(c.__chat) do
        if m:find("Roles:", 1, true) then roles = true end
        if m:find("nameplate1", 1, true) then plateLine = m end
        if m:find("Forma/perfil", 1, true) then after = true end
    end
    ok(roles, "linea Roles")
    ok(plateLine and not plateLine:find("error", 1, true), "la placa sale sin errores: " .. tostring(plateLine))
    ok(after, "el diagnostico sigue despues de roles")
end)

test("diagnostico no mide las placas (regiones restringidas)", function()
    local c = Fresh()
    Enemy(c, "PALADIN", "Calcicus Luminicus")
    local plate = WithPlate(c)
    plate.GetCenter = function() error("Action[FrameMeasurement] failed because[Can't measure restricted regions]") end
    c.FireEvent("NAME_PLATE_UNIT_ADDED", "nameplate1")
    local f = c.NS.RolePlateFor("nameplate1")
    f.GetCenter = plate.GetCenter   -- anclado a la placa: tampoco se puede medir
    c.SlashCmdList.PVPCOMPASS("debug")
    for _, m in ipairs(c.__chat) do
        ok(not m:find("restricted", 1, true), "no intenta medir: " .. m)
    end
end)

test("diagnostico pone primero los jugadores", function()
    local c = Fresh()
    Enemy(c, "PALADIN", "Calcicus Luminicus")
    c.UnitExists = function(u) local i = tonumber((u or ""):match("^nameplate(%d+)$")) return u == "player" or (i and i <= 9) end
    c.UnitIsPlayer = function(u) return u == "nameplate9" end
    c.GetUnitName = function(u) if u == "nameplate9" then return "Calcicus Luminicus" end return "Truhana Pirata" end
    c.SlashCmdList.PVPCOMPASS("debug")
    local found, npcSummary
    for _, m in ipairs(c.__chat) do
        if m:find("nameplate9", 1, true) then found = true end
        if m:find("PNJ", 1, true) and m:find("8", 1, true) then npcSummary = true end
    end
    ok(found, "el jugador aparece aunque haya muchos PNJ antes")
    ok(npcSummary, "resumen de placas de PNJ")
end)

test("modo de prueba: icono en todas las placas 60 s", function()
    local c = Fresh()
    Enemy(c, "WARRIOR", "Truhana Pirata", nil, { player = false })
    WithPlate(c)
    c.SlashCmdList.PVPCOMPASS("rolestest")
    local f = c.NS.RolePlateFor("nameplate1")
    ok(f and f:IsShown(), "icono en placa de PNJ durante la prueba")
    eq(f._role, "HEALER"); eq(f._sure, true)
    eq(f.glow:IsShown(), true)
    c.Advance(61)
    Ticks(c, 2, 0.6)
    eq(f:IsShown(), false, "al acabar la prueba vuelve a lo normal")
end)

-- ---------------------------------------------------------------------------
-- Posicion del icono (v0.13.0)
-- ---------------------------------------------------------------------------
local function FullPlate(c)
    local plate = c.CreateFrame("Frame", nil, c.UIParent)
    plate.UnitFrame = c.CreateFrame("Frame", nil, plate)
    plate.UnitFrame.name = plate.UnitFrame:CreateFontString()
    plate.UnitFrame.healthBar = c.CreateFrame("StatusBar", nil, plate.UnitFrame)
    c.C_NamePlate = { GetNamePlateForUnit = function(u) if u == "nameplate1" then return plate end end }
    return plate
end

test("anclaje arriba: encima del nombre", function()
    local c = Fresh()
    local plate = FullPlate(c)
    local target, point, rel, x, y = c.NS.RoleAnchor(plate)
    ok(target == plate.UnitFrame.name, "al nombre")
    eq({ point, rel, x, y }, { "BOTTOM", "TOP", 0, 2 })
end)

test("anclaje izquierda y derecha: por fuera de emblema y nivel", function()
    local c = Fresh({ rolePos = "left", roleX = 5, roleY = -3 })
    local plate = FullPlate(c)
    local target, point, rel, x, y = c.NS.RoleAnchor(plate)
    ok(target == plate.UnitFrame.healthBar, "a la barra")
    eq({ point, rel, x, y }, { "RIGHT", "LEFT", -22 + 5, -3 })
    c.PvPCompassDB.rolePos = "right"
    target, point, rel, x, y = c.NS.RoleAnchor(plate)
    eq({ point, rel, x, y }, { "LEFT", "RIGHT", 28 + 5, -3 })
end)

test("anclaje sin partes de placa: a la placa", function()
    local c = Fresh()
    local plate = c.CreateFrame("Frame", nil, c.UIParent)
    local target, point, rel, x, y = c.NS.RoleAnchor(plate)
    ok(target == plate, "a la placa")
    eq({ point, rel, x, y }, { "BOTTOM", "TOP", 0, 2 })
end)

test("la placa real usa el anclaje elegido", function()
    local c = Fresh({ rolePos = "right" })
    Enemy(c, "MAGE", "Mago Malo")
    local plate = FullPlate(c)
    c.FireEvent("NAME_PLATE_UNIT_ADDED", "nameplate1")
    local f = c.NS.RolePlateFor("nameplate1")
    local pt = f._points[#f._points]
    eq(pt[1], "LEFT"); ok(pt[2] == plate.UnitFrame.healthBar, "barra"); eq(pt[3], "RIGHT"); eq(pt[4], 28)
end)

test("el posible se ve mas", function()
    local c = Fresh()
    Enemy(c, "SHAMAN", "Chaman Raro")
    WithPlate(c)
    c.FireEvent("NAME_PLATE_UNIT_ADDED", "nameplate1")
    local f = c.NS.RolePlateFor("nameplate1")
    eq(f.icon._alpha, 0.7)
end)

local function OptionsButton(c, text)
    for _, f in ipairs(c.__allFrames) do
        if f._kind == "Button" and f._text == text and f._scripts.OnClick then return f end
    end
end

test("ajustes: botones de posicion y restablecer", function()
    local c = Fresh()
    c.NS.ToggleOptions()
    local refreshed = 0
    local orig = c.NS.RolePlatesRefresh
    c.NS.RolePlatesRefresh = function() refreshed = refreshed + 1; orig() end
    c.PvPCompassDB.roleX, c.PvPCompassDB.roleY = 10, 10
    OptionsButton(c, "Izquierda"):Click()
    eq(c.PvPCompassDB.rolePos, "left"); eq(c.PvPCompassDB.roleX, 0); eq(c.PvPCompassDB.roleY, 0)
    OptionsButton(c, "Derecha"):Click()
    eq(c.PvPCompassDB.rolePos, "right")
    c.PvPCompassDB.roleX = 7
    OptionsButton(c, "Restablecer"):Click()
    eq(c.PvPCompassDB.rolePos, "top"); eq(c.PvPCompassDB.roleX, 0)
    ok(refreshed >= 3, "actualiza las placas")
end)

test("ajustes: arrastrar el icono del ejemplo", function()
    local c = Fresh()
    c.NS.ToggleOptions()
    local icon = c.NS.RolePreviewIcon()
    ok(icon, "icono del ejemplo")
    c.__cursor = { 100, 100 }
    icon:Fire("OnDragStart")
    c.__cursor = { 130, 90 }
    icon:Fire("OnUpdate", 0.1)
    icon:Fire("OnDragStop")
    eq(c.PvPCompassDB.roleX, 30); eq(c.PvPCompassDB.roleY, -10)
    c.__cursor = { 100, 100 }
    icon:Fire("OnDragStart")
    c.__cursor = { 400, 100 }
    icon:Fire("OnDragStop")
    eq(c.PvPCompassDB.roleX, 100, "limite")
end)

test("coordenadas de la textura de roles (cuadros de 67/256)", function()
    local ns = Fresh().NS
    local a, b = 0.26171875, 0.5234375
    eq({ ns.RoleIconCoords("TANK") }, { 0, a, a, b })
    eq({ ns.RoleIconCoords("HEALER") }, { a, b, 0, a })
    eq({ ns.RoleIconCoords("DAMAGER") }, { a, b, a, b })
end)

local function SliderByTitle(c, prefix)
    for _, f in ipairs(c.__allFrames) do
        if f._kind == "FontString" and type(f._text) == "string" and f._text:sub(1, #prefix) == prefix
            and f._parent and f._parent._kind == "Slider" then
            return f._parent
        end
    end
end

test("ajustes: barras de posicion X e Y", function()
    local c = Fresh()
    c.NS.ToggleOptions()
    local sx, sy = SliderByTitle(c, "Posición X"), SliderByTitle(c, "Posición Y")
    ok(sx and sy, "dos barras")
    sx:SetValue(25)
    sy:SetValue(-12)
    eq(c.PvPCompassDB.roleX, 25); eq(c.PvPCompassDB.roleY, -12)
    -- el arrastre mueve las barras
    local icon = c.NS.RolePreviewIcon()
    c.__cursor = { 0, 0 }
    icon:Fire("OnDragStart")
    c.__cursor = { 10, 10 }
    icon:Fire("OnDragStop")
    eq(c.PvPCompassDB.roleX, 35)
    eq(sx:GetValue(), 35, "la barra X sigue al arrastre")
    eq(sy:GetValue(), -2, "la barra Y sigue al arrastre")
    -- y los botones las ponen a cero
    OptionsButton(c, "Derecha"):Click()
    eq(sx:GetValue(), 0)
end)

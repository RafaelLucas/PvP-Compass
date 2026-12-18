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

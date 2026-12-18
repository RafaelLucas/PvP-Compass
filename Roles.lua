local ADDON, ns = ...

-- ===========================================================================
-- Rol del enemigo (tanque, sanador o DPS)
-- Se deduce de la clase y de los beneficios que se pueden leer, y se recuerda
-- por nombre completo en PvPCompassDB.roles = { [nombre] = { class, role, sure, talent, seen } }.
-- ===========================================================================

local MAX_AGE = 60 * 86400
local MAX_ENTRIES = 2000

-- Sin pistas, lo que se puede decir por la clase
local CLASS_DEFAULT = {
    ROGUE = { "DAMAGER", true }, HUNTER = { "DAMAGER", true }, MAGE = { "DAMAGER", true }, WARLOCK = { "DAMAGER", true },
    WARRIOR = { "DAMAGER", false },
    PRIEST = { "HEALER", false }, PALADIN = { "HEALER", false }, SHAMAN = { "HEALER", false }, DRUID = { "HEALER", false },
}

function ns.RoleClassDefault(class)
    local d = CLASS_DEFAULT[class]
    if not d then return nil, false end
    return d[1], d[2]
end

-- Pistas por beneficio. talent: solo la tiene esa rama (rol seguro); si no, es basica de la clase
-- (rol posible, y nunca pisa un rol deducido por talento). selfOnly: solo cuenta si se la puso el mismo.
local EVIDENCE = {
    { class = "DRUID", role = "DAMAGER", ids = { 768 }, names = { "Forma felina", "Cat Form" } },
    { class = "DRUID", role = "TANK", ids = { 5487, 9634 },
        names = { "Forma de oso", "Forma de oso temible", "Bear Form", "Dire Bear Form" } },
    { class = "DRUID", role = "DAMAGER", talent = true, ids = { 24858 }, names = { "Forma de lechúcico", "Moonkin Form" } },
    { class = "DRUID", role = "HEALER", talent = true, ids = { 17116 }, names = { "Presteza de la naturaleza", "Nature's Swiftness" } },
    { class = "PRIEST", role = "DAMAGER", talent = true, ids = { 15473 }, names = { "Forma de las Sombras", "Shadowform" } },
    { class = "PRIEST", role = "HEALER", talent = true, ids = { 14751 }, names = { "Enfoque interno", "Inner Focus" } },
    { class = "PRIEST", role = "HEALER", talent = true, selfOnly = true, ids = { 10060 }, names = { "Infusión de poder", "Power Infusion" } },
    { class = "WARRIOR", role = "TANK", ids = { 71 }, names = { "Actitud defensiva", "Defensive Stance" } },
    { class = "PALADIN", role = "TANK", ids = { 25780 }, names = { "Furia recta", "Righteous Fury" } },
    { class = "PALADIN", role = "DAMAGER", talent = true, ids = { 20375, 20915, 20918, 20919, 20920 },
        names = { "Sello de orden", "Seal of Command" } },
    { class = "PALADIN", role = "HEALER", talent = true, ids = { 20216 }, names = { "Favor divino", "Divine Favor" } },
    { class = "SHAMAN", role = "DAMAGER", talent = true, ids = { 16166 }, names = { "Dominio elemental", "Elemental Mastery" } },
    { class = "SHAMAN", role = "DAMAGER", talent = true, ids = { 16257, 16277, 16278, 16279, 16280 },
        names = { "Ráfaga de golpes", "Flurry" } },
    { class = "SHAMAN", role = "HEALER", talent = true, ids = { 16188 }, names = { "Presteza de la naturaleza", "Nature's Swiftness" } },
}

-- Indices por clase: id -> pista, nombre en minusculas -> pista
local byId, byName = {}, {}
for _, e in ipairs(EVIDENCE) do
    byId[e.class] = byId[e.class] or {}
    byName[e.class] = byName[e.class] or {}
    for _, id in ipairs(e.ids) do byId[e.class][id] = e end
    for _, n in ipairs(e.names) do byName[e.class][string.lower(n)] = e end
end

function ns.RoleEvidence(class, name, spellId)
    local e = byId[class] and spellId and byId[class][spellId]
    if not e and type(name) == "string" and byName[class] then e = byName[class][string.lower(name)] end
    if not e then return nil end
    return e.role, e.talent and true or false, e.selfOnly and true or false
end

-- ---------------------------------------------------------------------------
-- Memoria
-- ---------------------------------------------------------------------------
local count  -- entradas guardadas (se calcula al podar)

function ns.RoleStore()
    if type(ns.db.roles) ~= "table" then ns.db.roles = {} end
    return ns.db.roles
end

function ns.RolePrune(now)
    local store = ns.RoleStore()
    local list = {}
    for name, rec in pairs(store) do
        if type(rec) ~= "table" or type(rec.seen) ~= "number" or now - rec.seen > MAX_AGE then
            store[name] = nil
        else
            list[#list + 1] = { name = name, seen = rec.seen }
        end
    end
    if #list > MAX_ENTRIES then
        table.sort(list, function(a, b) return a.seen < b.seen end)
        for i = 1, #list - MAX_ENTRIES do store[list[i].name] = nil end
    end
    count = math.min(#list, MAX_ENTRIES)
end

function ns.RoleGet(name, class)
    local rec = name and ns.RoleStore()[name]
    if type(rec) == "table" and rec.class == class and rec.role then
        return rec.role, rec.sure and true or false
    end
    return ns.RoleClassDefault(class)
end

-- ---------------------------------------------------------------------------
-- Lectura de beneficios
-- ---------------------------------------------------------------------------
local function Str(v) if type(v) == "string" and not ns.isSecret(v) then return v end end

-- nombre, id y unidad que lo lanzo del beneficio i (nil si no hay mas)
local function ReadAura(unit, i)
    if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
        local ok, data = pcall(C_UnitAuras.GetAuraDataByIndex, unit, i, "HELPFUL")
        if not ok or ns.isSecret(data) or type(data) ~= "table" then return nil end
        local okF, name, id, src = pcall(function() return data.name, data.spellId, data.sourceUnit end)
        if not okF then return false end
        return true, Str(name), ns.num(id), Str(src)
    elseif UnitBuff then
        local ok, name, _, _, _, _, _, src, _, _, id = pcall(UnitBuff, unit, i)
        if not ok or name == nil then return nil end
        return true, Str(name), ns.num(id), Str(src)
    end
end

local function CastBySelf(src, unit)
    if not src then return false end
    local ok, same = pcall(UnitIsUnit, src, unit)
    return ok and not ns.isSecret(same) and (same == true or same == 1)
end

-- Lee la clase y los beneficios de la unidad, actualiza la memoria y devuelve el rol
function ns.RoleObserve(unit)
    local okC, _, class = pcall(UnitClass, unit)
    if not okC or type(class) ~= "string" or ns.isSecret(class) then return nil, false end

    local bestRole, bestTalent
    for i = 1, 40 do
        local more, auraName, spellId, src = ReadAura(unit, i)
        if more == nil then break end
        if more then
            local role, talent, selfOnly = ns.RoleEvidence(class, auraName, spellId)
            if role and selfOnly and not CastBySelf(src, unit) then role = nil end
            if role then
                if talent then
                    bestRole, bestTalent = role, true
                elseif not bestRole then
                    bestRole = role
                end
            end
        end
    end

    local name = ns.UnitFullName(unit)
    if not name then
        if bestRole then return bestRole, bestTalent and true or false end
        return ns.RoleClassDefault(class)
    end

    local store = ns.RoleStore()
    local rec = store[name]
    if type(rec) ~= "table" or rec.class ~= class then rec = nil end
    if bestRole then
        if bestTalent then
            rec = { class = class, role = bestRole, sure = true, talent = true }
        elseif not (rec and rec.talent) then
            rec = { class = class, role = bestRole, sure = false, talent = false }
        end
    end
    if rec then
        rec.seen = time()
        if store[name] == nil then
            count = (count or 0) + 1
            store[name] = rec
            if count > MAX_ENTRIES then ns.RolePrune(time()) end
        else
            store[name] = rec
        end
    end
    return ns.RoleGet(name, class)
end

ns.OnInit(function()
    ns.RolePrune(time())
end)

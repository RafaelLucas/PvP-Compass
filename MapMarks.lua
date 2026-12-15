local ADDON, ns = ...

-- ---------------------------------------------------------------------------
-- Informacion de hechizos (compatible con la API nueva y la clasica)
-- ---------------------------------------------------------------------------
local function SpellInfo(x)
    if C_Spell and C_Spell.GetSpellInfo then
        local ok, info = pcall(C_Spell.GetSpellInfo, x)
        if ok and type(info) == "table" and info.name then return info end
        return nil
    end
    if GetSpellInfo then
        local ok, name, _, icon, _, _, _, id = pcall(GetSpellInfo, x)
        if ok and name then return { name = name, iconID = icon, spellID = id } end
    end
    return nil
end
ns.SpellInfo = SpellInfo

ns.spells = {}

-- Resuelve cada hechizo: primero por ID (rango 1), luego por nombre.
-- "known" solo es true si el personaje lo tiene aprendido.
function ns.RefreshSpells()
    for key, def in pairs(ns.spellDefs) do
        local entry = { key = key, known = false }
        local name
        for _, id in ipairs(def.ids or {}) do
            local info = SpellInfo(id)
            if info then
                name = info.name
                break
            end
        end
        if not name then
            for _, n in ipairs(def.names or {}) do
                if SpellInfo(n) then
                    name = n
                    break
                end
            end
        end
        entry.name = name
        if name then
            local info = SpellInfo(name)
            if info then
                entry.known = true
                entry.id = info.spellID
                entry.icon = info.iconID or info.originalIconID
            end
        end
        ns.spells[key] = entry
    end
end

ns.OnInit(ns.RefreshSpells)
for _, ev in ipairs({ "SPELLS_CHANGED", "PLAYER_LEVEL_UP", "LEARNED_SPELL_IN_SKILL_LINE", "PLAYER_ENTERING_WORLD" }) do
    ns.On(ev, function() ns.RefreshSpells() end)
end

-- ---------------------------------------------------------------------------
-- Lectura segura del estado (cualquier cosa puede ser un valor secreto en combate)
-- ---------------------------------------------------------------------------
function ns.SpellReady(entry)
    if not entry or not entry.id then return false, 0, 0 end
    local start, dur
    if C_Spell and C_Spell.GetSpellCooldown then
        local ok, info = pcall(C_Spell.GetSpellCooldown, entry.id)
        if ok and type(info) == "table" then start, dur = info.startTime, info.duration end
    elseif GetSpellCooldown then
        local ok, s, d = pcall(GetSpellCooldown, entry.id)
        if ok then start, dur = s, d end
    end
    start, dur = ns.num(start), ns.num(dur)
    if not dur or not start then return true, 0, 0 end -- no legible: asumimos listo
    if dur <= 1.6 then return true, start, dur end   -- solo el cooldown global
    return false, start, dur
end

function ns.SpellUsable(entry)
    if not entry or not entry.id then return false end
    local ok, usable
    if C_Spell and C_Spell.IsSpellUsable then
        ok, usable = pcall(C_Spell.IsSpellUsable, entry.id)
    elseif IsUsableSpell then
        ok, usable = pcall(IsUsableSpell, entry.id)
    end
    if ok and type(usable) == "boolean" and not ns.isSecret(usable) then return usable end
    return true
end

local function InRange(entry)
    local ok, r
    if C_Spell and C_Spell.IsSpellInRange then
        ok, r = pcall(C_Spell.IsSpellInRange, entry.id, "target")
    elseif IsSpellInRange and entry.name then
        ok, r = pcall(IsSpellInRange, entry.name, "target")
    end
    if not ok or ns.isSecret(r) or r == nil then return nil end
    return (r == true or r == 1)
end

function ns.InMelee()
    for _, key in ipairs({ "claw", "rake", "shred", "ferocious", "pounce", "maul", "bash" }) do
        local e = ns.spells[key]
        if e and e.known and e.id then
            local r = InRange(e)
            if r ~= nil then return r end
        end
    end
    return true -- si no se puede saber, no bloqueamos la sugerencia
end

local function MatchesForm(entry, id, fname)
    if not entry or not entry.name then return false end
    if fname and fname == entry.name then return true end
    if id then
        local info = SpellInfo(id)
        if info and info.name == entry.name then return true end
    end
    return false
end

-- Devuelve "cat", "bear", "other" (viaje, acuatica...) o "none"
function ns.CurrentForm()
    local n = GetNumShapeshiftForms and GetNumShapeshiftForms() or 0
    for i = 1, n do
        local ok, a, b, c, d = pcall(GetShapeshiftFormInfo, i)
        if ok then
            local active, fname, id
            if type(b) == "boolean" then active = b else active = c end
            if type(b) == "string" then fname = b end
            if type(d) == "number" then id = d end
            if active == true then
                if MatchesForm(ns.spells.cat, id, fname) then return "cat" end
                if MatchesForm(ns.spells.bear, id, fname) or MatchesForm(ns.spells.dire, id, fname) then return "bear" end
                return "other"
            end
        end
    end
    return "none"
end

function ns.IsStealthed()
    if IsStealthed then
        local ok, v = pcall(IsStealthed)
        if ok and type(v) == "boolean" and not ns.isSecret(v) then return v end
    end
    return false
end

function ns.GetComboPoints()
    if GetComboPoints then
        local ok, v = pcall(GetComboPoints, "player", "target")
        v = ns.num(v)
        if ok and v then return v end
    end
    if UnitPower and Enum and Enum.PowerType and Enum.PowerType.ComboPoints then
        local ok, v = pcall(UnitPower, "player", Enum.PowerType.ComboPoints)
        v = ns.num(v)
        if ok and v then return v end
    end
    return nil
end

function ns.GetEnergy()
    local t = (Enum and Enum.PowerType and Enum.PowerType.Energy) or 3
    local ok, v = pcall(UnitPower, "player", t)
    v = ns.num(v)
    local ok2, m = pcall(UnitPowerMax, "player", t)
    m = ns.num(m)
    if ok and v then return v, (ok2 and m) or 100 end
    return nil, 100
end

-- ---------------------------------------------------------------------------
-- Seguimiento propio de sangrados y posicion
-- ---------------------------------------------------------------------------
ns.timers = {}
ns.notBehindUntil = 0
ns.behindUntil = 0

function ns.TimerActive(key)
    local t = ns.timers[key]
    return t and t > GetTime() or false
end

ns.On("UNIT_SPELLCAST_SUCCEEDED", function(unit, _, spellID)
    if unit ~= "player" then return end
    local info = SpellInfo(spellID)
    if not info then return end
    for key, dur in pairs(ns.dotDuration) do
        local e = ns.spells[key]
        if e and e.name == info.name then ns.timers[key] = GetTime() + dur end
    end
    -- Un Triturar o Devastar que sale bien confirma que estas a la espalda unos segundos
    for _, key in ipairs({ "shred", "ravage" }) do
        local e = ns.spells[key]
        if e and e.name == info.name then
            ns.notBehindUntil = 0
            ns.behindUntil = GetTime() + 3
        end
    end
end)

ns.On("PLAYER_TARGET_CHANGED", function()
    wipe(ns.timers)
    ns.notBehindUntil = 0
    ns.behindUntil = 0
end)

ns.On("UI_ERROR_MESSAGE", function(_, msg)
    if ERR_NOT_BEHIND_TARGET and msg == ERR_NOT_BEHIND_TARGET then
        ns.notBehindUntil = GetTime() + 2.5
        ns.behindUntil = 0
    end
end)

-- ---------------------------------------------------------------------------
-- Reglas de sugerencia (perfil feral PvP). Se evaluan en orden; la primera que
-- cumple es la accion principal y las siguientes van a la cola.
-- ---------------------------------------------------------------------------
local RULES = {}

RULES.none = {
    { key = "cat", note = "Cambiar a forma felina", test = function() return true end },
}
RULES.other = RULES.none

RULES.bear = {
    { key = "bash", note = "Aturdir",      test = function(s) return s.melee end },
    { key = "maul", note = "Siguiente golpe", test = function(s) return s.melee end },
}

RULES.cat = {
    { key = "prowl",     note = "Entrar en sigilo",
      test = function(s) return not s.stealth and not s.combat end },
    { key = "ravage",    note = "Abrir: por la espalda",
      test = function(s) return s.stealth and s.hasTarget and not s.notBehind end },
    { key = "pounce",    note = "Abrir: aturdir",
      test = function(s) return s.stealth and s.hasTarget end },
    { key = "ferocious", note = "Finalizador",
      test = function(s) return s.cp >= ns.db.finisherCP end },
    { key = "rake",      note = "Sangrado",
      test = function(s) return s.cp < ns.db.finisherCP and not ns.TimerActive("rake") end },
    { key = "shred",     note = "Por la espalda",
      test = function(s) return s.behind end },
    { key = "claw",      note = "Generador",
      test = function() return true end },
}

function ns.Compute()
    if not ns.db or not ns.spells then return nil end
    local db = ns.db
    local s = {}
    s.combat = UnitAffectingCombat("player") and true or false
    s.hasTarget = (UnitExists("target") and UnitCanAttack("player", "target") and not UnitIsDead("target")) and true or false
    s.targetIsPlayer = (s.hasTarget and UnitIsPlayer("target")) and true or false
    s.form = ns.CurrentForm()
    s.stealth = ns.IsStealthed()
    s.cp = ns.GetComboPoints() or 0
    s.energy, s.energyMax = ns.GetEnergy()
    s.melee = s.hasTarget and ns.InMelee() or false
    s.notBehind = GetTime() < (ns.notBehindUntil or 0)

    -- El juego no expone hacia donde mira el objetivo, asi que la espalda se estima:
    --  · confirmada si un Triturar/Devastar acaba de salir bien
    --  · descartada si el juego acaba de decir "debes estar detras"
    --  · improbable si el objetivo te tiene como objetivo (suele estar mirandote)
    s.facingMe = false
    if s.hasTarget then
        local okT, r = pcall(function()
            return UnitExists("targettarget") and UnitIsUnit("targettarget", "player")
        end)
        if okT and not ns.isSecret(r) and r == true then s.facingMe = true end
    end
    s.behindConfirmed = GetTime() < (ns.behindUntil or 0)
    s.behind = s.behindConfirmed or (not s.notBehind and not s.facingMe)

    s.show = (db.alwaysShow or s.hasTarget or s.combat) and true or false
    if db.onlyPlayers and s.hasTarget and not s.targetIsPlayer then s.show = false end

    local rules = RULES[s.form] or RULES.none
    local queue, seen = {}, {}
    if s.show then
        for _, rule in ipairs(rules) do
            local e = ns.spells[rule.key]
            if e and e.known and e.id and not seen[rule.key] then
                local okTest, pass = pcall(rule.test, s)
                if okTest and pass then
                    local ready, start, dur = ns.SpellReady(e)
                    if ready then
                        seen[rule.key] = true
                        queue[#queue + 1] = {
                            key = rule.key, entry = e, note = rule.note,
                            usable = ns.SpellUsable(e), start = start, dur = dur,
                        }
                        if #queue >= 3 then break end
                    end
                end
            end
        end
    end
    return { show = s.show, state = s, queue = queue }
end

-- ---------------------------------------------------------------------------
-- Diagnostico: /pvpc debug
-- ---------------------------------------------------------------------------
function ns.Debug()
    local function line(msg) ns.Print(msg) end
    local _, class = UnitClass("player")
    line("Diagnostico v" .. ns.version .. " · clase: " .. tostring(class))
    line("Forma actual: " .. ns.CurrentForm() .. " · sigilo: " .. tostring(ns.IsStealthed()))
    local e, m = ns.GetEnergy()
    line("Energia: " .. (e and (e .. "/" .. m) or "|cffff5555no legible|r") ..
        " · puntos de combo: " .. tostring(ns.GetComboPoints() or "|cffff5555no legible|r"))
    line("Datos guardados leídos al entrar: " .. (ns.savedLoaded and "sí" or
        "|cffff5555no|r (si ya habías usado el addon, el cliente no está cargando las variables guardadas)"))
    local mapID, mx, my
    if ns.PlayerMapPosition then mapID, mx, my = ns.PlayerMapPosition() end
    line("Mapa: " .. (mapID and (mapID .. " · posición " .. string.format("%.1f, %.1f", mx * 100, my * 100))
        or "|cffff5555sin posición legible|r") .. " · calaveras guardadas: " .. #ns.db.history.marks)
    for _, key in ipairs(ns.spellOrder) do
        local ent = ns.spells[key]
        local def = ns.spellDefs[key]
        local status
        if ent and ent.known then
            local ready = ns.SpellReady(ent)
            status = "|cff55ff55OK|r " .. tostring(ent.name) .. " (id " .. tostring(ent.id) .. ")" ..
                (ready and "" or " |cffffaa33en cooldown|r")
        elseif ent and ent.name then
            status = "|cffaaaaaa no aprendido|r " .. tostring(ent.name)
        else
            status = "|cffff5555no encontrado|r"
        end
        line("  " .. def.label .. ": " .. status)
    end
    local res = ns.Compute()
    if res then
        local s = res.state
        line("Estado: forma=" .. s.form .. " · sigilo=" .. tostring(s.stealth) ..
            " · combate=" .. tostring(s.combat) .. " · objetivo hostil=" .. tostring(s.hasTarget) ..
            " · en melee=" .. tostring(s.melee) .. " · sin espalda=" .. tostring(s.notBehind) ..
            " · te tiene de objetivo=" .. tostring(s.facingMe) .. " · espalda estimada=" .. tostring(s.behind))
    end
    if res and res.queue[1] then
        line("Sugerencia ahora: " .. tostring(res.queue[1].entry.name) .. " (" .. res.queue[1].note .. ")")
    else
        line("Sugerencia ahora: ninguna (¿hay objetivo hostil o estas en combate?)")
    end
end

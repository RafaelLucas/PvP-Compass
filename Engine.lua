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

-- La copia traducida se construye una vez por clase e idioma: se llama varias
-- veces por fotograma y no debe generar tablas nuevas cada vez
local classCache = { key = nil, value = nil }

function ns.ActiveClass()
    local c = ns.playerClass or select(2, UnitClass("player"))
    local cls = (ns.classes and ns.classes[c]) or (ns.classes and ns.classes.DRUID)
    if not cls or not ns.db or ns.db.language ~= "en" then return cls end

    local cacheKey = tostring(c) .. ":en"
    if classCache.key == cacheKey then return classCache.value end

    local copy = {}
    for k, v in pairs(cls) do copy[k] = v end
    copy.spellDefs = {}
    for key, def in pairs(cls.spellDefs or {}) do
        local d = {}
        for k, v in pairs(def) do d[k] = v end
        d.label = def.names and def.names[1] or def.label
        copy.spellDefs[key] = d
    end
    local classNames = {
        DRUID = "Feral Druid", ROGUE = "Rogue", WARRIOR = "Warrior",
        HUNTER = "Hunter", MAGE = "Mage", WARLOCK = "Warlock",
        PRIEST = "Priest", SHAMAN = "Shaman", PALADIN = "Paladin",
    }
    copy.label = classNames[c] or cls.label
    classCache.key, classCache.value = cacheKey, copy
    return copy
end

local function IsSpellLearned(id, name)
    if IsPlayerSpell and id then
        local ok, v = pcall(IsPlayerSpell, id)
        if ok and type(v) == "boolean" and not ns.isSecret(v) and v then return true end
    end
    if IsSpellKnown and id then
        local ok, v = pcall(IsSpellKnown, id)
        if ok and type(v) == "boolean" and not ns.isSecret(v) and v then return true end
    end
    if C_SpellBook and C_SpellBook.IsSpellInSpellBook and id then
        local ok, v = pcall(C_SpellBook.IsSpellInSpellBook, id)
        if ok and type(v) == "boolean" and not ns.isSecret(v) and v then return true end
    end
    if GetSpellInfo and name then
        local ok, n = pcall(GetSpellInfo, name)
        if ok and n then return true end
    end
    return false
end

ns.spells = {}

-- Resuelve cada hechizo de la clase activa: primero por ID (rango 1), luego por nombre.
function ns.RefreshSpells()
    wipe(ns.spells)
    local cls = ns.ActiveClass()
    if not cls then return end
    for key, def in pairs(cls.spellDefs or {}) do
        local entry = { key = key, known = false }
        local name, baseId
        for _, id in ipairs(def.ids or {}) do
            local info = SpellInfo(id)
            if info then
                name = info.name
                baseId = id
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
            local info = SpellInfo(name) or (baseId and SpellInfo(baseId))
            if info then
                entry.id = info.spellID or baseId
                entry.icon = info.iconID or info.originalIconID
                entry.known = IsSpellLearned(entry.id, name) or (baseId and IsSpellLearned(baseId, name)) or false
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

local function AnyInRange(keys, fallback)
    for _, key in ipairs(keys or {}) do
        local e = ns.spells[key]
        if e and e.known and e.id then
            local r = InRange(e)
            if r ~= nil then return r end
        end
    end
    return fallback
end

function ns.InMelee()
    local cls = ns.ActiveClass()
    return AnyInRange(cls and cls.meleeKeys, true)
end

function ns.InRanged()
    local cls = ns.ActiveClass()
    return AnyInRange(cls and cls.rangedKeys, true)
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

-- Devuelve la forma activa ("cat", "bear", "other", "none" en druida; "default" en el resto)
function ns.CurrentForm()
    if ns.playerClass ~= "DRUID" then return "default" end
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

function ns.GetPower(ptype)
    local t = ptype or 3
    local ok, v = pcall(UnitPower, "player", t)
    v = ns.num(v)
    local ok2, m = pcall(UnitPowerMax, "player", t)
    m = ns.num(m)
    if ok and v then return v, (ok2 and m) or 100 end
    return nil, 100
end

function ns.GetEnergy()
    return ns.GetPower((Enum and Enum.PowerType and Enum.PowerType.Energy) or 3)
end

-- ---------------------------------------------------------------------------
-- Seguimiento propio de sangrados/DoTs, bufos propios y posicion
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
    local cls = ns.ActiveClass()
    for key, dur in pairs((cls and cls.dotDuration) or {}) do
        local e = ns.spells[key]
        if e and e.name == info.name then ns.timers[key] = GetTime() + dur end
    end
    for _, key in ipairs({ "shred", "ravage", "backstab", "ambush" }) do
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

local function UnitHasAura(unit, filter, entry)
    if not entry or not entry.name then return false end
    if C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName then
        local ok, data = pcall(C_UnitAuras.GetAuraDataBySpellName, unit, entry.name, filter)
        if ok and type(data) == "table" then return true end
    end
    if AuraUtil and AuraUtil.FindAuraByName then
        local ok, found = pcall(AuraUtil.FindAuraByName, entry.name, unit, filter)
        if ok and not ns.isSecret(found) and found then return true end
    end
    local fn = (filter == "HELPFUL") and UnitBuff or UnitDebuff
    if fn then
        for i = 1, 40 do
            local ok, n = pcall(fn, unit, i)
            if not ok or not n or ns.isSecret(n) then break end
            if n == entry.name then return true end
        end
    end
    return false
end

function ns.TargetHasDebuff(entry)
    return UnitHasAura("target", "HARMFUL", entry)
end

function ns.PlayerHasBuff(entry)
    return UnitHasAura("player", "HELPFUL", entry)
end

-- ---------------------------------------------------------------------------
-- Evaluacion de reglas de la clase activa
-- ---------------------------------------------------------------------------
function ns.Compute()
    local cls = ns.ActiveClass()
    if not ns.db or not ns.spells or not cls then return nil end
    local db = ns.db
    local s = {}
    s.combat = UnitAffectingCombat("player") and true or false
    s.hasTarget = (UnitExists("target") and UnitCanAttack("player", "target") and not UnitIsDead("target")) and true or false
    s.targetIsPlayer = (s.hasTarget and UnitIsPlayer("target")) and true or false
    s.form = ns.CurrentForm()
    s.stealth = ns.IsStealthed()
    s.cp = cls.usesCombo and (ns.GetComboPoints() or 0) or 0
    s.power, s.powerMax = ns.GetPower(cls.powerType)
    s.energy, s.energyMax = s.power, s.powerMax
    s.melee = s.hasTarget and ns.InMelee() or false
    s.ranged = s.hasTarget and ns.InRanged() or false
    s.notBehind = GetTime() < (ns.notBehindUntil or 0)

    s.facingMe = false
    if s.hasTarget then
        local okT, r = pcall(function()
            return UnitExists("targettarget") and UnitIsUnit("targettarget", "player")
        end)
        if okT and not ns.isSecret(r) and r == true then s.facingMe = true end
    end
    s.behindConfirmed = GetTime() < (ns.behindUntil or 0)
    s.behind = s.behindConfirmed or (not s.notBehind and not s.facingMe)

    local buffCache = {}
    s.hasBuff = function(key)
        if buffCache[key] ~= nil then return buffCache[key] end
        local e = ns.spells[key]
        local has = (e and e.known and ns.PlayerHasBuff(e)) and true or false
        buffCache[key] = has
        return has
    end
    s.isUsable = function(key)
        local e = ns.spells[key]
        return (e and e.known and ns.SpellUsable(e)) and true or false
    end

    s.needFaerie = false
    local ff = ns.spells.faerie
    if ff and ff.known and ff.id and s.hasTarget then
        if InRange(ff) ~= false then
            s.needFaerie = not (ns.TimerActive("faerie") or ns.TargetHasDebuff(ff))
        end
    end

    s.show = (db.alwaysShow or s.hasTarget or s.combat) and true or false
    if db.onlyPlayers and s.hasTarget and not s.targetIsPlayer then s.show = false end

    local ruleSet = cls.rules or {}
    local rules = ruleSet[s.form] or ruleSet.default or ruleSet.none or {}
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
    return { show = s.show, state = s, queue = queue, cls = cls }
end

-- ---------------------------------------------------------------------------
-- Diagnostico: /pvpc debug
-- ---------------------------------------------------------------------------
function ns.Debug()
    local L = ns.L
    local function line(msg) ns.Print(msg) end
    local function yesNo(v, noColored)
        if v then return L("sí", "yes") end
        return noColored and ("|cffff5555" .. L("no", "no") .. "|r") or L("no", "no")
    end
    local unreadable = "|cffff5555" .. L("no legible", "unreadable") .. "|r"
    local cls = ns.ActiveClass()
    local _, class = UnitClass("player")
    line(L("Diagnóstico", "Diagnostics") .. " v" .. ns.version .. " · " .. L("clase", "class") .. ": " .. tostring(class) ..
        (cls and (" (" .. cls.label .. ")") or ""))
    -- Como devuelve el cliente el nombre del personaje (para el anuncio de hermandad)
    local function Show(fn, ...)
        if type(fn) ~= "function" then return "—" end
        local function pack(...) return select("#", ...), { ... } end
        local n, res = pack(pcall(fn, ...))
        if not res[1] then return "error" end
        local parts = {}
        for i = 2, n do
            local v = res[i]
            parts[#parts + 1] = ns.isSecret(v) and "<secreto>" or ('"' .. tostring(v) .. '"')
        end
        return #parts > 0 and table.concat(parts, ", ") or "nil"
    end
    line(L("Nombre", "Name") .. ": UnitName=" .. Show(UnitName, "player") ..
        " · UnitFullName=" .. Show(UnitFullName, "player") ..
        " · GetUnitName=" .. Show(GetUnitName, "player", true) ..
        " · " .. L("nivel", "level") .. "=" .. Show(UnitLevel, "player"))
    -- Aviso de pocion: que lee el cliente y por que no avisa
    local ps = ns.PotionState and ns.PotionState() or {}
    local reasons = {
        never = L("aún no se ha comprobado", "not checked yet"),
        off = L("opción desactivada", "option off"),
        dead = L("estás muerto", "you are dead"),
        unreadable = "|cffff5555" .. L("vida no legible", "health unreadable") .. "|r",
        ok = L("vida legible", "health readable"),
    }
    line(L("Vida", "Health") .. ": UnitHealth=" .. Show(UnitHealth, "player") ..
        " · UnitHealthMax=" .. Show(UnitHealthMax, "player") ..
        " · UnitHealthPercent=" .. Show(UnitHealthPercent, "player") ..
        " · " .. L("en combate", "in combat") .. "=" .. Show(UnitAffectingCombat, "player"))
    line(L("Aviso de poción", "Potion alert") .. ": " ..
        (ns.db.potionAlert and L("activado", "on") or L("desactivado", "off")) ..
        " (" .. tostring(ns.db.potionThreshold) .. "%) · " .. L("última comprobación", "last check") .. ": " ..
        tostring(reasons[ps.reason] or ps.reason) .. (ps.pct and string.format(" %.0f%%", ps.pct) or "") ..
        (ps.hpSecret and (" · |cffff5555" .. L("vida oculta", "health hidden") .. "|r") or "") ..
        (ps.time and string.format(" (%s %.0f s)", L("hace", "ago"), GetTime() - ps.time) or ""))
    if ns.radarError then
        line("|cffff5555" .. L("El radar de enemigos se detuvo por un error", "The enemy radar stopped after an error") ..
            ":|r " .. ns.radarError)
    end
    if ns.RolesDiag then
        local okR, res = pcall(ns.RolesDiag)
        if okR then
            for _, l in ipairs(res) do line(l) end
        else
            line("|cffff5555Roles: error en el diagnóstico:|r " .. (ns.isSecret(res) and "<secreto>" or tostring(res)))
        end
    end
    line(L("Forma/perfil", "Form/profile") .. ": " .. ns.CurrentForm() .. " · " .. L("sigilo", "stealth") .. ": " .. tostring(ns.IsStealthed()))
    local p, m = ns.GetPower(cls and cls.powerType)
    line(L("Recurso", "Resource") .. ": " .. (p and (p .. "/" .. m) or unreadable) ..
        (cls and cls.usesCombo and (" · " .. L("puntos de combo", "combo points") .. ": " .. tostring(ns.GetComboPoints() or unreadable)) or ""))
    line(L("Datos guardados leídos al entrar", "Saved data loaded at login") .. ": " .. (ns.savedLoaded and yesNo(true) or
        (yesNo(false, true) .. L(" (si ya habías usado el addon, el cliente no está cargando las variables guardadas)",
            " (if you had used the addon before, the client is not loading saved variables)"))))
    local mapID, mx, my
    if ns.PlayerMapPosition then mapID, mx, my = ns.PlayerMapPosition() end
    line(L("Mapa", "Map") .. ": " .. (mapID and (mapID .. " · " .. L("posición", "position") .. " " .. string.format("%.1f, %.1f", mx * 100, my * 100))
        or ("|cffff5555" .. L("sin posición legible", "no readable position") .. "|r")) ..
        " · " .. L("calaveras guardadas", "saved skulls") .. ": " .. #ns.db.history.marks)
    if ns.MapMarksInfo then
        local mi = ns.MapMarksInfo()
        line(L("Mapa abierto", "Open map") .. ": " .. tostring(ns.MapName and ns.MapName(mi.mapID) or "—") .. " (" .. tostring(mi.mapID or "—") ..
            ") · " .. L("lienzo del mapa", "map canvas") .. ": " .. yesNo(mi.canvas, true) ..
            " · " .. L("calaveras de esta zona", "skulls in this zone") .. ": " .. mi.onMap ..
            " · " .. L("proyectadas desde otras zonas", "projected from other zones") .. ": " .. (mi.projected or 0) ..
            " · " .. L("dibujadas", "drawn") .. ": " .. mi.shown ..
            " · " .. L("opción", "option") .. ": " .. (mi.enabled and L("activada", "on") or L("desactivada", "off")))
        local last = ns.db.history.marks[#ns.db.history.marks]
        if last then
            line(L("Última calavera", "Last skull") .. ": " .. (last.r == "win" and ns.T("Victoria") or ns.T("Derrota")) ..
                L(" contra ", " against ") .. tostring(last.n) .. " " .. ns.T("en") .. " " .. tostring(ns.MapName and ns.MapName(last.m) or "?") ..
                " (" .. L("mapa", "map") .. " " .. tostring(last.m) .. ", " ..
                string.format("%.1f, %.1f", (last.x or 0) * 100, (last.y or 0) * 100) .. ")")
        end
    end
    for _, key in ipairs((cls and cls.spellOrder) or {}) do
        local ent = ns.spells[key]
        local def = cls.spellDefs[key]
        local status
        if ent and ent.known then
            local ready = ns.SpellReady(ent)
            status = "|cff55ff55OK|r " .. tostring(ent.name) .. " (id " .. tostring(ent.id) .. ")" ..
                (ready and "" or (" |cffffaa33" .. L("en cooldown", "on cooldown") .. "|r"))
        elseif ent and ent.name then
            status = "|cffaaaaaa" .. L("no aprendido", "not learned") .. "|r " .. tostring(ent.name)
        else
            status = "|cffff5555" .. ns.T("no encontrado") .. "|r"
        end
        line("  " .. tostring(def and def.label or key) .. ": " .. status)
    end
    local res = ns.Compute()
    if res then
        local s = res.state
        line(L("Estado", "State") .. ": " .. L("forma", "form") .. "=" .. s.form .. " · " .. L("sigilo", "stealth") .. "=" .. tostring(s.stealth) ..
            " · " .. L("combate", "combat") .. "=" .. tostring(s.combat) .. " · " .. L("objetivo hostil", "hostile target") .. "=" .. tostring(s.hasTarget) ..
            " · " .. L("en melee", "in melee") .. "=" .. tostring(s.melee) .. " · " .. L("en rango", "in range") .. "=" .. tostring(s.ranged))
    end
    if res and res.queue[1] then
        local top = res.queue[1]
        line(L("Sugerencia ahora", "Current suggestion") .. ": " .. tostring(top.entry.name) ..
            (top.note and (" (" .. top.note .. ")") or ""))
    else
        line(L("Sugerencia ahora: ninguna (¿hay objetivo hostil o estás en combate?)",
            "Current suggestion: none (do you have a hostile target or are you in combat?)"))
    end
end

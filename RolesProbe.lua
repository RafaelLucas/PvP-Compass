local ADDON, ns = ...

-- ---------------------------------------------------------------------------
-- PRUEBA TEMPORAL (/pvpc roles): que deja leer WoW Forever para deducir el rol
-- de los enemigos. Observa 2 minutos y resume en el chat; el informe queda en
-- PvPCompassDB.rolesProbe. Se quitara cuando exista la funcion de roles.
-- ---------------------------------------------------------------------------

local DURATION = 120
local MAX_PLATES = 40
local MAX_NAMES = 6

local active, stopAt, report
local frame = CreateFrame("Frame")

local function Secret(v) return ns.isSecret(v) end
local function Str(v)
    if type(v) == "string" and not Secret(v) and v ~= "" then return v end
end

local function Inc(t, k) t[k] = (t[k] or 0) + 1 end

local function Enemy(unit)
    local okE, exists = pcall(UnitExists, unit)
    if not okE or not exists or Secret(exists) then return nil end
    local okP, isPlayer = pcall(UnitIsPlayer, unit)
    local okA, canAttack = pcall(UnitCanAttack, "player", unit)
    if not (okP and isPlayer and not Secret(isPlayer)) then return nil end
    if not (okA and canAttack and not Secret(canAttack)) then return nil end
    local name = ns.UnitFullName(unit) or "?"
    local e = report.enemies[name]
    if not e then
        local okC, _, token = pcall(UnitClass, unit)
        e = { class = (okC and Str(token)) or "?", auras = {}, casts = {},
              stats = { auraRead = 0, auraSecret = 0, auraReadCombat = 0, auraSecretCombat = 0,
                        castRead = 0, castSecret = 0, combatSecret = 0 } }
        report.enemies[name] = e
        report.enemyCount = report.enemyCount + 1
    end
    return e, name
end

local function InCombat(unit, e)
    local ok, v = pcall(UnitAffectingCombat, unit)
    if not ok then return nil end
    if Secret(v) then e.stats.combatSecret = e.stats.combatSecret + 1 return nil end
    return v and true or false
end

local function AuraName(unit, i)
    if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
        local ok, data = pcall(C_UnitAuras.GetAuraDataByIndex, unit, i, "HELPFUL")
        if not ok then return "error" end
        if data == nil then return nil end
        if Secret(data) then return "secret" end
        local okN, n = pcall(function() return data.name end)
        if not okN or Secret(n) then return "secret" end
        return n
    end
    if UnitBuff then
        local ok, n = pcall(UnitBuff, unit, i)
        if not ok then return "error" end
        if Secret(n) then return "secret" end
        return n
    end
end

local function ScanUnit(unit)
    local e = Enemy(unit)
    if not e then return end
    local combat = InCombat(unit, e)
    for i = 1, 40 do
        local n = AuraName(unit, i)
        if n == nil or n == "error" then break end
        if n == "secret" then
            if combat then e.stats.auraSecretCombat = e.stats.auraSecretCombat + 1
            else e.stats.auraSecret = e.stats.auraSecret + 1 end
        else
            if combat then e.stats.auraReadCombat = e.stats.auraReadCombat + 1
            else e.stats.auraRead = e.stats.auraRead + 1 end
            e.auras[n] = (combat and "combate" or "fuera")
        end
    end
    for _, fn in ipairs({ UnitCastingInfo, UnitChannelInfo }) do
        if fn then
            local ok, spell = pcall(fn, unit)
            if ok and spell ~= nil then
                if Secret(spell) then e.stats.castSecret = e.stats.castSecret + 1
                elseif Str(spell) then e.stats.castRead = e.stats.castRead + 1; e.casts[spell] = true end
            end
        end
    end
end

local function SpellName(id)
    if Secret(id) then return nil end
    if C_Spell and C_Spell.GetSpellName then
        local ok, n = pcall(C_Spell.GetSpellName, id)
        if ok then return Str(n) end
    end
    if GetSpellInfo then
        local ok, n = pcall(GetSpellInfo, id)
        if ok then return Str(n) end
    end
end

-- ---------------------------------------------------------------------------
-- Eventos
-- ---------------------------------------------------------------------------
local function OnCast(event, unit, _, spellID)
    if type(unit) ~= "string" or Secret(unit) or not unit:match("^nameplate") then return end
    local e = Enemy(unit)
    if not e then return end
    Inc(report.castEvents, event)
    if Secret(spellID) then e.stats.castSecret = e.stats.castSecret + 1 return end
    local n = SpellName(spellID)
    if n then e.casts[n] = true; e.stats.castRead = e.stats.castRead + 1 end
end

local HOSTILE = COMBATLOG_OBJECT_REACTION_HOSTILE or 0x40
local PLAYER = COMBATLOG_OBJECT_TYPE_PLAYER or 0x400
local function OnCombatLog()
    local c = report.combatLog
    c.events = c.events + 1
    if not CombatLogGetCurrentEventInfo then c.noApi = true return end
    local ok, _, sub, _, _, srcName, srcFlags = pcall(CombatLogGetCurrentEventInfo)
    if not ok then c.errors = c.errors + 1 return end
    if Secret(sub) or Secret(srcFlags) or Secret(srcName) then c.secret = c.secret + 1 return end
    if (sub == "SPELL_HEAL" or sub == "SPELL_PERIODIC_HEAL") and type(srcFlags) == "number" and bit and bit.band
        and bit.band(srcFlags, HOSTILE) > 0 and bit.band(srcFlags, PLAYER) > 0 then
        c.hostileHeals = c.hostileHeals + 1
        Inc(c.healers, Str(srcName) or "?")
    end
end

local function OnScore()
    local s = report.score
    s.updates = s.updates + 1
    local okN, n = pcall(GetNumBattlefieldScores)
    if okN and not Secret(n) then s.rows = n end
    if not (okN and type(n) == "number" and n > 0) then return end
    -- valores del API clasico de la primera fila
    local vals = { pcall(GetBattlefieldScore, 1) }
    if vals[1] then
        s.classicCount = #vals - 1
        s.classicSample = {}
        for i = 2, math.min(#vals, 20) do
            local v = vals[i]
            s.classicSample[i - 1] = Secret(v) and "<secreto>" or tostring(v)
        end
    end
    -- API moderno: que campos trae
    if C_PvP and C_PvP.GetScoreInfo then
        local ok, info = pcall(C_PvP.GetScoreInfo, 1)
        if ok and type(info) == "table" then
            s.modernKeys = {}
            for k, v in pairs(info) do
                if type(k) == "string" then
                    s.modernKeys[#s.modernKeys + 1] = k .. "=" .. (Secret(v) and "<secreto>" or tostring(v))
                end
            end
            table.sort(s.modernKeys)
            -- sanacion de todos los enemigos, si existe
            s.healing = {}
            for i = 1, n do
                local okI, row = pcall(C_PvP.GetScoreInfo, i)
                if okI and type(row) == "table" then
                    local hd = row.healingDone
                    local nm = Str(row.name)
                    if nm and hd ~= nil then s.healing[nm] = Secret(hd) and "<secreto>" or hd end
                end
            end
        end
    end
end

-- ---------------------------------------------------------------------------
-- Resumen
-- ---------------------------------------------------------------------------
local function Keys(t, max)
    local out = {}
    for k in pairs(t) do out[#out + 1] = tostring(k) end
    table.sort(out)
    local extra = #out - max
    while #out > max do table.remove(out) end
    local s = table.concat(out, ", ")
    if extra > 0 then s = s .. " (+" .. extra .. ")" end
    return s ~= "" and s or "-"
end

local function Finish()
    active = false
    frame:SetScript("OnUpdate", nil)
    frame:UnregisterAllEvents()
    report.finished = time()
    ns.db.rolesProbe = report

    local P = ns.Print
    P("|cffffd100== Prueba de roles: resultado ==|r")
    P(string.format("Zona: %s · enemigos vistos: %d", report.zone or "?", report.enemyCount))
    local tot = { ar = 0, as = 0, arc = 0, asc = 0, cr = 0, cs = 0 }
    for name, e in pairs(report.enemies) do
        local s = e.stats
        tot.ar, tot.as = tot.ar + s.auraRead, tot.as + s.auraSecret
        tot.arc, tot.asc = tot.arc + s.auraReadCombat, tot.asc + s.auraSecretCombat
        tot.cr, tot.cs = tot.cr + s.castRead, tot.cs + s.castSecret
    end
    P(string.format("Beneficios fuera de combate: %d leídos, %d ocultos", tot.ar, tot.as))
    P(string.format("Beneficios en combate: %d leídos, %d ocultos", tot.arc, tot.asc))
    P(string.format("Lanzamientos: %d leídos, %d ocultos · eventos de lanzamiento: %s",
        tot.cr, tot.cs, Keys(report.castEvents, 4)))
    local c = report.combatLog
    P(string.format("Registro de combate: %s · %d eventos, %d ocultos, %d curaciones enemigas",
        c.registered and "sí" or "no", c.events, c.secret, c.hostileHeals))
    local s = report.score
    if s.updates > 0 then
        P(string.format("Marcador: %d filas · API clásica %s valores · API moderna: %s",
            s.rows or 0, tostring(s.classicCount or "-"), s.modernKeys and "sí" or "no"))
        if s.modernKeys then P("Campos: " .. table.concat(s.modernKeys, ", "):sub(1, 230)) end
    else
        P("Marcador: sin datos (fuera de un campo de batalla o no respondió)")
    end
    local shown = 0
    for name, e in pairs(report.enemies) do
        if shown >= MAX_NAMES then break end
        shown = shown + 1
        P(string.format("· %s (%s) — beneficios: %s — lanza: %s", name, e.class, Keys(e.auras, 3), Keys(e.casts, 3)))
    end
    P("Informe completo guardado. Haz /reload para que se escriba en disco.")
end

local function Start()
    report = {
        started = time(), zone = (GetRealZoneText and GetRealZoneText()) or "?",
        enemies = {}, enemyCount = 0, castEvents = {},
        combatLog = { registered = false, events = 0, secret = 0, errors = 0, hostileHeals = 0, healers = {} },
        score = { updates = 0 },
    }
    local okI, inInstance, itype = pcall(IsInInstance)
    report.instanceType = okI and Str(itype) or "?"
    for _, ev in ipairs({ "NAME_PLATE_UNIT_ADDED", "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_CHANNEL_START",
        "UNIT_SPELLCAST_SUCCEEDED", "UPDATE_BATTLEFIELD_SCORE" }) do
        pcall(frame.RegisterEvent, frame, ev)
    end
    report.combatLog.registered = pcall(frame.RegisterEvent, frame, "COMBAT_LOG_EVENT_UNFILTERED") and true or false
    if okI and inInstance and itype == "pvp" and RequestBattlefieldScoreData then pcall(RequestBattlefieldScoreData) end

    active, stopAt = true, GetTime() + DURATION
    local acc, scoreAcc = 0, 0
    frame:SetScript("OnUpdate", function(_, elapsed)
        acc, scoreAcc = acc + elapsed, scoreAcc + elapsed
        if acc < 0.5 then return end
        acc = 0
        local ok, err = pcall(function()
            for i = 1, MAX_PLATES do ScanUnit("nameplate" .. i) end
        end)
        if not ok then report.scanError = tostring(err) end
        if scoreAcc > 10 and RequestBattlefieldScoreData then
            scoreAcc = 0
            pcall(RequestBattlefieldScoreData)
        end
        if GetTime() >= stopAt then Finish() end
    end)
    ns.Print(string.format("|cffffd100Prueba de roles iniciada|r: %d s observando enemigos. Acércate a jugadores enemigos (mejor dentro y fuera de combate). /pvpc roles otra vez para terminar antes.", DURATION))
end

frame:SetScript("OnEvent", function(_, event, ...)
    if not active then return end
    local ok, err = pcall(function(...)
        if event == "COMBAT_LOG_EVENT_UNFILTERED" then OnCombatLog()
        elseif event == "UPDATE_BATTLEFIELD_SCORE" then OnScore()
        elseif event == "NAME_PLATE_UNIT_ADDED" then ScanUnit(...)
        else OnCast(event, ...) end
    end, ...)
    if not ok then report.eventError = tostring(err) end
end)

function ns.RolesProbeToggle()
    if active then Finish() else Start() end
end

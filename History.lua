local ADDON, ns = ...

-- Registro de combates PvP contra jugadores enemigos.
-- Forever cierra el registro de combate a los addons, asi que:
--   · una DERROTA se detecta por tu muerte y se atribuye al enemigo con el que
--     estabas peleando (tu objetivo o quien te tenia como objetivo)
--   · una VICTORIA se detecta por PARTY_KILL, el mensaje de honor o porque el
--     enemigo con el que peleabas aparece muerto
local ENGAGE_WINDOW = 15   -- segundos que un enemigo cuenta como "peleando contigo"
local WIN_DEDUPE   = 15
local DEATH_DEDUPE = 30
local MAX_LOG      = 300

local engaged, seen, seenByGUID, lastWin = {}, {}, {}, {}
local lastDeath = -999
local acc = 0

local function ReadUnitGUID(unit)
    if not UnitGUID then return nil end
    local ok, guid = pcall(UnitGUID, unit)
    if ok and type(guid) == "string" and not ns.isSecret(guid) then return guid end
end

local function PositionSnapshot()
    if not ns.PlayerMapPosition then return nil end
    local mapID, x, y = ns.PlayerMapPosition()
    if mapID then return { m = mapID, x = x, y = y } end
end

-- ---------------------------------------------------------------------------
-- Datos de una unidad enemiga
-- ---------------------------------------------------------------------------
-- En WoW Forever los nombres son compuestos: el cliente devuelve ("Usoo", "Lala").
-- key mantiene el formato "Usoo-Lala" de siempre para no romper el historial
-- guardado; name es el nombre completo que se muestra y short la primera parte.
local function SetNames(info, name, second)
    info.short = name
    if type(second) == "string" and not ns.isSecret(second) and second ~= "" then
        info.key = name .. "-" .. second
        info.name = name .. " " .. second
    else
        info.key = name
        info.name = name
    end
end

local function InfoFromUnit(unit)
    if not UnitExists(unit) then return nil end
    local ok, hostile = pcall(function() return UnitCanAttack("player", unit) and UnitIsPlayer(unit) end)
    if not ok or ns.isSecret(hostile) or not hostile then return nil end

    local okN, name, realm = pcall(UnitName, unit)
    if not okN or type(name) ~= "string" or ns.isSecret(name) or name == "" then return nil end
    local info = {}
    SetNames(info, name, realm)
    info.guid = ReadUnitGUID(unit)

    local okC, _, class = pcall(UnitClass, unit)
    if okC and type(class) == "string" and not ns.isSecret(class) then info.class = class end

    local okL, lv = pcall(UnitLevel, unit)
    lv = okL and ns.num(lv) or nil
    if lv and lv > 0 then info.level = lv end

    local okG, guild = pcall(GetGuildInfo, unit)
    if okG and type(guild) == "string" and not ns.isSecret(guild) and guild ~= "" then info.guild = guild end

    local okD, dead = pcall(UnitIsDeadOrGhost, unit)
    info.dead = (okD and not ns.isSecret(dead) and dead) and true or false
    if info.dead and UnitIsFeignDeath then
        local okF, fd = pcall(UnitIsFeignDeath, unit)
        if okF and not ns.isSecret(fd) and fd then info.dead = false end
    end
    return info
end

local function InfoFromGUID(guid)
    if type(guid) ~= "string" or ns.isSecret(guid) then return nil end
    local known = seenByGUID[guid]
    if known then return known end
    if not GetPlayerInfoByGUID then return nil end

    local ok, _localizedClass, class, _localizedRace, _race, _sex, name, realm = pcall(GetPlayerInfoByGUID, guid)
    if not ok or type(name) ~= "string" or ns.isSecret(name) or name == "" then return nil end
    local info = { guid = guid }
    SetNames(info, name, realm)
    if type(class) == "string" and not ns.isSecret(class) then info.class = class end
    return info
end

-- ---------------------------------------------------------------------------
-- Guardado
-- ---------------------------------------------------------------------------
local function Record(result, info, how, position, recordedAt)
    local H = ns.db.history
    local o = H.opponents[info.key]
    if not o then
        o = { name = info.name, wins = 0, losses = 0 }
        H.opponents[info.key] = o
    end
    o.name = info.name or o.name
    o.class = info.class or o.class
    o.level = info.level or o.level
    if info.guild then o.guild = info.guild end
    if result == "win" then o.wins = o.wins + 1 else o.losses = o.losses + 1 end
    if ns.RankingOnHistoryResult then ns.RankingOnHistoryResult(result) end
    o.last = recordedAt or time()
    local zone = GetZoneText and GetZoneText() or ""
    if zone ~= "" then o.zone = zone end

    H.log[#H.log + 1] = { t = o.last, r = result, k = info.key, n = info.name, z = zone, h = how }
    if ns.AddMark then ns.AddMark(result, info, position, o.last, how) end
    while #H.log > MAX_LOG do table.remove(H.log, 1) end

    ns.Print((result == "win" and "|cff55ff55" .. ns.T("Victoria") .. "|r" or "|cffff5555" .. ns.T("Derrota") .. "|r") ..
        (ns.db.language == "en" and " against " or " contra ") .. info.name ..
        (info.level and (" (" .. ns.T("Nv") .. " " .. info.level .. ")") or ""))
    if result == "win" and ns.db.guildKillAnnounce and IsInGuild and IsInGuild() then
        local send = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
        if send then
            local levelWord = ns.L("nivel ", "level ")
            local okL, myLevel = pcall(UnitLevel, "player")
            myLevel = okL and ns.num(myLevel) or nil
            local me = ns.PlayerFullName() .. " (" .. levelWord .. (myLevel and myLevel > 0 and myLevel or "??") .. ")"
            local cls = o.class and LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[o.class]
            local lv = levelWord .. (o.level or "??")
            local details = cls and (cls .. ", " .. lv) or lv
            local victim = o.name or info.name
            pcall(send, ns.L(me .. " ha matado a " .. victim .. " (" .. details .. ")",
                me .. " killed " .. victim .. " (" .. details .. ")"), "GUILD")
        end
    end
    if ns.HistoryChanged then ns.HistoryChanged() end
end

local function CountWin(key, fallback, how, position, recordedAt)
    local now = GetTime()
    local info = engaged[key] or seen[key] or fallback
    engaged[key] = nil
    if not info then return end
    if lastWin[key] and now - lastWin[key] < WIN_DEDUPE then return end
    lastWin[key] = now
    Record("win", info, how, position, recordedAt)
end

local function OnPartyKill(killerGUID, victimGUID)
    if type(killerGUID) ~= "string" or ns.isSecret(killerGUID) then return end
    local playerGUID, petGUID = ReadUnitGUID("player"), ReadUnitGUID("pet")
    if killerGUID ~= playerGUID and killerGUID ~= petGUID then return end

    local info = InfoFromGUID(victimGUID)
    if not info then return end
    CountWin(info.key, info, "kill", PositionSnapshot(), time())
end

ns.On("PARTY_KILL", OnPartyKill)

function ns.HistoryTotals()
    local w, l = 0, 0
    for _, o in pairs(ns.db.history.opponents) do
        w = w + (o.wins or 0)
        l = l + (o.losses or 0)
    end
    return w, l
end

function ns.HistoryClear()
    wipe(ns.db.history.opponents)
    wipe(ns.db.history.log)
    wipe(ns.db.history.marks)
    wipe(engaged); wipe(seen); wipe(seenByGUID); wipe(lastWin)
    lastDeath = -999
    if ns.RefreshMapMarks then ns.RefreshMapMarks() end
    if ns.HistoryChanged then ns.HistoryChanged() end
end

-- ---------------------------------------------------------------------------
-- Seguimiento
-- ---------------------------------------------------------------------------
local function Touch(unit, inCombat, targetingMe)
    local info = InfoFromUnit(unit)
    if not info then return end
    local now = GetTime()
    local s = seen[info.key] or {}
    for k, v in pairs(info) do s[k] = v end
    s.lastSeen = now
    seen[info.key] = s
    if s.guid then seenByGUID[s.guid] = s end

    if info.dead then
        local e = engaged[info.key]
        if e and now - e.lastSeen <= ENGAGE_WINDOW then CountWin(info.key, nil, "observed") end
        return
    end
    if inCombat and (unit == "target" or targetingMe) then
        local e = engaged[info.key] or {}
        for k, v in pairs(info) do e[k] = v end
        e.lastSeen = now
        e.targetingMe = targetingMe and true or false
        engaged[info.key] = e
    end
end

local function IsMe(unitToken)
    local ok, r = pcall(UnitIsUnit, unitToken, "player")
    return ok and not ns.isSecret(r) and (r == true or r == 1)
end

local function Tick()
    local now = GetTime()
    local inCombat = UnitAffectingCombat("player") and true or false

    if UnitExists("target") then Touch("target", inCombat, IsMe("targettarget")) end
    for i = 1, 40 do
        local unit = "nameplate" .. i
        if UnitExists(unit) then Touch(unit, inCombat, IsMe(unit .. "target")) end
    end

    for k, e in pairs(engaged) do
        if now - e.lastSeen > 60 then engaged[k] = nil end
    end
    for k, s in pairs(seen) do
        if now - s.lastSeen > 300 then
            if s.guid then seenByGUID[s.guid] = nil end
            seen[k] = nil
        end
    end
end

-- Mensaje de muerte honorable: se busca el nombre entre los enemigos recientes
local function MakePattern(fmt)
    if type(fmt) ~= "string" then return nil end
    local p = fmt:gsub("([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1")
    -- formatos posicionales de algunos idiomas: %1$s / %2$d (el $ ya esta escapado)
    p = p:gsub("%%%d%%%$s", "%%s")
    p = p:gsub("%%%d%%%$d", "%%d")
    p = p:gsub("%%s", "(.+)")
    p = p:gsub("%%d", "%%d+")
    return "^" .. p .. "$"
end

local honorPatterns
local function HonorPatterns()
    if not honorPatterns then
        honorPatterns = {}
        for _, fmt in ipairs({ COMBATLOG_HONORGAIN, COMBATLOG_HONORGAIN_NO_RANK }) do
            local pat = MakePattern(fmt)
            if pat then honorPatterns[#honorPatterns + 1] = pat end
        end
    end
    return honorPatterns
end

-- Busca al enemigo por su nombre exacto (sin reino o con reino)
local function FindByName(list, name, maxAge)
    local now = GetTime()
    for key, e in pairs(list) do
        if (e.name == name or e.short == name or key == name) and (not maxAge or now - e.lastSeen <= maxAge) then
            return key, e
        end
    end
end

ns.On("CHAT_MSG_COMBAT_HONOR_GAIN", function(msg)
    if type(msg) ~= "string" or ns.isSecret(msg) then return end
    local name
    for _, pat in ipairs(HonorPatterns()) do
        name = msg:match(pat)
        if name then break end
    end
    if not name or name == "" then return end

    local key = FindByName(engaged, name, ENGAGE_WINDOW * 2)
    if key then
        CountWin(key, nil, "honor")
        return
    end
    local skey, s = FindByName(seen, name)
    if skey then
        CountWin(skey, s, "honor")
    else
        CountWin(name, { key = name, name = name }, "honor")
    end
end)

ns.On("PLAYER_DEAD", function()
    local now = GetTime()
    if now - lastDeath < DEATH_DEDUPE then return end
    local best, targeted, targetedCount, activeCount
    targetedCount, activeCount = 0, 0
    for _, e in pairs(engaged) do
        if now - e.lastSeen <= ENGAGE_WINDOW then
            activeCount = activeCount + 1
            if not best or e.lastSeen > best.lastSeen then
                best = e
            end
            if e.targetingMe then
                targetedCount = targetedCount + 1
                targeted = e
            end
        end
    end
    if targetedCount == 1 then
        best = targeted
    elseif targetedCount > 1 or activeCount ~= 1 then
        best = nil
    end
    if best then
        lastDeath = now
        Record("loss", best, "targeting", PositionSnapshot(), time())
        wipe(engaged)
    end
end)

-- Una sola vez: el historial guardado antes de la 0.10.3 mostraba solo la
-- primera parte del nombre. El nombre completo se recupera de la clave "Usoo-Lala".
local function MigrateFullNames()
    local H = ns.db.history
    if H.fullNames then return end
    local fullByKey, fullByShort, shortCount = {}, {}, {}
    for key, o in pairs(H.opponents) do
        local first, second = key:match("^([^-]+)-(.+)$")
        if first and o.name == first then
            o.name = first .. " " .. second
        end
        if o.name then
            fullByKey[key] = o.name
            local short = o.name:match("^(%S+)")
            if short then
                shortCount[short] = (shortCount[short] or 0) + 1
                fullByShort[short] = o.name
            end
        end
    end
    for _, e in ipairs(H.log) do
        if e.k and fullByKey[e.k] then e.n = fullByKey[e.k] end
    end
    -- las calaveras no guardan la clave: solo se corrigen si el nombre no es ambiguo
    for _, m in ipairs(H.marks) do
        if m.n and shortCount[m.n] == 1 then m.n = fullByShort[m.n] end
    end
    H.fullNames = true
end

ns.OnInit(function()
    MigrateFullNames()
    local driver = CreateFrame("Frame")
    driver:SetScript("OnUpdate", function(_, elapsed)
        acc = acc + elapsed
        if acc < 0.25 then return end
        acc = 0
        local ok, err = pcall(Tick)
        if not ok then
            driver:SetScript("OnUpdate", nil)
            geterrorhandler()(err)
        end
    end)
end)

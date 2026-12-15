local ADDON, ns = ...

-- Registro de combates PvP contra jugadores enemigos.
-- Forever cierra el registro de combate a los addons, asi que:
--   · una DERROTA se detecta por tu muerte y se atribuye al enemigo con el que
--     estabas peleando (tu objetivo o quien te tenia como objetivo)
--   · una VICTORIA se detecta por el mensaje de muerte honorable o porque el
--     enemigo con el que peleabas aparece muerto
local ENGAGE_WINDOW = 15   -- segundos que un enemigo cuenta como "peleando contigo"
local WIN_DEDUPE   = 15
local DEATH_DEDUPE = 30
local MAX_LOG      = 300

local engaged, seen, lastWin = {}, {}, {}
local lastDeath = -999
local acc = 0

-- ---------------------------------------------------------------------------
-- Datos de una unidad enemiga
-- ---------------------------------------------------------------------------
local function InfoFromUnit(unit)
    if not UnitExists(unit) then return nil end
    local ok, hostile = pcall(function() return UnitCanAttack("player", unit) and UnitIsPlayer(unit) end)
    if not ok or ns.isSecret(hostile) or not hostile then return nil end

    local okN, name, realm = pcall(UnitName, unit)
    if not okN or type(name) ~= "string" or ns.isSecret(name) or name == "" then return nil end
    local info = { name = name }
    if type(realm) == "string" and not ns.isSecret(realm) and realm ~= "" then
        info.key = name .. "-" .. realm
    else
        info.key = name
    end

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

-- ---------------------------------------------------------------------------
-- Guardado
-- ---------------------------------------------------------------------------
local function Record(result, info)
    local H = ns.db.history
    local o = H.opponents[info.key]
    if not o then
        o = { name = info.name, wins = 0, losses = 0 }
        H.opponents[info.key] = o
    end
    o.class = info.class or o.class
    o.level = info.level or o.level
    if info.guild then o.guild = info.guild end
    if result == "win" then o.wins = o.wins + 1 else o.losses = o.losses + 1 end
    o.last = time()
    local zone = GetZoneText and GetZoneText() or ""
    if zone ~= "" then o.zone = zone end

    H.log[#H.log + 1] = { t = o.last, r = result, k = info.key, n = info.name, z = zone }
    if ns.AddMark then ns.AddMark(result, info) end
    while #H.log > MAX_LOG do table.remove(H.log, 1) end

    ns.Print((result == "win" and "|cff55ff55Victoria|r" or "|cffff5555Derrota|r") ..
        " contra " .. info.name .. (info.level and (" (Nv " .. info.level .. ")") or ""))
    if ns.HistoryChanged then ns.HistoryChanged() end
end

local function CountWin(key, fallback)
    local now = GetTime()
    local info = engaged[key] or seen[key] or fallback
    engaged[key] = nil
    if not info then return end
    if lastWin[key] and now - lastWin[key] < WIN_DEDUPE then return end
    lastWin[key] = now
    Record("win", info)
end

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
    wipe(engaged); wipe(lastWin)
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

    if info.dead then
        local e = engaged[info.key]
        if e and now - e.lastSeen <= ENGAGE_WINDOW then CountWin(info.key) end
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
        if now - s.lastSeen > 300 then seen[k] = nil end
    end
end

-- Mensaje de muerte honorable: se busca el nombre entre los enemigos recientes
local function MakePattern(fmt)
    if type(fmt) ~= "string" then return nil end
    local p = fmt:gsub("([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1")
    p = p:gsub("%%s", "(.+)")
    p = p:gsub("%%d", "%%d+")
    return "^" .. p .. "$"
end

ns.On("CHAT_MSG_COMBAT_HONOR_GAIN", function(msg)
    if type(msg) ~= "string" or ns.isSecret(msg) then return end
    local now = GetTime()
    for key, e in pairs(engaged) do
        if now - e.lastSeen <= ENGAGE_WINDOW * 2 and msg:find(e.name, 1, true) then
            CountWin(key)
            return
        end
    end
    for _, fmt in ipairs({ COMBATLOG_HONORGAIN, COMBATLOG_HONORGAIN_NO_RANK }) do
        local pat = MakePattern(fmt)
        local name = pat and msg:match(pat)
        if name then
            local s = seen[name]
            CountWin(name, s or { key = name, name = name })
            return
        end
    end
end)

ns.On("PLAYER_DEAD", function()
    local now = GetTime()
    if now - lastDeath < DEATH_DEDUPE then return end
    local best
    for _, e in pairs(engaged) do
        if now - e.lastSeen <= ENGAGE_WINDOW then
            if not best
                or (e.targetingMe and not best.targetingMe)
                or (e.targetingMe == best.targetingMe and e.lastSeen > best.lastSeen) then
                best = e
            end
        end
    end
    if best then
        lastDeath = now
        Record("loss", best)
        wipe(engaged)
    end
end)

ns.OnInit(function()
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

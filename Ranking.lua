local ADDON, ns = ...

-- ---------------------------------------------------------------------------
-- Ranking PvP de hermandad: datos
--   ranking.me                      contadores propios
--   ranking.guilds[hermandad].players[GUID]  registros de cada miembro (incluido uno mismo)
-- Contadores: { k = kills, d = muertes, w = kills de mundo, b = kills de campo, z = { [instanceID] = kills } }
-- Periodos: all (siempre), mo (mes, "AAAA-MM") y wk (semana ISO, lunes a domingo, "AAAA-Www")
-- ---------------------------------------------------------------------------

local MAX_COUNT = 1000000
local PRUNE_DAYS = 30

local function NewCounters() return { k = 0, d = 0, w = 0, b = 0, z = {} } end

-- Copia saneada de unos contadores (nil si no son validos)
local function CleanCounters(c)
    if type(c) ~= "table" then return nil end
    local out = { z = {} }
    for _, key in ipairs({ "k", "d", "w", "b" }) do
        local v = c[key]
        if v == nil then v = 0 end
        if type(v) ~= "number" or v < 0 or v > MAX_COUNT or v ~= math.floor(v) then return nil end
        out[key] = v
    end
    if c.z ~= nil and type(c.z) ~= "table" then return nil end
    for id, v in pairs(c.z or {}) do
        if type(id) ~= "number" or type(v) ~= "number" or v < 0 or v > MAX_COUNT or v ~= math.floor(v) then return nil end
        out.z[id] = v
    end
    return out
end

-- ---------------------------------------------------------------------------
-- Periodos
-- ---------------------------------------------------------------------------
local function IsLeap(y) return (y % 4 == 0 and y % 100 ~= 0) or y % 400 == 0 end
local function YearDays(y) return IsLeap(y) and 366 or 365 end

-- Semana ISO 8601: el jueves de la semana decide el año
function ns.RankingPeriodIds(epoch)
    local t = date("*t", epoch or time())
    local weekday = (t.wday + 5) % 7          -- 0 = lunes ... 6 = domingo
    local year, yday = t.year, t.yday + (3 - weekday)  -- dia del año del jueves
    if yday < 1 then
        year = year - 1
        yday = yday + YearDays(year)
    elseif yday > YearDays(year) then
        yday = yday - YearDays(year)
        year = year + 1
    end
    local week = math.floor((yday - 1) / 7) + 1
    return string.format("%d-W%02d", year, week), string.format("%d-%02d", t.year, t.month)
end

-- ---------------------------------------------------------------------------
-- Registro propio
-- ---------------------------------------------------------------------------
local function Root()
    local db = ns.db
    db.ranking = db.ranking or {}
    local r = db.ranking
    r.me = r.me or {}
    r.guilds = r.guilds or {}
    return r
end

-- Pone a cero los periodos caducados del registro (propio o ajeno guardado)
local function RollPeriods(rec, weekId, monthId)
    if rec.week ~= weekId then rec.week = weekId; rec.wk = NewCounters() end
    if rec.month ~= monthId then rec.month = monthId; rec.mo = NewCounters() end
end

function ns.RankingMe()
    local me = Root().me
    me.rev = me.rev or 0
    me.all = me.all or NewCounters()
    me.zones = me.zones or {}
    local weekId, monthId = ns.RankingPeriodIds(time())
    me.wk = me.wk or NewCounters()
    me.mo = me.mo or NewCounters()
    RollPeriods(me, weekId, monthId)
    return me
end

-- Zona actual: "bg" + instanceID (puede ser nil si es secreto) + nombre, o "world"
local function CurrentZone()
    local okI, inInstance, itype = pcall(IsInInstance)
    if okI and inInstance and itype == "pvp" and not ns.isSecret(itype) then
        local ok, name, _, _, _, _, _, _, instanceID = pcall(GetInstanceInfo)
        local id = ok and ns.num(instanceID) or nil
        if type(name) ~= "string" or ns.isSecret(name) or name == "" then name = nil end
        return "bg", id, name
    end
    return "world"
end

local function Touch(me)
    me.rev = (me.rev or 0) + 1
    me.updated = time()
    if ns.RankingChanged then ns.RankingChanged() end
end

function ns.RankingAddKill()
    if not ns.db then return end
    local me = ns.RankingMe()
    local kind, id, name = CurrentZone()
    for _, c in ipairs({ me.all, me.wk, me.mo }) do
        c.k = c.k + 1
        if kind == "bg" then
            c.b = c.b + 1
            if id then c.z[id] = (c.z[id] or 0) + 1 end
        else
            c.w = c.w + 1
        end
    end
    if id and name then me.zones[id] = name end
    Touch(me)
end

function ns.RankingAddDeath()
    if not ns.db then return end
    local me = ns.RankingMe()
    for _, c in ipairs({ me.all, me.wk, me.mo }) do c.d = c.d + 1 end
    Touch(me)
end

-- Una sola vez: el total de siempre arranca con el historial existente
function ns.RankingSeed()
    local r = Root()
    if r.seeded then return end
    r.seeded = true
    local me = ns.RankingMe()
    local wins, losses = 0, 0
    for _, o in pairs((ns.db.history and ns.db.history.opponents) or {}) do
        wins = wins + (tonumber(o.wins) or 0)
        losses = losses + (tonumber(o.losses) or 0)
    end
    if wins > 0 or losses > 0 then
        me.all.k = me.all.k + wins
        me.all.d = me.all.d + losses
        me.rev = me.rev + 1
        me.updated = time()
    end
end

-- Resultados del historial: victoria = kill; derrota atribuida = muerte, salvo en
-- campos de batalla, donde cuentan todas las muertes (PLAYER_DEAD) y no se suma dos veces
local function InBattleground() return CurrentZone() == "bg" end

function ns.RankingOnHistoryResult(result)
    if result == "win" then
        ns.RankingAddKill()
    elseif result == "loss" and not InBattleground() then
        ns.RankingAddDeath()
    end
end

ns.On("PLAYER_DEAD", function()
    if ns.db and InBattleground() then ns.RankingAddDeath() end
end)

-- ---------------------------------------------------------------------------
-- Hermandad
-- ---------------------------------------------------------------------------
local function ReadString(v)
    if type(v) == "string" and not ns.isSecret(v) and v ~= "" then return v end
end

local function MyGUID()
    local ok, g = pcall(UnitGUID, "player")
    return ok and ReadString(g) or nil
end

function ns.RankingGuildName()
    if not GetGuildInfo then return nil end
    local ok, name = pcall(GetGuildInfo, "player")
    return ok and ReadString(name) or nil
end

function ns.RankingStore()
    if not ns.db then return nil end
    local g = ns.RankingGuildName()
    if not g then return nil end
    local guilds = Root().guilds
    guilds[g] = guilds[g] or { players = {} }
    guilds[g].players = guilds[g].players or {}
    return guilds[g].players
end

-- Registro propio completo, listo para enviar
function ns.RankingOwnRecord()
    local me = ns.RankingMe()
    local name = ns.UnitFullName and ns.UnitFullName("player") or nil
    local okC, _, class = pcall(UnitClass, "player")
    local okL, level = pcall(UnitLevel, "player")
    return {
        guid = MyGUID(), rev = me.rev, updated = me.updated or time(),
        name = name, short = name and name:match("^(%S+)") or name,
        class = okC and ReadString(class) or nil, level = okL and ns.num(level) or nil,
        week = me.week, month = me.month, all = me.all, wk = me.wk, mo = me.mo, zones = me.zones,
    }
end

-- Valida un registro recibido y devuelve una copia limpia (o nil)
local function ValidName(s, maxLen)
    return type(s) == "string" and #s >= 1 and #s <= maxLen and not s:find("|", 1, true)
end
local function Validate(rec)
    if type(rec) ~= "table" then return nil end
    if type(rec.guid) ~= "string" or not rec.guid:match("^Player%-[%w%-]+$") then return nil end
    local rev = rec.rev
    if type(rev) ~= "number" or rev < 1 or rev ~= math.floor(rev) then return nil end
    if not ValidName(rec.name, 48) then return nil end
    if rec.short ~= nil and not ValidName(rec.short, 48) then return nil end
    if type(rec.class) ~= "string" or not (RAID_CLASS_COLORS and RAID_CLASS_COLORS[rec.class]) then return nil end
    if rec.level ~= nil and (type(rec.level) ~= "number" or rec.level < 1 or rec.level > 200) then return nil end
    if type(rec.week) ~= "string" or not rec.week:match("^%d%d%d%d%-W%d%d$") then return nil end
    if type(rec.month) ~= "string" or not rec.month:match("^%d%d%d%d%-%d%d$") then return nil end
    local all, wk, mo = CleanCounters(rec.all), CleanCounters(rec.wk), CleanCounters(rec.mo)
    if not all or not wk or not mo then return nil end
    local zones = {}
    if rec.zones ~= nil and type(rec.zones) ~= "table" then return nil end
    for id, n in pairs(rec.zones or {}) do
        if type(id) ~= "number" or not ValidName(n, 64) then return nil end
        zones[id] = n
    end
    local updated = tonumber(rec.updated) or 0
    return {
        guid = rec.guid, rev = rev, updated = updated, name = rec.name,
        short = rec.short or rec.name:match("^(%S+)"), class = rec.class, level = rec.level,
        week = rec.week, month = rec.month, all = all, wk = wk, mo = mo, zones = zones,
    }
end

-- Guarda un registro si es mas nuevo que el conocido. Devuelve true si cambio algo.
function ns.RankingMerge(rec)
    local store = ns.RankingStore()
    if not store then return false end
    local clean = Validate(rec)
    if not clean then return false end
    if clean.guid == MyGUID() then
        -- Mi propio registro guardado por otros (p. ej. tras reinstalar): recuperarlo
        local me = ns.RankingMe()
        if clean.rev <= me.rev then return false end
        me.rev, me.updated = clean.rev, clean.updated
        me.all, me.wk, me.mo, me.zones = clean.all, clean.wk, clean.mo, clean.zones
        me.week, me.month = clean.week, clean.month
        RollPeriods(me, ns.RankingPeriodIds(time()))
        if ns.RankingOnData then ns.RankingOnData() end
        return true
    end
    local old = store[clean.guid]
    if old and (old.rev or 0) >= clean.rev then return false end
    clean.seen = old and old.seen or time()
    clean.lastInRoster = old and old.lastInRoster or nil
    store[clean.guid] = clean
    if ns.RankingOnData then ns.RankingOnData() end
    return true
end

-- Lo que conozco: { [GUID] = rev }, incluido el propio
function ns.RankingDigest()
    local out = {}
    local store = ns.RankingStore()
    if not store then return out end
    for guid, rec in pairs(store) do out[guid] = rec.rev end
    local mine = MyGUID()
    if mine then out[mine] = ns.RankingMe().rev end
    return out
end

-- ---------------------------------------------------------------------------
-- Lista de la hermandad y poda
-- ---------------------------------------------------------------------------
local rosterSet   -- nil hasta que la lista de la hermandad se haya leido con miembros

local function ReadRoster()
    if not GetNumGuildMembers or not GetGuildRosterInfo then return nil end
    local ok, n = pcall(GetNumGuildMembers)
    n = ok and ns.num(n) or 0
    if n <= 0 then return nil end
    local set = {}
    for i = 1, n do
        local okR, guid = pcall(function() return select(17, GetGuildRosterInfo(i)) end)
        guid = okR and ReadString(guid) or nil
        if guid then set[guid] = true end
    end
    return next(set) and set or nil
end

function ns.RankingInRoster(guid)
    if not rosterSet then return true end
    return rosterSet[guid] == true or guid == MyGUID()
end

function ns.RankingPrune(epoch)
    epoch = epoch or time()
    local store = ns.RankingStore()
    if not store then return end
    local set = ReadRoster()
    if not set then return end
    rosterSet = set
    local limit = epoch - PRUNE_DAYS * 86400
    for guid, rec in pairs(store) do
        if set[guid] then
            rec.lastInRoster = epoch
        elseif (rec.lastInRoster or rec.seen or epoch) < limit then
            store[guid] = nil
        end
    end
end

-- ---------------------------------------------------------------------------
-- Filas y columnas
-- ---------------------------------------------------------------------------
local ZERO = NewCounters()

local function PeriodCounters(rec, period, weekId, monthId)
    if period == "wk" then return (rec.week == weekId and rec.wk) or ZERO end
    if period == "mo" then return (rec.month == monthId and rec.mo) or ZERO end
    return rec.all or ZERO
end

-- Registros visibles: los guardados que siguen en la hermandad y el propio
local function Visible()
    local store = ns.RankingStore()
    if not store then return {} end
    local list = {}
    local mine = MyGUID()
    for guid, rec in pairs(store) do
        if guid ~= mine and ns.RankingInRoster(guid) then list[#list + 1] = rec end
    end
    local own = ns.RankingOwnRecord()
    own.isMe = true
    own.name = own.name or ns.PlayerFullName()
    own.short = own.short or own.name
    list[#list + 1] = own
    return list
end

-- period: "all" | "mo" | "wk"; metric: "k" | "w" | "b" | "d" | "kd" | "pct" | instanceID
-- pct = victorias / (victorias + muertes), nil si no hay ninguna
function ns.RankingRows(period, metric, classToken)
    local weekId, monthId = ns.RankingPeriodIds(time())
    local rows = {}
    for _, rec in ipairs(Visible()) do
        if not classToken or rec.class == classToken then
            local c = PeriodCounters(rec, period or "all", weekId, monthId)
            local kd = math.floor((c.k / math.max(c.d, 1)) * 10 + 0.5) / 10
            local fights = c.k + c.d
            local pct = fights > 0 and (c.k / fights) or nil
            rows[#rows + 1] = {
                guid = rec.guid, name = rec.name, short = rec.short, class = rec.class, level = rec.level,
                k = c.k, w = c.w, b = c.b, d = c.d, z = c.z or {}, kd = kd, pct = pct, updated = rec.updated,
                isMe = rec.isMe or false,
            }
        end
    end
    local function value(r)
        if type(metric) == "number" then return r.z[metric] or 0 end
        return r[metric or "k"] or 0
    end
    table.sort(rows, function(a, b)
        local va, vb = value(a), value(b)
        if va ~= vb then return va > vb end
        return (a.name or "") < (b.name or "")
    end)
    return rows
end

-- Campos de batalla con kills de alguien: { { id, name }, ... } ordenados por nombre
function ns.RankingColumns()
    local names, me = {}, ns.RankingMe()
    for _, rec in ipairs(Visible()) do
        for id, n in pairs((rec.all and rec.all.z) or {}) do
            if n > 0 and not names[id] then
                local local_ = me.zones[id]
                if not local_ and GetRealZoneText then
                    local ok, z = pcall(GetRealZoneText, id)
                    local_ = ok and ReadString(z) or nil
                end
                names[id] = local_ or (rec.zones and rec.zones[id]) or ("#" .. id)
            end
        end
    end
    local cols = {}
    for id, n in pairs(names) do cols[#cols + 1] = { id = id, name = n } end
    table.sort(cols, function(a, b) return a.name < b.name end)
    return cols
end

ns.OnInit(function()
    ns.RankingSeed()
end)

-- Uso interno de otros archivos del ranking
ns.RankingInternal = {
    NewCounters = NewCounters, CleanCounters = CleanCounters, RollPeriods = RollPeriods, Root = Root,
    MAX_COUNT = MAX_COUNT, PRUNE_DAYS = PRUNE_DAYS,
}

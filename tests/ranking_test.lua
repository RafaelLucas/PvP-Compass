-- Ranking: periodos, contadores propios, almacen de la hermandad, fusion y filas

local MON_2026_12_21 = 1797811200   -- lunes 21-12-2026 00:00 UTC
local SUN_2027_01_03 = 1798977600   -- domingo 03-01-2027 12:00 UTC
local MON_2027_01_04 = 1799020800   -- lunes 04-01-2027 00:00 UTC
local DAY = 86400

local function InWorld(c) c.IsInInstance = function() return false, "none" end end
local function InBG(c, id, name)
    c.IsInInstance = function() return true, "pvp" end
    c.GetInstanceInfo = function() return name or "Garganta Grito de Guerra", "pvp", 0, "", 10, 0, false, id or 489 end
end

-- ---------------------------------------------------------------------------
-- Task 1
-- ---------------------------------------------------------------------------
test("periodos", function()
    local c = Fresh()
    eq({ c.NS.RankingPeriodIds(MON_2026_12_21) }, { "2026-W52", "2026-12" })
    eq({ c.NS.RankingPeriodIds(SUN_2027_01_03) }, { "2026-W53", "2027-01" })
    eq({ c.NS.RankingPeriodIds(MON_2027_01_04) }, { "2027-W01", "2027-01" })
end)

test("kill en mundo", function()
    local c = Fresh()
    InWorld(c)
    c.NS.RankingAddKill(); c.NS.RankingAddKill()
    local me = c.NS.RankingMe()
    eq(me.all.k, 2); eq(me.all.w, 2); eq(me.all.b, 0)
    eq(me.wk.k, 2); eq(me.mo.k, 2); eq(me.rev, 2)
end)

test("kill en campo", function()
    local c = Fresh()
    InBG(c, 489, "Garganta Grito de Guerra")
    c.NS.RankingAddKill()
    local me = c.NS.RankingMe()
    eq(me.all.b, 1); eq(me.all.w, 0); eq(me.all.z[489], 1)
    eq(me.zones[489], "Garganta Grito de Guerra")
end)

test("cambio de semana", function()
    local c = Fresh()
    InWorld(c)
    c.SetClock(SUN_2027_01_03)
    c.NS.RankingAddKill()
    c.SetClock(MON_2027_01_04)
    c.NS.RankingAddKill()
    local me = c.NS.RankingMe()
    eq(me.wk.k, 1, "semana nueva"); eq(me.all.k, 2); eq(me.week, "2027-W01")
    eq(me.mo.k, 2, "mismo mes")
end)

test("siembra", function()
    local c = Fresh({ history = { opponents = {
        a = { name = "A", wins = 3, losses = 1 }, b = { name = "B", wins = 2, losses = 0 } },
        log = {}, marks = {}, bgs = {} } })
    c.NS.RankingSeed(); c.NS.RankingSeed()
    local me = c.NS.RankingMe()
    eq(me.all.k, 5); eq(me.all.d, 1); eq(me.all.w, 0)
end)

test("valor secreto", function()
    local c = Fresh()
    local SECRET = {}
    c.issecretvalue = function(v) return v == SECRET end
    c.IsInInstance = function() return true, "pvp" end
    c.GetInstanceInfo = function() return "X", "pvp", 0, "", 10, 0, false, SECRET end
    c.NS.RankingAddKill()
    local me = c.NS.RankingMe()
    eq(me.all.b, 1); eq(next(me.all.z), nil)
end)

test("muerte propia", function()
    local c = Fresh()
    InWorld(c)
    c.NS.RankingAddDeath()
    eq(c.NS.RankingMe().all.d, 1); eq(c.NS.RankingMe().wk.d, 1)
end)

-- ---------------------------------------------------------------------------
-- Task 2
-- ---------------------------------------------------------------------------
local GUILD = "Los Sin Nombre"
local function InGuild(c) c.GetGuildInfo = function() return GUILD end end
local function Rec(guid, name, class, k, d, extra)
    local r = { guid = guid, rev = 1, updated = MON_2026_12_21, name = name, short = name:match("^(%S+)"),
        class = class, level = 40, week = "2026-W52", month = "2026-12",
        all = { k = k, d = d or 0, w = k, b = 0, z = {} },
        wk = { k = k, d = d or 0, w = k, b = 0, z = {} },
        mo = { k = k, d = d or 0, w = k, b = 0, z = {} }, zones = {} }
    for key, v in pairs(extra or {}) do r[key] = v end
    return r
end
local function Roster(c, guids)
    c.GetNumGuildMembers = function() return #guids, #guids end
    c.GetGuildRosterInfo = function(i)
        return "N" .. i, "", 0, 60, "", "", "", "", true, 0, "WARRIOR", 0, 0, false, false, 0, guids[i]
    end
end
local function names(rows) local o = {} for i, r in ipairs(rows) do o[i] = r.name end return o end

test("fusion por rev", function()
    local c = Fresh(); InGuild(c)
    ok(c.NS.RankingMerge(Rec("Player-1-0000000A", "Ana Luz", "MAGE", 10, 0, { rev = 3 })), "rev 3")
    ok(not c.NS.RankingMerge(Rec("Player-1-0000000A", "Ana Luz", "MAGE", 99, 0, { rev = 2 })), "rev 2 ignorado")
    eq(c.NS.RankingStore()["Player-1-0000000A"].all.k, 10)
end)

test("registro invalido", function()
    local c = Fresh(); InGuild(c)
    ok(not c.NS.RankingMerge(Rec("Player-1-0000000A", "Ana", "MAGE", -5)), "k negativo")
    ok(not c.NS.RankingMerge(Rec("Player-1-0000000A", "Ana", "FOO", 5)), "clase")
    ok(not c.NS.RankingMerge(Rec("x", "Ana", "MAGE", 5)), "guid")
    ok(not c.NS.RankingMerge(Rec("Player-1-0000000A", "An|a", "MAGE", 5)), "barra")
    ok(not c.NS.RankingMerge("hola"), "no tabla")
    eq(c.NS.RankingStore()["Player-1-0000000A"], nil)
end)

test("reinstalacion", function()
    local c = Fresh(); InGuild(c)
    eq(c.NS.RankingMe().rev, 0)
    local mine = Rec(c.UnitGUID("player"), "Uiss Sorry", "DRUID", 77, 4, { rev = 40 })
    ok(c.NS.RankingMerge(mine), "adopta")
    eq(c.NS.RankingMe().all.k, 77); eq(c.NS.RankingMe().rev, 40)
    InWorld(c); c.NS.RankingAddKill()
    eq(c.NS.RankingMe().rev, 41); eq(c.NS.RankingMe().all.k, 78)
end)

test("filas", function()
    local c = Fresh(); InGuild(c)
    c.NS.RankingMerge(Rec("Player-1-0000000A", "Ana Luz", "MAGE", 10, 3))
    c.NS.RankingMerge(Rec("Player-1-0000000B", "Bea Sol", "HUNTER", 30, 0))
    c.NS.RankingMerge(Rec("Player-1-0000000C", "Cid Mar", "HUNTER", 20, 7))
    local rows = c.NS.RankingRows("all", "k")
    eq(names(rows), { "Bea Sol", "Cid Mar", "Ana Luz", c.NS.PlayerFullName() })
    eq(names(c.NS.RankingRows("all", "k", "HUNTER")), { "Bea Sol", "Cid Mar" })
    eq(rows[3].kd, 3.3); eq(rows[1].kd, 30); eq(rows[2].kd, 2.9)
    ok(rows[4].isMe, "fila propia")
end)

test("periodo caducado", function()
    local c = Fresh(); InGuild(c)
    c.NS.RankingMerge(Rec("Player-1-0000000A", "Ana Luz", "MAGE", 9, 0, { week = "2026-W51", month = "2026-11" }))
    local row
    for _, r in ipairs(c.NS.RankingRows("wk", "k")) do if r.name == "Ana Luz" then row = r end end
    eq(row.k, 0, "semana pasada")
    for _, r in ipairs(c.NS.RankingRows("all", "k")) do if r.name == "Ana Luz" then row = r end end
    eq(row.k, 9, "siempre")
end)

test("sin hermandad", function()
    local c = Fresh()
    eq(c.NS.RankingStore(), nil)
    eq(c.NS.RankingRows("all", "k"), {})
    InWorld(c); c.NS.RankingAddKill()
    eq(c.NS.RankingMe().all.k, 1)
    ok(not c.NS.RankingMerge(Rec("Player-1-0000000A", "Ana Luz", "MAGE", 1)), "sin hermandad no guarda")
end)

test("poda", function()
    local c = Fresh(); InGuild(c)
    c.NS.RankingMerge(Rec("Player-1-0000000A", "Ana Luz", "MAGE", 1))
    c.NS.RankingMerge(Rec("Player-1-0000000B", "Bea Sol", "MAGE", 2))
    eq(#c.NS.RankingRows("all", "k"), 3, "lista sin cargar: nadie oculto")
    Roster(c, { "Player-1-0000000A", c.UnitGUID("player") })
    c.NS.RankingPrune(c.time())
    eq(names(c.NS.RankingRows("all", "k")), { "Ana Luz", c.NS.PlayerFullName() })
    ok(c.NS.RankingStore()["Player-1-0000000B"], "aun guardado")
    c.SetClock(MON_2026_12_21 + 31 * DAY)
    c.NS.RankingPrune(c.time())
    eq(c.NS.RankingStore()["Player-1-0000000B"], nil, "borrado a los 30 dias")
    ok(c.NS.RankingStore()["Player-1-0000000A"], "Ana sigue")
end)

test("muertes en campo", function()
    local c = Fresh(); InGuild(c)
    InBG(c)
    c.FireEvent("PLAYER_DEAD")
    c.NS.RankingOnHistoryResult("loss")
    eq(c.NS.RankingMe().all.d, 1, "campo: una sola")
    InWorld(c)
    c.FireEvent("PLAYER_DEAD")
    eq(c.NS.RankingMe().all.d, 1, "mundo: PLAYER_DEAD no suma")
    c.NS.RankingOnHistoryResult("loss")
    eq(c.NS.RankingMe().all.d, 2, "mundo: derrota atribuida suma")
    c.NS.RankingOnHistoryResult("win")
    eq(c.NS.RankingMe().all.k, 1)
end)

test("columnas de campos", function()
    local c = Fresh(); InGuild(c)
    local r = Rec("Player-1-0000000A", "Ana Luz", "MAGE", 5)
    r.all.z = { [489] = 2, [529] = 3 }; r.zones = { [489] = "Garganta", [529] = "Arathi" }
    c.NS.RankingMerge(r)
    eq(c.NS.RankingColumns(), { { id = 529, name = "Arathi" }, { id = 489, name = "Garganta" } })
end)

test("porcentaje de victorias", function()
    local c = Fresh(); InGuild(c)
    c.NS.RankingMerge(Rec("Player-1-0000000A", "Ana Luz", "MAGE", 13, 5))
    c.NS.RankingMerge(Rec("Player-1-0000000B", "Bea Sol", "MAGE", 1, 3))
    local rows = c.NS.RankingRows("all", "pct")
    eq(rows[1].name, "Ana Luz")
    eq(math.floor(rows[1].pct * 100 + 0.5), 72)
    eq(rows[2].pct, 0.25)
    eq(rows[3].pct, nil, "sin combates: sin porcentaje")
end)

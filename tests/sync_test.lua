-- Sincronizacion del ranking: codificacion, troceado, recomposicion y cola de envio

local function InGuild(c) c.GetGuildInfo = function() return "Los Sin Nombre" end end
local function BigRec()
    local zones, z = {}, {}
    for i, id in ipairs({ 30, 489, 529, 566, 607, 628 }) do
        zones[id] = "Campo número " .. i .. " ~ con, signos=raros/y % más"
        z[id] = i * 7
    end
    return {
        guid = "Player-1-0000000A", rev = 12, updated = 1797811200, name = "Uiss Sorry", short = "Uiss",
        class = "DRUID", level = 38, week = "2026-W52", month = "2026-12",
        all = { k = 120, d = 9, w = 30, b = 90, z = z }, wk = { k = 3, d = 1, w = 3, b = 0, z = {} },
        mo = { k = 20, d = 2, w = 5, b = 15, z = { [489] = 15 } }, zones = zones,
    }
end

test("ida y vuelta", function()
    local c = Fresh()
    local rec = BigRec()
    local back = c.NS.RankingDecode(c.NS.RankingEncode(rec))
    ok(back, "decodifica")
    for _, key in ipairs({ "guid", "rev", "updated", "name", "short", "class", "level", "week", "month", "all", "wk", "mo", "zones" }) do
        eq(back[key], rec[key], key)
    end
    ok(not c.NS.RankingEncode(rec):find("|", 1, true), "sin barra vertical")
end)

test("troceado", function()
    local c = Fresh()
    local payload = string.rep("añb~", 500)   -- 2.500 bytes con caracteres de varios bytes
    local parts = c.NS.RankingSplit("R", payload)
    ok(#parts > 1, "varias partes")
    for _, p in ipairs(parts) do
        ok(#p <= 255, "parte de " .. #p .. " bytes")
        ok(not p:find("|", 1, true), "sin barra")
    end
    local got
    c.NS.RankingOnPayload = function(kind, data, sender) got = { kind, data, sender } end
    for i = #parts, 1, -1 do c.NS.RankingReceive(parts[i], "Ana-Reino") end
    eq(got, { "R", payload, "Ana-Reino" })
end)

test("registro recompuesto llega a OnRecord", function()
    local c = Fresh()
    local got
    c.NS.RankingOnRecord = function(rec) got = rec end
    for _, p in ipairs(c.NS.RankingSplit("R", c.NS.RankingEncode(BigRec()))) do c.NS.RankingReceive(p, "Ana-Reino") end
    ok(got, "llega"); eq(got.all, BigRec().all)
end)

test("basura", function()
    local c = Fresh()
    local calls = 0
    c.NS.RankingOnRecord = function() calls = calls + 1 end
    c.NS.RankingOnHello = function() calls = calls + 1 end
    c.NS.RankingReceive("hola", "X")
    c.NS.RankingReceive("R1:3/2:abc", "X")
    c.NS.RankingReceive("R2:1/1:R;;;", "X")
    c.NS.RankingReceive("R3:1/1:9~Player-1-1~1", "X")   -- version de protocolo desconocida
    c.NS.RankingReceive("H4:1/1:", "X")
    eq(c.NS.RankingDecode("R;;;"), nil)
    eq(calls, 0)
end)

test("troceo incompleto caduca", function()
    local c = Fresh()
    local calls = 0
    c.NS.RankingOnPayload = function() calls = calls + 1 end
    local parts = c.NS.RankingSplit("R", string.rep("x", 400))
    eq(#parts, 2)
    c.NS.RankingReceive(parts[1], "Ana-Reino")
    c.SetTime(c.GetTime() + 61)
    c.NS.RankingReceive(parts[2], "Ana-Reino")
    eq(calls, 0)
end)

local function Mine(c)   -- solo los mensajes de la prueba (no el saludo automatico al entrar)
    local n, last = 0, nil
    for _, m in ipairs(c.__sent) do if m.msg:match("^m%d+$") then n = n + 1; last = m end end
    return n, last
end
test("ritmo de la cola", function()
    local c = Fresh(); InGuild(c)
    for i = 1, 10 do c.NS.RankingQueue("m" .. i) end
    for _ = 1, 30 do c.Advance(0.1) end
    local sent = Mine(c)
    ok(sent <= 7, "salieron " .. sent)
    ok(sent >= 6, "demasiado lenta: " .. sent)
    c.Advance(10)
    local n, last = Mine(c)
    eq(n, 10, "al final salen todos")
    eq(last.prefix, "PvPC1"); eq(last.channel, "GUILD")
end)

test("sin hermandad no envia", function()
    local c = Fresh()
    local before = #c.__sent
    c.NS.RankingHello(true)
    c.Advance(30)
    eq(#c.__sent, before)
end)

test("hermandad tarda en cargar: saluda cuando llega", function()
    local c = Fresh()                     -- al entrar, GetGuildInfo aun devuelve nil
    c.Advance(30)
    local function hellos()
        local n = 0
        for _, m in ipairs(c.__sent) do if m.msg:match("^H") then n = n + 1 end end
        return n
    end
    eq(hellos(), 0, "sin hermandad no saluda")
    InGuild(c)
    c.FireEvent("GUILD_ROSTER_UPDATE")
    c.Advance(5)
    eq(hellos(), 1, "saluda al conocer la hermandad")
    c.FireEvent("GUILD_ROSTER_UPDATE")
    c.Advance(5)
    eq(hellos(), 1, "solo una vez")
end)

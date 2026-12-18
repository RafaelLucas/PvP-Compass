-- Varios jugadores de la misma hermandad que se pasan el ranking (opcion 3: reenvio a ausentes)

local CLASSES = { A = "MAGE", B = "HUNTER", C = "ROGUE", D = "WARRIOR" }
local NAMES = { A = "Ana Luz", B = "Bea Sol", C = "Cid Mar", D = "Dan Rio" }

local function Player(letter, kills, db)
    local c = NewClient({ name = letter .. "-Reino", guid = "Player-1-0000000" .. letter })
    c.GetGuildInfo = function() return "Los Sin Nombre" end
    c.GetUnitName = function() return NAMES[letter] end
    c.UnitClass = function() return "x", CLASSES[letter] end
    Login(c, db or {})
    c.IsInInstance = function() return false, "none" end
    for _ = 1, kills do c.NS.RankingAddKill() end
    return c
end

local function Kills(c)
    local out = {}
    for _, r in ipairs(c.NS.RankingRows("all", "k")) do out[r.name] = r.k end
    return out
end

-- GUID de cada registro completo enviado (cuenta solo la primera parte de cada uno)
local function RecordsSent()
    local count = {}
    for _, m in ipairs(__log) do
        local guid = m.msg:match("^R%x+:1/%d+:1~([^~]+)~")
        if guid then count[guid] = (count[guid] or 0) + 1 end
    end
    return count
end

local function Offline(list) for _, c in ipairs(list) do Online(c, false) end end

test("reenvio a ausentes", function()
    local A, B, C, D = Player("A", 3), Player("B", 5), Player("C", 7), Player("D", 2)
    local all = { A, B, C, D }
    Offline({ B, C })
    Pump(all)                       -- A y D se conocen
    Online(D, false)
    Online(B, true)
    Pump(all)                       -- B conoce a A (y a D a traves de A)
    Online(A, false)
    Online(C, true)
    Pump(all)                       -- C solo coincide con B
    eq(Kills(C), { ["Ana Luz"] = 3, ["Bea Sol"] = 5, ["Cid Mar"] = 7, ["Dan Rio"] = 2 })
end)

test("un envio por registro", function()
    __log = {}
    local A, B, C, D = Player("A", 3), Player("B", 5), Player("C", 7), Player("D", 2)
    local all = { A, B, C, D }
    Online(D, false)
    Pump(all, 300)
    eq(Kills(A)["Cid Mar"], 7, "A, B y C sincronizados")
    __log = {}
    Online(D, true)
    D.NS.RankingHello(true)
    Pump(all, 300)
    local sent = RecordsSent()
    for _, letter in ipairs({ "A", "B", "C" }) do
        eq(sent["Player-1-0000000" .. letter], 1, "registro de " .. letter)
    end
    eq(Kills(D), { ["Ana Luz"] = 3, ["Bea Sol"] = 5, ["Cid Mar"] = 7, ["Dan Rio"] = 2 })
    eq(Kills(A)["Dan Rio"], 2, "los demas reciben a D")
end)

test("kill se propaga", function()
    local A, B = Player("A", 1), Player("B", 1)
    Pump({ A, B })
    eq(Kills(B)["Ana Luz"], 1)
    A.NS.RankingAddKill()
    Pump({ A, B })
    eq(Kills(B)["Ana Luz"], 2)
    eq(B.NS.RankingStore()["Player-1-0000000A"].rev, A.NS.RankingMe().rev)
end)

test("no compartir", function()
    __log = {}
    local A = Player("A", 4, { rankingShare = false })
    local B, C = Player("B", 1), Player("C", 6)
    local all = { A, B, C }
    Online(B, false)
    Pump(all)                       -- A recibe a C
    Online(C, false)
    Online(B, true)
    Pump(all)                       -- B recibe a C a traves de A
    eq(RecordsSent()["Player-1-0000000A"], nil, "nadie envia a A")
    eq(Kills(B)["Cid Mar"], 6, "A reenvia a C")
    eq(Kills(B)["Ana Luz"], nil)
end)

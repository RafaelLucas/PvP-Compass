local ADDON, ns = ...

-- ---------------------------------------------------------------------------
-- Ranking de hermandad: mensajes ocultos de addon por el canal GUILD
--   Formato de cada mensaje: <tipo><id>:<parte>/<total>:<trozo>   (<= 255 bytes)
--   Tipos: H = HELLO (lo que conozco), R = registro de un jugador
--   Carga util versionada: empieza por "1~"; otra version se ignora
-- ---------------------------------------------------------------------------

local PREFIX = "PvPC1"
local VERSION = "1"
local MAX_MSG = 255
local MAX_PARTS = 64
local PART_TIMEOUT = 60
local BURST, RATE = 4, 1      -- mensajes de golpe y mensajes por segundo despues

ns.RankingPrefix = PREFIX

-- ---------------------------------------------------------------------------
-- Utilidades de texto
-- ---------------------------------------------------------------------------
local function Esc(s)
    return (tostring(s):gsub("[%%~,=/|:]", function(ch) return string.format("%%%02X", ch:byte()) end))
end
local function Unesc(s)
    return (s:gsub("%%(%x%x)", function(h) return string.char(tonumber(h, 16)) end))
end

local function Split(s, sep)
    local out, i = {}, 1
    while true do
        local a, b = s:find(sep, i, true)
        if not a then out[#out + 1] = s:sub(i) break end
        out[#out + 1] = s:sub(i, a - 1)
        i = b + 1
    end
    return out
end

local function Int(s)
    if type(s) ~= "string" or not s:match("^%d+$") or #s > 12 then return nil end
    return tonumber(s)
end

-- ---------------------------------------------------------------------------
-- Registro <-> texto
-- ---------------------------------------------------------------------------
local function SortedKeys(t)
    local keys = {}
    for k in pairs(t or {}) do if type(k) == "number" then keys[#keys + 1] = k end end
    table.sort(keys)
    return keys
end

local function EncodeCounters(c)
    c = c or {}
    local zs = {}
    for _, id in ipairs(SortedKeys(c.z)) do zs[#zs + 1] = id .. "=" .. c.z[id] end
    return table.concat({ c.k or 0, c.d or 0, c.w or 0, c.b or 0, table.concat(zs, "/") }, ",")
end

local function DecodeCounters(s)
    local f = Split(s or "", ",")
    if #f ~= 5 then return nil end
    local c = { k = Int(f[1]), d = Int(f[2]), w = Int(f[3]), b = Int(f[4]), z = {} }
    if not (c.k and c.d and c.w and c.b) then return nil end
    if f[5] ~= "" then
        for _, pair in ipairs(Split(f[5], "/")) do
            local id, n = pair:match("^(%d+)=(%d+)$")
            if not id then return nil end
            c.z[tonumber(id)] = tonumber(n)
        end
    end
    return c
end

function ns.RankingEncode(rec)
    local zs = {}
    for _, id in ipairs(SortedKeys(rec.zones)) do zs[#zs + 1] = id .. "=" .. Esc(rec.zones[id]) end
    return table.concat({
        VERSION, Esc(rec.guid or ""), rec.rev or 0, math.floor(rec.updated or 0), Esc(rec.name or ""),
        Esc(rec.short or ""), Esc(rec.class or ""), rec.level or 0, Esc(rec.week or ""), Esc(rec.month or ""),
        EncodeCounters(rec.all), EncodeCounters(rec.wk), EncodeCounters(rec.mo), table.concat(zs, "/"),
    }, "~")
end

function ns.RankingDecode(s)
    if type(s) ~= "string" then return nil end
    local f = Split(s, "~")
    if #f ~= 14 or f[1] ~= VERSION then return nil end
    local rec = {
        guid = Unesc(f[2]), rev = Int(f[3]), updated = Int(f[4]), name = Unesc(f[5]), short = Unesc(f[6]),
        class = Unesc(f[7]), level = Int(f[8]), week = Unesc(f[9]), month = Unesc(f[10]),
        all = DecodeCounters(f[11]), wk = DecodeCounters(f[12]), mo = DecodeCounters(f[13]), zones = {},
    }
    if not (rec.rev and rec.updated and rec.all and rec.wk and rec.mo) then return nil end
    if rec.level == 0 then rec.level = nil end
    if rec.short == "" then rec.short = nil end
    if f[14] ~= "" then
        for _, pair in ipairs(Split(f[14], "/")) do
            local id, n = pair:match("^(%d+)=(.+)$")
            if not id then return nil end
            rec.zones[tonumber(id)] = Unesc(n)
        end
    end
    return rec
end

-- HELLO: mi GUID y { [GUID] = rev } de lo que conozco
function ns.RankingEncodeDigest(myGuid, digest)
    local list = {}
    for guid, rev in pairs(digest or {}) do list[#list + 1] = Esc(guid) .. "=" .. rev end
    table.sort(list)
    return VERSION .. "~" .. Esc(myGuid or "") .. "~" .. table.concat(list, ",")
end

function ns.RankingDecodeDigest(s)
    if type(s) ~= "string" then return nil end
    local f = Split(s, "~")
    if #f ~= 3 or f[1] ~= VERSION or f[2] == "" then return nil end
    local digest = {}
    if f[3] ~= "" then
        for _, pair in ipairs(Split(f[3], ",")) do
            local g, rev = pair:match("^(.+)=(%d+)$")
            if not g then return nil end
            digest[Unesc(g)] = tonumber(rev)
        end
    end
    return digest, Unesc(f[2])
end

-- ---------------------------------------------------------------------------
-- Troceado y recomposicion
-- ---------------------------------------------------------------------------
local msgCounter = 0

-- Corta sin partir caracteres UTF-8 de varios bytes
local function Cut(s, from, size)
    local to = math.min(#s, from + size - 1)
    if to < #s then
        while to > from do
            local nextByte = s:byte(to + 1)
            if not nextByte or nextByte < 0x80 or nextByte >= 0xC0 then break end
            to = to - 1
        end
    end
    return s:sub(from, to), to + 1
end

function ns.RankingSplit(kind, payload)
    msgCounter = (msgCounter % 1295) + 1
    local id = string.format("%x", msgCounter)
    -- primero se calcula cuantas partes hacen falta con la cabecera mas larga posible
    local chunks, pos = {}, 1
    local headerMax = #(kind .. id .. ":" .. MAX_PARTS .. "/" .. MAX_PARTS .. ":")
    repeat
        local piece
        piece, pos = Cut(payload, pos, MAX_MSG - headerMax)
        chunks[#chunks + 1] = piece
    until pos > #payload
    local out = {}
    for i, piece in ipairs(chunks) do
        out[i] = kind .. id .. ":" .. i .. "/" .. #chunks .. ":" .. piece
    end
    return out
end

local buffers = {}

local function Sweep(now)
    for key, b in pairs(buffers) do
        if now - b.first > PART_TIMEOUT then buffers[key] = nil end
    end
end

-- Entrega por defecto: HELLO a RankingOnHello y registros a RankingOnRecord
function ns.RankingOnPayload(kind, data, sender)
    if kind == "H" then
        local digest, guid = ns.RankingDecodeDigest(data)
        if digest and ns.RankingOnHello then ns.RankingOnHello(digest, sender, guid) end
    elseif kind == "R" then
        local rec = ns.RankingDecode(data)
        if rec and ns.RankingOnRecord then ns.RankingOnRecord(rec, sender) end
    end
end

function ns.RankingReceive(msg, sender)
    if type(msg) ~= "string" or type(sender) ~= "string" then return end
    local kind, id, i, n, piece = msg:match("^([HR])(%x+):(%d+)/(%d+):(.*)$")
    i, n = tonumber(i), tonumber(n)
    if not kind or not i or not n or n < 1 or n > MAX_PARTS or i < 1 or i > n then return end
    local now = GetTime()
    Sweep(now)
    local key = sender .. "\001" .. kind .. id
    local b = buffers[key]
    if not b or b.n ~= n then
        b = { n = n, got = 0, parts = {}, first = now }
        buffers[key] = b
    end
    if not b.parts[i] then
        b.parts[i] = piece
        b.got = b.got + 1
    end
    if b.got < b.n then return end
    buffers[key] = nil
    local data = table.concat(b.parts, "", 1, b.n)
    ns.RankingOnPayload(kind, data, sender)
end

-- ---------------------------------------------------------------------------
-- Protocolo
--   HELLO: "esto es lo que conozco". Quien tenga algo mas nuevo lo envia tras una
--   espera aleatoria; si antes ve que otro ya lo envio, cancela el suyo.
-- ---------------------------------------------------------------------------
local HELLO_COOLDOWN = 300        -- HELLO normal como mucho cada 5 min
local HELLO_REPLY_COOLDOWN = 30   -- HELLO de respuesta como mucho cada 30 s
local OWN_DELAY = 10              -- agrupa los cambios propios
local pending = {}                -- [GUID] = true: envio programado
local lastHello, lastReplyHello = -math.huge, -math.huge
local ownScheduled = false

local function MyGUID()
    local ok, g = pcall(UnitGUID, "player")
    if ok and type(g) == "string" and not ns.isSecret(g) then return g end
end

local function Sharing() return not (ns.db and ns.db.rankingShare == false) end

local function KnownRev(guid)
    if guid == MyGUID() then return ns.RankingMe().rev or 0 end
    local store = ns.RankingStore()
    local rec = store and store[guid]
    return rec and rec.rev or 0
end

local function SendRecord(guid)
    local store = ns.RankingStore()
    if not store then return end
    local rec
    if guid == MyGUID() then
        if not Sharing() then return end
        rec = ns.RankingOwnRecord()
        if not rec.guid or not rec.name or not rec.class or (rec.rev or 0) < 1 then return end
    else
        rec = store[guid]
        if not rec then return end
        rec.guid = guid
    end
    for _, msg in ipairs(ns.RankingSplit("R", ns.RankingEncode(rec))) do ns.RankingQueue(msg) end
end

local function Schedule(guid)
    if pending[guid] then return end
    pending[guid] = true
    C_Timer.After(1 + math.random() * 5, function()
        if not pending[guid] then return end   -- cancelado: otro lo envio antes
        pending[guid] = nil
        SendRecord(guid)
    end)
end

-- Hay en el resumen algo mas nuevo que lo mio?
local function DigestHasNewer(digest)
    for guid, rev in pairs(digest) do
        if rev > KnownRev(guid) then return true end
    end
    return false
end

function ns.RankingHello(force)
    if not ns.RankingStore() then return end
    local now = GetTime()
    if not force and now - lastHello < HELLO_COOLDOWN then return end
    lastHello = now
    local payload = ns.RankingEncodeDigest(MyGUID(), ns.RankingDigest())
    for _, msg in ipairs(ns.RankingSplit("H", payload)) do ns.RankingQueue(msg) end
end

function ns.RankingOnHello(digest, sender, guid)
    if not ns.RankingStore() or guid == MyGUID() then return end
    -- 1) lo que yo tengo mas nuevo, se lo envio (salvo que otro se adelante)
    local mine = MyGUID()
    for g, rev in pairs(ns.RankingDigest()) do
        if rev > 0 and rev > (digest[g] or 0) and (g ~= mine or Sharing()) then Schedule(g) end
    end
    -- 2) si el tiene algo mas nuevo, pido con mi propio HELLO (con espera, por si otro ya lo pidio)
    if DigestHasNewer(digest) then
        C_Timer.After(2 + math.random() * 6, function()
            local now = GetTime()
            if now - lastReplyHello < HELLO_REPLY_COOLDOWN then return end
            if not DigestHasNewer(digest) then return end   -- ya me llego por otro lado
            lastReplyHello = now
            ns.RankingHello(true)
        end)
    end
end

function ns.RankingOnRecord(rec)
    if not ns.RankingStore() then return false end
    local changed = ns.RankingMerge(rec)
    -- alguien ya lo envio: si mi copia no es mas nueva, cancelo mi envio
    if type(rec) == "table" and rec.guid and pending[rec.guid] and (rec.rev or 0) >= KnownRev(rec.guid) then
        pending[rec.guid] = nil
    end
    return changed
end

-- Cambio en mis contadores: envio mi registro agrupando cambios
function ns.RankingChanged()
    if ns.RankingOnData then ns.RankingOnData() end
    if ownScheduled or not Sharing() then return end
    ownScheduled = true
    C_Timer.After(OWN_DELAY, function()
        ownScheduled = false
        local mine = MyGUID()
        if mine and Sharing() then
            pending[mine] = nil
            SendRecord(mine)
        end
    end)
end

-- ---------------------------------------------------------------------------
-- Cola de envio con ritmo (rafaga de BURST y luego RATE por segundo)
-- ---------------------------------------------------------------------------
local queue = {}
local tokens, lastRefill = BURST, nil
local pumping = false

local function Pump()
    pumping = false
    local now = GetTime()
    if lastRefill then tokens = math.min(BURST, tokens + (now - lastRefill) * RATE) end
    lastRefill = now
    while #queue > 0 and tokens >= 1 do
        local msg = table.remove(queue, 1)
        tokens = tokens - 1
        if C_ChatInfo and C_ChatInfo.SendAddonMessage then
            pcall(C_ChatInfo.SendAddonMessage, PREFIX, msg, "GUILD")
        end
    end
    if #queue > 0 then
        pumping = true
        C_Timer.After(1 / RATE, Pump)
    end
end

function ns.RankingQueue(msg)
    queue[#queue + 1] = msg
    if not pumping then Pump() end
end

function ns.RankingQueueSize() return #queue end

-- ---------------------------------------------------------------------------
-- Recepcion
-- ---------------------------------------------------------------------------
ns.On("CHAT_MSG_ADDON", function(prefix, msg, channel, sender)
    if prefix ~= PREFIX or channel ~= "GUILD" then return end
    if ns.isSecret(msg) or ns.isSecret(sender) then return end
    ns.RankingReceive(msg, sender)
end)

ns.OnInit(function()
    if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
        pcall(C_ChatInfo.RegisterAddonMessagePrefix, PREFIX)
    end
    -- al entrar, unos segundos despues (la hermandad tarda en cargarse), saludo
    C_Timer.After(5 + math.random() * 10, function() ns.RankingHello() end)
end)

-- Si al entrar aun no se sabia la hermandad, se saluda en cuanto el juego la da a conocer
local function HelloIfPending()
    if lastHello == -math.huge and ns.db and ns.RankingStore() then
        C_Timer.After(1 + math.random() * 3, function()
            if lastHello == -math.huge then ns.RankingHello() end
        end)
    end
end
ns.On("PLAYER_GUILD_UPDATE", HelloIfPending)
ns.On("GUILD_ROSTER_UPDATE", HelloIfPending)

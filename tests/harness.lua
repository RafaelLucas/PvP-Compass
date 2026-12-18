-- Arnes de pruebas: clientes simulados aislados, utilidades de aserción y entrega de mensajes.
math.randomseed(os.time() + math.floor(os.clock() * 1000000))
-- Lo carga run.js; recibe __mock (wowmock.lua) y __files (archivos del .toc) como globales.

local BASE = {}
for _, k in ipairs({ "string", "table", "math", "os", "coroutine", "utf8", "pairs", "ipairs", "next", "type",
    "tostring", "tonumber", "select", "error", "pcall", "xpcall", "assert", "setmetatable", "getmetatable",
    "rawget", "rawset", "rawequal", "rawlen", "print", "load", "debug" }) do
    BASE[k] = _G[k]
end

-- ---------------------------------------------------------------------------
-- Aserciones
-- ---------------------------------------------------------------------------
__fails, __passes = 0, 0
local function deepEq(a, b)
    if type(a) ~= type(b) then return false end
    if type(a) ~= "table" then return a == b end
    for k, v in pairs(a) do if not deepEq(v, b[k]) then return false end end
    for k in pairs(b) do if a[k] == nil then return false end end
    return true
end
local function show(v)
    if type(v) ~= "table" then return tostring(v) end
    local parts = {}
    for k, x in pairs(v) do parts[#parts + 1] = tostring(k) .. "=" .. show(x) end
    table.sort(parts)
    return "{" .. table.concat(parts, ",") .. "}"
end
function eq(a, b, msg)
    if not deepEq(a, b) then error((msg and (msg .. ": ") or "") .. "se esperaba " .. show(b) .. ", llegó " .. show(a), 2) end
end
function ok(v, msg) if not v then error(msg or "se esperaba verdadero", 2) end end
function test(name, fn)
    local good, err = pcall(fn)
    if good then __passes = __passes + 1; print("PASS " .. name)
    else __fails = __fails + 1; print("FAIL " .. name .. ": " .. tostring(err)) end
end

-- ---------------------------------------------------------------------------
-- Clientes
-- ---------------------------------------------------------------------------
local clientCount = 0
-- Crea un cliente con el addon cargado. opts.name (nombre del remitente), opts.guid
function NewClient(opts)
    opts = opts or {}
    clientCount = clientCount + 1
    local env = {}
    env._G = env
    env.__BASE = BASE
    setmetatable(env, { __index = BASE })
    assert(load(__mock, "@wowmock.lua", "t", env))()
    local ns = {}
    for _, file in ipairs(__files) do
        local f = assert(load(file.src, "@" .. file.name, "t", env))
        f("PvPCompass", ns)
    end
    env.NS = ns
    env.__name = opts.name or ("Cliente" .. clientCount)
    env.__online = true
    env.__cursor = 0
    if opts.guid then env.UnitGUID = function(u) if u == "player" then return opts.guid end end end
    return env
end

-- Dispara la carga del addon con los datos guardados indicados
function Login(c, db)
    c.PvPCompassDB = db or {}
    c.FireEvent("ADDON_LOADED", "PvPCompass")
    c.FireEvent("PLAYER_LOGIN")
    return c
end

-- Cliente nuevo ya cargado
function Fresh(db, opts)
    return Login(NewClient(opts), db)
end

-- ---------------------------------------------------------------------------
-- Red simulada de hermandad
-- ---------------------------------------------------------------------------
__log = {}
function Online(c, on)
    c.__online = on
    if not on then c.__cursor = #c.__sent end   -- lo pendiente de enviar se pierde al desconectarse
end

-- Entrega los mensajes entre los clientes conectados y avanza el reloj común
-- hasta que no queda nada que hacer o pasan maxSeconds. Devuelve cuántos mensajes se entregaron.
function Pump(clients, maxSeconds)
    maxSeconds = maxSeconds or 120
    local start = clients[1].GetTime()
    local delivered = 0
    for _ = 1, 100000 do
        local moved = false
        for _, c in ipairs(clients) do
            if c.__online then
                while c.__cursor < #c.__sent do
                    c.__cursor = c.__cursor + 1
                    local m = c.__sent[c.__cursor]
                    __log[#__log + 1] = { from = c.__name, msg = m.msg, prefix = m.prefix }
                    for _, d in ipairs(clients) do
                        if d ~= c and d.__online then
                            d.FireEvent("CHAT_MSG_ADDON", m.prefix, m.msg, "GUILD", c.__name)
                        end
                    end
                    delivered = delivered + 1
                    moved = true
                end
            else
                c.__cursor = #c.__sent
            end
        end
        if not moved then
            local nextT
            for _, c in ipairs(clients) do
                if c.__online then
                    local t = c.NextTimerAt()
                    if t and (not nextT or t < nextT) then nextT = t end
                end
            end
            if not nextT or nextT > start + maxSeconds then break end
            for _, c in ipairs(clients) do
                if nextT > c.GetTime() then c.SetTime(nextT) end
            end
            for _, c in ipairs(clients) do
                if c.__online then c.RunTimers(nextT) end
            end
        end
    end
    -- todos los relojes al final del intervalo
    for _, c in ipairs(clients) do
        if c.GetTime() < start + maxSeconds then c.SetTime(start + maxSeconds) end
    end
    return delivered
end

-- Ajusta el reloj (de juego y real) de todos los clientes a la vez
function SetAllClocks(clients, epoch)
    for _, c in ipairs(clients) do c.SetClock(epoch) end
end

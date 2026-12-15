local ADDON, ns = ...

ns.title = "PvP Compass"
do
    local ok, ver = pcall(function()
        local get = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
        return get(ADDON, "Version")
    end)
    ns.version = (ok and ver) or "0.6.1"
end

-- ---------------------------------------------------------------------------
-- Ajustes por defecto
-- ---------------------------------------------------------------------------
ns.defaults = {
    showIcon = true,
    locked = false,
    scale = 1,
    alpha = 1,
    showKeybind = true,
    onlyPlayers = false,
    alwaysShow = false,
    finisherCP = 5,
    showEnemies = true,
    enemySound = true,
    targetAlert = true,
    showMapMarks = true,
    minimapHide = false,
    minimapAngle = 215,
    iconPos = { "CENTER", "CENTER", 0, -170 },
    enemyPos = { "TOP", "TOP", 0, -150 },
    history = { opponents = {}, log = {}, marks = {}, bgs = {} },
}

function ns.CopyDefaults(dst, src)
    for k, v in pairs(src) do
        if type(v) == "table" then
            if type(dst[k]) ~= "table" then dst[k] = {} end
            ns.CopyDefaults(dst[k], v)
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
end

-- ---------------------------------------------------------------------------
-- Utilidades
-- ---------------------------------------------------------------------------
function ns.Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cff33d6c8PvP Compass|r " .. tostring(msg))
end

function ns.isSecret(v)
    if issecretvalue then
        local ok, res = pcall(issecretvalue, v)
        return ok and res or false
    end
    return false
end

-- Devuelve el valor solo si es un numero legible (no secreto)
function ns.num(v)
    if type(v) == "number" and not ns.isSecret(v) then return v end
    return nil
end

-- ---------------------------------------------------------------------------
-- Eventos
-- ---------------------------------------------------------------------------
local eventFrame = CreateFrame("Frame")
local handlers = {}

function ns.On(event, fn)
    handlers[event] = handlers[event] or {}
    table.insert(handlers[event], fn)
    pcall(eventFrame.RegisterEvent, eventFrame, event)
end

eventFrame:SetScript("OnEvent", function(_, event, ...)
    local list = handlers[event]
    if not list then return end
    for i = 1, #list do
        local ok, err = pcall(list[i], ...)
        if not ok then geterrorhandler()(err) end
    end
end)

local initFns = {}
function ns.OnInit(fn) table.insert(initFns, fn) end

ns.On("ADDON_LOADED", function(name)
    if name ~= ADDON then return end
    -- Si ya habia algun dato guardado, el cliente ha cargado las variables guardadas
    ns.savedLoaded = (PvPCompassDB ~= nil) and (next(PvPCompassDB) ~= nil)
    PvPCompassDB = PvPCompassDB or {}
    ns.db = PvPCompassDB
    ns.CopyDefaults(ns.db, ns.defaults)
end)

ns.On("PLAYER_LOGIN", function()
    local _, class = UnitClass("player")
    ns.playerClass = class
    ns.isDruid = (class == "DRUID")
    for i = 1, #initFns do
        local ok, err = pcall(initFns[i])
        if not ok then geterrorhandler()(err) end
    end
    if ns.isDruid then
        ns.Print("v" .. ns.version .. " cargado. Escribe |cff33d6c8/pvpc|r para abrir los ajustes.")
    else
        ns.Print("v" .. ns.version .. ": de momento solo soporta druida feral. Los ajustes siguen disponibles con /pvpc.")
    end
end)

-- ---------------------------------------------------------------------------
-- Comandos
-- ---------------------------------------------------------------------------
function ns.ResetPositions()
    ns.db.iconPos = { unpack(ns.defaults.iconPos) }
    ns.db.enemyPos = { unpack(ns.defaults.enemyPos) }
    if ns.ApplyPositions then ns.ApplyPositions() end
    ns.Print("Posiciones restablecidas.")
end

SLASH_PVPCOMPASS1 = "/pvpc"
SLASH_PVPCOMPASS2 = "/pvpcompass"
SlashCmdList["PVPCOMPASS"] = function(msg)
    msg = (msg or ""):lower():match("^%s*(.-)%s*$")
    if msg == "" or msg == "config" or msg == "opciones" then
        if ns.ToggleOptions then ns.ToggleOptions() end
    elseif msg == "debug" then
        if ns.Debug then ns.Debug() end
    elseif msg == "lock" or msg == "bloquear" then
        ns.db.locked = true
        ns.Print("Posicion bloqueada.")
    elseif msg == "unlock" or msg == "desbloquear" then
        ns.db.locked = false
        ns.Print("Posicion desbloqueada: arrastra los paneles para moverlos.")
    elseif msg == "reset" then
        ns.ResetPositions()
    elseif msg == "historial" or msg == "h" then
        if ns.ToggleHistory then ns.ToggleHistory() end
    elseif msg == "bg" or msg == "campos" then
        if ns.OpenHistory then ns.OpenHistory("bg") end
    elseif msg == "marcar" or msg == "mark" then
        if ns.MarkTest then ns.MarkTest() end
    elseif msg == "icono" or msg == "icon" then
        ns.db.showIcon = not ns.db.showIcon
        ns.Print(ns.db.showIcon and "Panel de accion activado." or "Panel de accion oculto.")
    else
        ns.Print("Comandos: /pvpc (ajustes) · /pvpc lock · /pvpc unlock · /pvpc icono · /pvpc reset · /pvpc historial · /pvpc bg · /pvpc marcar · /pvpc debug")
    end
end

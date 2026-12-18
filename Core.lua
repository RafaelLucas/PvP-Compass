local ADDON, ns = ...

ns.title = "PvP Compass"
do
    local ok, ver = pcall(function()
        local get = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
        return get(ADDON, "Version")
    end)
    -- La version solo se mantiene en PvPCompass.toc
    ns.version = (ok and type(ver) == "string" and ver ~= "" and ver) or "?"
end

-- ---------------------------------------------------------------------------
-- Ajustes por defecto
-- ---------------------------------------------------------------------------
ns.defaults = {
    language = (GetLocale and (GetLocale():match("^es") and "es" or "en")) or "es",
    theme = "classic",
    showIcon = true,
    locked = false,
    scale = 1,
    alpha = 1,
    showKeybind = true,
    onlyPlayers = false,
    alwaysShow = false,
    finisherCP = 5,
    showEnemies = true,
    showRoles = true,
    rolePos = "top",
    roleX = 0,
    roleY = 0,
    enemySound = true,
    nearbyAlert = true,
    targetAlert = true,
    potionAlert = true,
    potionThreshold = 35,
    guildKillAnnounce = false,
    showMapMarks = true,
    showWinMarks = true,
    showLossMarks = true,
    mapMarkPeriod = "all",
    minimapHide = false,
    minimapAngle = 215,
    iconPos = { "CENTER", "CENTER", 0, -170 },
    enemyPos = { "TOP", "TOP", 0, -150 },
    alertPos = { "TOP", "TOP", 0, -220 },
    history = { opponents = {}, log = {}, marks = {}, bgs = {} },
    rankingShare = true,
    ranking = { me = {}, guilds = {} },
    roles = {},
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

local function ReadString(v)
    if type(v) == "string" and not ns.isSecret(v) and v ~= "" then return v end
end

-- Nombre completo de una unidad. En WoW Forever los nombres son compuestos:
-- UnitName devuelve ("Uiss", "Sorry") y GetUnitName(unit, true) "Uiss Sorry".
-- Devuelve nil si el juego no deja leerlo (por ejemplo, oculto en combate).
function ns.UnitFullName(unit)
    if GetUnitName then
        local ok, full = pcall(GetUnitName, unit, true)
        full = ok and ReadString(full)
        if full then return full end
    end
    if UnitName then
        local ok, name, second = pcall(UnitName, unit)
        name = ok and ReadString(name)
        second = ok and ReadString(second)
        if name and second then return name .. " " .. second end
        if name then return name end
    end
    return nil
end

function ns.PlayerFullName()
    return ns.UnitFullName("player") or ns.L("Jugador", "Player")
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
    if ns.ApplyTheme then ns.ApplyTheme(ns.db.theme) end
end)

ns.On("PLAYER_LOGIN", function()
    local _, class = UnitClass("player")
    ns.playerClass = class
    ns.isDruid = (class == "DRUID")
    ns.classSpec = ns.classes and ns.classes[class]
    ns.supportedClass = (ns.classSpec ~= nil)
    for i = 1, #initFns do
        local ok, err = pcall(initFns[i])
        if not ok then geterrorhandler()(err) end
    end
    local active = ns.supportedClass and ns.ActiveClass and ns.ActiveClass()
    local label = active and active.label or tostring(class)
    ns.Print(ns.db.language == "en"
        and ("v" .. ns.version .. " loaded (" .. label .. "). Type |cff33d6c8/pvpc|r to open settings.")
        or ("v" .. ns.version .. " cargado (" .. label .. "). Escribe |cff33d6c8/pvpc|r para abrir los ajustes."))
end)

-- ---------------------------------------------------------------------------
-- Comandos
-- ---------------------------------------------------------------------------
function ns.ResetPositions()
    ns.db.iconPos = { unpack(ns.defaults.iconPos) }
    ns.db.enemyPos = { unpack(ns.defaults.enemyPos) }
    ns.db.alertPos = { unpack(ns.defaults.alertPos) }
    if ns.ApplyPositions then ns.ApplyPositions() end
    ns.Print(ns.T("Posiciones restablecidas."))
end

-- Bloquea o desbloquea todo lo que se puede mover (panel de accion, lista de enemigos y avisos)
function ns.SetLocked(locked)
    ns.db.locked = locked and true or false
    if ns.UpdateAlertMover then ns.UpdateAlertMover() end
    if ns.RefreshOptions then ns.RefreshOptions() end
    ns.Print(ns.db.locked and ns.T("Posicion bloqueada.") or ns.T("Posicion desbloqueada: arrastra los paneles para moverlos."))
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
        ns.SetLocked(true)
    elseif msg == "unlock" or msg == "desbloquear" then
        ns.SetLocked(false)
    elseif msg == "rolestest" or msg == "rolesprueba" then
        if ns.RolesTest then ns.RolesTest() end
    elseif msg == "reset" then
        ns.ResetPositions()
    elseif msg == "historial" or msg == "history" or msg == "h" then
        if ns.ToggleHistory then ns.ToggleHistory() end
    elseif msg == "bg" or msg == "campos" then
        if ns.OpenHistory then ns.OpenHistory("bg") end
    elseif msg == "roles" then
        if ns.RolesProbeToggle then ns.RolesProbeToggle() end
    elseif msg == "ranking" or msg == "rank" then
        if ns.ToggleRanking then ns.ToggleRanking() end
    elseif msg == "poti" or msg == "potion" then
        if ns.TestPotionAlert then ns.TestPotionAlert() end
    elseif msg == "marcar" or msg == "mark" then
        if ns.MarkTest then ns.MarkTest() end
    elseif msg == "icono" or msg == "icon" then
        ns.db.showIcon = not ns.db.showIcon
        ns.Print(ns.db.showIcon and ns.T("Panel de accion activado.") or ns.T("Panel de accion oculto."))
    elseif msg == "en" or msg == "english" then
        ns.SetLanguage("en")
        ns.Print("English selected. Reloading interface...")
        C_Timer.After(0.2, function() ReloadUI() end)
    elseif msg == "es" or msg == "español" then
        ns.SetLanguage("es")
        ns.Print("Español seleccionado. Recargando la interfaz...")
        C_Timer.After(0.2, function() ReloadUI() end)
    else
        ns.Print(ns.T("Comandos: /pvpc (ajustes) · /pvpc lock · /pvpc unlock · /pvpc icono · /pvpc reset · /pvpc historial · /pvpc bg · /pvpc ranking · /pvpc marcar · /pvpc poti · /pvpc en · /pvpc es · /pvpc debug"))
    end
end

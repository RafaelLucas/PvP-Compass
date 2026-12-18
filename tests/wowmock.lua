-- Simulacion minima del API de WoW para cargar el addon fuera del juego.
-- Se carga una vez por cliente simulado, cada uno en su propio entorno (_G propio).
unpack = table.unpack
wipe = function(t) for k in pairs(t) do t[k] = nil end return t end
strmatch = string.match
strsplit = function(sep, s, n)
    local out, i = {}, 1
    while true do
        local a, b = string.find(s, sep, i, true)
        if not a or (n and #out == n - 1) then out[#out + 1] = s:sub(i) break end
        out[#out + 1] = s:sub(i, a - 1); i = b + 1
    end
    return table.unpack(out)
end
tinsert, tremove = table.insert, table.remove

-- Objeto "comodin": se puede llamar e indexar y siempre devuelve nil al llamarlo
local function Stub(name)
    return setmetatable({}, {
        __index = function(t, k) local s = Stub(name .. "." .. tostring(k)); rawset(t, k, s); return s end,
        __call = function() return nil end,
    })
end

-- Marcos
local Frame = {}
Frame.__index = function(self, k)
    local v = rawget(Frame, k)
    if v then return v end
    if (k == "SetBackdrop" or k == "SetBackdropColor" or k == "SetBackdropBorderColor") and not rawget(self, "_backdrop") then
        return nil
    end
    -- los metodos de WoW empiezan por mayuscula; los campos propios (bgTex...) son nil
    if type(k) == "string" and k:match("^%u") then return function() return nil end end
    return nil
end
local allFrames = {}
local function NewObj(kind, parent)
    local o = setmetatable({ _kind = kind, _scripts = {}, _shown = true, _parent = parent,
        _w = 100, _h = 20, _checked = false, _text = "" }, Frame)
    allFrames[#allFrames + 1] = o
    return o
end
function Frame:SetScript(ev, fn) self._scripts[ev] = fn end
function Frame:GetScript(ev) return self._scripts[ev] end
function Frame:HookScript(ev, fn)
    local old = self._scripts[ev]
    self._scripts[ev] = function(...) if old then old(...) end fn(...) end
end
function Frame:Fire(ev, ...) local f = self._scripts[ev]; if f then return f(self, ...) end end
function Frame:Show() if not self._shown then self._shown = true; self:Fire("OnShow") end end
function Frame:Hide() if self._shown then self._shown = false; self:Fire("OnHide") end end
function Frame:IsShown() return self._shown end
function Frame:IsVisible()
    local f = self
    while f do if not f._shown then return false end f = f._parent end
    return true
end
function Frame:SetShown(v) if v then self:Show() else self:Hide() end end
function Frame:CreateTexture() return NewObj("Texture", self) end
function Frame:CreateFontString() return NewObj("FontString", self) end
function Frame:SetText(t) self._text = t end
function Frame:SetPoint(...) self._points = self._points or {}; self._points[#self._points + 1] = { ... } end
function Frame:ClearAllPoints() self._points = {} end
function Frame:SetAlpha(a) self._alpha = a end
function Frame:GetAlpha() return self._alpha or 1 end
function Frame:SetTexture(t) self._texture = t end
function Frame:SetWordWrap(v) self._wrap = v end
function Frame:SetMaxLines(n) self._maxLines = n end
function Frame:GetText() return self._text end
function Frame:SetFormattedText(fmt, ...) self._text = string.format(fmt, ...) end
function Frame:GetStringWidth() return #(tostring(self._text or "")) * 6 end
function Frame:GetStringHeight() return 12 end
function Frame:SetSize(w, h) self._w, self._h = w, h end
function Frame:SetWidth(w) self._w = w end
function Frame:SetHeight(h) self._h = h end
function Frame:GetWidth() return self._w end
function Frame:GetHeight() return self._h end
function Frame:GetFrameLevel() return 1 end
function Frame:GetEffectiveScale() return 1 end
function Frame:GetCenter() return 0, 0 end
function Frame:GetPoint() return "CENTER", nil, "CENTER", 0, 0 end
function Frame:GetParent() return self._parent end
function Frame:IsEnabled() return true end
function Frame:SetChecked(v) self._checked = v and true or false end
function Frame:GetChecked() return self._checked end
function Frame:SetHighlightTexture() self._hl = NewObj("Texture", self) end
function Frame:GetHighlightTexture() return self._hl or NewObj("Texture", self) end
function Frame:SetThumbTexture() self._thumb = NewObj("Texture", self) end
function Frame:GetThumbTexture() return self._thumb or NewObj("Texture", self) end
function Frame:SetValue(v) self._value = v; self:Fire("OnValueChanged", v) end
function Frame:GetValue() return self._value end
function Frame:RegisterEvent(ev)
    _G.__events[ev] = _G.__events[ev] or {}
    for _, f in ipairs(_G.__events[ev]) do if f == self then return end end  -- como en WoW: registrar dos veces no duplica
    table.insert(_G.__events[ev], self)
end
function Frame:Click(btn)
    if self._kind == "CheckButton" then self._checked = not self._checked end
    self:Fire("OnClick", btn or "LeftButton")
end

__events = {}
__allFrames = allFrames
function CreateFrame(kind, name, parent, template)
    local f = NewObj(kind, parent)
    f._backdrop = (template == "BackdropTemplate")
    f._name = name
    if name then _G[name] = f end
    return f
end
function FireEvent(ev, ...)
    for _, f in ipairs(__events[ev] or {}) do f:Fire("OnEvent", ev, ...) end
end

UIParent = CreateFrame("Frame", "UIParent")
Minimap = CreateFrame("Frame", "Minimap")
WorldMapFrame = CreateFrame("Frame", "WorldMapFrame"); WorldMapFrame._shown = false; WorldMapFrame.ScrollContainer = {}; WorldMapFrame.mapID = false
GameTooltip = CreateFrame("GameTooltip", "GameTooltip")
DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) if __verbose then print("[chat] " .. m) end __chat[#__chat + 1] = m end }
__chat = {}
UISpecialFrames = {}
BackdropTemplateMixin = {}  -- cliente moderno: el fondo requiere la plantilla
RAID_CLASS_COLORS = {
    DRUID = { r = 1, g = 0.49, b = 0.04 }, HUNTER = { r = 0.67, g = 0.83, b = 0.45 }, ROGUE = { r = 1, g = 0.96, b = 0.41 },
    WARRIOR = { r = 0.78, g = 0.61, b = 0.43 }, MAGE = { r = 0.41, g = 0.8, b = 0.94 }, PRIEST = { r = 1, g = 1, b = 1 },
    WARLOCK = { r = 0.58, g = 0.51, b = 0.79 }, SHAMAN = { r = 0, g = 0.44, b = 0.87 }, PALADIN = { r = 0.96, g = 0.55, b = 0.73 },
}
LOCALIZED_CLASS_NAMES_MALE = { DRUID = "Druida", HUNTER = "Cazador", ROGUE = "Pícaro", WARRIOR = "Guerrero", MAGE = "Mago",
    PRIEST = "Sacerdote", WARLOCK = "Brujo", SHAMAN = "Chamán", PALADIN = "Paladín" }
CLASS_ICON_TCOORDS = { DRUID = { 0.75, 1, 0, 0.25 }, HUNTER = { 0, 0.25, 0.25, 0.5 }, ROGUE = { 0.49609375, 0.7421875, 0, 0.25 },
    WARRIOR = { 0, 0.25, 0, 0.25 }, MAGE = { 0.25, 0.49609375, 0, 0.25 }, PRIEST = { 0.49609375, 0.7421875, 0.25, 0.5 },
    WARLOCK = { 0.7421875, 0.98828125, 0.25, 0.5 }, SHAMAN = { 0.25, 0.49609375, 0.25, 0.5 }, PALADIN = { 0, 0.25, 0.5, 0.75 } }

-- Reloj de juego (GetTime) y reloj real (time/date), controlables desde las pruebas
__now, __clock = 1000, 1797811200   -- lunes 21-12-2026 00:00 UTC
function GetTime() return __now end
function SetTime(t) __now = t end
function SetClock(epoch) __clock = epoch end
time = function(t) if t then return os.time(t) end return __clock end
date = function(fmt, t)
    if fmt == "*t" then fmt = "!*t" end   -- la hora UTC hace de hora local
    return os.date(fmt, t or __clock)
end

-- Temporizadores con hora de vencimiento
local timers = {}
C_Timer = {
    After = function(d, fn) timers[#timers + 1] = { at = __now + (tonumber(d) or 0), fn = fn } end,
}
-- sin argumento: una pasada por todos los pendientes; con hora: los que vencen hasta esa hora, en orden
function RunTimers(untilT)
    if not untilT then local t = timers; timers = {}; for _, e in ipairs(t) do e.fn() end return end
    local guard = 0
    while guard < 100000 do
        guard = guard + 1
        local bestI
        for i, e in ipairs(timers) do if e.at <= untilT and (not bestI or e.at < timers[bestI].at) then bestI = i end end
        if not bestI then break end
        local e = table.remove(timers, bestI)
        if e.at > __now then __now = e.at end
        e.fn()
    end
    if untilT > __now then __now = untilT end
end
function PendingTimers() return #timers end
function NextTimerAt()
    local best
    for _, e in ipairs(timers) do if not best or e.at < best then best = e.at end end
    return best
end
function Advance(dt) RunTimers(__now + dt) end

-- Mensajes de addon: se guardan en __sent
__sent = {}
__prefixes = {}
C_ChatInfo = {
    RegisterAddonMessagePrefix = function(p) __prefixes[p] = true return true end,
    IsAddonMessagePrefixRegistered = function(p) return __prefixes[p] or false end,
    SendAddonMessage = function(prefix, msg, channel)
        __sent[#__sent + 1] = { prefix = prefix, msg = msg, channel = channel, t = __now }
        return true
    end,
}

function GetLocale() return "esES" end
function UnitClass() return "Druida", "DRUID" end
function UnitName() return "Tester" end
function UnitExists() return false end
function UnitAffectingCombat() return false end
function UnitFactionGroup() return "Horde" end
function UnitGUID(u) if u == "player" then return "Player-1-00000001" end end
function UnitLevel() return 60 end
function IsInInstance() return false, "none" end
function GetInstanceInfo() return "Kalimdor", "none", 0, "", 0, 0, false, 1 end
function IsInGuild() return GetGuildInfo("player") ~= nil end
function GetGuildInfo() return nil end
function GetNumGuildMembers() return 0, 0 end
function GetGuildRosterInfo() return nil end
C_GuildInfo = { GuildRoster = function() end }
C_NamePlate = { GetNamePlateForUnit = function() return nil end }
function GetCVar() return "1" end
__cursor = { 0, 0 }
function GetCursorPosition() return __cursor[1], __cursor[2] end
function ReloadUI() print("[reload]") end
function PlaySound() end
function geterrorhandler() return function(e) error(e, 0) end end
function GetAddOnMetadata() return "0.11.0" end
function IsShiftKeyDown() return false end
function IsControlKeyDown() return false end
function IsAltKeyDown() return false end
GetNumShapeshiftForms = function() return 0 end

-- Cualquier otro global desconocido es un comodin; las librerias estandar vienen de __BASE
local base = __BASE
setmetatable(_G, { __index = function(t, k)
    if base and base[k] ~= nil then return base[k] end
    if type(k) == "string" and k:match("^__") then return nil end
    local s = Stub(k); rawset(t, k, s); return s
end })
-- algunos que deben ser nil para que el addon tome el camino clasico
issecretvalue = false
C_AddOns = false

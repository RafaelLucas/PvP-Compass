local ADDON, ns = ...

-- ===========================================================================
-- Icono de rol encima de la placa de nombre de cada jugador enemigo.
-- Marco propio (padre UIParent) anclado a la placa: no se tocan los marcos de Blizzard.
-- Sanador: grande (30 px) con brillo verde si es seguro. Tanque y DPS: 17 px.
-- Si el rol es una suposicion: atenuado y con "?".
-- ===========================================================================

local TEX = "Interface\\LFGFrame\\UI-LFG-ICON-ROLES"
local COORDS = {
    TANK = { 0, 19 / 64, 22 / 64, 41 / 64 },
    HEALER = { 20 / 64, 39 / 64, 1 / 64, 20 / 64 },
    DAMAGER = { 20 / 64, 39 / 64, 22 / 64, 41 / 64 },
}
local BIG, SMALL, GLOW = 30, 17, 56
local GUESS_ALPHA = 0.55

ns.ROLE_TEXTURE = TEX

function ns.RoleIconCoords(role)
    local c = COORDS[role]
    if c then return c[1], c[2], c[3], c[4] end
end

local frames = {}   -- unidad nameplateN -> marco

function ns.RolePlateFor(unit) return frames[unit] end

local function IsEnemyPlayer(unit)
    local ok, yes = pcall(function()
        return UnitExists(unit) and UnitIsPlayer(unit) and UnitCanAttack("player", unit)
    end)
    return ok and not ns.isSecret(yes) and yes and true or false
end

local function GetFrame(unit)
    local f = frames[unit]
    if f then return f end
    f = CreateFrame("Frame", nil, UIParent)
    f:SetSize(BIG, BIG)
    f:SetFrameStrata("LOW")
    f.glow = f:CreateTexture(nil, "BACKGROUND")
    f.glow:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
    f.glow:SetBlendMode("ADD")
    f.glow:SetVertexColor(0.2, 1, 0.3)
    f.glow:SetSize(GLOW, GLOW)
    f.glow:SetPoint("CENTER")
    f.icon = f:CreateTexture(nil, "ARTWORK")
    f.icon:SetTexture(TEX)
    f.icon:SetPoint("CENTER")
    f.q = f:CreateFontString(nil, "OVERLAY")
    f.q:SetFont(ns.UI and ns.UI.font or "Fonts\\FRIZQT__.TTF", 12, "OUTLINE")
    f.q:SetPoint("BOTTOMRIGHT", f.icon, "BOTTOMRIGHT", 4, -2)
    f.q:SetText("?")
    f:Hide()
    frames[unit] = f
    return f
end

local function Paint(f, role, sure)
    local size = (role == "HEALER") and BIG or SMALL
    f:SetSize(size, size)
    f.icon:SetSize(size, size)
    f.icon:SetTexCoord(ns.RoleIconCoords(role))
    f.icon:SetAlpha(sure and 1 or GUESS_ALPHA)
    f.glow:SetShown(role == "HEALER" and sure)
    f.q:SetShown(not sure)
    f._role, f._sure = role, sure
end

local function Update(unit)
    local f = frames[unit]
    if not (ns.db and ns.db.showRoles) or not IsEnemyPlayer(unit) then
        if f then f:Hide() end
        return
    end
    local plate
    if C_NamePlate and C_NamePlate.GetNamePlateForUnit then
        local ok, p = pcall(C_NamePlate.GetNamePlateForUnit, unit)
        if ok and type(p) == "table" then plate = p end
    end
    local role, sure = ns.RoleObserve(unit)
    if not plate or not role then
        if f then f:Hide() end
        return
    end
    f = f or GetFrame(unit)
    f:ClearAllPoints()
    f:SetPoint("BOTTOM", plate, "TOP", 0, 2)
    Paint(f, role, sure)
    f:Show()
end

-- Vuelve a pintar todas las placas (al cambiar la opcion)
function ns.RolePlatesRefresh()
    for i = 1, 40 do
        local unit = "nameplate" .. i
        local okE, exists = pcall(UnitExists, unit)
        if (okE and exists and not ns.isSecret(exists)) or frames[unit] then Update(unit) end
    end
end

local function Safe(fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then
        ns.rolesError = tostring(err)   -- visible en /pvpc debug
        return false
    end
    return true
end

ns.On("NAME_PLATE_UNIT_ADDED", function(unit)
    if type(unit) == "string" then Safe(Update, unit) end
end)
ns.On("NAME_PLATE_UNIT_REMOVED", function(unit)
    local f = type(unit) == "string" and frames[unit]
    if f then f:Hide() end
end)

ns.OnInit(function()
    local driver = CreateFrame("Frame")
    local acc = 0
    driver:SetScript("OnUpdate", function(_, elapsed)
        acc = acc + elapsed
        if acc < 0.5 then return end
        acc = 0
        local ok = Safe(function()
            for unit, f in pairs(frames) do
                if f:IsShown() then Update(unit) end
            end
        end)
        if not ok then
            driver:SetScript("OnUpdate", nil)
            geterrorhandler()(ns.rolesError)
        end
    end)
end)

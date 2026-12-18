local ADDON, ns = ...

-- ===========================================================================
-- Icono de rol encima de la placa de nombre de cada jugador enemigo.
-- Marco propio (padre UIParent) anclado a la placa: no se tocan los marcos de Blizzard.
-- Sanador: grande (30 px) con brillo verde si es seguro. Tanque y DPS: 17 px.
-- Si el rol es una suposicion: atenuado y con "?".
-- ===========================================================================

local TEX = "Interface\\LFGFrame\\UI-LFG-ICON-ROLES"
-- cuadros de 67/256 de la textura UI-LFG-ICON-ROLES (los mismos que GetTexCoordsForRole)
local A, B2 = 67 / 256, 134 / 256
local COORDS = {
    TANK = { 0, A, A, B2 },
    HEALER = { A, B2, 0, A },
    DAMAGER = { A, B2, A, B2 },
}
local BIG, SMALL, GLOW = 30, 17, 56
local GUESS_ALPHA = 0.7
local GAP_LEFT, GAP_RIGHT = 22, 28   -- por fuera del emblema de faccion y de la caja del nivel
local OFFSET_LIMIT = 100
ns.ROLE_OFFSET_LIMIT = OFFSET_LIMIT

ns.ROLE_TEXTURE = TEX

-- Donde anclar el icono: devuelve marco, punto del icono, punto del marco, x, y.
-- Se ancla a partes de la placa (nombre o barra de vida) sin medirlas: son regiones restringidas.
function ns.RoleAnchor(plate)
    local db = ns.db or {}
    local pos = db.rolePos or "top"
    local dx, dy = tonumber(db.roleX) or 0, tonumber(db.roleY) or 0
    local uf, name, bar
    pcall(function()
        uf = type(plate.UnitFrame) == "table" and plate.UnitFrame or nil
        name = uf and type(uf.name) == "table" and uf.name or nil
        bar = uf and type(uf.healthBar) == "table" and uf.healthBar or nil
    end)
    if pos == "left" then
        return bar or plate, "RIGHT", "LEFT", (bar and -GAP_LEFT or 0) + dx, dy
    elseif pos == "right" then
        return bar or plate, "LEFT", "RIGHT", (bar and GAP_RIGHT or 0) + dx, dy
    end
    return name or bar or plate, "BOTTOM", "TOP", dx, 2 + dy
end

function ns.RoleIconCoords(role)
    local c = COORDS[role]
    if c then return c[1], c[2], c[3], c[4] end
end

local frames = {}   -- unidad nameplateN -> marco
local why = {}      -- unidad -> por que se mostro o no el icono la ultima vez (para /pvpc debug)
local testUntil = 0 -- /pvpc rolestest: hasta cuando se pone un icono en todas las placas (tambien PNJ)

local function Testing() return GetTime() < testUntil end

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
    f.q:SetFont(ns.UI and ns.UI.font or "Fonts\\FRIZQT__.TTF", 16, "OUTLINE")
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
    if not (ns.db and ns.db.showRoles) then
        why[unit] = "opción desactivada"
        if f then f:Hide() end
        return
    end
    local testing = Testing()
    if not testing and not IsEnemyPlayer(unit) then
        why[unit] = "no es un jugador enemigo"
        if f then f:Hide() end
        return
    end
    local plate
    if not (C_NamePlate and C_NamePlate.GetNamePlateForUnit) then
        why[unit] = "no existe C_NamePlate.GetNamePlateForUnit"
    else
        local ok, p = pcall(C_NamePlate.GetNamePlateForUnit, unit)
        if not ok then
            why[unit] = "error al pedir la placa: " .. tostring(p)
        elseif ns.isSecret(p) then
            why[unit] = "placa secreta"
        elseif type(p) ~= "table" then
            why[unit] = "placa no encontrada (" .. type(p) .. ")"
        else
            plate = p
        end
    end
    local role, sure
    if testing then
        role, sure = "HEALER", true
    else
        role, sure = ns.RoleObserve(unit)
    end
    if not plate or not role then
        if not role then why[unit] = "sin rol" end
        if f then f:Hide() end
        return
    end
    f = f or GetFrame(unit)
    f:ClearAllPoints()
    local target, point, rel, x, y = ns.RoleAnchor(plate)
    local okA, errA = pcall(f.SetPoint, f, point, target, rel, x, y)
    if not okA then
        why[unit] = "no se puede anclar a la placa: " .. tostring(errA)
        f:Hide()
        return
    end
    Paint(f, role, sure)
    f:Show()
    why[unit] = testing and "icono de prueba puesto" or "icono puesto"
end

-- Lineas de diagnostico para /pvpc debug. Cada dato se lee por separado y a prueba de
-- valores secretos. Las placas son regiones restringidas: no se miden (GetCenter da error
-- y marca el addon), y un marco anclado a ellas tampoco.
function ns.RolesDiag()
    local lines = {}
    local function S(v)
        if ns.isSecret(v) then return "<secreto>" end
        local ok, t = pcall(tostring, v)
        return ok and t or "<ilegible>"
    end
    local function Try(label, fn)
        local ok, res = pcall(fn)
        if ok then return res end
        return label .. " |cffff5555error:|r " .. S(res)
    end
    local shown = 0
    for _, f in pairs(frames) do if f:IsShown() then shown = shown + 1 end end
    lines[#lines + 1] = "Roles: opción " .. (ns.db.showRoles and "activada" or "desactivada") ..
        " · iconos puestos " .. shown .. " · C_NamePlate " .. (C_NamePlate and "sí" or "no") ..
        (Testing() and (" · |cff33ff55prueba activa " .. math.floor(testUntil - GetTime()) .. " s|r") or "") ..
        (ns.rolesError and (" · |cffff5555error:|r " .. S(ns.rolesError)) or "")

    local players, npcs, withIcon = {}, 0, {}
    for i = 1, 40 do
        local unit = "nameplate" .. i
        local okE, exists = pcall(UnitExists, unit)
        if okE and not ns.isSecret(exists) and exists then
            local okP, isPlayer = pcall(UnitIsPlayer, unit)
            if okP and not ns.isSecret(isPlayer) and isPlayer then
                players[#players + 1] = unit
            else
                npcs = npcs + 1
                if frames[unit] and frames[unit]:IsShown() then withIcon[#withIcon + 1] = unit end
            end
        end
    end
    lines[#lines + 1] = "  placas: " .. #players .. " de jugadores · " .. npcs .. " de PNJ" ..
        (#withIcon > 0 and (" (con icono: " .. table.concat(withIcon, ", ") .. ")") or "")

    for idx, unit in ipairs(players) do
        if idx > 8 then break end
        local okC, _, class = pcall(UnitClass, unit)
        if not okC or ns.isSecret(class) then class = nil end
        local name = ns.UnitFullName(unit)
        local parts = { unit, name or "<nombre no legible>", class or "<clase no legible>" }
        parts[#parts + 1] = Try("enemigo", function()
            local a = UnitCanAttack("player", unit)
            return ns.isSecret(a) and "enemigo <secreto>" or (a and "enemigo" or "aliado")
        end)
        parts[#parts + 1] = Try("rol", function()
            local role, sure = ns.RoleGet(name, class)
            return "rol " .. tostring(role) .. (sure and " seguro" or " posible")
        end)
        parts[#parts + 1] = why[unit] or "sin evento de placa"
        local f = frames[unit]
        if f then
            parts[#parts + 1] = Try("icono", function()
                local tex = f.icon.GetTexture and f.icon:GetTexture()
                return "icono " .. (f:IsShown() and "mostrado" or "oculto") ..
                    " · visible " .. S(f:IsVisible()) .. " · textura " .. S(tex) ..
                    " · alpha " .. S(f.icon:GetAlpha()) .. " · anclajes " .. S(f:GetNumPoints())
            end)
        end
        parts[#parts + 1] = Try("placa", function()
            local plate = C_NamePlate and C_NamePlate.GetNamePlateForUnit(unit)
            if ns.isSecret(plate) then return "placa <secreta>" end
            if type(plate) ~= "table" then return "placa no encontrada (" .. type(plate) .. ")" end
            local forb = plate.IsForbidden and plate:IsForbidden()
            local forbTxt = ns.isSecret(forb) and "<secreto>" or (forb and "|cffff5555prohibida|r" or "normal")
            local hb = type(plate.UnitFrame) == "table" and type(plate.UnitFrame.healthBar) == "table"
            return "placa " .. forbTxt .. " · visible " .. S(plate:IsVisible()) .. " · barra de vida " .. (hb and "sí" or "no")
        end)
        lines[#lines + 1] = "  " .. table.concat(parts, " · ")
    end
    return lines
end

-- /pvpc rolestest: icono de sanador en todas las placas (tambien PNJ) durante 60 s,
-- para comprobar en el juego que el icono se ve y donde queda
function ns.RolesTest()
    testUntil = GetTime() + 60
    ns.Print("Prueba de iconos de rol: 60 s en todas las placas, también las de PNJ. Escribe /pvpc debug para ver el estado.")
    ns.RolePlatesRefresh()
    C_Timer.After(60.5, function()
        if not Testing() then ns.RolePlatesRefresh() end
    end)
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
    if type(unit) == "string" and not Safe(Update, unit) then why[unit] = "error: " .. tostring(ns.rolesError) end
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

local ADDON, ns = ...

-- Calaveras en el mapa del mundo en el punto donde acaba un combate:
-- verde si has ganado, roja si has muerto.
-- La posicion del oponente no es legible para un addon, asi que se usa la tuya
-- en el momento de la victoria o de tu muerte.
local MAX_MARKS = 5000
local MAX_VISIBLE = 100
local TEX = "Interface\\TargetingFrame\\UI-RaidTargetingIcons"
local GREEN = { 0.35, 1.0, 0.35 }
local RED   = { 1.0, 0.25, 0.25 }
local PERIODS = { day = 86400, week = 7 * 86400, month = 30 * 86400 }
local HOW_TEXT = {
    kill = "Golpe final",
    honor = "Muerte honorable",
    observed = "Enemigo abatido",
    targeting = "Enemigo que te tenía como objetivo",
}

local pins, shown = {}, 0
local directCount, projectedCount = 0, 0
local acc, lastSig, hooked, revision = 0, "", false, 0

-- ---------------------------------------------------------------------------
-- Posicion del jugador en el mapa
-- ---------------------------------------------------------------------------
function ns.PlayerMapPosition()
    if not (C_Map and C_Map.GetBestMapForUnit and C_Map.GetPlayerMapPosition) then return nil end
    local okM, mapID = pcall(C_Map.GetBestMapForUnit, "player")
    mapID = okM and ns.num(mapID) or nil
    if not mapID then return nil end
    local okP, pos = pcall(C_Map.GetPlayerMapPosition, mapID, "player")
    if not okP or type(pos) ~= "table" or not pos.GetXY then return nil end
    local okX, x, y = pcall(pos.GetXY, pos)
    if not okX then return nil end
    x, y = ns.num(x), ns.num(y)
    if not x or not y or (x == 0 and y == 0) then return nil end
    return mapID, x, y
end

local warned = false
function ns.AddMark(result, info, position, recordedAt, how)
    local mapID, x, y
    if type(position) == "table" then
        mapID, x, y = ns.num(position.m), ns.num(position.x), ns.num(position.y)
    else
        mapID, x, y = ns.PlayerMapPosition()
    end
    if not mapID then
        -- Aviso una sola vez por sesion, para que no falle en silencio
        if not warned then
            warned = true
            ns.Print(ns.T("No se pudo leer tu posición en el mapa: este combate no deja calavera. Escribe /pvpc debug para más datos."))
        end
        return
    end
    local marks = ns.db.history.marks
    marks[#marks + 1] = {
        m = mapID, x = x, y = y, r = result, t = recordedAt or time(), h = how,
        n = info.name, lv = info.level, c = info.class, g = info.guild,
    }
    while #marks > MAX_MARKS do table.remove(marks, 1) end
    revision = revision + 1
end

function ns.RefreshMapMarks()
    revision = revision + 1
end

function ns.MapMarkCount() return shown end

-- ---------------------------------------------------------------------------
-- Pines
-- ---------------------------------------------------------------------------
local function AgoText(t)
    local d = time() - (t or 0)
    if d < 60 then return ns.T("hace unos segundos") end
    if d < 3600 then
        return ns.db.language == "en" and (math.floor(d / 60) .. " min ago") or ("hace " .. math.floor(d / 60) .. " min")
    end
    if d < 86400 then
        return ns.db.language == "en" and (math.floor(d / 3600) .. " h ago") or ("hace " .. math.floor(d / 3600) .. " h")
    end
    return ns.db.language == "en" and (math.floor(d / 86400) .. " d ago") or ("hace " .. math.floor(d / 86400) .. " d")
end

local function ShowTooltip(pin)
    local m = pin.mark
    if not m then return end
    GameTooltip:SetOwner(pin, "ANCHOR_LEFT", -8, 0)
    if m.r == "win" then
        GameTooltip:AddLine(ns.T("Victoria"), GREEN[1], GREEN[2], GREEN[3])
    else
        GameTooltip:AddLine(ns.T("Derrota"), RED[1], RED[2], RED[3])
    end
    local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[m.c or ""]
    if c then
        GameTooltip:AddLine(m.n or "?", c.r, c.g, c.b)
    else
        GameTooltip:AddLine(m.n or "?", 1, 1, 1)
    end
    local cls = (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[m.c or ""]) or ""
    GameTooltip:AddLine(ns.T("Nivel") .. " " .. (m.lv and tostring(m.lv) or "??") .. " " .. cls, 1, 1, 1)
    if m.g then GameTooltip:AddLine("<" .. m.g .. ">", 0.72, 0.75, 0.82) end
    local how = HOW_TEXT[m.h]
    if how then GameTooltip:AddLine(ns.T(how), 0.8, 0.8, 0.8) end
    if m.t then GameTooltip:AddLine(date("%d/%m/%Y %H:%M", m.t), 0.6, 0.65, 0.72) end
    GameTooltip:AddLine(AgoText(m.t), 0.6, 0.65, 0.72)
    GameTooltip:Show()
end

local function GetPin(i, canvas)
    local p = pins[i]
    if not p then
        p = CreateFrame("Frame", nil, canvas)
        p:SetSize(11, 11)
        p.shadow = p:CreateTexture(nil, "BACKGROUND")
        p.shadow:SetPoint("CENTER")
        p.shadow:SetSize(14, 14)
        p.shadow:SetTexture(TEX)
        p.shadow:SetTexCoord(0.75, 1, 0.25, 0.5)
        p.shadow:SetVertexColor(0, 0, 0, 0.7)
        p.tex = p:CreateTexture(nil, "OVERLAY")
        p.tex:SetAllPoints()
        p.tex:SetTexture(TEX)
        p.tex:SetTexCoord(0.75, 1, 0.25, 0.5) -- calavera (icono 8)
        p:EnableMouse(true)
        p:SetScript("OnEnter", ShowTooltip)
        p:SetScript("OnLeave", function() GameTooltip:Hide() end)
        pins[i] = p
    end
    if p:GetParent() ~= canvas then p:SetParent(canvas) end
    return p
end

local function GetCanvas()
    if not WorldMapFrame then return nil end
    if WorldMapFrame.GetCanvas then
        local ok, c = pcall(WorldMapFrame.GetCanvas, WorldMapFrame)
        if ok and c then return c end
    end
    return WorldMapFrame.ScrollContainer and WorldMapFrame.ScrollContainer.Child
end

local function CurrentMapID()
    if WorldMapFrame.GetMapID then
        local ok, m = pcall(WorldMapFrame.GetMapID, WorldMapFrame)
        if ok then return ns.num(m) end
    end
    return ns.num(WorldMapFrame.mapID)
end

local function CanvasScale()
    if WorldMapFrame.GetCanvasScale then
        local ok, s = pcall(WorldMapFrame.GetCanvasScale, WorldMapFrame)
        s = ok and ns.num(s) or nil
        if s and s > 0 then return s end
    end
    return 1
end

function ns.MapName(id)
    if not id or not (C_Map and C_Map.GetMapInfo) then return nil end
    local ok, info = pcall(C_Map.GetMapInfo, id)
    if ok and type(info) == "table" and type(info.name) == "string" then return info.name end
    return nil
end

-- Lleva una marca guardada en un mapa de zona al mapa que se esta viendo (continente, mundo...)
local function Project(m, target)
    if not (C_Map and C_Map.GetWorldPosFromMapPos and C_Map.GetMapPosFromWorldPos and CreateVector2D) then return nil end
    local ok, cont, wpos = pcall(C_Map.GetWorldPosFromMapPos, m.m, CreateVector2D(m.x, m.y))
    if not ok or not cont or not wpos then return nil end
    local ok2, pos = pcall(C_Map.GetMapPosFromWorldPos, cont, wpos, target)
    if not ok2 or type(pos) ~= "table" or not pos.GetXY then return nil end
    local ok3, x, y = pcall(pos.GetXY, pos)
    x, y = ok3 and ns.num(x) or nil, ok3 and ns.num(y) or nil
    if x and y and x >= 0 and x <= 1 and y >= 0 and y <= 1 then return x, y end
    return nil
end

local function IsVisible(m, now)
    if m.r == "win" then
        if ns.db.showWinMarks == false then return false end
    elseif ns.db.showLossMarks == false then
        return false
    end
    local period = PERIODS[ns.db.mapMarkPeriod]
    return not period or now - (m.t or 0) <= period
end

local function Update()
    local canvas = GetCanvas()
    local count = 0
    directCount, projectedCount = 0, 0
    if canvas and ns.db.showMapMarks then
        local mapID = CurrentMapID()
        local cw, ch = canvas:GetWidth(), canvas:GetHeight()
        local scale = 1 / CanvasScale()  -- el pin compensa el zoom para mantener su tamaño
        if mapID and cw > 0 and ch > 0 then
            local now, visible = time(), {}
            for i = #ns.db.history.marks, 1, -1 do
                local m = ns.db.history.marks[i]
                local nx, ny
                if IsVisible(m, now) then
                    if m.m == mapID then
                        nx, ny = m.x, m.y
                    else
                        nx, ny = Project(m, mapID)
                    end
                end
                if nx then
                    visible[#visible + 1] = { mark = m, x = nx, y = ny }
                    if #visible >= MAX_VISIBLE then break end
                end
            end
            -- Draw older pins first so the most recent mark remains visible when pins overlap.
            for i = #visible, 1, -1 do
                local item = visible[i]
                local m = item.mark
                count = count + 1
                if m.m == mapID then directCount = directCount + 1 else projectedCount = projectedCount + 1 end
                local p = GetPin(count, canvas)
                p:SetScale(scale)
                p:SetFrameStrata("FULLSCREEN_DIALOG")
                p:SetFrameLevel(math.max(canvas:GetFrameLevel() + 2500, 3000))
                p:ClearAllPoints()
                p:SetPoint("CENTER", canvas, "TOPLEFT", (item.x * cw) / scale, -(item.y * ch) / scale)
                local col = (m.r == "win") and GREEN or RED
                p.tex:SetVertexColor(col[1], col[2], col[3])
                p.mark = m
                p:Show()
            end
        end
    end
    for i = count + 1, #pins do pins[i]:Hide() end
    shown = count
end

local function Signature()
    local canvas = GetCanvas()
    if not canvas then return "" end
    return table.concat({
        tostring(CurrentMapID()), string.format("%.3f", CanvasScale()),
        string.format("%d", canvas:GetWidth()), string.format("%d", canvas:GetHeight()),
        #ns.db.history.marks, revision, math.floor(time() / 60), tostring(ns.db.showMapMarks),
        tostring(ns.db.showWinMarks), tostring(ns.db.showLossMarks), tostring(ns.db.mapMarkPeriod),
    }, "|")
end

-- Datos para /pvpc debug
function ns.MapMarksInfo()
    local marks = ns.db.history.marks
    local info = { shown = shown, total = #marks, onMap = directCount, projected = projectedCount, canvas = false,
        enabled = ns.db.showMapMarks and true or false }
    if WorldMapFrame then
        info.canvas = GetCanvas() and true or false
        local ok, id = pcall(CurrentMapID)
        info.mapID = ok and id or nil
    end
    return info
end

ns.OnInit(function()
    local driver = CreateFrame("Frame")
    driver:SetScript("OnUpdate", function(_, elapsed)
        acc = acc + elapsed
        if acc < 0.25 then return end
        acc = 0
        if not WorldMapFrame then return end
        if not hooked then
            hooked = true
            pcall(WorldMapFrame.HookScript, WorldMapFrame, "OnShow", function() lastSig = "" end)
        end
        if not WorldMapFrame:IsShown() then return end
        local ok, err = pcall(function()
            local sig = Signature()
            if sig ~= lastSig then
                lastSig = sig
                Update()
            end
        end)
        if not ok then
            driver:SetScript("OnUpdate", nil)
            geterrorhandler()(err)
        end
    end)
end)

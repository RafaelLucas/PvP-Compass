local ADDON, ns = ...

-- Calaveras en el mapa del mundo en el punto donde acaba un combate:
-- verde si has ganado, roja si has muerto.
-- La posicion del oponente no es legible para un addon, asi que se usa la tuya
-- en el momento de la victoria o de tu muerte.
local MAX_MARKS = 50
local TEX = "Interface\\TargetingFrame\\UI-RaidTargetingIcons"
local GREEN = { 0.35, 1.0, 0.35 }
local RED   = { 1.0, 0.25, 0.25 }

local pins, shown = {}, 0
local acc, lastSig, hooked = 0, "", false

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

function ns.AddMark(result, info)
    local mapID, x, y = ns.PlayerMapPosition()
    if not mapID then return end
    local marks = ns.db.history.marks
    marks[#marks + 1] = {
        m = mapID, x = x, y = y, r = result, t = time(),
        n = info.name, lv = info.level, c = info.class, g = info.guild,
    }
    while #marks > MAX_MARKS do table.remove(marks, 1) end
end

function ns.MapMarkCount() return shown end

-- ---------------------------------------------------------------------------
-- Pines
-- ---------------------------------------------------------------------------
local function AgoText(t)
    local d = time() - (t or 0)
    if d < 60 then return "hace unos segundos" end
    if d < 3600 then return "hace " .. math.floor(d / 60) .. " min" end
    if d < 86400 then return "hace " .. math.floor(d / 3600) .. " h" end
    return "hace " .. math.floor(d / 86400) .. " d"
end

local function ShowTooltip(pin)
    local m = pin.mark
    if not m then return end
    GameTooltip:SetOwner(pin, "ANCHOR_RIGHT")
    if m.r == "win" then
        GameTooltip:AddLine("Victoria", GREEN[1], GREEN[2], GREEN[3])
    else
        GameTooltip:AddLine("Derrota", RED[1], RED[2], RED[3])
    end
    local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[m.c or ""]
    if c then
        GameTooltip:AddLine(m.n or "?", c.r, c.g, c.b)
    else
        GameTooltip:AddLine(m.n or "?", 1, 1, 1)
    end
    local cls = (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[m.c or ""]) or ""
    GameTooltip:AddLine("Nivel " .. (m.lv and tostring(m.lv) or "??") .. " " .. cls, 1, 1, 1)
    if m.g then GameTooltip:AddLine("<" .. m.g .. ">", 0.72, 0.75, 0.82) end
    GameTooltip:AddLine(AgoText(m.t), 0.6, 0.65, 0.72)
    GameTooltip:Show()
end

local function GetPin(i, canvas)
    local p = pins[i]
    if not p then
        p = CreateFrame("Frame", nil, canvas)
        p:SetSize(22, 22)
        p.shadow = p:CreateTexture(nil, "BACKGROUND")
        p.shadow:SetPoint("CENTER")
        p.shadow:SetSize(27, 27)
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

local function Update()
    local canvas = GetCanvas()
    local count = 0
    if canvas and ns.db.showMapMarks then
        local mapID = CurrentMapID()
        local cw, ch = canvas:GetWidth(), canvas:GetHeight()
        local scale = 1 / CanvasScale()  -- el pin compensa el zoom para mantener su tamaño
        for _, m in ipairs(ns.db.history.marks) do
            if m.m == mapID then
                count = count + 1
                local p = GetPin(count, canvas)
                p:SetScale(scale)
                p:SetFrameLevel(canvas:GetFrameLevel() + 600)
                p:ClearAllPoints()
                p:SetPoint("CENTER", canvas, "TOPLEFT", (m.x * cw) / scale, -(m.y * ch) / scale)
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
        #ns.db.history.marks, tostring(ns.db.showMapMarks),
    }, "|")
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

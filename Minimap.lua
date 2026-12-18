local ADDON, ns = ...

local btn

local function UpdatePosition()
    local angle = math.rad(ns.db.minimapAngle or 215)
    local radius = (Minimap:GetWidth() / 2) + 5
    btn:ClearAllPoints()
    btn:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

function ns.UpdateMinimapButton()
    if not btn then return end
    if ns.db.minimapHide then btn:Hide() else btn:Show(); UpdatePosition() end
end

local function atan2(y, x)
    if math.atan2 then return math.atan2(y, x) end
    return math.atan(y, x)
end

local function OnDragUpdate()
    local mx, my = Minimap:GetCenter()
    local px, py = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale()
    px, py = px / scale, py / scale
    ns.db.minimapAngle = math.deg(atan2(py - my, px - mx))
    UpdatePosition()
end

ns.OnInit(function()
    btn = CreateFrame("Button", "PvPCompassMinimapButton", Minimap)
    btn:SetSize(31, 31)
    btn:SetFrameStrata("MEDIUM")
    btn:SetFrameLevel(8)
    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    btn:RegisterForDrag("LeftButton")

    local overlay = btn:CreateTexture(nil, "OVERLAY")
    overlay:SetSize(53, 53)
    overlay:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    overlay:SetPoint("TOPLEFT")
    local bg = btn:CreateTexture(nil, "BACKGROUND")
    bg:SetSize(20, 20)
    bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    bg:SetPoint("TOPLEFT", 7, -5)
    local cls = ns.ActiveClass and ns.ActiveClass()
    local icon = btn:CreateTexture(nil, "ARTWORK")
    icon:SetSize(17, 17)
    icon:SetTexture((cls and cls.icon) or "Interface\\Icons\\Ability_Druid_CatForm")
    icon:SetTexCoord(0.05, 0.95, 0.05, 0.95)
    icon:SetPoint("TOPLEFT", 7, -6)
    btn:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    btn:SetScript("OnClick", function(_, button)
        if button == "RightButton" then
            ns.SetLocked(not ns.db.locked)
        elseif IsAltKeyDown and IsAltKeyDown() then
            if ns.ToggleRanking then ns.ToggleRanking() end
        elseif IsControlKeyDown and IsControlKeyDown() then
            if ns.ToggleHistory then ns.ToggleHistory() end
        elseif IsShiftKeyDown() then
            ns.db.showIcon = not ns.db.showIcon
        elseif ns.ToggleOptions then
            ns.ToggleOptions()
        end
    end)
    btn:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", OnDragUpdate) end)
    btn:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    btn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        local ac = ns.UI and ns.UI.accent or { 0.2, 0.84, 0.78 }
        GameTooltip:AddLine("PvP Compass", ac[1], ac[2], ac[3])
        GameTooltip:AddLine(ns.T("Clic: abrir ajustes"), 1, 1, 1)
        GameTooltip:AddLine(ns.T("Ctrl + clic: historial de combates"), 1, 1, 1)
        GameTooltip:AddLine(ns.T("Alt + clic: ranking de hermandad"), 1, 1, 1)
        GameTooltip:AddLine(ns.T("Mayús + clic: mostrar u ocultar el panel"), 1, 1, 1)
        GameTooltip:AddLine(ns.T("Clic derecho: bloquear o desbloquear"), 1, 1, 1)
        GameTooltip:AddLine(ns.T("Arrastrar: mover el botón"), 0.6, 0.65, 0.72)
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function() GameTooltip:Hide() end)

    ns.UpdateMinimapButton()
end)

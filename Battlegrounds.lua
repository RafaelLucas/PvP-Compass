local ADDON, ns = ...

-- Victorias y derrotas en campos de batalla.
-- Se detectan al terminar la partida leyendo el ganador que expone el cliente
-- y comparandolo con tu faccion. Los empates y las partidas que abandonas antes
-- del final no se cuentan.
local recorded = false   -- la partida actual ya esta anotada
local acc = 0

local function MyFaction()
    local f = UnitFactionGroup and UnitFactionGroup("player")
    if f == "Horde" then return 0 end
    if f == "Alliance" then return 1 end
    return nil
end

local function Winner()
    if C_PvP and C_PvP.GetActiveMatchWinner then
        local ok, w = pcall(C_PvP.GetActiveMatchWinner)
        w = ok and ns.num(w) or nil
        if w then return w end
    end
    if GetBattlefieldWinner then
        local ok, w = pcall(GetBattlefieldWinner)
        w = ok and ns.num(w) or nil
        if w then return w end
    end
    return nil
end

local function Record(name, instanceID, won)
    local B = ns.db.history.bgs
    local key = instanceID and tostring(instanceID) or (name or "?")
    local b = B[key]
    if not b then
        b = { name = name or key, wins = 0, losses = 0 }
        B[key] = b
    end
    if name and name ~= "" then b.name = name end
    if won then b.wins = b.wins + 1 else b.losses = b.losses + 1 end
    b.last = time()
    ns.Print((won and "|cff55ff55" .. ns.T("Victoria") .. "|r" or "|cffff5555" .. ns.T("Derrota") .. "|r") ..
        (ns.db.language == "en" and " in " or " en ") .. (b.name or ns.T("Campo de batalla")))
    if ns.HistoryChanged then ns.HistoryChanged() end
end

local function CheckBG(winnerArg)
    local inInstance, itype = IsInInstance()
    if not inInstance or itype ~= "pvp" then
        recorded = false   -- fuera del campo: la siguiente partida se puede anotar
        return
    end
    if recorded then return end  -- una sola anotacion por partida
    local w = ns.num(winnerArg) or Winner()
    local mine = MyFaction()
    if not w or not mine or (w ~= 0 and w ~= 1) then return end
    recorded = true
    -- Tras un /reload en la pantalla de resultados la variable local se pierde:
    -- la hora guardada evita anotar la misma partida dos veces
    local H = ns.db.history
    if H.lastBGTime and time() - H.lastBGTime < 180 then return end
    H.lastBGTime = time()
    local name, _, _, _, _, _, _, instanceID = GetInstanceInfo()
    Record(name, instanceID, w == mine)
end

function ns.BGTotals()
    local w, l = 0, 0
    for _, b in pairs(ns.db.history.bgs) do
        w = w + (b.wins or 0)
        l = l + (b.losses or 0)
    end
    return w, l
end

function ns.BGClear()
    wipe(ns.db.history.bgs)
    if ns.HistoryChanged then ns.HistoryChanged() end
end

for _, ev in ipairs({ "PVP_MATCH_COMPLETE", "UPDATE_BATTLEFIELD_SCORE", "UPDATE_BATTLEFIELD_STATUS" }) do
    ns.On(ev, function(arg1)
        CheckBG(ev == "PVP_MATCH_COMPLETE" and arg1 or nil)
    end)
end

ns.OnInit(function()
    local driver = CreateFrame("Frame")
    driver:SetScript("OnUpdate", function(_, elapsed)
        acc = acc + elapsed
        if acc < 2 then return end
        acc = 0
        local ok, err = pcall(CheckBG)
        if not ok then
            driver:SetScript("OnUpdate", nil)
            geterrorhandler()(err)
        end
    end)
end)

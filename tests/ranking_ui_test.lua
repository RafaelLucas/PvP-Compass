-- Ventana del ranking de hermandad

local CLASSES = { "MAGE", "HUNTER", "ROGUE", "WARRIOR", "PRIEST", "WARLOCK", "SHAMAN", "PALADIN", "DRUID" }

-- Cliente en hermandad con 19 compañeros + el propio = 20 jugadores
local function Setup(lang)
    local c = NewClient({ guid = "Player-1-00000001" })
    c.GetGuildInfo = function() return "Los Sin Nombre" end
    c.GetUnitName = function() return "Uiss Sorry" end
    Login(c, { language = lang or "es" })
    for i = 1, 19 do
        local z = (i % 3 == 0) and { [489] = i } or {}
        c.NS.RankingMerge({
            guid = string.format("Player-1-%08X", 100 + i), rev = 1, updated = c.time() - i * 3600,
            name = "Nombre" .. i .. " Apellido" .. i, class = CLASSES[(i % #CLASSES) + 1], level = 40,
            week = "2026-W52", month = "2026-12",
            all = { k = i * 10, d = i, w = i * 10 - (z[489] or 0), b = z[489] or 0, z = z },
            wk = { k = 20 - i, d = 1, w = 0, b = 20 - i, z = { [489] = 20 - i } },
            mo = { k = i, d = 0, w = i, b = 0, z = {} },
            zones = { [489] = "Garganta Grito de Guerra" },
        })
    end
    return c
end

local function Under(f, root)
    while f do if f == root then return true end f = f._parent end
    return false
end
local function Texts(c, root)
    local out = {}
    for _, f in ipairs(c.__allFrames) do
        if f._kind == "FontString" and Under(f, root) and f._text ~= "" and f:IsVisible() then out[#out + 1] = tostring(f._text) end
    end
    return out
end

test("abre y pinta", function()
    local c = Setup()
    c.NS.ToggleRanking()
    local win = c.PvPCompassRanking
    ok(win and win:IsShown(), "abre")
    local UI = c.NS.RankingUI
    eq(UI.podium[1].name:GetText():find("Nombre19 Apellido19", 1, true) ~= nil, true, "primero del podio")
    ok(UI.countText:GetText():find("20 jugadores", 1, true), "contador: " .. tostring(UI.countText:GetText()))
    ok(UI.rows[1].name:GetText():find("Nombre19", 1, true), "primera fila")
    c.NS.ToggleRanking()
    ok(not win:IsShown(), "cierra")
end)

test("clic en todo", function()
    local c = Setup()
    c.NS.ToggleRanking()
    local win = c.PvPCompassRanking
    for _, f in ipairs(c.__allFrames) do
        if Under(f, win) and f._scripts.OnClick and f ~= win.closeButton and f:IsVisible() then f:Click() end
        if Under(f, win) and f._scripts.OnMouseWheel then f:Fire("OnMouseWheel", -1); f:Fire("OnMouseWheel", 1) end
        if Under(f, win) and f._scripts.OnEnter then f:Fire("OnEnter"); f:Fire("OnLeave") end
    end
    local UI = c.NS.RankingUI
    for _, o in ipairs(UI.classDropdown.options) do UI.classDropdown.set(o.value); UI.classDropdown:Refresh() end
    UI.classDropdown.set("")
    UI.periodButtons.wk:Click()
    local bgButton
    for _, b in ipairs(UI.categoryButtons) do if b.metric == 489 and b:IsShown() then bgButton = b end end
    ok(bgButton, "boton del campo 489")
    bgButton:Click()
    local expected = c.NS.RankingRows("wk", 489)[1]
    ok(UI.rows[1].name:GetText():find(expected.name, 1, true) or UI.rows[1].name:GetText():find(expected.short, 1, true),
        "primera fila " .. UI.rows[1].name:GetText() .. " vs " .. expected.name)
end)

test("apellido", function()
    local c = Setup()
    c.NS.ToggleRanking()
    local UI = c.NS.RankingUI
    local me
    if UI.surnameCheck:GetChecked() then UI.surnameCheck:Click() end
    for _ = 1, 5 do UI.table:Fire("OnMouseWheel", -1) end   -- la fila propia (0 kills) es la ultima
    for _, r in ipairs(UI.rows) do
        if r:IsShown() and r.data and r.data.isMe then me = r end
    end
    ok(me, "fila propia visible")
    eq(me.name:GetText():find("Sorry", 1, true), nil, "sin apellido: " .. me.name:GetText())
    ok(me.name:GetText():find("Uiss", 1, true))
end)

test("sin hermandad", function()
    local c = Fresh()
    c.NS.ToggleRanking()
    ok(c.PvPCompassRanking:IsShown())
    ok(c.NS.RankingUI.noGuild:IsShown(), "aviso visible")
    eq(c.NS.RankingUI.noGuild:GetText(), "No estás en una hermandad.")
    ok(not c.NS.RankingUI.table:IsShown(), "tabla oculta")
end)

test("ingles", function()
    local c = Setup("en")
    c.NS.ToggleRanking()
    local spanish = { ["Ranking PvP de hermandad"] = true, ["Siempre"] = true, ["Este mes"] = true, ["Esta semana"] = true,
        ["Mostrar apellido"] = true, ["Clase: todas"] = true, ["Mundo"] = true, ["Muertes"] = true }
    for _, t in ipairs(Texts(c, c.PvPCompassRanking)) do
        ok(not spanish[t], "texto en español: " .. t)
        ok(not t:find("jugadores", 1, true), "texto en español: " .. t)
    end
    ok(c.NS.RankingUI.countText:GetText():find("20 players", 1, true))
end)

test("refresco al recibir datos", function()
    local c = Setup()
    c.NS.ToggleRanking()
    c.NS.RankingMerge({
        guid = "Player-1-0000FFFF", rev = 1, updated = c.time(), name = "Zeta Top", class = "MAGE",
        week = "2026-W52", month = "2026-12", all = { k = 999, d = 0, w = 999, b = 0, z = {} },
        wk = { k = 0, d = 0, w = 0, b = 0, z = {} }, mo = { k = 0, d = 0, w = 0, b = 0, z = {} }, zones = {} })
    c.Advance(2)
    ok(c.NS.RankingUI.rows[1].name:GetText():find("Zeta Top", 1, true), "se refresca sola")
end)

local function HeaderTexts(UI)
    local t = {}
    for _, h in ipairs(UI.headers) do if h:IsShown() then t[#t + 1] = h.text:GetText():gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") end end
    return t
end

test("columna de porcentaje", function()
    local c = Setup()
    c.NS.ToggleRanking()
    local UI = c.NS.RankingUI
    local heads = HeaderTexts(UI)
    local idx
    for i, h in ipairs(heads) do if h == "%" then idx = i end end
    ok(idx, "encabezado %: " .. table.concat(heads, ","))
    -- Nombre19: 190 kills y 19 muertes -> 91%
    ok(UI.rows[1].cells[idx]:GetText():find("91%", 1, true), "celda: " .. tostring(UI.rows[1].cells[idx]:GetText()))
end)

test("volver al historial", function()
    local c = Setup()
    c.NS.ToggleHistory()
    c.NS.OpenRanking("history")
    ok(c.NS.RankingUI.backButton:IsShown(), "volver visible")
    c.NS.RankingUI.backButton:Click()
    ok(not c.PvPCompassRanking:IsShown(), "ranking cerrado")
    ok(c.PvPCompassHistory:IsShown(), "historial abierto")
end)

test("volver a ajustes", function()
    local c = Setup()
    c.NS.OpenRanking("options")
    c.NS.RankingUI.backButton:Click()
    ok(c.PvPCompassOptions and c.PvPCompassOptions:IsShown(), "ajustes abiertos")
end)

test("sin origen no hay volver", function()
    local c = Setup()
    c.NS.OpenRanking("history")
    c.PvPCompassRanking:Hide()
    c.SlashCmdList.PVPCOMPASS("ranking")
    ok(not c.NS.RankingUI.backButton:IsShown())
end)

test("un jugador en singular", function()
    local c = NewClient()
    c.GetGuildInfo = function() return "Los Sin Nombre" end
    Login(c, {})
    c.NS.ToggleRanking()
    eq(c.NS.RankingUI.countText:GetText(), "1 jugador")
end)

-- Pruebas generales: el addon carga y las ventanas principales se abren

test("carga y abre ajustes", function()
    local c = Fresh()
    c.NS.ToggleOptions()
    ok(c.PvPCompassOptions:IsShown(), "la ventana de ajustes no se abre")
end)

test("abre el historial", function()
    local c = Fresh()
    c.NS.ToggleHistory()
    ok(c.NS.db.history, "sin historial")
end)

test("locale sin claves duplicadas", function()
    local src
    for _, f in ipairs(__files) do if f.name == "Locale.lua" then src = f.src end end
    ok(src, "Locale.lua")
    local seen, dups = {}, {}
    for line in src:gmatch("[^\n]+") do
        local key = line:match('^%s*%[(".-")%]%s*=')
        if key then
            if seen[key] then dups[#dups + 1] = key end
            seen[key] = true
        end
    end
    eq(dups, {}, "claves repetidas")
end)

test("comando ranking", function()
    local c = Fresh()
    c.SlashCmdList.PVPCOMPASS("ranking")
    ok(c.PvPCompassRanking and c.PvPCompassRanking:IsShown(), "abre")
    c.SlashCmdList.PVPCOMPASS("ranking")
    ok(not c.PvPCompassRanking:IsShown(), "cierra")
    c.SlashCmdList.PVPCOMPASS("rank")
    ok(c.PvPCompassRanking:IsShown(), "rank")
end)

test("minimapa alt + clic", function()
    local c = Fresh()
    c.IsAltKeyDown = function() return true end
    local btn
    for _, f in ipairs(c.__allFrames) do
        if f._parent == c.Minimap and f._scripts.OnClick then btn = f end
    end
    ok(btn, "boton del minimapa")
    btn:Fire("OnClick", "LeftButton")
    ok(c.PvPCompassRanking and c.PvPCompassRanking:IsShown(), "abre el ranking")
end)

test("ajuste compartir", function()
    local c = Fresh()
    c.NS.ToggleOptions()
    eq(c.PvPCompassDB.rankingShare, true)
    local found
    for _, f in ipairs(c.__allFrames) do
        if f._kind == "CheckButton" and f.label and f.label._text == "Compartir mis datos con la hermandad" then found = f end
    end
    ok(found, "casilla")
    found:Click()
    eq(c.PvPCompassDB.rankingShare, false)
end)

test("boton ranking en el historial", function()
    local c = Fresh()
    c.NS.ToggleHistory()
    local found
    for _, f in ipairs(c.__allFrames) do
        if f._kind == "Button" and f.label and f.label._text == "Ranking" and f._scripts.OnClick then found = f end
    end
    ok(found, "boton")
    found:Click()
    ok(c.PvPCompassRanking and c.PvPCompassRanking:IsShown(), "abre")
end)

test("prueba de roles (temporal)", function()
    local c = Fresh()
    c.UnitExists = function(u) return u == "nameplate1" end
    c.UnitIsPlayer = function() return true end
    c.UnitCanAttack = function() return true end
    c.UnitClass = function() return "Chamán", "SHAMAN" end
    c.GetUnitName = function() return "Rok Tal" end
    c.UnitAffectingCombat = function() return false end
    c.C_UnitAuras = { GetAuraDataByIndex = function(_, i) if i == 1 then return { name = "Escudo de agua" } end end }
    c.UnitCastingInfo = function() return "Ola de sanación" end
    c.SlashCmdList.PVPCOMPASS("roles")
    c.FireEvent("COMBAT_LOG_EVENT_UNFILTERED")
    for _ = 1, 4 do for _, f in ipairs(c.__allFrames) do local fn = f._scripts.OnUpdate if fn then fn(f, 0.6) end end end
    c.SlashCmdList.PVPCOMPASS("roles")
    local r = c.PvPCompassDB.rolesProbe
    ok(r and r.finished, "informe guardado")
    local e = r.enemies["Rok Tal"]
    ok(e, "enemigo visto")
    eq(e.auras["Escudo de agua"], "fuera")
    ok(e.casts["Ola de sanación"], "lanzamiento")
end)

test("lista de enemigos en una sola linea", function()
    local c = Fresh({ showEnemies = true })
    c.UnitExists = function(u) return u == "nameplate1" or u == "player" end
    c.UnitCanAttack = function() return true end
    c.UnitIsPlayer = function() return true end
    c.UnitClass = function() return "Guerrero", "WARRIOR" end
    c.GetUnitName = function(u) if u == "nameplate1" then return "Aeronx Supremus" end return "Uiss Sorry" end
    c.UnitLevel = function(u) if u == "nameplate1" then return 60 end return 38 end
    c.UnitIsUnit = function() return false end
    c.UnitHealth = function() return 100 end
    c.UnitHealthMax = function() return 100 end
    for _, f in ipairs(c.__allFrames) do local fn = f._scripts.OnUpdate if fn then fn(f, 1) end end
    local nameFS, levelFS
    for _, f in ipairs(c.__allFrames) do
        if f._kind == "FontString" and type(f._text) == "string" and f._parent ~= c.PvPCompassAlert then
            if f._text:find("Aeronx Supremus", 1, true) then nameFS = f end
            if f._text:find("Nv", 1, true) and f._text:find("60", 1, true) then levelFS = f end
        end
    end
    ok(nameFS, "nombre en la lista")
    ok(not nameFS._text:find("Nv", 1, true), "el nivel va aparte: " .. nameFS._text)
    eq(nameFS._wrap, false, "el nombre no se parte en dos lineas")
    ok(levelFS and levelFS ~= nameFS, "nivel en su propio texto")
    eq(levelFS._wrap, false, "el nivel no se parte")
end)

test("rol en la lista de enemigos", function()
    local c = Fresh({ showEnemies = true })
    c.UnitExists = function(u) return u == "nameplate1" or u == "player" end
    c.UnitCanAttack = function() return true end
    c.UnitIsPlayer = function() return true end
    c.UnitClass = function() return "Mago", "MAGE" end
    c.GetUnitName = function(u) if u == "nameplate1" then return "Mago Malo" end return "Uiss Sorry" end
    c.UnitLevel = function() return 60 end
    c.UnitIsUnit = function() return false end
    c.UnitHealth = function() return 100 end
    c.UnitHealthMax = function() return 100 end
    for _, f in ipairs(c.__allFrames) do local fn = f._scripts.OnUpdate if fn then fn(f, 1) end end
    local roleTex
    for _, f in ipairs(c.__allFrames) do
        if f._kind == "Texture" and f._texture == c.NS.ROLE_TEXTURE and f._parent and f._parent._parent == c.PvPCompassEnemies then
            if f:IsVisible() then roleTex = f end
        end
    end
    ok(roleTex, "icono de rol visible en la fila")
    c.PvPCompassDB.showRoles = false
    for _, f in ipairs(c.__allFrames) do local fn = f._scripts.OnUpdate if fn then fn(f, 1) end end
    eq(roleTex:IsShown(), false, "oculto con la opcion apagada")
end)

local function VisibleButton(c, text)
    for _, f in ipairs(c.__allFrames) do
        if f._kind == "Button" and f._text == text and f:IsVisible() then return f end
    end
end

test("General: boton de historial", function()
    local c = Fresh()
    c.NS.ToggleOptions()
    local b = VisibleButton(c, "Abrir historial de combates")
    ok(b, "boton en General")
    b:Click()
    eq(c.PvPCompassOptions:IsShown(), false, "cierra ajustes")
    ok(c.PvPCompassHistory and c.PvPCompassHistory:IsShown(), "abre historial")
end)

test("General: desbloquear y bloquear paneles", function()
    local c = Fresh({ locked = true, showEnemies = true })
    c.NS.ToggleOptions()
    local b = VisibleButton(c, "Desbloquear paneles")
    ok(b, "boton desbloquear")
    b:Click()
    eq(c.PvPCompassDB.locked, false)
    eq(b._text, "Bloquear paneles")
    ok(c.PvPCompassAlert:IsShown(), "aviso visible para moverlo")
    b:Click()
    eq(c.PvPCompassDB.locked, true)
    eq(b._text, "Desbloquear paneles")
    eq(c.PvPCompassAlert:IsShown(), false, "aviso oculto al bloquear")
    c.SlashCmdList.PVPCOMPASS("unlock")
    eq(b._text, "Bloquear paneles", "el boton sigue al comando")
end)

test("General: restablecer posiciones en la pagina", function()
    local c = Fresh()
    c.NS.ToggleOptions()
    local b = VisibleButton(c, "Restablecer posiciones")
    ok(b, "boton")
    ok(b._parent ~= c.PvPCompassOptions, "ya no esta en el pie")
end)

test("rol en la lista sin transparencia", function()
    local c = Fresh({ showEnemies = true })
    c.UnitExists = function(u) return u == "nameplate1" or u == "player" end
    c.UnitCanAttack = function() return true end
    c.UnitIsPlayer = function() return true end
    c.UnitClass = function() return "Paladín", "PALADIN" end
    c.GetUnitName = function(u) if u == "nameplate1" then return "Calcicus Luminicus" end return "Uiss Sorry" end
    c.UnitLevel = function() return 38 end
    c.UnitIsUnit = function() return false end
    c.UnitHealth = function() return 100 end
    c.UnitHealthMax = function() return 100 end
    for _, f in ipairs(c.__allFrames) do local fn = f._scripts.OnUpdate if fn then fn(f, 1) end end
    local roleTex
    for _, f in ipairs(c.__allFrames) do
        if f._kind == "Texture" and f._texture == c.NS.ROLE_TEXTURE and f._parent and f._parent._parent == c.PvPCompassEnemies
            and f:IsVisible() then roleTex = f end
    end
    ok(roleTex, "icono")
    eq(roleTex:GetAlpha(), 1, "rol posible sin transparencia en la lista")
end)

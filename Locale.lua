local _, ns = ...

-- Las claves son el texto en español; solo hace falta la traduccion al ingles.
local en = {
    -- Ajustes: categorias, secciones y botones
    ["General"] = "General",
    ["Panel de acción"] = "Action panel",
    ["Enemigos"] = "Enemies",
    ["Poción"] = "Potion",
    ["Mapa"] = "Map",
    ["Historial"] = "History",
    ["Interfaz"] = "Interface",
    ["Mostrar"] = "Display",
    ["Aspecto"] = "Appearance",
    ["Combate"] = "Combat",
    ["Panel"] = "Panel",
    ["Avisos"] = "Alerts",
    ["Aviso"] = "Alert",
    ["Consejo"] = "Tip",
    ["Calaveras"] = "Skulls",
    ["Combates contra jugadores"] = "Fights against players",
    ["Cerrar"] = "Close",
    ["Abrir historial de combates"] = "Open fight history",
    ["Abrir campos de batalla"] = "Open battlegrounds",
    ["Estilo de los paneles"] = "Panel style",

    -- Ajustes: subtitulos de pagina
    ["Idioma, estilo, minimapa, historial y posición de los paneles."] = "Language, style, minimap, history and panel positions.",
    ["El icono que te sugiere la siguiente habilidad."] = "The icon that suggests your next ability.",
    ["Detecta jugadores enemigos por sus placas de nombre (tecla V)."] = "Detects enemy players through their nameplates (V key).",
    ["Aviso en pantalla cuando tu vida baja del límite."] = "On-screen alert when your health drops below the limit.",
    ["Calaveras en el mapa del mundo donde acaba cada combate."] = "Skulls on the world map where each fight ends.",
    ["Tus victorias y derrotas contra jugadores y en campos de batalla."] = "Your wins and losses against players and in battlegrounds.",
    ["Habilidades de tu clase que usa el panel de acción."] = "Your class abilities used by the action panel.",

    -- Ajustes: explicaciones (tooltips)
    ["Botón para abrir los ajustes y el historial desde el minimapa."] = "Button to open settings and history from the minimap.",
    ["Impide mover los paneles por accidente. Desbloquéalos para arrastrarlos."] = "Prevents moving the panels by accident. Unlock them to drag them.",
    ["Cambiar el idioma recarga la interfaz."] = "Changing the language reloads the interface.",
    ["Colores del panel de enemigos, los avisos y el historial."] = "Colors of the enemies panel, alerts and history.",
    ["Muestra el icono con la siguiente habilidad recomendada."] = "Shows the icon with the next recommended ability.",
    ["Muestra en el icono la tecla de la barra de acción donde está la habilidad."] = "Shows on the icon the action bar key where the ability is.",
    ["Si está desactivado, el panel solo aparece con un objetivo hostil o en combate."] = "When off, the panel only appears with a hostile target or in combat.",
    ["No sugiere habilidades cuando tu objetivo es un PNJ o un monstruo."] = "Does not suggest abilities when your target is an NPC or a monster.",
    ["Lista de jugadores enemigos visibles. Clic en un nombre para marcarlo con calavera."] = "List of visible enemy players. Click a name to mark it with a skull.",
    ["Envía un mensaje al chat de hermandad cada vez que ganas un combate."] = "Sends a guild chat message every time you win a fight.",
    ["Aviso en pantalla cuando aparece un jugador enemigo nuevo."] = "On-screen alert when a new enemy player appears.",
    ["Aviso rojo cuando un jugador enemigo te pone como objetivo."] = "Red alert when an enemy player targets you.",
    ["Reproduce el sonido de alerta de banda con cada aviso."] = "Plays the raid warning sound with each alert.",
    ["Te recuerda tomar una poción cuando tu vida baja del límite."] = "Reminds you to drink a potion when your health drops below the limit.",
    ["Verde si ganaste y roja si moriste, en el punto donde acabó el combate."] = "Green if you won and red if you died, where the fight ended.",

    -- Ajustes: opciones
    ["Hechizos"] = "Spells",
    ["Idioma"] = "Language",
    ["Mostrar el botón de rotación"] = "Show rotation button",
    ["Posición de los paneles"] = "Panel positions",
    ["Desbloquear paneles"] = "Unlock panels",
    ["Bloquear paneles"] = "Lock panels",
    ["Arrastra el panel de acción, la lista de enemigos y los avisos."] = "Drag the action panel, the enemy list and the alerts.",
    ["Mostrar la tecla asignada"] = "Show assigned key",
    ["Mostrar el botón del minimapa"] = "Show minimap button",
    ["Tamaño del panel"] = "Panel size",
    ["Opacidad"] = "Opacity",
    ["Restablecer posiciones"] = "Reset positions",
    ["Sugerir solo contra jugadores (ignorar mobs)"] = "Suggest only against players (ignore mobs)",
    ["Mostrar el panel aunque no haya objetivo"] = "Show panel without a target",
    ["Panel de enemigos cercanos"] = "Nearby enemies panel",
    ["Mostrar el rol (tanque, sanador o DPS)"] = "Show role (tank, healer or DPS)",
    ["Posición del icono de rol"] = "Role icon position",
    ["Ejemplo"] = "Example",
    ["Arriba"] = "Top",
    ["Posición X"] = "Position X",
    ["Posición Y"] = "Position Y",
    ["Izquierda"] = "Left",
    ["Derecha"] = "Right",
    ["Restablecer"] = "Reset",
    ["Arrastra el icono para afinar la posición."] = "Drag the icon to fine-tune its position.",
    ["Arrastra el icono para afinar la posición. Prueba en el juego con /pvpc rolestest."] = "Drag the icon to fine-tune its position. Test it in game with /pvpc rolestest.",
    ["Icono encima de la placa de cada jugador enemigo. Con \"?\" cuando es una suposición por su clase."] = "Icon above each enemy player's nameplate. Marked \"?\" when it is a guess from their class.",
    ["Avisar cuando aparece un enemigo cerca"] = "Warn when an enemy appears nearby",
    ["Avisar cuando un enemigo me targetea"] = "Warn when an enemy targets me",
    ["Sonido en los avisos de enemigos"] = "Enemy warning sounds",
    ["Avisar poción de salud con poca vida"] = "Warn for health potion at low health",
    ["Anunciar kills en chat de hermandad"] = "Announce kills in guild chat",
    ["Mostrar calaveras de combate en el mapa"] = "Show combat skulls on the map",
    ["Mostrar victorias (verde)"] = "Show wins (green)",
    ["Mostrar derrotas (rojo)"] = "Show losses (red)",
    ["Periodo de calaveras"] = "Skull period",
    ["todas"] = "all",
    ["últimas 24 h"] = "last 24 hours",
    ["última semana"] = "last week",
    ["último mes"] = "last month",
    ["Mover avisos"] = "Move alerts",
    ["Puntos de combo para finalizar"] = "Combo points to finish",
    ["Vida mínima para poción"] = "Minimum health for potion",
    ["Activa las placas de nombre (V) para detectar enemigos. Forever oculta sus casteos y bufos en combate; el panel se guía por tu estado y objetivo."] =
        "Enable nameplates (V) to detect enemies. Forever hides casts and buffs in combat; the panel uses your state and target.",
    ["Comprobar de nuevo"] = "Check again",
    ["(aún no aprendido)"] = "(not learned)",
    ["no encontrado"] = "not found",
    ["Arrastra este aviso donde quieras"] = "Drag this alert wherever you want",

    -- Temas
    ["Blizzard Clásico"] = "Blizzard Classic",
    ["Forever Oscuro & Dorado"] = "Forever Dark & Gold",
    ["Druida Feral"] = "Feral Druid",
    ["Minimalista (v0.8.1)"] = "Minimalist (v0.8.1)",

    -- Historial
    ["Volver"] = "Back",
    ["Historial PvP"] = "PvP History",
    ["Borrar campos"] = "Clear battlegrounds",
    ["Borrar combates"] = "Clear fights",
    ["¿Seguro? Otra vez"] = "Are you sure? Again",
    ["Borra también las calaveras del mapa"] = "Also removes the map skulls",
    ["Combates"] = "Fights",
    ["Campos de batalla"] = "Battlegrounds",
    ["Oponente"] = "Opponent",
    ["Nv"] = "Lv",
    ["Clase"] = "Class",
    ["Hermandad"] = "Guild",
    ["% victorias"] = "% wins",
    ["Último"] = "Last",
    ["Victorias"] = "Wins",
    ["Derrotas"] = "Losses",
    ["Victorias %d · Derrotas %d"] = "Wins %d · Losses %d",
    ["Último:"] = "Last:",
    ["Última partida:"] = "Last match:",
    ["Nivel"] = "Level",
    ["en"] = "in",
    ["oponente"] = "opponent",
    ["oponentes"] = "opponents",
    ["sin combates todavía"] = "no fights yet",
    ["de victorias"] = "win rate",
    ["Campo de batalla"] = "Battleground",
    ["Jugadas"] = "Played",
    ["V"] = "W",
    ["D"] = "L",
    ["Última partida"] = "Last match",
    ["de victorias en campos de batalla (global)"] = "win rate in battlegrounds (global)",
    ["Partidas"] = "Matches",
    ["Todavía no hay campos de batalla guardados.\nSe anotan al terminar cada partida."] =
        "No battlegrounds saved yet.\nThey are recorded when each match ends.",
    ["Todavía no hay combates guardados.\nSe registran las victorias y derrotas contra jugadores enemigos mientras juegas."] =
        "No fights saved yet.\nWins and losses against enemy players are recorded while you play.",
    ["Victoria"] = "Win",
    ["Derrota"] = "Loss",
    ["Golpe final"] = "Killing blow",
    ["Muerte honorable"] = "Honorable kill",
    ["Enemigo abatido"] = "Enemy defeated",
    ["Enemigo que te tenía como objetivo"] = "Enemy that was targeting you",
    ["hace unos segundos"] = "a few seconds ago",
    ["No se pudo leer tu posición en el mapa: este combate no deja calavera. Escribe /pvpc debug para más datos."] =
        "Could not read your map position: this fight leaves no skull. Type /pvpc debug for details.",

    -- Mensajes de chat
    ["Posiciones restablecidas."] = "Positions reset.",
    ["Posicion bloqueada."] = "Position locked.",
    ["Posicion desbloqueada: arrastra los paneles para moverlos."] = "Position unlocked: drag the panels to move them.",
    ["Panel de accion activado."] = "Action panel enabled.",
    ["Panel de accion oculto."] = "Action panel hidden.",
    ["Comandos: /pvpc (ajustes) · /pvpc lock · /pvpc unlock · /pvpc icono · /pvpc reset · /pvpc historial · /pvpc bg · /pvpc ranking · /pvpc marcar · /pvpc poti · /pvpc en · /pvpc es · /pvpc debug"] =
        "Commands: /pvpc (settings) · /pvpc lock · /pvpc unlock · /pvpc icon · /pvpc reset · /pvpc history · /pvpc bg · /pvpc ranking · /pvpc mark · /pvpc potion · /pvpc en · /pvpc es · /pvpc debug",
    ["Para marcar en banda necesitas ser líder o ayudante."] = "You must be raid leader or assistant to mark in a raid.",
    ["Selecciona un enemigo y vuelve a escribir /pvpc marcar."] = "Target an enemy and type /pvpc mark again.",
    ["No se pudo marcar: "] = "Could not mark: ",
    ["El juego no ha aplicado la marca."] = "The game did not apply the mark.",
    ["El juego no ha aplicado la marca (no estás en grupo: puede que Forever solo permita marcar en grupo)."] =
        "The game did not apply the mark (you are not in a group: Forever may only allow marking in a group).",
    ["Marca aplicada correctamente."] = "Mark applied successfully.",

    -- Minimapa
    ["Clic: abrir ajustes"] = "Click: open settings",
    ["Ctrl + clic: historial de combates"] = "Ctrl + click: fight history",
    ["Mayús + clic: mostrar u ocultar el panel"] = "Shift + click: show or hide panel",
    ["Clic derecho: bloquear o desbloquear"] = "Right click: lock or unlock",
    ["Arrastrar: mover el botón"] = "Drag: move button",

    -- Enemigos y avisos
    ["Avisos de enemigos (arrastrar)"] = "Enemy alerts (drag)",
    ["Activa las placas enemigas (tecla V)"] = "Enable enemy nameplates (V)",
    ["¡TE TARGETEA!"] = "TARGETING YOU!",
    ["Clic: marcar con calavera"] = "Click: mark with skull",
    ["Otro clic para quitar la marca"] = "Another click removes the mark",
    ["¡Tómate la Poti!"] = "Use your Health Potion!",
    ["Sin enemigos cerca"] = "No enemies nearby",
    ["Enemigos cerca:"] = "Enemies nearby:",
    ["Enemigo"] = "Enemy",
    ["cerca"] = "nearby",
    ["TE ESTÁ TARGETEANDO"] = "TARGETING YOU",
    -- Ranking de hermandad
    ["Ranking PvP de hermandad"] = "Guild PvP Ranking",
    ["Siempre"] = "All time",
    ["Este mes"] = "This month",
    ["Esta semana"] = "This week",
    ["Mostrar apellido"] = "Show surname",
    ["Clase: todas"] = "Class: all",
    ["Mundo"] = "World",
    ["Muertes"] = "Deaths",
    ["Nombre"] = "Name",
    ["No estás en una hermandad."] = "You are not in a guild.",
    ["Datos de hace %s"] = "Data from %s ago",
    ["Ranking de hermandad"] = "Guild ranking",
    ["Victorias / (victorias + muertes)"] = "Wins / (wins + deaths)",
    ["Compartir mis datos con la hermandad"] = "Share my data with the guild",
    ["Envía tus números del ranking a la hermandad. Aunque lo desactives, verás y reenviarás los de los demás."] = "Sends your ranking numbers to the guild. Even if you turn it off, you will still see and relay everyone else's.",
    ["Abrir ranking de hermandad"] = "Open guild ranking",
    ["Alt + clic: ranking de hermandad"] = "Alt + click: guild ranking",
    ["Incluye tu historial anterior a esta versión; las columnas por zona empiezan a contar ahora."] = "Includes your history from before this version; per-zone columns start counting now.",
}

function ns.T(key)
    if not (ns.db and ns.db.language == "en") then return key end
    return en[key] or key
end

-- Para frases construidas con datos: devuelve la version del idioma activo
function ns.L(es, english)
    if ns.db and ns.db.language == "en" then return english end
    return es
end

function ns.SetLanguage(lang)
    lang = (lang == "en") and "en" or "es"
    if ns.db then
        ns.db.language = lang
    end
    return lang
end

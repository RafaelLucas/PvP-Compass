# Ranking PvP de hermandad — diseño

Fecha: 2026-12-18 · Addon: PvP Compass (WoW Forever) · Estado: pendiente de aprobación

## Intención

Rafael vio en CurseForge un addon con un ranking PvP de hermandad y le gustó la idea. Su hermandad no usa ese addon; quiere la misma idea dentro de PvP Compass. La captura de referencia "tiene buen diseño y más o menos es lo que quiero": podio Top 5 arriba, botones de categoría (Total, Mundo, BG y un botón por campo) y una tabla ordenable por jugador.

El objetivo es un ranking entre compañeros, para picarse sanamente, en el que **salgan todos los miembros que usan el addon, estén conectados o no**.

## Objetivos

- Ventana "Ranking PvP de hermandad" con el aspecto nativo de WoW que ya usa el addon (BlizzWidgets.lua), con una distribución parecida a la de la captura.
- Datos de todos los miembros de la hermandad que tengan PvP Compass, compartidos por el canal oculto de addons y reenviados entre ellos (ver Enfoque).
- Periodos: Siempre · Este mes · Esta semana.
- Filtro por clase y casilla "Mostrar apellido" (los nombres de Forever son compuestos).
- Español e inglés, como el resto del addon.

## No objetivos

- Pestañas "Muertes recientes" y "Horda más matada" de la captura: descartadas por Rafael ("me interesa el ranking").
- Retratos de personaje: se usa el icono de clase (los retratos de jugadores desconectados no se pueden pintar).
- Jugadores que no tienen el addon: no aparecen; no hay forma de conocer sus datos.
- Contador de muertes honorables del juego (HK): Rafael eligió contar solo lo que el addon detecta (opción A).

## Anti-objetivos (sería un fracaso aunque funcione)

- Que el addon provoque desconexiones o avisos de "demasiados mensajes" por inundar el canal de hermandad. El tráfico debe ser pequeño y con cola propia.
- Que cada jugador vea números distintos para el mismo compañero de forma permanente.
- Que el ranking ralentice el juego (cálculos solo al abrir la ventana o al recibir datos, nunca cada fotograma).
- Romper el historial existente o los datos guardados.

## Qué cuenta (decidido: opción A)

- **Muerte (kill):** cada victoria que ya registra `History.lua` (`Record("win", ...)`): golpe final propio o de la mascota, muerte honorable atribuida a un rival o enemigo observado muerto durante el combate.
- **Muerte propia (death)** — *llamada del diseñador:* toda muerte del jugador dentro de un campo de batalla (`PLAYER_DEAD` con `IsInInstance()` = `"pvp"`) más, fuera de campos, solo las derrotas que `History.lua` atribuye a un enemigo (`Record("loss", ...)`). Así no cuentan caídas ni muertes por PNJ en el mundo.
- **K/D:** kills / max(deaths, 1), con un decimal.

### Categorías

- **Mundo:** kills fuera de instancias PvP.
- **BG:** kills dentro de cualquier campo de batalla.
- **Una columna por campo** (AV, AB, WSG, y los propios de Forever como Darkspear Islands). La lista no es fija: aparece una columna por cada campo en el que alguien de la hermandad tenga kills.
- La clave de cada campo es el **instanceID** de `GetInstanceInfo()` (8.º valor), no el nombre, porque el nombre cambia con el idioma del cliente. El nombre que se muestra se toma del cliente local y, si no se conoce, del nombre que envió el dueño de los datos.
- Total = Mundo + BG.

### Periodos

- **Semana:** semana de calendario, de lunes 00:00 a domingo, hora local. Identificador `AAAA-Www` (p. ej. `2026-W51`). *Llamada del diseñador:* el reinicio semanal del servidor varía por región; el lunes es predecible para todos.
- **Mes:** mes de calendario, identificador `AAAA-MM`.
- Cada registro guarda los identificadores de su semana y mes. Si no coinciden con los actuales al mostrarlos, esa columna vale 0 para ese periodo.
- **Siempre:** al estrenar la versión, *Total* y *Muertes* de "Siempre" se inicializan con el historial existente (suma de `wins` y `losses` de `history.opponents`). Las columnas por categoría empiezan en 0, porque el historial no guarda de forma completa dónde fue cada combate (el log solo tiene los últimos 300). En "Siempre", Total puede ser mayor que Mundo + BG durante un tiempo; se indica con un pequeño aviso en el tooltip del encabezado "Total".

## Enfoque

### Alternativas consideradas

1. **Cada jugador envía su propio resumen.** Sencillo y con poco tráfico, pero solo ves a quien haya coincidido conectado contigo alguna vez.
2. **Anunciar cada kill y que cada uno sume.** Quien está desconectado se pierde kills y cada jugador ve un ranking distinto. Descartada.
3. **Resumen propio + reenvío de los datos de otros (elegida).** Como la 1, pero los conectados reenvían lo que guardan de los ausentes, con versión, quedándose siempre con lo más nuevo. Es la única que cumple "que salgan todos, estén o no conectados".

Rafael eligió la 3.

### Modelo de datos (SavedVariables)

```
PvPCompassDB.ranking = {
  me = { rev = 12, week = "2026-W51", month = "2026-12",
         all = <contadores>, wk = <contadores>, mo = <contadores> },
  guilds = {
    ["<nombre de la hermandad>"] = {
      players = {
        ["<GUID>"] = { name, short, class, level, rev, updated,
                       week, month, all, wk, mo, zones = { [instanceID] = nombre } },
      },
    },
  },
}
<contadores> = { k = kills totales, d = deaths, w = kills de mundo,
                 b = kills de BG, z = { [instanceID] = kills } }
```

- La clave de cada jugador es su **GUID** (estable aunque cambie de nombre); el nombre completo se guarda aparte.
- Los datos se separan por hermandad: si el jugador cambia de hermandad, no se mezclan rankings.
- `rev` lo incrementa solo el dueño en cada cambio de sus contadores. Para un mismo GUID gana siempre el `rev` más alto.
- El propio jugador también aparece en `players`, rellenado desde `me`.

### Protocolo de sincronización

- Prefijo de mensajes de addon: `PvPC1` (registrado con `C_ChatInfo.RegisterAddonMessagePrefix`), canal `GUILD`.
- Límite de 255 bytes por mensaje: los registros se dividen en partes (`parte/total`) y se recomponen al recibirlos. Formato de texto compacto y separado por campos, sin depender de librerías externas.
- **Cola de envío propia**, con ritmo limitado (orientativo: ráfaga pequeña y luego ~1 mensaje por segundo) para no chocar con la limitación del servidor.
- Mensajes:
  - `HELLO` + **resumen de lo que conozco** (lista compacta de `GUID corto : rev`, en varias partes si hace falta). Se envía al entrar al juego (con unos segundos de espera aleatoria) y al abrir la ventana del ranking, como mucho una vez cada pocos minutos.
  - `REC` + registro completo de un jugador.
- Al recibir un `HELLO`, cada miembro conectado compara el resumen con lo que guarda. Para cada registro que tiene más nuevo, **programa** su envío tras una espera aleatoria de 1 a 6 segundos. Si antes de que llegue su turno ve en el canal ese mismo registro con un `rev` igual o mayor, **cancela** su envío. Así, aunque haya 20 conectados, cada registro se envía una sola vez.
- Si el resumen recibido tiene un `rev` más nuevo que el mío para algún jugador, respondo con mi propio `HELLO` para que me lo envíen.
- Tras cada kill o muerte propia: `rev + 1` y envío de `REC` propio, agrupando cambios (como mucho uno cada ~10 s).
- Los datos recibidos se validan: tipos, rangos razonables y que el registro pertenezca a la hermandad del canal. Lo que no cuadra se ignora sin errores en el chat.
- Mensajes de una versión de protocolo desconocida se ignoran (el `1` del prefijo permite cambiarlo en el futuro).

### Miembros que se van de la hermandad

- *Llamada del diseñador:* al abrir la ventana se consulta la lista de la hermandad (`C_GuildInfo.GuildRoster` / `GetGuildRosterInfo`). Quien ya no está en ella se oculta. Sus datos se borran tras 30 días sin aparecer en la lista.

## Ventana

Distribución parecida a la captura, ~720×500, con el estilo nativo del addon (marco de diálogo, botones rojos, casillas y desplegables de `BlizzWidgets.lua`):

```
┌ Ranking PvP de hermandad ─────────────────────────────────── 12 jugadores ✕ ┐
│ [Siempre] [Este mes] [Esta semana]   ☑ Mostrar apellido      Clase: todas ▾ │
│ ┌──────────────── Top 5 · BG ─────────────────────────────────────────────┐ │
│ │        (icono)      (icono)      (icono)      (icono)      (icono)      │ │
│ │        Nombre       Nombre       Nombre       Nombre       Nombre       │ │
│ │         707          1029         1119          833          702       │ │
│ │       [  4  ]      [  2  ]    [   1   ]     [  3  ]      [  5  ]      │ │
│ └─────────────────────────────────────────────────────────────────────────┘ │
│ [Total] [Mundo] [BG] [Valle de Alterac] [Cuenca de Arathi] [Garganta…] …   │
│  #  Nombre          Total  Mundo  BG   AV   AB   WSG  …  Muertes  K/D      │
│  1. Faelen Astravar  1134    15  1119   0  155   964      156    7.3  ▲    │
│  2. …                                                                 ▼    │
└─────────────────────────────────────────────────────────────────────────────┘
```

- **Podio:** el 1 en el centro (oro, más alto), 2 a la izquierda (plata), 3 a la derecha (bronce), 4 y 5 en los extremos (gris). Icono de clase grande, nombre en el color de su clase y valor de la categoría elegida.
- **Botones de categoría:** eligen qué métrica usa el podio y cómo se ordena la tabla por defecto (como en la captura, "Top 5 · BG"). La columna elegida se resalta.
- **Tabla:** nombre en color de clase, columna de la categoría activa en dorado, clic en un encabezado para ordenar por esa columna, desplazamiento con rueda y flechas. Tooltip al pasar por un jugador: nivel, clase y "datos de hace X" (fecha `updated`).
- El jugador propio se resalta en la tabla.
- "Mostrar apellido" desmarcado muestra solo el primer nombre.
- **Apertura:** `/pvpc ranking` (`/pvpc rank`), opción en el menú del icono del minimapa (clic derecho o con modificador, según lo que ya usa Minimap.lua) y un botón en la ventana del historial.
- Ajustes > Historial: casilla "Compartir mis datos con la hermandad" (activada por defecto). Si se desactiva, no se envía nada propio, pero se siguen recibiendo y reenviando los datos de otros.

## Restricciones

- Lua 5.1 del cliente de WoW Forever (Interface 16001), sin librerías externas (ni AceComm ni ChatThrottleLib).
- Respetar los valores secretos en combate (`ns.isSecret` / `ns.num`) en todo lo que se lea del juego.
- Archivos nuevos previstos: `Ranking.lua` (datos y contadores), `RankingSync.lua` (protocolo) y `RankingUI.lua` (ventana), añadidos al `.toc` después de `History.lua` / `HistoryUI.lua`.
- Textos con `ns.T` / `ns.L` y claves nuevas en `Locale.lua`.
- Regla del proyecto: cada cambio sube la versión del `.toc` y actualiza CHANGELOG.md, README.md, README_EN.md y LEEME.txt. Será la **0.11.0**.

## Verificación

- Pruebas fuera del juego con el WoW simulado (fengari): contadores por categoría y periodo, cambio de semana y mes, división y recomposición de mensajes de más de 255 bytes, y **simulación de 3 clientes** que se pasan mensajes (A y B conectados, C entra más tarde y recibe a A, B y a un D desconectado que solo conocía A, con cada registro enviado una sola vez).
- Comprobación en el juego con al menos un compañero de hermandad que tenga el addon.

## Lo que se deja a quien lo construya

- El formato exacto de los mensajes y la codificación compacta.
- El ritmo exacto de la cola y los tiempos de espera, dentro de los márgenes indicados.
- Medidas finas de la ventana, colores de las barras del podio y textos de los tooltips.
- Iconos de los botones de categoría, si se añaden.

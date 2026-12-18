# Ranking PvP de hermandad — plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Añadir a PvP Compass una ventana de ranking PvP de la hermandad (podio Top 5 + tabla) cuyos datos se comparten y reenvían entre todos los miembros que tienen el addon, estén conectados o no.

**Architecture:** Tres archivos nuevos con una responsabilidad cada uno: `Ranking.lua` (contadores propios, periodos, almacén por hermandad, fusión por `rev`, filas ordenadas), `RankingSync.lua` (codificación, troceado a 255 bytes, cola con ritmo, HELLO/REC con envío diferido y cancelación) y `RankingUI.lua` (ventana nativa). `History.lua` avisa a `Ranking.lua` de cada victoria y derrota; nada más del addon cambia de comportamiento.

**Tech Stack:** Lua 5.1 del cliente WoW Forever (Interface 16001), sin librerías externas. Pruebas fuera del juego con Node + fengari (Lua en JS) + luaparse y un WoW simulado.

**Spec:** `docs/superpowers/specs/2026-12-18-ranking-hermandad-design.md`

## Global Constraints

- Lua 5.1; sin AceComm, ChatThrottleLib ni otras librerías.
- Todo lo leído del juego pasa por `ns.isSecret` / `ns.num` antes de usarse.
- Textos visibles con `ns.T(clave_es)` o `ns.L(es, en)`; claves nuevas en la tabla `en` de `Locale.lua`, sin claves duplicadas.
- Prefijo de mensajes `PvPC1`, canal `GUILD`, máximo **255 bytes** por mensaje; ningún mensaje contiene el carácter `|`.
- Clave de jugador = GUID; clave de campo de batalla = `instanceID` (8.º valor de `GetInstanceInfo()`).
- Semana = lunes 00:00 a domingo, hora local, id `AAAA-Www` (ISO 8601); mes id `AAAA-MM`.
- Datos de un miembro ausente de la lista de la hermandad: ocultos; borrados a los **30 días**.
- Versión final **0.11.0**; actualizar `PvPCompass.toc`, CHANGELOG.md, README.md, README_EN.md y LEEME.txt (regla del proyecto).
- Archivos con saltos de línea LF.

## Review Focus

1. **Sin hermandad o con el nombre de hermandad aún sin cargar al entrar** (`GetGuildInfo("player")` devuelve nil los primeros segundos): ni errores ni envíos; los contadores propios siguen sumando y la ventana dice "No estás en una hermandad". → prueba en Task 2 y Task 4.
2. **Reinstalación del addon:** mis SavedVariables se pierden pero mis compañeros guardan mi registro con `rev` alto; al recibirlo debo adoptarlo como mío (recuperar mis números) en lugar de quedarme a 0 y ser ignorado para siempre. → prueba en Task 2.
3. **Mensajes rotos o ajenos:** partes que faltan, texto basura, versión de protocolo desconocida o números absurdos: se ignoran sin errores en el chat; los troceos incompletos se descartan a los 60 s. → pruebas en Task 3.
4. **Cambio de semana o de mes con registros viejos** (incluido el propio al entrar un lunes): las columnas del periodo valen 0 para ese registro y el siguiente kill reinicia el contador del periodo, no lo suma al anterior. → pruebas en Task 1 y Task 2.
5. **Hermandad grande que responde a la vez a un HELLO:** cada registro se envía una sola vez en el canal (envío diferido con cancelación) y la cola nunca supera el ritmo fijado. → prueba de 3 clientes en Task 4.

---

## Estructura de archivos

| Archivo | Responsabilidad |
|---|---|
| `tests/` (nuevo) | Banco de pruebas: `package.json`, `wowmock.lua`, `run.js` (un cliente), `multi.js` (varios clientes que se pasan mensajes), `*_test.lua` |
| `Ranking.lua` (nuevo) | Periodos, contadores propios, siembra desde el historial, almacén por hermandad, fusión, poda, filas y columnas |
| `RankingSync.lua` (nuevo) | Codificar/decodificar, trocear/recomponer, cola de envío, HELLO/REC |
| `RankingUI.lua` (nuevo) | Ventana del ranking |
| `History.lua` | Llama a `ns.RankingAddKill` / `ns.RankingAddDeath` |
| `Core.lua` | Valores por defecto, `/pvpc ranking` y `/pvpc rank`, ayuda |
| `Options.lua` | Casilla "Compartir mis datos con la hermandad" en Historial |
| `Minimap.lua` | Alt + clic abre el ranking; línea en el tooltip |
| `HistoryUI.lua` | Botón "Ranking" |
| `Locale.lua` | Textos en inglés |
| `PvPCompass.toc` | Orden de carga: `... History.lua, Ranking.lua, RankingSync.lua, Battlegrounds.lua, MapMarks.lua, HistoryUI.lua, RankingUI.lua, ...` y versión 0.11.0 |
| `.gitignore` | `tests/node_modules/` |

---

### Task 0: Banco de pruebas dentro del proyecto

El banco actual vive en una carpeta temporal; se mueve al proyecto para que dure.

**Files:**
- Create: `tests/package.json` (dependencias `fengari` ^0.1.4 y `luaparse` ^0.3.1; script `"test": "node run.js --all"`)
- Create: `tests/wowmock.lua` (copia de `C:\Users\rafae\AppData\Local\Temp\claude\s\620960731277\scratchpad\luacheck\wowmock.lua`)
- Create: `tests/run.js`, `tests/multi.js`, `tests/smoke_test.lua`
- Modify: `.gitignore` (añadir `tests/node_modules/`)

**Interfaces:**
- Produces:
  - `node tests/run.js tests/<x>_test.lua` → carga el mock, luego cada `.lua` del `.toc` con `("PvPCompass", ns)`, deja `ns` como global `NS` y ejecuta el archivo de prueba. `node tests/run.js --all` comprueba antes la sintaxis de todos los `.lua` con luaparse y ejecuta todos los `tests/*_test.lua` salvo `multi_*`.
  - En cada prueba hay helpers globales: `test(nombre, fn)` (imprime `PASS nombre` o `FAIL nombre: error` y cuenta los fallos), `eq(a, b, msg)` y `ok(v, msg)`. El proceso sale con código 1 si hay algún FAIL.
  - El mock añade `SetTime(t)` (controla `GetTime()`), `SetClock(epoch)` (controla `time()` y `date()`; `date` usa la hora UTC del epoch como "local"), `RunTimers(hastaT)` y la captura `__sent` de `C_ChatInfo.SendAddonMessage(prefix, msg, canal)`.
  - `node tests/multi.js tests/multi_<x>_test.lua`: crea N estados fengari independientes (uno por cliente) y expone en la prueba `Client(i)`, que devuelve el `NS` de ese cliente; `Online(i, bool)` y `Pump()`, que entrega cada mensaje enviado por un cliente conectado a todos los demás clientes conectados como `CHAT_MSG_ADDON(prefix, msg, "GUILD", remitente)` hasta que no quede nada pendiente, avanzando el tiempo para vaciar colas y temporizadores. `Pump()` devuelve el número de mensajes entregados y guarda la lista en `__log`.

- [ ] **Step 1:** Copiar el mock y escribir `run.js` y `multi.js` siguiendo las interfaces de arriba (fengari no tiene `io`: los fuentes se pasan desde Node como globales, como en `scratchpad\luacheck\smoke.js`).
- [ ] **Step 2:** Escribir `tests/smoke_test.lua` con una prueba `test("carga y abre ajustes", ...)` que dispare `ADDON_LOADED` y `PLAYER_LOGIN`, llame a `NS.ToggleOptions()` y compruebe `ok(PvPCompassOptions:IsShown())`.
- [ ] **Step 3:** `cd tests && npm install && node run.js --all` → todas las líneas `OK` de sintaxis y `PASS carga y abre ajustes`, código de salida 0.

---

### Task 1: Periodos y contadores propios (`Ranking.lua`)

**Files:**
- Create: `Ranking.lua`
- Modify: `PvPCompass.toc` (añadir `Ranking.lua` tras `History.lua`), `Core.lua` (por defecto `rankingShare = true` y `ranking = { me = {}, guilds = {} }` dentro de `defaults`)
- Test: `tests/ranking_test.lua`

**Interfaces:**
- Produces:
  - `ns.RankingPeriodIds(epoch) -> weekId:string, monthId:string` (`"2026-W51"`, `"2026-12"`).
  - `ns.RankingAddKill()` y `ns.RankingAddDeath()`: leen la zona actual con `IsInInstance()` / `GetInstanceInfo()` y suman en `all`, `mo` y `wk` del registro propio; `rev = rev + 1`, `updated = time()`; llaman a `ns.RankingChanged()` si existe.
  - Registro propio `ns.RankingMe() -> rec` con la forma `{ rev, updated, week, month, all = C, mo = C, wk = C, zones = { [instanceID] = nombre } }`, donde `C = { k, d, w, b, z = { [instanceID] = kills } }`.
  - `ns.RankingSeed()`: una sola vez (bandera `ranking.seeded`), `all.k` y `all.d` = suma de `wins` y `losses` de `history.opponents`.

Reglas de conteo (spec): kill en mundo → `k`, `w`; kill en `IsInInstance()` tipo `"pvp"` → `k`, `b` y `z[instanceID]`. Muerte: la suma `ns.RankingAddDeath()`. Antes de sumar, si `week`/`month` del registro no son los actuales, se ponen a cero `wk`/`mo` y se actualizan los ids.

- [ ] **Step 1: Pruebas que fallan** en `tests/ranking_test.lua`:
  - `periodos`: `RankingPeriodIds(1797811200)` → `"2026-W52"`, `"2026-12"` (lunes 21-12-2026 00:00 UTC); `1798977600` (domingo 03-01-2027 12:00 UTC) → `"2026-W53"`, `"2027-01"`; `1799020800` (lunes 04-01-2027) → `"2027-W01"`, `"2027-01"`.
  - `kill en mundo`: con `IsInInstance` → `false,"none"`, dos `RankingAddKill()` → `all.k == 2`, `all.w == 2`, `all.b == 0`, `wk.k == 2`, `mo.k == 2`, `rev == 2`.
  - `kill en campo`: `IsInInstance` → `true,"pvp"`, `GetInstanceInfo` → `"Garganta Grito de Guerra", ..., 489` → `all.b == 1`, `all.z[489] == 1`, `zones[489] == "Garganta Grito de Guerra"`.
  - `cambio de semana`: kill el domingo, `SetClock` al lunes siguiente, kill → `wk.k == 1`, `all.k == 2`.
  - `siembra`: historial con `wins` 3+2 y `losses` 1 → tras `RankingSeed()` dos veces, `all.k == 5`, `all.d == 1`, `all.w == 0`.
  - `valor secreto`: `GetInstanceInfo` devuelve un instanceID secreto (`issecretvalue` simulado) → cuenta en `b` sin `z` y sin error.
- [ ] **Step 2:** `node tests/run.js tests/ranking_test.lua` → FAIL (`RankingPeriodIds` es nil).
- [ ] **Step 3:** Implementar en `Ranking.lua`. Semana ISO: el jueves de la misma semana fija el año; `semana = floor((díaDelAñoDelJueves - 1) / 7) + 1`, con el lunes como día 1 (`(wday + 5) % 7` pasa el `wday` de Lua, que empieza en domingo, a 0 = lunes).
- [ ] **Step 4:** `node tests/run.js tests/ranking_test.lua` → todas PASS; `node tests/run.js --all` → sin FAIL.

---

### Task 2: Almacén de la hermandad, fusión, filas y enganche al historial

**Files:**
- Modify: `Ranking.lua`, `History.lua` (en `Record`: `"win"` → `ns.RankingAddKill()`; `"loss"` → `ns.RankingAddDeath()` solo si no se está en un campo; nuevo `ns.On("PLAYER_DEAD")` en `Ranking.lua` que suma muerte solo dentro de un campo)
- Test: `tests/ranking_test.lua`

**Interfaces:**
- Consumes: `ns.RankingMe`, `ns.RankingPeriodIds` (Task 1).
- Produces:
  - `ns.RankingGuildName() -> string|nil` (`GetGuildInfo("player")`, comprobando que no sea secreto).
  - `ns.RankingStore() -> table|nil`: `ranking.guilds[guildName].players`, o nil sin hermandad.
  - `ns.RankingOwnRecord() -> rec` completo para enviar: registro propio + `guid`, `name` (`ns.PlayerFullName()`), `short`, `class` (token en inglés), `level`.
  - `ns.RankingMerge(rec) -> boolean`: valida y guarda si `rec.rev` > el guardado. Si `rec.guid == UnitGUID("player")` y `rec.rev > me.rev`, adopta los contadores como propios. Devuelve true si cambió algo y llama a `ns.RankingChanged()`.
  - `ns.RankingDigest() -> { [guid] = rev }` con todo lo conocido (incluido el propio).
  - `ns.RankingRows(period, metric, classToken) -> rows`. `period` es `"all"`, `"mo"` o `"wk"`; `metric` es `"k"`, `"w"`, `"b"`, `"d"`, `"kd"` o un instanceID numérico; `classToken` es nil para todas. Cada fila es `{ guid, name, short, class, level, k, w, b, d, kd, z, updated, isMe }`, ordenadas de mayor a menor por `metric` y, a igualdad, por nombre. Excluye a quien `ns.RankingInRoster(guid)` diga que no está; un registro con `week`/`month` distintos de los actuales da 0 en ese periodo.
  - `ns.RankingColumns() -> { {id=instanceID, name=string}, ... }`: campos con kills > 0 en algún registro visible, ordenados por nombre.
  - `ns.RankingInRoster(guid) -> boolean` y `ns.RankingPrune(epoch)`: con la lista de la hermandad leída (`C_GuildInfo.GuildRoster()` + `GetNumGuildMembers()` + `GetGuildRosterInfo(i)`, 17.º valor = GUID), marca `lastInRoster = epoch` a los presentes y borra los que llevan más de 30 días fuera. Si la lista aún no se ha cargado (0 miembros), no oculta ni borra a nadie.

Validación de `RankingMerge` (spec, "lo que no cuadra se ignora"): `guid` con forma `^Player%-`; `rev` entero ≥ 1; contadores enteros entre 0 y 1000000; `class` en `RAID_CLASS_COLORS`; nombre de 1 a 48 caracteres sin `|`.

- [ ] **Step 1: Pruebas que fallan:**
  - `fusion por rev`: Merge de un registro con rev 3 → true; el mismo con rev 2 → false y se conservan los datos de rev 3.
  - `registro invalido`: `k = -5`, `class = "FOO"`, `guid = "x"` o nombre con `|` → false y nada guardado.
  - `reinstalacion`: `me.rev = 0`; Merge de mi propio GUID con rev 40 y `all.k = 77` → `NS.RankingMe().all.k == 77` y `rev == 40`; un kill después → `rev == 41`.
  - `filas`: tres registros (k 10, 30, 20) → `RankingRows("all","k")` en el orden 30, 20, 10; con `"HUNTER"` solo los cazadores; `kd` = k / max(d, 1) redondeado a 1 decimal.
  - `periodo caducado`: registro remoto con `week` de la semana pasada y `wk.k = 9` → su fila en `"wk"` tiene `k == 0`.
  - `sin hermandad`: `GetGuildInfo` → nil: `RankingStore()` es nil, `RankingRows` devuelve `{}`, `RankingAddKill()` suma igualmente en `me`.
  - `poda`: lista de la hermandad con A pero sin B → B fuera de `RankingRows`; con `SetClock` +31 días y `RankingPrune` → B borrado; con la lista vacía → nadie oculto.
  - `muertes en campo`: dentro de un campo, `PLAYER_DEAD` más un `Record("loss")` atribuido → `all.d` sube 1, no 2. Fuera de un campo, solo un `Record("loss")` suma.
- [ ] **Step 2:** `node tests/run.js tests/ranking_test.lua` → las nuevas FAIL.
- [ ] **Step 3:** Implementar en `Ranking.lua` y enganchar `History.lua` con las llamadas indicadas (protegidas con `if ns.RankingAddKill then`). Sembrar con `ns.RankingSeed()` en `ns.OnInit`.
- [ ] **Step 4:** `node tests/run.js --all` → todas PASS.

---

### Task 3: Codificación, troceado y cola (`RankingSync.lua`, parte 1)

**Files:**
- Create: `RankingSync.lua` (en el `.toc` tras `Ranking.lua`)
- Test: `tests/sync_test.lua`

**Interfaces:**
- Consumes: forma de `rec` de `ns.RankingOwnRecord` (Task 2).
- Produces:
  - `ns.RankingEncode(rec) -> string` y `ns.RankingDecode(str) -> rec|nil`. Texto compacto sin `|`; el formato lo elige quien implemente (spec). Los nombres de campo van incluidos para que el receptor los muestre.
  - `ns.RankingSplit(kind, payload) -> { msg1, msg2, ... }`, cada uno de ≤ 255 bytes con cabecera `kind`, id de mensaje, `parte/total`. `kind` es `"H"` (HELLO) o `"R"` (REC).
  - `ns.RankingReceive(msg, sender)`: recompone por `sender` + id; al completarse llama a `OnHello(digest, sender)` o a `OnRecord(rec)`. Descarta troceos incompletos de más de 60 s (por `GetTime()`).
  - Cola: `ns.RankingQueue(msg)` envía con `C_ChatInfo.SendAddonMessage("PvPC1", msg, "GUILD")`, a ráfaga de 4 y luego 1 por segundo (ticker con `C_Timer.After`). Registra el prefijo en `ns.OnInit`.

- [ ] **Step 1: Pruebas que fallan:**
  - `ida y vuelta`: un `rec` con 6 campos de batalla y nombre "Uiss Sorry" → `Decode(Encode(rec))` igual campo a campo.
  - `troceado`: un payload de 2.000 bytes → todas las partes ≤ 255 bytes y ninguna con `|`; entregadas en desorden a `RankingReceive` → un único `OnRecord` con el registro completo.
  - `basura`: `RankingReceive("hola", "X")`, una parte `3/2`, `Decode("R;;;")` y una versión de protocolo desconocida → ningún error y ningún `OnRecord`.
  - `troceo incompleto caduca`: llega la parte 1/2, `SetTime(+61)`, llega la 2/2 con el mismo id → nada se entrega.
  - `ritmo de la cola`: 10 mensajes en cola → con `SetTime` avanzando 0,1 s cada vez durante 3 s salen 4 + 3 como máximo (`#__sent <= 7`).
- [ ] **Step 2:** `node tests/run.js tests/sync_test.lua` → FAIL.
- [ ] **Step 3:** Implementar.
- [ ] **Step 4:** `node tests/run.js --all` → todas PASS.

---

### Task 4: Protocolo HELLO/REC con reenvío (`RankingSync.lua`, parte 2)

**Files:**
- Modify: `RankingSync.lua`, `Ranking.lua` (`ns.RankingChanged` programa el envío propio)
- Test: `tests/multi_sync_test.lua`, `tests/sync_test.lua`

**Interfaces:**
- Consumes: `ns.RankingDigest`, `ns.RankingMerge`, `ns.RankingOwnRecord`, `ns.RankingStore` (Task 2), y troceo y cola (Task 3).
- Produces:
  - `ns.RankingHello(force)`: envía `H` con el resumen (`guid:rev`), como mucho una vez cada 300 s salvo `force`. Se llama 5–15 s (aleatorio) después de `PLAYER_LOGIN` y al abrir la ventana.
  - `OnHello(digest, sender)`: por cada registro guardado con `rev` mayor que el del resumen (o que falta en él), programa su `R` a los `1 + random()*5` segundos. Si el resumen trae algún `rev` mayor que el mío, responde con `ns.RankingHello(true)` (una vez cada 30 s como máximo).
  - `OnRecord(rec)`: `ns.RankingMerge(rec)` y cancela cualquier envío programado de ese GUID cuyo `rev` sea ≤ `rec.rev`.
  - Envío propio tras cambios: `ns.RankingChanged()` programa un `R` propio a 10 s, agrupando cambios. No se envía nada propio si `ns.db.rankingShare == false`; los ajenos se siguen reenviando.
  - Sin hermandad (`ns.RankingStore()` nil): no se envía ni se procesa nada.

- [ ] **Step 1: Pruebas que fallan** en `tests/multi_sync_test.lua` (4 clientes A, B, C, D con GUIDs y kills distintos):
  - `reenvio a ausentes`: D conectado con A, `Pump()`; D se desconecta. B se conecta con A, `Pump()`. Se desconecta A y entra C con solo B conectado, `Pump()` → `Client(C).RankingRows("all","k")` contiene a A, B, C y D con sus kills.
  - `un envio por registro`: A, B y C ya sincronizados; entra D y `Pump()` → en `__log` hay exactamente un `R` por cada uno de A, B y C (contando registros completos, no partes).
  - `kill se propaga`: A suma un kill, `Pump()` → B ve `rev` y `k` nuevos de A.
  - `no compartir`: `rankingShare = false` en A → B nunca recibe un `R` cuyo GUID sea A, pero A sigue reenviando el registro de C.
  - En `tests/sync_test.lua`, `sin hermandad`: `GetGuildInfo` nil → `ns.RankingHello(true)` no añade nada a `__sent`.
- [ ] **Step 2:** `node tests/multi.js tests/multi_sync_test.lua` → FAIL.
- [ ] **Step 3:** Implementar.
- [ ] **Step 4:** `node tests/multi.js tests/multi_sync_test.lua` y `node tests/run.js --all` → todas PASS.

---

### Task 5: Ventana del ranking (`RankingUI.lua`)

**Files:**
- Create: `RankingUI.lua` (en el `.toc` tras `HistoryUI.lua`)
- Modify: `Locale.lua` (textos nuevos)
- Test: `tests/ranking_ui_test.lua`

**Interfaces:**
- Consumes: `ns.RankingRows`, `ns.RankingColumns`, `ns.RankingHello`, `ns.RankingPrune`, `ns.RankingStore` (Tasks 2 y 4); `ns.Blizz` (BlizzWidgets.lua: `Dialog`, `Button`, `Check`, `Dropdown`, `Tooltip`); `CLASS_ICON_TCOORDS`, `RAID_CLASS_COLORS`.
- Produces: `ns.ToggleRanking()` y `ns.OpenRanking()`; marco global `PvPCompassRanking`; `ns.RankingChanged` también refresca la ventana si está abierta (acumulado, como mucho una vez por segundo).

Distribución y comportamiento: los de la spec, sección "Ventana" (720×500, podio 4-2-1-3-5 con oro, plata, bronce y gris, botones de periodo, desplegable de clase, "Mostrar apellido", botones de categoría Total/Mundo/BG + uno por cada `RankingColumns()`, tabla ordenable por encabezado con rueda y flechas, tooltip con nivel, clase y "datos de hace X", fila propia resaltada, contador "N jugadores" arriba a la derecha y aviso en el tooltip de "Total" sobre la siembra). Sin hermandad: un texto centrado "No estás en una hermandad." en lugar del podio y la tabla. Mostrar 14 filas visibles a la vez.

Textos nuevos (ES → EN): "Ranking PvP de hermandad" → "Guild PvP Ranking"; "Siempre" → "All time"; "Este mes" → "This month"; "Esta semana" → "This week"; "Mostrar apellido" → "Show surname"; "Clase: todas" → "Class: all"; "Mundo" → "World"; "Muertes" → "Deaths"; "jugadores" → "players"; "Top 5" → "Top 5"; "No estás en una hermandad." → "You are not in a guild."; "Datos de hace %s" → "Data from %s ago"; "Incluye tu historial anterior a esta versión; las columnas por zona empiezan a contar ahora." → "Includes your history from before this version; per-zone columns start counting now.".

- [ ] **Step 1: Pruebas que fallan** en `tests/ranking_ui_test.lua` (con 20 registros simulados en la hermandad):
  - `abre y pinta`: `NS.ToggleRanking()` → `PvPCompassRanking:IsShown()`; el texto del podio "1" es el nombre con más kills; el contador dice "20 jugadores" (o "20 players" en inglés).
  - `clic en todo`: pulsar cada botón, casilla, encabezado y opción del desplegable de la ventana → sin errores; tras pulsar "Esta semana" y el botón de un campo, la primera fila coincide con `RankingRows("wk", <id>)[1]`.
  - `apellido`: con "Mostrar apellido" desmarcado, la fila de "Uiss Sorry" muestra "Uiss".
  - `sin hermandad`: `GetGuildInfo` nil → abre sin error y muestra "No estás en una hermandad.".
  - `ingles`: con `language = "en"`, todos los textos de la ventana están en inglés (ninguno coincide con una clave en español de la lista de arriba).
- [ ] **Step 2:** `node tests/run.js tests/ranking_ui_test.lua` → FAIL.
- [ ] **Step 3:** Implementar `RankingUI.lua` y añadir los textos a `Locale.lua`.
- [ ] **Step 4:** `node tests/run.js --all` → todas PASS y ninguna clave de `Locale.lua` duplicada (comprobación con luaparse: las claves de la tabla `en` son únicas).

---

### Task 6: Accesos, ajustes, versión y documentación

**Files:**
- Modify: `Core.lua` (`/pvpc ranking` y `/pvpc rank` → `ns.ToggleRanking()`; añadir `/pvpc ranking` a la línea de ayuda en ES y EN), `Minimap.lua` (Alt + clic → `ns.ToggleRanking()`; línea "Alt + clic: ranking de hermandad" / "Alt + click: guild ranking" en el tooltip), `HistoryUI.lua` (botón "Ranking" junto a las pestañas), `Options.lua` (en Historial, casilla `rankingShare` "Compartir mis datos con la hermandad" con el tooltip "Envía tus números del ranking a la hermandad. Aunque lo desactives, verás y reenviarás los de los demás."), `Locale.lua`, `PvPCompass.toc` (`## Version: 0.11.0`), `CHANGELOG.md` (`## [0.11.0]` › `### Añadido`), `README.md`, `README_EN.md`, `LEEME.txt` (primera línea `v0.11.0`, apartado "RANKING DE HERMANDAD"), `tests/smoke_test.lua`
- Test: `tests/smoke_test.lua`

**Interfaces:**
- Consumes: `ns.ToggleRanking` (Task 5).

- [ ] **Step 1: Pruebas que fallan** en `tests/smoke_test.lua`:
  - `comando`: `SlashCmdList.PVPCOMPASS("ranking")` → `PvPCompassRanking:IsShown()`; otra vez → oculto; `"rank"` funciona igual.
  - `minimapa`: con `IsAltKeyDown` → true, el clic del botón del minimapa abre el ranking.
  - `ajuste`: la página Historial de Ajustes tiene una casilla que, al pulsarla, pone `PvPCompassDB.rankingShare = false`.
- [ ] **Step 2:** `node tests/run.js tests/smoke_test.lua` → FAIL.
- [ ] **Step 3:** Implementar los accesos y el ajuste; subir la versión y actualizar los cuatro documentos (qué es el ranking, que solo salen quienes tienen el addon, qué cuenta, periodos y `/pvpc ranking`).
- [ ] **Step 4:** `node tests/run.js --all` y `node tests/multi.js tests/multi_sync_test.lua` → todo PASS; `grep "0.11.0"` encuentra la versión en el `.toc`, CHANGELOG.md y LEEME.txt.

---

### Task 7: Comprobación en el juego y subida al repositorio

- [ ] **Step 1:** Rafael: `/reload`, `/pvpc ranking` → la ventana abre y te muestra a ti. Con un compañero de hermandad que tenga la 0.11.0, los dos os veis; tras una muerte, el otro la ve en ~10–20 s.
- [ ] **Step 2:** Rafael: desconectar al compañero, `/reload` y abrir el ranking → el compañero sigue apareciendo.
- [ ] **Step 3 (solo con el permiso de Rafael):** copiar la carpeta del addon al repositorio (`C:\Users\rafae\OneDrive\Documentos\GitHub\PvP-Compass`, sin `.git` ni `tests/node_modules`), crear la rama `feature/ranking-hermandad` y hacer commit y push.

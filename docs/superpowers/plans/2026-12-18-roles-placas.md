# Rol del enemigo en su placa — plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Mostrar un icono de rol (tanque, sanador o DPS) encima de la placa de cada jugador enemigo y en la lista de enemigos cercanos, deducido de la clase y de los beneficios que se pueden leer, y recordado entre sesiones.

**Architecture:**
- `Roles.lua` deduce y recuerda, sin interfaz. La deducción sale de la clase y de una tabla de pistas por beneficio, y la memoria vive en `PvPCompassDB.roles`.
- `RolePlates.lua` pone el icono en un marco propio, anclado a la placa de nombre de cada enemigo.
- `Enemies.lua` añade un icono pequeño a cada fila de la lista.

**Tech Stack:** Lua 5.1 del cliente de WoW Forever (Interface 16001). Pruebas fuera del juego con fengari, en `tests/` (`npm test`).

**Spec:** `docs/superpowers/specs/2026-12-18-roles-placas-design.md`

## Global Constraints

- Todo lo que se lee del juego pasa por `ns.isSecret` / `ns.num`, dentro de `pcall`. Un valor secreto se ignora y nunca provoca un error.
- Textos con `ns.T` (clave en español) y su traducción en `Locale.lua`.
- No se tocan los marcos de placa de Blizzard: el icono va en un marco propio con padre `UIParent`, anclado a la placa.
- Solo jugadores enemigos: `UnitIsPlayer` y `UnitCanAttack("player", unit)`.
- Versión **0.12.0**. Se actualizan CHANGELOG.md, README.md, README_EN.md y LEEME.txt (primera línea `PvP Compass v0.12.0`).
- `/pvpc roles` y `RolesProbe.lua` se quedan como están.
- La carpeta del juego no es un repositorio git: en vez de "commit", cada tarea termina con la batería completa en verde. Subir a GitHub solo con permiso de Rafael.
- Roles: `"TANK"`, `"HEALER"`, `"DAMAGER"`. Memoria: `PvPCompassDB.roles[nombreCompleto] = { class, role, sure, talent, seen }`; `seen` es un epoch de `time()`.
- Caducidad de 60 días (`60*86400`) y máximo de **2.000** enemigos.

## Cambio sobre el diseño (pendiente del visto bueno de Rafael)

El diseño trata las formas y actitudes como pistas "seguras", pero varias son **básicas de la clase**: cualquier druida tiene forma felina y de oso, cualquier guerrero la actitud defensiva y cualquier paladín Furia recta. Un druida restauración que se pone en felina para huir saldría como "DPS seguro" y se escondería un sanador. Es justo el error que más importa evitar.

Por eso las pistas son de dos tipos:

- **De talento** (solo las tiene esa rama): Forma de lechúcico, Forma de las Sombras, Sello de orden, Dominio elemental, Ráfaga de golpes, Presteza de la naturaleza, Favor divino, Infusión de poder (solo si se la puso él mismo) y Enfoque interno.
  - Dejan el rol como **seguro**.
  - Si llegan dos distintas, manda la más reciente.
- **Básicas:** Forma felina, Forma de oso, Forma de oso temible, Actitud defensiva y Furia recta.
  - Dejan el rol como **posible** (atenuado y con "?").
  - Nunca cambian un rol que ya se dedujo por un talento.

Infusión de poder se la puede poner un sacerdote a otro jugador. Solo cuenta si quien la lanzó es el propio enemigo (`aura.sourceUnit` legible y `UnitIsUnit(sourceUnit, unit)`); si no, se ignora.

## Review Focus

1. **Druida sanador en forma felina u oso:** sigue como sanador si ya se le vio una pista de talento de sanador. Lo cubre el test `basica no pisa talento`.
2. **Mago con Infusión de poder de otro sacerdote:** no cambia nada. Un sacerdote con Infusión de poder ajena no pasa a sanador seguro. Tests `pista de otra clase se ignora` y `infusion ajena no cuenta`.
3. **Beneficios secretos en combate:** se usa lo recordado y no hay errores. Test `aura secreta`.
4. **La placa se reutiliza para otra unidad, o se oculta, sin evento REMOVED:** el icono no queda en una placa ajena. Test `placa reutilizada`.
5. **Desactivar la opción con iconos visibles:** desaparecen al momento. Test `opcion apagada oculta`.

---

### Task 1: Deducción y memoria (`Roles.lua`)

**Files:**
- Create: `Roles.lua` (en el .toc, justo antes de `Enemies.lua`)
- Modify: `Core.lua` (default `roles = {}`)
- Test: `tests/roles_test.lua`

**Interfaces:**
- Produces:
  - `ns.RoleClassDefault(class) -> role|nil, sure:boolean`
  - `ns.RoleEvidence(class, name, spellId) -> role|nil, talent:boolean, selfOnly:boolean`
  - `ns.RoleObserve(unit) -> role|nil, sure:boolean`: lee la clase, el nombre y los beneficios, y actualiza la memoria.
  - `ns.RoleGet(name, class) -> role|nil, sure:boolean`: devuelve lo recordado o, si no hay nada, lo de la clase.
  - `ns.RolePrune(now)`
  - `ns.RoleStore() -> table`

**Reglas por clase:**

| Clase | Rol | Seguro |
|---|---|---|
| ROGUE, HUNTER, MAGE, WARLOCK | DAMAGER | sí |
| WARRIOR | DAMAGER | no |
| PRIEST, PALADIN, SHAMAN, DRUID | HEALER | no |
| Otra o desconocida | nil | — |

**Pistas.** Cada entrada lleva la clase, el rol, si es de talento, el identificador del hechizo y los nombres en español y en inglés:

| Clase | Rol | Tipo | Identificadores | Nombre ES | Nombre EN |
|---|---|---|---|---|---|
| DRUID | DAMAGER | básica | 768 | Forma felina | Cat Form |
| DRUID | TANK | básica | 5487, 9634 | Forma de oso, Forma de oso temible | Bear Form, Dire Bear Form |
| DRUID | DAMAGER | talento | 24858 | Forma de lechúcico | Moonkin Form |
| DRUID | HEALER | talento | 17116 | Presteza de la naturaleza | Nature's Swiftness |
| PRIEST | DAMAGER | talento | 15473 | Forma de las Sombras | Shadowform |
| PRIEST | HEALER | talento | 14751 | Enfoque interno | Inner Focus |
| PRIEST | HEALER | talento, solo propia | 10060 | Infusión de poder | Power Infusion |
| WARRIOR | TANK | básica | 71 | Actitud defensiva | Defensive Stance |
| PALADIN | TANK | básica | 25780 | Furia recta | Righteous Fury |
| PALADIN | DAMAGER | talento | 20375, 20915, 20918, 20919, 20920 | Sello de orden | Seal of Command |
| PALADIN | HEALER | talento | 20216 | Favor divino | Divine Favor |
| SHAMAN | DAMAGER | talento | 16166 | Dominio elemental | Elemental Mastery |
| SHAMAN | DAMAGER | talento | 16257, 16277, 16278, 16279, 16280 | Ráfaga de golpes | Flurry |
| SHAMAN | HEALER | talento | 16188 | Presteza de la naturaleza | Nature's Swiftness |

Una pista solo cuenta si la clase del enemigo coincide con la de la tabla.

- [ ] **Step 1: Escribir las pruebas que fallan** en `tests/roles_test.lua`. Cada prueba usa `Fresh()` y simula una placa con `UnitExists`, `UnitIsPlayer`, `UnitCanAttack`, `UnitClass`, `GetUnitName` y `C_UnitAuras.GetAuraDataByIndex` (lista de `{name=, spellId=, sourceUnit=}`), como en `smoke_test.lua`.
  - `por clase`:
    - `RoleClassDefault("MAGE")` → `"DAMAGER", true`.
    - `"WARRIOR"` → `"DAMAGER", false`.
    - `"PRIEST"` → `"HEALER", false`.
    - `"UNKNOWN"` → `nil`.
  - `pista por id y por nombre`:
    - `RoleEvidence("DRUID", nil, 9634)` → `"TANK", false`.
    - `RoleEvidence("PRIEST", "Shadowform", nil)` → `"DAMAGER", true`.
    - `RoleEvidence("SHAMAN", "Presteza de la naturaleza", nil)` → `"HEALER", true`.
  - `pista de otra clase se ignora`: `RoleEvidence("MAGE", nil, 10060)` → `nil`.
  - `observar talento`:
    - Un druida "Rok Tal" con un beneficio `{spellId=17116}` → `RoleObserve` devuelve `"HEALER", true`.
    - `PvPCompassDB.roles["Rok Tal"]` es `{class="DRUID", role="HEALER", sure=true, talent=true, seen=time()}`.
  - `basica no pisa talento`: después de lo anterior, el mismo druida con `{spellId=768}` → `RoleGet("Rok Tal","DRUID")` sigue siendo `"HEALER", true`.
  - `basica sin talento`: un druida nuevo con forma felina → `"DAMAGER", false`.
  - `talento mas reciente manda`: un sacerdote visto con Enfoque interno y luego con Forma de las Sombras → `"DAMAGER", true`.
  - `infusion ajena no cuenta`:
    - Un sacerdote con `{spellId=10060, sourceUnit="raid3"}` y `UnitIsUnit` que da false → `"HEALER", false`.
    - Con `sourceUnit` igual al propio enemigo (UnitIsUnit true) → `"HEALER", true`.
  - `aura secreta`:
    - Con `issecretvalue` marcando como secretos el nombre y el id del beneficio, `RoleObserve` no da error.
    - Devuelve lo recordado (o lo de la clase si no hay recuerdo).
  - `memoria entre sesiones`: `Fresh({roles={["Rok Tal"]={class="DRUID",role="HEALER",sure=true,talent=true,seen=time()}}})` → `RoleGet` da `"HEALER", true`.
  - `caducidad y limite`:
    - Una entrada con `seen = time() - 61*86400` desaparece con `RolePrune(time())`.
    - Con 2.005 entradas, `RolePrune` deja 2.000 y borra las 5 más antiguas.
- [ ] **Step 2:** `cd tests && node run.js roles_test.lua`. Expected: FAIL (`RoleClassDefault` es nil).
- [ ] **Step 3: Implementar `Roles.lua`.**
  - Las pistas, en una tabla indexada por spellId y por nombre en minúsculas. El nombre solo se usa si el id no se puede leer o no está en la tabla.
  - Recorrer los beneficios hasta 40 con `C_UnitAuras.GetAuraDataByIndex(unit, i, "HELPFUL")`; si no existe, `UnitBuff`.
  - Dentro de una misma lectura, una pista de talento gana a una básica.
  - Al guardar se actualiza `seen`.
  - `RolePrune` va en `ns.OnInit`, y también cuando una inserción supera las 2.000 entradas.
- [ ] **Step 4:** `cd tests && npm test`. Expected: `TOTAL: todo PASS`.

### Task 2: Icono en la placa (`RolePlates.lua`) y opción en Ajustes

**Files:**
- Create: `RolePlates.lua` (en el .toc, después de `Enemies.lua`)
- Modify:
  - `Core.lua` (default `showRoles = true`)
  - `Options.lua` (página Enemigos, columna 1, después de `showEnemies`)
  - `Locale.lua`
  - `tests/wowmock.lua` (`C_NamePlate = { GetNamePlateForUnit = ... }` por defecto devuelve nil)
- Test: `tests/roles_test.lua`

**Interfaces:**
- Consumes: `ns.RoleObserve(unit)`.
- Produces:
  - `ns.RolePlatesRefresh()`: vuelve a pintar todas las placas visibles; se llama al cambiar la opción.
  - `ns.RoleIconCoords(role) -> l, r, t, b`
  - `ns.RolePlateFor(unit) -> frame|nil`, para las pruebas. El marco tiene los campos `.icon`, `.glow` y `.q`, y su estado `._role` y `._sure`.

**Valores fijos:**
- Textura `Interface\LFGFrame\UI-LFG-ICON-ROLES`, con estas coordenadas:
  - TANK `0, 19/64, 22/64, 41/64`
  - HEALER `20/64, 39/64, 1/64, 20/64`
  - DAMAGER `20/64, 39/64, 22/64, 41/64`
- Tamaños:
  - Sanador: 30 px, con brillo `Interface\Buttons\UI-ActionButton-Border` en modo ADD, color `0.2, 1, 0.3`, de 56 px. El brillo solo se ve si es seguro.
  - Tanque y DPS: 17 px.
- Rol posible: icono con alpha `0.55` y un "?" (fuente de 12, contorno) abajo a la derecha.
- Ancla: `BOTTOM` del marco sobre `TOP` de la placa, con un desplazamiento de `0, 2`.
- Opción: `T("Mostrar el rol (tanque, sanador o DPS)")`, con la ayuda `T("Icono encima de la placa de cada jugador enemigo. Con \"?\" cuando es una suposición por su clase.")`. La traducción inglesa es "Show role (tank, healer or DPS)" / "Icon above each enemy player's nameplate. Marked \"?\" when it is a guess from their class."

- [ ] **Step 1: Escribir las pruebas que fallan.**
  - `icono al aparecer la placa`:
    - Un mago enemigo en `nameplate1`, con `GetNamePlateForUnit` devolviendo un marco, recibe `FireEvent("NAME_PLATE_UNIT_ADDED","nameplate1")`.
    - `RolePlateFor("nameplate1")` está visible, con `_role=="DAMAGER"`, `_sure==true`, el icono de 17 px y `q` oculto.
  - `sanador posible`: un chamán sin pistas da un icono de 30 px, `_sure==false`, `q` visible y `glow` oculto.
  - `sanador seguro`: un chamán con Presteza de la naturaleza tiene `glow` visible.
  - `al quitar la placa`: `NAME_PLATE_UNIT_REMOVED` oculta el marco.
  - `no en aliados ni PNJ`:
    - Con `UnitCanAttack` en false no se muestra nada.
    - Con `UnitIsPlayer` en false tampoco.
  - `placa reutilizada`: si en el repaso `nameplate1` ya no existe (`UnitExists` false), el marco se oculta.
  - `opcion apagada oculta`: con `showRoles=false` y `ns.RolePlatesRefresh()`, todos los marcos quedan ocultos; con `true`, vuelven a verse.
  - `casilla en Ajustes`: existe un CheckButton con el texto "Mostrar el rol (tanque, sanador o DPS)", y al pulsarlo cambia `db.showRoles`.
- [ ] **Step 2:** `cd tests && node run.js roles_test.lua`. Expected: FAIL.
- [ ] **Step 3: Implementar.**
  - Los marcos se guardan por unidad `nameplateN` y se reutilizan.
  - Se escuchan `NAME_PLATE_UNIT_ADDED` y `NAME_PLATE_UNIT_REMOVED`.
  - Un repaso cada 0,5 s (`OnUpdate` con acumulador) vuelve a observar las unidades con marco visible: así se actualiza el rol y se ocultan los marcos cuya unidad ya no existe o ya no es enemiga.
  - Todo dentro de `pcall`; si algo falla, el repaso se detiene y el error se guarda en `ns.rolesError`, igual que hace `Enemies.lua` con `ns.radarError`.
  - La casilla de Ajustes llama a `ns.RolePlatesRefresh()` al cambiar, siguiendo el patrón de las otras casillas de esa página.
- [ ] **Step 4:** `cd tests && npm test`. Expected: `TOTAL: todo PASS`.

### Task 3: Icono de rol en la lista de enemigos

**Files:**
- Modify: `Enemies.lua` (`WIDTH` pasa de 290 a 306, `Build` y `Render`)
- Test: `tests/smoke_test.lua`

**Interfaces:**
- Consumes:
  - `ns.RoleGet(name, class)`
  - `ns.RoleIconCoords(role)`
  - `ns.db.showRoles`

**Cambios en la fila:**
- Nueva textura `r.role` de 14 px en `LEFT 3`. El icono de clase pasa a ir a su derecha, separado 2 px.
- Rol posible: alpha `0.55`.
- Con `showRoles` apagado, o sin rol, `r.role` se oculta y su hueco se mantiene.

- [ ] **Step 1: Escribir la prueba que falla**: `rol en la lista de enemigos`.
  - Mismo montaje que `lista de enemigos en una sola linea`, con un mago.
  - Tras el `OnUpdate` existe una textura con `_texture` igual a la de roles, visible.
  - Si el mock no guarda la textura, añadir `Frame:SetTexture(t) self._texture = t end` en `wowmock.lua`.
  - Con `showRoles=false` y otro `OnUpdate`, la textura está oculta.
- [ ] **Step 2:** `cd tests && node run.js smoke_test.lua`. Expected: FAIL.
- [ ] **Step 3: Implementar** según los cambios de arriba.
- [ ] **Step 4:** `cd tests && npm test`. Expected: `TOTAL: todo PASS`.

### Task 4: Versión 0.12.0 y documentación

**Files:**
- Modify: `PvPCompass.toc`, `CHANGELOG.md`, `README.md`, `README_EN.md`, `LEEME.txt`

- [ ] **Step 1:** Subir `## Version:` a `0.12.0` y la primera línea del LEEME a `PvP Compass v0.12.0`.
- [ ] **Step 2: CHANGELOG `## [0.12.0]` → `### Añadido`:**
  - Icono de rol en las placas de los enemigos y en la lista: el sanador va grande y con brillo verde, y las suposiciones se ven atenuadas y con "?".
  - Memoria de 60 días.
  - Opción en Ajustes > Enemigos.
- [ ] **Step 3: README, README_EN y LEEME.**
  - Una línea en las funciones.
  - En limitaciones: lo que se puede deducir sin pistas, y que no se leen los lanzamientos.
- [ ] **Step 4:** `cd tests && npm test`. Expected: `TOTAL: todo PASS`.

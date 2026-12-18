# Rol del enemigo en su placa de nombre — diseño (primera versión)

Fecha: 2026-12-18 · Addon: PvP Compass (WoW Forever) · Estado: aprobado

## Intención

En campos de batalla y en PvP de mundo, Rafael quiere saber **a quién atacar primero**, sobre todo **quién es sanador**. Para ello cada placa de nombre enemiga muestra un icono de rol (tanque, sanador o DPS).

## Decisiones de Rafael

- **Opción 2 (aspecto):** icono encima del nombre. El sanador lleva un icono grande con brillo verde; tanque y DPS, uno pequeño.
- **Opción B (incertidumbre):** cuando no hay certeza se muestra la suposición atenuada y con "?", y pasa a segura al confirmarse.
- **Opción A (alcance):** primera versión solo con lo confirmado en la prueba `/pvpc roles`. Lo que dependa de un campo de batalla (marcador, registro de combate) se añade más adelante.
- El icono también aparece en la **lista de enemigos cercanos**, tal como se vio en las maquetas.

## Lo confirmado en la prueba (Vega de Tuercespina, 6 enemigos, fuera de combate)

- La **clase** se lee siempre.
- Los **beneficios fuera de combate** se leen con su nombre (2.300 lecturas, ninguna oculta).
- Los **lanzamientos** salen ocultos ("secreto"), incluso fuera de combate: no se usan.
- **Pendiente:** beneficios en combate, registro de combate y marcador de campo de batalla.

## Objetivos

- Icono de rol en las placas de los jugadores enemigos y en la lista de enemigos cercanos.
- La deducción usa la clase y los beneficios que se puedan leer, y **recuerda** lo visto de cada enemigo entre sesiones.
- Una casilla en Ajustes > Enemigos para activarlo y desactivarlo.

## No objetivos

- Detectar curaciones por lanzamientos o por el registro de combate (no confirmado).
- El marcador del campo de batalla (pendiente de la segunda prueba).
- Mostrar la especialización exacta en texto (era la opción 3, descartada).
- Compartir deducciones con la hermandad.

## Anti-objetivos

- Marcar como **sanador seguro** a quien no lo es. Ante la duda, "posible" (atenuado con "?").
- Errores o lentitud al aparecer muchas placas: el trabajo se hace al aparecer una placa y con un repaso como mucho cada 0,5 s, nunca cada fotograma.
- Tocar los marcos de placa de Blizzard: el icono va en un marco propio, anclado a la placa.

## Reglas de deducción

**Por clase (siempre):**

| Clase | Sin más pistas |
|---|---|
| Pícaro, cazador, mago, brujo | DPS **seguro** |
| Guerrero | DPS **posible** (puede ser tanque; nunca sanador) |
| Sacerdote, paladín, chamán, druida | Sanador **posible** |

**Por beneficios vistos (convierten en seguro).** Se identifican por el identificador del hechizo y, si no se puede leer, por el nombre en español y en inglés:

| Pista | Clase | Rol seguro |
|---|---|---|
| Forma felina | Druida | DPS |
| Forma de oso / Forma de oso temible | Druida | Tanque |
| Forma de lechúcico | Druida | DPS |
| Forma de las Sombras | Sacerdote | DPS |
| Actitud defensiva | Guerrero | Tanque |
| Furia recta | Paladín | Tanque |
| Sello de orden | Paladín | DPS |
| Dominio elemental, Ráfaga de golpes | Chamán | DPS |
| Presteza de la naturaleza | Chamán, druida | Sanador |
| Favor divino | Paladín | Sanador |
| Infusión de poder, Enfoque interno | Sacerdote | Sanador |

- *Llamada del diseñador:* la lista inicial es esta y queda en una tabla fácil de ampliar. La Forma de viaje y las formas acuática y de guepardo no dicen nada (las usa cualquier druida).
- Si llegan pistas contradictorias (alguien cambia de talentos), **manda la más reciente**.
- **Cambio aprobado por Rafael (plan del 18-12-2026):** las formas y actitudes que tiene cualquiera de esa clase (Forma felina, Forma de oso, Forma de oso temible, Actitud defensiva, Furia recta) solo dan un rol **posible** y nunca cambian un rol deducido por un talento. Así un druida sanador en forma felina no se esconde como "DPS seguro". Infusión de poder solo cuenta si el sacerdote se la puso a sí mismo.

## Memoria

- Se guarda por nombre completo del enemigo: `{ clase, rol, seguro, visto = fecha }` en `PvPCompassDB.roles`.
- *Llamada del diseñador:* cada recuerdo caduca a los 60 días sin volver a verse, con un máximo de 2.000 enemigos (se borran primero los más antiguos).
- Lo recordado se muestra aunque en combate no se lean los beneficios.

## Presentación

- **Placa:** marco propio anclado encima del nombre de la placa (`C_NamePlate.GetNamePlateForUnit`), creado al aparecer la placa (`NAME_PLATE_UNIT_ADDED`) y ocultado al desaparecer (`NAME_PLATE_UNIT_REMOVED`).
  - Sanador seguro: icono de 30 px con brillo verde.
  - Sanador posible: 30 px atenuado, con "?".
  - Tanque y DPS: 17 px (atenuados con "?" si son posibles).
- **Iconos:** los de rol de Blizzard (`Interface\LFGFrame\UI-LFG-ICON-ROLES`). Si esa textura no existiera en Forever, se dibuja un escudo, una cruz o unas espadas con texturas que sí existan (se comprueba en el juego).
- **Lista de enemigos cercanos:** icono de rol de 14 px delante del icono de clase, con el mismo criterio de seguro y posible.
- **Ajustes > Enemigos:** casilla "Mostrar el rol (tanque, sanador o DPS)", activada por defecto.
- Solo para jugadores enemigos; nunca en placas de PNJ ni de aliados.

## Restricciones

- Lua 5.1 del cliente de Forever; todo lo leído pasa por `ns.isSecret` / `ns.num`; nada de librerías externas.
- Textos con `ns.T` / `ns.L` y claves en `Locale.lua`.
- Versión **0.12.0**; CHANGELOG, README, README_EN y LEEME actualizados.
- El comando temporal `/pvpc roles` se mantiene hasta hacer la prueba en un campo de batalla.

## Verificación

- Pruebas fuera del juego con el WoW simulado: reglas por clase, cada pista de la tabla, la pista más reciente manda, memoria entre sesiones, caducidad y límite, valores secretos ignorados, icono en la placa al aparecer y retirada al desaparecer, y la casilla de Ajustes.
- En el juego (Rafael): que se ven los iconos y el brillo, y que un druida visto en forma de oso sale como tanque.

## Lo que queda para quien lo construya

- La medida exacta de los iconos y su separación del nombre.
- La textura del brillo verde.
- Los identificadores de hechizo exactos de cada pista (se comprueban contra los de la versión clásica; se mantiene el respaldo por nombre).

## Ampliación aprobada: posición del icono (v0.13.0)

- **Por qué:** en las placas de enemigo con barra de vida, el borde superior del marco queda a la altura del nombre y el icono lo tapaba. En la captura de Calcicus, el icono atenuado de "sanador posible" tapaba la "L". Además, Rafael quiere poder poner el icono a la izquierda o a la derecha.
- **Anclaje:** se ancla a partes de la placa que el juego deja usar, sin medirlas, porque son regiones restringidas.
  - **Arriba** (por defecto): encima del texto del nombre (`UnitFrame.name`). Si no existe, encima de la barra de vida; y si tampoco, encima de la placa.
  - **Izquierda:** a la izquierda de la barra de vida, por fuera del emblema de facción (22 px).
  - **Derecha:** a la derecha de la barra, por fuera de la caja del nivel (28 px).
  - Ajuste fino con un desplazamiento X/Y de -100 a 100 px (ampliado desde 60 en la 0.13.2).
- **Ajustes > Enemigos:** una placa de ejemplo que imita la del juego: nombre, hermandad, barra con la cifra, emblema y nivel.
  - Botones Arriba, Izquierda, Derecha y Restablecer.
  - El icono del ejemplo se arrastra para afinar la posición, y las placas del juego se actualizan al momento.
- **"?" más visible:** letra de 16 en vez de 12, y el icono posible al 70 % de opacidad en vez del 55 %.
- *Llamada del constructor:* el ejemplo muestra solo el icono de sanador, que es el más grande. Los de tanque y DPS usan el mismo punto de anclaje.

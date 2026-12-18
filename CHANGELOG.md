# Changelog

Formato basado en [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/) y versionado [SemVer](https://semver.org/lang/es/).

## [0.13.3]

### Cambiado

- En la lista de enemigos cercanos, el icono de rol va siempre sin transparencia, también cuando el rol es una suposición por la clase. En las placas se sigue viendo atenuado y con "?".

## [0.13.2]

### Cambiado

- El icono de rol se puede desplazar hasta 100 px en cada sentido (antes 60), con las barras Posición X y Posición Y o arrastrándolo.

## [0.13.1]

### Añadido

- Barras **Posición X** y **Posición Y** (de -60 a 60 px) bajo la placa de ejemplo. Van sincronizadas con el arrastre del icono y con los botones de posición.

### Corregido

- El icono de rol salía recortado y oscuro: se cogía un trozo equivocado de la textura de roles. Ahora usa los cuadros correctos (67/256, los de `GetTexCoordsForRole`), en las placas y en la lista de enemigos.
- La nota "Consejo" de Ajustes > Enemigos pasa a la columna izquierda para dejar sitio a las barras.

## [0.13.0]

### Añadido

- **Posición del icono de rol** en Ajustes > Enemigos:
  - Una placa de ejemplo que imita la de un enemigo: nombre, hermandad, barra con la cifra, emblema y nivel.
  - Botones **Arriba**, **Izquierda**, **Derecha** y **Restablecer**.
  - Arrastrando el icono del ejemplo se afina la posición, hasta 60 px en cada sentido. Las placas del juego se actualizan al momento.

### Corregido

- En las placas de enemigo con barra de vida, el icono tapaba el nombre: se anclaba al borde superior de la placa, que allí queda a la altura del nombre. Ahora "Arriba" lo pone encima del nombre. "Izquierda" y "Derecha" lo colocan junto a la barra de vida, por fuera del emblema de facción y de la caja del nivel.
- El rol posible se veía poco: el icono pasa del 55 % al 70 % de opacidad y el "?" es más grande.

## [0.12.4]

### Añadido

- `/pvpc rolestest` (temporal): durante 60 s pone el icono de rol en todas las placas, también las de PNJ, para comprobar en el juego que el icono se ve y dónde queda.

### Cambiado

- `/pvpc debug` ya no intenta medir las placas: en Forever son regiones restringidas, y medirlas daba error y marcaba el addon ("Lua Taint").
- Ahora enseña primero las placas de jugadores, con un resumen de cuántas hay de PNJ.

## [0.12.3]

### Corregido

- `/pvpc debug` se cortaba al llegar a los iconos de rol si el juego ocultaba la posición de la placa (valor secreto). Ahora cada dato se lee por separado: lo oculto sale como `<secreto>`, y si algo falla se indica en su línea sin detener el resto del diagnóstico.

## [0.12.2]

### Añadido

- `/pvpc debug` muestra el estado de los iconos de rol y, para cada placa enemiga visible, por qué se muestra o no su icono: placa encontrada o bloqueada, rol, textura y posición. Sirve para investigar que el icono no aparezca en el juego.

## [0.12.1]

### Cambiado

- Ajustes > General reorganizado:
  - Botón **Abrir historial de combates**. Su botón "Volver" te devuelve a Ajustes.
  - Botón **Desbloquear paneles / Bloquear paneles**, que sustituye a la casilla de bloqueo. Al desbloquear se pueden arrastrar el panel de acción, la lista de enemigos y el aviso en pantalla.
  - **Restablecer posiciones** pasa del pie de la ventana a esta sección.
- Bloquear desde el minimapa, con `/pvpc lock` o `/pvpc unlock`, o con "Mover avisos" actualiza el botón y muestra u oculta el aviso al momento.

## [0.12.0]

### Añadido

- **Rol del enemigo** (tanque, sanador o DPS) en un icono encima de la placa de cada jugador enemigo y delante de su nombre en la lista de enemigos cercanos. El sanador se ve grande y con brillo verde.
- El rol se deduce de la clase y de los beneficios que se pueden leer:
  - Pistas de talento, como Forma de las Sombras, lechúcico, Sello de orden o Presteza de la naturaleza: dan un rol **seguro**.
  - Formas y actitudes que tiene cualquiera de esa clase: dan un rol **posible**, atenuado y con "?". Nunca cambian un rol deducido por talento.
- El addon recuerda el rol de cada enemigo 60 días, con un máximo de 2.000 enemigos.
- Opción en Ajustes > Enemigos: "Mostrar el rol (tanque, sanador o DPS)", activada por defecto.

## [0.11.4]

### Corregido

- Aviso de enemigo cerca: el icono de clase era mucho más grande que el texto; ahora va a juego con el nombre. El icono de "TE ESTÁ TARGETEANDO" también se ha ajustado.

## [0.11.3]

### Corregido

- Lista de enemigos cercanos: cada enemigo ocupa una sola línea. Con los nombres compuestos ("Aeronx Supremus Nv 60") el nivel saltaba a una segunda línea; ahora el nivel va justo después del nombre, el nombre se corta con "…" si es muy largo y el panel es algo más ancho.

## [0.11.2]

### Añadido

- Ranking de hermandad: columna **%** (victorias / (victorias + muertes)) con los mismos colores que el historial (verde desde 60 %, amarillo desde 40 %, rojo por debajo); se puede ordenar por ella.
- Botón **Volver** en el ranking cuando se abre desde el historial o desde Ajustes.

### Corregido

- El contador del ranking decía "1 jugadores".

## [0.11.1]

### Añadido

- Comando temporal `/pvpc roles`: durante 2 minutos comprueba qué deja leer WoW Forever de los jugadores enemigos (beneficios y formas dentro y fuera de combate, lanzamientos, registro de combate y marcador del campo de batalla) y lo resume en el chat. Sirve para preparar el icono de rol (tanque, sanador o DPS) en las placas de nombre; se quitará cuando exista esa función.

## [0.11.0]

### Añadido

- **Ranking PvP de hermandad** (`/pvpc ranking`, Alt + clic en el minimapa o botón "Ranking" del historial): podio con los 5 mejores y tabla con Total, Mundo, BG, una columna por campo de batalla, Muertes y K/D. Se puede ver de siempre, de este mes o de esta semana (de lunes a domingo), filtrar por clase y mostrar u ocultar el apellido.
- Los números se comparten de forma automática y oculta con los miembros de la hermandad que tengan PvP Compass. Cada uno reenvía los datos de los que no están conectados, así que salen todos aunque no coincidáis en el juego.
- Cuenta las victorias que ya detecta el addon (golpe final y muertes honorables atribuidas). Las muertes propias cuentan todas en los campos de batalla y, en el mundo, solo las atribuidas a un enemigo.
- Ajustes > Historial: casilla "Compartir mis datos con la hermandad" (activada por defecto) y botón para abrir el ranking.
- Pruebas automáticas del addon fuera del juego en la carpeta `tests/` (`cd tests && npm install && npm test`).

### Notas

- El total de "Siempre" arranca con tu historial anterior; las columnas de mundo, BG y cada campo empiezan a contar con esta versión.
- Quien deja la hermandad desaparece del ranking y sus datos se borran a los 30 días.

## [0.10.6]

### Cambiado

- El aviso de poción se ve mucho más: icono de poción de vida a cada lado ("[poción] ¡Tómate la Poti! [poción]") y, debajo, tu vida en rojo ("Vida 28%") cuando el juego deja leerla.
- El aviso de poción tiene prioridad: mientras se muestra, no lo tapan los avisos de enemigo cerca o de que te targetean.

## [0.10.5]

### Cambiado

- Avisos de enemigo más claros, en dos líneas. Enemigo cerca: icono de su clase, nombre completo en el color de su clase y "cerca"; debajo, clase, nivel (coloreado según la diferencia con el tuyo) y hermandad.
- Cuando un enemigo te targetea: "⚠ TE ESTÁ TARGETEANDO ⚠" en rojo y, debajo, quién es (icono, nombre completo, clase, nivel y hermandad).
- La lista de enemigos muestra el nombre completo (nombre y apellido).

## [0.10.4]

### Añadido

- Diagnóstico del aviso de poción en `/pvpc debug`: cómo lee el juego tu vida (`UnitHealth`, `UnitHealthMax`, `UnitHealthPercent`), si está oculta en combate y por qué no se avisó en la última comprobación.
- `/pvpc debug` avisa si el radar de enemigos (que también comprueba la poción) se detuvo por un error, y muestra el error.
- Comando `/pvpc poti` (`/pvpc potion`) para mostrar el aviso de poción y comprobar que se ve.

## [0.10.3]

### Cambiado

- Los rivales se guardan y se muestran con su **nombre completo** ("Usoo Lala" en lugar de "Usoo") en el historial, las calaveras del mapa, los mensajes de victoria o derrota y el anuncio en hermandad.
- El historial guardado se actualiza solo la primera vez que cargas esta versión. Las calaveras antiguas solo se corrigen cuando el nombre corto no lo comparten dos rivales.

## [0.10.2]

### Cambiado

- El anuncio de kills en hermandad empieza por tu **nombre completo** (los nombres de WoW Forever son compuestos, p. ej. "Uiss Sorry") y tu **nivel actual**: `Uiss Sorry (nivel 38) ha matado a Usoo (Cazador, nivel 34)`. Antes solo salía la primera parte del nombre y no salía tu nivel.

## [0.10.1]

### Añadido

- `/pvpc debug` muestra cómo devuelve el juego el nombre de tu personaje (`UnitName`, `UnitFullName` y `GetUnitName`) y tu nivel, para ajustar el anuncio de kills en hermandad a los nombres compuestos de WoW Forever.

## [0.10.0]

### Cambiado

- **Ventana de ajustes rediseñada con el aspecto nativo de WoW**: borde de diálogo de Blizzard con el título en su cartel, casillas con la marca amarilla, deslizadores plateados, botones rojos y desplegables. Se dibuja con las texturas originales del juego, sin depender de plantillas que cambian entre versiones del cliente.
- Los ajustes se organizan en 7 categorías a la izquierda: **General**, **Panel de acción**, **Enemigos**, **Poción**, **Mapa**, **Historial** y **Hechizos**. La antigua pestaña PvP, que lo mezclaba todo, desaparece.
- Cada opción explica qué hace en su tooltip.
- El idioma, el estilo de los paneles y el periodo de calaveras se eligen en desplegables que muestran todas las opciones, en lugar de botones que cambian el valor con cada clic.
- La página **Historial** muestra el resumen de victorias y derrotas y abre el historial de combates o el de campos de batalla.
- La página **Hechizos** muestra el icono de cada habilidad, en gris si aún no la has aprendido.
- El deslizador de puntos de combo solo aparece en las clases que los usan.
- Los temas de color siguen aplicándose al panel de enemigos, los avisos y el historial; la ventana de ajustes usa siempre el estilo de Blizzard.

### Corregido

- En inglés, el mensaje de carga mostraba el nombre de la clase en español.

### Eliminado

- Controles propios de la ventana de ajustes antigua (`UI.MakeCheck` y `UI.MakeSlider`).

## [0.9.6]

### Añadido

- Opción **Avisar cuando aparece un enemigo cerca** en Ajustes → PvP, para quitar ese aviso sin ocultar el panel de enemigos.
- Aviso en el botón **Borrar combates** de que también borra las calaveras del mapa.
- Comandos en inglés `/pvpc history` y `/pvpc mark`.

### Corregido

- Una partida de campo de batalla podía anotarse dos veces si seguías en la pantalla de resultados más de 2 minutos o hacías `/reload` en ella.
- Las muertes honorables podían atribuirse al rival equivocado cuando un nombre contenía a otro (p. ej. "Ana" y "Anaconda"). Ahora se compara el nombre exacto y se aceptan los formatos de mensaje con posiciones (`%1$s`).
- La comprobación de la calavera tras marcar vuelve a buscar al jugador por nombre, por si la placa se ha reciclado.
- Los avisos en inglés empezaban por "!".
- Errata "minimimap" en la opción del minimapa.

### Cambiado

- En inglés, la definición de la clase activa se traduce una sola vez en lugar de copiarse decenas de veces por segundo (menos carga para el recolector de basura).
- Traducidos al inglés la salida de `/pvpc debug`, los mensajes de marcado, la ayuda de comandos y los tooltips del historial.
- La versión mostrada se lee solo del `.toc`.
- Tabla de traducciones reorganizada, sin claves duplicadas ni sin uso.

### Eliminado

- Código y textura (1 MB) del tema de pergamino retirado en la 0.9.1.

## [0.9.5]

### Añadido

- Versión en inglés de la interfaz y documentación específica ([README_EN.md](README_EN.md)).
- Selector de idioma **Español/Inglés** en Ajustes.
- Comandos `/pvpc en` y `/pvpc es` para cambiar el idioma con recarga automática.

### Corregido

- Error de sintaxis en el mensaje de carga de Core.lua que impedía cargar el addon.

## [0.9.3]

### Cambiado

- Texto del aviso de poción de salud cambiado a `¡Tomate la Poti!`.

## [0.9.2]

### Añadido

- Opción en **Ajustes → PvP** para avisar cuando tu vida baja de un porcentaje configurable (`10%`–`75%`, por defecto `35%`) recomendando tomar una poción de salud.

## [0.9.1]

### Cambiado

- Retirado temporalmente el tema **Pergamino Pirata**; vuelve **Blizzard Clásico** como tema por defecto.

## [0.9.0]

### Añadido

- Soporte completo de rotaciones PvP, radar de enemigos e icono de clase para **todas las clases** de WoW Forever: Guerrero, Paladín, Cazador, Pícaro, Sacerdote, Chamán, Mago, Brujo y Druida.
- Detección automática de hechizos aprendidos, bufos propios, rango cuerpo a cuerpo/distancia y temporizadores propios de DoTs por clase.

## [0.8.8]

### Cambiado

- Formato del anuncio de kill en hermandad: `<TuNombre> ha matado a <Enemigo> (<Clase>, nivel <N>)`.

## [0.8.7]

### Añadido

- Nuevo tema **Pergamino Pirata** (activado por defecto) con textura real de pergamino enrollado ([Textures/Parchment.tga](Textures/Parchment.tga)), bordes rasgados transparentes, tinta sepia oscura y botones rojo lacre.

## [0.8.6]

### Cambiado

- Acabado visual mejorado para acercarlo a la vista previa: degradados verticales en cabeceras y botones con bisel superior, fondo más oscuro, barra de relleno en sliders, casillas más finas e icono en la cabecera de Ajustes.

## [0.8.5]

### Añadido

- Los avisos de enemigos ahora se pueden mover libremente de sitio al desbloquear los paneles (`/pvpc unlock`) o desde el botón **Mover avisos** en **Ajustes → PvP**, y se restablecen con `/pvpc reset`.

## [0.8.4]

### Cambiado

- Bordes de los menús, botones, casillas y panel de enemigos redondeados usando `BackdropTemplate` con `UI-Tooltip-Border` tintado según el tema activo.

## [0.8.3]

### Añadido

- Opción en **Ajustes → PvP** para anunciar las kills en el chat de hermandad con nombre, clase y nivel del enemigo.

## [0.8.2]

### Añadido

- Selector de estilo visual en Ajustes: **Blizzard Clásico** (por defecto), **Forever Oscuro & Dorado**, **Druida Feral** y **Minimalista**, con cambio en tiempo real.

### Cambiado

- Renombrada la opción para mostrar u ocultar el botón de rotación a **Mostrar el botón de rotación** en Ajustes.

## [0.8.1]

### Corregido

- Calaveras en el mapa del mundo visibles por encima de las capas del mapa (`FULLSCREEN_DIALOG` y nivel elevado).

### Cambiado

- Tamaño de las calaveras en el mapa reducido a la mitad (11x11 px).

## [0.8.0]

### Añadido

- Registro de victorias cuando el jugador o su mascota da el golpe final, además de las detecciones por muerte honorable y enemigo observado muerto.
- Filtros de calaveras por victoria/derrota y periodo (todas, últimas 24 horas, última semana o último mes).
- Método y fecha del combate en el tooltip de cada calavera.

### Cambiado

- Las derrotas solo se atribuyen a un enemigo reciente cuando la evidencia permite identificarlo sin ambigüedad.
- Historial de hasta 5.000 marcas; se muestran hasta 100 recientes por mapa y las marcas pueden verse también en mapas superiores.

## [0.6.1]

### Cambiado

- Al abrir el historial desde los ajustes, la pantalla de ajustes se cierra y el historial muestra un botón **Volver**.

## [0.6.0]

### Añadido

- Campos de batalla en el historial: resumen global con porcentaje y una fila por campo (jugadas, victorias, derrotas, % y última partida).
- Comando `/pvpc bg`.

## [0.5.0]

### Añadido

- Calaveras en el mapa del mundo donde acaba cada combate: verde si ganas, roja si mueres, con tooltip.
- La línea "Datos guardados leídos al entrar" en `/pvpc debug`.

## [0.4.0]

### Añadido

- Historial de combates PvP con tabla ordenable (oponente, nivel, clase, hermandad, victorias, derrotas, % y último combate).
- Comando `/pvpc historial` y acceso con Ctrl + clic en el minimapa.

## [0.3.2]

### Corregido

- El marcado con calavera comprueba si el juego lo ha aplicado y avisa del motivo si no.

### Añadido

- Comando `/pvpc marcar` de diagnóstico.

## [0.3.1]

### Añadido

- Nombre de la habilidad bajo el icono del panel de acción.

## [0.3.0]

### Añadido

- Clic en un enemigo de la lista para marcarlo con la calavera del juego.

## [0.2.0]

### Cambiado

- Panel de acción reducido al icono y los puntos de combo, sin fondo ni textos.

### Añadido

- Lista de enemigos con nombre, nivel y aviso cuando alguien te targetea.

## [0.1.3]

### Cambiado

- Triturar solo se sugiere cuando se estima que estás a la espalda del objetivo.

## [0.1.2]

### Corregido

- Los openers desde sigilo ya no exigen estar a rango cuerpo a cuerpo.

## [0.1.1]

### Cambiado

- Devastar es el opener desde sigilo.

## [0.1.0]

### Añadido

- Primera versión: panel de acción para druida feral, detector de enemigos, icono de minimapa y ventana de ajustes.

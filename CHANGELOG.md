# Changelog

Formato basado en [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/) y versionado [SemVer](https://semver.org/lang/es/).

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

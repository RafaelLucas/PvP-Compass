# PvP Compass

Addon de PvP para **todas las clases** de **WoW Forever** (guerrero, paladín, cazador, pícaro, sacerdote, chamán, mago, brujo y druida feral): te dice qué pulsar, avisa de los enemigos cercanos y guarda tu historial de combates y campos de batalla.

> **Estado:** en pruebas. Forever limita lo que un addon puede leer en combate y parte del código se ha escrito sin poder ejecutarlo en el cliente real. Si algo falla, abre un *issue* con la salida de `/pvpc debug`.

## Qué hace

- **Panel de acción:** un icono con la siguiente acción según tu clase, forma, sigilo, alcance, puntos de combo y cooldowns, con su nombre, la tecla asignada y los puntos de combo debajo. El borde cambia de color en sigilo.
- **Enemigos cercanos:** lista de jugadores enemigos (por placas de nombre) con clase, nombre y nivel. Avisa en pantalla cuando uno aparece (icono y color de clase, nombre completo, nivel y hermandad) o cuando te targetea ("TE ESTÁ TARGETEANDO" y quién es). Cada aviso se puede desactivar. Un clic sobre un nombre lo marca con la calavera del juego.
- **Rol del enemigo:** un icono de tanque, sanador o DPS encima de la placa de cada jugador enemigo y en la lista de enemigos cercanos, para saber a quién atacar primero. El sanador se ve grande y con brillo verde. Si el rol es una suposición por la clase sale atenuado y con "?"; pasa a seguro cuando se ve una pista de talento (por ejemplo, Forma de las Sombras o Presteza de la naturaleza). Se recuerda 60 días y se quita en Ajustes > Enemigos. Su posición (encima del nombre, a la izquierda o a la derecha de la barra de vida) se elige en Ajustes > Enemigos sobre una placa de ejemplo, y se afina arrastrando el icono o con las barras Posición X y Posición Y.
- **Aviso de poción:** con poca vida aparece "¡Tómate la Poti!" con el icono de la poción de vida a cada lado y tu porcentaje de vida debajo. Tiene prioridad sobre los avisos de enemigos. El límite de vida se ajusta en Ajustes > Poción.
- **Anuncio en hermandad (opcional):** cada victoria se anuncia con tu nombre completo y tu nivel, por ejemplo `Uiss Sorry (nivel 38) ha matado a Usoo Lala (Cazador, nivel 34)`.
- **Ranking PvP de hermandad:** podio Top 5 y tabla con Total, Mundo, BG, cada campo de batalla, Muertes, K/D y % de victorias, de siempre, del mes o de la semana, con filtro por clase. Los datos se comparten solos con los miembros de la hermandad que tengan el addon y se reenvían entre ellos, así que aparecen todos aunque no estén conectados. Solo salen quienes usan PvP Compass.
- **Historial de combates:** tabla ordenable con el nombre completo del oponente, nivel, clase, hermandad, victorias, derrotas, porcentaje y último combate.
- **Campos de batalla:** resumen global con porcentaje y una fila por campo.
- **Calaveras en el mapa:** verde por victoria y roja por derrota, con tooltip de rival, método y fecha. Puedes ocultar cada resultado por separado y filtrar por periodo; también se proyectan en mapas superiores.
- Icono de minimapa y ventana de ajustes con el aspecto nativo de WoW, organizada por categorías (General, Panel de acción, Enemigos, Poción, Mapa, Historial y Hechizos), en español o inglés. Pasa el ratón por una opción para ver qué hace. En General están los botones para abrir el historial, desbloquear o bloquear los paneles (panel de acción, lista de enemigos y avisos) y restablecer sus posiciones.

## Pruebas

El addon se puede probar fuera del juego con un WoW simulado (Node.js):

```
cd tests
npm install
npm test
```

## Instalación

1. Descarga el zip de la última [release](../../releases) o clona el repositorio.
2. Copia la carpeta `PvPCompass` (la que contiene `PvPCompass.toc`) en:
   `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns`
3. Entra al juego y escribe `/pvpc`.

## Comandos

| Comando | Qué hace |
|---|---|
| `/pvpc` | Abre los ajustes |
| `/pvpc unlock` · `/pvpc lock` | Mueve o fija los paneles |
| `/pvpc icono` | Muestra u oculta el panel de acción |
| `/pvpc historial` | Abre el historial (también Ctrl + clic en el minimapa) |
| `/pvpc bg` | Abre el historial en la pestaña de campos de batalla |
| `/pvpc ranking` | Abre el ranking PvP de la hermandad (también Alt + clic en el minimapa) |
| `/pvpc marcar` | Prueba el marcado con calavera sobre tu objetivo |
| `/pvpc poti` | Muestra el aviso de poción para comprobar que se ve |
| `/pvpc roles` | *(temporal)* Durante 2 minutos comprueba qué datos de los enemigos deja leer el juego (para mejorar la deducción de roles en campos de batalla) |
| `/pvpc reset` | Restablece las posiciones |
| `/pvpc en` · `/pvpc es` | Cambia el idioma a inglés o español (recarga la interfaz) |
| `/pvpc rolestest` | *(temporal)* Durante 60 s pone el icono de rol en todas las placas, también las de PNJ, para comprobar que se ve |
| `/pvpc debug` | Diagnóstico: hechizos, estado, mapa, iconos de rol y datos guardados |

## Limitaciones conocidas

- Forever limita la información de combate disponible para los addons. Las victorias se reconocen por `PARTY_KILL` si tú o tu mascota dan el golpe final, por el aviso de muerte honorable o al detectar muerto a un enemigo con quien peleabas. Las derrotas se registran al morir solo si se puede atribuir la muerte con suficiente confianza a un enemigo reciente; en casos ambiguos no se asignan a un rival.
- Si el cliente no carga las variables guardadas al entrar, el historial y los ajustes se reinician en cada sesión (`/pvpc debug` lo indica).
- La posición de la calavera es la tuya al detectar el resultado, no la del oponente. Se muestran hasta 100 marcas recientes en el mapa abierto; el filtro de periodo y los filtros de victorias/derrotas pueden ocultarlas.
- El ranking de hermandad solo incluye a quien tiene PvP Compass y cuenta lo que el addon detecta (golpes finales y muertes honorables atribuidas), no el contador de muertes honorables del juego. Cada jugador guarda sus propios números: no hay protección contra quien edite sus archivos guardados.
- El rol del enemigo es una deducción: sin pistas, un sacerdote, paladín, chamán o druida sale como "sanador posible" y un guerrero como "DPS posible". Las formas y actitudes que tiene cualquiera de esa clase (felina, oso, actitud defensiva, Furia recta) solo dan un rol posible. Los lanzamientos de los enemigos no se usan porque el juego los oculta.
- Las sugerencias no tienen en cuenta la energía, la ira ni el maná: si no llega el recurso, el icono aparece en gris.
- "Borrar combates" en el historial también borra las calaveras del mapa.

## Licencia

[MIT](LICENSE)

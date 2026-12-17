# PvP Compass

Addon de PvP para **todas las clases** de **WoW Forever** (guerrero, paladín, cazador, pícaro, sacerdote, chamán, mago, brujo y druida feral): te dice qué pulsar, avisa de los enemigos cercanos y guarda tu historial de combates y campos de batalla.

> **Estado:** en pruebas. Forever limita lo que un addon puede leer en combate y parte del código se ha escrito sin poder ejecutarlo en el cliente real. Si algo falla, abre un *issue* con la salida de `/pvpc debug`.

## Qué hace

- **Panel de acción:** un icono con la siguiente acción según tu clase, forma, sigilo, alcance, puntos de combo y cooldowns, con su nombre, la tecla asignada y los puntos de combo debajo. El borde cambia de color en sigilo.
- **Enemigos cercanos:** lista de jugadores enemigos (por placas de nombre) con clase, nombre y nivel. Avisa cuando uno aparece o cuando te targetea (cada aviso se puede desactivar). Un clic sobre un nombre lo marca con la calavera del juego.
- **Anuncio en hermandad (opcional):** cada victoria se anuncia con tu nombre completo y tu nivel, por ejemplo `Uiss Sorry (nivel 38) ha matado a Usoo Lala (Cazador, nivel 34)`.
- **Historial de combates:** tabla ordenable con el nombre completo del oponente, nivel, clase, hermandad, victorias, derrotas, porcentaje y último combate.
- **Campos de batalla:** resumen global con porcentaje y una fila por campo.
- **Calaveras en el mapa:** verde por victoria y roja por derrota, con tooltip de rival, método y fecha. Puedes ocultar cada resultado por separado y filtrar por periodo; también se proyectan en mapas superiores.
- Icono de minimapa y ventana de ajustes con el aspecto nativo de WoW, organizada por categorías (General, Panel de acción, Enemigos, Poción, Mapa, Historial y Hechizos), en español o inglés. Pasa el ratón por una opción para ver qué hace.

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
| `/pvpc marcar` | Prueba el marcado con calavera sobre tu objetivo |
| `/pvpc reset` | Restablece las posiciones |
| `/pvpc en` · `/pvpc es` | Cambia el idioma a inglés o español (recarga la interfaz) |
| `/pvpc debug` | Diagnóstico: hechizos, estado, mapa y datos guardados |

## Limitaciones conocidas

- Forever limita la información de combate disponible para los addons. Las victorias se reconocen por `PARTY_KILL` si tú o tu mascota dan el golpe final, por el aviso de muerte honorable o al detectar muerto a un enemigo con quien peleabas. Las derrotas se registran al morir solo si se puede atribuir la muerte con suficiente confianza a un enemigo reciente; en casos ambiguos no se asignan a un rival.
- Si el cliente no carga las variables guardadas al entrar, el historial y los ajustes se reinician en cada sesión (`/pvpc debug` lo indica).
- La posición de la calavera es la tuya al detectar el resultado, no la del oponente. Se muestran hasta 100 marcas recientes en el mapa abierto; el filtro de periodo y los filtros de victorias/derrotas pueden ocultarlas.
- Las sugerencias no tienen en cuenta la energía, la ira ni el maná: si no llega el recurso, el icono aparece en gris.
- "Borrar combates" en el historial también borra las calaveras del mapa.

## Licencia

[MIT](LICENSE)

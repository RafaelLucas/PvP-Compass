<p align="center"><img src="docs/logo.png" width="160" alt="PvP Compass"></p>

# PvP Compass

Addon de PvP para **druida feral** en **WoW Forever**: te dice qué pulsar, avisa de los enemigos cercanos y guarda tu historial de combates y campos de batalla.

> **Estado:** en pruebas. Forever limita lo que un addon puede leer en combate y parte del código se ha escrito sin poder ejecutarlo en el cliente real. Si algo falla, abre un *issue* con la salida de `/pvpc debug`.

## Qué hace

- **Panel de acción:** un icono con la siguiente acción según tu forma, sigilo, energía, puntos de combo y cooldowns, con su nombre, la tecla asignada y los puntos de combo debajo. El borde cambia de color en sigilo.
- **Enemigos cercanos:** lista de jugadores enemigos (por placas de nombre) con clase, nombre y nivel. Avisa cuando uno aparece o cuando te targetea. Un clic sobre un nombre lo marca con la calavera del juego.
- **Historial de combates:** tabla ordenable con oponente, nivel, clase, hermandad, victorias, derrotas, porcentaje y último combate.
- **Campos de batalla:** resumen global con porcentaje y una fila por campo.
- **Calaveras en el mapa:** verde si ganas, roja si mueres, en el punto donde acabó el combate.
- Icono de minimapa y ventana de ajustes.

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
| `/pvpc debug` | Diagnóstico: hechizos, estado, mapa y datos guardados |

## Limitaciones conocidas

- Forever oculta casteos, bufos y cooldowns enemigos en combate y cierra el registro de combate a los addons. Por eso las victorias y derrotas se **estiman**: derrota por tu muerte atribuida al enemigo con el que peleabas, victoria por el aviso de muerte honorable o por ver muerto al enemigo.
- Si el cliente no carga las variables guardadas al entrar, el historial y los ajustes se reinician en cada sesión (`/pvpc debug` lo indica).
- La posición de la calavera del mapa es la tuya al terminar el combate, no la del oponente, y solo se ve en el mapa de la zona donde ocurrió.
- Solo druida feral por ahora.

## Licencia

[MIT](LICENSE)

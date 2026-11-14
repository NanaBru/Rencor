# Rencor

Juego narrativo de terror psicológico en primera persona, hecho con **Godot 4.7.2** (renderer GL Compatibility). Código, comentarios y docs en español.

Antes de trabajar, leer `docs/README.md`. Ahí está el índice de arquitectura, narrativa, estado técnico y changelog.

- Después de un cambio importante, agregar una entrada en `docs/changelog.md` y actualizar el doc que corresponda.
- El guion completo está en `guion.md`; el resumen y el estado de cada escena, en `docs/narrativa.md`.
- **Los diálogos se escriben en `dialogos/guion.json`** (formato en `docs/dialogos.md`). Los IDs de línea nunca se renumeran porque el doblaje depende de ellos. El editor visual está en `tools/editor_dialogos/index.html`.
- Los `.tscn` de `scenes/levels/` pesan entre 4 y 29 MB. No leerlos enteros: buscar con grep.
- Logs de Godot: `%APPDATA%\Godot\app_userdata\Rencor\logs\`.
- Ejecutable de Godot: `C:\Users\nana\Desktop\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe` (la ruta del escritorio es una carpeta; la versión `_console` muestra la salida en la terminal).
- Para correr el juego con ventana desde la terminal, `--windowed` no alcanza porque el proyecto usa pantalla completa exclusiva: crear un `override.cfg` temporal en la raíz con `[display]` `window/size/mode=0` y borrarlo al terminar.
- El jugador (y Lucas en la calle) se mueve con captura de movimiento más ajustes por código (`scripts/player/cuerpo_procedural.gd`); se prueba en `scenes/pruebas/prueba_jugador.tscn`. Las animaciones (`models/animaciones/`) las genera `tools/mocap/importar_mocap.gd` a partir de los BVH de 100STYLE (CC BY 4.0: va en los créditos, ver `docs/creditos.md`).
- Los modelos de Mateo, Valeria y Lucas (`models/characters/protas/<nombre>/<nombre>.glb`) los genera `tools/personajes/crear_personaje.py` en Blender 5.2 (`C:\Program Files\Blender Foundation\Blender 5.2\blender.exe`) con la extensión MPFB. Si se regenera uno, hay que volver a correr el importador de animaciones. Para revisarlos en el motor: `tools/personajes/foto_personajes.gd` (necesita ventana).
- Los gestos de los diálogos (`"animacion": "gestos/..."`) se arman por código en `scripts/characters/gestos.gd`. Los sonidos nuevos (pasos, ambientes, piano) también se generan por código, sin archivos.
- `scenes/levels/calle.tscn` (escena 2) **se genera** con `tools/construir_calle/construir_calle.tscn`. Los cambios de geometría van en el constructor; regenerarla pisa lo que se haya tocado a mano en el editor.
- Todo recurso de terceros (modelo, sonido, textura, animación) se anota en `docs/creditos.md` con autor y licencia el mismo día que entra. Nada con licencia no comercial ni sin origen conocido. La hoja de ruta está en `docs/pendientes.md`.
- Rendimiento en GL Compatibility: evitar OmniLight con sombra (seis pasadas cada una). Cada objeto recibe como mucho 8 luces, así que hay que partir las mallas largas.

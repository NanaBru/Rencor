# Rencor

Juego narrativo de terror psicológico en primera persona, hecho con **Godot 4.7.2** (renderer GL Compatibility). Código, comentarios y docs en español.

Antes de trabajar, leer `docs/README.md`. Ahí está el índice de arquitectura, narrativa, estado técnico y changelog.

- Después de un cambio importante, agregar una entrada en `docs/changelog.md` y actualizar el doc que corresponda.
- El guion completo está en `guion.md`; el resumen y el estado de cada escena, en `docs/narrativa.md`.
- **Los diálogos se escriben en `dialogos/guion.json`** (formato en `docs/dialogos.md`). Los IDs de línea nunca se renumeran porque el doblaje depende de ellos. El editor visual está en `tools/editor_dialogos/index.html`.
- Los `.tscn` de `scenes/levels/` pesan entre 4 y 29 MB. No leerlos enteros: buscar con grep.
- Logs de Godot: `%APPDATA%\Godot\app_userdata\Rencor\logs\`.
- Ejecutable de Godot: `C:\Users\nana\Desktop\Godot_v4.7.2-stable_win64.exe`.

# Estado técnico

Última revisión: 2026-10-24, con Godot 4.7.2 stable.

## Migración 4.5 → 4.7

- `project.godot` ya dice `"4.7"`. Las escenas guardadas en 4.7 usan el formato nuevo (`unique_id=` en los nodos, sin `load_steps`).
- La consola **no muestra ningún `ERROR` ni `SCRIPT ERROR`**. Todo lo que aparece son `WARNING`; los logs están en `%APPDATA%\Godot\app_userdata\Rencor\logs\`.

## Warnings de consola

### 1. `ext_resource, invalid UID … using text path instead` (≈246 recursos únicos) — ✅ resuelto el 2026-10-24

Las escenas se re-guardaron en el editor y la escena de prueba se corrigió con un script. Cargando los 4 niveles ya no aparece ningún warning de UID.

| Escena | Cantidad |
|---|---|
| `escuela_por_dentro.tscn` | 114 |
| `casa.tscn` | 51 |
| `patio_escuela.tscn` | 43 |
| `estacion_de_tren.tscn` | 38 |

- **Causa**: las escenas (guardadas por última vez alrededor del 14/6) referencian texturas, modelos y audio por un UID que ya no coincide con el de su archivo `.import`. Esos `.import` se regeneraron el 27/6, con UIDs nuevos.
- **Gravedad**: el juego no se rompe. Godot cae a la ruta de texto y carga bien, porque ningún archivo falta. Pero ensucia la consola y, si algún día se mueve o renombra un asset, la referencia se rompe.
- **Arreglo**:
  - **Opción A**: abrir cada nivel en el editor y guardarlo (Ctrl+S); Godot reescribe los UIDs correctos.
  - **Opción B**: un script que reemplace en cada `.tscn` el UID viejo por el del `.import` correspondiente.
- Los "GDScript backtrace" que aparecen junto a estos warnings **no son errores aparte**: solo indican que la carga se disparó desde `Puerta Casa.gd` o `puerta del tren.gd` → `fade_out`, al cambiar de escena.

### 2. `AnimationMixer (at: estacion_de_tren.tscn): 'Take 001', couldn't resolve track: …Skeleton3D:Female…/Male…` — ✅ resuelto el 2026-10-24

- **Causa real**: el modelo `people_at_restaurant_street.glb` está dos veces en la escena. En el tren (`Sketchfab_Scene2`) están los 10 NPCs. En el andén (`Sketchfab_Scene`) se borraron 4 (`Object_1217`, `1251`, `1183`, `1115`), pero la animación `Take 001` del andén (`Animation_3kknu`) seguía teniendo sus 102 pistas.
- **Arreglo**: se eliminaron esas 102 pistas y se renumeraron las demás. Quedan 165. Los NPCs que quedan se siguen moviendo igual y ya no sale ningún warning.

Diagnóstico original (era incorrecto):

- **Causa**: las animaciones de los NPCs de Sketchfab en la estación apuntan a huesos con nombres que el esqueleto importado ya no tiene. Probablemente el importador de 4.7 los renombró o reimportó el modelo de otra manera.
- **Efecto**: esos huesos no se animan, así que los NPCs pueden quedar rígidos o en T-pose parcial.
- **Arreglo**: revisar en el editor si los NPCs se ven bien. Si no, reimportar el `.glb` o volver a mapear las pistas (`Animation → Edit tracks`). Si los NPCs se ven bien, se puede ignorar o desactivar el warning en Project Settings.

### 3. `SSIL is only available when using the Forward+ renderer` / `Volumetric fog is only available when using the Forward+ renderer` {#renderer} — ✅ resuelto el 2026-10-24

**Decisión**: el proyecto se queda en **GL Compatibility**, porque Forward+ pide demasiada GPU. Se quitaron SSIL y la niebla volumétrica; queda solo la niebla normal (`fog_enabled`), que ya estaba activa en los 4 niveles.

Diagnóstico original:

- **Causa**: los `WorldEnvironment` tienen `ssil_enabled = true` (`casa.tscn`) y `volumetric_fog_enabled = true` (`estacion_de_tren.tscn`, `patio_escuela.tscn`), pero el proyecto usa **GL Compatibility**.
- **Efecto**: **la niebla volumétrica no se ve**, y para la atmósfera del guion importa mucho (niebla baja, escuela). El SSIL tampoco funciona.
- **Decisión pendiente**:
  - **Pasar a Forward+**: más calidad visual y niebla volumétrica, pero exige más GPU (el equipo de desarrollo tiene una AMD Radeon integrada).
  - **Quedarse en Compatibility**: desactivar SSIL y la niebla volumétrica, y usar en su lugar la niebla normal (`fog_enabled`) o una niebla de profundidad, que sí funcionan.

## Bugs y detalles encontrados al leer el código

1. **El menú arranca en la estación** (`ESCENA_INICIO` en `menu_principal.gd`), salteándose `casa.tscn`. ¿Es a propósito para testear?
2. **ESC no cierra la pausa**: con el árbol pausado, `_unhandled_input` del jugador no corre, así que solo se puede salir con el botón Reanudar.
3. **"Continuar" hace lo mismo que "Jugar"**: no hay sistema de guardado.
4. `menu_principal.gd` → `_fade_out()` devuelve `tw.finished` después de haberlo esperado. Funciona, pero no tiene sentido; puede devolver `void`.
5. `jugador.gd` → `_ready()` decide si hacer fade in comparando el nombre de la escena con `"Casa"`. Si se renombra el nodo raíz, el despertar se rompe.
6. **Scripts duplicados**: 5 scripts de puertas para 2 lógicas.
7. **Scripts que no son de UI en `scripts/ui/`**: tren, luces y puertas.
8. `project.godot` tiene `movie_writer/movie_file` apuntando a `C:/Users/nahum/...`, una ruta de otra PC.
9. `juegos_multijugador_gratis_dos_laptops.md` en la raíz tiene **el mismo texto que `guion.md`** (creado el 24/10). Revisar si sobra.
10. ~~Git no estaba instalado en esta PC.~~ ✅ Se instaló el 2026-10-24 (Git 2.56 + LFS).
11. En `scenes/levels/` hay `estacion_de_tren.tscn.bak` (30/5, versionado en git) y `estacion_de_tren.tscn.corrupted` (27/6, sin versionar). Son copias viejas; revisar si se pueden borrar.

## Rendimiento

- Las escenas `.tscn` son enormes (`escuela_por_dentro` pesa 29 MB) porque tienen embebidos los modelos de Sketchfab y sus materiales. Funciona, pero hace lentos el editor y git. A futuro conviene instanciar los `.glb` en vez de embeberlos.

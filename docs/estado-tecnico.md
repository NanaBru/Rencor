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

1. ~~El menú arrancaba en la estación.~~ ✅ Desde el 2026-10-24 arranca en `oficina.tscn`.
2. ~~**ESC no cierra la pausa**.~~ ✅ 2026-11-03: el menú de pausa nuevo reanuda con Esc.
3. ~~**"Continuar" hace lo mismo que "Jugar"**.~~ ✅ 2026-11-03: se sacó del menú hasta que haya partidas guardadas.
4. ~~`menu_principal.gd` → `_fade_out()` devolvía `tw.finished` después de haberlo esperado.~~ ✅ 2026-11-03: el menú se rehízo.
5. `jugador.gd` → `_ready()` decide si hacer fade in comparando el nombre de la escena con `"Casa"`. Si se renombra el nodo raíz, el despertar se rompe.
6. **Scripts duplicados**: 5 scripts de puertas para 2 lógicas.
7. **Scripts que no son de UI en `scripts/ui/`**: tren, luces y puertas.
8. `project.godot` tiene `movie_writer/movie_file` apuntando a `C:/Users/nahum/...`, una ruta de otra PC.
9. `juegos_multijugador_gratis_dos_laptops.md` en la raíz tiene **el mismo texto que `guion.md`** (creado el 24/10). Revisar si sobra.
10. ~~Git no estaba instalado en esta PC.~~ ✅ Se instaló el 2026-10-24 (Git 2.56 + LFS).
11. En `scenes/levels/` hay `estacion_de_tren.tscn.bak` (30/5, versionado en git) y `estacion_de_tren.tscn.corrupted` (27/6, sin versionar). Son copias viejas; revisar si se pueden borrar.
12. (2026-10-30) **El despertar se puede interrumpir**: `animacion_despertar()` llama a `fade_in(2.0)` sin `await`, y `fade_in` pone `is_transitioning = false` al terminar. A los ~3 s el jugador ya se puede mover y mirar, pero el tween lo sigue moviendo hasta los ~6 s. El cuerpo procedural queda oculto hasta que termina el tween.
13. (2026-10-30) **Sin interpolación de física y con VSync apagado**: el jugador se mueve a 60 Hz (física) y la pantalla dibuja a 100–400 fps, así que la cámara avanza a saltitos muy chicos en monitores rápidos. Se arreglaría activando `physics/common/physics_interpolation`, pero hay que acomodar la cámara (que gira con el mouse fuera de la física).
14. (2026-10-30) En un `.tscn` escrito a mano, las exportaciones de tipo nodo (`@export var camara: Camera3D`) necesitan `node_paths=PackedStringArray("camara")` en el encabezado del nodo; si no, quedan en `null` sin avisar.
15. (2026-11-04, arreglado) **Rodillas para atrás**: en la primera versión del cuerpo con captura de movimiento, la IK de las piernas tomaba hacia dónde apunta la rodilla de la animación. Con la pierna casi derecha esa dirección es casi nula y la rodilla podía doblarse para cualquier lado, incluso para atrás (el jugador lo vio en la escena de prueba). Ahora se le suma la dirección de la punta del pie. El contador `rodillas_al_reves` de `cuerpo_procedural.gd` sirve para verificarlo en pruebas automáticas.
16. ~~(2026-11-04) **El modelo de Lucas (`amigo.glb`) tenía el esqueleto mal armado**~~ ✅ 2026-11-14: Lucas se rehizo con MPFB y `amigo.glb` se borró. Lo que pasaba (rig automático de Tripo): la articulación de la cadera derecha está ~4 cm más atrás que la izquierda y las manos tienen un solo dedo. Se nota poco en Lucas, pero por eso el jugador dejó de usarlo (ahora es `mateo.glb`). Si algún día se rehace a Lucas, se puede usar el mismo camino que con Mateo (MPFB + rig `mixamo`).
17. (2026-11-04) **Para leer la pose que deja un `SkeletonModifier3D`** hay que hacerlo desde adentro del modificador: desde afuera, `get_bone_global_pose()` devuelve la pose sin modificar.
18. (2026-11-14, arreglado) **"The axis must be normalized"** en `cuerpo_procedural.gd`: la normal del piso de cada pie se interpolaba con `Vector3.slerp`, que arma un eje de giro con el producto cruz y falla cuando las dos normales son casi iguales. Ahora es `lerp().normalized()`.
19. (2026-11-14) **Los niveles hechos a mano casi no tienen colisiones** fuera del piso (la casa, los baños, el aula y los muebles de la escuela). Por eso los rayos no sirven para ubicar cosas: los scripts usan coordenadas. Para encontrarlas sirve generar colisiones temporales (`create_trimesh_collision`) en un script de prueba y tirar rayos desde la cámara a un píxel.
20. (2026-11-14) **Probar sin pantalla**: con `--headless` no hay render, así que `FotoVieja.sacar()` devuelve `null` y el motor avisa `Parameter "t" is null`. Es esperable. Las pruebas visuales usan ventana con un `override.cfg` temporal.

## Rendimiento

- Las escenas `.tscn` son enormes (`escuela_por_dentro` pesa 29 MB) porque tienen embebidos los modelos de Sketchfab y sus materiales. Funciona, pero hace lentos el editor y git. A futuro conviene instanciar los `.glb` en vez de embeberlos.
- El cuerpo del jugador (61.000 vértices) se deforma dos veces en primera persona: la malla visible y la copia que solo da sombra. En la escena de prueba anda a 300+ fps con la AMD integrada. El cálculo procedural cuesta ~0,2 ms por frame. Si hiciera falta, la copia de la sombra podría usar un LOD más bajo.

# Arquitectura

Última revisión: 2026-10-24.

## Motor y configuración

- **Godot 4.7.2** (`config/features = "4.7"`). El proyecto venía de 4.5 y se migró a 4.7; ver [estado-tecnico.md](estado-tecnico.md).
- **Renderer: GL Compatibility** (`rendering/renderer/rendering_method`). Importa porque varios efectos (SSIL, niebla volumétrica) solo funcionan en Forward+. Ver [estado-tecnico.md](estado-tecnico.md#renderer).
- Ventana en pantalla completa exclusiva (`window/size/mode=3`) y VSync desactivado.
- Occlusion culling activado.
- Importador de Blender desactivado: los modelos entran como `.glb` / `.fbx`.
- Assets pesados (png, jpg, glb, fbx, mp3, avi) en **Git LFS** (`.gitattributes`).

## Escena principal y flujo del juego

```
menu_principal.tscn
   │  Jugar / Continuar  (ESCENA_INICIO en menu_principal.gd)
   ▼
oficina.tscn ──(PuertaSalida)──▶ casa.tscn ──(Puerta Casa.gd)──▶ estacion_de_tren.tscn
   ──(puerta del tren)──▶ patio_escuela.tscn ──(Puerta Casa.gd)──▶ escuela_por_dentro.tscn  (ahí ocurre el final)
```

Todos los cambios de escena pasan por la pantalla de carga (`Cargador`).

- Orden confirmado con el equipo (2026-10-24): **oficina → casa → estación → escuela por fuera → escuela por dentro**. El final pasa en la escuela por dentro.
- En `oficina.tscn`, `PuertaSalida` es un StaticBody3D (capa 4, grupo `door`, script `Puerta Casa.gd`) con solo una caja de colisión. Hay que moverlo encima de la puerta real de la oficina.
- `scenes/ui/preuva del jugador.tscn` es una escena de pruebas.

## Carpetas

| Carpeta | Contenido |
|---|---|
| `scenes/levels/` | Niveles: `casa`, `estacion_de_tren`, `patio_escuela`, `escuela_por_dentro`. Son muy pesados (4–29 MB) porque tienen los modelos importados embebidos. |
| `scenes/characters/` | `jugador.tscn`. |
| `scenes/props/` | `linterna.tscn` (objeto recogible). |
| `scenes/ui/` | Menú principal, menú de pausa, label de FPS y la escena de prueba. |
| `scripts/player/` | `jugador.gd`. |
| `scripts/levels/` | `casa.gd`. |
| `scripts/ui/` | UI, pero también scripts que no son de UI: luces, tren y puertas. |
| `models/` | Modelos por zona (`modelos organizados/casa`, `Escuela`, `via del tren`, `accesorios`…) y personajes (`characters/`). |
| `textures/`, `materials/`, `audio/sfx/`, `videos/` | Assets. |
| `juego html/` | Export web (no forma parte del proyecto Godot). |

## Personajes (modelos)

`models/characters/protas/amigo con animaciones y textura/amigo.glb` (Lucas) es el único modelo con animaciones. Está en `casa.tscn` como nodo `amigo`. Al arrancar la escena, `casa.gd` le reproduce `Waiting_Idle` en loop (con `animar_lucas(nombre)`, que sirve para cualquier animación de la tabla). Animaciones que trae:

| Animación | Duración | Uso posible |
|---|---|---|
| `CharacterArmature\|Idle_Pose` | 0.03 s (pose fija) | Parado |
| `CharacterArmature\|Waiting_Idle` | 14.35 s | Esperando |
| `CharacterArmature\|Walking` | 1.03 s | Caminar / acompañar |
| `CharacterArmature\|Thoughtful_Head_Nod` | 2.93 s | Asentir mientras habla |
| `CharacterArmature\|Pointing_Forward` | 4.7 s | Señalar (por ejemplo, la escuela) |
| `CharacterArmature\|Dismissing_Gesture` | 2.23 s | Gesto de "dejalo" |
| `CharacterArmature\|Angry_Gesture` | 3.27 s | Enojo (confesión) |
| `CharacterArmature\|Closing` | 6.18 s | ¿Cierre o despedida? |

- Ninguna tiene loop activado. `Walking` y `Waiting_Idle` necesitan loop: se activa en el import (Advanced Import → Animation → Loop Mode) o por código.
- `amigo/amigo.glb`, `amigo/amigaso.glb` y `admigo con animaciones prueba mixamo/Untitled.fbx` **no tienen animaciones**.

## Autoload

`GameManager` (`scripts/ui/GameManager.gd`) guarda el estado global:

- `has_flashlight`: si el jugador ya recogió la linterna. Se resetea al pulsar Jugar y al volver al menú.
- `mouse_sensitivity`: la cambian los menús de opciones y la lee el jugador.

`Cargador` (`scripts/ui/cargador_escenas.gd`) es la pantalla de carga:

- **Regla: cambiar de escena siempre con `Cargador.cambiar_escena("res://...")`**, nunca con `get_tree().change_scene_to_file`.
- Muestra un fondo negro con una barra de progreso y carga la escena en un hilo con `ResourceLoader.load_threaded_request`.
- Cuando termina, cambia de escena y se oculta. No hace fundido propio porque cada escena (jugador y menú) ya arranca negra y hace su propio fade in.
- Va en el layer 99, por debajo del menú debug.

`DebugMenu` (`scripts/debug/menu_debug.gd`) — **TEMPORAL**:

- Se abre y se cierra con **F1** desde cualquier escena (Esc también lo cierra). Pausa el juego mientras está abierto.
- Lista solo los `.tscn` de `scenes/levels/`: si se agrega un nivel nuevo, aparece sin tocar nada.
- Trae un botón al menú principal, otro para recargar la escena actual y un check para tener la linterna.
- Solo funciona en builds de debug.
- Para sacarlo: borrar la línea `DebugMenu` de `[autoload]` en `project.godot` y la carpeta `scripts/debug/`.

## Jugador (`scenes/characters/jugador.tscn` + `scripts/player/jugador.gd`)

- `CharacterBody3D` en primera persona: WASD, mouse para mirar (con límite de ±70° en vertical), espacio para saltar.
- `Camera3D/SpotLight3D` es la linterna. Se enciende con **F**, solo si `GameManager.has_flashlight`.
- `Camera3D/RayCast3D` (3 m, máscara de colisión 12) detecta objetos interactuables.
- `CanvasLayer` contiene la mira (`+`), el label de interacción, el `FadeRect` para fundidos y el contador de FPS.
- `is_transitioning` bloquea input y movimiento durante fundidos y cinemáticas.
- **Fundidos**: `fade_out()` pone `is_transitioning = true`; `fade_in()` lo vuelve a `false`. Al entrar a cualquier escena que no sea `Casa`, el jugador hace un fade in automático.
- **Animación de despertar**: `animacion_despertar()` (tweens con posiciones fijas de la cama en `casa.tscn`). La llama `scripts/levels/casa.gd` en `_ready`.
- **Pausa**: ESC instancia `menu_pausa.tscn` como hijo del jugador, con `PROCESS_MODE_ALWAYS`, y pausa el árbol. Al reanudar, el menú emite `on_resume`.

## Sistema de interacción

En cada frame de física, `check_interaction()` mira qué toca el raycast y sube por los padres del collider hasta encontrar algo que reconozca:

1. **Grupo `flashlight`**: muestra "Presiona E para recoger linterna" y, con E, llama a `recoger_linterna()`.
2. **Cualquier nodo con `get_interaction_text()`**: muestra ese texto y, con E, reproduce `DoorSound` y hace `await target.interact(jugador)`.

Para crear un interactuable nuevo basta un script con `get_interaction_text() -> String` e `interact(player)`.

Puertas actuales (`scripts/ui/Puertas/`):

| Script | Qué hace | Export |
|---|---|---|
| `Puerta Casa.gd` | fade out y cambia de escena | `scene_to_load` |
| `puerta del tren.gd` | ídem, con otro texto | `scene_to_load` |
| `puerta casa cuarto.gd` | fade out, teletransporta dentro de la misma escena y fade in | `target_position: Node3D` |
| `Escuela Entrar.gd` / `Escuela salir.gd` | ídem, con otro texto | `target_position: Node3D` |

Estos cinco scripts son en realidad dos lógicas repetidas; se podrían unificar en dos scripts con el texto como export.

## Otros scripts

| Script | Dónde | Qué hace |
|---|---|---|
| `subway_car_001.gd` | Tren de la estación | El tren pasa rápido (con vibración), reaparece, llega lento a la estación, abre las puertas en 10 s y activa `BotonTren`. |
| `omni_light_3d_3.gd` | Luces de la estación | Parpadeo errático (caídas de tensión). |
| `luz de la calle.gd` | SpotLight | Configura una luz de calle amarilla de sodio. |
| `linterna.gd` | Prop de la linterna | Se elimina si ya se recogió. |
| `Contador FPS.gd` | `LabelFPS.tscn` | Muestra FPS, RAM, VRAM y tiempo de CPU. |
| `menu_principal.gd` | Menú | Fundidos, título animado, subtítulo que parpadea, opciones (volumen y sensibilidad). "Continuar" todavía no tiene sistema de guardado. |
| `menu_pausa.gd` | Pausa | Reanudar, opciones, volver al menú, salir. |

## Input (`project.godot`)

| Acción | Tecla |
|---|---|
| `move_forward/back/left/right` | W / S / A / D (teclas físicas) |
| `jump` | Espacio |
| `interact` | E |
| `toggle_flash` | F |
| `pause` | Esc |

Grupos globales: `flashlight`, `door`, `interactable`.

# Arquitectura

Última revisión: 2026-11-03.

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
   │  Nueva partida  (ESCENA_INICIO en menu_principal.gd)
   ▼
oficina.tscn ──(PuertaSalida)──▶ casa.tscn ──(Puerta Casa.gd)──▶ calle.tscn
   ──(escalera del subte)──▶ estacion_de_tren.tscn ──(puerta del tren)──▶ tren.tscn
   ──(bajar por la puerta)──▶ patio_escuela.tscn ──(Puerta Casa.gd)──▶ escuela_por_dentro.tscn  (ahí ocurre el final)
```

Todos los cambios de escena pasan por la pantalla de carga (`Cargador`).

- Orden confirmado con el equipo (2026-10-24): **oficina → casa → estación → escuela por fuera → escuela por dentro**. El final pasa en la escuela por dentro. Desde el 2026-11-03, entre la estación y el patio está el **interior del tren** (`tren.tscn`, ver [abajo](#escena-del-tren-trentscn)), y entre la casa y la estación, **la calle** (`calle.tscn`, escena 2: el edificio de Mateo y el camino al subte, ver [abajo](#calle-calletscn)).
- En `oficina.tscn`, `PuertaSalida` es un StaticBody3D (capa 4, grupo `door`, script `Puerta Casa.gd`) con solo una caja de colisión. Hay que moverlo encima de la puerta real de la oficina. Arranca **bloqueada** y la desbloquea el final del monólogo (`DialogoMonologo`, ver [dialogos.md](dialogos.md#dónde-se-usa)).
- `scenes/ui/preuva del jugador.tscn` es una escena de pruebas vieja. La escena de prueba del jugador nueva es `scenes/pruebas/prueba_jugador.tscn` (ver [abajo](#escena-de-prueba-del-jugador)).

## Carpetas

| Carpeta | Contenido |
|---|---|
| `scenes/levels/` | Niveles: `oficina`, `casa`, `estacion_de_tren`, `tren`, `patio_escuela`, `escuela_por_dentro`. Casi todos son muy pesados (4–29 MB) porque tienen los modelos importados embebidos. `tren.tscn` no: instancia `metro.glb`. |
| `scenes/characters/` | `jugador.tscn` (con el cuerpo de Mateo) y `valeria.tscn`. |
| `scripts/characters/` | `valeria.gd`, `npc_caminante.gd` (la raíz de un personaje que camina con el mismo cuerpo que el jugador), `acompanante.gd` (Lucas o Valeria caminando por un recorrido), `gestos.gd` (los gestos de los diálogos) y `cuerpo_tendido.gd` (Mateo muerto). |
| `models/characters/protas/mateo/`, `.../valeria/`, `.../lucas/` | `mateo.glb` (el jugador), `valeria.glb` y `lucas.glb`. Los genera `tools/personajes/crear_personaje.py` en Blender (ver [Personajes](#personajes-modelos)). |
| `models/animaciones/` | Animaciones de caminar, trotar, agacharse y estar parado, sacadas de captura de movimiento real: `locomocion_mateo.res`, `locomocion_valeria.res` y `locomocion_lucas.res` (una `AnimationLibrary` por esqueleto). Las genera `tools/mocap/importar_mocap.gd`. |
| `tools/mocap/` | El importador de captura de movimiento y los BVH del dataset 100STYLE (`bvh/`, con `.gdignore` y su licencia). No es parte del juego. |
| `tools/personajes/` | `crear_personaje.py`: arma a Mateo y a Valeria con MPFB (MakeHuman para Blender) y los exporta. No es parte del juego. |
| `tools/props/` | `crear_llave.py`: la llave del depósito (Blender), en `models/props/llave_deposito.glb`. No es parte del juego. |
| `scenes/props/` | `linterna.tscn` (objeto recogible). |
| `scenes/ui/` | Menú principal, menú de pausa, label de FPS y una escena de prueba vieja. Ver [Menús y pantalla de carga](#menús-y-pantalla-de-carga). |
| `ui/fuentes/` | Tipografías libres (sus archivos de licencia tienen que viajar con el juego): Cormorant Garamond (títulos) y Source Sans 3 (todo lo demás), con licencia OFL, y Permanent Marker (el aerosol de la pared con los nombres), con licencia Apache 2.0. |
| `scripts/audio/` | `viento.gd`: viento de noche generado en tiempo real (se usa en el menú). |
| `scenes/pruebas/` | Escenas para probar sistemas: `prueba_jugador.tscn` y `prueba_dialogos.tscn`. Aparecen en el menú debug (F1). |
| `scripts/player/` | `jugador.gd` (movimiento, cámara, interacción), `cuerpo_procedural.gd` y `modificador_cuerpo.gd` (el cuerpo: captura de movimiento más ajustes por código), `efectos_camara.gd` (temblor, vista nublada y párpados), `cinematica_camara.gd` (cinemáticas de cámara, como el despertar). |
| `scripts/props/` | Objetos armados por código: `celular.gd` (el celular de Mateo) e `interactuable.gd` (un objeto que se usa con E y llama a un método de la escena: los pulsadores de luz y la puerta de la calle). |
| `materials/calle/` | Shaders de la calle con coordenadas del mundo: `vereda` (baldosas vainilla), `revoque` (fachadas), `baldosas` (pisos de granito), `pared_interior` (pintura con zócalo), `azulejos`, `persiana` (cortina metálica) y `ventana` (prendida o apagada). Comparten `mundo.gdshaderinc`. |
| `tools/construir_calle/` | El constructor que genera `scenes/levels/calle.tscn`. No es parte del juego. |
| `scripts/dialogos/` | Sistema de diálogos: autoload `dialogos.gd`, su UI `ui_dialogos.gd` y `disparador_dialogo.gd`. Ver [dialogos.md](dialogos.md). |
| `dialogos/` | `guion.json`, todos los diálogos del juego. |
| `scripts/pruebas/` | Scripts de las escenas de prueba. |
| `scripts/levels/` | `casa.gd` y `tren.gd`. |
| `scripts/ui/` | UI, pero también scripts que no son de UI: luces, tren y puertas. |
| `models/` | Modelos por zona (`modelos organizados/casa`, `Escuela`, `via del tren`, `accesorios`…) y personajes (`characters/`). |
| `textures/`, `materials/`, `audio/sfx/`, `videos/` | Assets. |
| `juego html/` | Export web (no forma parte del proyecto Godot). |

## Personajes (modelos)

Los tres (Mateo, Valeria y Lucas) se generan con **MPFB** (MakeHuman para Blender) desde `tools/personajes/crear_personaje.py`, con recursos CC0. Desde el 2026-11-14 ya no se usa `amigo.glb` (el Lucas viejo, de origen desconocido, con animaciones propias): se borró.

- **Esqueleto**: el rig `mixamo` de MPFB (52 huesos `mixamorig_*`, con los cinco dedos). En reposo, pose A y mirando a +Z. Para que un modelo mire hacia una dirección `d`: `rotation.y = atan2(d.x, d.z)`.
- **Animaciones**: no traen. Caminan y están parados con la captura de movimiento (`models/animaciones/locomocion_<personaje>.res`, ver [Cuerpo](#cuerpo-procedural)), y los gestos de los diálogos se arman por código encima del reposo ([Gestos](#gestos)).
- **Fotos de control**: `godot --path . -s res://tools/personajes/foto_personajes.gd -- <carpeta> [gesto] [segundo]` saca a los tres de frente, de espaldas, de costado y de tres cuartos, en el motor, con el reposo (o un gesto) puesto. Necesita ventana (no `--headless`).

| Personaje | Alto | Cuerpo | Ropa (MakeHuman) |
|---|---|---|---|
| Mateo (`mateo/mateo.glb`) | 1,84 m | flaco y cansado: menos hombro y menos espalda | camisa de jean oscura y jean (`male_casualsuit01`, apagado), zapatillas `shoes02`, pelo `short02` |
| Valeria (`valeria/valeria.glb`) | 1,62 m | silueta femenina: hombros angostos y caídos, cintura, cadera, cuello y manos finas, poco músculo | pulóver rojo apagado (`toigo_fisherman_sweater`), jean ajustado de `female_casualsuit01` (se recorta la remera de arriba) teñido de gris oscuro, botinetas teñidas de marrón, pelo `long01` |
| Lucas (`lucas/lucas.glb`) | 1,76 m | más ancho y pesado que Mateo, piel más morena | camisa rayada bordó (`male_casualsuit03`), jean, zapatillas `shoes06` grises, pelo `short04` oscurecido |

**El script** (`crear_personaje.py`), por personaje: `phenotype` (sexo, edad, músculo, peso, proporciones, altura), `targets` (modificadores de MPFB por nombre: `measure-shoulder-dist-decr`, `measure-waist-circ-decr`, `hip-scale-horiz-incr`, etc.), `clothes`, `inflar` (una prenda unos milímetros, para que tape a la de abajo), `recortar_arriba` (borra la parte de una prenda por encima de una altura) y `tenir` (multiplica y desatura las texturas de color de una prenda o del cuerpo).

**Cómo regenerarlos**: hace falta Blender 5.2 con la extensión MPFB (desde el sitio de extensiones de Blender) y el paquete `makehuman_system_assets` (CC0, de makehumancommunity.org; el espejo `files.makehumancommunity.org` es el rápido) descomprimido en `%APPDATA%\Blender Foundation\Blender\5.2\extensions\.user\blender_org\mpfb\data`. Después:

```
blender --background --python tools/personajes/crear_personaje.py -- mateo models/characters/protas/mateo/mateo.glb
blender --background --python tools/personajes/crear_personaje.py -- valeria models/characters/protas/valeria/valeria.glb
blender --background --python tools/personajes/crear_personaje.py -- lucas models/characters/protas/lucas/lucas.glb
```

y volver a correr el importador de animaciones (`tools/mocap/importar_mocap.gd`), porque las animaciones se hacen para cada esqueleto. Con `SIN_ROPA=1` en el entorno se exporta sin ropa (para revisar el cuerpo).

**En el jugador** (`jugador.tscn` → `Cuerpo/Modelo`): Mateo, girado 180° (mira a -Z) y escalado a 1,016, así los ojos (a 1,73 m) quedan a la altura de la cámara. En la oficina del principio el jugador es Lucas (`otro_modelo`, escala 1,04 por la misma razón).

### Gestos

`scripts/characters/gestos.gd` (clase `Gestos`). `Gestos.preparar(modelo, locomocion)` crea el `AnimationPlayer` del modelo con dos bibliotecas, `loco/...` (la captura) y `gestos/...`, y deja el reposo (`Gestos.REPOSO` = `loco/reposo`) en loop. Cada gesto toma el clip de reposo (o el de su `base`) cuadro a cuadro y le suma giros a algunos huesos, escritos en grados y en los ejes del personaje (X = su izquierda, Y = arriba, Z = adelante); así sirve igual para los tres esqueletos. `_cadera` corre la cadera (para sentarse o arrodillarse) y `loop` lo repite.

Gestos: `asentir`, `desestimar`, `senalar`, `enojo`, `mirar_suelo`, `mirar_costado`, `hombros`, `suspiro`, `mano_cara`, `tomar_mano` (arrodillada, se queda así) y `sentado` (manos sobre las rodillas, temblando; loop). Los pide una línea de `dialogos/guion.json` con `"animacion": "gestos/..."`, o la escena con `ap.play("gestos/...")`.

### Cuerpo tendido

`scripts/characters/cuerpo_tendido.gd` (clase `CuerpoTendido`): `CuerpoTendido.crear(padre, lugar, giro_grados)` pone a Mateo muerto, boca abajo, con la llave del depósito cayéndosele de la mano derecha y un charco de sangre. Lo usan la oficina del principio y el final en la escuela: es el mismo cuerpo, porque la escena 0 es el final.

## Autoload

`GameManager` (`scripts/ui/GameManager.gd`) guarda el estado global:

- `has_flashlight`: si el jugador ya recogió la linterna. Se resetea al pulsar Jugar y al volver al menú.
- `mouse_sensitivity`: la cambian los menús de opciones y la lee el jugador.

`Cargador` (`scripts/ui/cargador_escenas.gd`) es la pantalla de carga:

- **Regla: cambiar de escena siempre con `Cargador.cambiar_escena("res://...")`**, nunca con `get_tree().change_scene_to_file`.
- Carga la escena en un hilo con `ResourceLoader.load_threaded_request`. Cómo se ve: [Menús y pantalla de carga](#menús-y-pantalla-de-carga).
- Cuando termina, el rótulo se apaga, cambia de escena y se oculta. Cada escena (jugador y menú) arranca negra y hace su propio fade in.
- Va en el layer 99, por debajo del menú debug.

`Dialogos` (`scripts/dialogos/dialogos.gd`) reproduce las conversaciones de `dialogos/guion.json`: subtítulos, voces, opciones, eventos y la cámara del jugador mientras hablan. Su UI va en el layer 50. Todo está en [dialogos.md](dialogos.md).

`DebugMenu` (`scripts/debug/menu_debug.gd`) — **TEMPORAL**:

- Se abre y se cierra con **F1** desde cualquier escena (Esc también lo cierra). Pausa el juego mientras está abierto.
- Lista los `.tscn` de `scenes/levels/` y, abajo, los de `scenes/pruebas/`: si se agrega una escena nueva, aparece sin tocar nada.
- Trae un botón al menú principal, otro para recargar la escena actual y un check para tener la linterna. Al cambiar o recargar la escena llama a `Dialogos.reiniciar()`, así las conversaciones se vuelven a ver.
- Solo funciona en builds de debug.
- Para sacarlo: borrar la línea `DebugMenu` de `[autoload]` en `project.godot` y la carpeta `scripts/debug/`.

## Jugador (`scenes/characters/jugador.tscn` + `scripts/player/jugador.gd`)

- `CharacterBody3D` en primera persona: WASD, mouse para mirar (con límite de ±70° en vertical), espacio para saltar.
- **Velocidades** (exports): caminar `speed` = 2.2 m/s (antes 4.0), correr con **Shift** 4.4 m/s (solo hacia adelante o de costado), agachado con **Ctrl** o **C** 1.2 m/s. De costado se camina al 70% (`factor_costado`; era 85% hasta el 2026-11-04: de costado la captura abría demasiado las piernas) y para atrás al 65% (`factor_atras`), como en la realidad; en diagonal se mezclan. Acelera y frena de a poco (`aceleracion`, `frenado`, `control_aire`).
- **Colisión**: un **cilindro** de 0.4 de radio y 2 m de alto, no una cápsula: el fondo redondo de la cápsula queda apoyado en el borde de los escalones y no sube. `_subir_escalon()` sube solo escalones de hasta `altura_escalon` (22 cm) si adelante hay piso (no paredes ni rampas, que resuelve `move_and_slide`). Al subir o bajar un escalón, la cámara lo acompaña suave.
- **Agacharse**: achica el cilindro de 2 m a `altura_agachado` (1.25 m) y baja la cámara. No se para si encima hay techo (`_hay_lugar_para_pararse()`).
- **Mirar arriba/abajo**: el ángulo se guarda en la variable `pitch` del jugador, con tope de ±`limite_vertical` (70°), y la cámara se arma con eso en cada frame. **Para mover la cámara por código (diálogos, cinemáticas), cambiar `pitch`, no `camera.rotation`**, que se pisa cada frame (salvo con `is_transitioning`).
- **Cámara**: en `_process` se acomoda sola. Baja al agacharse, se adelanta un poco al mirar hacia abajo (para ver el cuerpo y no el cuello), sube y baja con los pasos (el balanceo lo calcula el cuerpo, `cuerpo.offset_camara`) y se inclina un poquito al caminar de costado.
- `Cuerpo` es el cuerpo de Mateo con [animación procedural](#cuerpo-procedural).
- `Camera3D/SpotLight3D` es la linterna. Se enciende con **F**, solo si `GameManager.has_flashlight`. Con la luz encendida, el cuerpo la levanta con la mano derecha y la luz sale de ahí.
- `Camera3D/RayCast3D` (3 m, máscara de colisión 12) detecta objetos interactuables.
- `CanvasLayer` contiene la mira (`+`), el label de interacción, el `FadeRect` para fundidos y el contador de FPS.
- `is_transitioning` bloquea input y movimiento durante fundidos y cinemáticas.
- Está en el grupo **`jugador`** (así lo encuentran `Dialogos` y los disparadores).
- **Bloqueos por razón**: `bloquear_movimiento(razon, activo)` y `bloquear_interaccion(razon, activo)`. Con cualquier razón activa, no camina (ni salta) o E no hace nada. Cada sistema libera solo las suyas. Se diferencia de `is_transitioning` en que con un bloqueo la cámara sigue andando.
- **Cámara en diálogos** (`modo_camara`: `libre`, `pesada` o `fija`, más un `foco`): la pone `Dialogos`. Con un foco, la vista vuelve sola a la cara del que habla, apartarla cuesta cada vez más y no se puede alejar más de 3 m. Detalle y exports en [dialogos.md](dialogos.md#cámara-en-el-jugador-jugadorgd).
- **Efectos**: `temblar(segundos, fuerza)`, `vista_nublada(segundos)` y `vibrar(fuerza)` (vibración continua, por ejemplo el tren en marcha; 0 la apaga), en `efectos_camara.gd`. Es un nodo que el jugador crea en `_ready`; la viñeta va en su `CanvasLayer`, debajo del `FadeRect`. También tiene los **párpados**: `efectos.apertura_ojos` (0 cerrados, 1 abiertos; se cierran desde arriba y abajo con borde blando) y `efectos.desenfoque` (vista dormida, borrosa). Con los ojos abiertos y la vista nítida no se dibujan.
- **Fundidos**: `fade_out()` pone `is_transitioning = true`; `fade_in()` lo vuelve a `false`. Al entrar a cualquier escena que no sea `Casa`, el jugador hace un fade in automático.
- **Cinemáticas**: `iniciar_cinematica(mostrar_cuerpo)` suelta la cámara del cuerpo (`top_level`), frena la física y oculta el cuerpo; una `CinematicaCamara` (`cinematica_camara.gd`) la mueve. `terminar_cinematica(posicion)` deja al jugador parado ahí, mirando hacia donde quedó la cámara, y devuelve el control. `camara_parado(posicion, yaw, pitch)` da la transformación exacta de la cámara parado, para usarla como última toma y que no haya salto. Durante una cinemática se puede pausar con Esc (`en_cinematica`). La usa el despertar de la casa (ver [Casa](#casa-casatscn)). Antes el despertar eran tweens sobre el `CharacterBody3D`, y a los 2 s el fundido devolvía el control en medio de la animación: la física y el tween se peleaban y la cámara subía y bajaba.
- **Pausa**: Esc instancia `menu_pausa.tscn` como hijo del jugador, con `PROCESS_MODE_ALWAYS`, y pausa el árbol. Otra vez Esc (o "Seguir") reanuda, y el menú emite `on_resume`.
- Si `project.godot` no tiene las acciones `run` y `crouch`, `_asegurar_acciones()` las crea al arrancar.

## Cuerpo procedural

`scripts/player/cuerpo_procedural.gd` (nodo `Cuerpo` del jugador, clase `CuerpoProcedural`). Desde el 2026-11-04 mueve el modelo con **captura de movimiento real** y la ajusta por código. Antes calculaba los pasos a mano, y de costado se veía raro: la cadera giraba hasta 90° hacia donde caminaba y, al cambiar de derecha a izquierda, el torso giraba antes que las piernas y el cuerpo quedaba torcido.

**Cómo se engancha**: al arrancar crea un `SkeletonModifier3D` (`modificador_cuerpo.gd`) como hijo del `Skeleton3D` del modelo. Godot lo llama en cada frame después de las animaciones y antes de deformar la malla, y él llama a `procesar(delta)`. La pose que se escribe ahí no se acumula. Lo que se lee del esqueleto desde afuera (por ejemplo, desde una prueba) es la pose sin modificar.

### De dónde salen las animaciones

Del dataset **100STYLE** (Ian Mason, licencia CC BY 4.0, ver [créditos](creditos.md)): captura hecha con trajes XSens, a 60 fps. Se usan dos estilos:
- **"Neutral"**: caminar adelante, atrás y de costado, trotar en las cuatro direcciones, y parado.
- **"Crouched"**: lo mismo, agachado.

Los BVH están en `tools/mocap/bvh/`.

`tools/mocap/importar_mocap.gd` los convierte. Se corre así:

```
godot --headless --path . -s res://tools/mocap/importar_mocap.gd
```

En cada archivo busca **un ciclo de pasos**, de un apoyo del pie izquierdo al siguiente, que cumpla tres cosas:
- que vaya lo más derecho posible en la dirección pedida (la persona se movía en una sala chica y casi siempre iba doblando);
- que sea de los más rápidos;
- que el final se parezca al principio.

Para el reposo busca un tramo quieto de 3 a 5 s. Después:
- reparte la diferencia entre el final y el principio para que el loop empalme;
- lo deja en el lugar (sin avanzar);
- levanta la cabeza (la persona caminaba mirando el piso);
- lo pasa a cada esqueleto de la lista `OBJETIVOS`.

**El paso de esqueleto** copia en cada hueso el giro "en el mundo" del hueso equivalente de la captura, medido desde la pose de reposo. Antes, alinea brazos, manos y piernas con su dirección en la captura, así sirve tanto para modelos en pose A (Mateo) como en pose T (Lucas). La columna, la cabeza y los pies conservan la postura del modelo.

**Las clavículas no se alinean** (2026-11-14). En la captura (XSens) la clavícula arranca en el medio del pecho y sube hasta el hombro; en MakeHuman arranca en la base del cuello y va casi horizontal. Alinearlas subía los hombros hasta las orejas: era lo que hacía ver "espaldudos" a Mateo y Valeria. Además, cada objetivo puede llevar `abrir_brazos` y `adelantar_brazos` (grados): a Valeria (hombros angostos, más cadera) los brazos de la captura le quedaban metidos en la cadera.

Cada clip guarda metadatos:
- `velocidad`: en m/s.
- `direccion`: x a la derecha, y adelante.
- `alto_cadera`: para escalar a otro tamaño.
- `contacto_izq` / `contacto_der`: cuándo apoya cada pie.

Todos arrancan con el pie izquierdo, así se pueden mezclar en fase.

Sale una biblioteca por personaje, y las animaciones miran a +Z: `locomocion_mateo.res`, `locomocion_valeria.res` y `locomocion_lucas.res`.

### Qué hace cada frame

1. **Mezcla**: según la velocidad y la dirección respecto de la cadera, reparte el peso entre los dos clips cuya dirección rodea la del movimiento. Por ejemplo, en diagonal adelante-derecha mezcla `caminar_adelante` y `caminar_derecha`.
   - Entre 2,8 y 3,8 m/s mezcla el trote.
   - Agachado, mezcla los clips agachados.
   - Parado usa `reposo` (o `agachado_reposo`).

   Todos comparten una sola fase.
2. **Velocidad real**: la persona capturada camina a ~0,9 m/s y Mateo a 2,2. Lo que falta se reparte entre apurar los pasos y alargarlos:
   - `reparto_cadencia`: mitad y mitad.
   - De costado, `reparto_costado`: más pasos y más cortos.

   El paso se alarga moviendo cada pie a lo largo de la dirección del movimiento antes de la IK. Así los pies no patinan.
3. **Cadera**: mira hacia donde mira la cámara, también de costado. De costado se camina de costado de verdad, con el paso cruzado de la captura y sin girar el cuerpo.
   - Quieto, el torso y la cabeza acompañan la vista hasta 55°. Pasado eso, el cuerpo gira (160°/s).
   - Baja lo necesario para que los pies apoyados lleguen al piso.
   - Se hunde al aterrizar y sigue suave los escalones.
4. **Agachado**: la cadera baja y el cuerpo se corre para atrás lo justo para que la cabeza quede debajo de la cámara (`cabeza_bajo_camara`, `cabeza_detras_camara`). Si no, la cámara quedaba detrás de la nuca o adentro del pecho.
5. **Columna**: se dobla al mirar arriba o abajo y al acelerar, y gira hacia la cámara si el cuerpo quedó atrás. El **cuello y la cabeza** miran adonde mira la cámara.
6. **Brazos**: los de la animación, con su balanceo natural. Con la linterna encendida, el derecho la levanta con IK.
7. **Piernas**:
   - Un rayo al piso por cada pie. El tobillo va adonde dice la animación, a la altura del piso que tiene abajo: pisa escalones, rampas y desniveles. Al subir un escalón, el pie se levanta rápido para no atravesarlo.
   - IK de dos huesos (muslo y pierna). La rodilla apunta adonde la doblaba la animación. Con la pierna casi derecha manda la punta del pie: antes podía doblarse para cualquier lado, hasta para atrás.
   - El pie conserva el giro de la animación y se inclina con el piso cuando apoya.
8. **Parado**: cada pie queda clavado donde apoyó. Si el cuerpo gira o el pie queda lejos de donde lo pone la animación, da un pasito (uno por vez, de 0,28 s). Así no gira sobre su eje.

**Saltar y caer**: en el aire recoge las piernas. Al aterrizar, la cadera y la cámara se hunden según la velocidad de caída.

**Primera persona**: el cuerpo se ve al mirar hacia abajo (manos, piernas, pies). Para que la cabeza no tape la cámara, la malla usa una copia de la piel (`Skin`) con los huesos de la cabeza encogidos. Una copia de la malla que solo proyecta sombra conserva la cabeza, así que **la sombra es la del cuerpo entero**. Con `primera_persona = false` se ve la cabeza; lo usan la escena de prueba y los NPC.

**Para NPC** (Lucas en la calle):
- `camara = null`: no mira con la cámara ni prepara la primera persona.
- `con_linterna = false`.
- `usar_animacion_externa = true`: parado usa lo que reproduzca el `AnimationPlayer` del modelo, por ejemplo los gestos de los diálogos.

La velocidad la lee del nodo padre (`velocity`, `is_on_floor()`), que puede ser el jugador o un `npc_caminante.gd`.

**Parámetros**: todos son exports del nodo `Cuerpo`, agrupados en *Marcha*, *Cadera*, *Torso* y *Linterna*, y se pueden ajustar en el inspector mientras corre el juego. Con `depurar = true` dibuja esferas en los pies: verdes si está apoyado o clavado, naranjas si está en el aire.

**Pruebas** (2026-11-04, en la escena de prueba y en la calle): adelante, atrás, los dos costados, cambio de derecha a izquierda, diagonal, trote, escalera, agachado y giro parado. El contador `rodillas_al_reves` dio 0 en más de 45.000 piernas-cuadro, con Mateo y con Lucas.

**Otros**:

- La señal `paso(lado, intensidad)` sale cada vez que un pie apoya (según los contactos de la captura). Sirve para conectar los sonidos de pasos, que todavía no existen.
- `reiniciar()` vuelve a poner los pies debajo del cuerpo. Se llama sola si el jugador se teletransporta (puertas) y al terminar una cinemática.
- Si el jugador está girado (`rigido`: no está derecho), no hay IK de piernas.
- Necesita un rig de Mixamo (`mixamorig_*`) y una biblioteca de animaciones hecha para ese esqueleto (`animaciones`). Para usar otro modelo:
  1. Agregarlo a `OBJETIVOS` en el importador y correrlo.
  2. Cambiar `Cuerpo/Modelo` (mirando a -Z).
  3. Ajustar su escala para que los ojos queden a la altura de la cámara.
- Las piernas de antes (pasos calculados a mano) se reemplazaron. Si hicieran falta, están en el historial de git.

## Escena de prueba del jugador

`scenes/pruebas/prueba_jugador.tscn` (script `scripts/pruebas/prueba_jugador.gd`). Se abre con **F6** en el editor o desde el menú debug (F1). Tiene piso con grilla de 1 m (para ver si los pies patinan), escalones de 15 y 10 cm, rampas de 15° y 30°, terreno irregular, una caja para saltar, un túnel bajo para pasar agachado y la linterna sobre una mesa.

| Tecla | Qué hace |
|---|---|
| V | Cambia la cámara: primera persona, tercera persona, costado, frente |
| T | Cámara lenta (×0,25) |
| G | Muestra dónde apoya y adónde va cada pie |
| L | Da o quita la linterna (F la prende) |
| N | Noche, para probar la linterna |
| R | Vuelve al inicio |

## Casa (`casa.tscn`)

Escena 1 del guion (el cuarto de Mateo). Script: `scripts/levels/casa.gd`.

**Despertar** (`_despertar()`): una cinemática de cámara de ~15 s con `CinematicaCamara`. No mueve el `CharacterBody3D` (que no tiene física mientras dura) y el cuerpo está oculto.

1. Negro y los ojos que se abren de a poco: le pesan, se le cierran una vez, parpadea y la vista borrosa se aclara (`efectos_camara.gd`: `apertura_ojos` y `desenfoque`).
2. Acostado boca arriba mira el techo y gira la cabeza hacia el cuarto: ve la mesa de noche y la puerta.
3. Se incorpora apoyándose en un codo, girado hacia el borde, saca las piernas, queda sentado en el borde, respira hondo y se para.
4. En todo momento la cámara respira y tiene un vaivén mínimo, y nunca mira hacia donde estaría su propio cuerpo.
5. La última toma es `jugador.camara_parado(PARADO, ...)`, así que al devolver el control no hay salto.

Las tomas están en `_despertar()` con coordenadas del mundo: si se mueve la cama hay que ajustarlas. La cama va de x 2,7 a 3,9 y de z 4,1 a 6,35, con el colchón a 0,73 m y la cabecera contra la pared de -Z. La mesa de noche está en x 1,7–2,5, z 4,1–4,6. El jugador queda parado en `PARADO` (2,38; 1,1; 5,5) mirando hacia -X.

**Celular** (nodo `Celular`, `scripts/props/celular.gd`): está sobre la mesa de noche. `segundos_hasta_llamada` (export de la casa, 3 s) después de levantarse vibra con el patrón de una llamada: el sonido se genera por código (un motor contra la madera). Se le prende la pantalla con una luz tenue y se corre un poquito con cada vibración. Con E ("Presiona E para atender") Mateo lo agarra y arranca `casa_llega_lucas`: Lucas, por teléfono, pregunta si puede pasar. Mientras dura la llamada se puede caminar, pero no usar nada (no se puede salir del cuarto).

**Lucas entra** (evento `lucas_accion: entrar_cuarto`, conteste lo que conteste):

1. Lucas arranca oculto (estaba afuera). Aparece detrás de la puerta del cuarto y la abre hacia adentro (82° en 1,4 s, con el sonido de puerta).
2. Entra caminando con la captura de movimiento (`acompanante.gd`, sin esperar al jugador) por la puerta, hasta el lugar de la charla.
3. Se para a 1,45 m de Mateo, del lado de la puerta, sin salir del cuarto ni meterse en la cama.
4. Se da vuelta para mirarlo, y la charla sigue con la vista en él (`Dialogos.enfocar`).

La charla espera con `retener()`/`soltar()`.

**La puerta del cuarto**: la casa es un solo modelo, y las tres puertas de la malla `Puerta_Aula1/Material331` son una sola pieza. Al cargar, `_separar_hoja_puerta()` pasa los triángulos de la hoja del cuarto y sus picaportes (los que caen en `CAJA_HOJA`) a una malla aparte (`HojaPuertaCuarto`), que gira sobre la bisagra. Solo cambia esa instancia: la otra puerta que usa la misma malla queda igual. La puerta sigue siendo la de teletransporte de siempre (E para pasar).

**Valeria en la casa** (2026-11-14):

- **Al despertar** (`casa_despertar`, apenas termina la cinemática): de espaldas, junto a la puerta del cuarto (`VALERIA_PUERTA`). Se va cuando el jugador deja de mirarla.
- **La regla de la mirada** (`valeria_fuera_de_foco`, durante `casa_llega_lucas`): si el jugador aparta la vista de Lucas (producto con la dirección a su cabeza < 0,5), Valeria aparece a 2,2 m en la dirección en que mira, adentro de `CUARTO`. Si ahí no entra, prueba ±20° y ±35°. Cuando vuelve a mirar a Lucas (> 0,85), desaparece.
- **En la cocina** (`casa_cocina_valeria`, al agarrar la linterna): en el marco de la puerta de la cocina (`VALERIA_COCINA`). Desaparece cuando el jugador da un paso hacia ella.

**Objetos** (`_preparar_objetos()`, con `Inspeccion`):

- **El celular**: antes de que suene se puede mirar (`celular.gd` llama a `mirar_celular()` de la escena). Muestra cuatro llamadas perdidas de Val, del 20/9, hace tres años.
- **La foto de la heladera** (`FOTO_HELADERA`, con un imán): la misma foto de la escuela, dada vuelta. Quedan Mateo a la izquierda, Valeria en el medio y Lucas a la derecha, un paso afuera.
- **El cuchillo**, sobre la mesada (`CUCHILLO`): una pista falsa. Antes hay 3 s de silencio.
- **Ambiente**: con `ambiente: cuarto_noche` arranca el ambiente de interior (viento bajo, madera, sin pasos lejanos); con `calle_noche` se calla.

**Ojo: la casa no tiene colisión en paredes ni muebles**, solo el piso (y las cajas de las puertas). Se puede atravesar las paredes y la cama.

## Calle (`calle.tscn`)

Escena 2 del guion: del pasillo del edificio de Mateo al subte. Script: `scripts/levels/calle.gd`.

**La escena se genera con un script**: `tools/construir_calle/construir_calle.tscn`, que se corre con `godot --path . res://tools/construir_calle/construir_calle.tscn`. Arma toda la geometría con cajas, la junta en pocas mallas (una por material y por bloque) y guarda la escena. **Si se vuelve a correr, pisa los cambios hechos a mano en `calle.tscn`**: los cambios grandes conviene hacerlos en el constructor. Las medidas están en metros; +X es el este, -Z el norte y la vereda está a 0,15 m.

**Recorrido** (unos 130 m, cerca de 1 min caminando más la charla):

1. **Pasillo del 1° piso** (x -1.1..1.1, z 0.3..9, piso a 3,6 m). Mateo sale del 1°A. Hay otras puertas (1°B, 1°C) y el ascensor con un cartel de "FUERA DE SERVICIO", que explica por qué bajan por la escalera. Lucas lo espera junto a la escalera.
2. **Escalera en U** con descanso (de 3,6 a 1,95 y a 0,3 m), escalones de granito y baranda de hierro con pasamanos de madera. Debajo del primer tramo está el cuarto de medidores, macizo.
3. **Hall de planta baja**: piso en damero, buzones de bronce, felpudo y la puerta de la calle, de hierro con barrotes y vidrio (`EdificioMateo/PuertaCalle`, gira sobre la bisagra).
4. **Cuadra de Mateo** (calle A, este-oeste, 78 m hasta la T). Veredas de baldosas vainilla, asfalto con la misma textura que el patio, faroles de sodio, postes de madera con cables, bolsas de basura y locales con la persiana baja. Las fachadas son de revoque, con balcones, persianas de enrollar y algunas ventanas prendidas (con cortina, o la luz azulada de una tele). Hay dos edificios de ladrillo de `edificios.glb`, los mismos del patio.
5. **La T** (calle B, norte-sur). Al doblar a la derecha, al fondo de la calle está la escuela (`high_school.glb`, la misma del patio) con su reja, el portón cerrado, un cartel apenas legible y la valla policial vieja. Ahí arranca la charla `ciudad_camino` (`DialogoInterseccion`, zona).
6. **La pared con los nombres**: la tapia de un baldío, justo antes del subte. MATEO, VALERIA y LUCAS en aerosol, gastados, y una línea roja más reciente que tacha a LUCAS. No hay ningún cartel ni interacción: si el jugador la ve, la ve (las pistas nunca se señalan).
7. **Boca del subte**: escalera de 18 escalones con azulejos blancos, barandas, el cartel "SUBTE" en un poste y la luz fría de un tubo abajo, contra el sodio de la calle. Al bajar media escalera, fundido y `estacion_de_tren.tscn` (arranca en los molinetes).

**Lucas** (`calle.gd`) va un paso adelante por `RecorridoLucas`, una serie de `Marker3D` en orden.

- **Cuerpo y ritmo**: desde el 2026-11-14 lo lleva `acompanante.gd`, igual que en las otras escenas (ver [Acompañante](#acompañante-scriptscharactersacompanantegd)). `_preparar_lucas()` traduce los metadatos de los marcadores: `dialogo` pasa a `dialogo:ciudad_camino`, y una parada con `accion` lleva `aviso` y `pausa` 0,8 s (abre la puerta de la calle en `_lucas_llego()`).
- **Metadatos de los marcadores**:
  - `espera = "jugador"`: no sigue hasta que el jugador esté cerca. Lo usan el arranque y la boca del subte.
  - `espera = "dialogo"`: no sigue hasta que termina la charla. Lo usa la esquina.
  - `accion = "abrir_puerta"`: abre la puerta de la calle.
  - `mira`: el punto que mira mientras dura la charla (la escuela).
- **La puerta** se cierra sola cuando los dos salieron y el jugador se alejó. Si el jugador llega antes, la abre con E.

**Ambiente**:

- **Luz de pasillo con temporizador**: el pasillo, la escalera y el hall se apagan solos a los 70 s (`segundos_luz`). Los pulsadores (una lucecita naranja junto a las puertas) la vuelven a prender.
- **Sonido**: viento (`viento.gd`) en un bus `Exterior` con un filtro pasa bajos. Adentro del edificio se oye apagado, junto a la puerta abierta un poco más, y al salir, de golpe (como pide el guion).
- **Un auto que pasa una vez a lo lejos** por la calle de la T, cuando el jugador va por la mitad de la cuadra. Solo se ven los faros en la niebla y se oye con efecto Doppler (el sonido se genera por código).
- **Niebla baja** (más densa cerca del piso), luna muy tenue y glow suave.

**Rendimiento** (el renderer Compatibility en una placa integrada; medido con el juego a 1280×720: 90 a 160 FPS):

- **Sombras**: solo las tienen los 3 faroles más cercanos al jugador (se reparten cada 0,3 s) y las luces del edificio mientras el jugador está adentro.
- **Luces de techo**: son spots hacia abajo más un relleno sin sombra. Una omni con sombra cuesta seis pasadas: con tres, el edificio bajaba a 5 FPS.
- **Ruido de los materiales**: sale de una textura precalculada (`tex_ruido`), no se calcula por píxel. El detalle fino (juntas, relieve, granito) se apaga con la distancia para que no aparezca moiré.
- **Límite de luces**: veredas y asfalto van en tramos de 20–25 m, y la fachada del edificio de Mateo es un objeto aparte, porque cada objeto recibe como mucho 8 luces.

## Escena del tren (`tren.tscn`)

Escena 4 del guion. Script: `scripts/levels/tren.gd`.

- **El vagón está quieto y lo que se mueve es el túnel.** Las paredes usan un shader con juntas cada 1,5 m, cables y manchas, que avanza con `avance` (los metros recorridos). Las lámparas (`_crear_lamparas()`) se reciclan en un tramo de 72 m y pasan a 16 m/s, una cada 6 m alternando lados. La luz de cada lámpara barre el interior al pasar.
- **Vagón**: es el `subway_car` de `metro.glb` (estación de subte de Sketchfab), a escala 0,8 y centrado en el origen, con el piso en y = 0. Al cargar, `_preparar_vagon()` borra todo lo que no es el vagón (la estación), cambia el vidrio por uno oscuro y transparente y le da colisión trimesh a cada malla. Medidas: 2,8 m de ancho, 18 m de largo, puertas de 1,98 m y ventanas entre 0,82 y 1,89 m de altura.
- **Capas de luz**: las luces del vagón solo iluminan la capa 1 (vagón y personajes). El túnel y el andén están en la capa 2. Sin sombras, la luz de adentro atravesaría las paredes y dejaría el túnel gris; así queda negro y solo lo iluminan las lámparas.
- **Límite de luces**: el renderer Compatibility ilumina cada objeto con 8 luces como mucho. Por eso solo se prenden las lámparas que están a menos de 9,5 m del centro, y se apagan de a poco. Hay 3 luces en el vagón, a lo sumo 3 lámparas y 2 luces del andén.
- **Vibración**: `jugador.vibrar(0.1)`, un traqueteo fino más un balanceo lento (`efectos_camara.gd`, `vibracion`).
- **Sonido**: `tren 27s.mp3` en loop (el traqueteo) y `frenadodeltren.mp3` al frenar. Encima, `scripts/audio/ambiente_tren.gd` (2026-11-04) genera en tiempo real el rumor del túnel, los golpes de las ruedas en las juntas del riel cada 15 m (siguen la velocidad), algún chirrido de rueda, el zumbido de los tubos del vagón, el chillido del freno, el escape de aire al parar y el aire de las puertas. En la estación de llegada suena `ambiente 27s.mp3` (el murmullo de la escena 3), que sube a medida que llega.
- **Estación de llegada** (2026-11-04, `_crear_estacion_llegada()`): otra instancia de `metro.glb` sin el vagón, en espejo a lo largo (escala z = -1): el andén queda del lado de la puerta (+X) pero no es igual a la de salida. Va adentro de `Anden`, con seis luces cálidas. Mientras está visible, el shader del túnel descarta la pared derecha y el techo entre `ESTACION_DESDE` y `ESTACION_HASTA` (`hueco_desde`/`hueco_hasta`). Al frenar, la estación arranca a `DISTANCIA_LLEGADA` (56 m): el tren sigue a toda velocidad hasta que le faltan v·t/3 metros y recién ahí frena, así la estación no aparece de golpe al costado. Antes había un piso de 1 m y una pared a medio metro de la puerta.
- **Charla**: `DialogoTren` (`tren_charla`, `al_entrar`, a los 4 s). Mateo arranca parado junto a la puerta del medio, y Lucas a su lado mirando por la ventana de la puerta. Con la cámara pesada, al mirar a Lucas quedan en cuadro la ventana detrás de él y el fondo del vagón.
- **Eventos que maneja** (`_al_evento`):
  - `valeria_aparece(lugar)`: la pone en el `Marker3D` de `Lugares` (`ventana_tren`, `fondo_vagon`). Si ya estaba en otro lado, las luces del vagón parpadean y se mueve en la oscuridad.
  - `valeria_desaparece`: parpadeo y se va.
  - `sonido: tren_frena`: frena en 6 s. La charla espera con `retener()` hasta que para, así "Ya llegamos" se dice con el tren quieto. El andén (piso, pared clara y dos luces) arranca 32 m adelante y llega con el tren hasta quedar frente a la puerta.
  - `silencio`: baja el traqueteo un momento.
- **Bajar**: al terminar la charla se abre la puerta del medio (las mallas `Door_024*` y `Door_025*` se corren 0,66 m). Al acercarse a la puerta abierta, fundido y pasa a `patio_escuela.tscn`. Se baja al llegar al marco, sin cruzarlo, porque la colisión del jugador mide 2 m y la puerta 1,98 m.
- **Lucas**: `lucas.glb` a escala 1, con `Gestos.preparar` (reposo y gestos).
- **La campera de Valeria** (`_poner_campera()`): colgada en el respaldo del banco de la izquierda. Con E arranca `tren_campera` (silencio: baja el traqueteo).
- **La figura del fondo** (`_poner_figura()`): un pasajero oscuro sentado en el último asiento del extremo +Z (el modelo de Lucas teñido de negro, con el gesto `sentado`). Al pasar z 4,4, Lucas pregunta "¿A dónde vas?" (`tren_figura`). Si el jugador se acerca a menos de 2 m, las luces fallan y ya no está.
- **Post-créditos** (`_postcreditos()`, si `creditos.gd` dejó el meta `rencor_postcreditos`): sin jugador, con la cámara fija desde el pasillo. Lucas sentado solo en el banco de la izquierda, con las manos temblando (gesto `sentado`). A los 9 s el tren frena en una estación, abre, espera, cierra y sigue. Después, fundido y menú.

## Valeria (`valeria.tscn`)

`scripts/characters/valeria.gd`. Arranca oculta. `aparecer(marker)` la pone en ese punto y `desaparecer()` la saca. Parada usa el reposo de su captura de movimiento y puede hacer gestos (`Gestos.preparar`). Con `mirar_al_jugador` gira muy despacio para mirarlo; si no, queda como la pusieron (de espaldas, en las apariciones que lo piden). Tiene una luz muy tenue en la cara (`LuzCara`), para que se distinga en la oscuridad.

**Modelo**: `models/characters/protas/valeria/valeria.glb` (ver [Personajes](#personajes-modelos)). Rehecho el 2026-11-14 con cuerpo de mujer. Mira a +Z.

## Oficina (`oficina.tscn`)

Escena 0. Todo lo nuevo lo arma `scripts/levels/oficina.gd` al cargar, sin tocar el modelo de la sala (Sketchfab):

- **Colisiones**: `create_trimesh_collision()` en cada malla de la sala y de la puerta. Antes solo había un piso.
- **Techo**: una caja de 9,4 × 8,3 m a 4,16 m de alto (la sala no tenía).
- **Luz**: `LuzLuna` entra baja desde las ventanas de la pared oeste (x ≈ -7,5), con sombras; ambiente casi negro y un rebote tenue sobre el cuerpo.
- **Cuerpo de Mateo**: `CuerpoTendido.crear(self, lugar_cuerpo, giro_cuerpo, alto_cuerpo)` (`scripts/characters/cuerpo_tendido.gd`, el mismo que usa el final de la escuela). Boca abajo, posado por código, con la cara contra el piso.
- **Sangre**: un plano con `materials/sangre.gdshader` (borde irregular con ruido, más oscura y brillante donde es más espesa, gotas alrededor) bajo la cabeza y el pecho.
- **La llave del depósito** (`models/props/llave_deposito.glb`): en el piso, saliendo de entre los dedos de la mano derecha, con la etiqueta "DEPÓSITO" (`Label3D`).
- **El jugador es Lucas**: en `_enter_tree()`, antes de que arranque el cuerpo del jugador, se le pone `otro_modelo` = `lucas.glb` (escala 1,04, para que los ojos queden a la altura de la cámara) y `locomocion_lucas.res`.
- **Respiración**: un `Respiracion` (`scripts/audio/respiracion.gd`, generada) que arranca con el evento `ambiente: respiracion_agitada` del monólogo y sube de `agitacion` en `of_006` ("Cállate").
- **Ambiente**: el de interior (`AmbienteEscuela`, sin pasos lejanos): es la oficina de la escuela.
- **Salida**: `PuertaSalida` tiene `fundido_blanco`. Al cruzar hay fundido a blanco, 2 s de silencio absoluto y después la casa.


## Sistema de interacción

En cada frame de física, `check_interaction()` mira qué toca el raycast y sube por los padres del collider hasta encontrar algo que reconozca:

1. **Grupo `flashlight`**: muestra "Presiona E para recoger linterna" y, con E, llama a `recoger_linterna()`.
2. **Cualquier nodo con `get_interaction_text()`**: muestra ese texto y, con E, hace `await target.interact(jugador)`. Reproduce `DoorSound` salvo que sea una puerta bloqueada o un `DisparadorDialogo`. Si el texto es `""`, no muestra nada ni reacciona (por ejemplo, un diálogo ya visto).

Para crear un interactuable nuevo basta un script con `get_interaction_text() -> String` e `interact(player)`. Durante una conversación con cámara pesada o fija, o mientras se eligen opciones, la interacción está bloqueada.

Puertas actuales (`scripts/ui/Puertas/`):

| Script | Qué hace | Export |
|---|---|---|
| `Puerta Casa.gd` | fade out y cambia de escena. Con `bloqueada = true` no abre (al intentarlo muestra "No abre") hasta que se llama a `desbloquear()` | `scene_to_load`, `bloqueada` |
| `puerta del tren.gd` | ídem, con otro texto. En la estación lleva a `tren.tscn` | `scene_to_load` |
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
| `menu_principal.gd`, `menu_pausa.gd`, `panel_opciones.gd`, `estilo.gd` | Menús | Ver [Menús y pantalla de carga](#menús-y-pantalla-de-carga). |

## Menús y pantalla de carga

Rediseñados el 2026-11-03 para que se vean como el resto del juego: natural, sobrio, como los créditos de una película. Nada de botones con caja ni colores fuertes.

**Estilo compartido** (`scripts/ui/estilo.gd`, se usa con `const Estilo = preload(...)`):

- **Texto**: blanco roto sobre la imagen, con sombra suave.
- **Opciones**: texto gris sin caja, que al pasar el mouse o con el teclado se aclara y le aparece una rayita fina a la izquierda (`Estilo.opcion()`). El mouse le da el foco a la opción, así mouse y teclado nunca resaltan dos a la vez.
- **Sliders**: una línea fina y un punto (`Estilo.slider()`).
- **Velo de película**: viñeta suave, grano muy leve a 24 cuadros por segundo y, si hace falta, el lado izquierdo un poco más oscuro para que se lea el texto (`Estilo.velo()`).
- **Tipografías**: Cormorant Garamond fina para los títulos y Source Sans 3 para el resto. Source Sans 3 es además la **fuente por defecto del proyecto** (`gui/theme/custom_font` en `project.godot`), así que los subtítulos, el cartel de interacción y el menú debug también la usan.
- **Tamaños**: el proyecto no escala la interfaz solo, así que los tamaños salen del alto de la pantalla (`Estilo.escala()`: 1 en 1080). Las interfaces se arman por código y se reacomodan si cambia la resolución.

**Menú principal** (`scenes/ui/menu_principal.tscn` + `scripts/ui/menu_principal.gd`):

- **Fondo**: un aula abandonada de noche (`old_abandoned_classroom.glb`). La luz de la luna entra por las ventanas y dibuja la reja en el piso, y hay niebla de profundidad tenue.
- **Movimiento**: la luz cambia un poco, como si pasaran nubes, y flota polvo (`Polvo`, partículas que solo se ven en la luz). La cámara va y viene muy despacio entre los marcadores `Mundo/Recorrido` (`DesdeA`/`MiraA` ↔ `DesdeB`/`MiraB`, 90 s ida y vuelta) con un vaivén mínimo. Para cambiar el encuadre, mover esos marcadores en el editor.
- **Sonido**: viento afuera (`viento.gd`, generado en tiempo real).
- **Texto**: "RENCOR" en serif fina y espaciada a la izquierda, y debajo "Nueva partida", "Opciones" y "Salir".
- **Entrada**: negro, aparece el aula, después el título y después las opciones. Cualquier tecla o clic la saltea. "Nueva partida" funde a negro (con el viento) y va a la oficina.
- **Continuar**: se sacó, porque hacía lo mismo que "Nueva partida". Vuelve cuando haya partidas guardadas.

**Opciones** (`scripts/ui/panel_opciones.gd`, el mismo panel en los dos menús):

- **Volumen**: de 0 a 100% (0 silencia el bus).
- **Sensibilidad del mouse**: de 1 a 10; 3,3 es la de siempre (0.001).
- "Volver" o Esc vuelven a la lista.

**Menú de pausa** (`menu_pausa.gd`):

- Oscurece el juego y muestra "Seguir", "Opciones", "Volver al menú" y "Salir del juego" a la izquierda.
- Va en el layer 60, encima de los subtítulos.
- Esc reanuda. La misma Esc que lo abrió no lo cierra: espera 0,2 s.

**Pantalla de carga** (`cargador_escenas.gd`):

- Negro con grano. Abajo a la izquierda aparece de a poco el nombre del lugar, como el rótulo de una película, con una línea fina debajo que se llena con la carga.
- Los nombres están en `LUGARES`:
  - `oficina` → "Oficina de maestros"
  - `casa` → "El cuarto de Mateo"
  - `calle` → "Camino a la estación"
  - `estacion_de_tren` → "La estación"
  - `tren` → "El tren"
  - `patio_escuela` → "La escuela"
  - `escuela_por_dentro` → "Los pasillos"
  - El menú y las pruebas van sin nombre.
- Con nombre, la pantalla dura al menos 2,4 s para que se alcance a leer. Antes de cambiar de escena, el rótulo se apaga.

## Input (`project.godot`)

| Acción | Tecla |
|---|---|
| `move_forward/back/left/right` | W / S / A / D (teclas físicas) |
| `jump` | Espacio |
| `run` | Shift |
| `crouch` | Ctrl o C |
| `interact` | E |
| `toggle_flash` | F |
| `pause` | Esc |

Grupos globales: `flashlight`, `door`, `interactable`.

## Exterior de la escuela (`patio_escuela.tscn`)

Escena 5. Script: `scripts/levels/patio_escuela.gd`.

- **Lucas** se crea por código (`lucas.glb`, escala 1) y lo lleva `scripts/characters/acompanante.gd` por `RECORRIDO` (x, z; la altura sale de un rayo al piso): de la vereda a la reja, el costado de la valla policial vieja, el camino del patio y, al separarse, por el costado del edificio hasta la niebla.
- **Charlas**: `escuela_entrada` cuando Lucas llega a la reja (`PARADA_REJA`; mira el edificio). `escuela_patio` cuando los dos llegan a `PARADA_PATIO`. El evento `lucas_accion: irse_por_el_patio` le cambia el recorrido a `SALIDA_LUCAS` (sin esperar al jugador) y al terminar se oculta.
- **Sonido**: `viento.gd` con intensidad 1,6 y la reja (`_chirrido_metal()`, un `AudioStreamWAV` generado: fricción a los tirones que excita tres resonancias). Suena con `sonido: reja_chirria` y sola cada 9–22 s.
- **La pared con los nombres** (`_pared_nombres()`): sobre la tapia baja que da a la vereda (z -4,03, entre x -17 y -15), antes de la reja. MATEO, VALERIA y LUCAS en aerosol gastado, y LUCAS tachado en rojo, más reciente.

## Acompañante (`scripts/characters/acompanante.gd`)

Un personaje (Lucas, o Valeria al final) caminando con el jugador por una lista de puntos, con el cuerpo de captura de movimiento (`CuerpoProcedural` + `npc_caminante.gd`). `preparar(modelo, jugador, puntos, datos)`. En `datos[i]`: `espera` = `"jugador"` (con `distancia`), `"dialogo:<id>"` o `"orden"` (hasta `seguir()`), y `mira`. Emite `llego(indice)`. `guiar = false` lo hace caminar sin esperar al jugador; `cambiar_recorrido()` le da otro camino desde donde está. La calle (`calle.gd`) todavía usa su propia versión.

Desde el 2026-11-14: `preparar(modelo, jugador, puntos, datos, locomocion)` (la locomoción es opcional, por defecto la de Lucas). Le arma al modelo los gestos (`Gestos.preparar`) y los pasos (`Pasos`). En `datos[i]`, `pausa` (s) lo deja quieto ese rato al llegar y `aviso` hace que una parada sin espera igual emita `llego`. Lo usan la casa, la calle, la estación, el patio y la escuela.

## Interior de la escuela (`escuela_por_dentro.tscn`)

Escenas 6 y 7. Script: `scripts/levels/escuela_por_dentro.gd`. El nivel está armado a mano: el pasillo, las aulas, los baños (al norte, z > 42), el cuarto del conserje (`Despensa ponele2`, x -13,7..-11,3) y la sala del director (el mismo modelo que la oficina de la escena 0, corrido). Las puertas teletransportan (`doors/StaticBody3DSalon*`). **Las paredes y los muebles del nivel no tienen colisión** (solo el piso y la sala del director, que se la pone el script): las cosas se ubican con coordenadas, no con rayos.

**Escena 6**:

- **El banco** (`BANCO`, un pupitre del aula): M + V + L y 17/9 rayados sobre la tapa (`Label3D`). Con E, `escuela_banco` → inspección.
- **El espejo roto** (`ESPEJO`, sobre los mingitorios de los baños; `scripts/props/espejo_roto.gd`). Cuando el jugador lo mira de cerca, arranca `escuela_banos`:
  - Valeria aparece detrás de él, en la capa 20, que solo ve la cámara del espejo. Dura 1,3 s y su luz de cara la ilumina solo a ella.
  - Un segundo de silencio.
  - Donde estaba parada queda un papel mojado. Con E se levanta y se lee "MATEO".
- **La mochila** (`MOCHILA`, colgada en la pared del fondo del cuarto del conserje): con E, `escuela_conserje`. Muestra la foto de los tres, que se saca al cargar con `FotoVieja` ([abajo](#foto-vieja)).
- **El pasillo**: cuando el jugador dobla hacia la dirección, Valeria aparece de espaldas junto a la puerta (`VALERIA_PASILLO`), mirándola.
  - La manija de esa puerta pasa a ser de la escena (`manija_oficina`).
  - La primera vez calla el ambiente y arranca `escuela_pasillo` (cámara fija, enfocada en Valeria), y ella se da vuelta en 1,1 s.
  - Después de 2,4 s, `desbloquear: puerta_oficina` (un nodo con ese nombre que crea la escena) abre la puerta: suena, vuelve el ambiente y el jugador pasa a la sala.

**Escena 7, la sala del director**:

- **Llave**: cuelga de un tablero de madera clara con tres ganchos vacíos, más abajo que antes (`GANCHO`). El bronce brilla con la linterna. Con E se agarra.
- **Carta**: se activa con la llave. `oficina_carta` hace entrar el piano (`PianoCarta`) y termina con la fecha, 17/9.
- **Lucas**: entra por la puerta del pasillo y camina hasta quedar a 1,6 m de Mateo (`carta_leida` → `oficina_confesion`). Parado, gira para mirar a Mateo, o a `_lucas_mira`:
  - con `lucas_accion: ir_a_ventana` camina hasta `VENTANA` y mira afuera;
  - en `cl_029` ("La mataste") se da vuelta;
  - en `cl_036` da un paso hacia Mateo.
  - Los gestos de cada línea están en el JSON.
- **La caída** (`camara: caer_al_suelo`, `_caer()`):
  - El jugador entra en cinemática y se apaga su linterna.
  - `CuerpoTendido` pone el cuerpo en el piso, con la cabeza hacia la dirección más despejada a ras del piso, la más cercana a la puerta (`_direccion_despejada()`).
  - La cámara cae en medio segundo hasta quedar al lado de la cabeza, de costado (48°), mirando el piso y el brazo estirado con la llave.
  - La linterna rueda hasta quedar quieta, alumbrando las patas de los muebles, y suena un golpe seco.
  - Lucas queda detrás de la cámara: se lo oye y no se lo ve.
- **Valeria** (`valeria_aparece: marco_puerta_oficina`, `_valeria_final()`):
  - Aparece quieta 2,5 s en la puerta, de frente.
  - Camina (`Acompanante` con `locomocion_valeria`) hasta el lado de la mano de Mateo y gira hacia ella.
  - Se arrodilla y le toma la mano (gesto `tomar_mano`). Silencio total.
  - Después `cl_060` hace volver el piano, más suave, y siguen el fundido a negro, RENCOR y los créditos (`scenes/ui/creditos.tscn`).
- **Ambiente**: `AmbienteEscuela` en toda la escena; `silencio` lo corta.

## Estación de tren (`estacion_de_tren.tscn`)

Escena 3. Script: `scripts/levels/estacion.gd` (2026-11-14). Dos niveles: el hall con molinetes arriba (y ≈ 0,7) y el andén abajo (y = -3,52, x de 4 a 50, las vías del lado de z < 4), unidos por una rampa entre x 1 y 7,5.

- **El tren** (`Tren`, `scripts/ui/subway_car_001.gd`): la escena le pone el meta `manual` en `_enter_tree()` para que no arranque solo. Tiene `pasar_rapido()` (emite `paso_rapido`) y `llegar()` (abre y emite `llego`). Hasta que llega el lento no se puede subir: se le saca la capa 4 al cuerpo.
- **El orden**:
  1. `estacion_anden`: Lucas baja adelante (`Acompanante`) y habla.
  2. Pasa el tren rápido → `tren_rapido`. Valeria aparece al final del andén (`FINAL_ANDEN`), de espaldas. Mientras el jugador camina hacia ella, ella se corre para quedar siempre igual de lejos (el andén "se estira"). La charla espera hasta que camina 7 m o pasan 12 s.
  3. "Ey. El tren ya viene." Valeria desaparece cuando el jugador deja de mirarla.
  4. Lucas va a esperar cerca de donde para la puerta (`ESPERA_TREN`). Cuando el jugador se acerca, `esperando_tren`: un pedazo de la foto en el celular (inspección).
  5. Llega el tren lento. `tren_llega`: Lucas sube primero y se da vuelta desde adentro: "¿Venís?". Al final del andén aparece una figura oscura sentada en un banco (`_figura_sentada()`).
- Para subir, E sobre el tren (`puerta del tren.gd` → `tren.tscn`).

## Sonido generado

Todo esto se sintetiza al cargar o en tiempo real: no hay archivos de audio.

- **Pasos** (`scripts/audio/pasos.gd`, clase `Pasos`): escucha la señal `paso` de un `CuerpoProcedural` y toca una de cuatro variantes del piso, con tono y volumen al azar. Los pisos son `baldosa`, `madera`, `pasto`, `metal` y `asfalto`. El piso sale de la escena (`SUPERFICIES`) y, en el patio y la escuela, de la zona (`_superficie_en`): pasto adentro de la reja, madera en el aula y en la sala del director. El jugador lo crea en `_ready()`; los acompañantes también llevan uno.
- **Ambiente de interior** (`scripts/audio/ambiente_escuela.gd`, clase `AmbienteEscuela`): viento de afuera (`viento.gd`, `volumen_viento`), madera que cruje en puntos al azar cerca del jugador y, cada 70 a 140 s, tres o cuatro pasos sordos lejanos que se cortan (`pasos_lejanos`). Va por el bus `Ambiente`, con reverb de pasillo. `silenciar(s)` corta un rato, `callar()` y `volver()` lo cortan hasta nuevo aviso y `golpe(lugar)` hace el golpe de la caída. Lo usan la escuela, la oficina y la casa.
- **Piano** (`scripts/audio/piano.gd`, clase `PianoCarta`): sintetiza una sola nota (La 3, parciales inarmónicos con caída por parcial y golpe de martillo) y toca las demás cambiándole el tono, con 10 voces. La pieza es en La menor, muy lenta, con pocas notas. Va por el bus `Musica`, con reverb de cuarto chico. `entrar(volumen)`, `subir(volumen)`, `cortar()`, `apagar(segundos)`.

## Inspección de objetos

`scripts/ui/inspeccion.gd` (clase `Inspeccion`, un `CanvasLayer`). `await insp.mostrar(textura, texto, detalle)` oscurece la pantalla y muestra la imagen (opcional) y el texto, sobrio, en Cormorant Garamond. Se cierra con E, Esc o clic y, mientras está abierta, bloquea al jugador. Lo usan las escenas para el evento `inspeccionar`.

## Espejo roto

`scripts/props/espejo_roto.gd` (clase `EspejoRoto`) y `materials/espejo.gdshader`. Una segunda cámara, reflejada en el plano del espejo, dibuja en un `SubViewport` mientras el jugador está cerca y mirando. Los vidrios (un abanico de triángulos desde el golpe, con tres huecos) muestran esa imagen en su posición de pantalla, espejada en X; cada uno la corre un poco, como si estuviera apenas torcido, y la oscurece con manchas y polvo.

- **Plano de recorte**: es la distancia a las esquinas del espejo, así la pared de atrás no tapa el reflejo.
- **Capas**:
  - los vidrios, el marco y la placa del fondo van en la capa 19: el espejo no se ve a sí mismo;
  - el cuerpo del jugador va en la 18: no se refleja, porque en primera persona no tiene cabeza;
  - lo que esté en la capa 20 solo se ve en el espejo (la cámara del jugador la excluye).

## Foto vieja

`scripts/props/foto_vieja.gd` (clase `FotoVieja`): `await FotoVieja.sacar(nodo)` arma en un `SubViewport` con su propio mundo un patio de día. Pone a los tres modelos con su reposo: Lucas un paso afuera, mirando a Valeria (gesto `mirar_costado`), y Mateo y Valeria juntos. Saca la foto y la gasta: colores lavados y amarillentos, viñeta, grano, rayas, el doblez del medio y los bordes comidos. Sin pantalla (headless) devuelve `null`. La usan la escuela (la mochila), la estación (un recorte, en el celular de Lucas) y la casa (dada vuelta, en la heladera).

## Créditos y post-créditos

`scenes/ui/creditos.tscn` + `scripts/ui/creditos.gd`: fondo negro, piano bajito y la lista que sube (la misma que `CREDITOS.txt`, en la raíz). Con E, Esc o clic se adelanta. Al terminar, 3,5 s de negro y `tren.tscn` en modo post-créditos (meta `rencor_postcreditos`, ver [Tren](#escena-del-tren-trentscn)).

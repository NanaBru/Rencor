# Sistema de diálogos

Última revisión: 2026-11-03.

## Piezas

| Pieza | Dónde | Estado |
|---|---|---|
| Datos (fuente única de verdad) | `dialogos/guion.json` | ✅ Tiene todo el guion cargado: 25 conversaciones, 146 nodos y 84 líneas habladas. |
| Editor visual | `tools/editor_dialogos/index.html` | ✅ |
| Sistema en Godot (autoload `Dialogos`) | `scripts/dialogos/dialogos.gd` | ✅ Reproduce líneas, opciones y eventos, con voz y subtítulos. |
| UI (subtítulos, opciones, fundido, título) | `scripts/dialogos/ui_dialogos.gd` | ✅ |
| Disparadores en las escenas | `scripts/dialogos/disparador_dialogo.gd` (`DisparadorDialogo`) | ✅ `al_entrar`, `zona`, `interactuar`; `evento` con `Dialogos.avisar()` |
| Cámara pesada y fija | `scripts/player/jugador.gd` | ✅ |
| Efectos (temblor, vista nublada) | `scripts/player/efectos_camara.gd` | ✅ |
| Escena de prueba | `scenes/pruebas/prueba_dialogos.tscn` | ✅ |

**Regla**: los diálogos se editan solo en el JSON, desde el editor o a mano, nunca en el código. `guion.md` queda como referencia narrativa. Si el guion cambia, se cambia el JSON.

## Decisiones de diseño (definidas con el equipo el 2026-10-25)

- **Los diálogos no se pueden saltar.** Cuando termina una línea (el audio, o el tiempo calculado si no hay audio), empieza la siguiente.
- **Opciones sin tiempo límite** por defecto: el jugador se toma su tiempo. Algunas pueden tener límite para dar tensión (`tiempo_limite` en segundos y `opcion_por_defecto`; si no hay opción por defecto, Mateo se queda callado).
- **Cámara**: nunca una cinemática estática. Cada conversación (o nodo) define `camara`:
  - `libre`: movimiento normal.
  - `pesada`: el jugador puede mirar, pero con un movimiento de cabeza muy duro o lento. Es la que se usa por defecto mientras hablan.
  - `fija`: momentos clave (Valeria se da vuelta, la carta).
- **Animaciones**: cada línea y cada opción puede indicar qué animación hace el personaje (`animacion`). Así, según lo que elija el jugador, el personaje reacciona con una acción distinta. Desde el 2026-11-14 son los gestos por código de `scripts/characters/gestos.gd` (`gestos/asentir`, `gestos/desestimar`, `gestos/senalar`, `gestos/enojo`, `gestos/mirar_suelo`, `gestos/mirar_costado`, `gestos/hombros`, `gestos/suspiro`, `gestos/mano_cara`) y sirven para cualquier personaje que tenga `Gestos.preparar` (Lucas en todas las escenas, Valeria). El reposo es `Gestos.REPOSO` (`loco/reposo`).
- **Idiomas**: español e inglés. El texto en inglés todavía está vacío; el editor muestra cuántos faltan.
- **Doblaje** (es el corazón del juego): ver abajo.

### Decisiones del 2026-11-03 (al implementarlo)

- **Estilo natural y realista**: subtítulos como los de una película. Texto blanco con sombra suave, sin cajas, sin brillos ni colores fuertes. Arriba, el nombre en mayúsculas chicas, con un tono apagado del color del personaje. Nada de efectos llamativos en ninguna parte de la UI.
- **Cuando habla alguien que está en la escena (Lucas), el jugador lo tiene que estar mirando.** Si no, parecería que Lucas le habla a la pared mientras el jugador se va a explorar. Por eso, con cámara `pesada`:
  - la vista **gira sola hacia la cara del que habla** (como cuando alguien te habla y girás la cabeza);
  - se puede apartar con el mouse, pero **cuesta cada vez más** hasta un máximo de 25°, y al soltar vuelve sola;
  - el jugador **puede caminar, pero no alejarse más de 3 m** del que habla. Si Lucas camina, el jugador lo acompaña;
  - **no se puede interactuar** (abrir puertas, agarrar cosas) mientras dura la conversación.
- Si no hay nadie en la escena (voz en off, Mateo solo), la cámara `pesada` solo hace el mouse más lento.
- **Opciones**: se eligen con la rueda del mouse, W/S o las flechas, o con 1-2 para ir directo a una, y se dicen con E (también Enter o clic). El mouse sigue capturado. Mientras están en pantalla el jugador no camina (W/S cambian la opción).
- El jugador **puede caminar siempre** durante las conversaciones, salvo con el evento `bloquear_jugador`, con la cámara `fija` o mientras elige una opción.

## Formato de `guion.json`

```jsonc
{
  "idiomas": ["es", "en"],
  "ruta_audio": "res://audio/voces/{idioma}/{id}.ogg",
  "personajes": { "lucas": { "nombre": "Lucas", "color": "#ff8a65", "con_voz": true, "animaciones": ["gestos/asentir", "gestos/hombros", ...] } },
  "eventos": [ { "nombre": "vista_nublada", "descripcion": "...", "parametros": ["segundos"] } ],
  "conversaciones": [
    {
      "id": "casa_llega_lucas", "escena": "casa", "titulo": "...",
      "disparador": "evento:lucas_llega",   // al_entrar | interactuar:objeto | zona:nombre | evento:nombre
      "camara": "pesada", "descripcion": "...", "inicio": "ca_201",
      "nodos": [
        { "id": "ca_230", "tipo": "linea", "personaje": "lucas",
          "texto": { "es": "...", "en": "..." }, "acotacion": "cómo se dice",
          "animacion": "gestos/asentir",
          "eventos": [ { "nombre": "vista_nublada", "parametros": { "segundos": 1 } } ],
          "nota": "qué pasa en escena", "pista": "lectura del final",
          "grabado": { "es": "texto exacto que se grabó" },
          "siguiente": "ca_231", "pos": { "x": 0, "y": 0 } },
        { "id": "ca_236", "tipo": "opciones", "tiempo_limite": 0,
          "opciones": [ { "id": "ca_236_a", "texto": { "es": "Bueno. Vamos." }, "animacion": "", "siguiente": "ca_240" } ] },
        { "id": "ca_242", "tipo": "evento", "eventos": [ ... ], "nota": "...", "siguiente": "ca_243" }
      ]
    }
  ]
}
```

- **Tipos de nodo**:
  - `linea`: un personaje habla.
  - `opciones`: el jugador elige. Cada opción es una línea que dice Mateo, con su propio ID y su propio audio.
  - `evento`: pasa algo, sin texto.
- Si un nodo no tiene `siguiente`, ahí termina la conversación.
- `eventos` en una `linea` se disparan cuando empieza esa línea.
- `pos` es solo la posición en el editor; Godot la ignora.
- Al guardar, el editor quita los campos vacíos.

## IDs y doblaje

- Cada línea y cada opción tiene un **ID fijo** (`ca_230`, `ca_236_a`). **Nunca se renumeran**: si se agrega una línea, toma el siguiente número libre (`ca_303`), aunque quede "desordenado".
- El audio se busca por convención: `res://audio/voces/{idioma}/{id}.ogg`, por ejemplo `audio/voces/es/ca_230.ogg`. Para doblar, alcanza con exportar los archivos con ese nombre.
- Si una línea **no** tiene audio, el subtítulo dura un tiempo calculado según el largo del texto.
- **Audio desactualizado**: al marcar una línea como grabada en el editor, se guarda el texto exacto (`grabado.es`). Si después se cambia el texto, el editor avisa que hay que regrabar.
- Los personajes con `con_voz: false` (Valeria, la carta) no tienen audio.

## Cómo usar el editor

1. Abrir `tools/editor_dialogos/index.html` con **Chrome o Edge** (doble clic).
2. Hacer clic en **Abrir guion.json** y elegir `dialogos/guion.json`. Las próximas veces aparece **Reabrir guion.json**.
3. Editar:
   - Clic en un nodo para editarlo en el panel derecho.
   - Arrastrar desde un ● hasta otro nodo para conectarlos. Si se suelta en el vacío, se crea una línea nueva.
   - **+ Línea / Opciones / Evento después** inserta un nodo en medio de la cadena.
   - **Leer como guion** muestra la conversación como libreto. **Guion completo** muestra todas. Clic en un ID para ir a ese nodo.
   - **Revisar** lista conexiones rotas, nodos sueltos, textos vacíos, audios desactualizados y traducciones que faltan.
4. **Ctrl+S** guarda directo en el archivo. En Firefox se descarga una copia y hay que reemplazarla a mano.
5. Si se cierra sin guardar, al volver aparece **Recuperar borrador**.

## Sistema en Godot

### Autoload `Dialogos` (`scripts/dialogos/dialogos.gd`)

Lee `dialogos/guion.json` al arrancar el juego.

| Función | Qué hace |
|---|---|
| `iniciar(id)` | Empieza una conversación. Devuelve `false` si ya hay otra en curso (no se encolan). |
| `avisar(nombre)` | Empieza la conversación cuyo disparador es `evento:<nombre>`. Por ejemplo, `Dialogos.avisar("lucas_llega")`. |
| `detener()` | Corta la conversación en curso. |
| `registrar_personaje(id, nodo, reposo)` | Le dice qué nodo de la escena es ese personaje (`"lucas"`). Sirve para que el jugador lo mire cuando habla y para sus animaciones. `reposo` es la animación en loop a la que vuelve después de cada gesto. |
| `retener()` / `soltar()` | La escena hace esperar a la conversación. Por ejemplo, al recibir `lucas_accion: entrar_cuarto` llama a `retener()` y, cuando Lucas terminó de entrar, a `soltar()`. |
| `enfocar(personaje)` | El jugador pasa a mirar a ese personaje aunque no esté hablando (por ejemplo, cuando Lucas termina de entrar al cuarto y la que sigue es una línea de Mateo). Solo con una conversación en curso. |
| `ya_vista(id)`, `reiniciar()` | Qué conversaciones ya se vieron. `reiniciar()` lo olvida; se llama al apretar Jugar, al volver al menú y desde el menú debug. |
| `quitar_fundido(segundos)` | Saca el fundido que dejaron `fundido_negro` o `fundido_blanco`. |
| `idioma` | `"es"` o `"en"`. Si falta la traducción, usa el español (texto y voz). |

**Señales**: `conversacion_iniciada(id)`, `linea_iniciada(id, personaje, texto)`, `opciones_mostradas(id)`, `opcion_elegida(id)`, `evento(nombre, parametros)` y `conversacion_terminada(id)`.

**Cómo reproduce**:

- **Línea**: muestra el subtítulo, reproduce la voz (`audio/voces/{idioma}/{id}.ogg`, si existe) y espera lo que dura el audio. Sin audio, espera 1,2 s + 0,055 s por letra (entre 2 y 9 s). Entre líneas hay 0,35 s de silencio. Si la línea tiene `animacion`, la hace el personaje que habla.
- **Opciones**: Mateo dice la opción elegida (con su propio audio). La `animacion` de una opción la hace **el otro personaje**, como reacción. Si hay `tiempo_limite` y se acaba, usa `opcion_por_defecto` (id o número). Si no hay opción por defecto, Mateo se queda callado y la conversación sigue por el `siguiente` del nodo o, si no tiene, por el de la primera opción.
- **Evento**: dispara todos los eventos del nodo juntos. Espera solo a los que tienen duración (`esperar`, `fundido_negro`, `fundido_blanco` y `mostrar_titulo`) y a las retenciones de la escena.
- **Foco**: cuando habla un personaje registrado y visible, pasa a ser el foco: el jugador lo mira. Cuando habla Mateo, el foco sigue en el último que habló.
- **Cámara**: usa la `camara` de la conversación, o la del nodo si la tiene (solo para ese nodo).
- Al terminar, se liberan todos los bloqueos que puso la conversación (incluido `bloquear_jugador`).
- Si cambia la escena, la conversación se corta y se borra el fundido.
- La pausa (Esc) congela la conversación y la voz.

**Eventos que resuelve el sistema**: `esperar`, `bloquear_jugador`, `desbloquear` (busca el nodo por nombre en la escena y llama a `desbloquear()` o pone `bloqueada = false`), `temblor_camara`, `vista_nublada`, `fundido_negro`, `fundido_blanco` y `mostrar_titulo`.

**Eventos que tiene que manejar cada escena**: `valeria_aparece`, `valeria_desaparece`, `valeria_fuera_de_foco`, `lucas_accion`, `inspeccionar`, `llamada_celular`, `cortar_llamada`, `sonido`, `ambiente`, `musica`, `silencio` y `camara`. (`notificacion_celular` ya no se usa: desde el 2026-11-03 Lucas llama por teléfono.) Llegan por la señal `evento`. Si nadie la escucha, la consola avisa una vez: `[Dialogos] Nadie maneja todavía el evento '...'`.

```gdscript
func _ready():
	Gestos.preparar($Lucas, preload("res://models/animaciones/locomocion_lucas.res"))
	Dialogos.registrar_personaje("lucas", $Lucas, Gestos.REPOSO)
	Dialogos.evento.connect(_al_evento)

func _al_evento(nombre: String, parametros: Dictionary):
	if nombre == "lucas_accion" and parametros.accion == "entrar_cuarto":
		Dialogos.retener()
		await lucas_entra_al_cuarto()
		Dialogos.soltar()
```

### Disparadores (`DisparadorDialogo`)

Un `Area3D` con el script `scripts/dialogos/disparador_dialogo.gd`. Se le escribe el id en `conversacion` y **el tipo se lee del JSON**:

| Disparador en el JSON | Qué hay que poner en la escena |
|---|---|
| `al_entrar` | Solo el nodo. Arranca a los `retraso` segundos (1 s por defecto, para que termine el fundido de entrada). |
| `zona:nombre` | `CollisionShape3D` hijos que marquen la zona. Tienen que cubrir ~1 m de alto, que es donde está el centro del jugador. La zona se revisa a mano porque el jugador no tiene capa de colisión. |
| `interactuar:objeto` | Un `StaticBody3D` hijo en la capa 3 o 4 (las que ve el raycast del jugador). Muestra `texto_interaccion` y arranca con E. |
| `evento:nombre` | No hace nada solo: lo arranca un script con `Dialogos.avisar("nombre")`. |

Con `solo_una_vez = true` (por defecto), una conversación ya vista no se vuelve a disparar.

El editor muestra un aviso amarillo en los disparadores sin forma (`al_entrar`, `interactuar`) porque un `Area3D` sin `CollisionShape3D` hijo da ese aviso. Ese aviso es normal.

### Cámara en el jugador (`jugador.gd`)

`Dialogos` llama a `camara_dialogo(modo, foco)`, `bloquear_movimiento(razon, activo)`, `bloquear_interaccion(razon, activo)`, `temblar(segundos, fuerza)` y `vista_nublada(segundos)`. Los valores se ajustan en el inspector del jugador, grupo **Cámara en diálogos**:

| Export | Valor | Qué es |
|---|---|---|
| `sensibilidad_pesada` | 0.35 | Proporción de la sensibilidad normal del mouse con cámara pesada. |
| `desvio_maximo` | 25° | Cuánto se puede apartar la vista del que habla. |
| `zona_libre` | 6° | Margen alrededor de la cara que no tira de la vista (para que no se sienta sobre rieles). |
| `retorno_pesada` / `retorno_fija` | 1.4 / 4.0 | Qué tan rápido vuelve la vista al que habla. Desde 130° de espaldas tarda ~1,5 s. |
| `distancia_maxima_dialogo` | 3 m | No se puede alejar más que esto del que habla. |

El punto que se mira es la cabeza del personaje: el hueso `mixamorig_Head` (o el primero que termine en "head"). Si el nodo tiene un método `punto_mirada()`, se usa ese.

### Efectos (`efectos_camara.gd`)

- **Temblor**: suma de senos (no saltos al azar), así que se siente orgánico. `fuerza` 1 equivale a unos 2°. Aguanta la primera mitad del tiempo y se apaga en la segunda.
- **Vista nublada**: los bordes se oscurecen en un óvalo suave, sin contorno marcado (como al pararse de golpe), y la imagen baja un poco de brillo. Sube en el 35% del tiempo, se mantiene el 20% y baja en el 45% restante. Trae un temblor leve.

### Escena de prueba (`scenes/pruebas/prueba_dialogos.tscn`)

Se abre con F6 o desde el menú debug (F1). Tiene a Lucas parado enfrente, un teléfono en una mesa (disparador `interactuar`, `casa_telefono`) y una zona marcada en el piso a la derecha (disparador `zona`, `escuela_patio`).

| Tecla | Qué hace |
|---|---|
| Tab / Shift+Tab | Elegir conversación |
| Enter | Empezarla |
| Retroceso | Cortarla |
| L | Lucas camina de un lado a otro (para probar que la vista lo sigue) |
| T / Y | Temblor / vista nublada |
| I | Cambiar idioma |

El evento `lucas_accion` hace caminar a Lucas 1,5 s con `retener()`/`soltar()`, como ejemplo.

### Dónde se usa

- **Oficina (escena 0)**: nodo `DialogoMonologo` (`oficina_monologo`, `al_entrar`). La `PuertaSalida` arranca con `bloqueada = true`: al apretar E muestra "No abre". El último nodo del monólogo la desbloquea.
- **Casa (escena 1)**: `casa.gd` registra a Lucas (con `Gestos.REPOSO`) y lo oculta hasta que entra. Después del despertar vibra el celular en la mesa de noche; al atenderlo, `casa.gd` llama a `Dialogos.avisar("lucas_llega")` y arranca `casa_llega_lucas`. La llamada (`ca_201`, `ca_203`, `ca_204` y las opciones `ca_202`) va con `camara: libre`: se puede caminar mientras habla por teléfono. Como Lucas está oculto, sus líneas por teléfono no mueven la vista. En `lucas_accion: entrar_cuarto` (`ca_210` / `ca_220`), `casa.gd` retiene la charla, abre la puerta del cuarto, hace entrar a Lucas caminando, lo enfoca con `enfocar("lucas")` y la suelta. El 2026-11-03 se cambió, sin renumerar, la notificación "Ya estoy afuera" por la llamada: `ca_201` pasó a `llamada_celular` y se agregaron `ca_203` y `ca_204` (Lucas pregunta si puede pasar); `ca_210` y `ca_220` suman `cortar_llamada`. Todavía faltan `casa_despertar` (Valeria en la puerta), los objetos y `valeria_fuera_de_foco`. Ver [arquitectura.md](arquitectura.md#casa-casatscn).
- **Calle (escena 2)**: `DialogoInterseccion` (`ciudad_camino`, zona en la esquina de la T). Lucas se queda parado en la esquina mirando la escuela mientras dura la charla y después sigue hacia el subte (`calle.gd`). `ciudad_pared` no está enchufada a propósito: la pared con los nombres se ve en el mundo, sin ninguna interacción ni cartel (las pistas nunca se señalan). Ver [arquitectura.md](arquitectura.md#calle-calletscn).
- **Estación (escena 3)**: `estacion.gd` arranca `estacion_anden` y avisa `tren_rapido`, `esperando_tren` y `tren_llega` en orden (ver arquitectura.md). Maneja `valeria_aparece: final_anden`, `valeria_desaparece`, `inspeccionar: celular_lucas_foto`, `lucas_accion: subir_tren` y `silencio`.
- **Tren (escena 4)**: `DialogoTren` (`tren_charla`, `al_entrar`). `tren.gd` maneja `valeria_aparece`, `valeria_desaparece`, `sonido: tren_frena` (con `retener()` hasta que el tren para) y `silencio`. El 2026-11-03 se agregaron a la charla, sin cambiar IDs, los eventos de Valeria: `tr_202` (aparece en `ventana_tren`), `tr_204` (pasa a `fondo_vagon`) y `tr_208` (desaparece al frenar). Ver [arquitectura.md](arquitectura.md#escena-del-tren-trentscn). También `tren_campera` (con E en la campera) y `tren_figura` (al acercarse al fondo).
- **Patio (escena 5)**: `escuela_entrada` y `escuela_patio`, más `lucas_accion: irse_por_el_patio`.
- **Escuela por dentro (escenas 6 y 7)**: `escuela_banco`, `escuela_banos` (al mirar el espejo), `escuela_conserje`, `escuela_pasillo` (al tocar la manija), `oficina_carta`, `oficina_confesion`. Maneja `musica`, `silencio`, `ambiente`, `inspeccionar`, `valeria_aparece` (`reflejo_espejo`, `marco_puerta_oficina`), `valeria_desaparece`, `lucas_accion: ir_a_ventana` y `camara: caer_al_suelo`. Al terminar la confesión, créditos.
- **Casa, objetos y Valeria (2026-11-14)**: `casa_despertar` (al terminar el despertar), `casa_telefono`, `casa_foto`, `casa_cuchillo` (con E) y `casa_cocina_valeria` (`evento:linterna_recogida`). `valeria_fuera_de_foco` hace la regla de la mirada.

## Pendiente

- `ciudad_pared` sigue sin enchufar a propósito (la pared se ve sin que el juego la señale). `postcreditos` no usa la charla: lo arma `tren.gd`.
- **Voces**: todavía no hay ningún `.ogg` en `audio/voces/`; todo usa el tiempo calculado.
- **Menú de opciones**: elegir idioma y activar o desactivar subtítulos.
- **Carta de Valeria**: hoy se muestra como subtítulo. El guion pide letra manuscrita en pantalla.
- **Export**: todavía no hay preset de exportación (`export_presets.cfg`). Al crearlo, agregar `dialogos/*.json` en "Include non-resource files"; si no, el juego exportado no encuentra el guion.

# Sistema de diálogos

Última revisión: 2026-10-25.

## Piezas

| Pieza | Dónde | Estado |
|---|---|---|
| Datos (fuente única de verdad) | `dialogos/guion.json` | ✅ Tiene todo el guion cargado: 25 conversaciones, 146 nodos y 84 líneas habladas. |
| Editor visual | `tools/editor_dialogos/index.html` | ✅ |
| Sistema en Godot (autoload que reproduce los diálogos) | — | ❌ pendiente |

**Regla**: los diálogos se editan solo en el JSON, desde el editor o a mano, nunca en el código. `guion.md` queda como referencia narrativa. Si el guion cambia, se cambia el JSON.

## Decisiones de diseño (definidas con el equipo el 2026-10-25)

- **Los diálogos no se pueden saltar.** Cuando termina una línea (el audio, o el tiempo calculado si no hay audio), empieza la siguiente.
- **Opciones sin tiempo límite** por defecto: el jugador se toma su tiempo. Algunas pueden tener límite para dar tensión (`tiempo_limite` en segundos y `opcion_por_defecto`; si no hay opción por defecto, Mateo se queda callado).
- **Cámara**: nunca una cinemática estática. Cada conversación (o nodo) define `camara`:
  - `libre`: movimiento normal.
  - `pesada`: el jugador puede mirar, pero con un movimiento de cabeza muy duro o lento. Es la que se usa por defecto mientras hablan.
  - `fija`: momentos clave (Valeria se da vuelta, la carta).
- **Animaciones**: cada línea y cada opción puede indicar qué animación hace el personaje (`animacion`). Así, según lo que elija el jugador, el personaje reacciona con una acción distinta.
- **Idiomas**: español e inglés. El texto en inglés todavía está vacío; el editor muestra cuántos faltan.
- **Doblaje** (es el corazón del juego): ver abajo.

## Formato de `guion.json`

```jsonc
{
  "idiomas": ["es", "en"],
  "ruta_audio": "res://audio/voces/{idioma}/{id}.ogg",
  "personajes": { "lucas": { "nombre": "Lucas", "color": "#ff8a65", "con_voz": true, "animaciones": ["CharacterArmature|Walking", ...] } },
  "eventos": [ { "nombre": "vista_nublada", "descripcion": "...", "parametros": ["segundos"] } ],
  "conversaciones": [
    {
      "id": "casa_llega_lucas", "escena": "casa", "titulo": "...",
      "disparador": "evento:lucas_llega",   // al_entrar | interactuar:objeto | zona:nombre | evento:nombre
      "camara": "pesada", "descripcion": "...", "inicio": "ca_201",
      "nodos": [
        { "id": "ca_230", "tipo": "linea", "personaje": "lucas",
          "texto": { "es": "...", "en": "..." }, "acotacion": "cómo se dice",
          "animacion": "CharacterArmature|Thoughtful_Head_Nod",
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

## Pendiente (sistema en Godot)

- **Autoload `Dialogos`**: lee el JSON y ofrece `iniciar(id_conversacion)`. Reproduce las líneas con audio (o con el tiempo calculado), muestra los subtítulos, las opciones (con temporizador opcional), dispara los eventos y emite señales (`linea_iniciada`, `evento`, `conversacion_terminada`).
- **UI**: subtítulo abajo con el nombre del personaje y opciones elegibles con el mouse o el teclado.
- **Cámara pesada** en `jugador.gd`.
- **Disparadores** en las escenas: zonas, interacciones y eventos.
- **Export**: agregar `dialogos/*.json` en "Include non-resource files" del preset de exportación.

# Pendientes: darle vida al juego

Hoja de ruta acordada el 2026-11-05. La historia ya se puede jugar de punta a punta, así que el juego está "terminado" en cuanto a recorrido. Lo que falta es que **se sienta**. El jugador tiene que vivir lo que vivió Mateo: la traición, el odio, el dolor, la envidia. Ese es el criterio para decidir cada cosa de esta lista.

Las tareas van en el orden en que conviene hacerlas. Al terminar una, se tacha acá y se anota en el [changelog](changelog.md).

## 0. Cerrar la historia (lo que falta del guion)

- [x] **La llave en el gancho no se distingue bien** (2026-11-14: cuelga más abajo, de un tablero de madera clara con ganchos vacíos, y el bronce brilla con la linterna) (sala del director, `escuela_por_dentro.gd`). Es chica, oscura y está contra una pared oscura. Opciones: un brillo leve del metal con la linterna, colgarla más abajo y más cerca de la puerta, o un tablero de llaves claro detrás.
- [x] **El pasillo de la escuela** (2026-11-14: banco con M + V + L, espejo roto con reflejo real y Valeria detrás, papel mojado, mochila del conserje con la foto): los puntos del guion entre la entrada y la oficina (el banco, el espejo de los baños, la mochila del conserje). Hoy se va directo a la sala.
- [x] **Valeria dándose vuelta en la puerta** (escena 6).
- [x] **Lucas durante la confesión** (va a la ventana, se da vuelta en "La mataste", da un paso hacia Mateo; gestos por línea): las acciones del guion (`lucas_accion`, ir hasta la ventana, etc.). Hoy se queda parado.
- [x] **El clímax** (la cámara cae, la linterna rueda, el cuerpo igual que en la escena 0, Valeria se arrodilla y le toma la mano, RENCOR, créditos y post-créditos): la muerte de Mateo, Valeria tomándole la mano, el fundido a blanco y el título RENCOR.
- [x] **El piano de la carta** (sintetizado por el juego: `scripts/audio/piano.gd`) (evento `musica`): falta la pista.
- [x] **La pared con los nombres** en el patio, y los pasos (pasto, baldosa, metal del tren).
- [x] **Migrar la calle a `acompanante.gd`**. Lucas en la casa y en el tren todavía usa las animaciones viejas.

## 1. Creatividad en todas las escenas

Antes de tocar nada, repasar cada escena con una pregunta: *¿qué siente Mateo acá y cómo se lo hacemos sentir al jugador?* Se anotan ideas por escena en [narrativa.md](narrativa.md), en una sección "Ideas" debajo de cada una. Algunos recursos para eso:

- **Detalles ambientales que cuentan la historia sin palabras.** Fotos viejas de los tres, cosas de Valeria en lugares donde no deberían estar, mensajes en el celular.
- **Momentos en que el jugador decide algo chico que después pesa.** Mirar o no mirar, tocar algo o no, responder frío o cálido.
- **Pistas tempranas de la traición** que en una segunda partida se leen distinto (Lucas mirando el celular, cortando una llamada, un comentario que no cierra).
- **Ritmo.** Alternar calma con tensión: silencios largos, un ruido fuera de lugar, una luz que parpadea justo cuando se nombra a alguien.

## 2. Personajes vivos en los diálogos

Hoy, cuando hablan, los personajes están tiesos: quietos, mirando al frente, con la misma pose de reposo. Hace falta:

- [~] **Mirada**: que el que habla mire a quien le habla, con la cabeza y los ojos, y que la desvíe en las líneas incómodas. Se puede hacer por código encima de la animación, igual que las piernas en `cuerpo_procedural.gd`. (Parcial: los NPC giran el cuerpo hacia quien les habla y desvían la mirada con los gestos `mirar_suelo` y `mirar_costado`. Falta mover la cabeza y los ojos por código.)
- [x] **Gestos al hablar** (por código: `scripts/characters/gestos.gd`, sobre el reposo de captura de cada personaje): manos, hombros y peso cambiando de pierna. Opciones:
  - capturas de movimiento libres de gente hablando, como el CMU Motion Capture Database o los gestos conversacionales de BEAT/ZEGGS (revisar licencias antes de usar);
  - o gestos por código, con pequeñas variaciones aleatorias encima del reposo.
- [x] **Acciones por línea** (campo `animacion` con `gestos/...`, sirve para cualquier personaje registrado; ver dialogos.md): que cada línea de `dialogos/guion.json` pueda pedir un gesto o acción (mirar la ventana, cruzarse de brazos, dar un paso atrás). El evento `lucas_accion` ya existe para eso: generalizarlo a todos los personajes y documentarlo en [dialogos.md](dialogos.md).
- [~] **Respiración y micro-movimientos** en reposo, para que nadie quede congelado. (El reposo de captura ya respira y se mueve; falta variar el peso entre piernas.)
- [ ] **Cara**: parpadeo y movimiento de boca al hablar. Los modelos MPFB pueden llevar shape keys de expresiones si se exportan con ellas.

- [ ] **Animaciones que transmitan emoción** (pedido del 2026-11-14). El final es el primer caso: que se vea a Mateo muriéndose (no que caiga y quede quieto) y a Lucas desesperado, con la respiración agitada, las manos en la cabeza, yendo y viniendo. En general, que el cuerpo acompañe lo que se dice en cada momento.

## 3. Mejores modelos de los personajes

Mateo y Valeria salieron del mismo script (`tools/personajes/crear_personaje.py`) y del mismo cuerpo base de MakeHuman. De uno a otro solo cambian el sexo, la edad, la altura, la ropa y el pelo, así que comparten proporciones y se parecen demasiado. Además los dos se ven "espaldudos". Las causas posibles, a confirmar:

- las proporciones por defecto de MPFB, con hombros y torso anchos;
- la ropa, que se infla encima del cuerpo;
- el ajuste de hombros al aplicar la captura de movimiento (`ALINEADOS` en `importar_mocap.gd`), que puede levantarlos o abrirlos.

Tareas:

- [x] Ajustar los modificadores de MPFB por personaje: ancho de hombros, torso, cintura, músculo, peso y proporciones de la cara. Que cada uno tenga su silueta propia: Mateo cansado y más flaco, Valeria más fina, Lucas distinto de los dos.
- [x] Revisar el ajuste de hombros (era eso: la clavícula de XSens sube desde el pecho; ya no se alinea) del importador de captura de movimiento, comparando con el modelo en pose de reposo.
- [x] **Lucas con modelo nuevo** (MPFB). El actual es el `amigo.glb` viejo y no tiene origen registrado (ver [creditos.md](creditos.md)).
- [ ] Caras distintas y reconocibles. Probar exportar las expresiones (shape keys) para el punto 2.
- [x] Después de regenerar un modelo, correr otra vez `tools/mocap/importar_mocap.gd`.

## 4. Mejorar la ambientación

- [ ] Iluminación escena por escena: cada lugar con un tono propio, siempre sobrio y realista (sin neón ni colores saturados).
- [~] Sonido ambiente en todas las escenas: casa, calle, estación, escuela por dentro. Hoy solo el tren y el patio tienen capas propias. (2026-11-14: ambiente de interior generado en la casa, la oficina y la escuela; pasos según el piso en todas las escenas.)
- [x] Música: el piano de la carta y temas para los momentos clave, con licencia clara o hechos por nosotros.
- [ ] Niebla, polvo en el aire, objetos fuera de lugar, desgaste.
- [ ] **Más NPC para dar ambiente** (pedido del 2026-11-14): gente en la calle, en el andén y en el tren, que caminen con la misma captura de movimiento y no llamen la atención.

## 5. Créditos y licencias

El inventario está en [creditos.md](creditos.md). Lo que queda:

- [ ] **Casa y aula 2 (Sketchfab Standard)**: buscar el recibo de compra. Si no hay, reemplazar los modelos.
- [ ] **Patio "Haunted house scene" (CC BY-NC)**: confirmado el 2026-11-14 que está embebido en `patio_escuela.tscn` (usa sus texturas). Si el juego se va a vender, hay que rehacer el patio sin él.
- [x] Borrar los modelos que no se usan y tienen licencia mala: `maduro.glb` y `casa 13mb NO LO USO/`.
- [ ] Averiguar el origen de los sonidos (`audio/sfx/`), de `muro.glb`, del Lucas actual y de las texturas sueltas.
- [ ] Confirmar qué modelos marcados "sin referencia" están embebidos en las escenas.
- [x] Hacer la pantalla de créditos en el juego y un `CREDITOS.txt` con la lista final.
- [ ] Regla de ahora en adelante: **cada recurso nuevo se anota en `creditos.md` el mismo día que entra al proyecto.**

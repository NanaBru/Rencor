# Changelog

Formato: la fecha y, debajo, qué cambió y por qué. Lo más nuevo va arriba.

## 2026-11-14

- **Modelos nuevos de los tres** (`tools/personajes/crear_personaje.py`, ahora con modificadores de MPFB por personaje, recorte y teñido de prendas):
  - **Valeria**: cuerpo de mujer de verdad. Hombros más angostos y caídos, cintura, cadera, cuello y manos más finas, poco músculo. El pantalón de lana era de hombre: ahora usa el jean ajustado de `female_casualsuit01` (la remera de ese conjunto se recorta: la tapa el pulóver). El jean está teñido de gris oscuro y las botinetas de marrón.
  - **Mateo**: más flaco y sin la campera rígida (era lo que lo hacía ver espaldudo). Ahora lleva camisa de jean oscura y jean (`male_casualsuit01`).
  - **Lucas**: modelo nuevo con MPFB (`models/characters/protas/lucas/lucas.glb`). Mide 1,76 m, es más ancho y de piel más morena, con pelo corto oscuro peinado para atrás y camisa rayada bordó. Reemplaza a `amigo.glb` (origen desconocido) en todas las escenas, que se borró junto con sus animaciones.
- **El "espaldudo" venía del importador de captura de movimiento** (`tools/mocap/importar_mocap.gd`). En la captura (XSens), la clavícula arranca en el medio del pecho y sube; en MakeHuman arranca en la base del cuello. Al alinearlas, los hombros quedaban subidos. Ahora las clavículas no se alinean. Además, cada modelo puede abrir o adelantar los brazos (`abrir_brazos`, `adelantar_brazos`): a Valeria se le metían las manos en la cadera.
- **Gestos por código** (`scripts/characters/gestos.gd`): asentir, desestimar, señalar, enojo, mirar el piso, mirar a un costado, hombros, suspiro, mano a la cara, tomar la mano (arrodillada) y sentado (manos que tiemblan). Se arman sobre el reposo de cada personaje y sirven para los tres. Se usan desde `dialogos/guion.json` con `"animacion": "gestos/..."`; 25 líneas de Lucas ya tienen el suyo.
- **Lucas camina con captura de movimiento en todas las escenas**: en la casa y en el tren también, y la calle usa `acompanante.gd` (que ahora admite `pausa` en una parada y otra locomoción).
- **Escuela por dentro (escena 6) completa** (`escuela_por_dentro.gd`):
  - el banco del aula con M + V + L y la fecha (17/9);
  - el espejo roto de los baños, con reflejo real (`scripts/props/espejo_roto.gd`). Al mirarlo, Valeria aparece detrás de Mateo **solo en el reflejo**; al darse vuelta no hay nadie y queda un papel mojado que dice MATEO;
  - la mochila del conserje con la foto de los tres. La foto se saca de verdad: los tres modelos en un patio de día, renderizados aparte y después gastados (`scripts/props/foto_vieja.gd`);
  - Valeria de espaldas junto a la puerta de la dirección: al tocar la manija se da vuelta y lo mira dos segundos, en silencio absoluto;
  - la llave cuelga de un tablero claro y brilla con la linterna.
- **El clímax (escena 7)**: el piano entra con la carta (sintetizado: `scripts/audio/piano.gd`). En la confesión, Lucas va a la ventana, se da vuelta en "La mataste" y da un paso hacia Mateo. Después viene la muerte: la cámara cae al piso, la linterna rueda y el cuerpo queda igual que en la escena 0 (`scripts/characters/cuerpo_tendido.gd`, compartido con la oficina). Valeria entra por la puerta, se arrodilla y le toma la mano. Fundido, RENCOR, créditos (`scenes/ui/creditos.tscn`) y **post-créditos**: Lucas sentado solo en el tren, con las manos temblando; frena, abren las puertas, no baja.
- **Estación (escena 3)** (`scripts/levels/estacion.gd`, nuevo): la escena ya sigue el guion.
  - Lucas camina adelante y habla.
  - Pasa el tren rápido y Valeria aparece al final del andén. Si el jugador camina hacia ella, el andén "se estira"; al volver a mirar, ya no está.
  - Lucas muestra la foto en el celular sin dársela.
  - Llega el tren lento, Lucas sube primero y pregunta "¿Venís?". Al final del andén hay una figura oscura sentada.
- **Casa (escena 1)**:
  - Valeria de espaldas en la puerta al despertar ("Buenos días. ¿Otra vez estás acá?").
  - La **regla de la mirada** (`valeria_fuera_de_foco`): si el jugador deja de mirar a Lucas, ella aparece donde mira.
  - El celular se puede mirar antes de que suene: llamadas perdidas de Val.
  - La foto en la heladera, el cuchillo de la mesada y Valeria en el marco de la cocina al agarrar la linterna.
- **Tren (escena 4)**: la campera de Valeria colgada en un respaldo y la figura sentada al fondo del vagón (si el jugador se acerca, las luces fallan y ya no está).
- **Patio**: la pared con MATEO, VALERIA y LUCAS (tachado) sobre la tapia, antes de la reja.
- **Sonido**:
  - Pasos según el piso, generados (`scripts/audio/pasos.gd`): baldosa, madera, pasto, metal del tren y asfalto.
  - Ambiente de interior generado (`scripts/audio/ambiente_escuela.gd`): viento, madera que cruje y pasos lejanos. Suena en la escuela, la oficina y la casa.
  - La oficina sale con fundido a blanco y 2 s de silencio.
- **Inspección de objetos** (`scripts/ui/inspeccion.gd`): el evento `inspeccionar` muestra el objeto de cerca, con su texto.
- **Licencias**:
  - Se borraron `maduro.glb`, `casa 13mb NO LO USO/` (y la escena de prueba vieja que la usaba), `amigo.glb` y dos modelos de prueba.
  - Nuevo `CREDITOS.txt` y pantalla de créditos.
  - Confirmado que el patio usa "Haunted house scene" (CC BY-NC).
- **Arreglos**: en `cuerpo_procedural.gd`, la normal del piso se interpolaba con `slerp` y fallaba con normales casi iguales (errores de "axis must be normalized").
- **Herramienta**: `tools/personajes/foto_personajes.gd` saca fotos de los tres personajes en el motor, con la animación o un gesto puesto.

## 2026-11-05

- **Hoja de ruta nueva** ([pendientes.md](pendientes.md)). La historia ya se juega entera; ahora toca darle vida. Quedaron anotados, en orden:
  - cerrar lo que falta del guion (entre otras cosas, la llave del gancho, que casi no se ve);
  - meterle creatividad a cada escena;
  - personajes vivos en los diálogos (mirada, gestos, acciones por línea);
  - mejores modelos: Mateo y Valeria comparten proporciones y se ven "espaldudos", y Lucas necesita uno nuevo;
  - ambientación;
  - licencias y créditos.
- **Inventario de licencias** ([creditos.md](creditos.md)). Salió de los datos que Sketchfab guarda dentro de cada `.glb`.
  - La mayoría de los modelos son CC BY 4.0: se pueden usar dando crédito.
  - Hay problemas: la casa y el aula 2 son "Sketchfab Standard" (hace falta el recibo de compra), y el patio "Haunted house scene" es CC BY-NC (no comercial).
  - Sin origen registrado: los sonidos, Lucas y `muro.glb`.

## 2026-11-04 (tercera tanda)

- **La escuela por fuera (escena 5) con Lucas** (`scripts/levels/patio_escuela.gd`). Lucas camina con Mateo desde la vereda hasta la reja, con el mismo cuerpo de captura de movimiento que en la calle.
  - **En la reja**: se para mirando el edificio y arranca `escuela_entrada` ("Sigue igual.", "¿Entramos?"), con la reja que chirría.
  - **La entrada**: pasan por el costado de la valla policial, que sigue atada en el medio.
  - **En el camino del patio**: se para y arranca `escuela_patio` (la cápsula, la llave del depósito, "Vos fijate en la oficina de dirección").
  - **Se separan**: Lucas se va solo por el costado del edificio y desaparece en la niebla.
  - **Sonido**: viento más fuerte que en la calle, y la reja que de vez en cuando se mueve con el viento (chirrido generado).
- **Nuevo componente `scripts/characters/acompanante.gd`**: Lucas caminando con el jugador por una lista de puntos. Es la versión reutilizable de lo que hace la calle: tiene su ritmo, espera al jugador, para en puntos con condiciones (que el jugador esté cerca, que termine una charla, una orden de la escena) y puede irse solo.
- **Adentro de la escuela, el reencuentro en la oficina (escena 7)** (`scripts/levels/escuela_por_dentro.gd`). La sala del director ahora tiene colisiones.
  - **La llave**: la llave del depósito cuelga de un clavo en la pared, al lado del corcho.
  - **La carta**: hay una hoja doblada, sin polvo, sobre un escritorio. Se puede leer recién después de agarrar la llave (`oficina_carta`).
  - **Lucas**: al terminar la carta suena la puerta, entra a la sala y camina hasta quedar frente a Mateo. Ahí arranca la confesión (`oficina_confesion`).
  - **Falta**: el piano de la carta (no hay música todavía), las acciones de Lucas durante la confesión (por ejemplo, ir a la ventana) y el resto del clímax: la muerte de Mateo, Valeria tomándole la mano y el título.

## 2026-11-04 (segunda tanda)

- **Arreglado: Lucas quedaba agachado para siempre después de la escalera** del edificio. La cadera baja para que los pies lleguen a los escalones, pero el cálculo solo sabía bajarla, nunca volver a subirla. Ahora vuelve a subir cuando a la pierna le sobra largo. Lo mismo le pasaba al jugador.
- **Agacharse está apagado** (por ahora el juego no lo usa): `puede_agacharse = false` en `jugador.gd`. El código queda.
- **Valeria tiene modelo** (`models/characters/protas/valeria/valeria.glb`), hecho como Mateo con MPFB: 1,62 m (una cabeza menos que Mateo), unos 18 años, pulóver rojo apagado, pantalón gris oscuro, botinetas y pelo largo oscuro. Parada usa su propia captura de movimiento (`locomocion_valeria.res`). Reemplaza a la silueta oscura hecha con el modelo de Lucas.
  - El script de Blender pasó a `tools/personajes/crear_personaje.py` y arma a los dos personajes (`-- mateo` o `-- valeria`). Se sumaron los paquetes de ropa `shirts01`, `pants01` y `shoes01` de MakeHuman (CC0).
- **La oficina (escena 0) terminada** (`scripts/levels/oficina.gd`):
  - **La sala**: techo (no tenía) y colisiones en paredes y muebles (se atravesaban los escritorios).
  - **La luz**: solo la luna, entrando baja por las ventanas como pide el guion, más un ambiente casi negro.
  - **El cuerpo de Mateo**: boca abajo en el pasillo, delante de donde aparece el jugador, con la cara girada contra el piso (no se ve) y sobre un charco de sangre (`materials/sangre.gdshader`).
  - **La llave del depósito**: se le está cayendo de la mano entreabierta, con la etiqueta "DEPÓSITO". La modelé en Blender: 1.300 triángulos, bronce, argolla y etiqueta de cartón (`tools/props/crear_llave.py`). Es la llave que Mateo agarra en la escena final: la oficina del principio es el final.
  - **El jugador es Lucas** (aunque todavía no se sabe): si mira para abajo ve su buzo, no la ropa de Mateo. El cuerpo del jugador ahora puede cambiar de modelo por escena (`otro_modelo` en `cuerpo_procedural.gd`).
  - **La respiración agitada** del guion: se genera en tiempo real (`scripts/audio/respiracion.gd`), arranca con el monólogo y se acelera en el "Cállate".
- **Tren: ahora se ve la estación al llegar.** Antes había un piso de 1 m y una pared a medio metro de la puerta.
  - **La estación**: es la misma de la escena 3, en espejo a lo largo (el andén sigue del lado de la puerta), con sus luces y su murmullo.
  - **El túnel**: se abre a la derecha y arriba justo donde está la estación.
  - **La llegada**: la estación arranca bien adelante y el tren entra a velocidad antes de frenar, así no aparece de golpe al costado.
- **Sonidos del tren** (`scripts/audio/ambiente_tren.gd`, generados en tiempo real, encima del traqueteo grabado): rumor del túnel, golpes de las ruedas en las juntas del riel (se espacian al frenar), algún chirrido de rueda, zumbido de los tubos del vagón, chillido del freno, escape de aire al parar y aire de las puertas.

## 2026-11-04

- **El cuerpo del jugador ahora se mueve con captura de movimiento real.** Con los pasos calculados a mano, caminar de costado se veía raro:
  - la cadera giraba hasta 90° hacia donde iba;
  - al cambiar de derecha a izquierda, el torso giraba antes que las piernas y el cuerpo quedaba torcido.

  Ahora:
  - **De dónde salen**: las animaciones vienen del dataset 100STYLE (CC BY 4.0): caminar adelante, atrás y de costado, trotar, agachado y parado.
  - **Cómo se mezclan**: en fase, según la dirección y la velocidad. A más velocidad que la captura, el paso se apura y se alarga para que los pies no patinen.
  - **La cadera** mira siempre hacia la cámara. De costado camina de costado de verdad.
  - **Encima de la captura**: IK de piernas (pies sobre escalones y rampas), pies clavados y pasitos al girar parado, la mirada, la linterna y agacharse con la cabeza debajo de la cámara.

  El importador (`tools/mocap/importar_mocap.gd`) busca un ciclo limpio en cada archivo y lo pasa a cada esqueleto. Ver [arquitectura.md](arquitectura.md#cuerpo-procedural).
- **Arreglado**: con la pierna casi derecha, la rodilla podía doblarse para cualquier lado, incluso para atrás. Ahora, en ese caso, la orienta la punta del pie. En las pruebas, ninguna rodilla apuntó para atrás.
- **Mateo tiene modelo propio** (`models/characters/protas/mateo/mateo.glb`). Antes el jugador usaba el modelo de Lucas, hecho con IA y con el esqueleto mal armado: la cadera derecha corrida y manos de un solo dedo.
  - **Cómo es**: lo arma `tools/mateo/crear_mateo.py` en Blender con MPFB (MakeHuman, recursos CC0). Es un hombre de unos 21 años y 1,84 m, con campera oscura, camisa a cuadros, jean y zapatillas gastadas.
  - **Esqueleto**: Mixamo, de 52 huesos, con los cinco dedos de cada mano.
- **Lucas en la calle**:
  - **Camina con el mismo sistema que el jugador**. Antes giraba sobre su eje sin mover los pies ("en un microondas") y, para alcanzar al jugador, aceleraba la animación de caminar hasta verse "a x2". Ahora gira dando pasitos, apoya los pies en los escalones y la animación va a la velocidad real.
  - **Ya no se frena en seco cuando el jugador se para.** Camina a su ritmo y, si el jugador se queda, sigue hasta sacarle unos 4,5 m, frena de a poco, se da vuelta a mirarlo y lo espera. Si el jugador lo alcanza, apura el paso; si se le va muy adelante, trota.
- **Jugador**: de costado camina al 70% de la velocidad (antes 85%). Con la captura, un paso de costado tan rápido abría demasiado las piernas.
- **Créditos**: nuevo [creditos.md](creditos.md) con los recursos de terceros y sus licencias. El de 100STYLE pide crédito en el juego.

## 2026-11-03

- **Escena nueva: la calle** (`scenes/levels/calle.tscn`, escena 2 del guion). La puerta de la casa ya no lleva directo a la estación:
  - **El edificio**: pasillo del 1° piso (el ascensor está fuera de servicio), escalera en U y hall con buzones y puerta de hierro y vidrio.
  - **La calle**: la cuadra de noche con niebla baja, faroles de sodio, veredas de baldosas vainilla, persianas bajas, cables y ventanas prendidas.
  - **La esquina**: en la T aparece la escuela al fondo y arranca la charla `ciudad_camino`.
  - **El final**: la pared con MATEO · VALERIA · LUCAS (el de Lucas tachado) y la escalera del subte, que lleva a la estación.

  Lucas va siempre un paso adelante, al ritmo del jugador; abre la puerta de la calle y se para en la esquina mirando la escuela durante la charla. Ver [arquitectura.md](arquitectura.md#calle-calletscn).
- **Ambiente de la calle**: luz de pasillo con temporizador y pulsadores, viento que adentro se oye apagado y al salir de golpe, y un auto que pasa una vez a lo lejos (solo los faros en la niebla, sonido generado con efecto Doppler).
- **La calle se genera con un script** (`tools/construir_calle/`): junta la geometría en pocas mallas y sale una escena normal. Si se vuelve a correr, pisa los cambios hechos a mano.
- **Materiales nuevos** (`materials/calle/`): vereda, revoque, baldosas, pared con zócalo, azulejos, persiana y ventanas. Usan coordenadas del mundo, ruido precalculado y detalle fino que se apaga con la distancia (sin moiré).
- **Rendimiento en la calle**: sombras solo en los 3 faroles más cercanos y luces de techo con spot. Se probó que una omni con sombra deja el edificio en 5 FPS; ahora anda entre 90 y 160.
- `scripts/props/interactuable.gd`: un objeto que se usa con E y llama a un método de la escena.
- **Tipografía Permanent Marker** (Apache 2.0) para el aerosol de la pared.
- **Pantalla de carga**: "Camino a la estación" para la calle.
- **Menú principal nuevo.** El anterior (botones grises con caja y título rojo) no tenía nada que ver con el estilo del juego.
  - Ahora el fondo es un aula abandonada de noche, con la luna que entra por las ventanas, polvo en la luz, nubes que pasan y viento afuera. La cámara se mueve muy despacio entre los bancos.
  - Encima, "RENCOR" en una serif fina y las opciones como texto sin cajas, que se aclaran con una rayita al pasar el mouse.
  - Entrada desde negro (se saltea con cualquier tecla).
  - Se sacó "Continuar", que hacía lo mismo que "Nueva partida".
  - Ver [arquitectura.md](arquitectura.md#menús-y-pantalla-de-carga).
- **Menú de pausa** con el mismo estilo. Ahora Esc también lo cierra.
- **Opciones** compartidas por los dos menús (`panel_opciones.gd`): volumen en % y sensibilidad del mouse de 1 a 10, con sliders finos.
- **Pantalla de carga nueva**: negro con grano y el nombre del lugar abajo a la izquierda, como el rótulo de una película ("Oficina de maestros", "El cuarto de Mateo", "La estación", "El tren", "La escuela", "Los pasillos"), con una línea fina que se llena. Antes era "Cargando..." con una barra roja.
- **Tipografías** (licencia OFL, en `ui/fuentes/`): Cormorant Garamond para títulos y Source Sans 3 para el resto. Source Sans 3 pasó a ser la fuente por defecto de todo el proyecto (subtítulos incluidos).
- **Estilo compartido** de la interfaz en `scripts/ui/estilo.gd`, y viento generado por código en `scripts/audio/viento.gd`.
- **Arreglo: las piernas del jugador se cruzaban.** De costado, en diagonal y al girar caminando, cada pie pasaba por encima de la línea del otro: las rodillas se cruzaban hasta 35 cm, en el 30–45% de los cuadros. Además, al arrancar a caminar o al cambiar de dirección de golpe, un pie podía quedar clavado mientras el cuerpo se alejaba más de un metro. Ahora:
  - la cadera gira hacia donde camina, hasta 90° (antes 37°), y la columna y el cuello compensan;
  - cada pie se queda de su lado, a 12 cm del otro como mínimo;
  - un pie que quedó demasiado atrás da el paso enseguida;
  - la rodilla apunta entre el pie y la cadera.

  Medido con una prueba automática en 18 movimientos: 0% de cruces. Ver [arquitectura.md](arquitectura.md#cuerpo-procedural).
- **Jugador**: de costado camina al 85% y para atrás al 65% de la velocidad (`factor_costado`, `factor_atras`), como en la realidad.
- **Despertar nuevo en la casa.** El viejo eran tweens sobre el `CharacterBody3D`, y a los 2 s el fundido devolvía el control en medio de la animación: la física y el tween se peleaban, se trababa y la cámara subía y bajaba. Ahora es una cinemática de cámara sin física (`scripts/player/cinematica_camara.gd`), de unos 15 s:
  - los ojos se abren pesados, con parpadeos y la vista borrosa que se aclara;
  - mira el techo y gira la cabeza hacia el cuarto;
  - se incorpora apoyado en un codo, se sienta en el borde, respira hondo y se para;
  - la cámara respira y se mueve con curvas suaves todo el tiempo, y al final devuelve el control sin saltos.

  `jugador.gd`: `iniciar_cinematica()`, `terminar_cinematica()` y `camara_parado()`. `animacion_despertar()` se borró. `efectos_camara.gd`: párpados (`apertura_ojos`) y vista borrosa (`desenfoque`).
- **Celular** (`scripts/props/celular.gd`, nodo `Celular` en la mesa de noche): se arma por código. Vibra con un sonido generado por código, la pantalla se prende con una luz tenue y se atiende con E.
- **La llamada de Lucas**: unos segundos después de levantarse vibra el celular. Al atender, Lucas pregunta por teléfono si puede pasar y el jugador elige "Pasá, la puerta está abierta" o "No seas pesado, ya salgo". Conteste lo que conteste, Lucas abre la puerta del cuarto (ahora se abre de verdad: `casa.gd` separa la hoja de la malla de puertas), entra caminando y la charla `casa_llega_lucas` sigue hasta el final. Ver [arquitectura.md](arquitectura.md#casa-casatscn).
- **Guion**: la notificación "Ya estoy afuera" pasó a ser una llamada, en `guion.md` y en `dialogos/guion.json`, sin renumerar IDs. `ca_201` pasó a `llamada_celular`, son nuevas `ca_203` y `ca_204`, y `ca_210` y `ca_220` suman `cortar_llamada`. La llamada va con `camara: libre`.
- **Diálogos**: `Dialogos.enfocar(personaje)`, para que el jugador mire a alguien que todavía no habló.
- **Escena nueva: interior del tren** (`scenes/levels/tren.tscn`, escena 4). Al subir al tren en la estación se pasa al vagón en marcha. Afuera, el túnel casi negro y las luces que pasan rápido y barren el interior. La cámara vibra y se balancea, y se escucha el traqueteo. Mateo y Lucas van parados uno al lado del otro junto a la puerta, hablando (`tren_charla`). En el silencio después de "¿Vos alguna vez le dijiste algo?", Valeria aparece afuera, del otro lado del vidrio de la puerta por la que mira Lucas, mirando a Mateo. Casi llegando, las luces parpadean y ella está al fondo del vagón. Al frenar desaparece, llega el andén, se abre la puerta y al bajar se pasa al patio de la escuela. Ver [arquitectura.md](arquitectura.md#escena-del-tren-trentscn).
- **Valeria** (`scenes/characters/valeria.tscn`): aparece y desaparece en puntos de la escena y siempre mira al jugador. **El modelo es provisorio** (una silueta oscura hecha con el modelo de Lucas) porque no hay modelo de Valeria.
- **Guion**: se agregaron los momentos de Valeria en la charla del tren, en `guion.md` y en `dialogos/guion.json` (eventos en `tr_202`, `tr_204` y `tr_208`, sin cambiar IDs).
- **Estación**: la puerta del tren ahora lleva a `tren.tscn` en vez de ir directo al patio.
- **Jugador**: `vibrar(fuerza)`, una vibración continua de cámara (traqueteo + balanceo).
- **Sistema de diálogos en Godot** (autoload `Dialogos`, `scripts/dialogos/`). Reproduce las conversaciones de `dialogos/guion.json`: subtítulos, voz (si está el `.ogg`), opciones, eventos y animaciones de los personajes. Señales para que cada escena maneje sus propios eventos (Valeria, Lucas, objetos, sonidos) y `retener()`/`soltar()` para que la charla espere a la escena. Ver [dialogos.md](dialogos.md).
- **Subtítulos y opciones** con estilo natural, como los de una película: texto blanco con sombra suave, sin cajas ni brillos. Las opciones se eligen con la rueda, W/S o 1-2 y se dicen con E.
- **Cámara pesada**: cuando habla alguien que está en la escena (Lucas), la vista gira sola hacia su cara, apartarla cuesta cada vez más (máximo 25°) y el jugador no se puede alejar más de 3 m ni usar nada. Así Lucas nunca le habla a la pared. Con cámara fija no se mira ni se camina.
- **Efectos de cámara** (`scripts/player/efectos_camara.gd`): temblor suave y vista nublada (bordes que se oscurecen en un óvalo suave). Los usan los eventos `temblor_camara` y `vista_nublada`.
- **Disparadores** (`DisparadorDialogo`): un nodo que arranca una conversación al entrar a la escena, al pisar una zona o al interactuar con algo. El tipo se lee del JSON.
- **Oficina**: el monólogo de la escena 0 arranca solo al entrar, y la `PuertaSalida` queda bloqueada ("No abre") hasta que termina. `Puerta Casa.gd` ahora tiene `bloqueada` y `desbloquear()`.
- **Jugador**: grupo `jugador`, bloqueos de movimiento y de interacción por razón, y un interactuable con texto vacío ya no muestra el cartel. El sonido de puerta no suena en puertas bloqueadas ni en disparadores de diálogo.
- **Lucas en la casa**: `casa.gd` lo registra en `Dialogos` (reposo `Waiting_Idle`). Reemplaza a `animar_lucas()`.
- **Escena de prueba** `scenes/pruebas/prueba_dialogos.tscn`: reproduce cualquier conversación con Lucas enfrente, un teléfono para interactuar y una zona en el piso.
- Se comprobó que el modelo de Lucas, como NPC, mira hacia +Z (los docs decían +X).

## 2026-10-30

- **Arreglo: la cámara se daba vuelta al mirar arriba o abajo.** Después de caminar de costado (la cámara se inclina un poco), un movimiento rápido del mouse en el tope pasaba los 90° y la cámara quedaba mirando para atrás, con los controles invertidos. Ahora el ángulo vertical se guarda en `pitch` y nunca se lee de la cámara; el tope de 70° es el export `limite_vertical`.
- **Cuerpo del jugador con animación procedural** (`scripts/player/cuerpo_procedural.gd` + `modificador_cuerpo.gd`). Mateo usa el modelo del amigo (`amigo.glb`) y se mueve sin animaciones hechas a mano: pies que se quedan clavados y dan los pasos solos (IK + un rayo al suelo por pie), cadera con rebote y balanceo, columna que se inclina, brazos que se balancean, respiración, giro en el lugar, correr, agacharse, saltar y aterrizar. En primera persona se ve el cuerpo al mirar abajo, la cabeza no tapa la cámara y la sombra es la del cuerpo entero. Con la linterna encendida, la mano derecha la levanta y la luz sale de ahí. Ver [arquitectura.md](arquitectura.md#cuerpo-procedural).
- **Jugador**: corre con Shift (4.4 m/s), se agacha con Ctrl o C (y no se para debajo de un techo), acelera y frena de a poco, y la cámara acompaña los pasos. **La velocidad al caminar bajó de 4.0 a 2.2 m/s** (export `speed`) para que los pasos se vean naturales. Acciones nuevas en `project.godot`: `run` y `crouch`.
- **Escalones**: la colisión del jugador pasó de cápsula a **cilindro** y el jugador sube solo escalones de hasta 22 cm. Antes se trababa con escalones de 15 cm (la estación tiene escaleras).
- **Escena de prueba del jugador** `scenes/pruebas/prueba_jugador.tscn`: escalones, rampas, terreno irregular, túnel bajo, caja para saltar y linterna, con cámaras de tercera persona, cámara lenta y vista de los pasos. El menú debug (F1) ahora también lista `scenes/pruebas/`.

## 2026-10-25

- **Diálogos**: se creó `dialogos/guion.json` con todo el guion pasado a conversaciones con nodos (líneas, opciones y eventos), IDs fijos para el doblaje, ES y EN (EN vacío por ahora). También se creó el editor visual `tools/editor_dialogos/index.html`: árbol, edición, conexiones, vista de guion, revisión y estado del doblaje. Ver [dialogos.md](dialogos.md).
- **Decisiones de diseño de diálogos**: no se pueden saltar, opciones sin tiempo límite salvo algunas puntuales, cámara "pesada" mientras hablan, animación por línea y por opción, doblaje ES + EN.

## 2026-10-24

- **Lucas en la casa** ahora reproduce `Waiting_Idle` en loop. Lo hace `scripts/levels/casa.gd`, con `animar_lucas(nombre)`, que activa el loop por código porque el `.glb` trae las animaciones sin loop. Es provisorio, para ver cómo se mueve.

- **Flujo completo**: el menú (Jugar) arranca en la oficina, y la `PuertaSalida` de la oficina lleva a la casa. Orden: oficina → casa → estación → escuela por fuera → escuela por dentro (final). El equipo ya colocó la oficina (`Sala del del director`) en `oficina.tscn`.
- **Personaje en `casa.tscn`**: es el nodo `amigo`, una instancia de `models/characters/protas/amigo con animaciones y textura/amigo.glb`.

- **Escena nueva `scenes/levels/oficina.tscn`** (escena 0 del guion). Tiene al jugador, una luz de luna, un ambiente oscuro con niebla normal y un `PisoTemporal` para que el jugador no se caiga. Falta copiar la oficina desde `escuela_por_dentro` y borrar el piso temporal.
- **Pantalla de carga** (`scripts/ui/cargador_escenas.gd`, autoload `Cargador`): fondo negro, "Cargando..." y una barra roja fina. La escena se carga en segundo plano. Todos los cambios de escena (puertas, menús, menú debug) pasan ahora por `Cargador.cambiar_escena(ruta)`.

- **Warnings de animación de la estación**: se quitaron de la animación del andén 102 pistas que apuntaban a 4 NPCs ya borrados. La estación carga sin ningún warning. Ver [estado-tecnico.md](estado-tecnico.md).

- **Menú debug temporal** (`scripts/debug/menu_debug.gd`, autoload `DebugMenu`): se abre con F1 en cualquier escena. Lista automáticamente los niveles de `scenes/levels/`, tiene un botón al menú principal, otro para recargar la escena y un check para tener la linterna. Solo existe en builds de debug. **Hay que sacarlo antes de la versión final.**
- **Niebla y SSIL**: se quitaron `volumetric_fog_enabled` (estación y patio) y `ssil_enabled` (casa), que no funcionan en GL Compatibility. La niebla normal (`fog_enabled`) ya estaba activa en los 4 niveles, así que lo que se ve no cambia. Decisión: **seguir en GL Compatibility**, porque Forward+ pide demasiada GPU.
- **UIDs**: los 4 niveles ya se habían re-guardado en el editor con los UIDs nuevos. Se corrigieron con un script los 11 UIDs viejos que quedaban en `scenes/ui/preuva del jugador.tscn`.
- **Git**: se instaló Git 2.56 y Git LFS en esta PC. Commit de respaldo con el estado de la migración.

- **Migración a Godot 4.7.2**: el proyecto se abrió y se guardó en 4.7 (antes estaba en 4.5). Los warnings que aparecieron están en [estado-tecnico.md](estado-tecnico.md).
- **Se creó `docs/`** con arquitectura, narrativa, estado técnico y este changelog, para no perder contexto entre sesiones.

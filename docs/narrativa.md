# Narrativa

Guion completo: [`../guion.md`](../guion.md). Este archivo es un resumen para orientarse rápido y para seguir qué partes ya están implementadas.

## La idea

Juego narrativo 3D en primera persona, de unos 15–20 minutos. Es terror psicológico, no de monstruos: lo que se busca es golpear emocionalmente al jugador.

- **Mateo**: el protagonista y el jugador. Es la víctima.
- **Lucas**: el mejor amigo. Es el asesino y el rencoroso.
- **Valeria**: la amiga que murió hace tres años y que siempre aparece.

**La trampa**: todo hace creer al jugador que Mateo es el culpable (el cuchillo, la vista nublada, el enojo, ver a Valeria en todos lados). El giro final revela que siempre fue Lucas.

## Reglas de diseño (del guion)

- **Música**: no hay ninguna hasta la carta de Valeria en la oficina; antes, solo sonido ambiente. Ahí entra un piano simple.
- **Silencios**: cortar el ambiente es una herramienta. Pasa cuando aparece Valeria, al tocar la campera y cuando ella le toma la mano a Mateo.
- **Valeria**: nunca habla y siempre está de espaldas o de costado. Aparece cuando el jugador deja de mirar a Lucas y desaparece al acercarse. La única vez que mira de frente es en el pasillo final.
- **Vista nublada**: negro en los bordes y un temblor leve, cada vez que Mateo se acerca emocionalmente a lo que pasó. Nunca es aleatoria.
- **Opciones de diálogo**: ninguna cambia el final. Dan sensación de agencia sobre un resultado inevitable.
- **Pistas**: nunca se señalan (sin íconos ni indicadores). Si el jugador las ve, las ve.

## Escenas y estado de implementación

Leyenda: ✅ hecho · 🟡 parcial · ❌ no empezado.

| # | Escena | Qué pasa | Escena Godot | Estado |
|---|---|---|---|---|
| 0 | Oficina de maestros (in medias res) | Cuerpo en el suelo, voz en off de Lucas en pánico, fundido a blanco. | `oficina.tscn` | 🟡 sala con techo, colisiones y solo luz de luna; el cuerpo de Mateo boca abajo (sin cara a la vista) sobre un charco de sangre, con la llave del depósito cayéndosele de la mano; el jugador es Lucas (su cuerpo); monólogo con subtítulos, temblor, vista nublada y respiración agitada generada; la puerta se desbloquea al terminar. Falta la grabación de la voz en off y el fundido a blanco al salir |
| 1 | Cuarto de Mateo | Despertar, Valeria en la puerta, teléfono con llamadas de "Val", foto, cuchillo, linterna, llega Lucas, primeras opciones de diálogo. | `casa.tscn` | 🟡 despertar nuevo (ojos que se abren, se incorpora, se sienta en el borde y se para), el celular vibra en la mesa de noche, llamada de Lucas con la elección "pasá / ya salgo", Lucas abre la puerta del cuarto y entra, y la charla completa (`casa_llega_lucas`). Falta Valeria en la puerta y sus líneas (`casa_despertar`), `valeria_fuera_de_foco`, los objetos (llamadas perdidas de Val, foto, cuchillo) y la cocina |
| 2 | Ciudad / camino a la estación | Calles con niebla, la escuela a lo lejos, los tres nombres en la pared con el de Lucas tachado. | `calle.tscn` | 🟡 pasillo del edificio, escalera, hall, la cuadra hasta la T, la escuela al fondo, la charla de la esquina (`ciudad_camino`), la pared con los nombres y la bajada al subte. Lucas va un paso adelante todo el camino. Falta: sonido de pasos, el auto con modelo (hoy solo se ven los faros) y ajustar a gusto la ciudad (la genera un script) |
| 3 | Estación de tren | Charla en el andén, pasa el tren rápido, Valeria al final del andén, foto en el celular de Lucas, llega el tren lento. | `estacion_de_tren.tscn` | 🟡 tren rápido y lento, puertas, luces que parpadean, NPCs; falta diálogo y Valeria |
| 4 | Interior del tren | Charla con Lucas, uno al lado del otro. Valeria aparece afuera de la ventana y después al fondo del vagón. Campera de Valeria y figura al final del vagón. | `tren.tscn` | 🟡 vagón en marcha (túnel negro, luces que pasan, vibración, traqueteo), charla completa, Valeria en la ventana y al fondo, frenado, llegada al andén y bajada al patio. Al frenar se ve la estación de llegada (la de la escena 3 en espejo) y hay sonidos de tren generados (ruedas, freno, aire, puertas). Falta la campera, la figura sentada al final del vagón y los NPCs |
| 5 | Exterior de la escuela | Reja, vallas policiales, se separan para buscar la llave. | `patio_escuela.tscn` | 🟡 Lucas camina con Mateo hasta la reja (acompanante.gd), charla de la entrada, pasan por el costado de la valla policial, charla del patio y se separan (Lucas se va solo por el costado del edificio). Viento fuerte y la reja que chirría. Falta la pared con los nombres y el sonido de pasos en el pasto |
| 6 | Interior de la escuela | Banco con iniciales M+V+L, espejo roto en los baños, mochila del conserje, Valeria se da vuelta en el pasillo. | `escuela_por_dentro.tscn` | 🟡 nivel con baños, aulas, sala del director y puertas con teletransporte |
| 7 | La oficina / clímax | Llave, carta de Valeria, confesión de Lucas, muerte de Mateo, Valeria le toma la mano, título RENCOR. | (sala del director en `escuela_por_dentro`) | 🟡 la llave en un clavo de la pared, la carta sin polvo en el escritorio (se lee después de agarrar la llave), Lucas entra y arranca la confesión. Falta el piano, las acciones de Lucas en la confesión y el final (muerte de Mateo, Valeria, título) |
| — | Post-créditos | Lucas solo en el tren, con las manos temblando. | — | ❌ |

## Sistemas que el guion necesita y todavía no existen

- ~~**Diálogos**: voz en off y subtítulos, con opciones de respuesta (de 2 opciones que convergen).~~ ✅ 2026-11-03: autoload `Dialogos`, ver [dialogos.md](dialogos.md). Falta enchufar las conversaciones de cada escena y grabar las voces.
- **Lucas como NPC**: que acompañe, camine adelante y hable mientras camina. (Ya se puede registrar para los diálogos; el jugador lo mira cuando habla. En la calle camina un paso adelante por un recorrido de marcadores (`calle.gd`) y, desde el 2026-11-04, con el mismo cuerpo que el jugador: captura de movimiento, pasitos al girar, pies en los escalones; tiene su propio ritmo y espera al jugador si se queda. Falta llevarlo a la estación y a la escuela, y usar el mismo cuerpo en la casa y el tren.)
- **Apariciones de Valeria**: que dependan de la mirada del jugador (si mira a Lucas o no) y de la distancia, y que desaparezcan. (2026-11-03: ya existe `scenes/characters/valeria.tscn`, que aparece y desaparece en puntos de la escena y siempre mira al jugador; se usa en el tren. Desde el 2026-11-04 tiene modelo propio (`valeria.glb`, MakeHuman, 1,62 m). Falta la regla de la mirada, `valeria_fuera_de_foco`).
- ~~**Efecto de vista nublada**: viñeta y temblor de cámara, disparados por eventos.~~ ✅ 2026-11-03 (`efectos_camara.gd`).
- **Objetos inspeccionables**: teléfono, foto, cuchillo, campera, carta (texto manuscrito en pantalla).
- **Audio dirigido**: cortes de ambiente, silencios puntuales y la entrada de la música.
- **Secuencias guionadas**: cámara en el suelo en la muerte, fundido a blanco, pantalla de título y créditos.
- **Bloqueos de progreso**: ~~la puerta que no responde en la escena 0~~ (✅ 2026-11-03, `bloqueada` en `Puerta Casa.gd`), la llave del depósito.

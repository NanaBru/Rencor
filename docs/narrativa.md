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
| 0 | Oficina de maestros (in medias res) | Cuerpo en el suelo, voz en off de Lucas en pánico, fundido a blanco. | `oficina.tscn` | 🟡 escena creada con el jugador; falta la oficina, el cuerpo, la voz en off y la puerta bloqueada |
| 1 | Cuarto de Mateo | Despertar, Valeria en la puerta, teléfono con llamadas de "Val", foto, cuchillo, linterna, llega Lucas, primeras opciones de diálogo. | `casa.tscn` | 🟡 despertar, linterna, puertas y modelo de Lucas (`amigo.glb`); falta diálogo, Valeria y objetos |
| 2 | Ciudad / camino a la estación | Calles con niebla, la escuela a lo lejos, los tres nombres en la pared con el de Lucas tachado. | ¿`patio_escuela.tscn`? (tiene edificios y tiendas) | ❌ |
| 3 | Estación de tren | Charla en el andén, pasa el tren rápido, Valeria al final del andén, foto en el celular de Lucas, llega el tren lento. | `estacion_de_tren.tscn` | 🟡 tren rápido y lento, puertas, luces que parpadean, NPCs; falta diálogo y Valeria |
| 4 | Interior del tren | Campera de Valeria, figura al final del vagón, charla con Lucas. | — (la puerta del tren lleva directo al patio) | ❌ |
| 5 | Exterior de la escuela | Reja, vallas policiales, se separan para buscar la llave. | `patio_escuela.tscn` | 🟡 nivel armado con puerta a la escuela |
| 6 | Interior de la escuela | Banco con iniciales M+V+L, espejo roto en los baños, mochila del conserje, Valeria se da vuelta en el pasillo. | `escuela_por_dentro.tscn` | 🟡 nivel con baños, aulas, sala del director y puertas con teletransporte |
| 7 | La oficina / clímax | Llave, carta de Valeria, confesión de Lucas, muerte de Mateo, Valeria le toma la mano, título RENCOR. | (sala del director en `escuela_por_dentro`) | ❌ |
| — | Post-créditos | Lucas solo en el tren, con las manos temblando. | — | ❌ |

## Sistemas que el guion necesita y todavía no existen

- **Diálogos**: voz en off y subtítulos, con opciones de respuesta (de 2 opciones que convergen).
- **Lucas como NPC**: que acompañe, camine adelante y hable mientras camina.
- **Apariciones de Valeria**: que dependan de la mirada del jugador (si mira a Lucas o no) y de la distancia, y que desaparezcan.
- **Efecto de vista nublada**: viñeta y temblor de cámara, disparados por eventos.
- **Objetos inspeccionables**: teléfono, foto, cuchillo, campera, carta (texto manuscrito en pantalla).
- **Audio dirigido**: cortes de ambiente, silencios puntuales y la entrada de la música.
- **Secuencias guionadas**: cámara en el suelo en la muerte, fundido a blanco, pantalla de título y créditos.
- **Bloqueos de progreso**: la puerta que no responde en la escena 0, la llave del depósito.

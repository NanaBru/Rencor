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
| 0 | Oficina de maestros (in medias res) | Cuerpo en el suelo, voz en off de Lucas en pánico, fundido a blanco. | `oficina.tscn` | 🟡 sala con techo, colisiones y luz de luna; el cuerpo de Mateo boca abajo sobre un charco de sangre con la llave cayéndosele de la mano (`cuerpo_tendido.gd`, el mismo del final); el jugador es Lucas; monólogo, temblor, vista nublada, respiración agitada y ambiente de interior; al salir, fundido a blanco y 2 s de silencio. Falta grabar la voz en off |
| 1 | Cuarto de Mateo | Despertar, Valeria en la puerta, teléfono con llamadas de "Val", foto, cuchillo, linterna, llega Lucas, primeras opciones de diálogo. | `casa.tscn` | ✅ despertar, Valeria de espaldas en la puerta (`casa_despertar`), el celular con las llamadas perdidas de Val (se mira antes de que suene), la llamada de Lucas, Lucas entra caminando con captura de movimiento, la regla de la mirada (`valeria_fuera_de_foco`), la foto de la heladera, el cuchillo, la linterna y Valeria en el marco de la cocina. Ambiente de interior y pasos en la madera |
| 2 | Ciudad / camino a la estación | Calles con niebla, la escuela a lo lejos, los tres nombres en la pared con el de Lucas tachado. | `calle.tscn` | 🟡 pasillo del edificio, escalera, hall, la cuadra hasta la T, la escuela al fondo, la charla de la esquina, la pared con los nombres y la bajada al subte. Lucas va un paso adelante (`acompanante.gd`). Pasos en el asfalto. Falta el auto con modelo (hoy solo se ven los faros) |
| 3 | Estación de tren | Charla en el andén, pasa el tren rápido, Valeria al final del andén, foto en el celular de Lucas, llega el tren lento. | `estacion_de_tren.tscn` | ✅ `estacion.gd`: Lucas baja adelante y habla, el tren rápido, Valeria al final del andén (el andén se estira si uno se acerca), la foto en el celular, llega el tren lento, Lucas sube primero ("¿Venís?") y la figura sentada al final del andén |
| 4 | Interior del tren | Charla con Lucas, uno al lado del otro. Valeria aparece afuera de la ventana y después al fondo del vagón. Campera de Valeria y figura al final del vagón. | `tren.tscn` | ✅ vagón en marcha, charla completa, Valeria en la ventana y al fondo, la campera de Valeria en un respaldo, la figura sentada al fondo (si uno se acerca, las luces fallan y ya no está), frenado, llegada y bajada al patio. Pasos en el metal |
| 5 | Exterior de la escuela | Reja, vallas policiales, se separan para buscar la llave. | `patio_escuela.tscn` | ✅ Lucas camina con Mateo hasta la reja, la pared con los tres nombres (LUCAS tachado) en la tapia, charla de la entrada, la valla policial, charla del patio y se separan. Viento, la reja que chirría y pasos en el pasto. (El patio usa "Haunted house scene", CC BY-NC: ver creditos.md) |
| 6 | Interior de la escuela | Banco con iniciales M+V+L, espejo roto en los baños, mochila del conserje, Valeria se da vuelta en el pasillo. | `escuela_por_dentro.tscn` | ✅ el banco con M + V + L y 17/9, el espejo roto con reflejo real (Valeria detrás de Mateo, solo en el reflejo) y el papel mojado, la mochila con la foto de los tres, Valeria de espaldas en la puerta de la dirección que se da vuelta. Ambiente generado (viento, madera, pasos lejanos) |
| 7 | La oficina / clímax | Llave, carta de Valeria, confesión de Lucas, muerte de Mateo, Valeria le toma la mano, título RENCOR. | (sala del director en `escuela_por_dentro`) | ✅ la llave en un tablero claro, la carta (con el piano), la confesión con Lucas en la ventana y gestos por línea, la caída (cámara al piso, linterna que rueda, el cuerpo de la escena 0), Valeria se arrodilla y le toma la mano, RENCOR y créditos |
| — | Post-créditos | Lucas solo en el tren, con las manos temblando. | `tren.tscn` (modo post-créditos) | ✅ Lucas sentado solo, las manos temblando; el tren frena, abren las puertas, no baja; sigue. Vuelve al menú |

## Sistemas que el guion necesita y todavía no existen

- ~~**Diálogos**: voz en off y subtítulos, con opciones de respuesta (de 2 opciones que convergen).~~ ✅ 2026-11-03: autoload `Dialogos`, ver [dialogos.md](dialogos.md). Falta enchufar las conversaciones de cada escena y grabar las voces.
- ~~**Lucas como NPC**~~ ✅ 2026-11-14: camina con captura de movimiento en todas las escenas (`acompanante.gd`), con gestos por línea (`gestos.gd`) y pasos.
- ~~**Apariciones de Valeria**~~ ✅ 2026-11-14: la regla de la mirada (`valeria_fuera_de_foco`, en la casa), el andén que se estira, el reflejo del espejo, el pasillo y el final. Modelo nuevo con cuerpo de mujer.
- ~~**Efecto de vista nublada**: viñeta y temblor de cámara, disparados por eventos.~~ ✅ 2026-11-03 (`efectos_camara.gd`).
- ~~**Objetos inspeccionables**~~ ✅ 2026-11-14 (`scripts/ui/inspeccion.gd`): teléfono, foto de la heladera, cuchillo, campera, banco, papel, foto de la mochila y el celular de Lucas.
- ~~**Audio dirigido**~~ ✅ 2026-11-14: silencios por evento, el piano (`piano.gd`), ambientes generados y pasos según el piso.
- ~~**Secuencias guionadas**~~ ✅ 2026-11-14: la caída de Mateo, el fundido a blanco de la oficina, RENCOR, créditos y post-créditos.
- **Bloqueos de progreso**: ~~la puerta que no responde en la escena 0~~ (✅ 2026-11-03, `bloqueada` en `Puerta Casa.gd`), la llave del depósito. La llave del depósito: la carta se lee recién con la llave en la mano (✅).

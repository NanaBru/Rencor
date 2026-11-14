extends Node3D

# ============================================================
#  Raíz de un personaje que la escena mueve por código (Lucas).
#  Tiene adentro un CuerpoProcedural con el modelo: el cuerpo lee
#  de acá la velocidad y hacia dónde mira la raíz (su -Z), y
#  camina con la captura de movimiento, da pasitos al girar y
#  apoya los pies en los escalones.
#
#  La escena solo tiene que llamar a mover(posicion, hacia, delta)
#  cada frame.
# ============================================================

var velocity := Vector3.ZERO

func is_on_floor() -> bool:
	return true

## Lleva la raíz a `posicion` (la velocidad sale de cuánto se movió) y la gira
## suave para que mire hacia `hacia` (una dirección; cero = no girar).
func mover(posicion: Vector3, hacia: Vector3, rapidez_giro: float, delta: float) -> void:
	if delta > 0.0:
		velocity = velocity.lerp((posicion - global_position) / delta, 1.0 - exp(-20.0 * delta))
	global_position = posicion
	hacia.y = 0.0
	if hacia.length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(-hacia.x, -hacia.z), 1.0 - exp(-rapidez_giro * delta))

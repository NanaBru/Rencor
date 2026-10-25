extends Node3D

@onready var jugador = $CharacterBody3D
@onready var lucas = $amigo

func _ready():
	animar_lucas("CharacterArmature|Waiting_Idle")

	if jugador and jugador.has_method("animacion_despertar"):
		jugador.animacion_despertar()

# Reproduce una animación de Lucas en loop (las del .glb vienen sin loop)
func animar_lucas(nombre: String):
	if lucas == null:
		return
	var reproductores = lucas.find_children("*", "AnimationPlayer", true, false)
	if reproductores.is_empty():
		return
	var ap: AnimationPlayer = reproductores[0]
	if not ap.has_animation(nombre):
		push_warning("Lucas no tiene la animación '%s'" % nombre)
		return
	ap.get_animation(nombre).loop_mode = Animation.LOOP_LINEAR
	ap.play(nombre)

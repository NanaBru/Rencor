extends StaticBody3D

@export var scene_to_load : String

func get_interaction_text() -> String:
	return "Presiona E para abrir la puerta"

func interact(player):
	await player.fade_out(0.5)
	Cargador.cambiar_escena(scene_to_load)

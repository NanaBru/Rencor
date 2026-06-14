extends StaticBody3D

@export var scene_to_load : String

func get_interaction_text() -> String:
	return "Presiona E para abrir la puerta"

func interact(player):
	await player.fade_out(0.5)
	get_tree().change_scene_to_file(scene_to_load)

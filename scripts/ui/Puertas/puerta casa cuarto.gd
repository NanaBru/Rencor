extends StaticBody3D

@export var target_position : Node3D

func get_interaction_text() -> String:
	return "Presiona E para atravesar la puerta"

func interact(player):
	await player.fade_out(0.4)

	if target_position:
		player.global_transform.origin = target_position.global_transform.origin

	await player.fade_in(0.4)

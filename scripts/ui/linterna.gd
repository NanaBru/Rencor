extends StaticBody3D

func _ready():
	if GameManager.has_flashlight:
		queue_free()

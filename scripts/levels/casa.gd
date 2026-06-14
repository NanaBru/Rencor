extends Node3D

@onready var jugador = $CharacterBody3D

func _ready():
	if jugador and jugador.has_method("animacion_despertar"):
		jugador.animacion_despertar()

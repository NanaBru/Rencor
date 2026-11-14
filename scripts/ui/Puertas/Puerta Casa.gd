extends StaticBody3D

@export var scene_to_load : String
@export var bloqueada := false   # no abre hasta que un diálogo o un script la desbloquea

var _intentada := false

func get_interaction_text() -> String:
	if bloqueada and _intentada:
		return "No abre"
	return "Presiona E para abrir la puerta"

func interact(player):
	if bloqueada:
		_intentada = true
		return
	await player.fade_out(0.5)
	Cargador.cambiar_escena(scene_to_load)

# La llama Dialogos con el evento "desbloquear"
func desbloquear() -> void:
	bloqueada = false
	_intentada = false

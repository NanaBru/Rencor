extends StaticBody3D

@export var scene_to_load : String
@export var bloqueada := false   # no abre hasta que un diálogo o un script la desbloquea
## Al salir: fundido a blanco y dos segundos de silencio absoluto (la oficina del principio)
@export var fundido_blanco := false

var _intentada := false

func get_interaction_text() -> String:
	if bloqueada and _intentada:
		return "No abre"
	return "Presiona E para abrir la puerta"

func interact(player):
	if bloqueada:
		_intentada = true
		return
	if fundido_blanco:
		player.fade_rect.color = Color(0.96, 0.96, 0.94)
		await player.fade_out(1.2)
		var master := AudioServer.get_bus_index("Master")
		AudioServer.set_bus_mute(master, true)
		await get_tree().create_timer(2.0).timeout
		AudioServer.set_bus_mute(master, false)
	else:
		await player.fade_out(0.5)
	Cargador.cambiar_escena(scene_to_load)

# La llama Dialogos con el evento "desbloquear"
func desbloquear() -> void:
	bloqueada = false
	_intentada = false

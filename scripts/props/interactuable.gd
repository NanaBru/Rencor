extends StaticBody3D

# ============================================================
#  INTERACTUABLE — un objeto que se usa con E y le avisa a la
#  escena. Muestra `texto` y llama a `metodo` en el script de la
#  escena actual (por ejemplo, el pulsador de la luz del pasillo
#  llama a calle.gd → prender_luces()).
#  Tiene que estar en la capa 3 o 4 (la que ve el raycast del jugador).
# ============================================================

@export var texto := "Presiona E para usar"
@export var metodo := ""
@export var activo := true


func get_interaction_text() -> String:
	return texto if activo else ""


func interact(_jugador) -> void:
	if not activo or metodo == "":
		return
	var escena := get_tree().current_scene
	if escena and escena.has_method(metodo):
		escena.call(metodo, self)

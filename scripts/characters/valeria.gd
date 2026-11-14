extends Node3D

# ============================================================
#  VALERIA (scenes/characters/valeria.tscn)
#  Aparece y desaparece en puntos de la escena. Siempre quieta,
#  siempre mirando al jugador (gira muy despacio si él se mueve).
#
#  Modelo: models/characters/protas/valeria/valeria.glb (2026-11-04,
#  MakeHuman, 1,62 m: una cabeza menos que Mateo). Parada usa el
#  clip "reposo" de su captura de movimiento (`animaciones`).
#  `silueta` la pinta toda de un gris casi negro (era el modelo
#  provisorio; queda por si sirve para alguna aparición).
# ============================================================

@export var mirar_al_jugador := true
@export var animaciones: AnimationLibrary   # si el modelo no trae AnimationPlayer, se crea uno con esta biblioteca
@export var animacion := "loco/reposo"
@export var silueta := false             # oscurece todo el modelo
@export var color_silueta := Color(0.1, 0.1, 0.105)

func _ready() -> void:
	visible = false
	if silueta:
		var material := StandardMaterial3D.new()
		material.albedo_color = color_silueta
		material.roughness = 0.85
		for malla: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
			malla.material_override = material
	var ap: AnimationPlayer = null
	var reproductores := find_children("*", "AnimationPlayer", true, false)
	if not reproductores.is_empty():
		ap = reproductores[0]
	elif animaciones:
		var modelo := get_node_or_null("Modelo")
		if modelo:
			ap = AnimationPlayer.new()
			modelo.add_child(ap)
	if ap and animaciones and not ap.has_animation_library("loco"):
		ap.add_animation_library("loco", animaciones)
	if ap and ap.has_animation(animacion):
		ap.get_animation(animacion).loop_mode = Animation.LOOP_LINEAR
		ap.play(animacion)


## La pone en el lugar (Marker3D) y la muestra.
func aparecer(lugar: Node3D) -> void:
	global_position = lugar.global_position
	rotation.y = lugar.global_rotation.y
	visible = true
	if mirar_al_jugador:
		_mirar(1.0)

func desaparecer() -> void:
	visible = false


func _process(delta: float) -> void:
	if visible and mirar_al_jugador:
		_mirar(1.0 - exp(-1.5 * delta))


# El modelo mira hacia +Z
func _mirar(peso: float) -> void:
	var jugador := get_tree().get_first_node_in_group("jugador") as Node3D
	if jugador == null:
		return
	var direccion := jugador.global_position - global_position
	direccion.y = 0.0
	if direccion.length() < 0.05:
		return
	rotation.y = lerp_angle(rotation.y, atan2(direccion.x, direccion.z), peso)

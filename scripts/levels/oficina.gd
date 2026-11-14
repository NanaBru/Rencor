extends Node3D

# ============================================================
#  LA OFICINA — escena 0 del guion (in medias res)
#
#  La sala del director, de noche. Lo que arma este script
#  (el modelo de la sala es de Sketchfab y no se toca):
#   - el techo que le faltaba y colisiones para paredes y muebles
#     (antes se caminaba a través de los escritorios);
#   - la luz: solo la luna entrando por las ventanas, como dice el
#     guion, y un ambiente casi negro;
#   - el cuerpo de Mateo boca abajo, con la cara girada, sobre un
#     charco de sangre y con la llave del depósito en la mano
#     (es la que agarró en la escena final: esto es el final);
#   - el jugador es LUCAS (aunque el jugador no lo sabe): si mira
#     para abajo ve su buzo, no la ropa de Mateo;
#   - la respiración agitada (evento "ambiente": respiracion_agitada)
#     que se acelera en el "Cállate".
# ============================================================

const MODELO_LUCAS := preload("res://models/characters/protas/lucas/lucas.glb")
const ANIMACIONES_LUCAS := preload("res://models/animaciones/locomocion_lucas.res")
const Respiracion := preload("res://scripts/audio/respiracion.gd")

# Dónde queda el cuerpo (en el pasillo, delante del jugador) y hacia dónde apunta la cabeza
@export var lugar_cuerpo := Vector3(-0.15, 0.075, -2.25)
@export var giro_cuerpo := 20.0           # grados; 0 = la cabeza hacia -Z
@export var alto_cuerpo := 0.12           # lo que queda despegado el centro del cuerpo del piso

@onready var jugador = $Jugador

var _respiracion
var _cuerpo: Node3D


func _enter_tree() -> void:
	# Antes de que el cuerpo del jugador arranque: acá el jugador es Lucas
	var cuerpo_jugador = get_node_or_null("Jugador/Cuerpo")
	if cuerpo_jugador:
		cuerpo_jugador.otro_modelo = MODELO_LUCAS
		cuerpo_jugador.escala_otro_modelo = 1.04   # Lucas mide 1,76 m: así los ojos quedan a la altura de la cámara de Mateo
		cuerpo_jugador.animaciones_otro_modelo = ANIMACIONES_LUCAS


func _ready() -> void:
	_colisiones()
	_techo()
	_luz()
	_cuerpo = CuerpoTendido.crear(self, lugar_cuerpo, giro_cuerpo, alto_cuerpo)
	# la oficina del principio es la de la escuela: el mismo ambiente (sin pasos lejanos)
	var ambiente := AmbienteEscuela.new()
	ambiente.name = "Ambiente"
	ambiente.jugador = jugador
	ambiente.pasos_lejanos = false
	add_child(ambiente)
	_respiracion = Respiracion.new()
	_respiracion.name = "Respiracion"
	add_child(_respiracion)
	Dialogos.evento.connect(_al_evento)
	Dialogos.linea_iniciada.connect(_al_empezar_linea)


func _al_evento(nombre: String, parametros: Dictionary) -> void:
	if nombre == "ambiente" and parametros.get("nombre", "") == "respiracion_agitada":
		_respiracion.empezar(0.62)


func _al_empezar_linea(id: String, _personaje: String, _texto: String) -> void:
	match id:
		"of_006":   # "Cállate. Cállate. CÁLLATE."
			_respiracion.agitacion = 0.95
		"of_008":
			_respiracion.agitacion = 0.8


# ----------------------------------------------------------
#  La sala
# ----------------------------------------------------------
func _colisiones() -> void:
	for raiz in ["Sala del del director", "Node3D"]:
		var nodo := get_node_or_null(raiz)
		if nodo == null:
			continue
		for malla: MeshInstance3D in nodo.find_children("*", "MeshInstance3D", true, false):
			if malla.mesh and malla.mesh.get_surface_count() > 0 and malla.mesh.get_faces().size() > 0:
				malla.create_trimesh_collision()


func _techo() -> void:
	# La sala va de x -7,6 a 1,4 y de z -3,75 a 4,12; las paredes llegan a 4,16 m
	var techo := StaticBody3D.new()
	techo.name = "Techo"
	var malla := MeshInstance3D.new()
	var caja := BoxMesh.new()
	caja.size = Vector3(9.4, 0.25, 8.3)
	malla.mesh = caja
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.26, 0.26, 0.27)
	material.roughness = 1.0
	malla.material_override = material
	techo.add_child(malla)
	var forma := CollisionShape3D.new()
	var caja_forma := BoxShape3D.new()
	caja_forma.size = caja.size
	forma.shape = caja_forma
	techo.add_child(forma)
	techo.position = Vector3(-3.1, 4.28, 0.18)
	add_child(techo)


func _luz() -> void:
	# Solo la luna, que entra baja por las ventanas de la pared oeste (x ≈ -7,5)
	var luna := get_node_or_null("LuzLuna") as DirectionalLight3D
	if luna:
		luna.global_transform.basis = Basis.looking_at(Vector3(0.82, -0.42, 0.3).normalized(), Vector3.UP)
		luna.light_color = Color(0.58, 0.67, 0.92)
		luna.light_energy = 1.1
		luna.shadow_enabled = true
		luna.shadow_bias = 0.04
		luna.directional_shadow_max_distance = 25.0
	var ambiente := get_node_or_null("WorldEnvironment") as WorldEnvironment
	if ambiente and ambiente.environment:
		var env := ambiente.environment
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.07, 0.08, 0.11)
		env.ambient_light_energy = 1.0
	# Un rebote muy tenue de la luna en el piso, para que el cuerpo no quede en negro absoluto
	var rebote := OmniLight3D.new()
	rebote.name = "ReboteLuna"
	rebote.light_color = Color(0.5, 0.58, 0.8)
	rebote.light_energy = 0.25
	rebote.omni_range = 5.5
	rebote.omni_attenuation = 1.2
	rebote.shadow_enabled = false
	rebote.position = lugar_cuerpo + Vector3(-1.5, 2.2, 0.0)
	add_child(rebote)


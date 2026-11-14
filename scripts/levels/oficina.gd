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

const MODELO_MATEO := preload("res://models/characters/protas/mateo/mateo.glb")
const MODELO_LUCAS := preload("res://models/characters/protas/lucas/lucas.glb")
const ANIMACIONES_LUCAS := preload("res://models/animaciones/locomocion_lucas.res")
const LLAVE := preload("res://models/props/llave_deposito.glb")
const SANGRE := preload("res://materials/sangre.gdshader")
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
	_cuerpo = _cuerpo_de_mateo()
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


# ----------------------------------------------------------
#  El cuerpo
# ----------------------------------------------------------
func _cuerpo_de_mateo() -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "CuerpoMateo"
	add_child(raiz)
	raiz.position = lugar_cuerpo
	raiz.rotation.y = deg_to_rad(giro_cuerpo)

	var modelo: Node3D = MODELO_MATEO.instantiate()
	modelo.name = "Mateo"
	raiz.add_child(modelo)
	# boca abajo: el frente del modelo (+Z) mira al piso y la cabeza (+Y) apunta a -Z
	modelo.transform = Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.0, alto_cuerpo, 0.92))   # el origen del modelo está en los pies
	var sk: Skeleton3D = modelo.find_children("*", "Skeleton3D", true, false)[0]
	_posar(sk, modelo)

	# La llave del depósito: se le está cayendo de la mano. El ojo queda debajo de los
	# dedos y la caña y la etiqueta asoman sobre el piso.
	var punta := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("mixamorig_RightHandMiddle3")).origin
	var muneca := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("mixamorig_RightHand")).origin
	var hacia := Vector3(punta.x - muneca.x, 0.0, punta.z - muneca.z).normalized()
	var llave: Node3D = LLAVE.instantiate()
	llave.name = "LlaveDeposito"
	add_child(llave)
	# el .glb tiene la llave parada (en el plano XY, a lo largo de +X): se acuesta en el piso
	var yaw := atan2(-hacia.z, hacia.x) + deg_to_rad(28.0)
	llave.global_transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -PI / 2.0),
		Vector3(punta.x, lugar_cuerpo.y + 0.004, punta.z) - hacia * 0.01)
	var texto := Label3D.new()
	texto.text = "DEPÓSITO"
	texto.font_size = 22
	texto.pixel_size = 0.00026
	texto.modulate = Color(0.18, 0.13, 0.1)
	texto.outline_size = 0
	texto.shaded = true
	texto.double_sided = false
	texto.position = Vector3(-0.023, -0.034, 0.0009)
	texto.rotation = Vector3(0.0, 0.0, deg_to_rad(90.0))
	llave.add_child(texto)

	# el charco, debajo de la cabeza y el pecho
	var charco := MeshInstance3D.new()
	charco.name = "Sangre"
	var plano := PlaneMesh.new()
	plano.size = Vector2(1.7, 1.5)
	charco.mesh = plano
	var material := ShaderMaterial.new()
	material.shader = SANGRE
	var ruido := NoiseTexture2D.new()
	ruido.seamless = true
	ruido.width = 256
	ruido.height = 256
	ruido.generate_mipmaps = true
	var fnl := FastNoiseLite.new()
	fnl.frequency = 0.012
	fnl.fractal_octaves = 4
	ruido.noise = fnl
	material.set_shader_parameter("ruido", ruido)
	material.set_shader_parameter("tamano", 0.55)
	material.set_shader_parameter("semilla", 0.31)
	charco.material_override = material
	charco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(charco)
	charco.position = Vector3(0.12, 0.004, -0.6)

	# que no se lo pueda pisar
	var cuerpo_fisico := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(0.6, 0.3, 1.9)
	forma.shape = caja
	cuerpo_fisico.add_child(forma)
	raiz.add_child(cuerpo_fisico)
	cuerpo_fisico.position = Vector3(0.0, 0.15, -0.1)
	return raiz


# Pose de un cuerpo tirado boca abajo. Las direcciones están en el espacio del modelo
# PARADO (Y arriba, +Z adelante, +X a su izquierda); después el modelo se acuesta.
func _posar(sk: Skeleton3D, modelo: Node3D) -> void:
	var a_esqueleto := (sk.global_transform.affine_inverse() * modelo.global_transform).basis.orthonormalized()
	var apuntar := func(hueso: String, hijo: String, dir: Vector3) -> void:
		var i := sk.find_bone("mixamorig_" + hueso)
		var h := sk.find_bone("mixamorig_" + hijo)
		if i == -1 or h == -1:
			return
		var g := sk.get_bone_global_pose(i)
		var actual := (sk.get_bone_global_pose(h).origin - g.origin).normalized()
		var objetivo := (a_esqueleto * dir).normalized()
		if actual.dot(objetivo) < 0.9999:
			g.basis = Basis(Quaternion(actual, objetivo)) * g.basis
			sk.set_bone_global_pose(i, g)
	var girar := func(hueso: String, eje: Vector3, grados: float) -> void:
		var i := sk.find_bone("mixamorig_" + hueso)
		if i == -1:
			return
		var g := sk.get_bone_global_pose(i)
		g.basis = Basis((a_esqueleto * eje).normalized(), deg_to_rad(grados)) * g.basis
		sk.set_bone_global_pose(i, g)

	# brazo derecho estirado más allá de la cabeza, como si se hubiera arrastrado
	apuntar.call("RightShoulder", "RightArm", Vector3(-0.85, 0.5, 0.1))
	apuntar.call("RightArm", "RightForeArm", Vector3(-0.3, 0.95, 0.02))
	apuntar.call("RightForeArm", "RightHand", Vector3(-0.12, 0.98, 0.12))
	apuntar.call("RightHand", "RightHandMiddle1", Vector3(-0.05, 0.9, 0.42))
	# brazo izquierdo pegado al cuerpo, con el codo doblado y la mano cerca de la cadera
	apuntar.call("LeftArm", "LeftForeArm", Vector3(0.35, -0.9, 0.25))
	apuntar.call("LeftForeArm", "LeftHand", Vector3(0.05, -0.75, 0.66))
	apuntar.call("LeftHand", "LeftHandMiddle1", Vector3(-0.1, -0.5, 0.86))
	# piernas: la izquierda abierta y doblada hacia afuera, la derecha casi derecha
	apuntar.call("LeftUpLeg", "LeftLeg", Vector3(0.42, -0.88, 0.22))
	apuntar.call("LeftLeg", "LeftFoot", Vector3(0.25, -0.75, -0.6))
	apuntar.call("RightUpLeg", "RightLeg", Vector3(-0.12, -0.99, 0.05))
	apuntar.call("RightLeg", "RightFoot", Vector3(-0.08, -0.98, -0.15))
	# los pies con el empeine contra el piso (las puntas para atrás)
	apuntar.call("LeftFoot", "LeftToeBase", Vector3(0.1, -0.7, 0.7))
	apuntar.call("RightFoot", "RightToeBase", Vector3(-0.15, -0.75, 0.65))
	# la cara girada hacia un costado, apoyada en el piso (no se ve)
	girar.call("Neck", Vector3.UP, -12.0)
	girar.call("Head", Vector3.UP, -22.0)
	girar.call("Head", Vector3.RIGHT, 18.0)   # y apenas hacia el pecho: la frente contra el piso
	# la mano derecha entreabierta (la llave se le está cayendo)
	for dedo in ["Index", "Middle", "Ring", "Pinky"]:
		for n in [1, 2, 3]:
			var i := sk.find_bone("mixamorig_RightHand%s%d" % [dedo, n])
			if i == -1:
				continue
			var g := sk.get_bone_global_pose(i)
			var mano := sk.get_bone_global_pose(sk.find_bone("mixamorig_RightHand"))
			var eje := (mano.basis.orthonormalized() * Vector3.RIGHT).normalized()
			g.basis = Basis(eje, deg_to_rad(28.0 if n == 1 else 22.0)) * g.basis
			sk.set_bone_global_pose(i, g)
	var pulgar := sk.find_bone("mixamorig_RightHandThumb2")
	if pulgar != -1:
		var g := sk.get_bone_global_pose(pulgar)
		g.basis = Basis((a_esqueleto * Vector3.FORWARD).normalized(), deg_to_rad(25.0)) * g.basis
		sk.set_bone_global_pose(pulgar, g)

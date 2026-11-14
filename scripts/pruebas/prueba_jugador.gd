extends Node3D

# ============================================================
#  ESCENA DE PRUEBA DEL JUGADOR
#  Para probar el cuerpo procedural: escalones, rampas, terreno
#  irregular, un túnel bajo, una caja para saltar y la linterna.
#  Se abre con F6 desde el editor, o con F1 → "Prueba jugador".
# ============================================================

const VISTAS := ["primera persona", "tercera persona", "costado", "frente"]

@onready var jugador = $Jugador
@onready var camara_debug: Camera3D = $CamaraDebug
@onready var sol: DirectionalLight3D = $Sol
@onready var ambiente: WorldEnvironment = $Ambiente
@onready var texto: Label = $HUD/Panel/Margen/Texto

var vista := 0
var noche := false
var lenta := false
var inicio := Transform3D.IDENTITY

func _ready() -> void:
	inicio = jugador.global_transform
	GameManager.has_flashlight = false
	_crear_terreno_irregular()
	_aplicar_vista()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.physical_keycode:
		KEY_V:
			vista = (vista + 1) % VISTAS.size()
			_aplicar_vista()
		KEY_T:
			lenta = not lenta
			Engine.time_scale = 0.25 if lenta else 1.0
		KEY_G:
			jugador.cuerpo.depurar = not jugador.cuerpo.depurar
		KEY_L:
			GameManager.has_flashlight = not GameManager.has_flashlight
			if not GameManager.has_flashlight:
				jugador.flashlight_light.visible = false
		KEY_N:
			noche = not noche
			_aplicar_noche()
		KEY_R:
			_volver_al_inicio()


func _process(delta: float) -> void:
	if vista > 0:
		var foco := _foco()
		camara_debug.global_position = camara_debug.global_position.lerp(_posicion_camara(), 1.0 - exp(-8.0 * delta))
		camara_debug.look_at(foco, Vector3.UP)
	_actualizar_texto()


func _exit_tree() -> void:
	Engine.time_scale = 1.0


# ----------------------------------------------------------
#  Vistas: primera persona o una cámara que sigue al jugador
# ----------------------------------------------------------
func _aplicar_vista() -> void:
	jugador.cuerpo.primera_persona = vista == 0
	jugador.get_node("CanvasLayer/punto del medio").visible = vista == 0
	if vista == 0:
		jugador.camera.make_current()
		return
	camara_debug.global_position = _posicion_camara()
	camara_debug.look_at(_foco(), Vector3.UP)
	camara_debug.make_current()


func _foco() -> Vector3:
	return jugador.global_position + Vector3.UP * 0.05


func _posicion_camara() -> Vector3:
	var base: Basis = jugador.global_basis.orthonormalized()
	var desde := _foco()
	var deseada: Vector3
	match vista:
		1:
			deseada = desde + base * Vector3(0.7, 0.8, 3.2)
		2:
			deseada = desde + base * Vector3(3.2, 0.1, -0.3)
		_:
			deseada = desde + base * Vector3(0.3, 0.3, -3.0)
	# Si hay una pared en el medio, la cámara se pone delante de la pared
	var consulta := PhysicsRayQueryParameters3D.create(desde, deseada)
	consulta.exclude = [jugador.get_rid()]
	var choque := get_world_3d().direct_space_state.intersect_ray(consulta)
	if not choque.is_empty():
		return choque.position + (desde - deseada).normalized() * 0.2
	return deseada


func _aplicar_noche() -> void:
	sol.light_energy = 0.02 if noche else 1.0
	ambiente.environment.background_energy_multiplier = 0.03 if noche else 1.0
	ambiente.environment.ambient_light_energy = 0.03 if noche else 1.0


func _volver_al_inicio() -> void:
	jugador.global_transform = inicio
	jugador.velocity = Vector3.ZERO
	jugador.cuerpo.reiniciar()


func _actualizar_texto() -> void:
	var cuerpo = jugador.cuerpo
	texto.text = "PRUEBA DEL JUGADOR\n" \
		+ "WASD mover · Shift correr · Espacio saltar\n" \
		+ "E agarrar la linterna de la mesa (o L) · F prenderla\n" \
		+ "V cámara: %s · T cámara lenta%s · G ver los pasos\n" % [VISTAS[vista], " (activa)" if lenta else ""] \
		+ "N noche · R volver al inicio · F1 menú debug\n\n" \
		+ "estado: %s\n" % cuerpo.estado \
		+ "velocidad: %.1f m/s\n" % Vector2(jugador.velocity.x, jugador.velocity.z).length() \
		+ "pasos por segundo: %.1f" % (cuerpo.ciclo_hz * 2.0 if cuerpo.marcha else 0.0)


# ----------------------------------------------------------
#  Terreno irregular: baldosas de alturas al azar (siempre las mismas)
# ----------------------------------------------------------
func _crear_terreno_irregular() -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = 7
	var materiales: Array[StandardMaterial3D] = []
	for i in 4:
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.46, 0.42, 0.37).darkened(i * 0.08)
		material.roughness = 1.0
		materiales.append(material)
	var raiz := Node3D.new()
	raiz.name = "TerrenoIrregular"
	add_child(raiz)
	for i in 8:
		for j in 10:
			var alto := azar.randf_range(0.02, 0.12)
			var baldosa := StaticBody3D.new()
			baldosa.position = Vector3(-1.75 + i * 0.5, alto * 0.5, -9.25 - j * 0.5)
			var forma := CollisionShape3D.new()
			forma.shape = BoxShape3D.new()
			forma.shape.size = Vector3(0.5, alto, 0.5)
			var malla := MeshInstance3D.new()
			malla.mesh = BoxMesh.new()
			malla.mesh.size = Vector3(0.5, alto, 0.5)
			malla.material_override = materiales[azar.randi() % materiales.size()]
			baldosa.add_child(forma)
			baldosa.add_child(malla)
			raiz.add_child(baldosa)

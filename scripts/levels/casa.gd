extends Node3D

# ============================================================
#  CASA — escena 1 del guion (el cuarto de Mateo)
#   1. Despertar: cinemática de cámara desde la almohada hasta quedar
#      parado al lado de la cama (párpados, vista borrosa, respiración).
#   2. Unos segundos después vibra el celular en la mesita de luz. Al
#      atender arranca casa_llega_lucas: Lucas, por teléfono, pregunta
#      si puede pasar y el jugador elige qué contestarle.
#   3. Conteste lo que conteste, Lucas abre la puerta del cuarto, entra
#      caminando (evento lucas_accion: entrar_cuarto) y la charla sigue.
#  Ver docs/arquitectura.md#casa-casatscn
# ============================================================

const Cinematica = preload("res://scripts/player/cinematica_camara.gd")

const ANIM_REPOSO := "CharacterArmature|Waiting_Idle"
const ANIM_CAMINAR := "CharacterArmature|Walking"

# Despertar: dónde queda parado el jugador y hacia dónde mira
const PARADO := Vector3(2.38, 1.1, 5.5)
const YAW_PARADO := PI * 0.5               # hacia el cuarto (-X)
const PITCH_PARADO := -0.1                 # un poco hacia abajo

# Puerta del cuarto: la hoja se separa de la malla de puertas para poder abrirla
const RUTA_PUERTAS := "Sketchfab_Scene/Sketchfab_model/Collada visual scene group/Puerta_Aula1/Material331"
const CAJA_HOJA := AABB(Vector3(-0.2, -0.3, 3.6), Vector3(1.8, 3.3, 0.8))
const BISAGRA := Vector3(0.06, 0.0, 3.92)
const APERTURA := -82.0                    # grados; negativo = hacia adentro del cuarto

# Lucas entrando
const LUCAS_PASILLO := Vector3(0.7, 0.0, 3.25)     # detrás de la puerta (y: la que tiene en la escena)
const LUCAS_ADENTRO := Vector3(0.72, 0.0, 4.8)     # recién pasó la puerta
const CUARTO := AABB(Vector3(-1.6, -1.0, 4.75), Vector3(4.1, 4.0, 3.3))   # donde se puede parar
const DISTANCIA_CHARLA := 1.45
const VELOCIDAD_LUCAS := 1.3                # m/s: entra tranquilo
const VELOCIDAD_ANIMACION := 1.63           # m/s a los que camina Walking a escala 0.115

signal lucas_llego

## Segundos entre que Mateo se levanta y vibra el celular
@export var segundos_hasta_llamada := 3.0

@onready var jugador = $CharacterBody3D
@onready var lucas: Node3D = $amigo
@onready var celular = get_node_or_null("Celular")

var hoja_puerta: Node3D
var sonido_puerta: AudioStreamPlayer3D
var _ruta: Array[Vector3] = []          # Lucas caminando: puntos que le faltan
var _girar_hacia_jugador := 0.0         # segundos que le quedan para darse vuelta


func _ready() -> void:
	if lucas:
		# Queda registrado para los diálogos (el jugador lo mira cuando habla).
		# Arranca oculto: todavía no llegó, primero llama por teléfono.
		Dialogos.registrar_personaje("lucas", lucas, ANIM_REPOSO)
		lucas.visible = false
	_separar_hoja_puerta()
	Dialogos.evento.connect(_al_evento)
	Dialogos.conversacion_terminada.connect(_al_terminar_conversacion)
	_empezar()


func _empezar() -> void:
	if jugador == null:
		return
	await _despertar()
	await get_tree().create_timer(segundos_hasta_llamada, false).timeout
	if celular == null:
		return
	celular.sonar()
	await celular.atendido
	# En medio de la llamada no se sale del cuarto
	jugador.bloquear_interaccion("casa_llamada", true)
	Dialogos.avisar("lucas_llega")


# ----------------------------------------------------------
#  1. Despertar
#  Acostado boca arriba con la cabeza hacia la pared (-Z) y los pies
#  hacia +Z; el cuarto queda a su derecha (-X). Toda la cinemática mira
#  hacia ese lado: así nunca se ve dónde estaría el cuerpo (está oculto).
# ----------------------------------------------------------
func _despertar() -> void:
	jugador.iniciar_cinematica()
	jugador.efectos.apertura_ojos = 0.0
	jugador.efectos.desenfoque = 1.0
	jugador.fade_rect.modulate.a = 0.0

	var final: Transform3D = jugador.camara_parado(PARADO, YAW_PARADO, PITCH_PARADO)
	var cabecera := Vector3(0, 0, -1)      # acostado, la coronilla apunta a la cabecera
	var tomas := [
		# Acostado, mirando el techo. Los ojos se abren de a poco.
		{t = 0.0, pos = Vector3(3.30, 0.95, 4.50), mira = Vector3(3.22, 3.0, 4.75), arriba = cabecera, respira = 0.005},
		{t = 3.6, pos = Vector3(3.30, 0.95, 4.50), mira = Vector3(3.05, 3.0, 4.95), arriba = cabecera, parada = false, respira = 0.005},
		# Gira la cabeza hacia el cuarto: la mesita de luz y la puerta
		{t = 5.4, pos = Vector3(3.25, 0.93, 4.50), mira = Vector3(0.7, 1.5, 4.05), arriba = cabecera, respira = 0.005},
		{t = 6.6, pos = Vector3(3.25, 0.93, 4.50), mira = Vector3(0.78, 1.42, 4.12), arriba = cabecera, respira = 0.005},
		# Se incorpora apoyándose en un codo, girado hacia el borde
		{t = 7.6, pos = Vector3(3.20, 1.08, 4.62), mira = Vector3(0.8, 1.3, 4.45), arriba = Vector3(0, 0.6, -0.8), parada = false, respira = 0.006},
		{t = 9.0, pos = Vector3(3.17, 1.58, 5.04), mira = Vector3(0.5, 1.25, 5.2), parada = false, respira = 0.007},
		{t = 9.7, pos = Vector3(3.16, 1.54, 5.12), mira = Vector3(0.5, 1.18, 5.3), respira = 0.008},
		# Saca las piernas de la cama y queda sentado en el borde
		{t = 11.2, pos = Vector3(2.80, 1.50, 5.35), mira = Vector3(0.3, 0.9, 5.4), respira = 0.009},
		# Respira hondo, la cabeza un poco caída
		{t = 12.6, pos = Vector3(2.78, 1.45, 5.37), mira = Vector3(0.6, 0.72, 5.5), respira = 0.01},
		# Se inclina para adelante y se para
		{t = 13.3, pos = Vector3(2.58, 1.39, 5.43), mira = Vector3(0.6, 0.5, 5.5), parada = false, respira = 0.006},
		{t = 14.5, pos = final.origin + Vector3(0.0, 0.03, 0.0), mira = final.origin - final.basis.z * 3.0 + Vector3(0, 0.12, 0), parada = false, respira = 0.008},
		{t = 15.2, pos = final.origin, mira = final.origin - final.basis.z * 3.0, respira = 0.0},
	]
	var ojos := [
		{t = 0.0, apertura = 0.0, desenfoque = 1.0},
		{t = 1.2, apertura = 0.0, desenfoque = 1.0},
		{t = 2.0, apertura = 0.32, desenfoque = 0.9},
		{t = 2.5, apertura = 0.26, desenfoque = 0.9},
		{t = 2.85, apertura = 0.04, desenfoque = 0.9},     # le pesan los ojos
		{t = 3.6, apertura = 0.55, desenfoque = 0.7},
		{t = 4.1, apertura = 0.46, desenfoque = 0.6},
		{t = 4.35, apertura = 0.05, desenfoque = 0.55},    # parpadea
		{t = 4.8, apertura = 0.92, desenfoque = 0.4},
		{t = 6.2, apertura = 1.0, desenfoque = 0.15},
		{t = 8.0, apertura = 1.0, desenfoque = 0.0},
		{t = 11.7, apertura = 1.0, desenfoque = 0.0},
		{t = 11.82, apertura = 0.06, desenfoque = 0.0},    # un parpadeo normal, sentado
		{t = 12.0, apertura = 1.0, desenfoque = 0.0},
	]
	var cine := Cinematica.new()
	add_child(cine)
	await cine.reproducir(jugador.camera, tomas, ojos, jugador.efectos)
	cine.queue_free()
	jugador.efectos.apertura_ojos = 1.0
	jugador.efectos.desenfoque = 0.0
	jugador.terminar_cinematica(PARADO)


# ----------------------------------------------------------
#  3. Lucas entra al cuarto
# ----------------------------------------------------------
func _al_evento(nombre: String, parametros: Dictionary) -> void:
	match nombre:
		"lucas_accion":
			if parametros.get("accion", "") == "entrar_cuarto":
				_lucas_entra()
		# llamada_celular / cortar_llamada: por ahora no se ven (no hay animación de manos)


func _al_terminar_conversacion(id: String) -> void:
	if id == "casa_llega_lucas" and jugador:
		jugador.bloquear_interaccion("casa_llamada", false)


func _lucas_entra() -> void:
	if lucas == null:
		return
	Dialogos.retener()
	# Cortó: unos segundos hasta que llega a la puerta
	await get_tree().create_timer(1.4, false).timeout
	var y := lucas.global_position.y
	lucas.global_position = Vector3(LUCAS_PASILLO.x, y, LUCAS_PASILLO.z)
	lucas.rotation.y = 0.0                  # mira hacia +Z: hacia el cuarto
	lucas.visible = true
	_abrir_puerta()
	await get_tree().create_timer(0.35, false).timeout
	var adentro := Vector3(LUCAS_ADENTRO.x, y, LUCAS_ADENTRO.z)
	var ruta: Array[Vector3] = [adentro, _lugar_para_charlar(adentro, y)]
	_caminar(ruta)
	await lucas_llego
	Dialogos.enfocar("lucas")
	jugador.bloquear_interaccion("casa_llamada", false)
	Dialogos.soltar()


# A DISTANCIA_CHARLA de Mateo, del lado de la puerta, sin salir del cuarto ni meterse en la cama
func _lugar_para_charlar(adentro: Vector3, y: float) -> Vector3:
	var mateo: Vector3 = jugador.global_position
	var hacia_puerta := Vector3(adentro.x - mateo.x, 0.0, adentro.z - mateo.z)
	var lugar := adentro
	if hacia_puerta.length() > DISTANCIA_CHARLA + 0.4:
		lugar = Vector3(mateo.x, y, mateo.z) + hacia_puerta.normalized() * DISTANCIA_CHARLA
	lugar.x = clampf(lugar.x, CUARTO.position.x, CUARTO.end.x)
	lugar.z = clampf(lugar.z, CUARTO.position.z, CUARTO.end.z)
	lugar.y = y
	return lugar


func _caminar(puntos: Array[Vector3]) -> void:
	_ruta = puntos
	var ap := _reproductor(lucas)
	if ap and ap.has_animation(ANIM_CAMINAR):
		ap.get_animation(ANIM_CAMINAR).loop_mode = Animation.LOOP_LINEAR
		ap.play(ANIM_CAMINAR, 0.35)


func _process(delta: float) -> void:
	if not _ruta.is_empty():
		_avanzar_lucas(delta)
	elif _girar_hacia_jugador > 0.0:
		_girar_hacia_jugador -= delta
		var d: Vector3 = jugador.global_position - lucas.global_position
		lucas.rotation.y = lerp_angle(lucas.rotation.y, atan2(d.x, d.z), 1.0 - exp(-5.0 * delta))


func _avanzar_lucas(delta: float) -> void:
	var ap := _reproductor(lucas)
	var punto := _ruta[0]
	var falta := punto - lucas.global_position
	falta.y = 0.0
	var distancia := falta.length()
	# En el último tramo frena de a poco, con la animación al mismo ritmo
	var velocidad := VELOCIDAD_LUCAS
	if _ruta.size() == 1:
		velocidad *= clampf(distancia / 0.6, 0.4, 1.0)
	if ap:
		ap.speed_scale = velocidad / VELOCIDAD_ANIMACION
	if distancia > 0.001:
		lucas.global_position += falta / distancia * minf(velocidad * delta, distancia)
		lucas.rotation.y = lerp_angle(lucas.rotation.y, atan2(falta.x, falta.z), 1.0 - exp(-7.0 * delta))
	if distancia < 0.04:
		_ruta.remove_at(0)
		if _ruta.is_empty():
			if ap:
				ap.speed_scale = 1.0
				ap.play(ANIM_REPOSO, 0.5)
			_girar_hacia_jugador = 1.2
			lucas_llego.emit()


func _reproductor(nodo: Node) -> AnimationPlayer:
	var encontrados := nodo.find_children("*", "AnimationPlayer", true, false)
	return encontrados[0] as AnimationPlayer if not encontrados.is_empty() else null


# ----------------------------------------------------------
#  Puerta del cuarto
#  La casa es un solo modelo y las tres puertas de esa malla son una
#  sola pieza. Al cargar, los triángulos de la hoja del cuarto (y sus
#  picaportes) pasan a una malla aparte que gira sobre la bisagra.
# ----------------------------------------------------------
func _separar_hoja_puerta() -> void:
	var malla := get_node_or_null(RUTA_PUERTAS) as MeshInstance3D
	if malla == null or not malla.mesh is ArrayMesh or malla.mesh.get_surface_count() != 1:
		push_warning("casa.gd: no encontré la malla de la puerta del cuarto; no se va a abrir.")
		return
	var original: ArrayMesh = malla.mesh
	var arrays := original.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var resto := PackedInt32Array()
	var hoja := PackedInt32Array()
	for i in range(0, indices.size(), 3):
		var dentro := true
		for k in 3:
			if not CAJA_HOJA.has_point(malla.global_transform * vertices[indices[i + k]]):
				dentro = false
				break
		for k in 3:
			if dentro:
				hoja.append(indices[i + k])
			else:
				resto.append(indices[i + k])
	if hoja.is_empty():
		push_warning("casa.gd: la hoja de la puerta del cuarto no está donde se esperaba.")
		return
	var material := original.surface_get_material(0)

	arrays[Mesh.ARRAY_INDEX] = resto
	var sin_hoja := ArrayMesh.new()
	sin_hoja.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	sin_hoja.surface_set_material(0, material)

	arrays[Mesh.ARRAY_INDEX] = hoja
	var solo_hoja := ArrayMesh.new()
	solo_hoja.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	solo_hoja.surface_set_material(0, material)

	hoja_puerta = Node3D.new()
	hoja_puerta.name = "HojaPuertaCuarto"
	add_child(hoja_puerta)
	hoja_puerta.global_position = BISAGRA
	var instancia := MeshInstance3D.new()
	instancia.mesh = solo_hoja
	instancia.material_override = malla.material_override
	hoja_puerta.add_child(instancia)
	instancia.global_transform = malla.global_transform
	malla.mesh = sin_hoja       # solo esta instancia: la otra puerta usa la malla original

	sonido_puerta = AudioStreamPlayer3D.new()
	sonido_puerta.name = "SonidoPuerta"
	sonido_puerta.stream = jugador.door_sound.stream if jugador else null
	add_child(sonido_puerta)
	sonido_puerta.global_position = BISAGRA + Vector3(0.6, 1.1, 0.0)


func _abrir_puerta() -> void:
	if hoja_puerta == null:
		return
	if sonido_puerta and sonido_puerta.stream:
		sonido_puerta.play()
	var tween := create_tween()
	tween.tween_property(hoja_puerta, "rotation:y", deg_to_rad(APERTURA), 1.4) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

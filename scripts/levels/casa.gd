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

const Acompanante := preload("res://scripts/characters/acompanante.gd")
const VALERIA := preload("res://scenes/characters/valeria.tscn")
const INTERACTUABLE := preload("res://scripts/props/interactuable.gd")

# Valeria y los objetos (piso del cuarto y la cocina: y ≈ 0)
const VALERIA_PUERTA := Vector3(0.65, -0.01, 4.45)    # junto a la puerta del cuarto, adentro
const VALERIA_COCINA := Vector3(-3.05, -0.02, -2.2)   # en el marco de la puerta de la cocina
const FOTO_HELADERA := Vector3(-6.9, 1.45, -3.815)    # en la puerta de la heladera (mira a +Z)
const CUCHILLO := Vector3(-6.7, 1.052, -2.5)          # sobre la mesada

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

signal lucas_llego

## Segundos entre que Mateo se levanta y vibra el celular
@export var segundos_hasta_llamada := 3.0

@onready var jugador = $CharacterBody3D
@onready var lucas: Node3D = $Lucas
@onready var celular = get_node_or_null("Celular")

var hoja_puerta: Node3D
var sonido_puerta: AudioStreamPlayer3D
var _acompanante                        # Lucas caminando (scripts/characters/acompanante.gd)
var _mirando_al_jugador := false
var _valeria: Node3D
var _fuera_de_foco := false
var _espera_foco := 0.0
var _linterna_avisada := false
var _desde_cocina := Vector3.ZERO
var _inspeccion: Inspeccion
var _foto_heladera: StaticBody3D
var _foto_material: StandardMaterial3D
var _foto: Texture2D
var _ambiente: AmbienteEscuela


func _ready() -> void:
	if lucas:
		# Queda registrado para los diálogos (el jugador lo mira cuando habla).
		# Arranca oculto: todavía no llegó, primero llama por teléfono.
		Dialogos.registrar_personaje("lucas", lucas, Gestos.REPOSO)
		lucas.visible = false
	_separar_hoja_puerta()
	Dialogos.evento.connect(_al_evento)
	Dialogos.conversacion_terminada.connect(_al_terminar_conversacion)
	_empezar()


func _empezar() -> void:
	if jugador == null:
		return
	_preparar_objetos()
	await _despertar()
	# Valeria, junto a la puerta, de espaldas: "Buenos días. ¿Otra vez estás acá?"
	Dialogos.iniciar("casa_despertar")
	await Dialogos.conversacion_terminada
	await get_tree().create_timer(segundos_hasta_llamada, false).timeout
	_valeria_se_va_sin_que_la_vea()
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
		"valeria_aparece":
			match str(parametros.get("lugar", "")):
				"puerta_cuarto":
					_poner_valeria(VALERIA_PUERTA, false, PI)          # de espaldas: mira a la puerta (-Z)
				"marco_cocina":
					_poner_valeria(VALERIA_COCINA, true, 0.0)
					_desde_cocina = jugador.global_position
		"valeria_fuera_de_foco":
			_fuera_de_foco = bool(parametros.get("activo", true))
		"inspeccionar":
			_inspeccionar(str(parametros.get("objeto", "")))
		"silencio":
			_silencio(float(parametros.get("segundos", 1.0)))
		"ambiente":
			match str(parametros.get("nombre", "")):
				"cuarto_noche":
					_ambiente = AmbienteEscuela.new()
					_ambiente.jugador = jugador
					_ambiente.volumen_viento = -24.0
					_ambiente.pasos_lejanos = false
					add_child(_ambiente)
				"calle_noche":
					if _ambiente:
						_ambiente.callar(1.5)
		# llamada_celular / cortar_llamada: por ahora no se ven (no hay animación de manos)


func _al_terminar_conversacion(id: String) -> void:
	if id == "casa_llega_lucas" and jugador:
		jugador.bloquear_interaccion("casa_llamada", false)
		_fuera_de_foco = false
		if _valeria and _valeria.visible and _desde_cocina == Vector3.ZERO:
			_valeria.call("desaparecer")


# ----------------------------------------------------------
#  Valeria en la casa
#   - Al despertar, junto a la puerta del cuarto, de espaldas.
#   - Durante la charla con Lucas (valeria_fuera_de_foco): si el jugador
#     deja de mirar a Lucas, ella aparece donde mira; si vuelve a mirarlo,
#     desaparece. "La culpa de Mateo vive en el espacio que Lucas no ocupa."
#   - Con la linterna en la mano, en el marco de la puerta de la cocina.
#     Cuando el jugador da un paso hacia ella, desaparece.
# ----------------------------------------------------------
func _poner_valeria(lugar: Vector3, mirar: bool, giro: float) -> void:
	if _valeria == null:
		_valeria = VALERIA.instantiate()
		add_child(_valeria)
	_valeria.set("mirar_al_jugador", mirar)
	var marca := Marker3D.new()
	add_child(marca)
	marca.global_position = lugar
	marca.rotation.y = giro
	_valeria.call("aparecer", marca)
	marca.queue_free()


func _valeria_se_va_sin_que_la_vea() -> void:
	if _valeria == null or not _valeria.visible:
		return
	while _valeria.visible and _jugador_la_ve(0.45):
		await get_tree().process_frame
	_valeria.call("desaparecer")


func _jugador_la_ve(umbral: float) -> bool:
	var cam: Camera3D = jugador.camera
	var hacia := (_valeria.global_position + Vector3.UP * 1.3 - cam.global_position).normalized()
	return (-cam.global_basis.z).dot(hacia) > umbral


func _process(delta: float) -> void:
	if _mirando_al_jugador and _acompanante and _acompanante.raiz:
		var raiz: Node3D = _acompanante.raiz
		raiz.mover(raiz.global_position, jugador.global_position - raiz.global_position, 3.0, delta)
	_revisar_fuera_de_foco(delta)
	# con la linterna en la mano: Valeria en la cocina (una vez)
	if not _linterna_avisada and GameManager.has_flashlight:
		_linterna_avisada = true
		await get_tree().create_timer(1.2, false).timeout
		Dialogos.avisar("linterna_recogida")
	# en la cocina, al dar un paso hacia ella, ya no está
	if _desde_cocina != Vector3.ZERO and _valeria and _valeria.visible:
		var d0: float = _desde_cocina.distance_to(VALERIA_COCINA)
		if jugador.global_position.distance_to(VALERIA_COCINA) < d0 - 0.6:
			_valeria.call("desaparecer")
			_desde_cocina = Vector3.ZERO


func _revisar_fuera_de_foco(delta: float) -> void:
	_espera_foco = maxf(_espera_foco - delta, 0.0)
	if not _fuera_de_foco or not lucas.is_visible_in_tree():
		return
	var cam: Camera3D = jugador.camera
	var adelante := -cam.global_basis.z
	var a_lucas := (lucas.global_position + Vector3.UP * 1.5 - cam.global_position).normalized()
	var mira_a_lucas := adelante.dot(a_lucas)
	if _valeria and _valeria.visible:
		if mira_a_lucas > 0.85:
			_valeria.call("desaparecer")
			_espera_foco = 2.5
		return
	if mira_a_lucas < 0.5 and _espera_foco <= 0.0:
		# donde está mirando, a unos pasos, sin salir del cuarto (si ahí no entra,
		# un poco más a un costado de la mirada)
		var plano := Vector3(adelante.x, 0.0, adelante.z).normalized()
		var pie := Vector3(jugador.global_position.x, -0.01, jugador.global_position.z)
		for grados in [0, 20, -20, 35, -35]:
			var dir := plano.rotated(Vector3.UP, deg_to_rad(grados))
			var lugar: Vector3 = pie + dir * 2.2
			lugar.x = clampf(lugar.x, CUARTO.position.x + 0.35, CUARTO.end.x - 0.35)
			lugar.z = clampf(lugar.z, CUARTO.position.z + 0.35, CUARTO.end.z - 0.35)
			lugar.y = -0.01
			if lugar.distance_to(pie) > 1.3 and lugar.distance_to(lucas.global_position) > 1.0:
				_poner_valeria(lugar, true, 0.0)
				break


# ----------------------------------------------------------
#  Objetos: el celular (llamadas perdidas de Val), la foto de la
#  heladera y el cuchillo de la mesada.
# ----------------------------------------------------------
func _preparar_objetos() -> void:
	_inspeccion = Inspeccion.new()
	add_child(_inspeccion)
	# la foto, con un imán en la heladera (la misma de la escuela, del otro lado)
	_foto_heladera = _interactuable("FotoHeladera", "Presiona E para mirar la foto", "mirar_foto", FOTO_HELADERA, Vector3(0.16, 0.14, 0.06))
	var hoja := MeshInstance3D.new()
	var plano := QuadMesh.new()
	plano.size = Vector2(0.13, 0.095)
	hoja.mesh = plano
	_foto_material = StandardMaterial3D.new()
	_foto_material.albedo_color = Color(0.82, 0.78, 0.7)
	_foto_material.roughness = 0.7
	hoja.material_override = _foto_material
	_foto_heladera.add_child(hoja)
	hoja.position = Vector3(0, 0, 0.002)
	hoja.rotation.z = deg_to_rad(-4.0)
	var iman := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 0.012
	cil.bottom_radius = 0.012
	cil.height = 0.008
	iman.mesh = cil
	var rojo := StandardMaterial3D.new()
	rojo.albedo_color = Color(0.45, 0.12, 0.1)
	iman.material_override = rojo
	_foto_heladera.add_child(iman)
	iman.position = Vector3(0, 0.04, 0.006)
	iman.rotation.x = PI / 2.0
	# el cuchillo, sobre la mesada
	var cuchillo := _interactuable("Cuchillo", "Presiona E para mirar", "mirar_cuchillo", CUCHILLO, Vector3(0.32, 0.08, 0.12))
	var acero := StandardMaterial3D.new()
	acero.albedo_color = Color(0.62, 0.63, 0.65)
	acero.metallic = 1.0
	acero.roughness = 0.3
	var mango := StandardMaterial3D.new()
	mango.albedo_color = Color(0.1, 0.08, 0.07)
	mango.roughness = 0.8
	for parte in [[Vector3(0.2, 0.002, 0.032), Vector3(0.07, 0.001, 0.0), acero], [Vector3(0.11, 0.018, 0.024), Vector3(-0.085, 0.009, 0.0), mango]]:
		var mi := MeshInstance3D.new()
		var caja := BoxMesh.new()
		caja.size = parte[0]
		mi.mesh = caja
		mi.material_override = parte[2]
		cuchillo.add_child(mi)
		mi.position = parte[1]
	cuchillo.rotation.y = deg_to_rad(28.0)
	# la foto se saca de antemano (render aparte) y se da vuelta: Mateo a la izquierda,
	# Valeria en el medio y Lucas a la derecha, un paso afuera, mirando a Valeria
	var foto := await FotoVieja.sacar(self)
	if foto:
		var img := foto.get_image()
		img.flip_x()
		_foto = ImageTexture.create_from_image(img)
		_foto_material.albedo_texture = _foto
		_foto_material.albedo_color = Color(1, 1, 1)


func mirar_celular() -> void:
	if not Dialogos.esta_activa():
		Dialogos.iniciar("casa_telefono")


func mirar_foto(_quien = null) -> void:
	if not Dialogos.esta_activa():
		Dialogos.iniciar("casa_foto")


func mirar_cuchillo(_quien = null) -> void:
	if not Dialogos.esta_activa():
		Dialogos.iniciar("casa_cuchillo")


func _inspeccionar(objeto: String) -> void:
	match objeto:
		"telefono":
			_inspeccion.mostrar(null, "Llamadas perdidas",
				"Val    23:41\nVal    23:52\nVal    00:07\nVal    00:19\n\n20/9. Hace tres años.")
		"foto_heladera":
			_inspeccion.mostrar(_foto, "Una foto en la heladera, sostenida con un imán.", "")
		"cuchillo":
			_inspeccion.mostrar(null, "Un cuchillo de cocina.", "Mateo lo agarra. Lo mira un segundo. Lo vuelve a dejar.")


func _silencio(segundos: float) -> void:
	var master := AudioServer.get_bus_index("Master")
	var antes := AudioServer.get_bus_volume_db(master)
	AudioServer.set_bus_volume_db(master, -40.0)
	await get_tree().create_timer(segundos, false).timeout
	create_tween().tween_method(func(v: float) -> void: AudioServer.set_bus_volume_db(master, v), -40.0, antes, 0.8)


func _interactuable(nombre: String, texto: String, metodo: String, lugar: Vector3, tam: Vector3) -> StaticBody3D:
	var cuerpo := StaticBody3D.new()
	cuerpo.name = nombre
	cuerpo.collision_layer = 4
	cuerpo.collision_mask = 0
	cuerpo.set_script(INTERACTUABLE)
	cuerpo.set("texto", texto)
	cuerpo.set("metodo", metodo)
	add_child(cuerpo)
	cuerpo.global_position = lugar
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = tam
	forma.shape = caja
	cuerpo.add_child(forma)
	return cuerpo


func _lucas_entra() -> void:
	if lucas == null:
		return
	Dialogos.retener()
	# Cortó: unos segundos hasta que llega a la puerta
	await get_tree().create_timer(1.4, false).timeout
	var y := lucas.global_position.y
	var pasillo := Vector3(LUCAS_PASILLO.x, y, LUCAS_PASILLO.z)
	var adentro := Vector3(LUCAS_ADENTRO.x, y, LUCAS_ADENTRO.z)
	var lugar := _lugar_para_charlar(adentro, y)
	# Camina con la captura de movimiento, como en la calle y la escuela
	_acompanante = Acompanante.new()
	_acompanante.name = "Acompanante"
	add_child(_acompanante)
	var puntos: Array[Vector3] = [pasillo, adentro, lugar]
	if adentro.distance_to(lugar) < 0.1:
		puntos = [pasillo, adentro]
	_acompanante.preparar(lucas, jugador, puntos)
	_acompanante.guiar = false
	_acompanante.activo = false        # espera a que se abra la puerta
	lucas.visible = true
	Dialogos.registrar_personaje("lucas", lucas, Gestos.REPOSO)
	_abrir_puerta()
	await get_tree().create_timer(0.35, false).timeout
	_acompanante.activo = true
	while _acompanante.falta() > 0.05:
		await get_tree().process_frame
	_acompanante.activo = false
	_mirando_al_jugador = true
	lucas_llego.emit()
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

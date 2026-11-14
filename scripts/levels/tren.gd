extends Node3D

# ============================================================
#  ESCENA 4 — INTERIOR DEL TREN (scenes/levels/tren.tscn)
#
#  El vagón está quieto: lo que se mueve es el túnel. Las paredes
#  (un shader con juntas y cables) y las lámparas pasan hacia atrás
#  a la velocidad del tren, y la luz de cada lámpara barre el
#  interior al pasar. La cámara del jugador vibra y se balancea.
#
#  La charla (tren_charla) arranca sola con el DisparadorDialogo.
#  Esta escena maneja sus eventos:
#    valeria_aparece(lugar)  → la pone en el Marker3D de "Lugares"
#                              (si ya estaba en otro lado, parpadean
#                              las luces y se mueve en la oscuridad)
#    valeria_desaparece      → parpadeo y se va
#    sonido tren_frena       → frena (la charla espera a que pare)
#    silencio(segundos)      → baja el traqueteo un momento
#  Al terminar la charla se abre la puerta; al cruzarla, al patio.
# ============================================================

const ESCENA_SIGUIENTE := "res://scenes/levels/patio_escuela.tscn"
const ESCENA_MENU := "res://scenes/ui/menu_principal.tscn"
const POSTCREDITOS := "rencor_postcreditos"   # Engine meta: la pone creditos.gd

# Caja del vagón dentro de metro.glb (coordenadas del modelo, sin escalar).
# Todo lo que queda afuera (la estación entera) se borra al cargar.
const CAJA_VAGON := AABB(Vector3(-10.5, -6.5, 24.0), Vector3(5.0, 7.0, 25.0))
const METRO := preload("res://models/modelos organizados/via del tren/otra via del tren/metro.glb")
const AmbienteTren := preload("res://scripts/audio/ambiente_tren.gd")
const LOCOMOCION_LUCAS := preload("res://models/animaciones/locomocion_lucas.res")

# Estación de llegada: la misma del modelo, en espejo a lo largo (Z), así el andén sigue
# del lado de la puerta pero no es igual a la de salida. Ya parado el tren, la estación va
# de ESTACION_DESDE a ESTACION_HASTA (z del mundo). Para que no aparezca de golpe al lado
# del tren, al frenar arranca con la entrada bien adelante (DISTANCIA_LLEGADA).
const ESTACION_DESDE := -18.6
const ESTACION_HASTA := 35.1
const DISTANCIA_LLEGADA := 56.0
const PUERTA_HOJA_A := "Door_024"   # la puerta del medio, lado de la ventana (+X)
const PUERTA_HOJA_B := "Door_025"
const APERTURA_PUERTA := 0.66       # metros que se corre cada hoja

# Capas de render: las luces de adentro solo iluminan la capa 1 (vagón y
# personajes). El túnel va en la capa 2, así queda negro y solo lo
# iluminan las lámparas que pasan (sin sombras, la luz del vagón
# atravesaría las paredes y lo dejaría gris).
const CAPA_VAGON := 1
const CAPA_TUNEL := 2

@export var velocidad := 16.0                # m/s en marcha (~58 km/h)
@export var separacion_lamparas := 12.0
@export var largo_tunel := 72.0              # tramo en el que se reciclan las lámparas
@export var energia_lampara := 1.3
@export var segundos_frenado := 6.0
@export var vibracion_en_marcha := 0.1
@export var volumen_traqueteo := -6.0

@onready var jugador = $Jugador
@onready var lucas: Node3D = $Lucas
@onready var valeria = $Valeria
@onready var vagon: Node3D = $Vagon
@onready var lugares: Node3D = $Lugares
@onready var traqueteo: AudioStreamPlayer = $Traqueteo
@onready var frenado: AudioStreamPlayer = $Frenado
@onready var anden: Node3D = $Anden
@onready var material_tunel: ShaderMaterial = $Tunel/ParedDerecha.get_surface_override_material(0)

var avance := 0.0               # metros recorridos (mueve el túnel)
var velocidad_actual := 0.0
var puertas_abiertas := false
var bajando := false
var _lamparas: Array[Node3D] = []
var _luces_vagon: Array[OmniLight3D] = []
var _energia_vagon: Array[float] = []
var _hojas_puerta := {}          # MeshInstance3D -> dirección en la que se abre
var _frenando := false
var _avance_al_frenar := 0.0
var _distancia_frenado := 0.0
var _ambiente: Node
var _sonido_estacion: AudioStreamPlayer3D


func _ready() -> void:
	_preparar_vagon()
	_crear_lamparas()
	_crear_estacion_llegada()
	_ambiente = AmbienteTren.new()
	_ambiente.name = "AmbienteTren"
	add_child(_ambiente)
	for malla: MeshInstance3D in $Tunel.find_children("*", "MeshInstance3D", true, false):
		malla.layers = CAPA_TUNEL
	for malla: MeshInstance3D in anden.find_children("*", "MeshInstance3D", true, false):
		malla.layers = CAPA_TUNEL
	for luz: OmniLight3D in $LucesVagon.get_children():
		luz.light_cull_mask = CAPA_VAGON
		_luces_vagon.append(luz)
		_energia_vagon.append(luz.light_energy)
	anden.visible = false   # aparece lejos al frenar y llega con el tren

	Gestos.preparar(lucas, LOCOMOCION_LUCAS)
	Dialogos.registrar_personaje("lucas", lucas, Gestos.REPOSO)
	Dialogos.evento.connect(_al_evento)
	Dialogos.conversacion_terminada.connect(_al_terminar_conversacion)

	# El tren ya viene andando cuando empieza la escena
	velocidad_actual = velocidad
	var sonido: AudioStream = traqueteo.stream.duplicate()
	if "loop" in sonido:
		sonido.loop = true
	traqueteo.stream = sonido
	traqueteo.volume_db = volumen_traqueteo
	traqueteo.play()
	jugador.vibrar(vibracion_en_marcha)
	_poner_campera()
	if Engine.has_meta(POSTCREDITOS):
		Engine.remove_meta(POSTCREDITOS)
		_postcreditos()
	else:
		_poner_figura()


# ----------------------------------------------------------
#  La campera y la figura del fondo
#  "Unos asientos adelante hay una campera colgada en el respaldo. El
#  asiento está vacío. La campera es de Valeria." (tren_campera)
#  "Alguien sentado de espaldas en el último asiento. El tren llega antes
#  de que el jugador alcance el asiento." (tren_figura) Nunca se resuelve
#  quién es: si el jugador llega cerca, las luces fallan y ya no está.
# ----------------------------------------------------------
const CAMPERA := Vector3(-1.33, 0.8, 3.4)       # sobre el respaldo del banco de la izquierda
const FIGURA := Vector3(-0.98, 0.0, 7.35)       # el último asiento del otro extremo
const INTERACTUABLE := preload("res://scripts/props/interactuable.gd")
const MODELO_LUCAS := preload("res://models/characters/protas/lucas/lucas.glb")

var _figura: Node3D
var _figura_avisada := false


func _poner_campera() -> void:
	var cuerpo := StaticBody3D.new()
	cuerpo.name = "Campera"
	cuerpo.collision_layer = 4
	cuerpo.collision_mask = 0
	cuerpo.set_script(INTERACTUABLE)
	cuerpo.set("texto", "Presiona E para tocar la campera")
	cuerpo.set("metodo", "tocar_campera")
	add_child(cuerpo)
	cuerpo.global_position = CAMPERA
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(0.3, 0.5, 0.5)
	forma.shape = caja
	cuerpo.add_child(forma)
	var tela := StandardMaterial3D.new()
	tela.albedo_color = Color(0.2, 0.09, 0.08)     # bordó apagado
	tela.roughness = 0.95
	# colgada: una mitad cae hacia el asiento y la otra hacia la pared, una manga suelta
	for parte in [[Vector3(0.05, 0.42, 0.44), Vector3(0.07, -0.18, 0.0), -0.12],
			[Vector3(0.05, 0.3, 0.42), Vector3(-0.06, -0.12, 0.0), 0.18],
			[Vector3(0.12, 0.05, 0.46), Vector3(0.0, 0.03, 0.0), 0.0],
			[Vector3(0.07, 0.36, 0.09), Vector3(0.1, -0.24, 0.24), -0.3]]:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = parte[0]
		mi.mesh = b
		mi.material_override = tela
		cuerpo.add_child(mi)
		mi.position = parte[1]
		mi.rotation.z = parte[2]


func tocar_campera(_quien = null) -> void:
	if not Dialogos.esta_activa():
		Dialogos.iniciar("tren_campera")


func _poner_figura() -> void:
	_figura = MODELO_LUCAS.instantiate()
	_figura.name = "Figura"
	add_child(_figura)
	_figura.global_position = FIGURA
	_figura.rotation.y = 0.45      # casi de espaldas al vagón
	var oscuro := StandardMaterial3D.new()
	oscuro.albedo_color = Color(0.045, 0.045, 0.05)
	oscuro.roughness = 0.95
	for m: MeshInstance3D in _figura.find_children("*", "MeshInstance3D", true, false):
		m.material_override = oscuro
	var ap := Gestos.preparar(_figura, LOCOMOCION_LUCAS)
	ap.play("gestos/sentado")


func _revisar_figura() -> void:
	if _figura == null or not _figura.visible:
		return
	var p: Vector3 = jugador.global_position
	if not _figura_avisada and p.z > 4.4 and not Dialogos.esta_activa():
		_figura_avisada = true
		Dialogos.iniciar("tren_figura")       # Lucas, desde su lugar: "¿A dónde vas?"
	if p.distance_to(FIGURA + Vector3.UP) < 2.0:
		_parpadear(func() -> void: _figura.visible = false)


# ----------------------------------------------------------
#  Post-créditos: Lucas en el tren
#  "El tren en movimiento. Lucas sentado solo. Sus manos sobre sus
#  rodillas. Las manos tiemblan levemente. No llora. El tren frena.
#  Las puertas abren. Lucas no se mueve. Las puertas cierran. El tren
#  sigue." Sin música. La pone creditos.gd (Engine meta POSTCREDITOS).
# ----------------------------------------------------------
func _postcreditos() -> void:
	var charla := get_node_or_null("DialogoTren")
	if charla:
		charla.queue_free()
	valeria.visible = false
	jugador.iniciar_cinematica(false)
	jugador.visible = false
	jugador.bloquear_movimiento("postcreditos", true)
	# solo, en el banco de la izquierda, mirando al pasillo
	lucas.global_position = Vector3(-1.02, 0.0, -2.6)
	lucas.rotation = Vector3(0.0, PI / 2.0, 0.0)
	var ap := lucas.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	ap.play("gestos/sentado")
	var cam: Camera3D = jugador.camera
	cam.global_transform = Transform3D(Basis.looking_at(Vector3(-0.95, 0.72, -2.6) - Vector3(0.6, 1.3, -0.8)), Vector3(0.6, 1.3, -0.8))
	cam.fov = 55.0
	Dialogos.quitar_fundido(3.0)
	jugador.fade_rect.modulate.a = 0.0
	await get_tree().create_timer(9.0, false).timeout
	# frena en una estación; las puertas se abren; nadie baja
	await _frenar()
	await get_tree().create_timer(1.0, false).timeout
	_abrir_puertas()
	await get_tree().create_timer(6.0, false).timeout
	puertas_abiertas = false
	_ambiente.puertas()
	var cierre := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for hoja: MeshInstance3D in _hojas_puerta:
		cierre.tween_property(hoja, "global_position", hoja.global_position - _hojas_puerta[hoja] * APERTURA_PUERTA, 1.6)
	await cierre.finished
	await get_tree().create_timer(1.5, false).timeout
	# y sigue: la estación queda atrás
	_frenando = true
	_avance_al_frenar = avance
	_distancia_frenado = 0.0
	traqueteo.volume_db = -30.0
	traqueteo.play()
	var arranque := create_tween().set_parallel()
	arranque.tween_property(self, "velocidad_actual", velocidad, 8.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	arranque.tween_property(traqueteo, "volume_db", volumen_traqueteo, 6.0)
	arranque.tween_property(_sonido_estacion, "volume_db", -40.0, 6.0)
	await get_tree().create_timer(9.0, false).timeout
	await jugador.fade_out(3.0)
	await get_tree().create_timer(2.0, false).timeout
	Cargador.cambiar_escena(ESCENA_MENU)


func _process(delta: float) -> void:
	_revisar_figura()
	avance += velocidad_actual * delta
	material_tunel.set_shader_parameter("avance", avance)
	_mover_lamparas()
	if _frenando:
		# El andén pasa a la misma velocidad que el túnel y queda en la puerta al parar
		anden.position.z = (avance - _avance_al_frenar) - _distancia_frenado
	# donde está la estación, el túnel se abre (pared derecha y techo)
	if anden.visible:
		material_tunel.set_shader_parameter("hueco_desde", anden.position.z + ESTACION_DESDE)
		material_tunel.set_shader_parameter("hueco_hasta", anden.position.z + ESTACION_HASTA)
	_ambiente.velocidad = velocidad_actual / velocidad

	# Al llegar a la puerta abierta, se baja. (La colisión del jugador mide 2 m
	# y la puerta 1,98 m: no cruza el marco, así que se baja al llegar a él.)
	if puertas_abiertas and not bajando:
		var p: Vector3 = jugador.global_position
		if p.x > 0.88 and absf(p.z) < 0.6:
			_bajar()


# ----------------------------------------------------------
#  Vagón
# ----------------------------------------------------------

# Deja solo el vagón del metro.glb, le da colisión y ubica las hojas de la puerta
func _preparar_vagon() -> void:
	# El vidrio del modelo es casi opaco: se cambia por uno oscuro y transparente
	var vidrio := StandardMaterial3D.new()
	vidrio.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vidrio.albedo_color = Color(0.04, 0.05, 0.055, 0.22)
	vidrio.roughness = 0.08
	vidrio.metallic_specular = 0.7

	var al_modelo := vagon.global_transform.affine_inverse()
	for malla: MeshInstance3D in vagon.find_children("*", "MeshInstance3D", true, false):
		var caja := (al_modelo * malla.global_transform) * malla.get_aabb()
		if not CAJA_VAGON.encloses(caja):
			malla.queue_free()
			continue
		var nombre := String(malla.name)
		if nombre.contains("Glass"):
			malla.material_override = vidrio
			malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		malla.create_trimesh_collision()
		if nombre.begins_with(PUERTA_HOJA_A):
			_hojas_puerta[malla] = Vector3.FORWARD    # -Z
		elif nombre.begins_with(PUERTA_HOJA_B):
			_hojas_puerta[malla] = Vector3.BACK       # +Z


# La estación de llegada (antes era un piso de 1 m y una pared a medio metro de la
# puerta: no se veía nada). Es el metro.glb sin el vagón, en espejo a lo largo, con sus
# luces. Va adentro de Anden, que es lo que se mueve al llegar.
func _crear_estacion_llegada() -> void:
	var pared := anden.get_node_or_null("Pared")
	if pared:
		pared.free()
	var piso_malla := anden.get_node_or_null("Piso/Malla") as MeshInstance3D
	if piso_malla:
		piso_malla.visible = false
	var estacion: Node3D = METRO.instantiate()
	estacion.name = "EstacionLlegada"
	anden.add_child(estacion)
	var t := vagon.transform
	var espejo := Basis.from_scale(Vector3(1.0, 1.0, -1.0))
	estacion.transform = Transform3D(espejo * t.basis, espejo * t.origin)
	var al_modelo := estacion.global_transform.affine_inverse()
	for malla: MeshInstance3D in estacion.find_children("*", "MeshInstance3D", true, false):
		var caja := (al_modelo * malla.global_transform) * malla.get_aabb()
		if CAJA_VAGON.encloses(caja):
			malla.free()   # el vagón de la estación: ya está el nuestro
			continue
		malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# tubos de luz cálidos a lo largo del andén
	for z in [-15.0, -7.0, 1.0, 9.0, 17.0, 26.0]:
		var luz := OmniLight3D.new()
		luz.light_color = Color(1.0, 0.88, 0.7)
		luz.light_energy = 1.5
		luz.omni_range = 9.0
		luz.omni_attenuation = 1.3
		luz.position = Vector3(4.2, 3.3, z)
		anden.add_child(luz)
	# el murmullo de la estación (el mismo de la escena de la estación), que llega con ella
	_sonido_estacion = AudioStreamPlayer3D.new()
	var murmullo: AudioStream = load("res://audio/sfx/estacion de tren/ambiente 27s.mp3").duplicate()
	if "loop" in murmullo:
		murmullo.loop = true
	_sonido_estacion.stream = murmullo
	_sonido_estacion.position = Vector3(5.0, 1.6, 0.0)
	_sonido_estacion.unit_size = 14.0
	_sonido_estacion.volume_db = -6.0
	anden.add_child(_sonido_estacion)


func _abrir_puertas() -> void:
	_ambiente.puertas()
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for hoja: MeshInstance3D in _hojas_puerta:
		var destino: Vector3 = hoja.global_position + _hojas_puerta[hoja] * APERTURA_PUERTA
		tween.tween_property(hoja, "global_position", destino, 1.6)
	await tween.finished
	puertas_abiertas = true


func _bajar() -> void:
	bajando = true
	await jugador.fade_out(0.8)
	Cargador.cambiar_escena(ESCENA_SIGUIENTE)


# ----------------------------------------------------------
#  Túnel: lámparas que pasan
# ----------------------------------------------------------

func _crear_lamparas() -> void:
	var malla := BoxMesh.new()
	malla.size = Vector3(0.06, 0.09, 0.42)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.9, 0.85, 0.75)
	material.emission_enabled = true
	material.emission = Color(1.0, 0.86, 0.66)
	material.emission_energy_multiplier = 2.5
	malla.material = material

	var cantidad := int(largo_tunel / separacion_lamparas)
	for lado in [-1.0, 1.0]:
		for i in cantidad:
			var lampara := Node3D.new()
			# Las de un lado van corridas media separación: pasan alternadas
			lampara.set_meta("z0", i * separacion_lamparas + (separacion_lamparas * 0.5 if lado > 0.0 else 0.0))
			lampara.set_meta("lado_anden", lado > 0.0)
			lampara.position = Vector3(2.56 * lado, 1.55, 0.0)
			var foco := MeshInstance3D.new()
			foco.mesh = malla
			foco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			lampara.add_child(foco)
			var luz := OmniLight3D.new()
			luz.position = Vector3(-0.25 * lado, 0.0, 0.0)
			luz.light_color = Color(1.0, 0.86, 0.66)
			luz.omni_range = 5.0
			luz.omni_attenuation = 1.4
			luz.light_energy = energia_lampara
			lampara.add_child(luz)
			$Tunel.add_child(lampara)
			_lamparas.append(lampara)


# El tren va hacia -Z, así que el túnel pasa hacia +Z.
# Solo se prenden las luces de las lámparas cercanas al vagón (y se
# apagan de a poco): el renderer Compatibility tiene un límite de
# luces por objeto.
func _mover_lamparas() -> void:
	for lampara in _lamparas:
		var z := fposmod(float(lampara.get_meta("z0")) + avance, largo_tunel) - largo_tunel * 0.5
		lampara.position.z = z
		# En el tramo del andén no hay lámparas de túnel (quedarían en la pared)
		var en_estacion := anden.visible and z > anden.position.z + ESTACION_DESDE - 1.0 \
			and z < anden.position.z + ESTACION_HASTA + 1.0
		lampara.visible = not (en_estacion and lampara.get_meta("lado_anden"))
		var luz: OmniLight3D = lampara.get_child(1)
		var peso := clampf((9.5 - absf(z)) / 2.5, 0.0, 1.0) if lampara.visible else 0.0
		luz.visible = peso > 0.0
		luz.light_energy = energia_lampara * peso


# ----------------------------------------------------------
#  Eventos de la charla
# ----------------------------------------------------------

func _al_evento(nombre: String, parametros: Dictionary) -> void:
	match nombre:
		"valeria_aparece":
			var lugar := lugares.get_node_or_null(str(parametros.get("lugar", ""))) as Node3D
			if lugar == null:
				push_warning("Tren: no hay un lugar '%s' en Lugares" % parametros.get("lugar", ""))
				return
			if valeria.visible:
				_parpadear(valeria.aparecer.bind(lugar))   # se mueve en la oscuridad
			else:
				valeria.aparecer(lugar)
		"valeria_desaparece":
			if valeria.visible:
				_parpadear(valeria.desaparecer)
		"sonido":
			if parametros.get("nombre", "") == "tren_frena":
				_frenar()
		"silencio":
			_bajar_traqueteo(float(parametros.get("segundos", 1.0)))


func _al_terminar_conversacion(id: String) -> void:
	if id == "tren_charla":
		_abrir_puertas()


# Las luces del vagón fallan un instante (dos caídas cortas). En la
# segunda, cuando está más oscuro, pasa lo que haya que hacer.
func _parpadear(en_la_oscuridad := Callable()) -> void:
	_poner_luces_vagon(0.15)
	await get_tree().create_timer(0.06, false).timeout
	_poner_luces_vagon(1.0)
	await get_tree().create_timer(0.1, false).timeout
	_poner_luces_vagon(0.04)
	if en_la_oscuridad.is_valid():
		en_la_oscuridad.call()
	await get_tree().create_timer(0.18, false).timeout
	_poner_luces_vagon(0.6)
	await get_tree().create_timer(0.05, false).timeout
	_poner_luces_vagon(1.0)


func _poner_luces_vagon(proporcion: float) -> void:
	for i in _luces_vagon.size():
		_luces_vagon[i].light_energy = _energia_vagon[i] * proporcion


# Frena en `segundos_frenado`. La charla espera (retener) hasta que para,
# así "Ya llegamos" se dice con el tren quieto.
func _frenar() -> void:
	if _frenando:
		return
	Dialogos.retener()
	# Con la velocidad bajando como "quad ease out", el tren recorre v·t/3 hasta
	# parar. La estación arranca más lejos (DISTANCIA_LLEGADA, con su entrada
	# adelante del tren): primero se acerca a toda velocidad y después frena,
	# así llega justo a la puerta.
	_frenando = true
	_avance_al_frenar = avance
	_distancia_frenado = DISTANCIA_LLEGADA
	anden.position.z = -_distancia_frenado
	anden.visible = true
	_sonido_estacion.volume_db = -40.0
	_sonido_estacion.play()
	create_tween().tween_property(_sonido_estacion, "volume_db", -6.0, 5.0)
	var a_velocidad := maxf(DISTANCIA_LLEGADA - velocidad_actual * segundos_frenado / 3.0, 0.0) / maxf(velocidad_actual, 0.1)
	await get_tree().create_timer(a_velocidad, false).timeout
	frenado.play()
	_ambiente.frenar(segundos_frenado)

	var tween := create_tween().set_parallel()
	tween.tween_property(self, "velocidad_actual", 0.0, segundos_frenado) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(traqueteo, "volume_db", -40.0, segundos_frenado)
	tween.tween_method(jugador.vibrar, vibracion_en_marcha, 0.0, segundos_frenado)
	await tween.finished
	_frenando = false
	anden.position.z = 0.0
	traqueteo.stop()
	jugador.temblar(0.7, 0.35)   # el último sacudón al parar
	await get_tree().create_timer(1.0, false).timeout
	Dialogos.soltar()


func _bajar_traqueteo(segundos: float) -> void:
	var tween := create_tween()
	tween.tween_property(traqueteo, "volume_db", volumen_traqueteo - 8.0, 0.3)
	tween.tween_interval(maxf(segundos - 0.6, 0.0))
	tween.tween_property(traqueteo, "volume_db", volumen_traqueteo, 0.3)

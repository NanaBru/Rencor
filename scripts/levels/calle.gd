extends Node3D

# ============================================================
#  LA CALLE — escena 2 del guion (camino a la estación)
#  La geometría la arma tools/construir_calle (ver docs/arquitectura.md).
#
#   - Lucas va un paso adelante por RecorridoLucas (Marker3D en orden),
#     a su ritmo y con el mismo cuerpo que el jugador (captura de
#     movimiento, pasitos al girar). Si el jugador se queda, sigue unos
#     metros, frena y lo espera mirándolo; si lo alcanza, apura el paso.
#     En los marcadores con metadatos:
#       espera = "jugador"  → no sigue hasta que el jugador esté cerca
#       espera = "dialogo"  → no sigue hasta que termine la charla
#                             de la esquina (ciudad_camino)
#       accion = "abrir_puerta" → abre la puerta de la calle
#       mira = Vector3      → hacia dónde mira mientras espera
#   - La luz del pasillo y la escalera se apaga sola (temporizador),
#     como en cualquier edificio; los pulsadores la vuelven a prender.
#   - Adentro el viento de la calle se oye apagado; al salir, de golpe.
#   - Un auto pasa una vez a lo lejos por la calle de la T.
#   - Al bajar la escalera del subte, fundido y estación.
# ============================================================

const ANIM_REPOSO := Gestos.REPOSO
const ESCENA_SIGUIENTE := "res://scenes/levels/estacion_de_tren.tscn"
const CHARLA_ESQUINA := "ciudad_camino"

const NPC_CAMINANTE := preload("res://scripts/characters/npc_caminante.gd")
const LOCOMOCION_LUCAS := preload("res://models/animaciones/locomocion_lucas.res")

const PASO_LUCAS := 1.35            # m/s: su ritmo, paseando
const PASO_APURADO := 2.3           # si el jugador lo alcanza, apura (camina rápido, no corre)
const PASO_CORRIENDO := 3.4         # si el jugador se le fue muy adelante, trota
const ADELANTE := 1.8               # metros que le gusta ir delante del jugador
const ESPERA_DESDE := 4.5           # si le saca más y el jugador está quieto, frena y lo espera
const SIGUE_DESDE := 2.8            # cuando el jugador se acerca a menos, sigue
const DEMASIADO_ATRAS := 7.0        # con el jugador más lejos, siempre lo espera
const ACELERACION := 1.6            # m/s²: arranca y frena como una persona, no en seco

const CAJA_EDIFICIO := AABB(Vector3(-1.3, 0.0, 0.25), Vector3(4.0, 7.0, 13.7))
const CAJA_BAJADA := AABB(Vector3(77.7, -3.5, 28.6), Vector3(2.1, 3.0, 9.5))
const PUERTA_ABIERTA := -85.0       # grados (hacia adentro del hall)

@export var segundos_luz := 70.0    # lo que dura prendida la luz del pasillo
@export var volumen_viento := -16.0

@onready var jugador = $Jugador
@onready var lucas: Node3D = $Lucas
@onready var recorrido: Node3D = $RecorridoLucas
@onready var viento: AudioStreamPlayer = $Viento
@onready var bisagra: Node3D = $EdificioMateo/PuertaCalle
@onready var sonido_puerta: AudioStreamPlayer3D = $SonidoPuerta

var _puntos: Array[Vector3] = []
var _largos: Array[float] = []      # distancia acumulada hasta cada punto
var _datos: Array[Dictionary] = []
var _cumplidas := {}                # paradas que ya se pasaron
var _s_lucas := 0.0
var _vel_lucas := 0.0
var _s_jugador_antes := 0.0
var _v_jugador := 0.0
var _esperando := false             # frenó para esperar al jugador
var _quieto := 0.0                  # segundos que lleva parado
var _lucas_raiz: Node3D             # lo que se mueve; adentro, el cuerpo y el modelo de Lucas
var _anim: AnimationPlayer
var _espera_puerta := 0.0

var _puerta_abierta := false
var _tween_puerta: Tween
var _hoja_interactuable: Node

var _bus := -1
var _filtro: AudioEffectLowPassFilter
var _adentro := 1.0                 # 1 adentro del edificio, 0 en la calle (suave)
var _luces_hasta := 0.0
var _luces_prendidas := false
var _plafones: Array[MeshInstance3D] = []
var _plafon_apagado: StandardMaterial3D

var _auto: Node3D
var _auto_paso := false
var _saliendo := false
var _t := 0.0
var _faroles: Array[Light3D] = []
var _proxima_sombra := 0.0


func _ready() -> void:
	for e in get_tree().get_nodes_in_group("edificio_ladrillo"):
		var izquierdo := e.find_child("Object_4", true, false)
		if izquierdo:
			izquierdo.visible = false        # el modelo trae dos edificios; se usa uno
	_hoja_interactuable = bisagra.find_child("Colision", true, false)
	_preparar_cuerpo_lucas()
	_preparar_recorrido()
	_anim = _reproductor(lucas)
	Dialogos.registrar_personaje("lucas", lucas, ANIM_REPOSO)
	_preparar_audio()
	_preparar_luces()
	prender_luces()
	for luz: Light3D in get_tree().get_nodes_in_group("luz_calle"):
		_faroles.append(luz)
	_auto = _crear_auto()


# ----------------------------------------------------------
#  Lucas, un paso adelante
# ----------------------------------------------------------
func _preparar_recorrido() -> void:
	var total := 0.0
	for marca: Node3D in recorrido.get_children():
		if not _puntos.is_empty():
			total += _puntos[-1].distance_to(marca.global_position)
		_puntos.append(marca.global_position)
		_largos.append(total)
		var d := {}
		for k in marca.get_meta_list():
			d[k] = marca.get_meta(k)
		_datos.append(d)
	_lucas_raiz.global_position = _puntos[0]
	var hacia := _puntos[1] - _puntos[0]
	_lucas_raiz.rotation.y = atan2(-hacia.x, -hacia.z)


# Lucas camina con la misma captura de movimiento que el jugador (CuerpoProcedural):
# el modelo pasa a estar adentro de un cuerpo, y el cuerpo adentro de una raíz que
# mueve esta escena. Parado, usa el reposo y los gestos de Gestos (scripts/characters/gestos.gd).
func _preparar_cuerpo_lucas() -> void:
	var raiz := Node3D.new()
	raiz.set_script(NPC_CAMINANTE)
	raiz.name = "LucasCaminando"
	var cuerpo := CuerpoProcedural.new()
	cuerpo.name = "Cuerpo"
	cuerpo.animaciones = LOCOMOCION_LUCAS
	cuerpo.primera_persona = false
	cuerpo.con_linterna = false
	cuerpo.usar_animacion_externa = true
	var escala := lucas.scale.x
	remove_child(lucas)
	cuerpo.add_child(lucas)
	# las animaciones miran a +Z y el cuerpo a -Z
	lucas.transform = Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * escala), Vector3.ZERO)
	Gestos.preparar(lucas, LOCOMOCION_LUCAS)   # parado: reposo y gestos de los diálogos
	raiz.add_child(cuerpo)
	add_child(raiz)
	_lucas_raiz = raiz


func _process(delta: float) -> void:
	_t += delta
	_mover_lucas(delta)
	_sonido_adentro_afuera(delta)
	_revisar_luces()
	_revisar_puerta()
	_revisar_auto()
	_revisar_bajada()
	if _t > _proxima_sombra:
		_proxima_sombra = _t + 0.3
		_repartir_sombras()


# Las sombras son lo más caro: solo las tienen los 3 faroles más cercanos al
# jugador, y las luces del edificio mientras está adentro
func _repartir_sombras() -> void:
	var p: Vector3 = jugador.global_position
	var adentro := CAJA_EDIFICIO.grow(1.0).has_point(p)
	for luz: Light3D in get_tree().get_nodes_in_group("luz_edificio"):
		luz.shadow_enabled = adentro and luz.get_meta("sombra", false)
	_faroles.sort_custom(func(a: Light3D, b: Light3D): return a.global_position.distance_squared_to(p) < b.global_position.distance_squared_to(p))
	for i in _faroles.size():
		_faroles[i].shadow_enabled = i < 3 and _faroles[i].global_position.distance_to(p) < 30.0


func _mover_lucas(delta: float) -> void:
	var pos_jugador: Vector3 = jugador.global_position - Vector3.UP * jugador.global_basis.get_scale().y
	var s_jugador := _s_de(pos_jugador)
	var parada := _proxima_parada()
	var tope := _largos[-1] if parada < 0 else _largos[parada]

	# Llegó a una parada: ¿ya puede seguir?
	if parada >= 0 and _s_lucas >= tope - 0.05:
		var d := _datos[parada]
		var sigue := true
		match d.get("espera", ""):
			"jugador":
				sigue = pos_jugador.distance_to(_puntos[parada]) < float(d.get("distancia", 3.0))
			"dialogo":
				sigue = Dialogos.ya_vista(CHARLA_ESQUINA) and not Dialogos.esta_activa()
		if d.get("accion", "") == "abrir_puerta" and not _cumplidas.has(parada):
			abrir_puerta_calle()
			_espera_puerta = 0.8
		if sigue:
			_cumplidas[parada] = true

	# Lucas camina a su ritmo, no al del jugador: si el jugador se frena, él sigue hasta
	# sacarle unos metros, frena de a poco y lo espera (y se da vuelta a mirarlo). Si el
	# jugador lo alcanza, apura el paso; si se le va muy adelante, trota.
	var v_jugador := clampf((s_jugador - _s_jugador_antes) / maxf(delta, 0.001), 0.0, 5.0)
	_s_jugador_antes = s_jugador
	_v_jugador = lerpf(_v_jugador, v_jugador, 1.0 - exp(-4.0 * delta))
	var ventaja := _s_lucas - s_jugador
	if _esperando:
		if ventaja < SIGUE_DESDE or (_v_jugador > 0.6 and ventaja < ESPERA_DESDE - 0.5):
			_esperando = false
	elif ventaja > ESPERA_DESDE and _v_jugador < 0.4:
		_esperando = true
	if ventaja > DEMASIADO_ATRAS:
		_esperando = true

	var deseada := 0.0
	if not _esperando:
		deseada = PASO_LUCAS
		if ventaja < -2.0:
			deseada = PASO_CORRIENDO
		elif ventaja < ADELANTE:
			deseada = lerpf(PASO_LUCAS, PASO_APURADO, clampf((ADELANTE - ventaja) / 1.5, 0.0, 1.0))
			deseada = maxf(deseada, minf(_v_jugador, PASO_APURADO))
		elif ventaja > ADELANTE + 1.2 and _v_jugador > 0.4:
			deseada = 1.15   # se adelantó de más: afloja un poco
	if _espera_puerta > 0.0:
		_espera_puerta -= delta
		deseada = 0.0
	# frena a tiempo para quedar justo en la próxima parada
	deseada = minf(deseada, sqrt(2.0 * ACELERACION * maxf(tope - _s_lucas, 0.0)))
	_vel_lucas = move_toward(_vel_lucas, deseada, delta * ACELERACION * (1.6 if deseada > _vel_lucas else 1.0))
	_s_lucas = clampf(_s_lucas + _vel_lucas * delta, _s_lucas, maxf(tope, _s_lucas))
	var posicion := _punto_en(_s_lucas)

	# Hacia dónde mira: caminando, hacia adelante; parado un rato, al jugador (o adonde
	# diga la parada). El cuerpo gira con pasitos, no sobre su eje.
	var mira := Vector3.ZERO
	var rapidez := 5.0
	if _vel_lucas > 0.15:
		_quieto = 0.0
		mira = _punto_en(_s_lucas + 0.8) - posicion
	else:
		_quieto += delta
		rapidez = 3.0
		if parada >= 0 and _datos[parada].has("mira") and Dialogos.esta_activa():
			# Durante la charla de la esquina mira la escuela, no a Mateo
			mira = (_datos[parada]["mira"] as Vector3) - posicion
		elif _quieto > 0.6:
			mira = pos_jugador - posicion
	_lucas_raiz.mover(posicion, mira, rapidez, delta)


# Índice de la próxima parada sin cumplir (o -1)
func _proxima_parada() -> int:
	for i in _puntos.size():
		if _largos[i] < _s_lucas - 0.06:
			continue
		var d := _datos[i]
		if (d.has("espera") or d.has("accion")) and not _cumplidas.has(i):
			return i
	return -1


func _punto_en(s: float) -> Vector3:
	s = clampf(s, 0.0, _largos[-1])
	for i in range(1, _puntos.size()):
		if s <= _largos[i]:
			var tramo := _largos[i] - _largos[i - 1]
			var k := (s - _largos[i - 1]) / tramo if tramo > 0.0 else 0.0
			return _puntos[i - 1].lerp(_puntos[i], k)
	return _puntos[-1]


# Dónde está el jugador a lo largo del recorrido (solo cerca de Lucas, para no
# saltar a otro tramo que pase cerca, como los dos tramos de la escalera)
func _s_de(p: Vector3) -> float:
	var mejor := _s_lucas
	var mejor_d := INF
	for i in range(1, _puntos.size()):
		if _largos[i] < _s_lucas - 25.0 or _largos[i - 1] > _s_lucas + 12.0:
			continue
		var a := _puntos[i - 1]
		var b := _puntos[i]
		var ab := b - a
		var k := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		var d := p.distance_to(a + ab * k)
		if d < mejor_d:
			mejor_d = d
			mejor = _largos[i - 1] + ab.length() * k
	return mejor


func _reproductor(nodo: Node) -> AnimationPlayer:
	var encontrados := nodo.find_children("*", "AnimationPlayer", true, false)
	return encontrados[0] as AnimationPlayer if not encontrados.is_empty() else null


# ----------------------------------------------------------
#  La puerta de la calle
# ----------------------------------------------------------
func abrir_puerta_calle(_quien = null) -> void:
	if _puerta_abierta:
		return
	_puerta_abierta = true
	if _hoja_interactuable:
		_hoja_interactuable.set("activo", false)
	sonido_puerta.play()
	_girar_puerta(PUERTA_ABIERTA, 1.0)


func _revisar_puerta() -> void:
	# Se cierra sola cuando los dos ya salieron y el jugador se alejó
	if not _puerta_abierta:
		return
	var p: Vector3 = jugador.global_position
	if p.z < -1.0 and _lucas_raiz.global_position.z < -0.5 and Vector2(p.x, p.z).length() > 4.0:
		_puerta_abierta = false
		_girar_puerta(0.0, 1.6)
		get_tree().create_timer(1.45, false).timeout.connect(func():
			sonido_puerta.play()
			if _hoja_interactuable:
				_hoja_interactuable.set("activo", true))


func _girar_puerta(grados: float, segundos: float) -> void:
	if _tween_puerta and _tween_puerta.is_valid():
		_tween_puerta.kill()
	_tween_puerta = create_tween()
	_tween_puerta.tween_property(bisagra, "rotation:y", deg_to_rad(grados), segundos) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT if grados != 0.0 else Tween.EASE_IN_OUT)


# ----------------------------------------------------------
#  Luz de pasillo con temporizador
# ----------------------------------------------------------
func _preparar_luces() -> void:
	var plafones := get_node_or_null("EdificioMateo/Plafones/Malla") as MeshInstance3D
	if plafones:
		_plafones.append(plafones)
	_plafon_apagado = StandardMaterial3D.new()
	_plafon_apagado.albedo_color = Color(0.55, 0.53, 0.48)
	_plafon_apagado.roughness = 0.4


func prender_luces(_quien = null) -> void:
	_luces_hasta = _t + segundos_luz
	_poner_luces(true)


func _revisar_luces() -> void:
	if _luces_prendidas and _t > _luces_hasta:
		_poner_luces(false)


func _poner_luces(prendidas: bool) -> void:
	_luces_prendidas = prendidas
	for luz: Light3D in get_tree().get_nodes_in_group("luz_edificio"):
		luz.visible = prendidas
	for m in _plafones:
		m.material_override = null if prendidas else _plafon_apagado


# ----------------------------------------------------------
#  Sonido: adentro el viento se oye apagado; al salir, de golpe
# ----------------------------------------------------------
func _preparar_audio() -> void:
	_bus = AudioServer.get_bus_index("Exterior")
	if _bus == -1:
		AudioServer.add_bus()
		_bus = AudioServer.bus_count - 1
		AudioServer.set_bus_name(_bus, "Exterior")
		AudioServer.set_bus_send(_bus, "Master")
		AudioServer.add_bus_effect(_bus, AudioEffectLowPassFilter.new())
	_filtro = AudioServer.get_bus_effect(_bus, 0) as AudioEffectLowPassFilter
	viento.bus = "Exterior"
	viento.volume_db = -60.0
	viento.arrancar()
	create_tween().tween_property(viento, "volume_db", volumen_viento, 2.5)
	var camara: Camera3D = jugador.camera
	camara.doppler_tracking = Camera3D.DOPPLER_TRACKING_IDLE_STEP


func _sonido_adentro_afuera(delta: float) -> void:
	var adentro := 1.0 if CAJA_EDIFICIO.has_point(jugador.global_position) else 0.0
	if _puerta_abierta and adentro > 0.5 and jugador.global_position.z < 3.0:
		adentro = 0.6                                  # junto a la puerta abierta se oye más
	_adentro = move_toward(_adentro, adentro, delta * 3.0)
	if _filtro:
		_filtro.cutoff_hz = lerpf(18000.0, 450.0, _adentro)
	AudioServer.set_bus_volume_db(_bus, lerpf(0.0, -9.0, _adentro))


# ----------------------------------------------------------
#  Un auto que pasa a lo lejos (solo se ven las luces en la niebla)
# ----------------------------------------------------------
func _crear_auto() -> Node3D:
	var auto := Node3D.new()
	auto.name = "AutoLejano"
	auto.visible = false
	add_child(auto)
	for x in [-0.7, 0.7]:
		var faro := SpotLight3D.new()
		faro.light_color = Color(1.0, 0.93, 0.8)
		faro.light_energy = 6.0
		faro.spot_range = 30.0
		faro.spot_angle = 22.0
		faro.position = Vector3(x, 0.7, -2.0)
		faro.rotation_degrees = Vector3(-4, 0, 0)
		auto.add_child(faro)
	var cola := OmniLight3D.new()
	cola.light_color = Color(1.0, 0.1, 0.05)
	cola.light_energy = 0.6
	cola.omni_range = 3.0
	cola.position = Vector3(0, 0.8, 2.2)
	auto.add_child(cola)
	var sonido := AudioStreamPlayer3D.new()
	sonido.name = "Motor"
	sonido.stream = _sonido_auto()
	sonido.unit_size = 14.0
	sonido.max_distance = 160.0
	sonido.volume_db = -4.0
	sonido.bus = "Exterior"
	sonido.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_IDLE_STEP
	auto.add_child(sonido)
	return auto


func _revisar_auto() -> void:
	if _auto_paso:
		if _auto.visible:
			_auto.position += Vector3.FORWARD * 13.0 * get_process_delta_time()
			if _auto.position.z < -60.0:
				_auto.visible = false
		return
	# Cuando el jugador va por la mitad de la cuadra, cruza la calle de la T
	var p: Vector3 = jugador.global_position
	if p.z < 0.0 and p.x > 22.0:
		_auto_paso = true
		_auto.position = Vector3(82.0, 0.0, 62.0)
		_auto.visible = true
		(_auto.get_node("Motor") as AudioStreamPlayer3D).play()


# Motor grave y ruido de gomas sobre el asfalto (sin audio: se genera)
func _sonido_auto() -> AudioStreamWAV:
	var hz := 22050
	var segundos := 9.5
	var total := int(segundos * hz)
	var datos := PackedByteArray()
	datos.resize(total * 2)
	var azar := RandomNumberGenerator.new()
	azar.seed = 5
	var fase := 0.0
	var grave := 0.0
	var medio := 0.0
	for n in total:
		var t := float(n) / hz
		var envolvente := minf(smoothstep(0.0, 0.8, t), 1.0 - smoothstep(segundos - 0.8, segundos, t))
		var f := 46.0 + 3.0 * sin(TAU * 0.4 * t)
		fase += TAU * f / hz
		var motor := sin(fase) + 0.55 * sin(2.0 * fase) + 0.35 * sin(3.0 * fase + 0.5) + 0.2 * sin(4.0 * fase)
		var blanco := azar.randf_range(-1.0, 1.0)
		grave = lerpf(grave, blanco, 0.08)
		medio = lerpf(medio, blanco, 0.35)
		var gomas := medio - grave
		var muestra := (motor * 0.22 + gomas * 1.1 + grave * 0.6) * envolvente
		datos.encode_s16(n * 2, int(clampf(muestra * 0.5, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = hz
	wav.data = datos
	return wav


# ----------------------------------------------------------
#  Bajada al subte
# ----------------------------------------------------------
func _revisar_bajada() -> void:
	if _saliendo:
		return
	if CAJA_BAJADA.has_point(jugador.global_position):
		_saliendo = true
		create_tween().tween_property(viento, "volume_db", -60.0, 1.0)
		await jugador.fade_out(1.0)
		Cargador.cambiar_escena(ESCENA_SIGUIENTE)

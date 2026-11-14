class_name AmbienteEscuela
extends Node3D

# ============================================================
#  AMBIENTE DE INTERIOR — generado. Lo usan la escuela por dentro
#  (escena 6), la oficina del principio (escena 0) y la casa (escena 1).
#  "El viento entra por ventanas rotas. Maderas que crujen bajo los
#  pies. El eco amplifica cada paso. A veces, muy lejos, algo que
#  suena como pasos pero puede ser el edificio. Nunca se confirma."
#
#   - Viento: viento.gd, más bajo y opaco (se oye desde adentro).
#   - Crujidos: muestras sintetizadas al cargar (ruido por un
#     resonador que cambia de tono), en puntos al azar cerca del
#     jugador, cada 6 a 18 s.
#   - Pasos lejanos: muy de vez en cuando, tres o cuatro pasos
#     sordos lejos, que se cortan.
#  Todo va por un bus "Ambiente" con reverb de pasillo vacío, que es
#  lo que se baja en los silencios del guion (silenciar()).
# ============================================================

const MUESTRAS := 22050
const VIENTO := preload("res://scripts/audio/viento.gd")

var jugador: Node3D
## dB del viento de afuera (en la casa se oye menos que en la escuela)
var volumen_viento := -17.0
## pasos lejanos de vez en cuando (en la casa no: ahí el que llega es Lucas)
var pasos_lejanos := true

var _crujidos: Array[AudioStreamWAV] = []
var _paso: AudioStreamWAV
var _fuente: AudioStreamPlayer3D
var _viento: AudioStreamPlayer
var _proximo_crujido := 5.0
var _proximos_pasos := 40.0
var _pasos_que_faltan := 0
var _entre_pasos := 0.0
var _lugar_pasos := Vector3.ZERO
var _azar := RandomNumberGenerator.new()
var _tween: Tween
var _callado := false
var _golpe_fuerte: AudioStreamWAV


func _ready() -> void:
	_azar.randomize()
	_preparar_bus()
	# el bus es global: si otra escena lo dejó callado, arranca de nuevo con volumen
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Ambiente"), 0.0)
	_viento = AudioStreamPlayer.new()
	_viento.set_script(VIENTO)
	_viento.set("intensidad", 0.7)
	_viento.volume_db = volumen_viento
	_viento.bus = "Ambiente"
	add_child(_viento)
	_viento.call("arrancar")
	for i in 4:
		_crujidos.append(_crujido(0.35 + i * 0.12, 180.0 + i * 70.0, i))
	_paso = _golpe_sordo()
	_golpe_fuerte = _golpe_sordo(true)
	_fuente = AudioStreamPlayer3D.new()
	_fuente.bus = "Ambiente"
	_fuente.unit_size = 6.0
	_fuente.max_db = -4.0
	add_child(_fuente)


## Un golpe seco contra el piso de madera (la caída de Mateo). Fuera del bus del
## ambiente: suena aunque el ambiente esté callado.
func golpe(lugar: Vector3) -> void:
	var f := AudioStreamPlayer3D.new()
	f.stream = _golpe_fuerte
	f.volume_db = 2.0
	f.unit_size = 4.0
	add_child(f)
	f.global_position = lugar
	f.finished.connect(f.queue_free)
	f.play()


## Silencio total del ambiente por `segundos` (y vuelve de a poco).
## Si está callado (callar()), no hace nada: el silencio largo manda.
func silenciar(segundos: float, volver := 1.5) -> void:
	if _callado:
		return
	var bus := AudioServer.get_bus_index("Ambiente")
	if _tween:
		_tween.kill()
	AudioServer.set_bus_volume_db(bus, -80.0)
	_tween = create_tween()
	_tween.tween_interval(segundos)
	_tween.tween_method(func(v: float) -> void: AudioServer.set_bus_volume_db(bus, v), -40.0, 0.0, volver)


## Silencio hasta que se llame a volver().
func callar(segundos := 0.15) -> void:
	_callado = true
	var bus := AudioServer.get_bus_index("Ambiente")
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(func(v: float) -> void: AudioServer.set_bus_volume_db(bus, v), AudioServer.get_bus_volume_db(bus), -80.0, segundos)

func volver(segundos := 1.5) -> void:
	_callado = false
	var bus := AudioServer.get_bus_index("Ambiente")
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(func(v: float) -> void: AudioServer.set_bus_volume_db(bus, v), -40.0, 0.0, segundos)


func _process(delta: float) -> void:
	if jugador == null:
		return
	_proximo_crujido -= delta
	if _proximo_crujido <= 0.0:
		_proximo_crujido = _azar.randf_range(6.0, 18.0)
		var lugar := jugador.global_position + Vector3(_azar.randf_range(-7, 7), _azar.randf_range(-0.5, 2.5), _azar.randf_range(-7, 7))
		_sonar(_crujidos[_azar.randi() % _crujidos.size()], lugar, _azar.randf_range(-12.0, -4.0), _azar.randf_range(0.85, 1.15))
	# pasos lejanos: casi nunca, y nunca se confirman
	_proximos_pasos -= delta
	if pasos_lejanos and _proximos_pasos <= 0.0 and _pasos_que_faltan == 0:
		_proximos_pasos = _azar.randf_range(70.0, 140.0)
		_pasos_que_faltan = _azar.randi_range(3, 4)
		var a := _azar.randf() * TAU
		_lugar_pasos = jugador.global_position + Vector3(cos(a), 0.0, sin(a)) * 16.0
		_entre_pasos = 0.0
	if _pasos_que_faltan > 0:
		_entre_pasos -= delta
		if _entre_pasos <= 0.0:
			_entre_pasos = _azar.randf_range(0.55, 0.7)
			_pasos_que_faltan -= 1
			_sonar(_paso, _lugar_pasos, -14.0, _azar.randf_range(0.92, 1.0))


func _sonar(muestra: AudioStreamWAV, lugar: Vector3, db: float, tono: float) -> void:
	# una fuente por sonido, que se borra sola
	var f := AudioStreamPlayer3D.new()
	f.stream = muestra
	f.bus = "Ambiente"
	f.volume_db = db
	f.pitch_scale = tono
	f.unit_size = 5.0
	add_child(f)
	f.global_position = lugar
	f.finished.connect(f.queue_free)
	f.play()


func _preparar_bus() -> void:
	if AudioServer.get_bus_index("Ambiente") != -1:
		return
	AudioServer.add_bus()
	var bus := AudioServer.bus_count - 1
	AudioServer.set_bus_name(bus, "Ambiente")
	AudioServer.set_bus_send(bus, "Master")
	var reverb := AudioEffectReverb.new()     # pasillo vacío, con eco
	reverb.room_size = 0.8
	reverb.damping = 0.35
	reverb.wet = 0.35
	reverb.dry = 0.9
	reverb.predelay_msec = 40.0
	AudioServer.add_bus_effect(bus, reverb)


# Madera que cruje: ruido por un resonador estrecho cuyo tono sube y baja,
# con la amplitud a tirones (las fibras que ceden de a una).
func _crujido(duracion: float, tono: float, semilla: int) -> AudioStreamWAV:
	var azar := RandomNumberGenerator.new()
	azar.seed = 100 + semilla
	var n := int(duracion * MUESTRAS)
	var valores := PackedFloat32Array()
	valores.resize(n)
	var b1 := 0.0
	var b2 := 0.0
	var maximo := 0.0001
	for i in n:
		var u := float(i) / n
		var f := tono * (1.0 + 0.35 * sin(u * PI * 1.3 + semilla))
		var w := TAU * f / MUESTRAS
		var r := 0.996
		var y := azar.randf_range(-1.0, 1.0) * 0.05 + 2.0 * r * cos(w) * b1 - r * r * b2
		b2 = b1
		b1 = y
		# tirones: la fricción va y viene
		var tiron := pow(maxf(sin(u * TAU * (6.0 + semilla * 2.0) + azar.randf() * 0.4), 0.0), 3.0)
		var env := sin(u * PI) * (0.35 + 0.65 * tiron)
		valores[i] = y * env
		maximo = maxf(maximo, absf(valores[i]))
	return _a_wav(valores, maximo, 0.7)


# Un paso lejos: golpe grave y corto, sin ataque (se oye a través de paredes)
func _golpe_sordo(fuerte := false) -> AudioStreamWAV:
	var azar := RandomNumberGenerator.new()
	azar.seed = 5
	var n := int((0.6 if fuerte else 0.25) * MUESTRAS)
	var valores := PackedFloat32Array()
	valores.resize(n)
	var lp := 0.0
	var maximo := 0.0001
	for i in n:
		var t := float(i) / MUESTRAS
		var tono := sin(TAU * (55.0 if fuerte else 70.0) * t) * exp(-t * (9.0 if fuerte else 22.0))
		lp = lp * 0.9 + azar.randf_range(-1.0, 1.0) * 0.1
		# fuerte: cuerpo contra madera, con el crujido de las tablas
		var madera := azar.randf_range(-1.0, 1.0) * exp(-t * 45.0) * (0.9 if fuerte else 0.0)
		valores[i] = (tono * 0.8 + lp * 0.6 * exp(-t * 30.0) + madera) * minf(t / (0.002 if fuerte else 0.008), 1.0)
		maximo = maxf(maximo, absf(valores[i]))
	return _a_wav(valores, maximo, 0.8)


func _a_wav(valores: PackedFloat32Array, maximo: float, pico: float) -> AudioStreamWAV:
	var datos := PackedByteArray()
	datos.resize(valores.size() * 2)
	for i in valores.size():
		datos.encode_s16(i * 2, int(clampf(valores[i] / maximo * pico, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MUESTRAS
	wav.data = datos
	return wav

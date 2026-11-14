class_name PianoCarta
extends Node

# ============================================================
#  PIANO — la única música del juego (escena 7, la carta).
#  "Piano solo. Simple. No consuela. Acompaña. Como alguien
#  tocando solo en una habitación." (guion.md)
#
#  Hecho por nosotros: al cargar se sintetiza UNA nota de piano
#  (La 3, 220 Hz: parciales levemente desafinados entre sí, que se
#  apagan más rápido cuanto más agudos, golpe del martillo) y las
#  demás notas son esa misma muestra con otro tono. Va por un bus
#  propio ("Musica") con reverb de cuarto chico.
#
#  Uso (eventos "musica" de dialogos/guion.json):
#    entrar(volumen)   arranca la pieza, entrando suave
#    subir(volumen)    cambia el volumen de a poco
#    cortar()          se corta en seco (la muerte de Mateo)
#    apagar(segundos)  se va apagando
# ============================================================

const MUESTRAS := 22050
const NOTA_BASE := 57          # La 3 (MIDI)
const DURACION_NOTA := 5.0     # s de la muestra
const PULSO := 1.15            # s por tiempo: muy lento

# [compás, tiempo dentro del compás, nota MIDI, intensidad 0..1]
# La menor, casi sin melodía: un bajo y pocas notas arriba, con aire entre ellas.
const PARTITURA := [
	[0, 0.0, 45, 0.55], [0, 1.0, 64, 0.4], [0, 2.0, 72, 0.45], [0, 3.4, 71, 0.35],
	[1, 0.0, 41, 0.5], [1, 1.0, 69, 0.4], [1, 2.0, 72, 0.4], [1, 3.0, 69, 0.3],
	[2, 0.0, 48, 0.5], [2, 1.0, 67, 0.4], [2, 2.6, 64, 0.35],
	[3, 0.0, 40, 0.55], [3, 1.0, 68, 0.38], [3, 2.0, 71, 0.42],
	[4, 0.0, 45, 0.5], [4, 0.6, 72, 0.4], [4, 1.6, 71, 0.35], [4, 2.6, 69, 0.4],
	[5, 0.0, 50, 0.5], [5, 1.0, 65, 0.35], [5, 2.0, 69, 0.38], [5, 3.0, 74, 0.42],
	[6, 0.0, 52, 0.5], [6, 1.0, 72, 0.4], [6, 2.2, 71, 0.35],
	[7, 0.0, 45, 0.5], [7, 0.05, 52, 0.35], [7, 1.2, 69, 0.4],
	# segunda vuelta, todavía más despojada
	[9, 0.0, 45, 0.45], [9, 1.5, 64, 0.32], [9, 3.0, 69, 0.3],
	[10, 0.0, 41, 0.45], [10, 1.5, 65, 0.3], [10, 3.0, 72, 0.32],
	[11, 0.0, 48, 0.45], [11, 2.0, 67, 0.3],
	[12, 0.0, 40, 0.5], [12, 1.0, 64, 0.3], [12, 2.5, 68, 0.32],
	[13, 0.0, 45, 0.45], [13, 2.0, 69, 0.28],
]
const COMPASES := 16           # la vuelta entera, con silencio al final

var _muestra: AudioStreamWAV
var _voces: Array[AudioStreamPlayer] = []
var _siguiente_voz := 0
var _sonando := false
var _t := 0.0
var _indice := 0
var _volumen := 0.0            # lineal, 0..1
var _tween: Tween


func _ready() -> void:
	_preparar_bus()
	_muestra = _sintetizar()
	for i in 10:
		var v := AudioStreamPlayer.new()
		v.stream = _muestra
		v.bus = "Musica"
		add_child(v)
		_voces.append(v)


func entrar(volumen := 0.3, segundos := 4.0) -> void:
	if not _sonando:
		_sonando = true
		_t = 0.0
		_indice = 0
		_poner_volumen(0.0)
	_ir_a_volumen(volumen, segundos)


func subir(volumen: float, segundos := 3.0) -> void:
	if _sonando:
		_ir_a_volumen(volumen, segundos)


func cortar() -> void:
	_sonando = false
	if _tween:
		_tween.kill()
	for v in _voces:
		v.stop()


func apagar(segundos := 4.0) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_poner_volumen, _volumen, 0.0, segundos)
	_tween.tween_callback(cortar)


func _process(delta: float) -> void:
	if not _sonando:
		return
	_t += delta
	var largo := COMPASES * 4 * PULSO
	while true:
		var nota: Array = PARTITURA[_indice]
		var cuando: float = (nota[0] * 4.0 + nota[1]) * PULSO
		if cuando > _t:
			break
		_tocar(nota[2], nota[3])
		_indice += 1
		if _indice >= PARTITURA.size():
			_indice = 0
			_t -= largo
			break


func _tocar(midi: int, intensidad: float) -> void:
	var v := _voces[_siguiente_voz]
	_siguiente_voz = (_siguiente_voz + 1) % _voces.size()
	v.pitch_scale = pow(2.0, (midi - NOTA_BASE) / 12.0)
	# lo humano: ni el tiempo ni la fuerza son exactos
	v.volume_db = linear_to_db(intensidad * randf_range(0.9, 1.05))
	v.play()


func _ir_a_volumen(volumen: float, segundos: float) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_poner_volumen, _volumen, volumen, maxf(segundos, 0.01))


func _poner_volumen(v: float) -> void:
	_volumen = v
	var bus := AudioServer.get_bus_index("Musica")
	if bus != -1:
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(v, 0.0001)))


func _preparar_bus() -> void:
	if AudioServer.get_bus_index("Musica") != -1:
		return
	AudioServer.add_bus()
	var bus := AudioServer.bus_count - 1
	AudioServer.set_bus_name(bus, "Musica")
	AudioServer.set_bus_send(bus, "Master")
	var reverb := AudioEffectReverb.new()
	reverb.room_size = 0.45
	reverb.damping = 0.6
	reverb.wet = 0.28
	reverb.dry = 0.85
	reverb.spread = 0.8
	AudioServer.add_bus_effect(bus, reverb)
	AudioServer.set_bus_volume_db(bus, -80.0)


# Una nota de piano: suma de parciales con algo de inarmonicidad (las cuerdas
# reales no son perfectas), cada uno con su caída, más el golpe del martillo.
func _sintetizar() -> AudioStreamWAV:
	var f0 := 440.0 * pow(2.0, (NOTA_BASE - 69) / 12.0)
	var n := int(DURACION_NOTA * MUESTRAS)
	var datos := PackedByteArray()
	datos.resize(n * 2)
	var b := 0.00035                            # inarmonicidad
	var parciales := []
	for k in range(1, 11):
		var f := f0 * k * sqrt(1.0 + b * k * k)
		var amplitud := 1.0 / pow(k, 1.1) * (1.0 if k != 7 else 0.3)   # el martillo pega cerca de 1/7
		var caida := 0.55 + 0.35 * k             # los agudos se apagan antes
		parciales.append([TAU * f / MUESTRAS, amplitud, caida, randf() * TAU])
	var azar := RandomNumberGenerator.new()
	azar.seed = 7
	var ruido := 0.0
	var maximo := 0.0
	var valores := PackedFloat32Array()
	valores.resize(n)
	for i in n:
		var t := float(i) / MUESTRAS
		var s := 0.0
		for p in parciales:
			# dos etapas: una caída rápida al principio y después una larga (como el piano)
			var env: float = 0.65 * exp(-t * p[2]) + 0.35 * exp(-t * p[2] * 0.18)
			s += sin(p[0] * i + p[3]) * p[1] * env
		var ataque := minf(t / 0.004, 1.0)
		# golpe del martillo: un poco de ruido filtrado los primeros milisegundos
		ruido = ruido * 0.82 + azar.randf_range(-1.0, 1.0) * 0.18
		s = s * ataque + ruido * 0.25 * exp(-t * 60.0)
		# el final se apaga del todo
		s *= clampf((DURACION_NOTA - t) / 0.4, 0.0, 1.0)
		valores[i] = s
		maximo = maxf(maximo, absf(s))
	for i in n:
		var muestra := int(clampf(valores[i] / maximo * 0.8, -1.0, 1.0) * 32767.0)
		datos.encode_s16(i * 2, muestra)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MUESTRAS
	wav.stereo = false
	wav.data = datos
	return wav

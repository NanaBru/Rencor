extends AudioStreamPlayer

# ============================================================
#  AMBIENTE DEL TREN — sonidos generados en tiempo real
#
#  Va encima del traqueteo grabado (tren 27s.mp3) y le suma lo
#  que una sola grabación en loop no puede seguir:
#   - el rumor grave del túnel, que sube con la velocidad;
#   - los golpes de las ruedas en las juntas del riel (ta-tum,
#     ta-tum), cada 15 m: se espacian al frenar y se cortan al parar;
#   - de vez en cuando, un chirrido metálico de rueda;
#   - el zumbido de los tubos fluorescentes del vagón;
#   - frenar(segundos): el chillido del freno al final y el
#     escape de aire al parar;
#   - puertas(): el aire comprimido y el golpe de las hojas.
#
#  `velocidad` va de 0 (parado) a 1 (en marcha); la pone tren.gd.
# ============================================================

const FRECUENCIA := 22050.0
const LARGO_RIEL := 15.0        # metros entre juntas
const ENTRE_EJES := 2.2         # metros entre los dos ejes de un bogie
const VELOCIDAD_MAXIMA := 16.0  # m/s a velocidad = 1

@export var volumen := -4.0

var velocidad := 1.0

var _reproduccion: AudioStreamGeneratorPlayback
var _azar := RandomNumberGenerator.new()
var _recorrido := 0.0
var _golpes: Array = []          # [segundos que faltan, fuerza]
var _sonando: Array = []         # [tiempo, fuerza, tipo]
var _proximo_chirrido := 12.0
var _t := 0.0
var _vel_suave := 1.0
# filtros
var _rumor_lp := 0.0
var _rumor_lp2 := 0.0
var _chirrido := 0.0             # tiempo restante del chirrido de rueda
var _chirrido_dur := 1.0
var _chirrido_f := 2900.0
var _freno := 0.0                # tiempo restante del chillido del freno
var _freno_dur := 1.0
var _aire := 0.0                 # tiempo restante del escape de aire
var _aire_dur := 1.0
var _aire_lp := 0.0
var _aire_bp := 0.0
var _fase_a := 0.0
var _fase_b := 0.0
var _fase_hum := 0.0


func _ready() -> void:
	var generador := AudioStreamGenerator.new()
	generador.mix_rate = FRECUENCIA
	generador.buffer_length = 0.2
	stream = generador
	volume_db = volumen
	_azar.randomize()
	play()
	_reproduccion = get_stream_playback()


func frenar(segundos: float) -> void:
	# el chillido arranca en el último tercio del frenado
	get_tree().create_timer(segundos * 0.55, false).timeout.connect(func():
		_freno_dur = segundos * 0.5
		_freno = _freno_dur)
	get_tree().create_timer(segundos + 0.15, false).timeout.connect(func():
		_aire_dur = 1.3
		_aire = _aire_dur
		_golpe_seco(0.9))


func puertas() -> void:
	_aire_dur = 0.9
	_aire = _aire_dur
	get_tree().create_timer(1.5, false).timeout.connect(func(): _golpe_seco(0.7))


func _golpe_seco(fuerza: float) -> void:
	_sonando.append([0.0, fuerza, 1])


func _process(delta: float) -> void:
	if _reproduccion == null:
		return
	_vel_suave = lerpf(_vel_suave, velocidad, 1.0 - exp(-3.0 * delta))
	var metros := _vel_suave * VELOCIDAD_MAXIMA * delta
	var antes := _recorrido
	_recorrido += metros
	# una junta cada LARGO_RIEL: la pisan los dos ejes del bogie delantero y del trasero
	if _vel_suave > 0.02 and floor(_recorrido / LARGO_RIEL) > floor(antes / LARGO_RIEL):
		var v := maxf(_vel_suave * VELOCIDAD_MAXIMA, 0.5)
		var fuerza := clampf(_vel_suave * 1.2, 0.15, 1.0)
		for separacion in [0.0, ENTRE_EJES, 14.0, 14.0 + ENTRE_EJES]:
			_golpes.append([separacion / v, fuerza * _azar.randf_range(0.8, 1.1)])
	for g in _golpes:
		g[0] -= delta
	for i in range(_golpes.size() - 1, -1, -1):
		if _golpes[i][0] <= 0.0:
			_sonando.append([0.0, _golpes[i][1], 0])
			_golpes.remove_at(i)
	# chirrido de rueda de vez en cuando (solo en marcha)
	_proximo_chirrido -= delta
	if _proximo_chirrido <= 0.0:
		_proximo_chirrido = _azar.randf_range(14.0, 35.0)
		if _vel_suave > 0.6:
			_chirrido_dur = _azar.randf_range(0.8, 1.8)
			_chirrido = _chirrido_dur
			_chirrido_f = _azar.randf_range(2500.0, 3400.0)

	var paso := 1.0 / FRECUENCIA
	for i in _reproduccion.get_frames_available():
		_t += paso
		var m := _muestra(paso)
		_reproduccion.push_frame(Vector2(m, m))


func _muestra(paso: float) -> float:
	var ruido := _azar.randf_range(-1.0, 1.0)
	var v := _vel_suave
	# rumor del túnel: ruido muy grave (dos pasa-bajos)
	_rumor_lp += (ruido - _rumor_lp) * lerpf(0.004, 0.02, v)
	_rumor_lp2 += (_rumor_lp - _rumor_lp2) * 0.05
	var s := _rumor_lp2 * 6.0 * v

	# golpes de rueda (tipo 0) y golpes secos de puertas/frenos (tipo 1)
	for i in range(_sonando.size() - 1, -1, -1):
		var g: Array = _sonando[i]
		var t: float = g[0]
		var fuerza: float = g[1]
		var golpe := 0.0
		if g[2] == 0:
			golpe = (ruido * exp(-t * 400.0) * 0.6 + sin(TAU * 170.0 * t) * exp(-t * 45.0)
				+ sin(TAU * 820.0 * t) * exp(-t * 90.0) * 0.4) * fuerza * 0.32
		else:
			golpe = (sin(TAU * 68.0 * t) * exp(-t * 14.0) + ruido * exp(-t * 60.0) * 0.4) * fuerza * 0.5
		s += golpe
		g[0] = t + paso
		if t > 0.5:
			_sonando.remove_at(i)

	# chirrido metálico de rueda
	if _chirrido > 0.0:
		_chirrido -= paso
		var e := sin(PI * (1.0 - _chirrido / _chirrido_dur))
		_fase_a += (_chirrido_f + 40.0 * sin(_t * 23.0)) * paso
		s += sin(TAU * _fase_a) * e * e * 0.035

	# chillido del freno (baja de tono mientras para)
	if _freno > 0.0:
		_freno -= paso
		var k := 1.0 - _freno / _freno_dur
		var e := smoothstep(0.0, 0.15, k) * (1.0 - smoothstep(0.85, 1.0, k))
		_fase_b += (lerpf(3300.0, 2500.0, k) + 60.0 * sin(_t * 31.0)) * paso
		s += (sin(TAU * _fase_b) + 0.3 * sin(TAU * _fase_b * 2.01)) * e * 0.05

	# aire comprimido (puertas, frenos al parar): ruido agudo que se apaga
	if _aire > 0.0:
		_aire -= paso
		var k := 1.0 - _aire / _aire_dur
		var f := 2.0 * sin(PI * 3800.0 / FRECUENCIA)
		_aire_lp += f * _aire_bp
		var hp := ruido - _aire_lp - 0.7 * _aire_bp
		_aire_bp += f * hp
		s += _aire_bp * (1.0 - k) * (1.0 - k) * 0.22

	# zumbido de los tubos del vagón (100 Hz y armónicos, muy bajo)
	_fase_hum += 100.0 * paso
	s += (sin(TAU * _fase_hum) * 0.6 + sin(TAU * _fase_hum * 2.0) * 0.3 + sin(TAU * _fase_hum * 3.0) * 0.15) * 0.008

	return clampf(s, -1.0, 1.0)

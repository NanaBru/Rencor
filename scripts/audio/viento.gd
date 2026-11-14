extends AudioStreamPlayer

# ============================================================
#  VIENTO — ambiente generado en tiempo real (no hace falta un audio).
#  Viento de noche afuera de un edificio: un rumor grave con ráfagas
#  lentas y un silbido suave que sube cuando sopla más fuerte.
#  Cada canal tiene su propio ruido, así se siente abierto (estéreo).
#  Se usa en el menú principal. Se puede reusar en cualquier escena:
#  es un AudioStreamPlayer con este script (volume_db para el volumen).
# ============================================================

const MUESTRAS_POR_SEGUNDO := 22050.0

@export var intensidad := 1.0      # 0 = calma, 1 = viento normal, 2 = fuerte

var _playback: AudioStreamGeneratorPlayback
var _t := 0.0
var _azar := RandomNumberGenerator.new()
# estado de los filtros, uno por canal
var _grave := [0.0, 0.0]
var _media := [0.0, 0.0]
var _b1 := [0.0, 0.0]          # resonador del silbido
var _b2 := [0.0, 0.0]


func _ready() -> void:
	var generador := AudioStreamGenerator.new()
	generador.mix_rate = MUESTRAS_POR_SEGUNDO
	generador.buffer_length = 0.4
	stream = generador
	_azar.seed = 11
	if autoplay or playing:
		_arrancar()


func arrancar() -> void:
	play()
	_arrancar()


func _arrancar() -> void:
	_playback = get_stream_playback() as AudioStreamGeneratorPlayback
	_llenar()


func _process(_delta: float) -> void:
	if playing and _playback:
		_llenar()


func _llenar() -> void:
	var cuantas := _playback.get_frames_available()
	if cuantas <= 0:
		return
	var buffer := PackedVector2Array()
	buffer.resize(cuantas)
	var paso := 1.0 / MUESTRAS_POR_SEGUNDO
	for i in cuantas:
		_t += paso
		# Ráfagas: senos lentos que no coinciden nunca
		var rafaga := 0.55 + 0.25 * sin(TAU * 0.067 * _t) + 0.14 * sin(TAU * 0.021 * _t + 1.3) \
			+ 0.08 * sin(TAU * 0.19 * _t + 0.4)
		rafaga = maxf(rafaga, 0.08) * intensidad
		# El silbido cambia de tono con la ráfaga
		var f := 360.0 + 260.0 * clampf(rafaga, 0.0, 1.4)
		var w := TAU * f / MUESTRAS_POR_SEGUNDO
		var r := 0.995
		var a1 := 2.0 * r * cos(w)
		var a2 := -r * r
		var canales := Vector2.ZERO
		for c in 2:
			var blanco := _azar.randf_range(-1.0, 1.0)
			_grave[c] = _grave[c] * 0.996 + blanco * 0.045       # ruido grave (rumor)
			_media[c] = _media[c] * 0.9995 + _grave[c] * 0.0005  # le saca la parte casi continua
			var rumor: float = _grave[c] - _media[c]
			var silbido: float = blanco * 0.012 + a1 * _b1[c] + a2 * _b2[c]
			_b2[c] = _b1[c]
			_b1[c] = silbido
			var muestra: float = (rumor * 0.9 + silbido * 0.05 * rafaga) * rafaga
			canales[c] = clampf(muestra * 0.6, -1.0, 1.0)
		buffer[i] = canales
	_playback.push_buffer(buffer)

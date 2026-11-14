extends AudioStreamPlayer

# ============================================================
#  RESPIRACIÓN — generada en tiempo real (no hay grabación)
#
#  Ruido filtrado con la forma de una inhalación (más aguda, por
#  la nariz y la boca) y una exhalación (más grave y larga, con
#  algo de voz cuando está muy agitada). `agitacion` va de 0
#  (tranquila) a 1 (pánico: rápida, entrecortada, con aire
#  temblando). Cambia suave si se le cambia el valor.
#
#    var r := Respiracion.new(); add_child(r); r.empezar(0.7)
# ============================================================

class_name Respiracion

@export var agitacion := 0.6
@export var volumen := -8.0

const FRECUENCIA := 22050.0

var _reproduccion: AudioStreamGeneratorPlayback
var _azar := RandomNumberGenerator.new()
var _agitacion := 0.6
var _fase := 0.0            # 0..1 del ciclo; < _parte_inhala inhala, después exhala, después pausa
var _ciclo := 2.0           # segundos del ciclo actual
var _inhala := 0.35         # fracción del ciclo que inhala
var _exhala := 0.45
var _fuerza := 1.0          # cada respiración es un poco distinta
# filtros (dos pasa-banda de estado variable)
var _lp1 := 0.0
var _bp1 := 0.0
var _lp2 := 0.0
var _bp2 := 0.0
var _voz := 0.0
var _activo := false
var _ganancia := 0.0


func _ready() -> void:
	var generador := AudioStreamGenerator.new()
	generador.mix_rate = FRECUENCIA
	generador.buffer_length = 0.25
	stream = generador
	volume_db = volumen
	_azar.randomize()
	_nuevo_ciclo()


func empezar(nivel := -1.0) -> void:
	if nivel >= 0.0:
		agitacion = nivel
		_agitacion = nivel
	_activo = true
	if not playing:
		play()
		_reproduccion = get_stream_playback()


func parar() -> void:
	_activo = false


func _nuevo_ciclo() -> void:
	var a := _agitacion
	# tranquila: ~14 por minuto; en pánico: ~40, irregular
	_ciclo = lerpf(4.2, 1.45, a) * _azar.randf_range(0.85, 1.18)
	_inhala = lerpf(0.36, 0.4, a) * _azar.randf_range(0.9, 1.1)
	_exhala = lerpf(0.5, 0.5, a) * _azar.randf_range(0.9, 1.1)
	_fuerza = _azar.randf_range(0.75, 1.0)
	_fase = 0.0


func _process(delta: float) -> void:
	if _reproduccion == null:
		return
	_agitacion = move_toward(_agitacion, agitacion, delta * 0.15)
	var pedidos := _reproduccion.get_frames_available()
	var paso := 1.0 / FRECUENCIA
	for i in pedidos:
		_ganancia = move_toward(_ganancia, 1.0 if _activo else 0.0, paso * 0.6)
		_fase += paso / _ciclo
		if _fase >= 1.0:
			_nuevo_ciclo()
		var muestra := _muestra() * _ganancia
		_reproduccion.push_frame(Vector2(muestra, muestra))
	if not _activo and _ganancia <= 0.0:
		stop()
		_reproduccion = null


func _muestra() -> float:
	var a := _agitacion
	var envolvente := 0.0
	var centro := 900.0
	var ancho := 0.9
	var voz := 0.0
	if _fase < _inhala:
		var t := _fase / _inhala
		envolvente = pow(sin(PI * t), 1.4) * 0.8
		centro = lerpf(1500.0, 2100.0, a) + 300.0 * t
		ancho = 1.1
	elif _fase < _inhala + _exhala:
		var t := (_fase - _inhala) / _exhala
		envolvente = sin(PI * pow(t, 0.7)) * (1.0 - 0.3 * t)
		centro = lerpf(700.0, 1050.0, a) - 200.0 * t
		ancho = 0.8
		voz = smoothstep(0.55, 1.0, a) * 0.18 * sin(PI * t)
	# aire temblando cuando está muy agitada
	envolvente *= 1.0 + 0.25 * a * sin(_fase * _ciclo * TAU * 9.0)
	envolvente *= _fuerza * lerpf(0.55, 1.0, a)

	var ruido := _azar.randf_range(-1.0, 1.0)
	# filtro de estado variable: pasa-banda alrededor de `centro`
	var f := 2.0 * sin(PI * centro / FRECUENCIA)
	_lp1 += f * _bp1
	var hp1 := ruido - _lp1 - ancho * _bp1
	_bp1 += f * hp1
	var f2 := 2.0 * sin(PI * centro * 1.9 / FRECUENCIA)
	_lp2 += f2 * _bp2
	var hp2 := ruido - _lp2 - ancho * _bp2
	_bp2 += f2 * hp2
	var aire := _bp1 * 0.7 + _bp2 * 0.3
	# un poco de voz ronca en la exhalación (un quejido apenas)
	_voz += 115.0 / FRECUENCIA
	var tono := (fposmod(_voz, 1.0) * 2.0 - 1.0) * voz * (0.6 + 0.4 * ruido)
	return clampf((aire * 0.55 + tono * 0.25) * envolvente, -1.0, 1.0)

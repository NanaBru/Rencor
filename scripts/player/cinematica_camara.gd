class_name CinematicaCamara
extends Node

# ============================================================
#  CINEMÁTICA DE CÁMARA — RENCOR
#  Lleva la cámara del jugador por una lista de tomas (dónde está y
#  qué mira) con curvas suaves y sin física. Se usa para escenas como
#  el despertar (scripts/levels/casa.gd).
#
#  La cámara nunca queda quieta como en un trípode: respira y tiene un
#  vaivén mínimo, que se apaga en el último medio segundo para que el
#  jugador tome el control sin saltos.
#
#      var cine := CinematicaCamara.new()
#      add_child(cine)
#      await cine.reproducir(camara, tomas, ojos, efectos)
#
#  tomas: Array de Dictionary, ordenadas por tiempo:
#      t        segundos desde el inicio
#      pos      dónde está la cámara (mundo)
#      mira     punto que mira (mundo)
#      arriba   hacia dónde queda la coronilla (por defecto Vector3.UP;
#               acostado boca arriba, hacia la cabecera)
#      parada   true (por defecto): la cámara frena en esta toma.
#               false: pasa por la toma sin frenar.
#      respira  metros que sube y baja al respirar (por defecto 0.004)
#  ojos: Array de {t, apertura, desenfoque} para los párpados de
#      efectos_camara.gd (opcional).
# ============================================================

signal terminada

const RESPIRACION_SEGUNDOS := 4.2   # una respiración tranquila

var duracion := 0.0

var _camara: Camera3D
var _efectos
var _tomas: Array = []
var _ojos: Array = []
var _rotaciones: Array[Quaternion] = []
var _t := 0.0
var _activa := false


func reproducir(camara: Camera3D, tomas: Array, ojos: Array = [], efectos = null) -> void:
	_camara = camara
	_efectos = efectos
	_tomas = tomas
	_ojos = ojos
	_rotaciones.clear()
	for toma in tomas:
		var arriba: Vector3 = toma.get("arriba", Vector3.UP)
		var q := Basis.looking_at(toma.mira - toma.pos, arriba).get_rotation_quaternion()
		# Siempre por el camino corto
		if not _rotaciones.is_empty() and _rotaciones[-1].dot(q) < 0.0:
			q = -q
		_rotaciones.append(q)
	duracion = tomas[-1].t
	_t = 0.0
	_activa = true
	_aplicar()
	await terminada


## Corta la cinemática donde está.
func detener() -> void:
	if _activa:
		_activa = false
		terminada.emit()


func _process(delta: float) -> void:
	if not _activa:
		return
	_t = minf(_t + delta, duracion)
	_aplicar()
	if _t >= duracion:
		_activa = false
		terminada.emit()


func _aplicar() -> void:
	var n := _tomas.size()
	var i := 0
	while i < n - 2 and _t > _tomas[i + 1].t:
		i += 1
	var j := mini(i + 1, n - 1)
	var antes := maxi(i - 1, 0)
	var despues := mini(i + 2, n - 1)
	var a: Dictionary = _tomas[i]
	var b: Dictionary = _tomas[j]
	var largo := maxf(b.t - a.t, 0.0001)
	var u := clampf((_t - a.t) / largo, 0.0, 1.0)
	u = _curva(u, a.get("parada", true), b.get("parada", true))

	# Curvas que pasan por todas las tomas (Catmull-Rom con los tiempos reales)
	var t_antes: float = _tomas[antes].t - a.t
	var t_despues: float = _tomas[despues].t - a.t
	var pos: Vector3 = a.pos.cubic_interpolate_in_time(b.pos, _tomas[antes].pos, _tomas[despues].pos,
		u, largo, t_antes, t_despues)
	var q := _rotaciones[i].spherical_cubic_interpolate_in_time(_rotaciones[j], _rotaciones[antes],
		_rotaciones[despues], u, largo, t_antes, t_despues)

	# Respiración y vaivén: se apagan al final para entregar la cámara justa
	var vivo := clampf((duracion - _t) / 0.6, 0.0, 1.0)
	var respira: float = lerpf(a.get("respira", 0.004), b.get("respira", 0.004), u) * vivo
	var fase := _t * TAU / RESPIRACION_SEGUNDOS
	pos += Vector3.UP * sin(fase) * respira
	var vaiven := Vector3(
		sin(_t * 0.53 + 0.3) * 0.25 + sin(_t * 1.37) * 0.1 - sin(fase) * respira * 60.0,
		sin(_t * 0.41 + 1.1) * 0.3 + sin(_t * 1.13 + 0.4) * 0.1,
		sin(_t * 0.37 + 2.0) * 0.2) * vivo
	var base := Basis(q) * Basis.from_euler(vaiven * deg_to_rad(1.0))
	_camara.global_transform = Transform3D(base, pos)

	if _efectos and not _ojos.is_empty():
		var k := 0
		while k < _ojos.size() - 2 and _t > _ojos[k + 1].t:
			k += 1
		var oa: Dictionary = _ojos[k]
		var ob: Dictionary = _ojos[mini(k + 1, _ojos.size() - 1)]
		var w := smoothstep(oa.t, ob.t, _t) if ob.t > oa.t else 1.0
		_efectos.apertura_ojos = lerpf(oa.apertura, ob.apertura, w)
		_efectos.desenfoque = lerpf(oa.get("desenfoque", 0.0), ob.get("desenfoque", 0.0), w)


# Cómo se reparte el movimiento en un tramo: frena en las tomas con parada
# y pasa de largo en las que no (la velocidad empalma con el tramo siguiente).
func _curva(u: float, parada_a: bool, parada_b: bool) -> float:
	if parada_a and parada_b:
		return u * u * (3.0 - 2.0 * u)
	if parada_a:
		return u * u * (2.0 - u)
	if parada_b:
		return u * (1.0 + u - u * u)
	return u

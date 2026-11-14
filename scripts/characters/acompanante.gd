extends Node

# ============================================================
#  ACOMPAÑANTE — Lucas caminando con el jugador por un recorrido
#
#  La versión reutilizable de lo que hace calle.gd: toma el modelo
#  de Lucas (lucas.glb), lo mete en un CuerpoProcedural (captura de
#  movimiento, pasitos al girar, pies en el piso) y lo lleva por una
#  lista de puntos, un paso adelante del jugador y a su propio ritmo:
#   - si el jugador se queda, sigue unos metros, frena y lo espera
#     mirándolo; si el jugador lo alcanza, apura el paso;
#   - en los puntos con `espera` se para hasta que se cumpla:
#       "jugador"        → el jugador está a menos de `distancia` m
#       "dialogo:<id>"   → esa conversación ya se vio y terminó
#       "orden"          → hasta que la escena llame a seguir()
#   - `mira` (Vector3): adónde mira mientras espera en ese punto.
#   - Al llegar a un punto emite `llego(indice)`.
#
#  Uso:
#    var a := Acompanante.new()
#    add_child(a)
#    a.preparar(lucas, jugador, puntos, datos)   # puntos: Array[Vector3]
# ============================================================

signal llego(indice: int)

const NPC_CAMINANTE := preload("res://scripts/characters/npc_caminante.gd")
const LOCOMOCION := preload("res://models/animaciones/locomocion_lucas.res")

const PASO := 1.3                 # m/s: su ritmo
const PASO_APURADO := 2.2
const PASO_CORRIENDO := 3.4
const ADELANTE := 1.8
const ESPERA_DESDE := 4.5
const SIGUE_DESDE := 2.8
const DEMASIADO_ATRAS := 7.0
const ACELERACION := 1.6

var lucas: Node3D                 # el modelo (lo que se registra en Dialogos)
var raiz: Node3D                  # lo que se mueve
var jugador: Node3D
var activo := true
var guiar := true                 # false: no espera ni se adapta al jugador (por ejemplo, cuando se va solo)

var _puntos: Array[Vector3] = []
var _largos: Array[float] = []
var _datos: Array = []
var _cumplidas := {}
var _avisadas := {}
var _s := 0.0
var _vel := 0.0
var _s_jugador_antes := 0.0
var _v_jugador := 0.0
var _esperando := false
var _quieto := 0.0
var _ordenes := {}
var _pausa := 0.0                 # segundos que se queda quieto al llegar a una parada ("pausa")


func preparar(modelo: Node3D, el_jugador: Node3D, puntos: Array, datos: Array = [], locomocion: AnimationLibrary = null) -> void:
	if locomocion == null:
		locomocion = LOCOMOCION   # Lucas; Valeria pasa la suya
	lucas = modelo
	jugador = el_jugador
	raiz = Node3D.new()
	raiz.set_script(NPC_CAMINANTE)
	raiz.name = "LucasCaminando"
	var cuerpo := CuerpoProcedural.new()
	cuerpo.name = "Cuerpo"
	cuerpo.animaciones = locomocion
	cuerpo.primera_persona = false
	cuerpo.con_linterna = false
	cuerpo.usar_animacion_externa = true
	var escala := modelo.scale.x
	var padre := modelo.get_parent()
	if padre:
		padre.remove_child(modelo)
	cuerpo.add_child(modelo)
	modelo.transform = Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * escala), Vector3.ZERO)
	# parado usa el AnimationPlayer del modelo: el reposo y los gestos de los diálogos
	Gestos.preparar(modelo, locomocion)
	var pasos := Pasos.new()
	pasos.volumen = -13.0
	cuerpo.add_child(pasos)
	pasos.escuchar(cuerpo)
	raiz.add_child(cuerpo)
	get_parent().add_child(raiz)
	cambiar_recorrido(puntos, datos)
	raiz.global_position = _puntos[0]
	var hacia := _puntos[1] - _puntos[0]
	raiz.rotation.y = atan2(-hacia.x, -hacia.z)


## Cambia el recorrido: arranca desde donde está Lucas ahora.
func cambiar_recorrido(puntos: Array, datos: Array = []) -> void:
	_puntos.clear()
	_largos.clear()
	_datos.clear()
	_cumplidas.clear()
	_avisadas.clear()
	var total := 0.0
	for i in puntos.size():
		var p: Vector3 = puntos[i]
		if not _puntos.is_empty():
			total += _puntos[-1].distance_to(p)
		_puntos.append(p)
		_largos.append(total)
		_datos.append(datos[i] if i < datos.size() else {})
	_s = 0.0


## Libera una parada con espera = "orden".
func seguir() -> void:
	var parada := _proxima_parada()
	if parada >= 0:
		_cumplidas[parada] = true


func _process(delta: float) -> void:
	if not activo or raiz == null or _puntos.size() < 2:
		return
	var pos_jugador: Vector3 = jugador.global_position - Vector3.UP * jugador.global_basis.get_scale().y
	var s_jugador := _s_de(pos_jugador)
	var parada := _proxima_parada()
	var tope: float = _largos[-1] if parada < 0 else _largos[parada]

	if parada >= 0 and _s >= tope - 0.05:
		var d: Dictionary = _datos[parada]
		if not _avisadas.has(parada):
			_avisadas[parada] = true
			_pausa = float(d.get("pausa", 0.0))
			llego.emit(parada)
		var espera: String = d.get("espera", "")
		var sigue := true
		if espera == "jugador":
			sigue = pos_jugador.distance_to(_puntos[parada]) < float(d.get("distancia", 3.0))
		elif espera.begins_with("dialogo:"):
			var id := espera.get_slice(":", 1)
			sigue = Dialogos.ya_vista(id) and not Dialogos.esta_activa()
		elif espera == "orden":
			sigue = false
		if sigue:
			_cumplidas[parada] = true

	var v_jugador := clampf((s_jugador - _s_jugador_antes) / maxf(delta, 0.001), 0.0, 5.0)
	_s_jugador_antes = s_jugador
	_v_jugador = lerpf(_v_jugador, v_jugador, 1.0 - exp(-4.0 * delta))
	var ventaja := _s - s_jugador
	if guiar:
		if _esperando:
			if ventaja < SIGUE_DESDE or (_v_jugador > 0.6 and ventaja < ESPERA_DESDE - 0.5):
				_esperando = false
		elif ventaja > ESPERA_DESDE and _v_jugador < 0.4:
			_esperando = true
		if ventaja > DEMASIADO_ATRAS:
			_esperando = true
	else:
		_esperando = false

	var deseada := 0.0
	if _pausa > 0.0:
		_pausa -= delta
	elif not _esperando:
		deseada = PASO
		if guiar:
			if ventaja < -2.0:
				deseada = PASO_CORRIENDO
			elif ventaja < ADELANTE:
				deseada = lerpf(PASO, PASO_APURADO, clampf((ADELANTE - ventaja) / 1.5, 0.0, 1.0))
				deseada = maxf(deseada, minf(_v_jugador, PASO_APURADO))
			elif ventaja > ADELANTE + 1.2 and _v_jugador > 0.4:
				deseada = 1.1
	deseada = minf(deseada, sqrt(2.0 * ACELERACION * maxf(tope - _s, 0.0)))
	_vel = move_toward(_vel, deseada, delta * ACELERACION * (1.6 if deseada > _vel else 1.0))
	_s = clampf(_s + _vel * delta, _s, maxf(tope, _s))
	var posicion := _punto_en(_s)

	var mira := Vector3.ZERO
	var rapidez := 5.0
	if _vel > 0.15:
		_quieto = 0.0
		mira = _punto_en(_s + 0.8) - posicion
	else:
		_quieto += delta
		rapidez = 3.0
		if parada >= 0 and _datos[parada].has("mira") and (Dialogos.esta_activa() or _quieto < 2.0):
			mira = (_datos[parada]["mira"] as Vector3) - posicion
		elif _quieto > 0.6 and guiar:
			mira = pos_jugador - posicion
	raiz.mover(posicion, mira, rapidez, delta)


## Cuánto le falta para terminar el recorrido (m).
func falta() -> float:
	return _largos[-1] - _s if not _largos.is_empty() else 0.0


func _proxima_parada() -> int:
	for i in _puntos.size():
		if _largos[i] < _s - 0.06:
			continue
		var d: Dictionary = _datos[i]
		if (d.has("espera") or d.has("aviso")) and not _cumplidas.has(i):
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


func _s_de(p: Vector3) -> float:
	var mejor := _s
	var mejor_d := INF
	for i in range(1, _puntos.size()):
		if _largos[i] < _s - 25.0 or _largos[i - 1] > _s + 12.0:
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

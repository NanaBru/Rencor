extends Node3D

# ============================================================
#  EXTERIOR DE LA ESCUELA — escena 5 del guion
#
#  Llegan desde el subte por la vereda. Lucas camina con Mateo
#  (acompanante.gd, el mismo cuerpo con captura de movimiento que
#  en la calle) hasta la reja:
#   1. Al acercarse a la reja: escuela_entrada ("Sigue igual."
#      mirando el edificio, "¿Entramos?"). La reja chirría.
#   2. Entran por el camino del patio. A mitad de camino Lucas se
#      para: escuela_patio (la cápsula, la llave del depósito, se
#      separan).
#   3. lucas_accion: irse_por_el_patio → Lucas se va solo por el
#      costado del edificio ("al club de jardinería") y desaparece
#      en la oscuridad. Mateo sigue solo hasta la puerta.
#
#  Sonido: viento más fuerte que en la calle (viento.gd) y, de vez
#  en cuando, la reja que se mueve con el viento (generado).
# ============================================================

const Acompanante := preload("res://scripts/characters/acompanante.gd")
const MODELO_LUCAS := preload("res://models/characters/protas/lucas/lucas.glb")
const VIENTO := preload("res://scripts/audio/viento.gd")

const ESCALA_LUCAS := 1.0
const REJA := Vector3(-22.0, 0.0, -4.6)        # el paso de la entrada del patio (y se calcula)
const EDIFICIO := Vector3(-25.7, 2.5, -34.7)    # la puerta: adonde mira Lucas

# Recorrido de Lucas (x, z; la altura sale del piso)
const RECORRIDO := [
	Vector2(-11.2, -2.4), Vector2(-21.4, -2.6),       # vereda hasta la reja
	# la valla policial vieja sigue atada en el medio de la entrada: se pasa por el costado
	Vector2(-22.0, -4.6), Vector2(-22.0, -8.0), Vector2(-24.8, -11.5), Vector2(-25.5, -15.0),
]
const PARADA_REJA := 1
const PARADA_PATIO := 5
# Cuando se separan: por el costado del edificio
const SALIDA_LUCAS := [Vector2(-27.6, -17.2), Vector2(-33.5, -20.0), Vector2(-40.0, -23.5), Vector2(-46.0, -27.0)]

@onready var jugador = $CharacterBody3D

var _acompanante
var _lucas: Node3D
var _yendose := false
var _reja: AudioStreamPlayer3D
var _proximo_golpe_reja := 6.0


func _ready() -> void:
	_pared_nombres()
	_lucas = MODELO_LUCAS.instantiate()
	_lucas.name = "Lucas"
	_lucas.scale = Vector3.ONE * ESCALA_LUCAS
	add_child(_lucas)
	_acompanante = Acompanante.new()
	_acompanante.name = "Acompanante"
	add_child(_acompanante)
	var puntos: Array[Vector3] = []
	for p: Vector2 in RECORRIDO:
		puntos.append(_en_el_piso(p))
	var datos := []
	for i in puntos.size():
		datos.append({})
	datos[0] = {"espera": "jugador", "distancia": 4.0}
	datos[PARADA_REJA] = {"espera": "dialogo:escuela_entrada", "mira": EDIFICIO}
	datos[PARADA_PATIO] = {"espera": "dialogo:escuela_patio", "mira": EDIFICIO}
	_acompanante.preparar(_lucas, jugador, puntos, datos)
	_acompanante.llego.connect(_al_llegar)
	Dialogos.registrar_personaje("lucas", _lucas, Gestos.REPOSO)
	Dialogos.evento.connect(_al_evento)
	_sonidos()


func _process(delta: float) -> void:
	var p: Vector3 = jugador.global_position
	# la charla del patio arranca cuando los dos llegaron a mitad de camino
	if not Dialogos.ya_vista("escuela_patio") and not Dialogos.esta_activa() and Dialogos.ya_vista("escuela_entrada"):
		var parada := _en_el_piso(RECORRIDO[PARADA_PATIO])
		if Vector2(p.x - parada.x, p.z - parada.z).length() < 3.5 \
				and _acompanante.raiz.global_position.distance_to(parada) < 0.3:
			Dialogos.iniciar("escuela_patio")
	# Lucas, yéndose: cuando termina el recorrido (ya en la oscuridad), desaparece
	if _yendose and _acompanante.falta() < 0.1:
		_acompanante.activo = false
		_acompanante.raiz.visible = false
		_yendose = false
	# la reja, con el viento
	_proximo_golpe_reja -= delta
	if _proximo_golpe_reja <= 0.0:
		_proximo_golpe_reja = randf_range(9.0, 22.0)
		_reja.pitch_scale = randf_range(0.85, 1.15)
		_reja.volume_db = randf_range(-14.0, -8.0)
		_reja.play()


func _al_llegar(indice: int) -> void:
	if indice == PARADA_REJA and not Dialogos.ya_vista("escuela_entrada"):
		Dialogos.iniciar("escuela_entrada")


func _al_evento(nombre: String, parametros: Dictionary) -> void:
	match nombre:
		"sonido":
			if parametros.get("nombre", "") == "reja_chirria":
				_reja.pitch_scale = 0.9
				_reja.volume_db = -3.0
				_reja.play()
		"lucas_accion":
			if parametros.get("accion", "") == "irse_por_el_patio":
				_irse()


# Lucas se separa: camina solo por el costado del edificio, sin esperar a nadie
func _irse() -> void:
	_yendose = true
	_acompanante.guiar = false
	var puntos: Array[Vector3] = [_acompanante.raiz.global_position]
	for p: Vector2 in SALIDA_LUCAS:
		puntos.append(_en_el_piso(p))
	_acompanante.cambiar_recorrido(puntos)


func _en_el_piso(p: Vector2) -> Vector3:
	var espacio := get_world_3d().direct_space_state
	var consulta := PhysicsRayQueryParameters3D.create(Vector3(p.x, 2.0, p.y), Vector3(p.x, -6.0, p.y))
	consulta.exclude = [jugador.get_rid()]
	var r := espacio.intersect_ray(consulta)
	return r["position"] if not r.is_empty() else Vector3(p.x, -0.69, p.y)


# ----------------------------------------------------------
#  Sonido
# ----------------------------------------------------------
func _sonidos() -> void:
	var viento := AudioStreamPlayer.new()
	viento.set_script(VIENTO)
	viento.name = "Viento"
	viento.volume_db = -11.0   # más fuerte que en la calle
	viento.set("intensidad", 1.6)
	add_child(viento)
	_reja = AudioStreamPlayer3D.new()
	_reja.name = "Reja"
	_reja.stream = _chirrido_metal()
	_reja.unit_size = 6.0
	add_child(_reja)
	_reja.global_position = _en_el_piso(Vector2(REJA.x, REJA.z)) + Vector3.UP * 1.2


# Una reja de hierro que se mueve: fricción a los tirones (stick-slip) que excita
# unas pocas resonancias metálicas, con el tono subiendo y bajando.
func _chirrido_metal() -> AudioStreamWAV:
	var frecuencia := 22050
	var segundos := 1.6
	var n := int(frecuencia * segundos)
	var datos := PackedByteArray()
	datos.resize(n * 2)
	var azar := RandomNumberGenerator.new()
	azar.seed = 17
	var resonancias := [[410.0, 0.0, 0.0], [1130.0, 0.0, 0.0], [2340.0, 0.0, 0.0]]
	var fase := 0.0
	for i in n:
		var t := float(i) / frecuencia
		var k := t / segundos
		var envolvente := sin(PI * pow(k, 0.6)) * (1.0 - 0.4 * k)
		# tirones: el ritmo del roce sube y baja
		var ritmo := 18.0 + 22.0 * sin(PI * k) + 6.0 * sin(t * 7.0)
		fase += ritmo / frecuencia
		var tiron := pow(maxf(sin(TAU * fase), 0.0), 8.0) + azar.randf_range(-0.04, 0.04)
		var s := 0.0
		for r in resonancias:
			var f: float = r[0] * (1.0 + 0.04 * sin(t * 3.0))
			var w := TAU * f / frecuencia
			# oscilador amortiguado (resonador de dos polos)
			var y: float = 2.0 * 0.996 * cos(w) * r[1] - 0.996 * 0.996 * r[2] + tiron * 0.05
			r[2] = r[1]
			r[1] = y
			s += y
		var muestra := clampf(s * envolvente * 0.9, -1.0, 1.0)
		datos.encode_s16(i * 2, int(muestra * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = frecuencia
	wav.data = datos
	return wav


# ----------------------------------------------------------
#  La pared con los tres nombres (guion, escena 5): en la tapia de la
#  escuela, sobre la vereda, antes de la reja. Pintados con aerosol hace
#  años y gastados. La línea que tacha a LUCAS sigue ahí: otro color,
#  más reciente. El juego no explica quién la hizo.
# ----------------------------------------------------------
const PARED_NOMBRES_Z := -4.03       # la cara de la tapia que da a la vereda (mira a +Z)

func _pared_nombres() -> void:
	var fuente := load("res://ui/fuentes/PermanentMarker.ttf")
	var nodo := Node3D.new()
	nodo.name = "ParedNombres"
	add_child(nodo)
	# mirando la tapia desde la vereda, -X queda a la izquierda: MATEO, VALERIA, LUCAS
	var nombres := [["MATEO", Vector3(-16.95, 0.12, PARED_NOMBRES_Z), -3.0, Color(0.07, 0.08, 0.13, 0.6)],
		["VALERIA", Vector3(-16.1, 0.17, PARED_NOMBRES_Z), 2.0, Color(0.07, 0.08, 0.13, 0.64)],
		["LUCAS", Vector3(-15.2, 0.1, PARED_NOMBRES_Z), -2.0, Color(0.07, 0.08, 0.13, 0.58)]]
	for n in nombres:
		var l := Label3D.new()
		l.name = "Nombre" + String(n[0]).capitalize()
		l.text = n[0]
		l.font = fuente
		l.font_size = 96
		l.pixel_size = 0.0016
		l.modulate = n[3]
		l.outline_size = 14
		l.outline_modulate = Color(n[3].r, n[3].g, n[3].b, 0.18)   # el rocío del aerosol
		l.shaded = true
		l.double_sided = false
		l.position = n[1]
		l.rotation = Vector3(0, 0, deg_to_rad(n[2]))
		nodo.add_child(l)
	var tachado := Label3D.new()
	tachado.name = "Tachado"
	tachado.text = "————"
	tachado.font = fuente
	tachado.font_size = 110
	tachado.pixel_size = 0.0016
	tachado.modulate = Color(0.45, 0.06, 0.05, 0.92)
	tachado.outline_size = 10
	tachado.outline_modulate = Color(0.45, 0.06, 0.05, 0.2)
	tachado.shaded = true
	tachado.double_sided = false
	tachado.position = Vector3(-15.2, 0.12, PARED_NOMBRES_Z + 0.004)
	tachado.rotation = Vector3(0, 0, deg_to_rad(5))
	nodo.add_child(tachado)

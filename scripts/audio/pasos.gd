class_name Pasos
extends AudioStreamPlayer3D

# ============================================================
#  PASOS — el sonido de cada pisada, según el piso.
#  Escucha la señal `paso` de un CuerpoProcedural (el jugador o
#  Lucas). Los sonidos se generan al cargar (no hay audios), cuatro
#  variantes por superficie, y se tocan con tono y volumen al azar:
#    baldosa  taco seco y corto (vereda, andén, pasillos)
#    madera   golpe hueco con algo de resonancia (casa, sala del director)
#    pasto    roce largo y suave, sin golpe (el patio crecido)
#    metal    golpe con un poco de campana (el piso del vagón)
#    asfalto  como baldosa, más sordo y con arenilla
#  Qué piso hay sale de la escena (SUPERFICIES) y, en algunas, de
#  dónde está el que camina (_superficie_en).
#
#    var p := Pasos.new(); cuerpo.add_child(p); p.escuchar(cuerpo)
# ============================================================

const MUESTRAS := 22050
const SUPERFICIES := {
	"casa": "madera", "calle": "asfalto", "estacion_de_tren": "baldosa", "tren": "metal",
	"patio_escuela": "baldosa", "escuela_por_dentro": "baldosa", "oficina": "madera",
}

static var _muestras := {}      # superficie -> Array[AudioStreamWAV]

@export var superficie := ""    # vacío: la de la escena
@export var volumen := -9.0

var _escena := ""
var _azar := RandomNumberGenerator.new()


func _ready() -> void:
	_azar.randomize()
	unit_size = 3.0
	max_db = 0.0
	if get_tree().current_scene:
		_escena = get_tree().current_scene.scene_file_path.get_file().get_basename()


func escuchar(cuerpo: Node) -> void:
	if cuerpo.has_signal("paso"):
		cuerpo.connect("paso", _al_pisar)


func _al_pisar(_lado: float, intensidad: float) -> void:
	var s := superficie if superficie != "" else _superficie_en(global_position)
	var variantes := _variantes(s)
	stream = variantes[_azar.randi() % variantes.size()]
	pitch_scale = _azar.randf_range(0.9, 1.1)
	volume_db = volumen + linear_to_db(clampf(intensidad, 0.15, 1.0)) + _azar.randf_range(-2.0, 1.0)
	play()


# El piso según la escena y, en algunas, según el lugar
func _superficie_en(p: Vector3) -> String:
	match _escena:
		"patio_escuela":
			# adentro de la reja, el pasto crecido; afuera, la vereda
			if p.x < -21.6 and p.z < -4.3:
				return "pasto"
		"escuela_por_dentro":
			if p.x < -24.3 and p.x > -33.5 and p.z > 31.2 and p.z < 39.2:
				return "madera"      # la sala del director
			if p.x < -11.0 and p.x > -26.0 and p.z > 8.0 and p.z < 18.3:
				return "madera"      # el aula
	return SUPERFICIES.get(_escena, "baldosa")


static func _variantes(s: String) -> Array:
	if not _muestras.has(s):
		var lista := []
		for i in 4:
			lista.append(_sintetizar(s, i))
		_muestras[s] = lista
	return _muestras[s]


static func _sintetizar(s: String, semilla: int) -> AudioStreamWAV:
	var azar := RandomNumberGenerator.new()
	azar.seed = hash(s) + semilla * 7919
	var largo := {"pasto": 0.32, "madera": 0.26, "metal": 0.4}.get(s, 0.18) as float
	var n := int(largo * MUESTRAS)
	var v := PackedFloat32Array()
	v.resize(n)
	var lp := 0.0
	var lp2 := 0.0
	var hp_ant := 0.0
	var hp := 0.0
	# resonador (para madera y metal)
	var b1 := 0.0
	var b2 := 0.0
	var f_res := {"madera": 210.0, "metal": 1450.0}.get(s, 0.0) as float
	f_res *= azar.randf_range(0.9, 1.1)
	var w := TAU * f_res / MUESTRAS
	var r := 0.996 if s == "metal" else 0.985
	var parciales := [[1.0, 1.0], [2.76, 0.5], [5.4, 0.25]]   # metal: campana inarmónica
	var maximo := 0.0001
	for i in n:
		var t := float(i) / MUESTRAS
		var ruido := azar.randf_range(-1.0, 1.0)
		lp = lp * 0.75 + ruido * 0.25
		lp2 = lp2 * 0.96 + ruido * 0.04
		hp = 0.9 * (hp + ruido - hp_ant)
		hp_ant = ruido
		var x := 0.0
		match s:
			"baldosa":
				# el taco (clic) y la suela (golpe grave)
				x = hp * exp(-t * 180.0) * 0.6 + lp * exp(-t * 45.0) * 0.9 + sin(TAU * 90.0 * t) * exp(-t * 40.0) * 0.5
			"asfalto":
				x = lp * exp(-t * 38.0) * 1.0 + hp * exp(-t * 90.0) * 0.25 * (0.5 + 0.5 * azar.randf()) \
					+ sin(TAU * 75.0 * t) * exp(-t * 35.0) * 0.45
			"madera":
				var golpe := lp * exp(-t * 70.0)
				var y := golpe * 0.12 + 2.0 * r * cos(w) * b1 - r * r * b2
				b2 = b1
				b1 = y
				x = golpe * 0.6 + y * 1.2 + sin(TAU * 70.0 * t) * exp(-t * 30.0) * 0.5
			"pasto":
				# roce: ruido agudo, con un ataque lento y tallos que crujen
				var env := minf(t / 0.04, 1.0) * exp(-t * 11.0)
				var crujido := (1.0 if azar.randf() < 0.004 else 0.0) * exp(-t * 6.0)
				x = hp * env * 0.55 + lp2 * env * 0.4 + crujido * 0.5
			"metal":
				var golpe2 := lp * exp(-t * 60.0)
				var campana := 0.0
				for p in parciales:
					campana += sin(TAU * f_res * p[0] * t) * p[1] * exp(-t * (14.0 + p[0] * 6.0))
				x = golpe2 * 0.8 + campana * 0.22 + sin(TAU * 85.0 * t) * exp(-t * 35.0) * 0.5
		v[i] = x * minf(t / 0.002, 1.0)
		maximo = maxf(maximo, absf(v[i]))
	var datos := PackedByteArray()
	datos.resize(n * 2)
	for i in n:
		datos.encode_s16(i * 2, int(clampf(v[i] / maximo * 0.8, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MUESTRAS
	wav.data = datos
	return wav

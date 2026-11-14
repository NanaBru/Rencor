extends CanvasLayer

# ============================================================
#  PANTALLA DE CARGA — RENCOR
#  Autoload "Cargador". Para cambiar de escena usar siempre:
#      Cargador.cambiar_escena("res://scenes/levels/xxx.tscn")
#
#  Fondo negro con grano de película. Abajo a la izquierda aparece,
#  de a poco, el nombre del lugar al que se va (LUGARES), como el
#  rótulo de una película, con una línea fina debajo que se llena con
#  la carga. La escena se carga en segundo plano (ResourceLoader con
#  hilos). Si el lugar tiene nombre, se ve al menos MINIMO_CON_NOMBRE
#  segundos para que se alcance a leer. Antes de cambiar, el rótulo se
#  apaga; cada escena hace después su propio fade in desde negro.
# ============================================================

const Estilo = preload("res://scripts/ui/estilo.gd")

## Nombre que se muestra al cargar cada escena. Las que no están, sin nombre.
const LUGARES := {
	"res://scenes/levels/oficina.tscn": "Oficina de maestros",
	"res://scenes/levels/casa.tscn": "El cuarto de Mateo",
	"res://scenes/levels/calle.tscn": "Camino a la estación",
	"res://scenes/levels/estacion_de_tren.tscn": "La estación",
	"res://scenes/levels/tren.tscn": "El tren",
	"res://scenes/levels/patio_escuela.tscn": "La escuela",
	"res://scenes/levels/escuela_por_dentro.tscn": "Los pasillos",
}
const MINIMO_CON_NOMBRE := 2.4    # segundos
const APARECER := 0.7
const DESAPARECER := 0.5
const SUAVIDAD_LINEA := 4.0       # qué tan rápido la línea alcanza el progreso real

var fondo: ColorRect
var contenido: Control
var lugar: Label
var linea_fondo: ColorRect
var linea: ColorRect
var ruta_destino := ""
var progreso_real := 0.0
var progreso_visto := 0.0
var cargando := false
var _inicio := 0.0
var _minimo := 0.0
var _tween: Tween


func _ready() -> void:
	layer = 99                               # por debajo del menú debug (100)
	process_mode = Node.PROCESS_MODE_ALWAYS  # funciona aunque el árbol esté pausado
	_construir_ui()
	fondo.visible = false
	set_process(false)
	get_viewport().size_changed.connect(_ajustar)


# ----------------------------------------------------------
#  API pública
# ----------------------------------------------------------
func cambiar_escena(ruta: String) -> void:
	if cargando:
		return

	var err := ResourceLoader.load_threaded_request(ruta)
	if err != OK:
		push_error("Cargador: no se pudo empezar a cargar '%s' (error %d)" % [ruta, err])
		return

	cargando = true
	ruta_destino = ruta
	progreso_real = 0.0
	progreso_visto = 0.0
	lugar.text = LUGARES.get(ruta, "")
	lugar.visible = lugar.text != ""
	_minimo = MINIMO_CON_NOMBRE if lugar.visible else 0.0
	_inicio = Time.get_ticks_msec() / 1000.0
	_ajustar()
	_poner_linea()
	fondo.visible = true
	contenido.modulate.a = 0.0
	_animar(1.0, APARECER)
	get_tree().paused = false
	set_process(true)


# ----------------------------------------------------------
#  Seguimiento de la carga
# ----------------------------------------------------------
func _process(delta: float) -> void:
	var progreso := []
	var estado := ResourceLoader.load_threaded_get_status(ruta_destino, progreso)

	match estado:
		ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			progreso_real = progreso[0]
		ResourceLoader.THREAD_LOAD_LOADED:
			progreso_real = 1.0
		_:
			push_error("Cargador: falló la carga de '%s'" % ruta_destino)
			_terminar()
			return

	progreso_visto = lerpf(progreso_visto, progreso_real, clampf(delta * SUAVIDAD_LINEA, 0.0, 1.0))
	_poner_linea()

	# Cambia cuando cargó, la línea llegó casi al final y el nombre se alcanzó a leer
	var paso := Time.get_ticks_msec() / 1000.0 - _inicio
	if estado == ResourceLoader.THREAD_LOAD_LOADED and progreso_visto > 0.985 and paso >= _minimo:
		set_process(false)
		progreso_visto = 1.0
		_poner_linea()
		_cambiar()


func _cambiar() -> void:
	await _animar(0.0, DESAPARECER)
	var escena: PackedScene = ResourceLoader.load_threaded_get(ruta_destino)
	get_tree().change_scene_to_packed(escena)
	await get_tree().scene_changed
	_terminar()


func _terminar() -> void:
	set_process(false)
	fondo.visible = false
	cargando = false


func _animar(alfa: float, segundos: float) -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(contenido, "modulate:a", alfa, segundos).set_trans(Tween.TRANS_SINE)
	await _tween.finished


# ----------------------------------------------------------
#  UI (armada por código)
# ----------------------------------------------------------
func _construir_ui() -> void:
	fondo = ColorRect.new()
	fondo.color = Color.BLACK
	fondo.mouse_filter = Control.MOUSE_FILTER_STOP  # bloquea clicks mientras carga
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)

	var velo := Estilo.velo()
	(velo.material as ShaderMaterial).set_shader_parameter("vineta", 0.0)
	fondo.add_child(velo)

	contenido = Control.new()
	contenido.set_anchors_preset(Control.PRESET_FULL_RECT)
	contenido.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fondo.add_child(contenido)

	lugar = Label.new()
	contenido.add_child(lugar)

	linea_fondo = ColorRect.new()
	linea_fondo.color = Color(1, 1, 1, 0.12)
	contenido.add_child(linea_fondo)

	linea = ColorRect.new()
	linea.color = Color(Estilo.COLOR_TEXTO, 0.75)
	contenido.add_child(linea)


# Abajo a la izquierda, con medidas pensadas para 1080 de alto
func _ajustar() -> void:
	if fondo == null:
		return
	var tam := get_viewport().get_visible_rect().size
	var s := Estilo.escala(get_viewport())
	var izquierda := roundf(tam.x * 0.085)
	var t_lugar := roundi(46 * s)
	Estilo.texto(lugar, t_lugar, Estilo.COLOR_TEXTO, 300, roundi(t_lugar * 0.08), true)
	lugar.size = Vector2.ZERO
	var base := tam.y * 0.86
	lugar.position = Vector2(izquierda, base - t_lugar * 1.6)
	var grosor := maxf(1.0, roundf(1.5 * s))
	linea_fondo.position = Vector2(izquierda, base)
	linea_fondo.size = Vector2(roundf(300 * s), grosor)
	linea.position = linea_fondo.position
	_poner_linea()


func _poner_linea() -> void:
	if linea_fondo:
		linea.size = Vector2(linea_fondo.size.x * progreso_visto, linea_fondo.size.y)

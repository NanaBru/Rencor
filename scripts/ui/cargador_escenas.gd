extends CanvasLayer

# ============================================================
#  PANTALLA DE CARGA — RENCOR
#  Autoload "Cargador". Para cambiar de escena usar siempre:
#      Cargador.cambiar_escena("res://scenes/levels/xxx.tscn")
#  Pone una pantalla negra con barra de progreso y carga la
#  escena en segundo plano (ResourceLoader con hilos).
#  Cada escena arranca su propio fade in desde negro, así que
#  al terminar la pantalla se oculta sin animación.
# ============================================================

const VELOCIDAD_BARRA := 4.0   # qué tan rápido la barra alcanza el progreso real

var fondo        : ColorRect
var barra        : ProgressBar
var ruta_destino := ""
var progreso_real := 0.0
var cargando     := false

func _ready() -> void:
	layer = 99                               # por debajo del menú debug (100)
	process_mode = Node.PROCESS_MODE_ALWAYS  # funciona aunque el árbol esté pausado
	_construir_ui()
	fondo.visible = false
	set_process(false)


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
	barra.value = 0.0
	fondo.visible = true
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

	barra.value = lerpf(barra.value, progreso_real * 100.0, clampf(delta * VELOCIDAD_BARRA, 0.0, 1.0))

	# Esperamos a que la barra llegue casi al final antes de cambiar
	if estado == ResourceLoader.THREAD_LOAD_LOADED and barra.value > 98.0:
		set_process(false)
		barra.value = 100.0
		var escena: PackedScene = ResourceLoader.load_threaded_get(ruta_destino)
		get_tree().change_scene_to_packed(escena)
		await get_tree().scene_changed
		_terminar()


func _terminar() -> void:
	set_process(false)
	fondo.visible = false
	cargando = false


# ----------------------------------------------------------
#  UI (armada por código)
# ----------------------------------------------------------
func _construir_ui() -> void:
	fondo = ColorRect.new()
	fondo.color = Color.BLACK
	fondo.mouse_filter = Control.MOUSE_FILTER_STOP  # bloquea clicks mientras carga
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)

	var texto := Label.new()
	texto.text = "Cargando..."
	texto.modulate = Color(1, 1, 1, 0.6)
	texto.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	texto.offset_left = -210
	texto.offset_right = 210
	texto.offset_top = -92
	texto.offset_bottom = -68
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fondo.add_child(texto)

	barra = ProgressBar.new()
	barra.show_percentage = false
	barra.custom_minimum_size = Vector2(420, 4)
	barra.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	barra.offset_left = -210
	barra.offset_right = 210
	barra.offset_top = -60
	barra.offset_bottom = -56

	var estilo_fondo := StyleBoxFlat.new()
	estilo_fondo.bg_color = Color(1, 1, 1, 0.08)
	var estilo_relleno := StyleBoxFlat.new()
	estilo_relleno.bg_color = Color(0.75, 0.1, 0.1, 0.9)  # rojo apagado
	barra.add_theme_stylebox_override("background", estilo_fondo)
	barra.add_theme_stylebox_override("fill", estilo_relleno)
	fondo.add_child(barra)

extends CanvasLayer

# ============================================================
#  UI DE DIÁLOGOS — la crea el autoload Dialogos.
#  Subtítulos como los de una película: texto blanco con sombra
#  suave, sin cajas ni brillos. Arriba, el nombre en chico y en
#  un tono apagado del color del personaje.
#  Opciones: rueda del mouse, W/S o flechas para elegir; 1-4 para
#  ir directo a una; E, Enter o clic para decirla.
# ============================================================

signal opcion_confirmada(indice: int)   # -1 si se acabó el tiempo o se cerró

const COLOR_TEXTO := Color(0.92, 0.92, 0.9)
const COLOR_SOMBRA := Color(0, 0, 0, 0.8)
const COLOR_CONTORNO := Color(0, 0, 0, 0.35)
const GRIS_NOMBRE := Color(0.78, 0.78, 0.76)
const ESPERA_ANTES_DE_ELEGIR := 0.35   # evita elegir sin querer con una tecla que ya estaba apretada

var _columna: VBoxContainer
var _caja_subtitulo: VBoxContainer
var _nombre: Label
var _texto: Label
var _caja_opciones: VBoxContainer
var _ayuda: Label
var _barra_tiempo: ColorRect
var _fundido: ColorRect
var _titulo: Label

var _marcas: Array[Label] = []
var _filas: Array[Label] = []
var _seleccion := 0
var _eligiendo := false
var _abierta_hace := 0.0
var _tiempo_total := 0.0
var _tiempo_restante := 0.0
var _tween_subtitulo: Tween
var _tween_fundido: Tween
var _tween_titulo: Tween


func _ready() -> void:
	layer = 50   # encima del HUD del jugador, debajo del Cargador (99) y del menú debug (100)
	_construir()
	get_viewport().size_changed.connect(_ajustar_tamanos)
	_ajustar_tamanos()
	set_process(false)


# ----------------------------------------------------------
#  Subtítulos
# ----------------------------------------------------------

func mostrar_linea(nombre: String, color: Color, texto: String) -> void:
	_nombre.text = nombre.to_upper()
	_nombre.add_theme_color_override("font_color", color.lerp(GRIS_NOMBRE, 0.65))
	_nombre.visible = nombre != ""
	_texto.text = texto
	_caja_subtitulo.visible = true
	_animar_subtitulo(1.0, 0.15)

func ocultar_linea() -> void:
	if _caja_subtitulo.visible:
		_animar_subtitulo(0.0, 0.2)

func _animar_subtitulo(alfa: float, segundos: float) -> void:
	if _tween_subtitulo:
		_tween_subtitulo.kill()
	_tween_subtitulo = create_tween()
	_tween_subtitulo.tween_property(_caja_subtitulo, "modulate:a", alfa, segundos)
	if alfa == 0.0:
		_tween_subtitulo.tween_callback(_caja_subtitulo.hide)


# ----------------------------------------------------------
#  Opciones
# ----------------------------------------------------------

func mostrar_opciones(textos: Array[String], tiempo_limite := 0.0) -> void:
	for hijo in _caja_opciones.get_children():
		if hijo != _barra_tiempo:
			hijo.queue_free()
	_marcas.clear()
	_filas.clear()

	for i in textos.size():
		var fila := HBoxContainer.new()
		fila.add_theme_constant_override("separation", 10)
		var marca := _crear_label(0.9)
		marca.custom_minimum_size.x = 18
		var texto := _crear_label(0.9)
		texto.text = textos[i]
		texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		fila.add_child(marca)
		fila.add_child(texto)
		_caja_opciones.add_child(fila)
		_caja_opciones.move_child(fila, i)
		_marcas.append(marca)
		_filas.append(texto)

	_tiempo_total = tiempo_limite
	_tiempo_restante = tiempo_limite
	_barra_tiempo.visible = tiempo_limite > 0.0
	_ajustar_tamanos()
	_seleccionar(0)
	_caja_opciones.visible = true
	_ayuda.visible = true
	_caja_opciones.modulate.a = 0.0
	create_tween().tween_property(_caja_opciones, "modulate:a", 1.0, 0.2)
	_eligiendo = true
	_abierta_hace = 0.0
	set_process(true)

func cerrar_opciones() -> void:
	if _eligiendo:
		_cerrar(-1)

func _cerrar(indice: int) -> void:
	_eligiendo = false
	set_process(false)
	_caja_opciones.visible = false
	_ayuda.visible = false
	opcion_confirmada.emit(indice)

func _seleccionar(indice: int) -> void:
	_seleccion = clampi(indice, 0, _filas.size() - 1)
	for i in _filas.size():
		var elegida := i == _seleccion
		_marcas[i].text = "›" if elegida else ""
		_filas[i].modulate.a = 1.0 if elegida else 0.5
		_marcas[i].modulate.a = _filas[i].modulate.a

func _process(delta: float) -> void:
	_abierta_hace += delta
	if _tiempo_total <= 0.0:
		return
	_tiempo_restante -= delta
	_barra_tiempo.scale.x = clampf(_tiempo_restante / _tiempo_total, 0.0, 1.0)
	if _tiempo_restante <= 0.0:
		_cerrar(-1)

func _input(event: InputEvent) -> void:
	if not _eligiendo:
		return
	var n := _filas.size()

	var boton := event as InputEventMouseButton
	if boton and boton.pressed:
		match boton.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				_seleccionar(_seleccion - 1)
			MOUSE_BUTTON_WHEEL_DOWN:
				_seleccionar(_seleccion + 1)
			MOUSE_BUTTON_LEFT:
				_confirmar()
			_:
				return
		get_viewport().set_input_as_handled()
		return

	# Teclado, joystick o acciones: lo que esté mapeado a cada acción
	if not event.is_pressed() or event.is_echo():
		return
	var clave := event as InputEventKey
	if clave and clave.physical_keycode >= KEY_1 and clave.physical_keycode < KEY_1 + n:
		_seleccionar(clave.physical_keycode - KEY_1)
	elif event.is_action("move_forward") or event.is_action("ui_up"):
		_seleccionar(_seleccion - 1)
	elif event.is_action("move_back") or event.is_action("ui_down"):
		_seleccionar(_seleccion + 1)
	elif event.is_action("interact") or event.is_action("ui_accept"):
		_confirmar()
	else:
		return
	get_viewport().set_input_as_handled()

func _confirmar() -> void:
	if _abierta_hace >= ESPERA_ANTES_DE_ELEGIR:
		_cerrar(_seleccion)


# ----------------------------------------------------------
#  Fundidos y título
# ----------------------------------------------------------

func fundir(color: Color, segundos: float) -> void:
	if _tween_fundido:
		_tween_fundido.kill()
	if not _fundido.visible:
		_fundido.color = Color(color, 0.0)
	_fundido.visible = true
	_tween_fundido = create_tween()
	_tween_fundido.tween_property(_fundido, "color", Color(color, 1.0), maxf(segundos, 0.01))

func quitar_fundido(segundos: float) -> void:
	if not _fundido.visible:
		return
	if _tween_fundido:
		_tween_fundido.kill()
	if segundos <= 0.0:
		_fundido.visible = false
		return
	_tween_fundido = create_tween()
	_tween_fundido.tween_property(_fundido, "color:a", 0.0, segundos)
	_tween_fundido.tween_callback(_fundido.hide)

func mostrar_titulo(texto: String, segundos: float) -> void:
	if _tween_titulo:
		_tween_titulo.kill()
	_titulo.text = texto
	_titulo.modulate.a = 0.0
	_titulo.visible = true
	var aparicion := minf(1.5, segundos * 0.3)
	_tween_titulo = create_tween()
	_tween_titulo.tween_property(_titulo, "modulate:a", 1.0, aparicion)
	_tween_titulo.tween_interval(maxf(segundos - aparicion * 2.0, 0.0))
	_tween_titulo.tween_property(_titulo, "modulate:a", 0.0, aparicion)
	_tween_titulo.tween_callback(_titulo.hide)


# ----------------------------------------------------------
#  Armado (por código)
# ----------------------------------------------------------

func _construir() -> void:
	_fundido = ColorRect.new()
	_fundido.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fundido.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fundido.visible = false
	add_child(_fundido)

	_titulo = _crear_label(3.0)
	_titulo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_titulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_titulo.visible = false
	add_child(_titulo)

	# Columna centrada abajo: opciones arriba, subtítulo abajo
	_columna = VBoxContainer.new()
	_columna.anchor_left = 0.17
	_columna.anchor_right = 0.83
	_columna.anchor_top = 0.0
	_columna.anchor_bottom = 1.0
	_columna.alignment = BoxContainer.ALIGNMENT_END
	_columna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_columna)

	_caja_opciones = VBoxContainer.new()
	_caja_opciones.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_caja_opciones.visible = false
	_columna.add_child(_caja_opciones)

	_barra_tiempo = ColorRect.new()
	_barra_tiempo.color = Color(1, 1, 1, 0.25)
	_barra_tiempo.custom_minimum_size.y = 1
	_barra_tiempo.visible = false
	_caja_opciones.add_child(_barra_tiempo)

	_ayuda = _crear_label(0.55)
	_ayuda.text = "rueda / 1-2   elegir        E   decir"
	_ayuda.modulate.a = 0.4
	_ayuda.visible = false
	_columna.add_child(_ayuda)

	_caja_subtitulo = VBoxContainer.new()
	_caja_subtitulo.add_theme_constant_override("separation", 2)
	_caja_subtitulo.visible = false
	_columna.add_child(_caja_subtitulo)

	_nombre = _crear_label(0.58)
	_caja_subtitulo.add_child(_nombre)

	_texto = _crear_label(1.0)
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caja_subtitulo.add_child(_texto)


# `escala` es relativa al tamaño del subtítulo; el tamaño real se calcula
# según el alto de la pantalla (el proyecto no tiene stretch)
func _crear_label(escala: float) -> Label:
	var label := Label.new()
	label.set_meta("escala", escala)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", COLOR_TEXTO)
	label.add_theme_color_override("font_shadow_color", COLOR_SOMBRA)
	label.add_theme_color_override("font_outline_color", COLOR_CONTORNO)
	return label


func _ajustar_tamanos() -> void:
	var alto := get_viewport().get_visible_rect().size.y
	var base := maxf(roundf(alto * 0.026), 15.0)   # 28 px a 1080p
	for label: Label in find_children("*", "Label", true, false):
		var tam := maxi(roundi(base * float(label.get_meta("escala", 1.0))), 11)
		label.add_theme_font_size_override("font_size", tam)
		label.add_theme_constant_override("shadow_offset_x", 0)
		label.add_theme_constant_override("shadow_offset_y", maxi(roundi(tam * 0.07), 1))
		label.add_theme_constant_override("shadow_outline_size", maxi(roundi(tam * 0.18), 2))
		label.add_theme_constant_override("outline_size", maxi(roundi(tam * 0.1), 1))
	_columna.offset_bottom = -roundf(alto * 0.075)
	_columna.add_theme_constant_override("separation", roundi(base * 0.6))
	_barra_tiempo.custom_minimum_size.x = base * 12.0

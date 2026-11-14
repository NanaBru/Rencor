class_name Inspeccion
extends CanvasLayer

# ============================================================
#  INSPECCIÓN — mirar un objeto de cerca (evento "inspeccionar").
#  Oscurece la pantalla y muestra una imagen (opcional) con un texto
#  corto debajo, sobrio. Se cierra con E, Esc o clic. Mientras está
#  abierta el jugador no camina ni mira.
#
#    var insp := Inspeccion.new()
#    add_child(insp)
#    await insp.mostrar(textura, "Iniciales grabadas...", "subtítulo")
# ============================================================

signal cerrada

const BLOQUEO := "inspeccion"
const FUENTE := preload("res://ui/fuentes/CormorantGaramond.ttf")

var abierta := false

var _fondo: ColorRect
var _imagen: TextureRect
var _texto: Label
var _detalle: Label
var _ayuda: Label
var _desde := 0.0


func _ready() -> void:
	layer = 20
	_fondo = ColorRect.new()
	_fondo.color = Color(0.0, 0.0, 0.0, 0.88)
	_fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fondo)
	var caja := VBoxContainer.new()
	caja.set_anchors_preset(Control.PRESET_FULL_RECT)
	caja.alignment = BoxContainer.ALIGNMENT_CENTER
	caja.add_theme_constant_override("separation", 22)
	_fondo.add_child(caja)
	_imagen = TextureRect.new()
	_imagen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_imagen.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_imagen.custom_minimum_size = Vector2(0, 520)
	_imagen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caja.add_child(_imagen)
	_texto = _etiqueta(30, Color(0.86, 0.84, 0.8))
	caja.add_child(_texto)
	_detalle = _etiqueta(22, Color(0.62, 0.6, 0.57))
	caja.add_child(_detalle)
	_ayuda = _etiqueta(17, Color(0.45, 0.45, 0.45))
	_ayuda.text = "E para dejar"
	caja.add_child(_ayuda)
	visible = false


func _etiqueta(tamano: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", FUENTE)
	l.add_theme_font_size_override("font_size", tamano)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(900, 0)
	l.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return l


func mostrar(textura: Texture2D, texto: String, detalle := "") -> void:
	_imagen.texture = textura
	_imagen.visible = textura != null
	_texto.text = texto
	_detalle.text = detalle
	_detalle.visible = detalle != ""
	visible = true
	abierta = true
	_desde = Time.get_ticks_msec() / 1000.0
	_fondo.modulate.a = 0.0
	create_tween().tween_property(_fondo, "modulate:a", 1.0, 0.35)
	_bloquear(true)
	await cerrada


func _unhandled_input(event: InputEvent) -> void:
	if not abierta:
		return
	# que la misma E que lo abrió no lo cierre
	if Time.get_ticks_msec() / 1000.0 - _desde < 0.4:
		return
	var cerrar := false
	if event is InputEventKey and event.pressed and not event.echo:
		cerrar = event.keycode in [KEY_E, KEY_ESCAPE, KEY_SPACE, KEY_ENTER]
	elif event is InputEventMouseButton and event.pressed:
		cerrar = true
	if cerrar:
		get_viewport().set_input_as_handled()
		_cerrar()


func _cerrar() -> void:
	abierta = false
	var t := create_tween()
	t.tween_property(_fondo, "modulate:a", 0.0, 0.25)
	t.tween_callback(hide)
	_bloquear(false)
	cerrada.emit()


func _bloquear(activo: bool) -> void:
	var j = get_tree().get_first_node_in_group("jugador")
	if j:
		j.bloquear_movimiento(BLOQUEO, activo)
		j.bloquear_interaccion(BLOQUEO, activo)

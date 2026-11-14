extends VBoxContainer

# ============================================================
#  PANEL DE OPCIONES — lo usan el menú principal y el de pausa.
#  Volumen general y sensibilidad del mouse, con el estilo de
#  estilo.gd (texto sin cajas, sliders finos). Emite `volver`
#  con "Volver" o con Esc.
#      var panel = PanelOpciones.new()
#      panel.volver.connect(...)
#      panel.ajustar(Estilo.escala(get_viewport()))
# ============================================================

signal volver

const Estilo = preload("res://scripts/ui/estilo.gd")
const SENSIBILIDAD_POR_PUNTO := 0.0003   # 3.3 en el slider ≈ la de siempre (0.001)

var encabezado: Label
var slider_volumen: HSlider
var slider_sensibilidad: HSlider
var btn_volver: Button
var _etiquetas: Array[Label] = []
var _sangrias: Array[MarginContainer] = []
var _bloques: Array[VBoxContainer] = []


func _init() -> void:
	name = "Opciones"
	encabezado = _etiqueta(_sangria(self), "OPCIONES", "encabezado")
	slider_volumen = _agregar_slider("Volumen", 0.0, 100.0, 1.0)
	slider_sensibilidad = _agregar_slider("Sensibilidad del mouse", 1.0, 10.0, 0.1)
	btn_volver = Estilo.opcion("Volver")
	btn_volver.pressed.connect(func(): volver.emit())
	add_child(btn_volver)

	slider_volumen.value = 0.0 if AudioServer.is_bus_mute(0) else db_to_linear(AudioServer.get_bus_volume_db(0)) * 100.0
	slider_sensibilidad.value = GameManager.mouse_sensitivity / SENSIBILIDAD_POR_PUNTO
	_on_volumen(slider_volumen.value)
	_on_sensibilidad(slider_sensibilidad.value)
	slider_volumen.value_changed.connect(_on_volumen)
	slider_sensibilidad.value_changed.connect(_on_sensibilidad)


## Le da el foco al primer slider (para usarlo con el teclado)
func enfocar() -> void:
	slider_volumen.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		volver.emit()


# Tamaños para la pantalla actual (s = 1 en 1080 de alto)
func ajustar(s: float) -> void:
	var t_opcion := roundi(27 * s)
	add_theme_constant_override("separation", roundi(18 * s))
	Estilo.tamano_opcion(btn_volver, t_opcion)
	for l in _etiquetas:
		match l.get_meta("rol"):
			"nombre":
				Estilo.texto(l, roundi(20 * s), Estilo.COLOR_APAGADO)
			"valor":
				Estilo.texto(l, roundi(18 * s), Estilo.COLOR_TENUE)
				l.custom_minimum_size.x = roundi(60 * s)
				l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			_:
				Estilo.texto(l, roundi(15 * s), Estilo.COLOR_TENUE, 600, roundi(4 * s))
	for m in _sangrias:
		m.add_theme_constant_override("margin_left", roundi(t_opcion * 1.25))
	for b in _bloques:
		b.add_theme_constant_override("separation", roundi(4 * s))
	for slider in [slider_volumen, slider_sensibilidad]:
		Estilo.slider(slider, roundi(22 * s))
		slider.custom_minimum_size.x = roundi(320 * s)
		(slider.get_parent() as HBoxContainer).add_theme_constant_override("separation", roundi(16 * s))


# Las filas que no son opciones arrancan donde arranca el texto de las
# opciones (no donde está la raya)
func _sangria(padre: Control) -> MarginContainer:
	var m := MarginContainer.new()
	padre.add_child(m)
	_sangrias.append(m)
	return m


func _etiqueta(padre: Control, texto: String, rol: String) -> Label:
	var l := Label.new()
	l.text = texto
	l.set_meta("rol", rol)
	padre.add_child(l)
	_etiquetas.append(l)
	return l


# El nombre arriba y abajo el slider con su valor al lado
func _agregar_slider(nombre: String, minimo: float, maximo: float, paso: float) -> HSlider:
	var bloque := VBoxContainer.new()
	_bloques.append(bloque)
	_sangria(self).add_child(bloque)
	_etiqueta(bloque, nombre, "nombre")
	var fila := HBoxContainer.new()
	bloque.add_child(fila)
	var s := HSlider.new()
	s.min_value = minimo
	s.max_value = maximo
	s.step = paso
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	s.mouse_entered.connect(func(): s.grab_focus())
	fila.add_child(s)
	s.set_meta("valor", _etiqueta(fila, "", "valor"))
	return s


func _on_volumen(valor: float) -> void:
	AudioServer.set_bus_mute(0, valor <= 0.0)
	if valor > 0.0:
		AudioServer.set_bus_volume_db(0, linear_to_db(valor / 100.0))
	(slider_volumen.get_meta("valor") as Label).text = "%d%%" % roundi(valor)


func _on_sensibilidad(valor: float) -> void:
	GameManager.mouse_sensitivity = valor * SENSIBILIDAD_POR_PUNTO
	(slider_sensibilidad.get_meta("valor") as Label).text = "%.1f" % valor

extends CanvasLayer

# ============================================================
#  MENÚ DE PAUSA — RENCOR
#  Lo instancia jugador.gd al presionar Esc. Oscurece el juego y
#  muestra las opciones a la izquierda, con el mismo estilo que el
#  menú principal (estilo.gd). Esc vuelve al juego (o, en
#  Opciones, vuelve a la lista).
# ============================================================

signal on_resume

const Estilo = preload("res://scripts/ui/estilo.gd")
const PanelOpciones = preload("res://scripts/ui/panel_opciones.gd")
const ESCENA_MENU := "res://scenes/ui/menu_principal.tscn"

var contenido: Control
var encabezado: Label
var lista: VBoxContainer
var panel_opciones
var fundido: ColorRect
var btn_seguir: Button
var btn_opciones: Button
var btn_menu: Button
var btn_salir: Button

var _cerrando := false
var _abierto_en := 0.0


func _ready() -> void:
	layer = 60     # encima de los subtítulos (50), debajo de la pantalla de carga (99)
	_abierto_en = Time.get_ticks_msec() / 1000.0
	_construir()
	get_viewport().size_changed.connect(_ajustar)
	_ajustar()
	contenido.modulate.a = 0.0
	create_tween().tween_property(contenido, "modulate:a", 1.0, 0.25)
	btn_seguir.grab_focus()


func _construir() -> void:
	contenido = Control.new()
	contenido.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(contenido)

	var oscuro := ColorRect.new()
	oscuro.color = Color(0, 0, 0, 0.5)
	oscuro.set_anchors_preset(Control.PRESET_FULL_RECT)
	contenido.add_child(oscuro)
	contenido.add_child(Estilo.velo(0.85))

	encabezado = Label.new()
	encabezado.text = "PAUSA"
	contenido.add_child(encabezado)

	lista = VBoxContainer.new()
	contenido.add_child(lista)
	btn_seguir = _opcion("Seguir", reanudar)
	btn_opciones = _opcion("Opciones", _abrir_opciones)
	btn_menu = _opcion("Volver al menú", _ir_al_menu)
	btn_salir = _opcion("Salir del juego", _salir)

	panel_opciones = PanelOpciones.new()
	panel_opciones.visible = false
	panel_opciones.volver.connect(_cerrar_opciones)
	contenido.add_child(panel_opciones)

	fundido = ColorRect.new()
	fundido.color = Color.BLACK
	fundido.modulate.a = 0.0
	fundido.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fundido.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundido)


func _opcion(texto: String, accion: Callable) -> Button:
	var b := Estilo.opcion(texto)
	b.pressed.connect(accion)
	lista.add_child(b)
	return b


func _ajustar() -> void:
	var tam := get_viewport().get_visible_rect().size
	var s := Estilo.escala(get_viewport())
	var izquierda := roundf(tam.x * 0.085)
	var t_opcion := roundi(27 * s)
	Estilo.texto(encabezado, roundi(15 * s), Estilo.COLOR_TENUE, 600, roundi(4 * s))
	encabezado.size = Vector2.ZERO
	encabezado.position = Vector2(izquierda, tam.y * 0.38)
	lista.add_theme_constant_override("separation", roundi(6 * s))
	for b in [btn_seguir, btn_opciones, btn_menu, btn_salir]:
		Estilo.tamano_opcion(b, t_opcion)
	panel_opciones.ajustar(s)
	lista.position = Vector2(izquierda - roundf(t_opcion * 1.25), tam.y * 0.38 + 34 * s)
	# El panel tiene su propio encabezado ("OPCIONES") en el lugar de "PAUSA"
	panel_opciones.position = Vector2(izquierda - roundf(t_opcion * 1.25), tam.y * 0.38)


func _unhandled_input(event: InputEvent) -> void:
	# La misma tecla que abrió la pausa no la cierra
	if Time.get_ticks_msec() / 1000.0 - _abierto_en < 0.2:
		return
	if lista.visible and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause")):
		get_viewport().set_input_as_handled()
		reanudar()


# ----------------------------------------------------------
#  Reanudar
# ----------------------------------------------------------
func reanudar() -> void:
	if _cerrando:
		return
	_cerrando = true
	var tw := create_tween()
	tw.tween_property(contenido, "modulate:a", 0.0, 0.2)
	await tw.finished
	get_tree().paused = false
	on_resume.emit()
	queue_free()


# ----------------------------------------------------------
#  Opciones
# ----------------------------------------------------------
func _abrir_opciones() -> void:
	await _cambiar(lista, panel_opciones)
	encabezado.visible = false
	panel_opciones.enfocar()


func _cerrar_opciones() -> void:
	await _cambiar(panel_opciones, lista)
	encabezado.visible = true
	btn_opciones.grab_focus()


func _cambiar(sale: Control, entra: Control) -> void:
	var tw := create_tween()
	tw.tween_property(sale, "modulate:a", 0.0, 0.15)
	await tw.finished
	sale.visible = false
	entra.modulate.a = 0.0
	entra.visible = true
	create_tween().tween_property(entra, "modulate:a", 1.0, 0.25)


# ----------------------------------------------------------
#  Volver al menú / salir
# ----------------------------------------------------------
func _ir_al_menu() -> void:
	if _cerrando:
		return
	_cerrando = true
	await _a_negro(0.6)
	get_tree().paused = false
	GameManager.has_flashlight = false
	Dialogos.reiniciar()
	Cargador.cambiar_escena(ESCENA_MENU)


func _salir() -> void:
	if _cerrando:
		return
	_cerrando = true
	await _a_negro(0.5)
	get_tree().paused = false
	get_tree().quit()


func _a_negro(segundos: float) -> void:
	fundido.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween()
	tw.tween_property(fundido, "modulate:a", 1.0, segundos)
	await tw.finished

extends CanvasLayer

# ============================================================
#  MENÚ DEBUG — RENCOR  (TEMPORAL, solo para testear)
#  F1 abre/cierra un panel para saltar a cualquier nivel.
#  Solo existe en builds de debug (editor); en un export release
#  se elimina solo.
#  Para quitarlo del todo: borrar el autoload "DebugMenu" en
#  project.godot y la carpeta scripts/debug/.
# ============================================================

const CARPETA_NIVELES := "res://scenes/levels"
const CARPETA_PRUEBAS := "res://scenes/pruebas"
const ESCENA_MENU     := "res://scenes/ui/menu_principal.tscn"

var raiz           : CenterContainer
var check_linterna : CheckBox
var mouse_previo   := Input.MOUSE_MODE_VISIBLE
var pausa_previa   := false

func _ready() -> void:
	if not OS.is_debug_build():
		queue_free()
		return

	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS  # funciona aunque el árbol esté pausado
	_construir_ui()
	raiz.visible = false


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return

	if event.physical_keycode == KEY_F1:
		if raiz.visible:
			_cerrar()
		else:
			_abrir()
		get_viewport().set_input_as_handled()
	elif event.physical_keycode == KEY_ESCAPE and raiz.visible:
		_cerrar()
		get_viewport().set_input_as_handled()  # que no abra también el menú de pausa


# ----------------------------------------------------------
#  Abrir / cerrar
# ----------------------------------------------------------
func _abrir() -> void:
	mouse_previo = Input.mouse_mode
	pausa_previa = get_tree().paused
	get_tree().paused = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	check_linterna.set_pressed_no_signal(GameManager.has_flashlight)
	raiz.visible = true


func _cerrar() -> void:
	raiz.visible = false
	get_tree().paused = pausa_previa
	Input.set_mouse_mode(mouse_previo)


func _ir_a(ruta: String) -> void:
	raiz.visible = false
	get_tree().paused = false
	Dialogos.reiniciar()   # para volver a ver las conversaciones de la escena
	Cargador.cambiar_escena(ruta)


func _recargar() -> void:
	raiz.visible = false
	get_tree().paused = false
	Dialogos.reiniciar()
	get_tree().reload_current_scene()


# ----------------------------------------------------------
#  UI (armada por código para no depender de un .tscn)
# ----------------------------------------------------------
func _construir_ui() -> void:
	raiz = CenterContainer.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(raiz)

	var panel := PanelContainer.new()
	raiz.add_child(panel)

	var margen := MarginContainer.new()
	for lado in ["left", "right", "top", "bottom"]:
		margen.add_theme_constant_override("margin_" + lado, 16)
	panel.add_child(margen)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	vbox.custom_minimum_size.x = 320
	margen.add_child(vbox)

	var titulo := Label.new()
	titulo.text = "DEBUG — ir a nivel  (F1 / Esc cierra)"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(titulo)
	vbox.add_child(HSeparator.new())

	for ruta in _buscar_escenas(CARPETA_NIVELES):
		var nombre := ruta.get_file().get_basename().replace("_", " ").capitalize()
		vbox.add_child(_crear_boton(nombre, _ir_a.bind(ruta)))

	var pruebas := _buscar_escenas(CARPETA_PRUEBAS)
	if not pruebas.is_empty():
		vbox.add_child(HSeparator.new())
		for ruta in pruebas:
			var nombre := ruta.get_file().get_basename().replace("_", " ").capitalize()
			vbox.add_child(_crear_boton(nombre, _ir_a.bind(ruta)))

	vbox.add_child(HSeparator.new())
	vbox.add_child(_crear_boton("Menú principal", _ir_a.bind(ESCENA_MENU)))
	vbox.add_child(_crear_boton("Recargar escena actual", _recargar))

	check_linterna = CheckBox.new()
	check_linterna.text = "Tengo la linterna"
	check_linterna.toggled.connect(func(activo: bool): GameManager.has_flashlight = activo)
	vbox.add_child(check_linterna)


func _crear_boton(texto: String, accion: Callable) -> Button:
	var boton := Button.new()
	boton.text = texto
	boton.pressed.connect(accion)
	return boton


# Lista los .tscn de una carpeta (en un export aparecen como .tscn.remap)
func _buscar_escenas(carpeta: String) -> Array[String]:
	var escenas: Array[String] = []
	for archivo in DirAccess.get_files_at(carpeta):
		var limpio := archivo.trim_suffix(".remap")
		if limpio.ends_with(".tscn"):
			escenas.append(carpeta.path_join(limpio))
	escenas.sort()
	return escenas

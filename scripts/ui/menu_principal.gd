extends Node

# ============================================================
#  MENÚ PRINCIPAL — RENCOR
#  De fondo, un aula abandonada de noche: la luna entra por las
#  ventanas, flota polvo en la luz y afuera sopla el viento. La
#  cámara se mueve muy despacio entre los bancos (marcadores de
#  Mundo/Recorrido) y la luz de la luna cambia un poco, como si
#  pasaran nubes.
#  Encima, el título y las opciones como en los créditos de una
#  película: texto a la izquierda, sin cajas (estilo.gd).
#  La interfaz se arma por código para que escale con la pantalla.
# ============================================================

const Estilo = preload("res://scripts/ui/estilo.gd")
const PanelOpciones = preload("res://scripts/ui/panel_opciones.gd")

const ESCENA_INICIO := "res://scenes/levels/oficina.tscn"
const SEGUNDOS_RECORRIDO := 90.0     # ida y vuelta de la cámara
const VOLUMEN_VIENTO := -15.0        # dB

@onready var camara: Camera3D = $Mundo/Camara
@onready var luna: DirectionalLight3D = $Mundo/Luna
@onready var viento: AudioStreamPlayer = $Mundo/Viento
@onready var interfaz: CanvasLayer = $Interfaz
@onready var desde_a: Node3D = $Mundo/Recorrido/DesdeA
@onready var desde_b: Node3D = $Mundo/Recorrido/DesdeB
@onready var mira_a: Node3D = $Mundo/Recorrido/MiraA
@onready var mira_b: Node3D = $Mundo/Recorrido/MiraB

var titulo: Label
var lista: VBoxContainer
var panel_opciones
var fundido: ColorRect
var btn_jugar: Button
var btn_opciones: Button
var btn_salir: Button

var _t := 0.0
var _energia_luna := 1.5
var _en_intro := true
var _saliendo := false
var _tween_intro: Tween


func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_energia_luna = luna.light_energy
	_preparar_aula()
	_construir_interfaz()
	get_viewport().size_changed.connect(_ajustar)
	_ajustar()
	_aplicar_camara()
	_intro()


# ----------------------------------------------------------
#  El aula
# ----------------------------------------------------------
func _preparar_aula() -> void:
	for m: MeshInstance3D in $Mundo/Aula.find_children("*", "MeshInstance3D", true, false):
		if "glass" in String(m.name):
			# Vidrio sucio con la noche detrás: apenas más claro que la pared
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var vidrio := StandardMaterial3D.new()
			vidrio.albedo_color = Color(0.1, 0.12, 0.16)
			vidrio.roughness = 0.25
			vidrio.emission_enabled = true
			vidrio.emission = Color(0.11, 0.13, 0.18)
			m.material_override = vidrio


func _process(delta: float) -> void:
	_t += delta
	_aplicar_camara()
	# Nubes que pasan delante de la luna
	var nubes := 0.9 + 0.07 * sin(_t * TAU / 23.0) + 0.05 * sin(_t * TAU / 37.0 + 1.7)
	luna.light_energy = _energia_luna * nubes


# Ida y vuelta muy lenta entre A y B, con un vaivén mínimo (cámara en mano)
func _aplicar_camara() -> void:
	var k := 0.5 - 0.5 * cos(_t * TAU / SEGUNDOS_RECORRIDO)
	var desde := desde_a.global_position.lerp(desde_b.global_position, k)
	var mira := mira_a.global_position.lerp(mira_b.global_position, k)
	desde.y += 0.006 * sin(_t * TAU / 4.5)
	camara.look_at_from_position(desde, mira)
	var vaiven := Vector3(sin(_t * 0.41 + 0.3) * 0.18 + sin(_t * 1.1) * 0.05,
		sin(_t * 0.33 + 1.1) * 0.25 + sin(_t * 0.9 + 0.4) * 0.05,
		sin(_t * 0.27 + 2.0) * 0.15)
	camara.rotate_object_local(Vector3.RIGHT, deg_to_rad(vaiven.x))
	camara.rotate_object_local(Vector3.UP, deg_to_rad(vaiven.y))
	camara.rotate_object_local(Vector3.FORWARD, deg_to_rad(vaiven.z))


# ----------------------------------------------------------
#  Interfaz
# ----------------------------------------------------------
func _construir_interfaz() -> void:
	interfaz.add_child(Estilo.velo(0.75))

	titulo = Label.new()
	titulo.name = "Titulo"
	titulo.text = "RENCOR"
	interfaz.add_child(titulo)

	lista = VBoxContainer.new()
	lista.name = "Lista"
	interfaz.add_child(lista)
	btn_jugar = _agregar_opcion("Nueva partida", _on_jugar)
	btn_opciones = _agregar_opcion("Opciones", _abrir_opciones)
	btn_salir = _agregar_opcion("Salir", _on_salir)
	# "Continuar" vuelve cuando haya partidas guardadas

	panel_opciones = PanelOpciones.new()
	panel_opciones.visible = false
	panel_opciones.volver.connect(_cerrar_opciones)
	interfaz.add_child(panel_opciones)

	fundido = ColorRect.new()
	fundido.name = "Fundido"
	fundido.color = Color.BLACK
	fundido.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundido.mouse_filter = Control.MOUSE_FILTER_IGNORE
	interfaz.add_child(fundido)


func _agregar_opcion(texto: String, accion: Callable) -> Button:
	var b := Estilo.opcion(texto)
	b.pressed.connect(accion)
	lista.add_child(b)
	return b


# Tamaños y posiciones según la pantalla (pensado para 1080 de alto)
func _ajustar() -> void:
	var tam := get_viewport().get_visible_rect().size
	var s := Estilo.escala(get_viewport())
	var izquierda := roundf(tam.x * 0.085)

	var t_titulo := roundi(128 * s)
	Estilo.texto(titulo, t_titulo, Color(0.88, 0.87, 0.84), 300, roundi(t_titulo * 0.24), true)
	titulo.position = Vector2(izquierda - t_titulo * 0.04, tam.y * 0.26)
	titulo.size = Vector2.ZERO

	var t_opcion := roundi(27 * s)
	lista.add_theme_constant_override("separation", roundi(6 * s))
	for b in [btn_jugar, btn_opciones, btn_salir]:
		Estilo.tamano_opcion(b, t_opcion)
	panel_opciones.ajustar(s)
	# La raya de las opciones queda a la izquierda del margen; el texto, alineado con el título
	for contenedor in [lista, panel_opciones]:
		contenedor.position = Vector2(izquierda - roundf(t_opcion * 1.25), tam.y * 0.26 + t_titulo * 1.55)


# ----------------------------------------------------------
#  Entrada: negro → aparece el aula → el título → las opciones
# ----------------------------------------------------------
func _intro() -> void:
	titulo.modulate.a = 0.0
	lista.modulate.a = 0.0
	fundido.modulate.a = 1.0
	viento.volume_db = -60.0
	viento.arrancar()
	_tween_intro = create_tween().set_parallel()
	_tween_intro.tween_property(viento, "volume_db", VOLUMEN_VIENTO, 3.0).set_ease(Tween.EASE_OUT)
	_tween_intro.tween_property(fundido, "modulate:a", 0.0, 3.2).set_delay(0.4).set_trans(Tween.TRANS_SINE)
	_tween_intro.tween_property(titulo, "modulate:a", 1.0, 2.4).set_delay(1.6).set_trans(Tween.TRANS_SINE)
	_tween_intro.tween_property(lista, "modulate:a", 1.0, 1.2).set_delay(3.2)
	_tween_intro.chain().tween_callback(_fin_intro)


func _fin_intro() -> void:
	_en_intro = false
	if not _saliendo:
		btn_jugar.grab_focus()


# Cualquier tecla o clic durante la entrada la salta
func _input(event: InputEvent) -> void:
	if not _en_intro or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton:
		if _tween_intro and _tween_intro.is_valid():
			_tween_intro.kill()
		fundido.modulate.a = 0.0
		titulo.modulate.a = 1.0
		lista.modulate.a = 1.0
		viento.volume_db = VOLUMEN_VIENTO
		_fin_intro()
		get_viewport().set_input_as_handled()


# ----------------------------------------------------------
#  Opciones del menú
# ----------------------------------------------------------
func _on_jugar() -> void:
	if _saliendo:
		return
	_saliendo = true
	GameManager.has_flashlight = false          # partida nueva
	Dialogos.reiniciar()                        # las conversaciones vuelven a estar sin ver
	await _salir_a_negro(1.4)
	Cargador.cambiar_escena(ESCENA_INICIO)


func _on_salir() -> void:
	if _saliendo:
		return
	_saliendo = true
	await _salir_a_negro(0.9)
	get_tree().quit()


func _salir_a_negro(segundos: float) -> void:
	fundido.mouse_filter = Control.MOUSE_FILTER_STOP     # nada más se puede tocar
	var tween := create_tween().set_parallel()
	tween.tween_property(fundido, "modulate:a", 1.0, segundos).set_trans(Tween.TRANS_SINE)
	tween.tween_property(viento, "volume_db", -60.0, segundos)
	await tween.finished


func _abrir_opciones() -> void:
	await _cambiar_panel(lista, panel_opciones)
	panel_opciones.enfocar()


func _cerrar_opciones() -> void:
	await _cambiar_panel(panel_opciones, lista)
	btn_opciones.grab_focus()


func _cambiar_panel(sale: Control, entra: Control) -> void:
	var tween := create_tween()
	tween.tween_property(sale, "modulate:a", 0.0, 0.2)
	await tween.finished
	sale.visible = false
	entra.modulate.a = 0.0
	entra.visible = true
	tween = create_tween()
	tween.tween_property(entra, "modulate:a", 1.0, 0.3)

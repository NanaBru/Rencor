extends Control

# ============================================================
#  MENÚ PRINCIPAL — RENCOR
# ============================================================

@onready var btn_jugar      : Button = $VBoxContainer/BtnJugar
@onready var btn_continuar  : Button = $VBoxContainer/BtnContinuar
@onready var btn_opciones   : Button = $VBoxContainer/BtnOpciones
@onready var btn_salir      : Button = $VBoxContainer/BtnSalir
@onready var titulo         : Label  = $Titulo
@onready var subtitulo      : Label  = $Subtitulo
@onready var fade_rect      : ColorRect = $FadeRect
@onready var parpadeo_timer : Timer  = $ParpadeoTimer
@onready var panel_opciones : Control = $PanelOpciones
@onready var slider_vol     : HSlider = $PanelOpciones/VBox/SliderVolumen
@onready var slider_sens    : HSlider = $PanelOpciones/VBox/SliderSensibilidad
@onready var btn_cerrar_op  : Button  = $PanelOpciones/VBox/BtnCerrar

# Escena inicial (primera vez) o de continuación
const ESCENA_INICIO    := "res://scenes/levels/estacion_de_tren.tscn"

var parpadeo_visible := true

func _ready() -> void:
	# Aseguramos el mouse visible
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	# Fade de entrada
	fade_rect.modulate.a = 1.0
	_fade_in(1.2)

	# Animación título
	titulo.modulate.a = 0.0
	var tw = create_tween()
	tw.tween_property(titulo, "modulate:a", 1.0, 1.8)

	# Parpadeo del subtítulo
	parpadeo_timer.timeout.connect(_on_parpadeo)
	parpadeo_timer.start()

	# Botones
	btn_jugar.pressed.connect(_on_jugar)
	btn_continuar.pressed.connect(_on_continuar)
	btn_opciones.pressed.connect(_on_opciones)
	btn_salir.pressed.connect(_on_salir)
	btn_cerrar_op.pressed.connect(_on_cerrar_opciones)

	# Panel opciones oculto al inicio
	panel_opciones.visible = false

	# Sliders — valores por defecto
	slider_vol.value  = AudioServer.get_bus_volume_db(0)
	slider_sens.value = 0.001
	slider_vol.value_changed.connect(_on_vol_changed)
	slider_sens.value_changed.connect(_on_sens_changed)


# ----------------------------------------------------------
#  Botones principales
# ----------------------------------------------------------
func _on_jugar() -> void:
	GameManager.has_flashlight = false          # reset estado
	await _fade_out(0.6)
	get_tree().change_scene_to_file(ESCENA_INICIO)


func _on_continuar() -> void:
	# Si hay save-file en el futuro se usará aquí.
	# Por ahora redirige igual que Jugar.
	await _fade_out(0.6)
	get_tree().change_scene_to_file(ESCENA_INICIO)


func _on_opciones() -> void:
	panel_opciones.visible = true
	var tw = create_tween()
	tw.tween_property(panel_opciones, "modulate:a", 1.0, 0.3)


func _on_cerrar_opciones() -> void:
	var tw = create_tween()
	tw.tween_property(panel_opciones, "modulate:a", 0.0, 0.25)
	await tw.finished
	panel_opciones.visible = false


func _on_salir() -> void:
	await _fade_out(0.5)
	get_tree().quit()


# ----------------------------------------------------------
#  Opciones
# ----------------------------------------------------------
func _on_vol_changed(value: float) -> void:
	AudioServer.set_bus_volume_db(0, value)


func _on_sens_changed(value: float) -> void:
	# Guardamos en GameManager para que el jugador lo lea
	GameManager.mouse_sensitivity = value


# ----------------------------------------------------------
#  Parpadeo subtítulo
# ----------------------------------------------------------
func _on_parpadeo() -> void:
	parpadeo_visible = !parpadeo_visible
	subtitulo.modulate.a = 1.0 if parpadeo_visible else 0.0


# ----------------------------------------------------------
#  Fades internos
# ----------------------------------------------------------
func _fade_in(dur := 0.5) -> void:
	var tw = create_tween()
	tw.tween_property(fade_rect, "modulate:a", 0.0, dur)
	await tw.finished


func _fade_out(dur := 0.5) -> Signal:
	var tw = create_tween()
	tw.tween_property(fade_rect, "modulate:a", 1.0, dur)
	await tw.finished
	return tw.finished

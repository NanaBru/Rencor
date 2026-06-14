extends CanvasLayer

# ============================================================
#  MENÚ DE PAUSA — RENCOR
#  Se instancia desde jugador.gd al presionar ESC
# ============================================================

@onready var panel_pausa    : Control  = $PanelPausa
@onready var panel_opciones : Control  = $PanelOpciones
@onready var btn_reanudar   : Button   = $PanelPausa/VBox/BtnReanudar
@onready var btn_opciones   : Button   = $PanelPausa/VBox/BtnOpciones
@onready var btn_menu       : Button   = $PanelPausa/VBox/BtnMenu
@onready var btn_salir      : Button   = $PanelPausa/VBox/BtnSalir
@onready var slider_vol     : HSlider  = $PanelOpciones/VBox/SliderVolumen
@onready var slider_sens    : HSlider  = $PanelOpciones/VBox/SliderSensibilidad
@onready var btn_cerrar_op  : Button   = $PanelOpciones/VBox/BtnCerrar
@onready var fade_rect      : ColorRect = $FadeRect

const ESCENA_MENU := "res://scenes/ui/menu_principal.tscn"

signal on_resume

func _ready() -> void:
	panel_opciones.visible = false
	panel_opciones.modulate.a = 0.0

	# Inicializar sliders con valores actuales
	slider_vol.value  = AudioServer.get_bus_volume_db(0)
	slider_sens.value = GameManager.mouse_sensitivity

	# Conectar botones
	btn_reanudar.pressed.connect(reanudar)
	btn_opciones.pressed.connect(_abrir_opciones)
	btn_menu.pressed.connect(_ir_al_menu)
	btn_salir.pressed.connect(_salir)
	btn_cerrar_op.pressed.connect(_cerrar_opciones)
	slider_vol.value_changed.connect(_on_vol_changed)
	slider_sens.value_changed.connect(_on_sens_changed)

	# Animación de entrada
	panel_pausa.modulate.a = 0.0
	var tw = create_tween()
	tw.tween_property(panel_pausa, "modulate:a", 1.0, 0.25)


# ----------------------------------------------------------
#  Reanudar
# ----------------------------------------------------------
func reanudar() -> void:
	var tw = create_tween()
	tw.tween_property(panel_pausa, "modulate:a", 0.0, 0.2)
	await tw.finished
	get_tree().paused = false
	emit_signal("on_resume")
	queue_free()


# ----------------------------------------------------------
#  Opciones
# ----------------------------------------------------------
func _abrir_opciones() -> void:
	panel_opciones.visible = true
	var tw = create_tween()
	tw.tween_property(panel_opciones, "modulate:a", 1.0, 0.25)


func _cerrar_opciones() -> void:
	var tw = create_tween()
	tw.tween_property(panel_opciones, "modulate:a", 0.0, 0.2)
	await tw.finished
	panel_opciones.visible = false


func _on_vol_changed(value: float) -> void:
	AudioServer.set_bus_volume_db(0, value)


func _on_sens_changed(value: float) -> void:
	GameManager.mouse_sensitivity = value


# ----------------------------------------------------------
#  Ir al Menú Principal
# ----------------------------------------------------------
func _ir_al_menu() -> void:
	var tw = create_tween()
	tw.tween_property(fade_rect, "modulate:a", 1.0, 0.5)
	await tw.finished
	get_tree().paused = false
	GameManager.has_flashlight = false
	get_tree().change_scene_to_file(ESCENA_MENU)


# ----------------------------------------------------------
#  Salir del juego
# ----------------------------------------------------------
func _salir() -> void:
	var tw = create_tween()
	tw.tween_property(fade_rect, "modulate:a", 1.0, 0.4)
	await tw.finished
	get_tree().paused = false
	get_tree().quit()

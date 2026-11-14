extends Node3D

# ============================================================
#  PRUEBA DE DIÁLOGOS (scenes/pruebas/prueba_dialogos.tscn)
#  Reproduce cualquier conversación de dialogos/guion.json con
#  Lucas parado enfrente. También tiene un teléfono (disparador
#  "interactuar") y una zona marcada en el piso (disparador "zona").
#
#  Tab / Shift+Tab   elegir conversación
#  Enter             empezarla        Retroceso   cortarla
#  L                 Lucas camina de un lado a otro (para probar que lo sigue la vista)
#  T / Y             temblor de cámara / vista nublada
#  I                 cambia el idioma (es / en)
# ============================================================

const REPOSO := Gestos.REPOSO
const CAMINAR := "loco/caminar_adelante"
const VELOCIDAD_LUCAS := 1.1

@onready var lucas: Node3D = $Lucas
@onready var jugador = $Jugador

var ids: Array[String] = []
var indice := 0
var ultimo_evento := "—"
var caminando := false
var destino_x := 3.0
var ayuda: Label
var anim: AnimationPlayer


func _ready() -> void:
	Dialogos.reiniciar()
	Gestos.preparar(lucas, preload("res://models/animaciones/locomocion_lucas.res"))
	Dialogos.registrar_personaje("lucas", lucas, REPOSO)
	Dialogos.evento.connect(_al_evento)
	ids = Dialogos.lista_conversaciones()
	indice = maxi(ids.find("casa_llega_lucas"), 0)

	var encontrados := lucas.find_children("*", "AnimationPlayer", true, false)
	if not encontrados.is_empty():
		anim = encontrados[0] as AnimationPlayer
		if anim.has_animation(CAMINAR):
			anim.get_animation(CAMINAR).loop_mode = Animation.LOOP_LINEAR

	var capa := CanvasLayer.new()
	add_child(capa)
	ayuda = Label.new()
	ayuda.position = Vector2(16, 110)   # debajo del contador de FPS
	ayuda.add_theme_font_size_override("font_size", 14)
	ayuda.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85, 0.85))
	ayuda.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	ayuda.add_theme_constant_override("shadow_offset_y", 1)
	capa.add_child(ayuda)


func _unhandled_input(event: InputEvent) -> void:
	var tecla := event as InputEventKey
	if tecla == null or not tecla.pressed or tecla.echo:
		return
	match tecla.physical_keycode:
		KEY_TAB:
			indice = wrapi(indice + (-1 if tecla.shift_pressed else 1), 0, ids.size())
		KEY_ENTER, KEY_KP_ENTER:
			Dialogos.reiniciar()
			Dialogos.iniciar(ids[indice])
		KEY_BACKSPACE:
			Dialogos.detener()
		KEY_L:
			_caminar(not caminando)
		KEY_T:
			jugador.temblar(2.0, 0.5)
		KEY_Y:
			jugador.vista_nublada(2.0)
		KEY_I:
			Dialogos.idioma = "en" if Dialogos.idioma == "es" else "es"
		_:
			return
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_mover_lucas(delta)
	ayuda.text = "PRUEBA DE DIÁLOGOS\n" \
		+ "Conversación: %s   [%s]   (Tab elige, Enter empieza, Retroceso corta)\n" % [ids[indice], Dialogos.disparador_de(ids[indice])] \
		+ "En curso: %s   cámara: %s   idioma: %s\n" % [Dialogos.activa if Dialogos.esta_activa() else "—", jugador.modo_camara, Dialogos.idioma] \
		+ "Último evento: %s\n" % ultimo_evento \
		+ "L Lucas camina   T temblor   Y vista nublada   I idioma\n" \
		+ "Teléfono en la mesa (E) · zona marcada en el piso a la derecha"


# Los eventos que en el juego maneja cada escena: acá solo se muestran.
# lucas_accion sirve para probar retener()/soltar(): la charla espera
# a que Lucas camine un rato.
func _al_evento(nombre: String, parametros: Dictionary) -> void:
	ultimo_evento = "%s %s" % [nombre, JSON.stringify(parametros)]
	if nombre == "lucas_accion":
		Dialogos.retener()
		_caminar(true)
		await get_tree().create_timer(1.5, false).timeout
		_caminar(false)
		Dialogos.soltar()


func _caminar(activo: bool) -> void:
	caminando = activo
	if anim == null:
		return
	var nombre := CAMINAR if activo else REPOSO
	if anim.has_animation(nombre):
		anim.play(nombre, 0.3)


# Camina entre x = -3 y x = 3; quieto, gira hacia el jugador
func _mover_lucas(delta: float) -> void:
	var direccion := Vector3.ZERO
	if caminando:
		if absf(lucas.global_position.x - destino_x) < 0.05:
			destino_x = -destino_x
		direccion = Vector3(signf(destino_x - lucas.global_position.x), 0.0, 0.0)
		lucas.global_position += direccion * VELOCIDAD_LUCAS * delta
	else:
		direccion = jugador.global_position - lucas.global_position
		direccion.y = 0.0
	if direccion.length() > 0.01:
		direccion = direccion.normalized()
		# El modelo mira hacia +Z: rotar en Y lleva +Z a (sen, 0, cos)
		var angulo := atan2(direccion.x, direccion.z)
		lucas.rotation.y = lerp_angle(lucas.rotation.y, angulo, 1.0 - exp(-6.0 * delta))

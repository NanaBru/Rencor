extends Control

# ============================================================
#  CRÉDITOS — después de RENCOR (escuela_por_dentro.gd).
#  Fondo negro, el piano bajito (piano.gd) y la lista subiendo
#  despacio. Al terminar, sin aviso, la escena post-créditos: Lucas
#  en el tren (tren.gd, modo POSTCREDITOS).
#  La lista sale de docs/creditos.md; la misma va en CREDITOS.txt.
#  Con E, Esc o clic se adelanta.
# ============================================================

const FUENTE := preload("res://ui/fuentes/CormorantGaramond.ttf")
const ESCENA_TREN := "res://scenes/levels/tren.tscn"
const VELOCIDAD := 38.0          # píxeles por segundo

# [tamaño, texto]; tamaño 0 = espacio
const LINEAS := [
	[64, "RENCOR"],
	[0, ""],
	[26, "Música"],
	[22, "Piano: hecho para el juego"],
	[0, ""],
	[26, "Captura de movimiento"],
	[22, "The 100STYLE Dataset — Ian Mason (CC BY 4.0)"],
	[0, ""],
	[26, "Personajes"],
	[22, "Hechos con MakeHuman y MPFB (recursos CC0)"],
	[0, ""],
	[26, "Modelos 3D (CC BY 4.0, sketchfab.com)"],
	[20, "\"[Horror game] Flashlight\" — Oskar \"K1TT3N\" Adamczyk"],
	[20, "\"Japanese Shop 3\" y \"Japanese Shop 2\" — Christian Camelo"],
	[20, "\"Low Poly Shop\" — Samad.Ahmed"],
	[20, "\"Chicago buildings\" — 99.Miles"],
	[20, "\"Old soviet police fence\" — Mikhail Maksimov"],
	[20, "\"Containment Fence\" — mateusaraujoon"],
	[20, "\"Street Lamp\" — Krayton Gaming"],
	[20, "\"High School\" — SINNIK"],
	[20, "\"Toilet 2\", \"Locker room\", \"Room 2\", \"Subway station\" — Pasha"],
	[20, "\"Building Lobby after hours\" — jimbogies"],
	[20, "\"Worn Steel Door\" — Maycho"],
	[20, "\"Old abandoned classroom\" — Rixael"],
	[20, "\"abandoned school\" — JxTan"],
	[20, "\"Metro\" — Elbolillo"],
	[18, "Modificados para el juego. creativecommons.org/licenses/by/4.0"],
	[0, ""],
	[26, "Tipografías"],
	[20, "Cormorant Garamond, Source Sans 3 (SIL OFL 1.1)"],
	[20, "Permanent Marker (Apache 2.0)"],
	[0, ""],
	[26, "Sonido"],
	[20, "Viento, respiración, tren, madera y piano: generados por el juego"],
	[0, ""],
	[22, "Hecho con Godot Engine"],
	[0, ""],
	[0, ""],
	[22, "Gracias por jugar."],
]

var _lista: VBoxContainer
var _piano: PianoCarta
var _terminando := false


func _ready() -> void:
	var fondo := ColorRect.new()
	fondo.color = Color.BLACK
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	_lista = VBoxContainer.new()
	_lista.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_lista.add_theme_constant_override("separation", 10)
	add_child(_lista)
	for l in LINEAS:
		if l[0] == 0:
			var hueco := Control.new()
			hueco.custom_minimum_size = Vector2(0, 46)
			_lista.add_child(hueco)
			continue
		var e := Label.new()
		e.text = l[1]
		e.add_theme_font_override("font", FUENTE)
		e.add_theme_font_size_override("font_size", l[0])
		var claro := 0.82 if l[0] >= 26 else 0.6
		e.add_theme_color_override("font_color", Color(claro, claro * 0.98, claro * 0.95))
		e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		e.size_flags_horizontal = Control.SIZE_FILL
		_lista.add_child(e)
	await get_tree().process_frame
	_lista.position.y = get_viewport_rect().size.y + 40
	Dialogos.quitar_fundido(0.0)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	_piano = PianoCarta.new()
	add_child(_piano)
	_piano.entrar(0.22, 3.0)


func _process(delta: float) -> void:
	if _lista == null:
		return
	_lista.position.y -= VELOCIDAD * delta
	if _lista.position.y + _lista.size.y < -40 and not _terminando:
		_terminar()


func _unhandled_input(event: InputEvent) -> void:
	if _terminando:
		return
	if (event is InputEventKey and event.pressed and event.keycode in [KEY_E, KEY_ESCAPE, KEY_ENTER, KEY_SPACE]) \
			or (event is InputEventMouseButton and event.pressed):
		_terminar()


func _terminar() -> void:
	_terminando = true
	_piano.apagar(3.0)
	var t := create_tween()
	t.tween_property(_lista, "modulate:a", 0.0, 2.0)
	await t.finished
	# negro y silencio un rato: el post-créditos aparece solo, sin aviso
	await get_tree().create_timer(3.5, false).timeout
	Engine.set_meta("rencor_postcreditos", true)
	Cargador.cambiar_escena(ESCENA_TREN)

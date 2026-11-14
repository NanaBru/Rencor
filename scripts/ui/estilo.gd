extends RefCounted

# ============================================================
#  ESTILO DE LA INTERFAZ — RENCOR
#  Lo comparten el menú principal, el menú de pausa y la pantalla de
#  carga. La idea es la de los créditos de una película: texto sobre
#  la imagen, sin cajas, sin brillos y sin colores fuertes. Lo que se
#  puede elegir se ve gris y se aclara al pasar el mouse, con una
#  rayita fina al costado.
#
#      const Estilo = preload("res://scripts/ui/estilo.gd")
#      var boton := Estilo.opcion("Nueva partida")
#
#  Tipografías (licencia OFL, en ui/fuentes/):
#   - Cormorant Garamond: el título.
#   - Source Sans 3: todo lo demás (también es la fuente por defecto
#     del proyecto: Project Settings → GUI → Theme → Custom Font).
#  Los tamaños se calculan con el alto de la pantalla (escala()),
#  porque el proyecto no escala la interfaz solo.
# ============================================================

const SERIF := preload("res://ui/fuentes/CormorantGaramond.ttf")
const SANS := preload("res://ui/fuentes/SourceSans3.ttf")

const COLOR_TEXTO := Color(0.86, 0.86, 0.83)
const COLOR_APAGADO := Color(0.56, 0.57, 0.56)
const COLOR_TENUE := Color(0.42, 0.43, 0.43)
const COLOR_ACTIVO := Color(0.96, 0.95, 0.92)
const COLOR_SOMBRA := Color(0, 0, 0, 0.55)

static var _grabber: Texture2D


## 1 en una pantalla de 1080 de alto (las medidas de acá están pensadas para esa altura).
static func escala(viewport: Viewport) -> float:
	return viewport.get_visible_rect().size.y / 1080.0


## Una variante de la tipografía: peso (300 fina, 400 normal, 600 semi negrita) y
## espacio extra entre letras en píxeles.
static func fuente(serif: bool, peso: int, espaciado := 0) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = SERIF if serif else SANS
	var ts := TextServerManager.get_primary_interface()
	f.variation_opentype = {ts.name_to_tag("wght"): peso}
	f.spacing_glyph = espaciado
	return f


## Texto común: fuente, tamaño, color y una sombra suave para que se lea sobre la imagen.
static func texto(label: Label, tam: int, color := COLOR_TEXTO, peso := 400, espaciado := 0, serif := false) -> void:
	label.add_theme_font_override("font", fuente(serif, peso, espaciado))
	label.add_theme_font_size_override("font_size", tam)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", COLOR_SOMBRA)
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y", maxi(roundi(tam * 0.06), 1))
	label.add_theme_constant_override("shadow_outline_size", maxi(roundi(tam * 0.25), 2))


## Una opción de menú: texto sin caja. Gris; al pasar el mouse o con el teclado se
## aclara y aparece una rayita a la izquierda.
static func opcion(texto_opcion: String) -> Button:
	var b := Button.new()
	b.text = texto_opcion
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.flat = true
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var vacio := StyleBoxEmpty.new()
	for estado in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		b.add_theme_stylebox_override(estado, vacio)
	b.add_theme_color_override("font_color", COLOR_APAGADO)
	b.add_theme_color_override("font_hover_color", COLOR_APAGADO)   # el color lo anima _resaltar
	b.add_theme_color_override("font_focus_color", COLOR_APAGADO)
	b.add_theme_color_override("font_pressed_color", COLOR_ACTIVO)
	b.add_theme_color_override("font_hover_pressed_color", COLOR_ACTIVO)
	b.add_theme_color_override("font_disabled_color", COLOR_TENUE.darkened(0.3))
	b.add_theme_color_override("font_shadow_color", COLOR_SOMBRA)

	var raya := ColorRect.new()
	raya.name = "Raya"
	raya.color = COLOR_ACTIVO
	raya.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raya.modulate.a = 0.0
	b.add_child(raya)

	# El mouse encima le da el foco: así mouse y teclado nunca resaltan dos opciones a la vez
	b.mouse_entered.connect(func(): if not b.disabled: b.grab_focus())
	b.focus_entered.connect(_resaltar.bind(b, true))
	b.focus_exited.connect(_resaltar.bind(b, false))
	b.resized.connect(_ubicar_raya.bind(b))
	b.set_meta("activo", 0.0)
	return b


## Tamaño de una opción (lo llama cada menú al cambiar la resolución)
static func tamano_opcion(b: Button, tam: int) -> void:
	b.add_theme_font_override("font", fuente(false, 400, roundi(tam * 0.06)))
	b.add_theme_font_size_override("font_size", tam)
	b.add_theme_constant_override("shadow_offset_y", maxi(roundi(tam * 0.06), 1))
	b.add_theme_constant_override("shadow_outline_size", maxi(roundi(tam * 0.25), 2))
	# El texto se corre a la derecha para dejar lugar a la raya
	var margen := StyleBoxEmpty.new()
	margen.content_margin_left = roundi(tam * 1.25)
	margen.content_margin_top = roundi(tam * 0.18)
	margen.content_margin_bottom = roundi(tam * 0.18)
	for estado in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		b.add_theme_stylebox_override(estado, margen)
	b.set_meta("tam", tam)
	_ubicar_raya(b)


static func _ubicar_raya(b: Button) -> void:
	var raya := b.get_node_or_null("Raya") as ColorRect
	if raya == null:
		return
	var tam: int = b.get_meta("tam", 24)
	var activo: float = b.get_meta("activo", 0.0)
	raya.size = Vector2(tam * 0.75 * activo, maxf(1.0, roundf(tam * 0.05)))
	raya.position = Vector2(0.0, b.size.y * 0.5 - raya.size.y * 0.5 + tam * 0.04)


static func _resaltar(b: Button, si: bool) -> void:
	if not b.is_inside_tree():
		return
	if b.has_meta("tween"):
		var anterior: Tween = b.get_meta("tween")
		if anterior and anterior.is_valid():
			anterior.kill()
	var desde: float = b.get_meta("activo", 0.0)
	var tween := b.create_tween()
	tween.tween_method(func(v: float):
		b.set_meta("activo", v)
		var c := COLOR_APAGADO.lerp(COLOR_ACTIVO, v)
		b.add_theme_color_override("font_color", c)
		b.add_theme_color_override("font_hover_color", c)
		b.add_theme_color_override("font_focus_color", c)
		var raya := b.get_node_or_null("Raya") as ColorRect
		if raya:
			raya.modulate.a = v
		_ubicar_raya(b),
		desde, 1.0 if si else 0.0, 0.18 if si else 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	b.set_meta("tween", tween)


## Slider fino: una línea y un punto chico, sin cajas.
static func slider(s: HSlider, alto: int) -> void:
	var linea := StyleBoxFlat.new()
	linea.bg_color = Color(1, 1, 1, 0.16)
	linea.content_margin_top = maxf(1.0, alto * 0.06)
	linea.content_margin_bottom = maxf(1.0, alto * 0.06)
	var lleno := StyleBoxFlat.new()
	lleno.bg_color = Color(COLOR_TEXTO, 0.7)
	lleno.content_margin_top = linea.content_margin_top
	lleno.content_margin_bottom = linea.content_margin_bottom
	s.add_theme_stylebox_override("slider", linea)
	s.add_theme_stylebox_override("grabber_area", lleno)
	s.add_theme_stylebox_override("grabber_area_highlight", lleno)
	s.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var punto := _punto()
	s.add_theme_icon_override("grabber", punto)
	s.add_theme_icon_override("grabber_highlight", punto)
	s.add_theme_icon_override("grabber_disabled", punto)
	s.custom_minimum_size.y = alto


# Un círculo chico con el borde suavizado, para el slider
static func _punto() -> Texture2D:
	if _grabber:
		return _grabber
	var lado := 14
	var imagen := Image.create(lado, lado, false, Image.FORMAT_RGBA8)
	var centro := (lado - 1) * 0.5
	for y in lado:
		for x in lado:
			var d := Vector2(x - centro, y - centro).length()
			var a := clampf(centro - 1.0 - d + 1.0, 0.0, 1.0)
			imagen.set_pixel(x, y, Color(COLOR_ACTIVO, a))
	_grabber = ImageTexture.create_from_image(imagen)
	return _grabber


## Velo de película para poner encima de la imagen: viñeta suave y grano muy leve.
const SHADER_VELO := """
shader_type canvas_item;

uniform float vineta : hint_range(0.0, 1.0) = 0.55;
uniform float grano : hint_range(0.0, 0.2) = 0.035;
uniform float oscuro_izquierda : hint_range(0.0, 1.0) = 0.0;   // para que se lea el texto

// Ruido sin patrones (hash de Dave Hoskins); con sin() aparecían diagonales
float azar(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 p = UV - 0.5;
	p.x *= SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float borde = smoothstep(0.35, 1.05, length(p) * 1.25) * vineta;
	float izquierda = (1.0 - smoothstep(0.0, 0.62, UV.x)) * oscuro_izquierda;
	float alfa = clamp(borde + izquierda * 0.75, 0.0, 1.0);
	// Grano: puntitos claros y oscuros que cambian 24 veces por segundo, como la película
	float cuadro = mod(floor(TIME * 24.0), 512.0);
	float g = azar(floor(FRAGCOORD.xy / 1.5) + vec2(cuadro * 37.0, cuadro * 11.0)) - 0.5;
	float fuerza = abs(g) * grano * 2.0;
	// Resultado = imagen oscurecida por la viñeta + el grano encima
	float a = alfa + fuerza * (1.0 - alfa);
	COLOR = vec4(vec3(step(0.0, g)) * fuerza / max(a, 0.0001), a);
}
"""


static func velo(oscuro_izquierda := 0.0) -> ColorRect:
	var r := ColorRect.new()
	r.name = "Velo"
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = SHADER_VELO
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("oscuro_izquierda", oscuro_izquierda)
	r.material = material
	return r

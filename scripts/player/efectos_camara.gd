extends Node

# ============================================================
#  EFECTOS DE CÁMARA del jugador para escenas guionadas.
#  Lo crea jugador.gd en _ready. El jugador suma `rotacion` y
#  `desplazamiento` a la cámara en cada frame.
#
#  - temblar(segundos, fuerza): temblor suave (fuerza 1 ≈ 2°).
#  - vista_nublada(segundos): la vista se oscurece desde los bordes,
#    como al pararse de golpe, con un temblor leve.
#  - apertura_ojos / desenfoque: párpados y vista dormida (despertar).
#    1 y 0 = ojos abiertos y vista nítida (no se dibuja nada).
# ============================================================

const GRADOS_POR_FUERZA := 2.0
const METROS_POR_FUERZA := 0.012

const SHADER_VINETA := """
shader_type canvas_item;

uniform float intensidad : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 p = UV - 0.5;
	p.x *= SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x * 0.8;   // óvalo suave, no un círculo de mira
	float d = length(p);
	// Degradé largo: los bordes se oscurecen sin que se note un contorno
	float borde = smoothstep(mix(0.9, 0.05, intensidad), mix(1.3, 0.95, intensidad), d);
	borde = borde * borde * (3.0 - 2.0 * borde);
	COLOR = vec4(0.0, 0.0, 0.0, clamp(borde * 0.97 + intensidad * 0.3, 0.0, 1.0));
}
"""

# Párpados: se cierran desde arriba y desde abajo con el borde blando y un poco
# curvo (más cerrados a los costados). Con la vista dormida, todo se ve borroso.
const SHADER_OJOS := """
shader_type canvas_item;

uniform sampler2D pantalla : hint_screen_texture, filter_linear;
uniform float apertura : hint_range(0.0, 1.0) = 1.0;
uniform float desenfoque : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec3 color = texture(pantalla, SCREEN_UV).rgb;
	if (desenfoque > 0.001) {
		float aspecto = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
		float radio = desenfoque * 0.014;
		vec3 suma = color;
		for (int i = 0; i < 16; i++) {
			float ang = float(i) * 2.39996;            // ángulo de oro: muestras repartidas
			float r = sqrt((float(i) + 0.5) / 16.0) * radio;
			suma += texture(pantalla, SCREEN_UV + vec2(cos(ang), sin(ang) * aspecto) * r).rgb;
		}
		color = suma / 17.0;
	}
	float x = UV.x * 2.0 - 1.0;
	float y = abs(UV.y * 2.0 - 1.0);                   // 0 en el medio, 1 arriba y abajo
	float abierto = mix(-0.25, 1.35, apertura) * (1.0 - 0.22 * x * x);
	float parpado = smoothstep(abierto - 0.32, abierto + 0.03, y);
	// Con los ojos casi cerrados, lo poco que se ve está más oscuro
	color *= 1.0 - 0.5 * (1.0 - smoothstep(0.0, 0.75, apertura));
	COLOR = vec4(color * (1.0 - parpado), 1.0);
}
"""

var rotacion := Vector3.ZERO
var desplazamiento := Vector3.ZERO
var vibracion := 0.0          # vibración continua (tren en marcha); 0 = nada, ~0.1 = vagón
var apertura_ojos := 1.0:     # 0 = ojos cerrados (negro), 1 = abiertos
	set(valor):
		apertura_ojos = clampf(valor, 0.0, 1.0)
		_actualizar_ojos()
var desenfoque := 0.0:        # 0 = nítido, 1 = muy borroso (recién despierto)
	set(valor):
		desenfoque = clampf(valor, 0.0, 1.0)
		_actualizar_ojos()

var _vineta: ColorRect
var _ojos: ColorRect
var _material_ojos: ShaderMaterial
var _material: ShaderMaterial
var _tween_vineta: Tween
var _temblor_total := 0.0
var _temblor_restante := 0.0
var _temblor_fuerza := 0.0
var _t := 0.0


## Crea la viñeta en la capa del HUD, justo debajo del rect de fundido.
func preparar(capa: CanvasLayer, debajo_de: Control) -> void:
	var shader := Shader.new()
	shader.code = SHADER_VINETA
	_material = ShaderMaterial.new()
	_material.shader = shader
	_material.set_shader_parameter("intensidad", 0.0)
	_vineta = ColorRect.new()
	_vineta.material = _material
	_vineta.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vineta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vineta.visible = false
	capa.add_child(_vineta)
	if debajo_de:
		capa.move_child(_vineta, debajo_de.get_index())

	var shader_ojos := Shader.new()
	shader_ojos.code = SHADER_OJOS
	_material_ojos = ShaderMaterial.new()
	_material_ojos.shader = shader_ojos
	_ojos = ColorRect.new()
	_ojos.name = "Parpados"
	_ojos.material = _material_ojos
	_ojos.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ojos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(_ojos)
	if debajo_de:
		capa.move_child(_ojos, debajo_de.get_index())
	_actualizar_ojos()


func _actualizar_ojos() -> void:
	if _ojos == null:
		return
	_material_ojos.set_shader_parameter("apertura", apertura_ojos)
	_material_ojos.set_shader_parameter("desenfoque", desenfoque)
	# Abiertos y nítidos no se dibuja (copiar la pantalla cada frame cuesta)
	_ojos.visible = apertura_ojos < 0.999 or desenfoque > 0.001


func temblar(segundos: float, fuerza: float) -> void:
	# Si ya está temblando, se queda con el más fuerte y el más largo
	var fuerza_actual := _temblor_fuerza * _envolvente()
	_temblor_fuerza = maxf(fuerza, fuerza_actual)
	_temblor_total = maxf(segundos, _temblor_restante)
	_temblor_restante = _temblor_total


func vista_nublada(segundos: float) -> void:
	if _vineta == null:
		return
	if _tween_vineta:
		_tween_vineta.kill()
	_vineta.visible = true
	_tween_vineta = create_tween()
	_tween_vineta.tween_method(_poner_intensidad, _intensidad(), 1.0, segundos * 0.35) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween_vineta.tween_interval(segundos * 0.2)
	_tween_vineta.tween_method(_poner_intensidad, 1.0, 0.0, segundos * 0.45) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween_vineta.tween_callback(_vineta.hide)
	temblar(segundos, 0.12)


func _process(delta: float) -> void:
	_t += delta
	rotacion = Vector3.ZERO
	desplazamiento = Vector3.ZERO

	if _temblor_restante > 0.0:
		_temblor_restante -= delta
		var fuerza := _temblor_fuerza * _envolvente()
		# Suma de senos con frecuencias que no coinciden: se siente orgánico, no a saltos
		var a := deg_to_rad(GRADOS_POR_FUERZA) * fuerza
		rotacion += Vector3(
			sin(_t * 11.0 + 1.3) * 0.6 + sin(_t * 17.0) * 0.4,
			sin(_t * 7.0 + 0.7) * 0.5 + sin(_t * 13.0 + 2.1) * 0.3,
			sin(_t * 9.0 + 0.4) * 0.4) * a
		desplazamiento += Vector3(sin(_t * 15.0), sin(_t * 19.0 + 1.0), 0.0) * fuerza * METROS_POR_FUERZA

	if vibracion > 0.0:
		# Vagón: traqueteo fino y rápido + balanceo lento de lado a lado
		var a := deg_to_rad(GRADOS_POR_FUERZA) * vibracion
		rotacion += Vector3(
			sin(_t * 23.0) * 0.15 + sin(_t * 31.0 + 0.5) * 0.1,
			sin(_t * 0.7 + 1.1) * 0.25,
			sin(_t * 0.9) * 1.0 + sin(_t * 1.7 + 0.3) * 0.4) * a
		desplazamiento += Vector3(sin(_t * 0.9 + 0.2) * 0.5, sin(_t * 27.0) * 0.25 + sin(_t * 41.0) * 0.15, 0.0) \
			* vibracion * METROS_POR_FUERZA


# Fuerza completa la primera mitad, se apaga en la segunda
func _envolvente() -> float:
	if _temblor_total <= 0.0:
		return 0.0
	return clampf(_temblor_restante / (_temblor_total * 0.5), 0.0, 1.0)

func _intensidad() -> float:
	return float(_material.get_shader_parameter("intensidad"))

func _poner_intensidad(valor: float) -> void:
	_material.set_shader_parameter("intensidad", valor)

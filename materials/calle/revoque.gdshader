// Fachada de revoque pintado, como los edificios viejos de la ciudad:
// pintura desparejamente lavada, chorreaduras de lluvia que bajan desde
// las ventanas, humedad abajo y hollín de la calle.
shader_type spatial;
#include "res://materials/calle/mundo.gdshaderinc"

uniform vec3 color_pintura : source_color = vec3(0.6, 0.55, 0.47);
uniform float suciedad : hint_range(0.0, 1.0) = 0.7;
uniform float rayas : hint_range(0.0, 1.0) = 0.5;   // buñas horizontales (cada 0,5 m) en planta baja

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 p = plano_mundo(pos_mundo, normal_mundo);
	float manchas = fbm(p * 0.35);
	float fino = fbm(p * 6.0);
	// Chorreaduras: ruido estirado hacia abajo
	float chorreado = smoothstep(0.55, 0.8, fbm(vec2(p.x * 2.2, p.y * 0.18)));
	vec3 base = color_pintura * (0.8 + 0.32 * manchas) * (0.93 + 0.1 * fino);
	base *= 1.0 - chorreado * 0.28 * suciedad;
	// Hollín y humedad cerca de la vereda
	float abajo = 1.0 - smoothstep(0.0, 1.6, pos_mundo.y);
	base *= 1.0 - abajo * (0.25 + 0.2 * fbm(p * 1.4)) * suciedad;
	// Buñas de la planta baja (de lejos se apagan)
	float buna = (1.0 - smoothstep(0.0, 0.012, abs(fract(pos_mundo.y / 0.5) - 0.5) - 0.488)) * step(pos_mundo.y, 3.2);
	buna *= detalle(vec2(pos_mundo.y), 0.01);
	base *= 1.0 - buna * 0.35 * rayas;
	ALBEDO = base;
	ROUGHNESS = 0.9;
	SPECULAR = 0.25;
}

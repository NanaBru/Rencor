// Piso de baldosas (granito o mosaico) de un edificio viejo: juntas
// oscuras, puntitos del granito, brillo gastado en el medio del paso.
// Con damero > 0 alterna dos colores, como los halls de antes.
shader_type spatial;
#include "res://materials/calle/mundo.gdshaderinc"

uniform vec3 color_a : source_color = vec3(0.52, 0.5, 0.46);
uniform vec3 color_b : source_color = vec3(0.16, 0.15, 0.14);
uniform vec3 color_junta : source_color = vec3(0.1, 0.09, 0.08);
uniform float tam = 0.3;                  // lado de la baldosa (m)
uniform float damero : hint_range(0.0, 1.0) = 0.0;
uniform float granito : hint_range(0.0, 1.0) = 0.6;
uniform float brillo : hint_range(0.0, 1.0) = 0.6;

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 p = plano_mundo(pos_mundo, normal_mundo);
	vec2 q = p / tam;
	vec2 celda = floor(q);
	vec2 f = fract(q);
	float ancho_junta = 0.012 / tam;
	float junta = (1.0 - smoothstep(0.0, ancho_junta, min(min(f.x, f.y), min(1.0 - f.x, 1.0 - f.y)))) * detalle(p, 0.012);
	float cual = mod(celda.x + celda.y, 2.0) * damero;
	vec3 base = mix(color_a, color_b, cual);
	base *= 0.92 + 0.14 * azar2(celda + 3.7);
	// Granito: puntitos claros y oscuros (solo de cerca)
	float g = azar2(floor(p * 260.0));
	float puntos = step(0.82, abs(g - 0.5) * 2.0) * granito * 0.6 * detalle(p, 0.004);
	base = mix(base, base * (g > 0.5 ? 1.35 : 0.6), puntos);
	float desgaste = fbm(p * 0.9);
	base *= 0.9 + 0.15 * desgaste;
	base = mix(base, color_junta, junta * 0.9);
	ALBEDO = base;
	ROUGHNESS = mix(mix(0.22, 0.55, desgaste), 0.9, junta) * mix(1.6, 1.0, brillo);
	SPECULAR = 0.5;
}

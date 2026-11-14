// Azulejos blancos de 15 cm (las paredes de la bajada del subte, como
// las de la estación): brillosos, con juntas grises y mugre de años.
shader_type spatial;
#include "res://materials/calle/mundo.gdshaderinc"

uniform vec3 color_azulejo : source_color = vec3(0.78, 0.8, 0.8);
uniform vec3 color_junta : source_color = vec3(0.32, 0.33, 0.33);
uniform float tam = 0.15;

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 p = plano_mundo(pos_mundo, normal_mundo);
	vec2 f = fract(p / tam);
	float junta = (1.0 - smoothstep(0.0, 0.035, min(min(f.x, f.y), min(1.0 - f.x, 1.0 - f.y)))) * detalle(p, 0.01);
	float mugre = fbm(p * 0.8);
	vec3 base = color_azulejo * (0.88 + 0.1 * azar2(floor(p / tam))) * (0.8 + 0.25 * mugre);
	base = mix(base, color_junta * (0.7 + 0.4 * mugre), junta);
	ALBEDO = base;
	ROUGHNESS = mix(0.18, 0.85, junta);
	SPECULAR = 0.6;
}

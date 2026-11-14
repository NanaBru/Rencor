// Persiana metálica de local, cerrada de noche: chapa acanalada
// horizontal, pintura gastada y óxido que baja desde las uniones.
shader_type spatial;
#include "res://materials/calle/mundo.gdshaderinc"

uniform vec3 color_chapa : source_color = vec3(0.36, 0.38, 0.37);
uniform float paso = 0.08;     // separación entre canales (m)

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 p = plano_mundo(pos_mundo, normal_mundo);
	float fino = 1.0 - smoothstep(0.15, 0.45, fwidth(pos_mundo.y) / paso);
	float onda = sin(pos_mundo.y / paso * 6.2832) * fino;
	float oxido = smoothstep(0.55, 0.8, fbm(vec2(p.x * 1.5, p.y * 0.4)));
	vec3 base = color_chapa * (0.75 + 0.3 * fbm(p * 2.0));
	base = mix(base, vec3(0.3, 0.17, 0.09), oxido * 0.7);
	base *= 0.85 + 0.15 * onda;
	ALBEDO = base;
	METALLIC = 0.5;
	ROUGHNESS = mix(0.45, 0.9, oxido);
	// Canales: la normal se inclina arriba y abajo
	vec3 n_mundo = normalize(normal_mundo + vec3(0.0, cos(pos_mundo.y / paso * 6.2832) * 0.35 * fino, 0.0));
	NORMAL = normalize((VIEW_MATRIX * vec4(n_mundo, 0.0)).xyz);
}

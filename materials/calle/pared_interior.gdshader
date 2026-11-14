// Pared de pasillo de edificio: pintura gastada arriba y un zócalo
// más oscuro y satinado abajo, con una línea que los separa.
// Manchas de humedad y mugre cerca del piso.
shader_type spatial;
#include "res://materials/calle/mundo.gdshaderinc"

uniform vec3 color_pared : source_color = vec3(0.64, 0.6, 0.52);
uniform vec3 color_zocalo : source_color = vec3(0.3, 0.26, 0.21);
uniform float piso = 0.0;              // altura del piso de este lugar (mundo)
uniform float alto_zocalo = 1.05;
uniform float mugre : hint_range(0.0, 1.0) = 0.6;

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 p = plano_mundo(pos_mundo, normal_mundo);
	float alto = pos_mundo.y - piso;
	float manchas = fbm(p * 0.6);
	float fino = fbm(p * 7.0);
	bool abajo = alto < alto_zocalo;
	vec3 base = abajo ? color_zocalo : color_pared;
	// Filete entre la pintura y el zócalo
	float filete = 1.0 - smoothstep(0.0, 0.014, abs(alto - alto_zocalo));
	base = mix(base, base * 0.5, filete);
	// Pintura vieja: tono desparejo y suciedad de manos a la altura de la cintura
	base *= mix(1.0, 0.82 + 0.3 * manchas, mugre);
	float manos = smoothstep(0.7, 1.0, alto) * (1.0 - smoothstep(1.3, 1.6, alto)) * smoothstep(0.55, 0.8, fbm(p * 1.7));
	base *= 1.0 - manos * 0.12 * mugre;
	// Humedad que sube desde el piso
	float humedad = (1.0 - smoothstep(0.0, 0.5 + 0.4 * manchas, alto)) * smoothstep(0.35, 0.7, fbm(p * 1.3 + 4.0));
	base *= 1.0 - humedad * 0.35 * mugre;
	base *= 0.94 + 0.08 * fino;
	ALBEDO = base;
	ROUGHNESS = abajo ? 0.42 + 0.2 * fino : 0.88;
	SPECULAR = abajo ? 0.5 : 0.3;
}

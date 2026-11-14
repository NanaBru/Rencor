// Ventana de noche. Apagada: vidrio oscuro que refleja la calle.
// Prendida: luz cálida detrás de una cortina (pliegues y una sombra
// que cambia según la ventana), como alguien despierto a esta hora.
shader_type spatial;
#include "res://materials/calle/mundo.gdshaderinc"

uniform float prendida : hint_range(0.0, 1.0) = 0.0;
uniform vec3 color_luz : source_color = vec3(1.0, 0.72, 0.42);
uniform float intensidad = 1.4;

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 p = plano_mundo(pos_mundo, normal_mundo);
	ALBEDO = vec3(0.025, 0.027, 0.03);
	METALLIC = 0.6;
	ROUGHNESS = 0.08;
	if (prendida > 0.0) {
		float pliegues = 0.7 + 0.3 * sin(p.x * 38.0 + fbm(p * 3.0) * 4.0);
		float sombra = smoothstep(0.25, 0.75, fbm(p * 0.9 + azar2(floor(p * 0.5)) * 9.0));
		EMISSION = color_luz * intensidad * prendida * pliegues * mix(0.45, 1.0, sombra);
	}
}

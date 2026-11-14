// Vereda porteña: baldosas "vainilla" de 20 cm con nueve panes en
// relieve, gastadas, con mugre y manchas de humedad (zonas más
// oscuras y brillosas, como después de una llovizna). De lejos el
// relieve se apaga para que no aparezca moiré.
shader_type spatial;
#include "res://materials/calle/mundo.gdshaderinc"

uniform vec3 color_cemento : source_color = vec3(0.5, 0.47, 0.42);
uniform float tam = 0.2;
uniform float humedad : hint_range(0.0, 1.0) = 0.55;

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

// Altura del relieve: nueve panes por baldosa, juntas hundidas
float relieve(vec2 p) {
	vec2 f = fract(p / tam);
	vec2 pan = fract(f * 3.0);
	float borde_pan = min(min(pan.x, pan.y), min(1.0 - pan.x, 1.0 - pan.y));
	float borde_baldosa = min(min(f.x, f.y), min(1.0 - f.x, 1.0 - f.y));
	return smoothstep(0.0, 0.18, borde_pan) * 0.6 + smoothstep(0.0, 0.03, borde_baldosa) * 0.4;
}

void fragment() {
	vec2 p = plano_mundo(pos_mundo, normal_mundo);
	bool arriba = abs(normal_mundo.y) > 0.5;
	float fino = detalle(p, tam * 0.08);
	float h = arriba ? mix(0.78, relieve(p), fino) : 1.0;
	float manchas = fbm(p * 0.45);
	float mugre = fbm(p * 3.1 + 7.0);
	vec3 base = color_cemento * (0.75 + 0.35 * manchas) * (0.9 + 0.12 * mugre);
	base *= mix(0.6, 1.0, h);                        // juntas con tierra
	if (arriba) {
		base *= mix(1.0, 0.92 + 0.12 * azar2(floor(p / tam) + 1.3), fino);   // cada baldosa un poco distinta
	}
	// Humedad: más oscuro y más brilloso
	float mojado = smoothstep(0.42, 0.62, fbm(p * 0.22 + 11.0)) * humedad;
	base *= 1.0 - 0.38 * mojado;
	ALBEDO = base;
	ROUGHNESS = mix(0.82, 0.3, mojado) * mix(1.12, 1.0, h);
	if (arriba && fino > 0.01) {
		// Normal del relieve por diferencias finitas
		float e = tam * 0.02;
		float hx = relieve(p + vec2(e, 0.0)) - relieve(p);
		float hz = relieve(p + vec2(0.0, e)) - relieve(p);
		vec3 n_mundo = normalize(vec3(-hx * 0.35 * fino, e * 6.0, -hz * 0.35 * fino));
		NORMAL = normalize((VIEW_MATRIX * vec4(n_mundo, 0.0)).xyz);
	}
}

// Fragmento de espejo roto. Muestra lo que ve la cámara reflejada
// (espejo_roto.gd) en la posición de pantalla de cada píxel, con la
// imagen invertida en X (así funciona un espejo). Cada fragmento corre
// un poco la imagen (está apenas torcido), y el vidrio viejo oscurece,
// ensucia y le pone manchas al reflejo.
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D reflejo : source_color, filter_linear;
uniform vec2 corrimiento = vec2(0.0);   // cuánto se corre la imagen en este fragmento
uniform float oscuro = 0.62;            // cuánto refleja (el espejo es viejo)
uniform float semilla = 0.0;

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233)) + semilla) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1, 0)), f.x), mix(azar(i + vec2(0, 1)), azar(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 uv = vec2(1.0 - SCREEN_UV.x, SCREEN_UV.y) + corrimiento;
	vec3 color = texture(reflejo, uv).rgb * oscuro;
	// manchas de plata gastada (en el espacio del vidrio)
	float mancha = ruido(UV * 7.0) * 0.6 + ruido(UV * 23.0) * 0.4;
	color *= mix(0.55, 1.0, smoothstep(0.25, 0.6, mancha));
	// polvo, más en los bordes del fragmento
	float borde = min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y));
	color = mix(color, vec3(0.22, 0.21, 0.19), (1.0 - smoothstep(0.0, 0.18, borde)) * 0.35 + ruido(UV * 60.0) * 0.06);
	ALBEDO = color;
}

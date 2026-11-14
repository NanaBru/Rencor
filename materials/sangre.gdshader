shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, shadows_disabled;

// Charco de sangre sobre el piso: borde irregular, más oscuro y brillante donde es
// más espeso, y unas gotas sueltas alrededor. Va en un plano apenas sobre el piso.

uniform sampler2D ruido : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform vec4 color_sangre : source_color = vec4(0.2, 0.012, 0.014, 1.0);
uniform float tamano = 0.6;       // radio del charco (0.5 = toca el borde del plano)
uniform float semilla = 0.0;

void fragment() {
	vec2 p = UV - 0.5;
	vec2 q = UV + vec2(semilla, semilla * 0.37);
	float n1 = texture(ruido, q * 0.9).r;
	float n2 = texture(ruido, q * 3.1 + 0.27).r;
	float r = length(p * vec2(1.0, 1.3)) * 2.0;
	float borde = r + (n1 - 0.5) * 0.7 + (n2 - 0.5) * 0.16;
	float charco = 1.0 - smoothstep(tamano - 0.015, tamano + 0.015, borde);

	// gotas: manchitas redondas fuera del charco
	vec2 celda = floor(UV * 18.0);
	vec2 dentro = fract(UV * 18.0) - 0.5;
	float azar = texture(ruido, celda / 37.0 + semilla).r;
	float gota = (1.0 - smoothstep(0.12, 0.2, length(dentro + (azar - 0.5) * 0.5))) * step(0.72, azar);
	gota *= 1.0 - smoothstep(tamano + 0.05, tamano + 0.45, r);

	float a = max(charco, gota);
	float espeso = 1.0 - smoothstep(0.0, tamano * 0.85, borde);
	ALBEDO = mix(color_sangre.rgb, color_sangre.rgb * 0.38, espeso);
	ROUGHNESS = mix(0.32, 0.06, espeso * charco);
	SPECULAR = 0.65;
	METALLIC = 0.0;
	ALPHA = a * 0.96;
}

shader_type spatial;

// Con 'hint_default_black' y 'source_color', Godot intentará mapear automáticamente 
// la textura que ya tenía el personaje asignada en su canal de Albedo.
uniform sampler2D albedo_texture : hint_default_black, source_color, filter_linear_mipmap;

// Un multiplicador de color por si quieres oscurecer o aclarar la ropa (déjalo en blanco 1.1.1 para mantener el original)
uniform vec4 albedo_color_multiplier : source_color = vec4(0.1, 1.0, 1.0, 1.0);

// Efecto de suavizado de bordes para simular hilos de tela (muy sutil)
uniform vec3 cloth_fuzz_color : source_color = vec3(0.08, 0.08, 0.08);
uniform float fuzz_strength : hint_range(0.0, 2.0) = 0.3;

void fragment() {
	// 1. LEER LA TEXTURA ORIGINAL DEL PERSONAJE
	// Captura los colores reales del diseño de la ropa que importaste
	vec4 original_tex = texture(albedo_texture, UV);
	
	// 2. EFECTO FRESNEL (TEXTURA DE TELA)
	// Hace que los bordes de la ropa se iluminen suavemente imitando microfibras
	float fresnel = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 3.0);
	vec3 fuzz_effect = cloth_fuzz_color * fresnel * fuzz_strength;
	
	// Aplicamos el color original de tu textura + el sutil efecto de tela
	ALBEDO = (original_tex.rgb * albedo_color_multiplier.rgb) + fuzz_effect;

	// --- CONFIGURACIÓN MATE ANTI-PLÁSTICO CRUCIAL ---
	ROUGHNESS = 0.0; // Dispersa la luz al máximo para quitar el acabado brillante
	METALLIC = 0.0;   // Cero metalizado
	SPECULAR = 0.02;  // Destruye el punto blanco reflejante de los focos de luz
}
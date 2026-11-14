// ============================================================
//  Utilidades compartidas por los materiales de la calle.
//  Los materiales usan coordenadas del mundo (no UV): así las
//  baldosas y las manchas quedan siempre a escala real, sin
//  importar el tamaño de la caja.
//  El ruido sale de una textura precalculada (tex_ruido, la pone
//  el constructor en todos los materiales): calcularlo por píxel
//  era muy caro para una placa integrada.
// ============================================================

uniform sampler2D tex_ruido : filter_linear_mipmap, repeat_enable, hint_default_white;

varying vec3 pos_mundo;
varying vec3 normal_mundo;

// Coordenadas 2D del mundo según hacia dónde mira la cara:
// piso/techo → xz, paredes → la que corresponda.
vec2 plano_mundo(vec3 p, vec3 n) {
	vec3 a = abs(n);
	if (a.y > 0.5) return p.xz;
	if (a.x > a.z) return vec2(p.z, p.y);
	return vec2(p.x, p.y);
}

// Un número al azar por celda (barato, sin texturas)
float azar2(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// Ruido suave (manchas, humedad, desgaste). p en "celdas": 1 = una mancha chica
float fbm(vec2 p) {
	return texture(tex_ruido, p * 0.0625).r;
}

// Cuánto detalle fino se puede dibujar sin que aparezca moiré:
// 1 de cerca, 0 cuando un píxel ya cubre más que `tam` metros
float detalle(vec2 p, float tam) {
	return 1.0 - smoothstep(0.7, 1.8, length(fwidth(p)) / tam);
}

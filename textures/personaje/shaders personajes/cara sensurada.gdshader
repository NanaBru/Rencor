shader_type spatial;

// Usamos unshaded para que el bloque de censura no reciba sombras del entorno
render_mode unshaded, cull_disabled; 

uniform float pixel_size = 10.0; // Cantidad de "cuadritos" de censura
uniform float noise_speed = 5.0; // Velocidad del parpadeo del ruido
uniform float distortion = 0.02; // Qué tanto se mueve la imagen

// Capturamos la imagen de la pantalla detrás del objeto
uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;

float rand(vec2 p) {
    return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
    // 1. Pixelamos las coordenadas de la pantalla (no del objeto UV)
    vec2 pixelated_screen_uv = floor(SCREEN_UV * pixel_size) / pixel_size;

    // 2. Creamos los pasos del tiempo para el parpadeo
    float time_step = floor(TIME * noise_speed);

    // 3. Generamos un ruido aleatorio que muta
    float random_value = rand(pixelated_screen_uv + time_step) - 0.5;

    // 4. Distorsionamos las coordenadas usando el ruido
    vec2 final_uv = pixelated_screen_uv + vec2(random_value * distortion);

    // 5. Leemos el color de la pantalla usando las coordenadas distorsionadas
    ALBEDO = texture(screen_texture, final_uv).rgb;
}
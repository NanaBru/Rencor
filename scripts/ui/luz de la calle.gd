extends SpotLight3D

func _ready():
	# 1. Color Amarillo de Calle (Vapor de Sodio)
	light_color = Color("ffaa33") 
	
	# 2. Parámetros de Intensidad y Alcance
	light_energy = 4.7
	spot_range = 10.0
	
	# 3. Ajustes de Foco (Para que se vea realista)
	spot_angle = 45.0      # Apertura del cono de luz
	spot_attenuation = 1.5 # Suavidad de la caída de luz
	
	# 4. Sombras (Importante en luces de calle)
	shadow_enabled = true
	shadow_bias = 0.03     # Evita errores visuales en el suelo

extends OmniLight3D

# Configuraciones base según tus valores
@export var energy_base: float = 4.7
@export var range_base: float = 10.0

# Ajustes del efecto
@export var parpadeo_activo: bool = true
@export var probabilidad_fallo: float = 0.08 # Qué tan seguido falla (0.0 a 1.0)

var tiempo_acumulado: float = 0.0

func _process(delta: float):
	if not parpadeo_activo:
		light_energy = energy_base
		omni_range = range_base
		return

	# Usamos un generador aleatorio para decidir si el frame falla
	if randf() < probabilidad_fallo:
		aplicar_parpadeo_erratico()
	else:
		# Suavizamos el regreso a la normalidad para que no sea un corte seco
		light_energy = lerp(light_energy, energy_base, 0.2)
		omni_range = lerp(omni_range, range_base, 0.2)

func aplicar_parpadeo_erratico():
	# 1. Variar la intensidad de forma aleatoria (a veces no prende al 100%)
	# Multiplicamos por un valor entre 0.0 y 0.8 para simular "caída de tensión"
	var factor_fallo = randf_range(0.0, 0.6) 
	
	# A veces la luz se apaga por completo (0.0) y a veces solo baja un poco
	if randf() > 0.5:
		light_energy = energy_base * factor_fallo
	else:
		light_energy = 0.0
		
	# 2. El rango también se ve afectado por la falta de energía
	omni_range = range_base * (light_energy / energy_base)
	
	# 3. Desfase de tiempo: Cambiamos la velocidad del siguiente frame
	# Esto hace que el parpadeo no sea rítmico
	await get_tree().create_timer(randf_range(0.01, 0.08)).timeout

extends Label

func _process(_delta):
	# Obtener métricas usando la clase Performance
	var fps = Engine.get_frames_per_second()
	
	# Memoria RAM (Estática usada por el proceso de Godot en MB)
	var ram_usage = Performance.get_monitor(Performance.MEMORY_STATIC) / 1024.0 / 1024.0
	
	# Memoria VRAM (Texturas y objetos de video en MB)
	var vram_usage = Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1024.0 / 1024.0
	
	# Uso de CPU (Tiempo de procesamiento por frame en ms)
	var cpu_time = Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0

	# Actualizar el texto del Label
	text = "FPS: %d\n" % fps
	text += "RAM: %.2f MB\n" % ram_usage
	text += "VRAM: %.2f MB\n" % vram_usage
	text += "CPU Time: %.2f ms" % cpu_time

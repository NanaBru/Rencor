extends SceneTree

# ============================================================
#  FOTO DE PERSONAJES — para revisar los modelos en el motor
#  con su animación de reposo puesta (no en pose A).
#
#  Uso (con ventana, no headless: necesita dibujar):
#    godot --path . -s res://tools/personajes/foto_personajes.gd -- <carpeta_salida>
#  Guarda frente, espalda, costado y tres cuartos de Mateo, Valeria
#  y Lucas uno al lado del otro.
#  Con `-- <carpeta> <gesto> <segundo>` los saca en ese momento del gesto.
# ============================================================

const MODELOS := [
	["res://models/characters/protas/mateo/mateo.glb", "res://models/animaciones/locomocion_mateo.res", 1.0],
	["res://models/characters/protas/valeria/valeria.glb", "res://models/animaciones/locomocion_valeria.res", 1.0],
	["res://models/characters/protas/lucas/lucas.glb", "res://models/animaciones/locomocion_lucas.res", 1.0],
]

var salida := "user://"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		salida = args[0]
	DisplayServer.window_set_size(Vector2i(1400, 1000))
	var raiz := Node3D.new()
	root.add_child(raiz)
	var entorno := WorldEnvironment.new()
	entorno.environment = Environment.new()
	entorno.environment.background_mode = Environment.BG_COLOR
	entorno.environment.background_color = Color(0.25, 0.25, 0.27)
	entorno.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	entorno.environment.ambient_light_color = Color(0.5, 0.5, 0.52)
	raiz.add_child(entorno)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-35, 30, 0)
	raiz.add_child(sol)
	var x := -0.9
	var reproductores := []
	for datos in MODELOS:
		if not ResourceLoader.exists(datos[0]):
			continue
		var modelo := (load(datos[0]) as PackedScene).instantiate() as Node3D
		modelo.scale = Vector3.ONE * datos[2]
		modelo.position.x = x
		x += 0.9
		raiz.add_child(modelo)
		if ResourceLoader.exists(datos[1]):
			var ap := Gestos.preparar(modelo, load(datos[1]))
			if args.size() >= 3:
				ap.play("gestos/" + args[1])
				ap.seek(float(args[2]), true)
				ap.pause()
			reproductores.append(ap)
	var camara := Camera3D.new()
	camara.projection = Camera3D.PROJECTION_ORTHOGONAL
	camara.size = 2.1
	raiz.add_child(camara)
	var vistas := {"frente": Vector3(0, 0, 6), "espalda": Vector3(0, 0, -6), "costado": Vector3(6, 0, 0), "tres": Vector3(4, 0, 4)}
	for nombre in vistas:
		camara.position = vistas[nombre] + Vector3(0, 0.95, 0)
		camara.look_at(Vector3(0, 0.95, 0))
		for i in 20:
			await process_frame
		var imagen := root.get_texture().get_image()
		imagen.save_png(salida.path_join("personajes_%s.png" % nombre))
	quit()

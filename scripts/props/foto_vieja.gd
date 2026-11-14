class_name FotoVieja
extends RefCounted

# ============================================================
#  FOTO VIEJA — "los tres en este mismo patio, de día, sonriendo.
#  Mateo y Valeria están parados juntos, casi tocándose. Lucas está
#  un paso afuera del grupo, mirando a Valeria, no a la cámara."
#  (guion.md, escena 6: la mochila del conserje)
#
#  Se saca de verdad: los tres modelos en un patio de día, en un
#  mundo aparte (SubViewport con su propio World3D), y después la
#  imagen se gasta: colores lavados y amarillentos, viñeta, grano,
#  rayas y el doblez del medio.
#
#    var textura := await FotoVieja.sacar(nodo_cualquiera)
# ============================================================

const MATEO := preload("res://models/characters/protas/mateo/mateo.glb")
const VALERIA := preload("res://models/characters/protas/valeria/valeria.glb")
const LUCAS := preload("res://models/characters/protas/lucas/lucas.glb")
const LOCO_MATEO := preload("res://models/animaciones/locomocion_mateo.res")
const LOCO_VALERIA := preload("res://models/animaciones/locomocion_valeria.res")
const LOCO_LUCAS := preload("res://models/animaciones/locomocion_lucas.res")

const ANCHO := 768
const ALTO := 560


static func sacar(desde: Node) -> Texture2D:
	var vista := SubViewport.new()
	vista.size = Vector2i(ANCHO, ALTO)
	vista.own_world_3d = true
	vista.world_3d = World3D.new()
	vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	desde.add_child(vista)
	var raiz := Node3D.new()
	vista.add_child(raiz)

	# El patio de día: cielo claro, piso de baldosas gastadas, una pared de ladrillo atrás
	var entorno := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.72, 0.78, 0.82)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.62, 0.6)
	env.ambient_light_energy = 0.9
	entorno.environment = env
	raiz.add_child(entorno)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-38, 35, 0)
	sol.light_energy = 1.15
	sol.light_color = Color(1.0, 0.96, 0.88)
	sol.shadow_enabled = true
	raiz.add_child(sol)
	raiz.add_child(_caja(Vector3(14, 0.02, 10), Vector3(0, -0.01, -2), Color(0.55, 0.53, 0.5)))      # baldosas
	raiz.add_child(_caja(Vector3(14, 3.2, 0.3), Vector3(0, 1.6, -3.2), Color(0.55, 0.36, 0.28)))     # pared
	raiz.add_child(_caja(Vector3(14, 0.12, 0.32), Vector3(0, 1.1, -3.04), Color(0.7, 0.68, 0.64)))   # zócalo
	raiz.add_child(_caja(Vector3(0.25, 2.6, 0.25), Vector3(-2.6, 1.3, -2.2), Color(0.32, 0.25, 0.18))) # un poste

	# Lucas un paso afuera, a la izquierda; Valeria y Mateo juntos
	var lucas := _personaje(raiz, LUCAS, LOCO_LUCAS, Vector3(-0.95, 0, 0.15), 8.0)
	_personaje(raiz, VALERIA, LOCO_VALERIA, Vector3(0.12, 0, 0.0), -6.0)
	_personaje(raiz, MATEO, LOCO_MATEO, Vector3(0.62, 0, -0.05), -14.0)
	# Lucas no mira a la cámara: gira la cabeza hacia Valeria (a su izquierda)
	var ap := lucas.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	ap.play("gestos/mirar_costado")
	ap.seek(1.2, true)
	ap.pause()

	var camara := Camera3D.new()
	camara.fov = 42.0
	raiz.add_child(camara)
	camara.position = Vector3(-0.12, 1.42, 3.0)
	camara.look_at(Vector3(-0.12, 1.08, 0.0))
	camara.current = true

	for i in 6:
		await desde.get_tree().process_frame
	var imagen := vista.get_texture().get_image()
	vista.queue_free()
	if imagen == null or imagen.is_empty():
		return null   # sin pantalla (headless) no hay render
	_gastar(imagen)
	return ImageTexture.create_from_image(imagen)


static func _personaje(raiz: Node3D, modelo: PackedScene, loco: AnimationLibrary, lugar: Vector3, giro: float) -> Node3D:
	var m := modelo.instantiate() as Node3D
	raiz.add_child(m)
	m.position = lugar
	m.rotation_degrees.y = giro
	var ap := Gestos.preparar(m, loco)
	ap.seek(randf() * 2.0, true)
	ap.pause()
	return m


static func _caja(tam: Vector3, lugar: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var caja := BoxMesh.new()
	caja.size = tam
	mi.mesh = caja
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.95
	mi.material_override = mat
	mi.position = lugar
	return mi


# Años en una mochila: lavada, amarillenta, con viñeta, grano, rayas y el doblez del medio.
static func _gastar(imagen: Image) -> void:
	imagen.convert(Image.FORMAT_RGB8)
	var w := imagen.get_width()
	var h := imagen.get_height()
	var azar := RandomNumberGenerator.new()
	azar.seed = 1999
	var rayas: Array = []
	for i in 14:
		rayas.append([azar.randf() * w, azar.randf() * h, azar.randf_range(-0.5, 0.5), azar.randf_range(30, 220)])
	var doblez := w * 0.47
	for y in h:
		for x in w:
			var c := imagen.get_pixel(x, y)
			var gris := c.r * 0.3 + c.g * 0.59 + c.b * 0.11
			# colores lavados que tiran a amarillo
			var r := lerpf(gris, c.r, 0.55) * 0.92 + 0.08
			var g := lerpf(gris, c.g, 0.5) * 0.88 + 0.07
			var b := lerpf(gris, c.b, 0.4) * 0.72 + 0.05
			# viñeta
			var dx := (x - w * 0.5) / (w * 0.5)
			var dy := (y - h * 0.5) / (h * 0.5)
			var v := clampf(1.0 - (dx * dx + dy * dy) * 0.35, 0.0, 1.0)
			# grano
			var grano := azar.randf_range(-0.035, 0.035)
			var k := v + grano
			# el doblez: una línea clara con sombra al lado
			var d := absf(x - doblez)
			if d < 2.5:
				k += 0.18
			elif d < 7.0:
				k -= 0.07 * (1.0 - (d - 2.5) / 4.5)
			imagen.set_pixel(x, y, Color(clampf(r * k, 0, 1), clampf(g * k, 0, 1), clampf(b * k, 0, 1)))
	# rayas finas
	for raya in rayas:
		var x0: float = raya[0]
		var y0: float = raya[1]
		for t in int(raya[3]):
			var x := int(x0 + t * raya[2])
			var y := int(y0 + t)
			if x >= 0 and x < w and y >= 0 and y < h:
				var c := imagen.get_pixel(x, y)
				imagen.set_pixel(x, y, c.lerp(Color(0.85, 0.82, 0.74), 0.45))
	# bordes comidos
	for y in h:
		for x in w:
			var borde := mini(mini(x, w - 1 - x), mini(y, h - 1 - y))
			if borde < 10 + int(azar.randf() * 4.0):
				var c := imagen.get_pixel(x, y)
				imagen.set_pixel(x, y, c.lerp(Color(0.86, 0.83, 0.75), 0.75))

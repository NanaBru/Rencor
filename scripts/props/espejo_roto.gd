class_name EspejoRoto
extends Node3D

# ============================================================
#  ESPEJO ROTO — el de los baños de la escuela (escena 6).
#  "Varios fragmentos reflejan el cuarto desde ángulos distintos."
#
#  Reflejo de verdad: una segunda cámara, puesta del otro lado del
#  plano del espejo (la de jugador reflejada), dibuja en un
#  SubViewport y los fragmentos muestran esa imagen
#  (materials/espejo.gdshader). Solo se dibuja cuando el jugador
#  está cerca y mirando para este lado.
#
#  CAPA_SOLO_REFLEJO: lo que esté en esa capa se ve en el espejo y
#  no en la cámara del jugador (Valeria, parada detrás de él).
#
#  El nodo se pone sobre la pared: su +Z sale de la pared hacia el
#  cuarto, su +Y es arriba. `ancho` x `alto` es el marco.
# ============================================================

const SHADER := preload("res://materials/espejo.gdshader")
const CAPA_SOLO_REFLEJO := 20      # capa 20 (bit 19)
const CAPA_FRAGMENTOS := 19        # los vidrios: el espejo no se ve a sí mismo
const CAPA_SIN_REFLEJO := 18       # lo que no se refleja (el cuerpo del jugador, que en primera persona no tiene cabeza)

@export var ancho := 0.9
@export var alto := 0.7
@export var distancia_activa := 7.0

var camara_jugador: Camera3D

var _vista: SubViewport
var _camara: Camera3D
var _esquinas: Array[Vector3] = []


func _ready() -> void:
	_vista = SubViewport.new()
	_vista.size = Vector2i(640, 360)
	_vista.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_vista.world_3d = get_world_3d()
	add_child(_vista)
	_camara = Camera3D.new()
	# todas (también la de Valeria en el reflejo) menos los vidrios y lo que no se refleja
	_camara.cull_mask = 0xFFFFF & ~(1 << (CAPA_FRAGMENTOS - 1)) & ~(1 << (CAPA_SIN_REFLEJO - 1))
	_vista.add_child(_camara)
	_armar_fragmentos()
	_marco()


func _armar_fragmentos() -> void:
	# Un abanico de triángulos desde el punto del golpe, con algunos que faltan
	var azar := RandomNumberGenerator.new()
	azar.seed = 31
	var golpe := Vector2(ancho * 0.18, alto * 0.12)
	var borde: Array[Vector2] = []
	var por_lado := 4
	for i in por_lado:
		borde.append(Vector2(-ancho / 2 + ancho * i / por_lado, -alto / 2))
	for i in por_lado:
		borde.append(Vector2(ancho / 2, -alto / 2 + alto * i / por_lado))
	for i in por_lado:
		borde.append(Vector2(ancho / 2 - ancho * i / por_lado, alto / 2))
	for i in por_lado:
		borde.append(Vector2(-ancho / 2, alto / 2 - alto * i / por_lado))
	for i in borde.size():
		borde[i] += Vector2(azar.randf_range(-0.05, 0.05), azar.randf_range(-0.04, 0.04)) * Vector2(ancho, alto)
		borde[i] = borde[i].clamp(Vector2(-ancho / 2, -alto / 2), Vector2(ancho / 2, alto / 2))
	var faltan := [3, 9, 10]   # pedazos que se cayeron (se ve la pared)
	for i in borde.size():
		if i in faltan:
			continue
		var a := golpe
		var b := borde[i]
		var c := borde[(i + 1) % borde.size()]
		var malla := ImmediateMesh.new()
		malla.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for p in [a, b, c]:
			malla.surface_set_uv(Vector2((p.x + ancho / 2) / ancho, (p.y + alto / 2) / alto))
			malla.surface_add_vertex(Vector3(p.x, p.y, 0.0))
		malla.surface_end()
		var mi := MeshInstance3D.new()
		mi.mesh = malla
		var mat := ShaderMaterial.new()
		mat.shader = SHADER
		mat.set_shader_parameter("reflejo", _vista.get_texture())
		mat.set_shader_parameter("corrimiento", Vector2(azar.randf_range(-0.035, 0.035), azar.randf_range(-0.025, 0.025)))
		mat.set_shader_parameter("oscuro", azar.randf_range(0.5, 0.7))
		mat.set_shader_parameter("semilla", float(i))
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.layers = 1 << (CAPA_FRAGMENTOS - 1)
		add_child(mi)
		# cada fragmento apenas torcido y separado de la pared
		mi.position = Vector3(0, 0, 0.012 + azar.randf_range(0.0, 0.006))
		mi.rotation = Vector3(azar.randf_range(-0.03, 0.03), azar.randf_range(-0.03, 0.03), 0.0)
	_esquinas = [Vector3(-ancho / 2, -alto / 2, 0), Vector3(ancho / 2, -alto / 2, 0), Vector3(ancho / 2, alto / 2, 0), Vector3(-ancho / 2, alto / 2, 0)]


func _marco() -> void:
	# la placa de atrás: donde faltan vidrios se ve madera vieja, oscura
	var placa := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(ancho, alto)
	placa.mesh = q
	var fondo := StandardMaterial3D.new()
	fondo.albedo_color = Color(0.09, 0.08, 0.07)
	fondo.roughness = 0.95
	placa.material_override = fondo
	placa.position = Vector3(0, 0, 0.005)
	placa.layers = 1 << (CAPA_FRAGMENTOS - 1)
	add_child(placa)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.16, 0.15, 0.14)
	mat.roughness = 0.6
	mat.metallic = 0.4
	for lado in [[Vector3(0, alto / 2 + 0.015, 0.008), Vector3(ancho + 0.06, 0.03, 0.016)],
			[Vector3(0, -alto / 2 - 0.015, 0.008), Vector3(ancho + 0.06, 0.03, 0.016)],
			[Vector3(-ancho / 2 - 0.015, 0, 0.008), Vector3(0.03, alto, 0.016)],
			[Vector3(ancho / 2 + 0.015, 0, 0.008), Vector3(0.03, alto, 0.016)]]:
		var mi := MeshInstance3D.new()
		var caja := BoxMesh.new()
		caja.size = lado[1]
		mi.mesh = caja
		mi.material_override = mat
		mi.position = lado[0]
		mi.layers = 1 << (CAPA_FRAGMENTOS - 1)
		add_child(mi)


func _process(_delta: float) -> void:
	if camara_jugador == null:
		camara_jugador = get_viewport().get_camera_3d()
		if camara_jugador == null:
			return
	var normal := global_basis.z.normalized()
	var plano_punto := global_position
	var cam := camara_jugador.global_transform
	var hacia_espejo := plano_punto - cam.origin
	var activo := hacia_espejo.length() < distancia_activa and normal.dot(cam.origin - plano_punto) > 0.0 \
		and (-cam.basis.z).dot(hacia_espejo.normalized()) > 0.2
	_vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS if activo else SubViewport.UPDATE_DISABLED
	if not activo:
		return
	# la vista del espejo tiene la misma forma que la pantalla (se samplea con SCREEN_UV)
	var tam := get_viewport().get_visible_rect().size
	var alto_vista := 360
	_vista.size = Vector2i(int(alto_vista * tam.x / maxf(tam.y, 1.0)), alto_vista)
	# cámara reflejada: posición y ejes reflejados en el plano; X se invierte para que la
	# base siga siendo una rotación (y la imagen sale espejada: el shader la da vuelta)
	var reflejar := func(v: Vector3) -> Vector3: return v - 2.0 * normal * normal.dot(v)
	var origen: Vector3 = cam.origin - 2.0 * normal * normal.dot(cam.origin - plano_punto)
	var x: Vector3 = -reflejar.call(cam.basis.x)
	var y: Vector3 = reflejar.call(cam.basis.y)
	var z: Vector3 = reflejar.call(cam.basis.z)
	_camara.global_transform = Transform3D(Basis(x, y, z), origen)
	_camara.fov = camara_jugador.fov
	_camara.keep_aspect = camara_jugador.keep_aspect
	# que no dibuje la pared que queda entre la cámara reflejada y el espejo
	var cerca := INF
	for e in _esquinas:
		var p := global_transform * e
		cerca = minf(cerca, -(_camara.global_transform.affine_inverse() * p).z)
	_camara.near = maxf(cerca - 0.02, 0.05)
	_camara.far = 60.0

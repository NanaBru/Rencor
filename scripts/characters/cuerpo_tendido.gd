class_name CuerpoTendido
extends RefCounted

# ============================================================
#  CUERPO TENDIDO — Mateo muerto, boca abajo, con la llave del
#  depósito cayéndosele de la mano y un charco de sangre.
#  Lo usan la oficina del principio (escena 0, oficina.gd) y el
#  final en la escuela (escuela_por_dentro.gd): es el mismo cuerpo
#  en el mismo lugar, porque la escena 0 es el final.
#
#    var cuerpo := CuerpoTendido.crear(escena, lugar, giro_grados)
#  `lugar` es el piso; giro 0 = la cabeza hacia -Z.
# ============================================================

const MODELO_MATEO := preload("res://models/characters/protas/mateo/mateo.glb")
const LLAVE := preload("res://models/props/llave_deposito.glb")
const SANGRE := preload("res://materials/sangre.gdshader")


static func crear(padre: Node3D, lugar: Vector3, giro_grados: float, alto := 0.12, tamano_charco := 0.55) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "CuerpoMateo"
	padre.add_child(raiz)
	raiz.position = lugar
	raiz.rotation.y = deg_to_rad(giro_grados)

	var modelo: Node3D = MODELO_MATEO.instantiate()
	modelo.name = "Mateo"
	raiz.add_child(modelo)
	# boca abajo: el frente del modelo (+Z) mira al piso y la cabeza (+Y) apunta a -Z
	modelo.transform = Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.0, alto, 0.92))   # el origen del modelo está en los pies
	var sk: Skeleton3D = modelo.find_children("*", "Skeleton3D", true, false)[0]
	posar(sk, modelo)

	# La llave del depósito: se le está cayendo de la mano. El ojo queda debajo de los
	# dedos y la caña y la etiqueta asoman sobre el piso.
	var punta := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("mixamorig_RightHandMiddle3")).origin
	var muneca := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("mixamorig_RightHand")).origin
	var hacia := Vector3(punta.x - muneca.x, 0.0, punta.z - muneca.z).normalized()
	var llave: Node3D = LLAVE.instantiate()
	llave.name = "LlaveDeposito"
	padre.add_child(llave)
	# el .glb tiene la llave parada (en el plano XY, a lo largo de +X): se acuesta en el piso
	var yaw := atan2(-hacia.z, hacia.x) + deg_to_rad(28.0)
	llave.global_transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -PI / 2.0),
		Vector3(punta.x, lugar.y + 0.004, punta.z) - hacia * 0.01)
	var texto := Label3D.new()
	texto.text = "DEPÓSITO"
	texto.font_size = 22
	texto.pixel_size = 0.00026
	texto.modulate = Color(0.18, 0.13, 0.1)
	texto.outline_size = 0
	texto.shaded = true
	texto.double_sided = false
	texto.position = Vector3(-0.023, -0.034, 0.0009)
	texto.rotation = Vector3(0.0, 0.0, deg_to_rad(90.0))
	llave.add_child(texto)

	# el charco, debajo de la cabeza y el pecho
	var charco := MeshInstance3D.new()
	charco.name = "Sangre"
	var plano := PlaneMesh.new()
	plano.size = Vector2(1.7, 1.5)
	charco.mesh = plano
	var material := ShaderMaterial.new()
	material.shader = SANGRE
	var ruido := NoiseTexture2D.new()
	ruido.seamless = true
	ruido.width = 256
	ruido.height = 256
	ruido.generate_mipmaps = true
	var fnl := FastNoiseLite.new()
	fnl.frequency = 0.012
	fnl.fractal_octaves = 4
	ruido.noise = fnl
	material.set_shader_parameter("ruido", ruido)
	material.set_shader_parameter("tamano", tamano_charco)
	material.set_shader_parameter("semilla", 0.31)
	charco.material_override = material
	charco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(charco)
	charco.position = Vector3(0.12, 0.004, -0.6)

	# que no se lo pueda pisar
	var cuerpo_fisico := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(0.6, 0.3, 1.9)
	forma.shape = caja
	cuerpo_fisico.add_child(forma)
	raiz.add_child(cuerpo_fisico)
	cuerpo_fisico.position = Vector3(0.0, 0.15, -0.1)
	return raiz


# Pose de un cuerpo tirado boca abajo. Las direcciones están en el espacio del modelo
# PARADO (Y arriba, +Z adelante, +X a su izquierda); después el modelo se acuesta.
static func posar(sk: Skeleton3D, modelo: Node3D) -> void:
	var a_esqueleto := (sk.global_transform.affine_inverse() * modelo.global_transform).basis.orthonormalized()
	var apuntar := func(hueso: String, hijo: String, dir: Vector3) -> void:
		var i := sk.find_bone("mixamorig_" + hueso)
		var h := sk.find_bone("mixamorig_" + hijo)
		if i == -1 or h == -1:
			return
		var g := sk.get_bone_global_pose(i)
		var actual := (sk.get_bone_global_pose(h).origin - g.origin).normalized()
		var objetivo := (a_esqueleto * dir).normalized()
		if actual.dot(objetivo) < 0.9999:
			g.basis = Basis(Quaternion(actual, objetivo)) * g.basis
			sk.set_bone_global_pose(i, g)
	var girar := func(hueso: String, eje: Vector3, grados: float) -> void:
		var i := sk.find_bone("mixamorig_" + hueso)
		if i == -1:
			return
		var g := sk.get_bone_global_pose(i)
		g.basis = Basis((a_esqueleto * eje).normalized(), deg_to_rad(grados)) * g.basis
		sk.set_bone_global_pose(i, g)

	# brazo derecho estirado más allá de la cabeza, como si se hubiera arrastrado
	apuntar.call("RightShoulder", "RightArm", Vector3(-0.85, 0.5, 0.1))
	apuntar.call("RightArm", "RightForeArm", Vector3(-0.3, 0.95, 0.02))
	apuntar.call("RightForeArm", "RightHand", Vector3(-0.12, 0.98, 0.12))
	apuntar.call("RightHand", "RightHandMiddle1", Vector3(-0.05, 0.9, 0.42))
	# brazo izquierdo pegado al cuerpo, con el codo doblado y la mano cerca de la cadera
	apuntar.call("LeftArm", "LeftForeArm", Vector3(0.35, -0.9, 0.25))
	apuntar.call("LeftForeArm", "LeftHand", Vector3(0.05, -0.75, 0.66))
	apuntar.call("LeftHand", "LeftHandMiddle1", Vector3(-0.1, -0.5, 0.86))
	# piernas: la izquierda abierta y doblada hacia afuera, la derecha casi derecha
	apuntar.call("LeftUpLeg", "LeftLeg", Vector3(0.42, -0.88, 0.22))
	apuntar.call("LeftLeg", "LeftFoot", Vector3(0.25, -0.75, -0.6))
	apuntar.call("RightUpLeg", "RightLeg", Vector3(-0.12, -0.99, 0.05))
	apuntar.call("RightLeg", "RightFoot", Vector3(-0.08, -0.98, -0.15))
	# los pies con el empeine contra el piso (las puntas para atrás)
	apuntar.call("LeftFoot", "LeftToeBase", Vector3(0.1, -0.7, 0.7))
	apuntar.call("RightFoot", "RightToeBase", Vector3(-0.15, -0.75, 0.65))
	# la cara girada hacia un costado, apoyada en el piso (no se ve)
	girar.call("Neck", Vector3.UP, -12.0)
	girar.call("Head", Vector3.UP, -22.0)
	girar.call("Head", Vector3.RIGHT, 18.0)   # y apenas hacia el pecho: la frente contra el piso
	# la mano derecha entreabierta (la llave se le está cayendo)
	for dedo in ["Index", "Middle", "Ring", "Pinky"]:
		for n in [1, 2, 3]:
			var i := sk.find_bone("mixamorig_RightHand%s%d" % [dedo, n])
			if i == -1:
				continue
			var g := sk.get_bone_global_pose(i)
			var mano := sk.get_bone_global_pose(sk.find_bone("mixamorig_RightHand"))
			var eje := (mano.basis.orthonormalized() * Vector3.RIGHT).normalized()
			g.basis = Basis(eje, deg_to_rad(28.0 if n == 1 else 22.0)) * g.basis
			sk.set_bone_global_pose(i, g)
	var pulgar := sk.find_bone("mixamorig_RightHandThumb2")
	if pulgar != -1:
		var g := sk.get_bone_global_pose(pulgar)
		g.basis = Basis((a_esqueleto * Vector3.FORWARD).normalized(), deg_to_rad(25.0)) * g.basis
		sk.set_bone_global_pose(pulgar, g)

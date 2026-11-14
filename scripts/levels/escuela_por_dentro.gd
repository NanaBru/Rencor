extends Node3D

# ============================================================
#  INTERIOR DE LA ESCUELA — escenas 6 y 7 del guion
#
#  Mateo entra solo: Lucas se fue "al club de jardinería" (en el
#  patio). Esta parte arma el reencuentro en la sala del director
#  (la misma oficina del principio del juego, corrida -25,8 / +35,0):
#   1. En el gancho de la pared, la llave del depósito. Con E se
#      agarra.
#   2. Sobre el escritorio, una hoja doblada sin polvo: la carta de
#      Valeria. Se puede leer recién con la llave en la mano
#      (oficina_carta).
#   3. Al terminar la carta, se oye la puerta: Lucas entra a la sala
#      (por la puerta del pasillo) y camina hasta quedar frente a
#      Mateo. Ahí arranca la confesión (evento carta_leida →
#      oficina_confesion).
# ============================================================

const Acompanante := preload("res://scripts/characters/acompanante.gd")
const MODELO_LUCAS := preload("res://models/characters/protas/amigo con animaciones y textura/amigo.glb")
const LLAVE := preload("res://models/props/llave_deposito.glb")
const INTERACTUABLE := preload("res://scripts/props/interactuable.gd")
const SONIDO_PUERTA := preload("res://audio/sfx/puerta.mp3")

# La sala del director, en este nivel
const SALA := AABB(Vector3(-33.4, -0.5, 31.3), Vector3(9.0, 4.5, 7.8))
const PUERTA_SALA := Vector3(-25.4, 0.0, 34.2)        # adentro, junto a la puerta del pasillo
const GANCHO := Vector3(-24.95, 1.55, 33.2)            # desde acá, un rayo hacia la pared del fondo (-Z), al lado del corcho
const ESCRITORIO := Vector2(-28.2, 35.6)               # (x, z) donde queda la carta

@onready var jugador = $CharacterBody3D

var tiene_llave := false
var _llave: Node3D
var _carta: StaticBody3D
var _acompanante
var _lucas: Node3D
var _sonido_puerta: AudioStreamPlayer3D


func _ready() -> void:
	# la sala no tenía colisiones (se atravesaban escritorios y paredes)
	var sala := get_node_or_null("Sala del del director")
	if sala:
		for malla: MeshInstance3D in sala.find_children("*", "MeshInstance3D", true, false):
			if malla.mesh and malla.mesh.get_faces().size() > 0 and malla.find_children("*", "StaticBody3D", false, false).is_empty():
				malla.create_trimesh_collision()
	# las colisiones nuevas recién están para los rayos en el próximo cuadro de física
	await get_tree().physics_frame
	await get_tree().physics_frame
	_poner_llave()
	_poner_carta()
	_sonido_puerta = AudioStreamPlayer3D.new()
	_sonido_puerta.stream = SONIDO_PUERTA
	add_child(_sonido_puerta)
	_sonido_puerta.global_position = PUERTA_SALA + Vector3(1.0, 1.2, 0.0)
	Dialogos.conversacion_terminada.connect(_al_terminar_conversacion)


# ----------------------------------------------------------
#  La llave en el gancho
# ----------------------------------------------------------
func _poner_llave() -> void:
	# la pared del fondo de la sala (la del corcho): un rayo desde adentro
	var espacio := get_world_3d().direct_space_state
	var desde := GANCHO
	var r := espacio.intersect_ray(PhysicsRayQueryParameters3D.create(desde, desde + Vector3(0, 0, -4.0)))
	var pared: Vector3 = r["position"] if not r.is_empty() else Vector3(GANCHO.x, GANCHO.y, 31.35)
	var normal: Vector3 = r["normal"] if not r.is_empty() else Vector3.BACK

	var cuerpo := StaticBody3D.new()
	cuerpo.name = "LlaveDeposito"
	cuerpo.collision_layer = 4
	cuerpo.collision_mask = 0
	cuerpo.set_script(INTERACTUABLE)
	cuerpo.set("texto", "Presiona E para agarrar la llave")
	cuerpo.set("metodo", "agarrar_llave")
	add_child(cuerpo)
	cuerpo.global_position = pared + normal * 0.02
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(0.12, 0.18, 0.12)
	forma.shape = caja
	forma.position = Vector3(0, -0.06, 0)
	cuerpo.add_child(forma)
	# el gancho: un clavo
	var clavo := MeshInstance3D.new()
	var cilindro := CylinderMesh.new()
	cilindro.top_radius = 0.003
	cilindro.bottom_radius = 0.003
	cilindro.height = 0.035
	clavo.mesh = cilindro
	var acero := StandardMaterial3D.new()
	acero.albedo_color = Color(0.3, 0.3, 0.32)
	acero.metallic = 1.0
	acero.roughness = 0.5
	clavo.material_override = acero
	cuerpo.add_child(clavo)
	clavo.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, normal)), pared + normal * 0.015)
	# la llave colgando del ojo, apoyada contra la pared (la caña para abajo)
	_llave = LLAVE.instantiate()
	cuerpo.add_child(_llave)
	var lado := normal.cross(Vector3.UP).normalized()
	var base := Basis(lado, Vector3.UP, normal)
	_llave.global_transform = Transform3D(base * Basis(Vector3.BACK, -PI / 2.0), pared + normal * 0.008 + Vector3.DOWN * 0.012)
	var texto := Label3D.new()
	texto.text = "DEPÓSITO"
	texto.font_size = 22
	texto.pixel_size = 0.00026
	texto.modulate = Color(0.18, 0.13, 0.1)
	texto.outline_size = 0
	texto.shaded = true
	texto.position = Vector3(-0.023, -0.034, 0.0009)
	texto.rotation = Vector3(0.0, 0.0, deg_to_rad(90.0))
	_llave.add_child(texto)


func agarrar_llave(_quien = null) -> void:
	if tiene_llave:
		return
	tiene_llave = true
	var cuerpo := get_node("LlaveDeposito")
	cuerpo.set("activo", false)
	_llave.visible = false
	_carta.set("activo", true)


# ----------------------------------------------------------
#  La carta de Valeria
# ----------------------------------------------------------
func _poner_carta() -> void:
	var espacio := get_world_3d().direct_space_state
	var arriba := Vector3(ESCRITORIO.x, 2.5, ESCRITORIO.y)
	var r := espacio.intersect_ray(PhysicsRayQueryParameters3D.create(arriba, arriba + Vector3.DOWN * 3.0))
	var apoyo: Vector3 = r["position"] if not r.is_empty() else Vector3(ESCRITORIO.x, 0.8, ESCRITORIO.y)

	_carta = StaticBody3D.new()
	_carta.name = "Carta"
	_carta.collision_layer = 4
	_carta.collision_mask = 0
	_carta.set_script(INTERACTUABLE)
	_carta.set("texto", "Presiona E para leer")
	_carta.set("metodo", "leer_carta")
	_carta.set("activo", false)   # primero la llave (guion)
	add_child(_carta)
	_carta.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(23.0)), apoyo + Vector3.UP * 0.004)
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(0.26, 0.06, 0.2)
	forma.shape = caja
	_carta.add_child(forma)
	# una hoja doblada al medio: dos mitades apenas abiertas. Limpia: sin polvo.
	var papel := StandardMaterial3D.new()
	papel.albedo_color = Color(0.93, 0.91, 0.85)
	papel.roughness = 0.85
	papel.cull_mode = BaseMaterial3D.CULL_DISABLED
	for lado in [-1.0, 1.0]:
		var mitad := MeshInstance3D.new()
		var plano := PlaneMesh.new()
		plano.size = Vector2(0.105, 0.15)
		mitad.mesh = plano
		mitad.material_override = papel
		_carta.add_child(mitad)
		mitad.transform = Transform3D(Basis(Vector3.BACK, lado * deg_to_rad(-7.0)), Vector3(lado * 0.052, 0.006, 0.0))


func leer_carta(_quien = null) -> void:
	_carta.set("activo", false)
	Dialogos.iniciar("oficina_carta")


# ----------------------------------------------------------
#  Llega Lucas
# ----------------------------------------------------------
func _al_terminar_conversacion(id: String) -> void:
	if id == "oficina_carta":
		_llega_lucas()


func _llega_lucas() -> void:
	await get_tree().create_timer(1.5, false).timeout
	_sonido_puerta.play()   # pasos, la puerta
	_lucas = MODELO_LUCAS.instantiate()
	_lucas.name = "Lucas"
	_lucas.scale = Vector3.ONE * 0.094
	add_child(_lucas)
	var p: Vector3 = jugador.global_position
	var piso := _piso(PUERTA_SALA)
	var hacia := Vector3(p.x - piso.x, 0.0, p.z - piso.z)
	var destino := _piso(piso + hacia - hacia.normalized() * 1.6) if hacia.length() > 1.8 else piso
	_acompanante = Acompanante.new()
	_acompanante.name = "Acompanante"
	add_child(_acompanante)
	var puntos: Array[Vector3] = [piso, destino]
	_acompanante.preparar(_lucas, jugador, puntos)
	_acompanante.guiar = false
	Dialogos.registrar_personaje("lucas", _lucas, "CharacterArmature|Waiting_Idle")
	while _acompanante.falta() > 0.05:
		await get_tree().process_frame
	# frente a Mateo; la confesión
	_acompanante.activo = false
	var raiz: Node3D = _acompanante.raiz
	var mira: Vector3 = jugador.global_position - raiz.global_position
	raiz.rotation.y = atan2(-mira.x, -mira.z)
	raiz.velocity = Vector3.ZERO
	await get_tree().create_timer(0.8, false).timeout
	Dialogos.avisar("carta_leida")


func _piso(p: Vector3) -> Vector3:
	var desde := Vector3(p.x, 2.0, p.z)
	var consulta := PhysicsRayQueryParameters3D.create(desde, desde + Vector3.DOWN * 4.0)
	consulta.exclude = [jugador.get_rid()]
	var r := get_world_3d().direct_space_state.intersect_ray(consulta)
	return r["position"] if not r.is_empty() else Vector3(p.x, 0.07, p.z)

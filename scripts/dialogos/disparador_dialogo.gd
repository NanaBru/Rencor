class_name DisparadorDialogo
extends Area3D

# ============================================================
#  Arranca una conversación de dialogos/guion.json.
#  Se pone en la escena y se le escribe el id en `conversacion`.
#  El tipo de disparador se lee del JSON:
#    al_entrar      → empieza sola al cargar la escena (tras `retraso`)
#    zona:nombre    → cuando el jugador entra en las formas de este Area3D
#                     (CollisionShape3D hijos; tienen que cubrir ~1 m de alto)
#    interactuar:x  → con E, mirando un StaticBody3D hijo (capa 3 o 4,
#                     la que ve el raycast del jugador)
#    evento:nombre  → no hace nada sola: la arranca Dialogos.avisar("nombre")
# ============================================================

@export var conversacion := ""
@export var solo_una_vez := true
@export var retraso := 1.0                        # al_entrar: deja terminar el fundido de entrada
@export var texto_interaccion := "Presiona E para mirar"

var _tipo := ""
var _consulta := PhysicsPointQueryParameters3D.new()


func _ready() -> void:
	monitoring = false   # la zona se revisa a mano: el jugador no tiene capa de colisión
	set_physics_process(false)
	_tipo = Dialogos.disparador_de(conversacion).get_slice(":", 0)
	match _tipo:
		"":
			push_warning("DisparadorDialogo '%s': no existe la conversación '%s'" % [name, conversacion])
		"al_entrar":
			await get_tree().create_timer(retraso, false).timeout
			disparar()
		"zona":
			_consulta.collide_with_areas = true
			_consulta.collide_with_bodies = false
			_consulta.collision_mask = collision_layer
			set_physics_process(true)


## Arranca la conversación (también se puede llamar desde un script).
func disparar() -> bool:
	if solo_una_vez and Dialogos.ya_vista(conversacion):
		set_physics_process(false)
		return false
	var empezo := Dialogos.iniciar(conversacion)
	if empezo and solo_una_vez:
		set_physics_process(false)
	return empezo


# Zona: ¿el jugador está dentro de alguna de las formas de esta área?
func _physics_process(_delta: float) -> void:
	if Dialogos.esta_activa():
		return
	var jugador := get_tree().get_first_node_in_group("jugador") as Node3D
	if jugador == null:
		return
	_consulta.position = jugador.global_position
	for resultado in get_world_3d().direct_space_state.intersect_point(_consulta, 32):
		if resultado["collider"] == self:
			disparar()
			return


# Interactuar: lo encuentra el raycast del jugador subiendo desde el StaticBody3D hijo
func get_interaction_text() -> String:
	if _tipo != "interactuar" or Dialogos.esta_activa():
		return ""
	if solo_una_vez and Dialogos.ya_vista(conversacion):
		return ""
	return texto_interaccion

func interact(_jugador) -> void:
	if get_interaction_text() != "":
		disparar()

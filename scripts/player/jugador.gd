extends CharacterBody3D

const MenuPausa = preload("res://scenes/ui/menu_pausa.tscn")

@export var speed := 4.0
@export var jump_force := 4.5
@export var snap_distance := 0.3

@onready var camera = $Camera3D
@onready var flashlight_light = $Camera3D/SpotLight3D
@onready var raycast = $Camera3D/RayCast3D
@onready var interaction_label = $CanvasLayer/Label
@onready var door_sound = $DoorSound
@onready var fade_rect = $CanvasLayer/FadeRect

var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")
var mouse_captured := true
var is_transitioning := false   # ← bloquea input durante transición
var menu_pausa_activo := false  # ← controla si el menú de pausa está abierto

func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	flashlight_light.visible = false
	interaction_label.visible = false
	
	floor_constant_speed = true
	floor_snap_length = snap_distance
	floor_max_angle = deg_to_rad(45)

	# El fade_in se maneja en animacion_despertar o por defecto si no hay animación
	if get_tree().current_scene.name != "Casa":
		fade_rect.modulate.a = 1.0
		await fade_in(0.6)

func animacion_despertar():
	is_transitioning = true
	
	# Posición 1: Acostado
	global_position = Vector3(3.16, 1.10, 5.48)
	rotation_degrees = Vector3(0, 90, -90)
	camera.rotation_degrees = Vector3.ZERO # Reset camera local rotation
	
	fade_rect.modulate.a = 1.0
	await get_tree().create_timer(1.0).timeout
	fade_in(2.0)
	
	var tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	
	# Posición 2: Sentado/Bajando la vista
	tween.tween_property(self, "global_position", Vector3(3.16, 0.55, 5.48), 2.0)
	tween.parallel().tween_property(self, "rotation_degrees", Vector3(0, 90, 0), 2.0)
	
	# Posición 3: Levantándose
	tween.tween_property(self, "global_position", Vector3(3.16, 1.10, 5.48), 1.5)
	
	# Posición 4: Moviéndose a la posición final
	tween.tween_property(self, "global_position", Vector3(2.44, 1.10, 5.48), 1.5)
	
	await tween.finished
	is_transitioning = false

func _input(event):
	if is_transitioning:
		return

	if event.is_action_pressed("toggle_flash") and GameManager.has_flashlight:
		flashlight_light.visible = !flashlight_light.visible

func _unhandled_input(event):
	if is_transitioning:
		return

	if event.is_action_pressed("pause"):
		if menu_pausa_activo:
			return  # ya está abierto, no abrir otro
		_abrir_menu_pausa()
		return

	if mouse_captured and event is InputEventMouseMotion:
		rotate_y(-event.relative.x * GameManager.mouse_sensitivity)
		camera.rotate_x(-event.relative.y * GameManager.mouse_sensitivity)
		camera.rotation.x = clamp(camera.rotation.x, deg_to_rad(-70), deg_to_rad(70))

# ----------------------------------------------------------
#  Sistema de Menú de Pausa
# ----------------------------------------------------------
func _abrir_menu_pausa() -> void:
	menu_pausa_activo = true
	get_tree().paused = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	mouse_captured = false

	var pausa = MenuPausa.instantiate()
	pausa.process_mode = Node.PROCESS_MODE_ALWAYS  # funciona aunque el árbol esté pausado
	add_child(pausa)

	# Cuando se reanude, restaurar estado
	pausa.on_resume.connect(func():
		menu_pausa_activo = false
		mouse_captured = true
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	)

func _physics_process(delta):
	if is_transitioning:
		return

	if not is_on_floor():
		velocity.y -= gravity * delta

	var input_axis = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction = (transform.basis * Vector3(input_axis.x, 0, input_axis.y)).normalized()

	if direction:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = move_toward(velocity.x, 0, speed)
		velocity.z = move_toward(velocity.z, 0, speed)

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_force
		floor_snap_length = 0.0
	elif is_on_floor():
		floor_snap_length = snap_distance

	move_and_slide()
	check_interaction()

func check_interaction():
	if not raycast.is_colliding():
		interaction_label.visible = false
		return

	var collider = raycast.get_collider()
	if collider == null:
		interaction_label.visible = false
		return

	var target = collider

	while target != null:

		# LINTERNA
		if target.is_in_group("flashlight"):
			if not GameManager.has_flashlight:
				interaction_label.text = "Presiona E para recoger linterna"
				interaction_label.visible = true
				
				if Input.is_action_just_pressed("interact"):
					recoger_linterna(target)
			return

		# PUERTAS
		if target.has_method("get_interaction_text"):
			interaction_label.text = target.get_interaction_text()
			interaction_label.visible = true

			if Input.is_action_just_pressed("interact"):
				if door_sound.stream:
					door_sound.play()

				if target.has_method("interact"):
					await target.interact(self)
			return

		target = target.get_parent()

	interaction_label.visible = false


func recoger_linterna(objeto):
	GameManager.has_flashlight = true
	objeto.queue_free()
	
	interaction_label.text = "Presiona F para encender la linterna"
	interaction_label.visible = true
	
	await get_tree().create_timer(3.0).timeout
	
	if not raycast.is_colliding():
		interaction_label.visible = false


# ======================
# SISTEMA DE FADE
# ======================

func fade_out(duration := 0.5):
	is_transitioning = true
	var tween = create_tween()
	tween.tween_property(fade_rect, "modulate:a", 1.0, duration)
	await tween.finished

func fade_in(duration := 0.5):
	var tween = create_tween()
	tween.tween_property(fade_rect, "modulate:a", 0.0, duration)
	await tween.finished
	is_transitioning = false

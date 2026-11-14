extends CharacterBody3D

const MenuPausa = preload("res://scenes/ui/menu_pausa.tscn")
const EfectosCamara = preload("res://scripts/player/efectos_camara.gd")

@export var speed := 2.2                 # caminando (antes era 4.0)
@export var velocidad_correr := 4.4      # con Shift
@export var velocidad_agachado := 1.2    # con Ctrl o C
@export var factor_costado := 0.7        # de costado se camina más lento (de lado nadie va tan rápido como de frente)
@export var factor_atras := 0.65         # y para atrás, bastante más lento (como en la realidad)
@export var aceleracion := 14.0
@export var frenado := 16.0
@export var control_aire := 3.0
@export var jump_force := 4.5
@export var snap_distance := 0.3
@export var altura_escalon := 0.22       # escalones que sube caminando, sin saltar
## Agacharse (Ctrl o C) está apagado desde el 2026-11-04: por ahora el juego no lo usa.
## El código queda; para volver a usarlo, poner esto en true.
@export var puede_agacharse := false
@export var altura_agachado := 1.25      # alto de la colisión agachado (parado mide 2)
@export var bajada_camara_agachado := 0.6
@export var limite_vertical := 70.0      # grados que se puede mirar hacia arriba y hacia abajo

# Cámara durante los diálogos (la pone el autoload Dialogos, ver docs/dialogos.md)
@export_group("Cámara en diálogos")
@export var sensibilidad_pesada := 0.35      # proporción de la sensibilidad normal
@export var desvio_maximo := 25.0            # grados que se puede apartar la vista del que habla
@export var zona_libre := 6.0                # grados alrededor de la cara que no tiran de la vista
@export var retorno_pesada := 1.4            # qué tan rápido vuelve la vista al que habla
@export var retorno_fija := 4.0
@export var distancia_maxima_dialogo := 3.0  # metros: no se puede alejar más del que habla
@export_group("")

@onready var camera = $Camera3D
@onready var flashlight_light = $Camera3D/SpotLight3D
@onready var raycast = $Camera3D/RayCast3D
@onready var interaction_label = $CanvasLayer/Label
@onready var door_sound = $DoorSound
@onready var fade_rect = $CanvasLayer/FadeRect
@onready var colision = $CollisionShape3D
@onready var cuerpo = $Cuerpo            # cuerpo con animación procedural (cuerpo_procedural.gd)
var pasos: Pasos                         # el sonido de las pisadas

var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")
var mouse_captured := true
var is_transitioning := false   # ← bloquea input durante transición
var en_cinematica := false      # la cámara la mueve una cinemática (se puede pausar)
var menu_pausa_activo := false  # ← controla si el menú de pausa está abierto

var agachado := 0.0             # 0 parado, 1 agachado del todo (lo lee el cuerpo)
var corriendo := false
var vel_pedida := Vector2.ZERO
var camara_base := Vector3.ZERO
var altura_parado := 2.0
var pitch := 0.0                # mirar arriba/abajo, en radianes (la cámara se arma con esto)
var inclinacion_camara := 0.0
var consulta_techo := PhysicsShapeQueryParameters3D.new()

var modo_camara := "libre"              # libre | pesada | fija (lo pone Dialogos)
var foco_dialogo: Node3D = null         # a quién mira mientras hablan
var bloqueos_movimiento := {}           # razón -> true; con alguna, no camina
var bloqueos_interaccion := {}          # razón -> true; con alguna, E no hace nada
var efectos                             # efectos_camara.gd: temblor y vista nublada

func _ready():
	add_to_group("jugador")
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	flashlight_light.visible = false
	interaction_label.visible = false

	floor_constant_speed = true
	floor_snap_length = snap_distance
	floor_max_angle = deg_to_rad(45)

	_asegurar_acciones()
	camara_base = camera.position
	colision.shape = colision.shape.duplicate()   # se achica al agacharse
	altura_parado = colision.shape.height

	efectos = EfectosCamara.new()
	add_child(efectos)
	# los pasos suenan según el piso (scripts/audio/pasos.gd)
	pasos = Pasos.new()
	pasos.name = "Pasos"
	add_child(pasos)
	pasos.position = Vector3(0, -0.9, 0)
	pasos.escuchar(cuerpo)
	efectos.preparar($CanvasLayer, fade_rect)

	# En la casa arranca con el despertar (casa.gd), que maneja su propia entrada
	if get_tree().current_scene.name != "Casa":
		fade_rect.modulate.a = 1.0
		await fade_in(0.6)

# ----------------------------------------------------------
#  Cinemáticas: la cámara la mueve una escena (CinematicaCamara)
#  y el jugador no camina ni mira. Ver casa.gd (despertar).
# ----------------------------------------------------------
func iniciar_cinematica(mostrar_cuerpo := false) -> void:
	en_cinematica = true
	is_transitioning = true
	velocity = Vector3.ZERO
	vel_pedida = Vector2.ZERO
	interaction_label.visible = false
	cuerpo.visible = mostrar_cuerpo
	camera.top_level = true      # la cámara deja de seguir al cuerpo

# Devuelve el control con el jugador parado en `posicion`, mirando hacia donde
# quedó la cámara. Si la última toma es camara_parado(posicion, ...), no hay salto.
func terminar_cinematica(posicion: Vector3) -> void:
	var adelante: Vector3 = -camera.global_basis.z.normalized()
	var limite := deg_to_rad(limite_vertical)
	global_position = posicion
	rotation = Vector3(0.0, atan2(-adelante.x, -adelante.z), 0.0)
	pitch = clampf(asin(clampf(adelante.y, -1.0, 1.0)), -limite, limite)
	inclinacion_camara = 0.0
	camera.top_level = false
	camera.position = camara_base
	camera.rotation = Vector3(pitch, 0.0, 0.0)
	cuerpo.reiniciar()
	cuerpo.visible = true
	fade_rect.modulate.a = 0.0
	en_cinematica = false
	is_transitioning = false

# Dónde queda la cámara con el jugador parado en `posicion`, mirando con
# `yaw` y `pitch_camara` (radianes). Sirve de última toma de una cinemática.
func camara_parado(posicion: Vector3, yaw: float, pitch_camara: float) -> Transform3D:
	var escala := global_basis.get_scale()
	var giro := Basis(Vector3.UP, yaw)
	var origen := posicion + giro * (camara_base * escala)
	return Transform3D(giro * Basis(Vector3.RIGHT, pitch_camara), origen)

func _input(event):
	if is_transitioning:
		return

	if event.is_action_pressed("toggle_flash") and GameManager.has_flashlight:
		flashlight_light.visible = !flashlight_light.visible

func _unhandled_input(event):
	if is_transitioning and not en_cinematica:
		return

	if event.is_action_pressed("pause"):
		if menu_pausa_activo:
			return  # ya está abierto, no abrir otro
		_abrir_menu_pausa()
		return

	if en_cinematica:
		return

	if mouse_captured and event is InputEventMouseMotion:
		var giro: Vector2 = -event.relative * GameManager.mouse_sensitivity
		match modo_camara:
			"pesada":
				giro = _frenar_mirada(giro * sensibilidad_pesada)
			"fija":
				giro = Vector2.ZERO
		rotate_y(giro.x)
		# El ángulo vertical se guarda aparte y no se lee de la cámara: con la
		# cámara inclinada, un movimiento rápido del mouse la daba vuelta.
		var limite := deg_to_rad(limite_vertical)
		pitch = clampf(pitch + giro.y, -limite, limite)
		camera.rotation = Vector3(pitch, 0.0, inclinacion_camara) + efectos.rotacion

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

	_actualizar_agachado(delta)

	var input_axis = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var bloqueado := _movimiento_bloqueado()
	if bloqueado:
		input_axis = Vector2.ZERO
	var direction = (transform.basis * Vector3(input_axis.x, 0, input_axis.y)).normalized()

	# Correr solo hacia adelante o de costado, y no agachado
	corriendo = Input.is_action_pressed("run") and direction != Vector3.ZERO and input_axis.y < 0.3 and agachado < 0.3
	var maxima := velocidad_correr if corriendo else speed
	maxima = lerpf(maxima, velocidad_agachado, agachado)
	maxima *= _factor_direccion(input_axis)

	# Acelera y frena de a poco (el cuerpo procedural se ve mejor así)
	var objetivo: Vector3 = direction * maxima
	var acel := aceleracion if direction != Vector3.ZERO else frenado
	if not is_on_floor():
		acel = control_aire
	# El borde de arriba de una rampa puede frenar en seco un frame: se sigue
	# acelerando desde lo que se pidió antes (contra una pared, desde lo real)
	var base := Vector2(velocity.x, velocity.z)
	if is_on_floor() and not is_on_wall():
		base = vel_pedida
	var horizontal := base.move_toward(Vector2(objetivo.x, objetivo.z), acel * delta)
	horizontal = _limitar_distancia(horizontal)
	vel_pedida = horizontal
	velocity.x = horizontal.x
	velocity.z = horizontal.y

	if Input.is_action_just_pressed("jump") and is_on_floor() and agachado < 0.5 and not bloqueado:
		velocity.y = jump_force
		floor_snap_length = 0.0
	elif is_on_floor():
		floor_snap_length = snap_distance

	var y_antes := global_position.y
	var estaba_en_suelo := is_on_floor()
	if estaba_en_suelo and direction != Vector3.ZERO:
		_subir_escalon(delta)
	move_and_slide()

	# En un escalón la cápsula sube o baja de golpe: la cámara lo acompaña suave
	var escala := global_basis.get_scale().y
	var salto := global_position.y - y_antes
	if estaba_en_suelo and is_on_floor() and absf(salto) > 0.035 * escala:
		camera.position.y -= salto / escala

	check_interaction()

# Adelante a velocidad normal; de costado y para atrás, más lento (mezcla en diagonal)
func _factor_direccion(eje: Vector2) -> float:
	if eje.length_squared() < 0.0001:
		return 1.0
	var d := eje.normalized()
	var adelante := maxf(-d.y, 0.0)
	var atras := maxf(d.y, 0.0)
	var costado := absf(d.x)
	return (adelante + atras * factor_atras + costado * factor_costado) / (adelante + atras + costado)

# move_and_slide solo no sube escalones: si adelante hay uno (y no una pared
# ni una rampa), sube el cuerpo a su altura. La colisión es un cilindro, porque
# el fondo redondo de una cápsula queda apoyado en el borde del escalón.
func _subir_escalon(delta: float) -> void:
	var escala := global_basis.get_scale().y
	var avance := Vector3(velocity.x, 0.0, velocity.z) * delta
	if avance.length() < 0.0005 or velocity.y > 1.5:
		return                              # saltando (subiendo una rampa la velocidad y es menor)
	var choque := KinematicCollision3D.new()
	if not test_move(global_transform, avance, choque):
		return                              # no hay nada adelante
	if choque.get_normal().angle_to(Vector3.UP) <= floor_max_angle:
		return                              # es una rampa: la resuelve move_and_slide
	var arriba := Vector3.UP * altura_escalon * escala
	if test_move(global_transform, arriba):
		return                              # techo
	if test_move(global_transform.translated(arriba), avance):
		return                              # es una pared, no un escalón
	var elevado := global_transform.translated(arriba + avance)
	if not test_move(elevado, -arriba, choque):
		return                              # adelante no hay piso
	if choque.get_normal().angle_to(Vector3.UP) > floor_max_angle:
		return
	# Aunque sea un borde de milímetros: el fondo plano del cilindro se engancha igual
	var subida := elevado.origin.y + choque.get_travel().y - global_position.y
	if subida > 0.0:
		global_position.y += subida + 0.002 * escala

# ----------------------------------------------------------
#  Cámara: baja al agacharse, se asoma al mirar hacia abajo y
#  acompaña los pasos del cuerpo (el balanceo lo calcula el cuerpo)
# ----------------------------------------------------------
func _process(delta):
	if is_transitioning:
		return
	var objetivo: Vector3 = camara_base
	objetivo.y -= bajada_camara_agachado * agachado
	var mirando_abajo := clampf(-pitch / deg_to_rad(limite_vertical), 0.0, 1.0)
	objetivo += Vector3(0.0, -0.04, -0.15) * mirando_abajo
	if cuerpo:
		objetivo += cuerpo.offset_camara
	objetivo += efectos.desplazamiento
	camera.position = camera.position.lerp(objetivo, 1.0 - exp(-25.0 * delta))

	# Se inclina un poquito al caminar de costado
	var lateral := velocity.dot(global_transform.basis.x.normalized())
	inclinacion_camara = lerpf(inclinacion_camara, -lateral * 0.006, 1.0 - exp(-8.0 * delta))

	_mirar_al_foco(delta)
	camera.rotation = Vector3(pitch, 0.0, inclinacion_camara) + efectos.rotacion

# ----------------------------------------------------------
#  Cámara en diálogos (la maneja el autoload Dialogos)
#  - libre: normal.
#  - pesada: el mouse mueve menos; si hay foco (el que habla), la
#    vista vuelve sola a su cara, apartarla cuesta cada vez más
#    y no se puede alejar de él más de distancia_maxima_dialogo.
#  - fija: no se mira ni se camina; si hay foco, lo mira.
# ----------------------------------------------------------
func camara_dialogo(modo: String, foco: Node3D) -> void:
	modo_camara = modo
	foco_dialogo = foco

func bloquear_movimiento(razon: String, activo: bool) -> void:
	if activo:
		bloqueos_movimiento[razon] = true
	else:
		bloqueos_movimiento.erase(razon)

func bloquear_interaccion(razon: String, activo: bool) -> void:
	if activo:
		bloqueos_interaccion[razon] = true
	else:
		bloqueos_interaccion.erase(razon)

func temblar(segundos: float, fuerza: float) -> void:
	efectos.temblar(segundos, fuerza)

func vista_nublada(segundos: float) -> void:
	efectos.vista_nublada(segundos)

# Vibración continua (por ejemplo, el tren en marcha). 0 la apaga.
func vibrar(fuerza: float) -> void:
	efectos.vibracion = fuerza

func _movimiento_bloqueado() -> bool:
	return not bloqueos_movimiento.is_empty() or modo_camara == "fija"

func _hay_foco() -> bool:
	return modo_camara != "libre" and foco_dialogo != null and is_instance_valid(foco_dialogo)

# Cuánto hay que girar (x: horizontal, y: vertical) para mirar la cara del foco
func _error_mirada() -> Vector2:
	var direccion: Vector3 = Dialogos.punto_mirada(foco_dialogo) - camera.global_position
	var plano := Vector3(direccion.x, 0.0, direccion.z)
	var adelante := -global_basis.z
	adelante.y = 0.0
	if plano.length() < 0.05 or adelante.length() < 0.01:
		return Vector2.ZERO
	var giro := adelante.normalized().signed_angle_to(plano.normalized(), Vector3.UP)
	return Vector2(giro, atan2(direccion.y, plano.length()) - pitch)

# Con cámara pesada, mirar hacia el que habla es normal, pero apartarse
# cuesta cada vez más hasta desvio_maximo (como una cabeza muy pesada)
func _frenar_mirada(giro: Vector2) -> Vector2:
	if not _hay_foco():
		return giro
	var error := _error_mirada()
	var maximo := Vector2(deg_to_rad(desvio_maximo), deg_to_rad(desvio_maximo) * 0.6)
	return Vector2(_frenar_eje(giro.x, error.x, maximo.x), _frenar_eje(giro.y, error.y, maximo.y))

func _frenar_eje(giro: float, error: float, maximo: float) -> float:
	if giro * error > 0.0:
		return giro                      # hacia el que habla: libre
	giro *= clampf(1.0 - absf(error) / maximo, 0.0, 1.0)
	# Un tirón muy grande de mouse no puede pasarse del máximo
	var queda := error - giro
	if absf(error) <= maximo and absf(queda) > maximo:
		giro = error - signf(queda) * maximo
	return giro

# La vista vuelve sola hacia la cara del que habla
func _mirar_al_foco(delta: float) -> void:
	if not _hay_foco():
		return
	var error := _error_mirada()
	var velocidad := retorno_pesada
	if modo_camara == "pesada":
		var zona := deg_to_rad(zona_libre)
		error.x = signf(error.x) * maxf(absf(error.x) - zona, 0.0)
		error.y = signf(error.y) * maxf(absf(error.y) - zona * 0.6, 0.0)
	else:
		velocidad = retorno_fija
	var k := 1.0 - exp(-velocidad * delta)
	rotate_y(error.x * k)
	var limite := deg_to_rad(limite_vertical)
	pitch = clampf(pitch + error.y * k, -limite, limite)

# Mientras hablan no se puede alejar del que habla: se le saca a la
# velocidad la parte que lo aleja
func _limitar_distancia(horizontal: Vector2) -> Vector2:
	if not _hay_foco():
		return horizontal
	var al_foco := Vector2(foco_dialogo.global_position.x - global_position.x,
		foco_dialogo.global_position.z - global_position.z)
	var distancia := al_foco.length()
	if distancia <= distancia_maxima_dialogo * global_basis.get_scale().y:
		return horizontal
	var direccion := al_foco / distancia
	var alejandose := -horizontal.dot(direccion)
	if alejandose > 0.0:
		horizontal += direccion * alejandose
	return horizontal

# ----------------------------------------------------------
#  Agacharse: achica la cápsula; no se para si hay techo encima
# ----------------------------------------------------------
func _actualizar_agachado(delta: float) -> void:
	var quiere := puede_agacharse and Input.is_action_pressed("crouch")
	if not quiere and agachado > 0.0 and not _hay_lugar_para_pararse():
		quiere = true
	agachado = move_toward(agachado, 1.0 if quiere else 0.0, delta * 3.5)
	var alto := lerpf(altura_parado, altura_agachado, agachado)
	colision.shape.height = alto
	colision.position.y = -(altura_parado - alto) * 0.5

# Revisa solo el espacio que ocupa la parte de arriba del cuerpo al pararse
func _hay_lugar_para_pararse() -> bool:
	var escala := global_basis.get_scale().y
	if consulta_techo.shape == null:
		consulta_techo.shape = CylinderShape3D.new()
	var alto := (altura_parado - altura_agachado) * escala
	consulta_techo.shape.radius = colision.shape.radius * 0.95 * escala
	consulta_techo.shape.height = alto
	consulta_techo.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * (altura_parado * 0.5 * escala - alto * 0.5))
	consulta_techo.exclude = [get_rid()]
	consulta_techo.collision_mask = collision_mask
	return get_world_3d().direct_space_state.intersect_shape(consulta_techo, 1).is_empty()

# Si project.godot no tiene las acciones nuevas (por ejemplo, si el editor lo
# pisó), las crea al arrancar para que correr y agacharse funcionen igual.
func _asegurar_acciones() -> void:
	var teclas := {"run": [KEY_SHIFT], "crouch": [KEY_CTRL, KEY_C]}
	for accion in teclas:
		if InputMap.has_action(accion):
			continue
		InputMap.add_action(accion)
		for tecla in teclas[accion]:
			var evento := InputEventKey.new()
			evento.physical_keycode = tecla
			InputMap.action_add_event(accion, evento)

func check_interaction():
	if not bloqueos_interaccion.is_empty() or not raycast.is_colliding():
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
			interaction_label.visible = interaction_label.text != ""
			if interaction_label.text == "":
				return   # por ahora no se puede usar (por ejemplo, un diálogo ya visto)

			if Input.is_action_just_pressed("interact"):
				# Sonido de puerta solo en puertas que abren de verdad
				if door_sound.stream and not target.get("bloqueada") and not target is DisparadorDialogo:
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
	if not en_cinematica:      # una cinemática devuelve el control ella misma
		is_transitioning = false

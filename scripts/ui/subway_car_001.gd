extends Node3D

# --- Referencias ---
@onready var tren_body = $AnimatableBody3D
@onready var sonido = $AnimatableBody3D/AudioStreamPlayer3D
@onready var boton = find_child("BotonTren", true, false)

# --- Configuración (Tus distancias originales) ---
const POS_INICIAL = Vector3(-20.0, 0, 0)
const POS_FUERA = Vector3(150.0, 0, 0)
const POS_ESTACION = Vector3(45.822, 0, 0)

# --- Tus velocidades originales ---
@export var velocidad_pasada: float = 6.0
@export var velocidad_frenado: float = 7.0

var esta_vibrando: bool = false
var interactuable: bool = false

func _ready():
	global_position = POS_INICIAL
	apagar_boton()
	
	if sonido: 
		sonido.stop()
	
	await get_tree().create_timer(4.0).timeout
	# la escena (estacion.gd) puede manejar el tren a mano: pasar_rapido() y llegar()
	if get_meta("manual", false):
		return
	iniciar_secuencia()

signal paso_rapido      # el tren rápido está pasando frente al andén
signal llego            # el tren lento paró y abrió las puertas

func iniciar_secuencia():
	await pasar_rapido()
	await llegar()

func pasar_rapido():
	# FASE 1: PASADA RÁPIDA
	esta_vibrando = true
	if sonido: 
		sonido.play()
	
	var t1 = create_tween().set_trans(Tween.TRANS_LINEAR)
	# Usando tu velocidad_pasada original
	t1.tween_property(self, "global_position", POS_FUERA, velocidad_pasada)
	get_tree().create_timer(velocidad_pasada * 0.3).timeout.connect(func(): paso_rapido.emit())
	await t1.finished
	
	# RESET INVISIBLE
	esta_vibrando = false
	if sonido: 
		sonido.stop()
		
	global_position.y = -500 
	await get_tree().create_timer(2.0).timeout
	
	global_position = POS_INICIAL
	global_position.y = 0

func llegar():
	# FASE 2: LLEGADA LENTA
	if sonido: 
		sonido.play()
		
	var t2 = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	# Usando tu velocidad_frenado original
	t2.tween_property(self, "global_position", POS_ESTACION, velocidad_frenado)
	await t2.finished
	
	if sonido:
		sonido.stop()
		
	abrir_puertas()

func abrir_puertas():
	var p_izq = find_child("PuertaIzquierda", true, false)
	var p_der = find_child("PuertaDerecha", true, false)
	
	if p_izq and p_der:
		var t = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		# Tiempos de apertura originales: 10.0 y 10.3 segundos
		t.parallel().tween_property(p_izq, "position:x", p_izq.position.x + 0.6, 10.0)
		t.parallel().tween_property(p_der, "position:x", p_der.position.x - 0.6, 10.3)
		await t.finished
		
	encender_boton()
	llego.emit()

func apagar_boton():
	interactuable = false
	if boton:
		boton.visible = false
		for child in boton.get_children():
			if child is CollisionShape3D: child.disabled = true

func encender_boton():
	if boton:
		boton.visible = true
		for child in boton.get_children():
			if child is CollisionShape3D: child.disabled = false
		interactuable = true

func _physics_process(_delta):
	# Vibración aplicada al cuerpo para no romper el movimiento global
	if tren_body:
		if esta_vibrando:
			tren_body.position = Vector3(randf_range(-0.03, 0.03), randf_range(-0.03, 0.03), 0)
		else:
			tren_body.position = tren_body.position.lerp(Vector3.ZERO, 0.1)

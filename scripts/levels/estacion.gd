extends Node3D

# ============================================================
#  ESTACIÓN DE TREN — escena 3 del guion
#
#  Mateo y Lucas bajan del hall al andén. El orden:
#   1. Lucas camina adelante y habla mirando al frente (estacion_anden).
#   2. Pasa el tren rápido: ruido total, temblor (estacion_tren_rapido).
#      Cuando se calma, Valeria está al final del andén, de espaldas.
#      Si el jugador camina hacia ella, la distancia no baja: el andén
#      "se estira". "Ey. El tren ya viene." Al darse vuelta y volver a
#      mirar, ya no está.
#   3. Esperando el tren, Lucas le muestra una foto en el celular, sin
#      dársela del todo (estacion_foto).
#   4. Llega el tren lento, abre las puertas. Lucas sube primero y se
#      da vuelta desde adentro: "¿Venís?" (estacion_subir). Al final del
#      andén, una figura oscura sentada en un banco. No es Valeria.
#  Para subir, E sobre el tren (puerta del tren.gd → tren.tscn).
#  El tren (scripts/ui/subway_car_001.gd) se maneja a mano: meta "manual".
# ============================================================

const Acompanante := preload("res://scripts/characters/acompanante.gd")
const MODELO_LUCAS := preload("res://models/characters/protas/lucas/lucas.glb")
const LOCO_LUCAS := preload("res://models/animaciones/locomocion_lucas.res")
const VALERIA := preload("res://scenes/characters/valeria.tscn")

const PISO_ANDEN := -3.52
# Recorrido de Lucas: del hall, por la rampa, a lo largo del andén
const RECORRIDO := [
	Vector3(0.6, 0.7, 7.4), Vector3(1.4, 0.6, 7.5), Vector3(7.8, PISO_ANDEN, 7.5),
	Vector3(15.0, PISO_ANDEN, 7.4), Vector3(22.0, PISO_ANDEN, 7.0),
]
const ESPERA_TREN := Vector3(34.6, PISO_ANDEN, 6.2)      # cerca de donde va a quedar la puerta
const PUERTA_TREN := Vector3(36.4, PISO_ANDEN, 4.6)      # frente a la puerta abierta
const ADENTRO_TREN := Vector3(36.4, PISO_ANDEN, 2.4)     # adentro, del otro lado de la puerta
const FINAL_ANDEN := Vector3(45.6, PISO_ANDEN, 8.2)      # Valeria
const BANCO_FIGURA := Vector3(44.8, PISO_ANDEN, 11.3)    # la figura sentada (mira a las vías, -Z)

@onready var jugador = $CharacterBody3D
@onready var tren: Node3D = $Tren

var _lucas: Node3D
var _acompanante
var _valeria: Node3D
var _valeria_lejos := false        # el andén que se estira
var _distancia_valeria := 0.0
var _inspeccion: Inspeccion
var _foto: Texture2D
var _cuerpo_tren: CollisionObject3D
var _etapa := 0


func _enter_tree() -> void:
	# el tren lo maneja esta escena (no arranca solo a los 4 s)
	var t := get_node_or_null("Tren")
	if t:
		t.set_meta("manual", true)


func _ready() -> void:
	_inspeccion = Inspeccion.new()
	add_child(_inspeccion)
	# no se puede subir al tren hasta que llega el lento y abre
	_cuerpo_tren = tren.get_node_or_null("AnimatableBody3D") as CollisionObject3D
	if _cuerpo_tren:
		_cuerpo_tren.collision_layer &= ~4
	_lucas = MODELO_LUCAS.instantiate()
	_lucas.name = "Lucas"
	add_child(_lucas)
	_acompanante = Acompanante.new()
	_acompanante.name = "Acompanante"
	add_child(_acompanante)
	var puntos: Array[Vector3] = []
	for p in RECORRIDO:
		puntos.append(p)
	var datos := []
	for i in puntos.size():
		datos.append({})
	datos[-1] = {"espera": "orden", "mira": Vector3(26.0, -2.0, 2.0)}
	_acompanante.preparar(_lucas, jugador, puntos, datos)
	Dialogos.registrar_personaje("lucas", _lucas, Gestos.REPOSO)
	Dialogos.evento.connect(_al_evento)
	Dialogos.conversacion_terminada.connect(_al_terminar_conversacion)
	tren.connect("paso_rapido", _al_pasar_tren_rapido)
	tren.connect("llego", _al_llegar_tren)
	_foto = await FotoVieja.sacar(self)
	await get_tree().create_timer(2.0, false).timeout
	Dialogos.iniciar("estacion_anden")


func _process(delta: float) -> void:
	# el andén que se estira: mientras el jugador camina hacia ella, ella queda igual de lejos
	if _valeria_lejos and _valeria and _valeria.visible:
		var d: float = _valeria.global_position.x - jugador.global_position.x
		if d < _distancia_valeria:
			_valeria.global_position.x = minf(jugador.global_position.x + _distancia_valeria, 49.6)
	# esperando el tren: cuando el jugador se acerca a Lucas, saca el celular
	if _etapa == 2 and not Dialogos.esta_activa():
		if jugador.global_position.distance_to(_acompanante.raiz.global_position) < 3.2:
			_etapa = 3
			Dialogos.avisar("esperando_tren")


# ----------------------------------------------------------
#  El orden de la escena
# ----------------------------------------------------------
func _al_terminar_conversacion(id: String) -> void:
	match id:
		"estacion_anden":
			_etapa = 1
			await get_tree().create_timer(2.5, false).timeout
			tren.call("pasar_rapido")
		"estacion_tren_rapido":
			# Lucas va a esperar el tren cerca de donde para la puerta
			_mover_lucas([ESPERA_TREN], {"mira": Vector3(ESPERA_TREN.x, -2.0, 1.0)})
			_etapa = 2
		"estacion_foto":
			await get_tree().create_timer(3.0, false).timeout
			tren.call("llegar")


func _al_pasar_tren_rapido() -> void:
	Dialogos.avisar("tren_rapido")


func _al_llegar_tren() -> void:
	if _cuerpo_tren:
		_cuerpo_tren.collision_layer |= 4
	_figura_sentada()
	Dialogos.avisar("tren_llega")


func _al_evento(nombre: String, p: Dictionary) -> void:
	match nombre:
		"valeria_aparece":
			if p.get("lugar", "") == "final_anden":
				_valeria_al_final()
		"valeria_desaparece":
			_valeria_se_va()
		"inspeccionar":
			if p.get("objeto", "") == "celular_lucas_foto":
				_mostrar_celular()
		"lucas_accion":
			if p.get("accion", "") == "subir_tren":
				_lucas_sube()
		"silencio":
			_silencio(float(p.get("segundos", 0.5)))


# Valeria al final del andén, de espaldas. La charla espera a que el jugador
# camine hacia ella (o a que pasen unos segundos).
func _valeria_al_final() -> void:
	Dialogos.retener()
	_valeria = VALERIA.instantiate()
	_valeria.set("mirar_al_jugador", false)
	add_child(_valeria)
	var marca := Marker3D.new()
	add_child(marca)
	marca.global_position = FINAL_ANDEN
	marca.rotation.y = PI / 2.0      # de espaldas: mira a +X, al fondo
	_valeria.call("aparecer", marca)
	_distancia_valeria = FINAL_ANDEN.x - jugador.global_position.x
	_valeria_lejos = true
	var desde: Vector3 = jugador.global_position
	var t := 0.0
	while t < 12.0 and jugador.global_position.distance_to(desde) < 7.0:
		t += get_process_delta_time()
		await get_tree().process_frame
	Dialogos.soltar()


# "El jugador se da vuelta. Cuando vuelve a mirar, Valeria no está."
func _valeria_se_va() -> void:
	if _valeria == null:
		return
	_valeria_lejos = false
	var t := 0.0
	while t < 20.0:
		t += get_process_delta_time()
		var cam: Camera3D = jugador.camera
		var hacia := (_valeria.global_position + Vector3.UP - cam.global_position).normalized()
		if (-cam.global_basis.z).dot(hacia) < 0.5:
			break
		await get_tree().process_frame
	_valeria.call("desaparecer")


func _mostrar_celular() -> void:
	Dialogos.retener()
	await get_tree().create_timer(0.6, false).timeout
	var textura: Texture2D = null
	if _foto:
		# solo un pedazo de la pantalla: la foto no se ve completa
		var img := _foto.get_image()
		var w := img.get_width()
		var h := img.get_height()
		var recorte := img.get_region(Rect2i(int(w * 0.18), int(h * 0.12), int(w * 0.62), int(h * 0.7)))
		recorte.resize(int(recorte.get_width() * 0.55), int(recorte.get_height() * 0.55))
		textura = ImageTexture.create_from_image(recorte)
	await _inspeccion.mostrar(textura, "La pantalla del celular de Lucas.",
		"Una foto impresa y escaneada. Tres chicos, una escuela. Lucas no te la da: la gira un poco hacia vos.")
	Dialogos.soltar()


# "Las puertas abren. Lucas entra primero y se da vuelta desde adentro."
func _lucas_sube() -> void:
	Dialogos.retener()
	_mover_lucas([PUERTA_TREN, ADENTRO_TREN], {})
	while _acompanante.falta() > 0.05:
		await get_tree().process_frame
	_acompanante.activo = false
	var raiz: Node3D = _acompanante.raiz
	raiz.rotation.y = 0.0   # de cara al andén (+Z)
	await get_tree().create_timer(0.6, false).timeout
	Dialogos.soltar()


func _mover_lucas(destinos: Array, datos_final: Dictionary) -> void:
	var puntos: Array[Vector3] = [_acompanante.raiz.global_position]
	for d in destinos:
		puntos.append(d)
	var datos := []
	for i in puntos.size():
		datos.append({})
	datos[-1] = datos_final.duplicate()
	datos[-1]["espera"] = "orden"
	_acompanante.cambiar_recorrido(puntos, datos)
	_acompanante.guiar = false
	_acompanante.activo = true


# Al final del andén, alguien sentado en un banco. Oscuro, de espaldas a la luz.
# "Es solo un pasajero que llegó tarde."
func _figura_sentada() -> void:
	var banco := MeshInstance3D.new()
	var caja := BoxMesh.new()
	caja.size = Vector3(1.6, 0.45, 0.45)
	banco.mesh = caja
	var madera := StandardMaterial3D.new()
	madera.albedo_color = Color(0.16, 0.14, 0.12)
	madera.roughness = 0.9
	banco.material_override = madera
	add_child(banco)
	banco.global_position = BANCO_FIGURA + Vector3(0, 0.225, 0.12)
	var figura := MODELO_LUCAS.instantiate() as Node3D
	figura.name = "Figura"
	add_child(figura)
	figura.global_position = BANCO_FIGURA
	figura.rotation.y = PI   # mira a -Z, a las vías
	var oscuro := StandardMaterial3D.new()
	oscuro.albedo_color = Color(0.05, 0.05, 0.055)
	oscuro.roughness = 0.95
	for m: MeshInstance3D in figura.find_children("*", "MeshInstance3D", true, false):
		m.material_override = oscuro
	var ap := Gestos.preparar(figura, LOCO_LUCAS)
	ap.play("gestos/sentado")


func _silencio(segundos: float) -> void:
	var master := AudioServer.get_bus_index("Master")
	var antes := AudioServer.get_bus_volume_db(master)
	AudioServer.set_bus_volume_db(master, -40.0)
	await get_tree().create_timer(segundos, false).timeout
	create_tween().tween_method(func(v: float) -> void: AudioServer.set_bus_volume_db(master, v), -40.0, antes, 0.6)

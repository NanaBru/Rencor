extends Node3D

# ============================================================
#  INTERIOR DE LA ESCUELA — escenas 6 y 7 del guion
#
#  Mateo entra solo: Lucas se fue "al club de jardinería" (en el
#  patio). Ver docs/arquitectura.md#escuela-por-dentro.
#
#  Escena 6 (todo opcional menos el pasillo):
#   - El banco de ellos, en el aula: M + V + L y una fecha (escuela_banco).
#   - Los baños: el espejo roto. Al mirarlo de cerca, en un fragmento
#     aparece Valeria detrás de Mateo; al darse vuelta no hay nadie y en
#     el piso queda un papel mojado que dice MATEO (escuela_banos).
#   - El cuarto del conserje: una mochila colgada con la foto de los
#     tres (escuela_conserje). La foto se saca de verdad (foto_vieja.gd).
#   - El pasillo: Valeria de espaldas junto a la puerta de la dirección.
#     Al poner la mano en la manija se da vuelta: la única vez que mira
#     de frente (escuela_pasillo).
#  Escena 7, la sala del director (la misma oficina del principio):
#   1. La llave del depósito en el gancho, sobre un tablero claro.
#   2. La carta, sin polvo. Con ella entra el piano (piano.gd).
#   3. Lucas entra (carta_leida → oficina_confesion), va a la ventana,
#      vuelve. Gestos por línea en dialogos/guion.json.
#   4. La muerte de Mateo: la cámara cae al piso, la linterna rueda. El
#      cuerpo queda igual que en la escena 0 (CuerpoTendido).
#   5. Valeria entra por la puerta, se arrodilla y le toma la mano.
#      Fundido, RENCOR, créditos (scenes/ui/creditos.tscn).
# ============================================================

const Acompanante := preload("res://scripts/characters/acompanante.gd")
const MODELO_LUCAS := preload("res://models/characters/protas/lucas/lucas.glb")
const MODELO_VALERIA := preload("res://models/characters/protas/valeria/valeria.glb")
const LOCO_VALERIA := preload("res://models/animaciones/locomocion_valeria.res")
const VALERIA := preload("res://scenes/characters/valeria.tscn")
const LLAVE := preload("res://models/props/llave_deposito.glb")
const LINTERNA := preload("res://scenes/props/linterna.tscn")
const INTERACTUABLE := preload("res://scripts/props/interactuable.gd")
const SONIDO_PUERTA := preload("res://audio/sfx/puerta.mp3")
const Respiracion := preload("res://scripts/audio/respiracion.gd")
const FUENTE_GRABADO := preload("res://ui/fuentes/SourceSans3.ttf")

const ESCENA_CREDITOS := "res://scenes/ui/creditos.tscn"
const FECHA := "17/9"          # la del banco y la de la carta: tres días antes

# La sala del director, en este nivel
const SALA := AABB(Vector3(-33.4, -0.5, 31.3), Vector3(9.0, 4.5, 7.8))
const PUERTA_SALA := Vector3(-25.4, 0.0, 34.2)        # adentro, junto a la puerta del pasillo
const GANCHO := Vector3(-24.95, 1.42, 33.2)            # desde acá, un rayo hacia la pared del fondo (-Z), al lado del corcho
const ESCRITORIO := Vector2(-28.2, 35.6)               # (x, z) donde queda la carta
const VENTANA := Vector3(-32.45, 0.0, 36.2)            # donde se para Lucas a mirar afuera
# Escena 6
const BANCO := Vector3(-14.97, 0.705, 13.59)           # la tapa del pupitre (no tiene colisión: va a mano)
const ESPEJO := Vector3(-1.62, 1.92, 42.93)            # sobre la mesada de los lavatorios, mirando a +Z
const MOCHILA := Vector3(-12.55, 1.45, 31.0)           # colgada en la pared del fondo del cuarto del conserje (mira a +Z)
const PUERTA_PASILLO := Vector3(-21.29, 0.0, 34.27)    # la puerta de la dirección, del lado del pasillo
const VALERIA_PASILLO := Vector3(-20.62, 0.0, 33.45)   # al lado de la puerta, mirándola (de espaldas al que llega)
const CAPA_SOLO_REFLEJO := 20

@onready var jugador = $CharacterBody3D

var tiene_llave := false
var _llave: Node3D
var _carta: StaticBody3D
var _acompanante
var _lucas: Node3D
var _lucas_mira := Vector3.INF     # punto que mira Lucas parado (INF = Mateo)
var _sonido_puerta: AudioStreamPlayer3D
var _ambiente: AmbienteEscuela
var _piano: PianoCarta
var _inspeccion: Inspeccion
var _respiracion
var _espejo: EspejoRoto
var _foto: Texture2D
var _foto_lista := false
var _valeria_pasillo: Node3D
var _puerta_oficina: StaticBody3D
var _destino_oficina: Node3D
var _pasillo_visto := false
var _espejo_visto := false
var _cayo := false
var _cuerpo: Node3D


func _ready() -> void:
	# la sala no tenía colisiones (se atravesaban escritorios y paredes)
	var sala := get_node_or_null("Sala del del director")
	if sala:
		for malla: MeshInstance3D in sala.find_children("*", "MeshInstance3D", true, false):
			if malla.mesh and malla.mesh.get_faces().size() > 0 and malla.find_children("*", "StaticBody3D", false, false).is_empty():
				malla.create_trimesh_collision()
	# lo que solo se ve en el espejo, la cámara del jugador no lo ve
	jugador.camera.cull_mask &= ~(1 << (CAPA_SOLO_REFLEJO - 1))
	_ambiente = AmbienteEscuela.new()
	_ambiente.name = "Ambiente"
	_ambiente.jugador = jugador
	add_child(_ambiente)
	_piano = PianoCarta.new()
	_piano.name = "Piano"
	add_child(_piano)
	_inspeccion = Inspeccion.new()
	add_child(_inspeccion)
	_respiracion = Respiracion.new()
	_respiracion.name = "Respiracion"
	add_child(_respiracion)
	# las colisiones nuevas recién están para los rayos en el próximo cuadro de física
	await get_tree().physics_frame
	await get_tree().physics_frame
	_poner_llave()
	_poner_carta()
	_poner_banco()
	_poner_espejo()
	_poner_mochila()
	_preparar_pasillo()
	_sonido_puerta = AudioStreamPlayer3D.new()
	_sonido_puerta.stream = SONIDO_PUERTA
	add_child(_sonido_puerta)
	_sonido_puerta.global_position = PUERTA_SALA + Vector3(1.0, 1.2, 0.0)
	Dialogos.conversacion_terminada.connect(_al_terminar_conversacion)
	Dialogos.evento.connect(_al_evento)
	Dialogos.linea_iniciada.connect(_al_empezar_linea)
	# la foto se saca una vez, de antemano (es un render aparte)
	_foto = await FotoVieja.sacar(self)
	_foto_lista = true


func _process(delta: float) -> void:
	_revisar_espejo()
	_revisar_pasillo()
	# Lucas parado: mira a Mateo, o a donde diga la escena (la ventana)
	if _acompanante and _lucas and not _acompanante.activo and not _cayo:
		var raiz: Node3D = _acompanante.raiz
		var objetivo: Vector3 = jugador.global_position if _lucas_mira == Vector3.INF else _lucas_mira
		raiz.mover(raiz.global_position, objetivo - raiz.global_position, 3.0, delta)


# ----------------------------------------------------------
#  Eventos del guion
# ----------------------------------------------------------
func _al_evento(nombre: String, p: Dictionary) -> void:
	match nombre:
		"musica":
			match str(p.get("accion", "")):
				"entrar_piano":
					_piano.entrar(float(p.get("volumen", 0.3)))
				"subir":
					_piano.subir(float(p.get("volumen", 0.5)))
				"cortar":
					_piano.cortar()
		"silencio":
			_ambiente.silenciar(float(p.get("segundos", 1.0)))
		"ambiente":
			if p.get("nombre", "") == "respiracion_agitada":
				_respiracion.empezar(0.85)
		"inspeccionar":
			_inspeccionar(str(p.get("objeto", "")))
		"valeria_aparece":
			match str(p.get("lugar", "")):
				"reflejo_espejo":
					_valeria_en_el_espejo()
				"marco_puerta_oficina":
					_valeria_final()
		"valeria_desaparece":
			if _valeria_pasillo:
				_valeria_pasillo.call("desaparecer")
		"lucas_accion":
			if p.get("accion", "") == "ir_a_ventana":
				_lucas_a_la_ventana()
		"camara":
			if p.get("accion", "") == "caer_al_suelo":
				_caer()


func _al_empezar_linea(id: String, _personaje: String, _texto: String) -> void:
	match id:
		"cl_027":
			# "Ella se mató por eso." Lucas sigue mirando afuera
			pass
		"cl_029":
			# "La mataste." Se da vuelta
			_lucas_mira = Vector3.INF
		"cl_036":
			# "Eso no te da derecho—": da un paso hacia Mateo
			_lucas_paso_hacia_mateo()


func _al_terminar_conversacion(id: String) -> void:
	match id:
		"oficina_carta":
			_llega_lucas()
		"oficina_confesion":
			await get_tree().create_timer(2.0, false).timeout
			Cargador.cambiar_escena(ESCENA_CREDITOS)


# ----------------------------------------------------------
#  Inspección de objetos (evento "inspeccionar")
# ----------------------------------------------------------
func _inspeccionar(objeto: String) -> void:
	match objeto:
		"banco_iniciales":
			_inspeccion.mostrar(null, "M + V + L",
				"Grabado con la punta de un compás. Abajo, en letra más chica y cuidada: %s." % FECHA)
		"papel_mateo":
			_poner_papel()
		"foto_patio":
			while not _foto_lista:
				await get_tree().process_frame
			_inspeccion.mostrar(_foto, "Una foto vieja, doblada al medio.",
				"Un cuaderno vacío, un auricular roto. Y esto: los tres, en el patio, de día.")


# ----------------------------------------------------------
#  El banco de ellos (aula)
# ----------------------------------------------------------
func _poner_banco() -> void:
	# las iniciales, rayadas sobre la tapa
	for datos in [["M + V + L", 64, Vector3(0.02, 0.0, -0.08), 0.0], [FECHA, 34, Vector3(0.05, 0.0, 0.07), 0.0]]:
		var l := Label3D.new()
		l.text = datos[0]
		l.font = FUENTE_GRABADO
		l.font_size = datos[1]
		l.pixel_size = 0.0011
		l.modulate = Color(0.58, 0.53, 0.45, 0.85)
		l.outline_size = 0
		l.shaded = true
		l.double_sided = false
		add_child(l)
		l.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(90.0 + datos[3])) * Basis(Vector3.RIGHT, -PI / 2.0),
			BANCO + datos[2] + Vector3.UP * 0.0015)
	var cuerpo := _interactuable("BancoIniciales", "Presiona E para mirar el banco", "mirar_banco", BANCO + Vector3(0, 0.03, 0), Vector3(0.6, 0.08, 0.6))
	cuerpo.set("activo", true)


func mirar_banco(_quien = null) -> void:
	if not Dialogos.esta_activa():
		Dialogos.iniciar("escuela_banco")


# ----------------------------------------------------------
#  El espejo de los baños
# ----------------------------------------------------------
func _poner_espejo() -> void:
	_espejo = EspejoRoto.new()
	_espejo.name = "EspejoRoto"
	add_child(_espejo)
	_espejo.global_position = ESPEJO
	_espejo.camara_jugador = jugador.camera
	# el cuerpo del jugador no se refleja (en primera persona no tiene cabeza)
	for g: GeometryInstance3D in jugador.cuerpo.find_children("*", "GeometryInstance3D", true, false):
		g.layers = 1 << (EspejoRoto.CAPA_SIN_REFLEJO - 1)


func _revisar_espejo() -> void:
	if _espejo_visto or _espejo == null or Dialogos.esta_activa():
		return
	var cam: Camera3D = jugador.camera
	var hacia := ESPEJO - cam.global_position
	if hacia.length() > 3.2 or (cam.global_position.z - ESPEJO.z) < 0.4:
		return
	if (-cam.global_basis.z).dot(hacia.normalized()) < 0.88:
		return
	_espejo_visto = true
	Dialogos.iniciar("escuela_banos")


# Valeria, parada detrás de Mateo, solo en el reflejo. Un instante.
func _valeria_en_el_espejo() -> void:
	var v: Node3D = VALERIA.instantiate()
	v.set("mirar_al_jugador", true)
	add_child(v)
	var cam: Camera3D = jugador.camera
	var atras := -(-cam.global_basis.z)
	atras.y = 0.0
	atras = atras.normalized()
	var marca := Marker3D.new()
	add_child(marca)
	marca.global_position = Vector3(jugador.global_position.x, 0.04, jugador.global_position.z) + atras * 1.25 \
		+ atras.cross(Vector3.UP) * 0.4   # un poco al costado (que no la tape el caño)
	v.call("aparecer", marca)
	for vi: VisualInstance3D in v.find_children("*", "VisualInstance3D", true, false):
		if vi is GeometryInstance3D:
			vi.layers = 1 << (CAPA_SOLO_REFLEJO - 1)
	# su luz tenue de la cara la alumbra solo a ella (si no, a espaldas de la linterna no se ve)
	for luz: Light3D in v.find_children("*", "Light3D", true, false):
		luz.light_cull_mask = 1 << (CAPA_SOLO_REFLEJO - 1)
		luz.light_energy *= 2.5
	_papel_en = marca.global_position
	await get_tree().create_timer(1.3, false).timeout
	v.queue_free()
	marca.queue_free()

var _papel_en := Vector3.ZERO


# Donde tendría que estar parada: un papel doblado, mojado
func _poner_papel() -> void:
	var lugar := _papel_en if _papel_en != Vector3.ZERO else ESPEJO + Vector3(0, -1.88, 1.5)
	lugar.y = 0.05
	var papel := _interactuable("PapelMojado", "Presiona E para levantar el papel", "levantar_papel", lugar + Vector3(0, 0.02, 0), Vector3(0.25, 0.08, 0.25))
	var hoja := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(0.14, 0.1)
	hoja.mesh = plano
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.62, 0.6, 0.55)   # mojado: más oscuro y brillante
	mat.roughness = 0.35
	hoja.material_override = mat
	papel.add_child(hoja)
	hoja.position = Vector3(0, -0.018, 0)
	hoja.rotation.y = 0.6


func levantar_papel(quien = null) -> void:
	var papel := get_node_or_null("PapelMojado")
	if papel:
		papel.queue_free()
	_inspeccion.mostrar(null, "MATEO",
		"Un papel doblado, mojado. La tinta se corrió. Es lo único que se puede leer.")


# ----------------------------------------------------------
#  El cuarto del conserje: la mochila
# ----------------------------------------------------------
func _poner_mochila() -> void:
	var cuerpo := _interactuable("Mochila", "Presiona E para abrir la mochila", "abrir_mochila", MOCHILA, Vector3(0.3, 0.45, 0.3))
	var tela := StandardMaterial3D.new()
	tela.albedo_color = Color(0.17, 0.2, 0.24)
	tela.roughness = 0.92
	var mochila := Node3D.new()
	cuerpo.add_child(mochila)
	mochila.rotation.y = 0.0   # la espalda contra la pared (-Z)
	# el cuerpo de la mochila, un poco aplastado y caído
	var bolsa := MeshInstance3D.new()
	var capsula := CapsuleMesh.new()
	capsula.radius = 0.15
	capsula.height = 0.42
	bolsa.mesh = capsula
	bolsa.material_override = tela
	bolsa.scale = Vector3(1.0, 1.0, 0.55)
	bolsa.position = Vector3(0, -0.18, 0.06)
	mochila.add_child(bolsa)
	# la tapa y el bolsillo de adelante
	var tapa := MeshInstance3D.new()
	var caja := BoxMesh.new()
	caja.size = Vector3(0.24, 0.13, 0.1)
	tapa.mesh = caja
	var tela_osc := tela.duplicate() as StandardMaterial3D
	tela_osc.albedo_color = Color(0.12, 0.14, 0.17)
	tapa.material_override = tela_osc
	tapa.position = Vector3(0, -0.04, 0.1)
	tapa.rotation.x = -0.25
	mochila.add_child(tapa)
	var bolsillo := MeshInstance3D.new()
	var caja2 := BoxMesh.new()
	caja2.size = Vector3(0.2, 0.15, 0.06)
	bolsillo.mesh = caja2
	bolsillo.material_override = tela_osc
	bolsillo.position = Vector3(0, -0.26, 0.15)
	mochila.add_child(bolsillo)
	# la manija, colgada del gancho
	var manija := MeshInstance3D.new()
	var toro := TorusMesh.new()
	toro.inner_radius = 0.025
	toro.outer_radius = 0.035
	manija.mesh = toro
	manija.material_override = tela_osc
	manija.rotation.x = PI / 2.0
	manija.position = Vector3(0, 0.07, 0.0)
	mochila.add_child(manija)
	var gancho := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 0.006
	cil.bottom_radius = 0.006
	cil.height = 0.07
	gancho.mesh = cil
	var acero := StandardMaterial3D.new()
	acero.albedo_color = Color(0.3, 0.3, 0.32)
	acero.metallic = 1.0
	acero.roughness = 0.5
	gancho.material_override = acero
	gancho.rotation.x = PI / 2.0
	gancho.position = Vector3(0.0, 0.1, 0.03)
	cuerpo.add_child(gancho)


func abrir_mochila(_quien = null) -> void:
	if not Dialogos.esta_activa():
		Dialogos.iniciar("escuela_conserje")


# ----------------------------------------------------------
#  El pasillo: Valeria junto a la puerta de la dirección
# ----------------------------------------------------------
func _preparar_pasillo() -> void:
	_puerta_oficina = get_node_or_null("doors/StaticBody3DSalon12")
	if _puerta_oficina == null:
		return
	_destino_oficina = _puerta_oficina.get("target_position")
	# la manija pasa a ser de la escena (la primera vez, Valeria)
	_puerta_oficina.set_script(INTERACTUABLE)
	_puerta_oficina.set("texto", "Presiona E para entrar")
	_puerta_oficina.set("metodo", "manija_oficina")
	# lo que "desbloquear: puerta_oficina" busca en la escena
	var desbloqueo := Node.new()
	desbloqueo.name = "puerta_oficina"
	var s := GDScript.new()
	s.source_code = "extends Node\nsignal abierta\nfunc desbloquear() -> void:\n\tabierta.emit()\n"
	s.reload()
	desbloqueo.set_script(s)
	add_child(desbloqueo)
	desbloqueo.connect("abierta", _abrir_oficina)


func _revisar_pasillo() -> void:
	if _pasillo_visto or _valeria_pasillo or _puerta_oficina == null:
		return
	# aparece cuando el jugador dobla hacia la dirección, todavía lejos
	var p: Vector3 = jugador.global_position
	if p.x < -14.0 and p.x > -21.2 and p.z > 27.0 and p.z < 36.0:
		_valeria_pasillo = VALERIA.instantiate()
		_valeria_pasillo.set("mirar_al_jugador", false)
		add_child(_valeria_pasillo)
		var marca := Marker3D.new()
		add_child(marca)
		marca.global_position = VALERIA_PASILLO
		# de espaldas: mira a la puerta (-X)
		marca.rotation.y = atan2(-(PUERTA_PASILLO.x - VALERIA_PASILLO.x), -(PUERTA_PASILLO.z - VALERIA_PASILLO.z)) + PI
		_valeria_pasillo.call("aparecer", marca)
		Dialogos.registrar_personaje("valeria", _valeria_pasillo, Gestos.REPOSO)


func manija_oficina(_quien = null) -> void:
	if Dialogos.esta_activa():
		return
	if _pasillo_visto or _valeria_pasillo == null:
		_entrar_a_la_oficina()
		return
	_pasillo_visto = true
	_ambiente.callar(0.1)
	Dialogos.iniciar("escuela_pasillo")
	Dialogos.enfocar("valeria")
	# se da vuelta, despacio, hasta mirarlo de frente
	var desde: float = _valeria_pasillo.rotation.y
	var d: Vector3 = jugador.global_position - _valeria_pasillo.global_position
	var hasta := atan2(d.x, d.z)
	var t := create_tween()
	t.tween_method(func(a: float) -> void: _valeria_pasillo.rotation.y = lerp_angle(desde, hasta, a), 0.0, 1.0, 1.1) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _abrir_oficina() -> void:
	_ambiente.volver(1.0)
	_sonido_puerta.global_position = PUERTA_PASILLO + Vector3(0, 1.2, 0)
	_sonido_puerta.play()
	_entrar_a_la_oficina()


func _entrar_a_la_oficina() -> void:
	if _destino_oficina == null:
		return
	await jugador.fade_out(0.4)
	jugador.global_position = _destino_oficina.global_position
	await jugador.fade_in(0.4)


# ----------------------------------------------------------
#  La llave en el gancho
#  Antes casi no se veía (chica, oscura, contra una pared oscura):
#  ahora cuelga más abajo, de un tablero de madera clara con otros
#  ganchos vacíos, y el metal brilla con la linterna.
# ----------------------------------------------------------
func _poner_llave() -> void:
	# la pared del fondo de la sala (la del corcho): un rayo desde adentro
	var espacio := get_world_3d().direct_space_state
	var desde := GANCHO
	var r := espacio.intersect_ray(PhysicsRayQueryParameters3D.create(desde, desde + Vector3(0, 0, -4.0)))
	var pared: Vector3 = r["position"] if not r.is_empty() else Vector3(GANCHO.x, GANCHO.y, 31.35)
	var normal: Vector3 = r["normal"] if not r.is_empty() else Vector3.BACK
	var lado := normal.cross(Vector3.UP).normalized()
	var base := Basis(lado, Vector3.UP, normal)

	# el tablero
	var tablero := MeshInstance3D.new()
	var tabla := BoxMesh.new()
	tabla.size = Vector3(0.36, 0.22, 0.015)
	tablero.mesh = tabla
	var madera := StandardMaterial3D.new()
	madera.albedo_color = Color(0.72, 0.63, 0.5)
	madera.roughness = 0.8
	tablero.material_override = madera
	add_child(tablero)
	tablero.global_transform = Transform3D(base, pared + normal * 0.0075 + Vector3.UP * 0.03)
	var acero := StandardMaterial3D.new()
	acero.albedo_color = Color(0.3, 0.3, 0.32)
	acero.metallic = 1.0
	acero.roughness = 0.5
	# ganchos vacíos (la del depósito es la única llave que queda)
	for x in [-0.12, -0.04, 0.12]:
		var g := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.003
		c.bottom_radius = 0.003
		c.height = 0.03
		g.mesh = c
		g.material_override = acero
		add_child(g)
		g.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, normal)), pared + normal * 0.03 + lado * x + Vector3.UP * 0.07)

	var cuerpo := StaticBody3D.new()
	cuerpo.name = "LlaveDeposito"
	cuerpo.collision_layer = 4
	cuerpo.collision_mask = 0
	cuerpo.set_script(INTERACTUABLE)
	cuerpo.set("texto", "Presiona E para agarrar la llave")
	cuerpo.set("metodo", "agarrar_llave")
	add_child(cuerpo)
	var punto := pared + normal * 0.017 + lado * 0.04 + Vector3.UP * 0.07
	cuerpo.global_position = punto
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(0.14, 0.2, 0.14)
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
	clavo.material_override = acero
	cuerpo.add_child(clavo)
	clavo.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, normal)), punto)
	# la llave colgando del ojo, apoyada contra el tablero (la caña para abajo)
	_llave = LLAVE.instantiate()
	cuerpo.add_child(_llave)
	_llave.global_transform = Transform3D(base * Basis(Vector3.BACK, -PI / 2.0), punto + normal * 0.004 + Vector3.DOWN * 0.012)
	# bronce que brilla con la linterna
	var bronce := StandardMaterial3D.new()
	bronce.albedo_color = Color(0.78, 0.6, 0.36)
	bronce.metallic = 1.0
	bronce.roughness = 0.28
	for m: MeshInstance3D in _llave.find_children("*", "MeshInstance3D", true, false):
		if m.get_aabb().size.length() < 0.15:   # la llave sí; la etiqueta de cartón no
			for i in m.get_surface_override_material_count():
				var original := m.mesh.surface_get_material(i)
				if original is BaseMaterial3D and (original as BaseMaterial3D).metallic > 0.3:
					m.set_surface_override_material(i, bronce)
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
func _llega_lucas() -> void:
	await get_tree().create_timer(1.5, false).timeout
	_sonido_puerta.global_position = PUERTA_SALA + Vector3(1.0, 1.2, 0.0)
	_sonido_puerta.play()   # pasos, la puerta
	_lucas = MODELO_LUCAS.instantiate()
	_lucas.name = "Lucas"
	_lucas.scale = Vector3.ONE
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
	Dialogos.registrar_personaje("lucas", _lucas, Gestos.REPOSO)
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


# "Lucas no responde. Camina hacia la ventana. Mira afuera."
func _lucas_a_la_ventana() -> void:
	if _acompanante == null:
		return
	Dialogos.retener()
	var raiz: Node3D = _acompanante.raiz
	var puntos: Array[Vector3] = [raiz.global_position, _piso(VENTANA)]
	_acompanante.cambiar_recorrido(puntos)
	_acompanante.activo = true
	while _acompanante.falta() > 0.05:
		await get_tree().process_frame
	_acompanante.activo = false
	_lucas_mira = _piso(VENTANA) + Vector3(-3.0, 1.5, 0.0)
	await get_tree().create_timer(1.2, false).timeout
	Dialogos.soltar()


func _lucas_paso_hacia_mateo() -> void:
	if _acompanante == null:
		return
	var raiz: Node3D = _acompanante.raiz
	var hacia: Vector3 = jugador.global_position - raiz.global_position
	hacia.y = 0.0
	if hacia.length() < 1.6:
		return
	var puntos: Array[Vector3] = [raiz.global_position, _piso(raiz.global_position + hacia.normalized() * minf(hacia.length() - 1.3, 2.5))]
	_acompanante.cambiar_recorrido(puntos)
	_acompanante.activo = true
	while _acompanante.falta() > 0.05:
		await get_tree().process_frame
	_acompanante.activo = false


# ----------------------------------------------------------
#  La muerte de Mateo
#  "Lo que pasa después pasa rápido. Sin música. Sin aviso. La cámara
#  cae. El suelo de madera de cerca. La linterna rodando, iluminando
#  las patas de los muebles."
# ----------------------------------------------------------
func _caer() -> void:
	_cayo = true
	Dialogos.retener()
	var cam: Camera3D = jugador.camera
	var desde := cam.global_transform
	var pie := _piso(jugador.global_position)
	# el cuerpo, igual que en la escena 0: boca abajo, la cabeza hacia la puerta
	var hacia_puerta := _direccion_despejada(pie, PUERTA_SALA - pie)
	var giro := rad_to_deg(atan2(-hacia_puerta.x, -hacia_puerta.z))
	jugador.iniciar_cinematica(false)
	jugador.flashlight_light.visible = false
	_cuerpo = CuerpoTendido.crear(self, pie, giro, 0.12, 0.42)
	var sk: Skeleton3D = _cuerpo.find_children("*", "Skeleton3D", true, false)[0]
	var cabeza := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("mixamorig_Head")).origin
	_mano_mateo = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("mixamorig_RightHand")).origin
	# Lucas queda arriba, detrás de la cámara: se lo oye, no se lo ve
	if _acompanante:
		var raiz: Node3D = _acompanante.raiz
		raiz.global_position = _piso(pie - hacia_puerta * 1.1 + hacia_puerta.cross(Vector3.UP) * 0.5)
		raiz.rotation.y = atan2(-hacia_puerta.x, -hacia_puerta.z)   # mirando el cuerpo
	_ambiente.golpe(cabeza)
	# la cámara cae: a ras del piso, junto a la cabeza, de costado, mirando hacia la puerta
	# delante de la cabeza y del lado contrario a la mano: en cuadro quedan el brazo
	# estirado con la llave, el piso y la puerta al fondo
	var lado := hacia_puerta.cross(Vector3.UP)
	var signo := -signf((_mano_mateo - cabeza).dot(lado))
	if signo == 0.0:
		signo = 1.0
	var ojo := cabeza - hacia_puerta * 0.05 + lado * signo * 0.26 + Vector3.UP * 0.2
	var mira := pie + hacia_puerta * 4.0 + Vector3.UP * 0.35
	var arriba := (Basis(hacia_puerta, deg_to_rad(-48.0 * signo)) * Vector3.UP).normalized()
	var tomas := [
		{t = 0.0, pos = desde.origin, mira = desde.origin - desde.basis.z, parada = false, respira = 0.0},
		{t = 0.18, pos = desde.origin.lerp(ojo, 0.35) + Vector3.UP * 0.05, mira = desde.origin - desde.basis.z * 2.0 + Vector3.DOWN * 0.8, parada = false, respira = 0.0},
		{t = 0.5, pos = ojo, mira = mira, arriba = arriba, respira = 0.0},
		{t = 3.0, pos = ojo + Vector3.DOWN * 0.01, mira = mira, arriba = arriba, respira = 0.0015},
	]
	_linterna_que_rueda(pie + hacia_puerta * 0.6)
	var cine := CinematicaCamara.new()
	add_child(cine)
	cine.reproducir(cam, tomas)
	await get_tree().create_timer(0.6, false).timeout
	jugador.vista_nublada(2.5)
	await get_tree().create_timer(1.4, false).timeout
	Dialogos.soltar()

var _mano_mateo := Vector3.ZERO


# Hacia dónde queda la cabeza al caer: la dirección más despejada a ras del piso
# (sin escritorios en el medio), lo más cerca posible de la puerta. Por ahí entra Valeria.
func _direccion_despejada(desde: Vector3, preferida: Vector3) -> Vector3:
	preferida.y = 0.0
	preferida = preferida.normalized()
	var espacio := get_world_3d().direct_space_state
	var mejor := preferida
	var mejor_puntaje := -INF
	for grados in range(-90, 91, 15):
		var dir := preferida.rotated(Vector3.UP, deg_to_rad(grados))
		var largo := 6.0
		for alto in [0.2, 0.6]:
			var a: Vector3 = desde + Vector3.UP * alto
			var consulta := PhysicsRayQueryParameters3D.create(a, a + dir * 6.0)
			consulta.exclude = [jugador.get_rid()]
			var r := espacio.intersect_ray(consulta)
			if not r.is_empty():
				largo = minf(largo, a.distance_to(r.position))
		var puntaje := minf(largo, 4.0) - absf(grados) / 90.0 * 1.2
		if puntaje > mejor_puntaje:
			mejor_puntaje = puntaje
			mejor = dir
	return mejor


# La linterna de Mateo en el piso, rodando hasta quedar quieta, alumbrando las patas
func _linterna_que_rueda(lugar: Vector3) -> void:
	var l: Node3D = LINTERNA.instantiate()
	add_child(l)
	for c in l.find_children("*", "CollisionObject3D", true, false):
		(c as CollisionObject3D).collision_layer = 0
	var luz := SpotLight3D.new()
	luz.light_energy = 3.0
	luz.spot_range = 9.0
	luz.spot_angle = 24.0
	luz.light_color = Color(1.0, 0.95, 0.85)
	luz.shadow_enabled = true
	l.add_child(luz)
	l.global_position = lugar + Vector3.UP * 0.03
	var ang := randf() * TAU
	var vuelta := 5.0
	var t := 0.0
	while t < 3.2:
		var dt := get_process_delta_time()
		t += dt
		var vel := vuelta * exp(-t * 1.3)
		ang += vel * dt
		l.global_transform = Transform3D(Basis(Vector3.UP, ang) * Basis(Vector3.BACK, PI / 2.0), l.global_position)
		luz.global_transform = Transform3D(Basis(Vector3.UP, ang), l.global_position)
		await get_tree().process_frame


# ----------------------------------------------------------
#  Valeria, al final
#  "En el marco de la puerta: Valeria. De frente. Quieta. Mirando a
#  Mateo en el suelo. Camina hacia él. Lento. Se arrodilla. Le toma la
#  mano. No dice nada."
# ----------------------------------------------------------
func _valeria_final() -> void:
	Dialogos.retener()
	_ambiente.callar(2.0)
	var v: Node3D = MODELO_VALERIA.instantiate()
	v.name = "ValeriaFinal"
	add_child(v)
	var puerta := _piso(PUERTA_SALA)
	var mano: Vector3 = _mano_mateo if _mano_mateo != Vector3.ZERO else jugador.global_position
	var hacia: Vector3 = puerta - mano
	hacia.y = 0.0
	# se arrodilla al lado de la mano, del lado de la puerta, mirándolo
	var lado: Vector3 = hacia.normalized().cross(Vector3.UP)
	var rodilla := _piso(mano + hacia.normalized() * 0.35 + lado * 0.45)
	var a := Acompanante.new()
	a.name = "ValeriaCaminando"
	add_child(a)
	var puntos: Array[Vector3] = [puerta, rodilla]
	a.preparar(v, jugador, puntos, [], LOCO_VALERIA)
	a.guiar = false
	a.activo = false
	# quieta en el marco, de frente
	var raiz: Node3D = a.raiz
	raiz.rotation.y = atan2(hacia.x, hacia.z)
	await get_tree().create_timer(2.5, false).timeout
	a.activo = true
	while a.falta() > 0.05:
		await get_tree().process_frame
	a.activo = false
	var hacia_mano: Vector3 = mano - raiz.global_position
	var giro_final := atan2(-hacia_mano.x, -hacia_mano.z)
	var t := create_tween()
	t.tween_property(raiz, "rotation:y", giro_final, 0.6)
	await t.finished
	var ap := v.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	ap.play("gestos/tomar_mano", 0.4)
	await get_tree().create_timer(3.6, false).timeout
	# silencio absoluto al tomarle la mano; después vuelve el piano, más suave
	await get_tree().create_timer(2.0, false).timeout
	Dialogos.soltar()


func _piso(p: Vector3) -> Vector3:
	var desde := Vector3(p.x, 2.0, p.z)
	var consulta := PhysicsRayQueryParameters3D.create(desde, desde + Vector3.DOWN * 4.0)
	consulta.exclude = [jugador.get_rid()]
	var r := get_world_3d().direct_space_state.intersect_ray(consulta)
	return r["position"] if not r.is_empty() else Vector3(p.x, 0.07, p.z)


# Un StaticBody3D que se usa con E (capa 4, la que ve el rayo del jugador)
func _interactuable(nombre: String, texto: String, metodo: String, lugar: Vector3, tam: Vector3) -> StaticBody3D:
	var cuerpo := StaticBody3D.new()
	cuerpo.name = nombre
	cuerpo.collision_layer = 4
	cuerpo.collision_mask = 0
	cuerpo.set_script(INTERACTUABLE)
	cuerpo.set("texto", texto)
	cuerpo.set("metodo", metodo)
	add_child(cuerpo)
	cuerpo.global_position = lugar
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = tam
	forma.shape = caja
	cuerpo.add_child(forma)
	return cuerpo

class_name CuerpoProcedural
extends Node3D

# ============================================================
#  CUERPO DEL JUGADOR — RENCOR
#
#  Mueve el modelo de Mateo con captura de movimiento real
#  (dataset 100STYLE, ver tools/mocap/) y la ajusta por código:
#   - Mezcla en fase los ciclos de caminar y trotar (adelante,
#     atrás y los dos costados) según hacia dónde y qué tan
#     rápido va. Todos los ciclos arrancan con el pie izquierdo,
#     así se pueden mezclar sin que los pies se peleen.
#   - La cadera mira hacia donde mira la cámara: de costado
#     camina de costado de verdad (abre y junta las piernas), sin
#     girar el cuerpo.
#   - Si va más rápido que la persona capturada, el paso se alarga
#     y se apura (mitad y mitad): los pies no patinan.
#   - Pies sobre escalones y rampas: un rayo por pie e IK de dos
#     huesos; la rodilla apunta adonde apuntaba en la animación.
#   - Quieto, los pies quedan clavados en el piso. Si el cuerpo
#     gira, dan pasitos para acomodarse (no gira sobre su eje).
#   - La columna y la cabeza siguen la mirada; agacharse, saltar
#     y caer; la linterna en la mano derecha.
#
#  En primera persona la cabeza se "encoge" para no tapar la
#  cámara, y una copia invisible de la malla sigue proyectando la
#  sombra del cuerpo entero.
#
#  Las animaciones (`animaciones`) tienen que estar hechas para el
#  esqueleto del modelo y mirar hacia +Z: las genera
#  tools/mocap/importar_mocap.gd. Del jugador (el nodo padre) lee,
#  si existen: velocity, is_on_floor(), is_transitioning y
#  agachado (0..1).
# ============================================================

signal paso(lado: float, intensidad: float)   # cada vez que un pie apoya: -1 izquierdo, 1 derecho

const ModificadorCuerpo = preload("res://scripts/player/modificador_cuerpo.gd")
const ESCENA_LINTERNA := "res://scenes/props/linterna.tscn"
const IZQUIERDA := -1.0
const DERECHA := 1.0
const CAMINAR := ["caminar_adelante", "caminar_derecha", "caminar_atras", "caminar_izquierda"]
const TROTAR := ["correr_adelante", "correr_derecha", "correr_atras", "correr_izquierda"]
const AGACHAR := ["agachado_adelante", "agachado_derecha", "agachado_atras", "agachado_izquierda"]
const REPOSO := "reposo"
const REPOSO_AGACHADO := "agachado_reposo"

@export var modelo: Node3D          # instancia del .glb; si queda vacío, usa el primer hijo
@export var camara: Camera3D
@export var luz: SpotLight3D        # la linterna; sale de la mano cuando está encendida
@export var animaciones: AnimationLibrary = preload("res://models/animaciones/locomocion_mateo.res")
@export var primera_persona := true:
	set(valor):
		primera_persona = valor
		if listo:
			_aplicar_modo_camara()
@export var depurar := false:       # dibuja dónde va cada pie
	set(valor):
		depurar = valor
		if listo:
			_crear_depuracion()
## Para que en una escena el jugador sea otro personaje (en la oficina del principio es
## Lucas): el modelo, su escala (para que los ojos queden a la altura de la cámara) y sus
## animaciones. El modelo tiene que mirar a +Z, como los .glb (se gira solo).
@export var otro_modelo: PackedScene
@export var escala_otro_modelo := 1.0
@export var animaciones_otro_modelo: AnimationLibrary
## Lleva la linterna en la mano derecha (el jugador). Los NPC no.
@export var con_linterna := true
## Parado, usa lo que esté reproduciendo el AnimationPlayer del modelo (los gestos de un
## diálogo, por ejemplo) en vez del clip de reposo. Caminando manda la captura.
@export var usar_animacion_externa := false

@export_group("Marcha")
## De lo que le falta a la animación para llegar a la velocidad real, cuánto se pone
## apurando los pasos (el resto, alargándolos). 0.5 = mitad y mitad.
@export_range(0.0, 1.0) var reparto_cadencia := 0.5
@export_range(0.0, 1.0) var reparto_costado := 0.75   # lo mismo, caminando de costado
@export var paso_agachado := 0.65           # agachado, los pasos son así de largos (y más seguidos)
@export var trote_desde := 2.8              # m/s: arriba de esto mezcla el trote
@export var trote_hasta := 3.8
@export var separacion_pies := 0.1          # m desde el centro hasta cada pie (parado)
@export var giro_maximo_quieto := 55.0      # grados que gira el torso antes de mover los pies
@export var umbral_reacomodo := 0.14        # m que se aleja un pie (quieto) antes de dar un pasito
@export var altura_pasito := 0.06

@export_group("Cadera")
@export var bajada_agachado := 0.34          # solo si no hay clips de caminar agachado
@export var cabeza_bajo_camara := 0.1        # m: agachado, la base de la cabeza queda así de abajo de la cámara
@export var cabeza_detras_camara := 0.06     # m: y así de atrás

@export_group("Torso")
@export var inclinacion_por_aceleracion := 1.0   # grados por m/s²
@export var seguir_mirada := 0.3                 # cuánto se dobla la columna al mirar arriba/abajo

@export_group("Linterna")
@export var mano_linterna := Vector3(0.17, -0.21, -0.36)   # dónde va la mano, respecto de la cámara
@export var escala_linterna := 0.15


class Clip:
	var anim: Animation
	var largo := 1.0
	var velocidad := 0.0              # m/s, escalada al tamaño del modelo
	var angulo := 0.0                 # hacia dónde avanza: 0 adelante, +PI/2 derecha
	var pistas := PackedInt32Array()  # pistas de rotación que se mueven
	var huesos := PackedInt32Array()
	var pista_cadera := -1
	var reparto := 0.5                # cuánto se apura (vs. alarga) el paso para ir más rápido
	var contacto_izq := PackedFloat32Array()
	var contacto_der := PackedFloat32Array()
	var peso := 0.0

	func contacto(lado: float, t: float) -> float:
		var c := contacto_izq if lado < 0.0 else contacto_der
		if c.is_empty():
			return 1.0
		return c[int(t / largo * c.size()) % c.size()]


class Pie:
	var lado := 1.0
	var muslo := -1
	var rodilla := -1
	var tobillo := -1
	var punta := -1
	var largo_muslo := 0.0           # unidades del esqueleto
	var largo_pierna := 0.0
	var suelo := 0.0                 # altura del piso debajo (mundo, suavizada)
	var normal := Vector3.UP
	var contacto := 1.0              # 1 apoyado, según la animación
	var contacto_antes := 1.0
	var libre := Vector3.ZERO        # adónde lo lleva la animación (mundo)
	var objetivo := Vector3.ZERO     # adónde va el tobillo este frame (mundo)
	var polo := Vector3.ZERO         # hacia dónde apunta la rodilla en la animación (esqueleto)
	var frente := Vector3.ZERO       # hacia dónde apunta el pie, de costado a la pierna (esqueleto)
	var rot_anim := Basis.IDENTITY   # giro del pie en la animación (esqueleto)
	# quieto: clavado en el piso
	var fijo := false
	var peso_fijo := 0.0
	var fijo_pos := Vector3.ZERO
	var fijo_yaw := 0.0
	var en_paso := false
	var t := 0.0
	var desde := Vector3.ZERO
	var desde_yaw := 0.0
	var paso_pos := Vector3.ZERO
	var paso_yaw := 0.0
	var yaw_extra := 0.0


class Brazo:
	var lado := 1.0
	var clavicula := -1
	var brazo := -1
	var antebrazo := -1
	var mano := -1
	var largo_brazo := 0.0
	var largo_antebrazo := 0.0
	var dir_brazo := Vector3.ZERO
	var dir_antebrazo := Vector3.ZERO
	var dir_mano := Vector3.ZERO
	var bisagra_brazo := Vector3.ZERO
	var bisagra_antebrazo := Vector3.ZERO


var listo := false
var jugador: Node3D
var sk: Skeleton3D
var huesos := {}
var rest: Array[Transform3D] = []
var pies: Array[Pie] = []
var brazos: Array[Brazo] = []
var caminar: Array[Clip] = []
var trotar: Array[Clip] = []
var agachar: Array[Clip] = []
var reposo: Clip
var reposo_agachado: Clip
var animados := PackedInt32Array()
var suma_rot: Array[Quaternion] = []

# ejes del personaje en el espacio del esqueleto
var adelante_s := Vector3.ZERO
var arriba_s := Vector3.ZERO
var derecha_s := Vector3.ZERO
var frente_reposo_s := Vector3.ZERO   # hacia dónde mira el modelo en su pose de reposo
var giro_reposo := Basis.IDENTITY     # de la pose de reposo a mirar hacia adelante

# medidas en reposo, en metros y relativas a este nodo (los pies)
var cadera_reposo := Vector3.ZERO
var alto_cadera := 1.0

# estado
var estado := "quieto"
var rigido := false          # el jugador está acostado o girado (despertar): sin pasos
var esc := 1.0               # escala del jugador (la casa usa 1.2)
var yaw_cuerpo := 0.0
var girando := false
var vel := Vector3.ZERO
var vel_anterior := Vector3.ZERO
var acel := Vector3.ZERO
var velocidad := 0.0
var correr := 0.0
var agachado := 0.0
var en_suelo := true
var en_el_aire := false
var factor_aire := 0.0      # 0 en el suelo → 1 saltando o cayendo (suave)
var tiempo_aire := 0.0
var vel_caida := 0.0
var vel_y := 0.0
var desfase_escalon := 0.0  # al subir/bajar un escalón de golpe, la cadera lo sigue suave
var fase := 0.0             # del ciclo de la marcha (0 = apoya el pie izquierdo)
var tiempo_reposo := 0.0
var marcha := false
var ciclo_hz := 0.0         # ciclos (dos pasos) por segundo
var peso_marcha := 0.0      # 0 parado → 1 caminando
var estirar := 1.0          # cuánto se alarga el paso respecto de la animación
var direccion_mov := Vector3.ZERO
var bajada_alcance := 0.0   # lo que baja la cadera para que los pies lleguen al piso
var vel_bajada_alcance := 0.0
var objetivo_alcance := 0.0
var bajada_cabeza := 0.0    # agachado: lo que baja la cadera para que la cabeza quede a la altura de la cámara
var retroceso := 0.0        # agachado: lo que se corre el cuerpo para atrás para que la cabeza quede debajo de la cámara
var hundimiento := 0.0
var vel_hundimiento := 0.0
var desplazamiento_cadera := Vector3.ZERO   # lo que se movió la cadera además de la animación (mundo)
var espera_reacomodo := 0.0
var reloj := 0.0
var ultima_pos := Vector3.ZERO
var altura_media := -1.0
var lateral_medio := 0.0
var offset_camara := Vector3.ZERO   # balanceo para la cámara (lo usa jugador.gd)
var rodillas_al_reves := 0          # cuadros en que una rodilla apuntó para atrás (lo miran las pruebas)
var cuadros := 0

# linterna
var malla_linterna: MeshInstance3D
var luz_local := Transform3D.IDENTITY
var peso_linterna := 0.0
var mano_local := Vector3.ZERO
var dir_linterna_local := Vector3.FORWARD

# primera persona
var mallas: Array[MeshInstance3D] = []
var sombras: Array[MeshInstance3D] = []
var pieles_originales: Array[Skin] = []
var pieles_sin_cabeza: Array[Skin] = []

var marcas: Array[MeshInstance3D] = []
var consulta_suelo := PhysicsRayQueryParameters3D.new()


func _ready() -> void:
	jugador = get_parent() as Node3D
	if modelo == null:
		for hijo in get_children():
			if hijo is Node3D:
				modelo = hijo
				break
	if modelo == null:
		push_warning("CuerpoProcedural: falta el modelo.")
		return
	if otro_modelo:
		_cambiar_modelo()
	var esqueletos := modelo.find_children("*", "Skeleton3D", true, false)
	if esqueletos.is_empty():
		push_warning("CuerpoProcedural: el modelo no tiene Skeleton3D.")
		return
	sk = esqueletos[0]
	if not _buscar_huesos():
		return
	_medir()
	if not _cargar_clips():
		return
	if camara:
		_preparar_mallas()   # solo el jugador (primera persona)
	if con_linterna:
		_crear_linterna()
	if luz:
		luz_local = luz.transform

	if jugador is CollisionObject3D:
		consulta_suelo.exclude = [jugador.get_rid()]
		consulta_suelo.collision_mask = jugador.collision_mask

	var modificador := ModificadorCuerpo.new()
	modificador.name = "ModificadorProcedural"
	modificador.cuerpo = self
	sk.add_child(modificador)

	listo = true
	_aplicar_modo_camara()
	_crear_depuracion()
	reiniciar()


func _cambiar_modelo() -> void:
	var lugar := modelo.transform
	modelo.free()
	modelo = otro_modelo.instantiate() as Node3D
	modelo.name = "Modelo"
	add_child(modelo)
	modelo.transform = Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * escala_otro_modelo), lugar.origin)
	if animaciones_otro_modelo:
		animaciones = animaciones_otro_modelo


# Vuelve a poner los pies debajo del cuerpo (después de un teletransporte o una cinemática)
func reiniciar() -> void:
	if not listo:
		return
	rigido = global_basis.y.normalized().dot(Vector3.UP) < 0.95
	yaw_cuerpo = _yaw_de(global_basis)
	girando = false
	marcha = false
	en_el_aire = false
	peso_marcha = 0.0
	vel = Vector3.ZERO
	vel_anterior = Vector3.ZERO
	acel = Vector3.ZERO
	hundimiento = 0.0
	vel_hundimiento = 0.0
	bajada_alcance = 0.0
	vel_bajada_alcance = 0.0
	objetivo_alcance = 0.0
	bajada_cabeza = 0.0
	retroceso = 0.0
	desfase_escalon = 0.0
	altura_media = -1.0
	for pie in pies:
		pie.fijo = false
		pie.en_paso = false
		pie.peso_fijo = 0.0
		pie.suelo = global_position.y
		pie.normal = Vector3.UP
		pie.yaw_extra = 0.0
	ultima_pos = global_position
	if camara:
		mano_local = global_transform.affine_inverse() * (camara.global_transform * mano_linterna)
	dir_linterna_local = Vector3.FORWARD


# ----------------------------------------------------------
#  Preparación
# ----------------------------------------------------------
const NOMBRES_HUESOS := ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head",
	"LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand", "LeftHandIndex1",
	"RightShoulder", "RightArm", "RightForeArm", "RightHand", "RightHandIndex1",
	"LeftUpLeg", "LeftLeg", "LeftFoot", "LeftToeBase", "LeftToe_End",
	"RightUpLeg", "RightLeg", "RightFoot", "RightToeBase", "RightToe_End"]
const HUESOS_OBLIGATORIOS := ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head",
	"LeftArm", "LeftForeArm", "LeftHand", "RightArm", "RightForeArm", "RightHand",
	"LeftUpLeg", "LeftLeg", "LeftFoot", "LeftToeBase", "RightUpLeg", "RightLeg", "RightFoot", "RightToeBase"]

func _buscar_huesos() -> bool:
	for nombre in NOMBRES_HUESOS:
		huesos[nombre] = -1
		for prefijo in ["mixamorig_", "mixamorig:", "mixamorig1_", ""]:
			var i := sk.find_bone(prefijo + nombre)
			if i != -1:
				huesos[nombre] = i
				break
	for nombre in HUESOS_OBLIGATORIOS:
		if huesos[nombre] == -1:
			push_warning("CuerpoProcedural: el esqueleto no tiene el hueso '%s' (se espera un rig de Mixamo)." % nombre)
			return false
	return true


func _medir() -> void:
	rest.clear()
	for i in sk.get_bone_count():
		rest.append(sk.get_bone_global_rest(i))

	# Ejes del personaje (este nodo mira a -Z) pasados al espacio del esqueleto
	var relativo := global_transform.affine_inverse() * sk.global_transform
	var a_esqueleto := relativo.basis.orthonormalized().inverse()
	adelante_s = (a_esqueleto * Vector3.FORWARD).normalized()
	arriba_s = (a_esqueleto * Vector3.UP).normalized()
	derecha_s = (a_esqueleto * Vector3.RIGHT).normalized()

	# Hacia dónde miran los pies en la pose de reposo (puede no ser el frente del cuerpo:
	# las animaciones giran al modelo para que mire hacia adelante)
	frente_reposo_s = Vector3.ZERO
	for lado in ["Left", "Right"]:
		var d := rest[huesos[lado + "ToeBase"]].origin - rest[huesos[lado + "Foot"]].origin
		frente_reposo_s += (d - arriba_s * d.dot(arriba_s)).normalized()
	frente_reposo_s = frente_reposo_s.normalized()
	giro_reposo = Basis(Quaternion(frente_reposo_s, adelante_s)) if frente_reposo_s.dot(adelante_s) > -0.9999 \
		else Basis(arriba_s, PI)

	var en_cuerpo := func(nombre: String) -> Vector3:
		return relativo * rest[huesos[nombre]].origin
	cadera_reposo = en_cuerpo.call("Hips")
	var piso := 0.0
	for nombre in ["LeftToe_End", "RightToe_End", "LeftToeBase", "RightToeBase"]:
		if huesos[nombre] != -1:
			piso = minf(piso, en_cuerpo.call(nombre).y)
	alto_cadera = cadera_reposo.y - piso

	pies.clear()
	for lado in [IZQUIERDA, DERECHA]:
		var prefijo := "Left" if lado < 0.0 else "Right"
		var pie := Pie.new()
		pie.lado = lado
		pie.muslo = huesos[prefijo + "UpLeg"]
		pie.rodilla = huesos[prefijo + "Leg"]
		pie.tobillo = huesos[prefijo + "Foot"]
		pie.punta = huesos[prefijo + "ToeBase"]
		pie.largo_muslo = rest[pie.muslo].origin.distance_to(rest[pie.rodilla].origin)
		pie.largo_pierna = rest[pie.rodilla].origin.distance_to(rest[pie.tobillo].origin)
		pies.append(pie)

	brazos.clear()
	for lado in [IZQUIERDA, DERECHA]:
		var prefijo := "Left" if lado < 0.0 else "Right"
		var brazo := Brazo.new()
		brazo.lado = lado
		brazo.clavicula = huesos[prefijo + "Shoulder"]
		brazo.brazo = huesos[prefijo + "Arm"]
		brazo.antebrazo = huesos[prefijo + "ForeArm"]
		brazo.mano = huesos[prefijo + "Hand"]
		var hombro_p := rest[brazo.brazo].origin
		var codo_p := rest[brazo.antebrazo].origin
		var muneca_p := rest[brazo.mano].origin
		brazo.largo_brazo = hombro_p.distance_to(codo_p)
		brazo.largo_antebrazo = codo_p.distance_to(muneca_p)
		brazo.dir_brazo = (codo_p - hombro_p).normalized()
		brazo.dir_antebrazo = (muneca_p - codo_p).normalized()
		brazo.bisagra_brazo = brazo.dir_brazo.cross(frente_reposo_s).normalized()
		brazo.bisagra_antebrazo = brazo.dir_antebrazo.cross(frente_reposo_s).normalized()
		var dedo: int = huesos[prefijo + "HandIndex1"]
		brazo.dir_mano = (rest[dedo].origin - muneca_p).normalized() if dedo != -1 else brazo.dir_antebrazo
		brazos.append(brazo)


func _cargar_clips() -> bool:
	if animaciones == null:
		push_warning("CuerpoProcedural: faltan las animaciones.")
		return false
	caminar = _grupo(CAMINAR)
	trotar = _grupo(TROTAR)
	agachar = _grupo(AGACHAR)
	reposo = _clip(REPOSO)
	reposo_agachado = _clip(REPOSO_AGACHADO)
	if caminar.is_empty() or reposo == null:
		push_warning("CuerpoProcedural: a la biblioteca de animaciones le faltan clips de caminar o el reposo.")
		return false
	if agachar.is_empty() or reposo_agachado == null:
		agachar.clear()
		reposo_agachado = null

	var todos := {}
	var lista: Array[Clip] = caminar + trotar + agachar
	lista.append(reposo)
	if reposo_agachado:
		lista.append(reposo_agachado)
	for clip in lista:
		for hueso in clip.huesos:
			todos[hueso] = true
	animados = PackedInt32Array(todos.keys())
	suma_rot.resize(sk.get_bone_count())
	return true


# Los cuatro clips de un tipo de marcha (adelante, derecha, atrás, izquierda), ordenados
# por dirección. Si falta alguno, el grupo queda vacío.
func _grupo(nombres: Array) -> Array[Clip]:
	var grupo: Array[Clip] = []
	for nombre in nombres:
		var clip := _clip(nombre)
		if clip == null:
			return []
		grupo.append(clip)
	grupo.sort_custom(func(a: Clip, b: Clip) -> bool: return a.angulo < b.angulo)
	return grupo


func _clip(nombre: String) -> Clip:
	if not animaciones.has_animation(nombre):
		return null
	var anim := animaciones.get_animation(nombre)
	var clip := Clip.new()
	clip.anim = anim
	clip.largo = anim.length
	var alto_captura: float = anim.get_meta("alto_cadera", alto_cadera)
	clip.velocidad = float(anim.get_meta("velocidad", 0.0)) * alto_cadera / alto_captura
	var d: Vector2 = anim.get_meta("direccion", Vector2.ZERO)
	clip.angulo = atan2(d.x, d.y)
	# De costado conviene apurar los pasos más que alargarlos: un paso de costado
	# muy largo abre demasiado las piernas.
	clip.reparto = lerpf(reparto_cadencia, reparto_costado, absf(d.x)) if d != Vector2.ZERO else reparto_cadencia
	clip.contacto_izq = anim.get_meta("contacto_izq", PackedFloat32Array())
	clip.contacto_der = anim.get_meta("contacto_der", PackedFloat32Array())
	for i in anim.get_track_count():
		var hueso := sk.find_bone(anim.track_get_path(i).get_concatenated_subnames())
		if hueso == -1:
			continue
		match anim.track_get_type(i):
			Animation.TYPE_ROTATION_3D:
				if anim.track_get_key_count(i) > 1:
					clip.pistas.append(i)
					clip.huesos.append(hueso)
			Animation.TYPE_POSITION_3D:
				if hueso == huesos["Hips"]:
					clip.pista_cadera = i
	return clip


# Primera persona: cada malla usa una piel con la cabeza encogida (no tapa la cámara)
# y una copia que solo proyecta sombra conserva la cabeza.
func _preparar_mallas() -> void:
	var cabeza := _descendientes(huesos["Head"])
	for hijo in sk.get_children():
		var malla := hijo as MeshInstance3D
		if malla == null or malla.skin == null:
			continue
		var original := malla.skin
		var sin_cabeza := original.duplicate() as Skin
		var encoger := Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3.ZERO)
		for i in sin_cabeza.get_bind_count():
			var nombre := String(sin_cabeza.get_bind_name(i))
			var hueso := sk.find_bone(nombre) if nombre != "" else sin_cabeza.get_bind_bone(i)
			if hueso in cabeza:
				sin_cabeza.set_bind_pose(i, encoger * sin_cabeza.get_bind_pose(i))
		var sombra := malla.duplicate() as MeshInstance3D
		sombra.name = malla.name + "_sombra"
		sombra.skin = original
		sombra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		malla.add_sibling(sombra)
		mallas.append(malla)
		sombras.append(sombra)
		pieles_originales.append(original)
		pieles_sin_cabeza.append(sin_cabeza)


func _aplicar_modo_camara() -> void:
	for i in mallas.size():
		mallas[i].skin = pieles_sin_cabeza[i] if primera_persona else pieles_originales[i]
		mallas[i].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if primera_persona \
			else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		sombras[i].visible = primera_persona


func _descendientes(hueso: int) -> Array[int]:
	var lista: Array[int] = [hueso]
	var i := 0
	while i < lista.size():
		for hijo in sk.get_bone_children(lista[i]):
			lista.append(hijo)
		i += 1
	return lista


# Reusa la malla de la linterna que se recoge en la casa
func _crear_linterna() -> void:
	var escena := load(ESCENA_LINTERNA) as PackedScene
	if escena == null:
		return
	var instancia := escena.instantiate()
	var fuente := instancia.get_node_or_null("defaultMaterial") as MeshInstance3D
	if fuente:
		malla_linterna = MeshInstance3D.new()
		malla_linterna.name = "LinternaEnMano"
		malla_linterna.mesh = fuente.mesh
		malla_linterna.top_level = true
		malla_linterna.visible = false
		add_child(malla_linterna)
	instancia.free()


# ----------------------------------------------------------
#  Cada frame (lo llama modificador_cuerpo.gd)
# ----------------------------------------------------------
func procesar(delta: float) -> void:
	if not listo:
		return
	var dt := clampf(delta, 0.0005, 0.05)
	reloj += dt
	cuadros += 1
	_leer_jugador(dt)
	_actualizar_giro(dt)
	_actualizar_marcha(dt)
	_poner_animacion()
	_poner_cadera(dt)
	_poner_columna_y_cabeza()
	_poner_brazos(dt)
	_poner_piernas(dt)
	_actualizar_depuracion()


func _leer_jugador(dt: float) -> void:
	esc = global_basis.get_scale().y
	rigido = global_basis.y.normalized().dot(Vector3.UP) < 0.95
	var v := Vector3.ZERO
	var suelo := true
	if jugador:
		var valor = jugador.get("velocity")
		if valor is Vector3:
			v = valor
		if jugador.has_method("is_on_floor"):
			suelo = jugador.is_on_floor()
	if rigido or (jugador and jugador.get("is_transitioning") == true):
		v = Vector3.ZERO
		suelo = true
	var valor_agachado = jugador.get("agachado") if jugador else null
	agachado = float(valor_agachado) if valor_agachado != null else 0.0

	# Si el jugador saltó de lugar (puertas que teletransportan), los pies no pueden quedar atrás.
	# Si subió o bajó un escalón de golpe, la cadera lo sigue suave.
	var movimiento := global_position - ultima_pos
	if movimiento.length() > 1.2 * esc:
		reiniciar()
		movimiento = Vector3.ZERO
	elif suelo and en_suelo and absf(movimiento.y) > 0.035 * esc:
		desfase_escalon -= movimiento.y / esc
	desfase_escalon = lerpf(desfase_escalon, 0.0, 1.0 - exp(-14.0 * dt))
	ultima_pos = global_position

	if not suelo:
		vel_caida = minf(vel_caida, v.y)
	vel_y = v.y
	var horizontal := Vector3(v.x, 0.0, v.z)
	vel = vel.lerp(horizontal, 1.0 - exp(-12.0 * dt))
	acel = acel.lerp((vel - vel_anterior) / dt, 1.0 - exp(-6.0 * dt))
	vel_anterior = vel
	velocidad = vel.length() / esc
	tiempo_aire = 0.0 if suelo else tiempo_aire + dt
	en_suelo = suelo
	factor_aire = move_toward(factor_aire, 1.0 if tiempo_aire > 0.06 else 0.0, dt * 6.0)


# La cadera mira hacia donde mira la cámara. Quieto, el cuerpo no gira con cada
# movimiento del mouse: el torso y la cabeza acompañan hasta giro_maximo_quieto y
# recién ahí gira el cuerpo (y los pies dan pasitos).
func _actualizar_giro(dt: float) -> void:
	var yaw_vista := _yaw_de(global_basis)
	if rigido:
		yaw_cuerpo = yaw_vista
		girando = false
		return
	if velocidad > 0.15 or not en_suelo:
		girando = false
		yaw_cuerpo = lerp_angle(yaw_cuerpo, yaw_vista, 1.0 - exp(-(9.0 if en_suelo else 5.0) * dt))
	else:
		var dif := wrapf(yaw_vista - yaw_cuerpo, -PI, PI)
		if absf(dif) > deg_to_rad(giro_maximo_quieto):
			girando = true
		if girando:
			var maximo := deg_to_rad(160.0) * dt
			yaw_cuerpo += clampf(dif, -maximo, maximo)
			if absf(dif) < deg_to_rad(6.0):
				girando = false
	var resto := wrapf(yaw_vista - yaw_cuerpo, -PI, PI)
	var limite := deg_to_rad(giro_maximo_quieto + 25.0)
	if absf(resto) > limite:
		yaw_cuerpo = yaw_vista - signf(resto) * limite
	yaw_cuerpo = wrapf(yaw_cuerpo, -PI, PI)


# ----------------------------------------------------------
#  Marcha: qué clips se mezclan, con qué peso y a qué ritmo
# ----------------------------------------------------------
func _actualizar_marcha(dt: float) -> void:
	var giro := Basis(Vector3.UP, yaw_cuerpo)
	var v_local := Vector2(vel.dot(giro * Vector3.RIGHT), vel.dot(giro * Vector3.FORWARD)) / esc
	var rapidez := v_local.length()
	if vel.length() > 0.02:
		direccion_mov = vel.normalized()

	var moviendo := rapidez > (0.12 if marcha else 0.25) and en_suelo and not rigido
	marcha = moviendo
	var objetivo := smoothstep(0.1, 0.55, rapidez) if moviendo else 0.0
	peso_marcha = move_toward(peso_marcha, objetivo, dt * (5.0 if objetivo > peso_marcha else 3.0))

	if rapidez > 0.05:
		var angulo := atan2(v_local.x, v_local.y)
		for grupo in [caminar, trotar, agachar]:
			if not grupo.is_empty():
				_pesos_direccion(grupo, angulo)
	correr = smoothstep(trote_desde, trote_hasta, rapidez) if not trotar.is_empty() else 0.0

	# velocidad y largo del ciclo de la mezcla, a ritmo natural
	var natural := 0.0
	var largo := 0.0
	var reparto := 0.0
	for par in _grupos():
		var w: float = par[1]
		for clip: Clip in par[0]:
			natural += clip.peso * clip.velocidad * w
			largo += clip.peso * clip.largo * w
			reparto += clip.peso * clip.reparto * w
	largo = maxf(largo, 0.2)
	var ritmo := 1.0
	if rapidez > 0.05 and natural > 0.01:
		var falta := rapidez / natural
		ritmo = pow(falta, reparto)
		# agachado sin clips propios: pasos cortos y seguidos
		if agachar.is_empty():
			ritmo /= lerpf(1.0, paso_agachado, agachado)
		ritmo = clampf(ritmo, 0.55, 2.1)
		estirar = clampf(falta / ritmo, 0.3, 1.9)
	else:
		estirar = 1.0
	if peso_marcha > 0.0:
		fase = fposmod(fase + ritmo * dt / largo, 1.0)
	ciclo_hz = ritmo / largo
	tiempo_reposo = fposmod(tiempo_reposo + dt, 3600.0)

	if girando:
		estado = "girando"
	elif not en_suelo:
		estado = "en el aire"
	elif not marcha:
		estado = "agachado" if agachado > 0.5 else "quieto"
	elif agachado > 0.5:
		estado = "agachado caminando"
	else:
		estado = "trotando" if correr > 0.5 else "caminando"


# Grupos de clips de marcha con su peso: caminar, trotar y caminar agachado
func _grupos() -> Array:
	var de_pie := 1.0 - (agachado if not agachar.is_empty() else 0.0)
	var lista := [[caminar, de_pie * (1.0 - correr)]]
	if not trotar.is_empty():
		lista.append([trotar, de_pie * correr])
	if not agachar.is_empty():
		lista.append([agachar, agachado])
	return lista


# Agachado se hace con clips propios; si no hay, la cadera baja y la columna se dobla por código
func _agachado_a_mano() -> float:
	return agachado if agachar.is_empty() else 0.0


# Reparte el peso entre los dos clips cuyas direcciones rodean a `angulo`
# (los clips están ordenados por ángulo)
func _pesos_direccion(grupo: Array[Clip], angulo: float) -> void:
	for clip in grupo:
		clip.peso = 0.0
	for i in grupo.size():
		var a := grupo[i]
		var b := grupo[(i + 1) % grupo.size()]
		var tramo := fposmod(b.angulo - a.angulo, TAU)
		var desde_a := fposmod(angulo - a.angulo, TAU)
		if desde_a <= tramo:
			var t := desde_a / maxf(tramo, 0.001)
			a.peso = 1.0 - t
			b.peso = t
			return


# ----------------------------------------------------------
#  Pose
# ----------------------------------------------------------
func _poner_animacion() -> void:
	var cadera := Vector3.ZERO
	var peso_cadera := 0.0
	var contactos := [0.0, 0.0]
	# Parado, la pose que trae el AnimationPlayer (si hay que usarla) hace de reposo
	var externa := usar_animacion_externa and peso_marcha < 0.999
	var w_externa := 1.0 - peso_marcha
	for i in animados:
		suma_rot[i] = sk.get_bone_pose_rotation(i) * w_externa if externa else Quaternion(0.0, 0.0, 0.0, 0.0)
	if externa:
		cadera = sk.get_bone_pose_position(huesos["Hips"]) * w_externa
		peso_cadera = w_externa
		contactos = [w_externa, w_externa]

	var partes := []   # [clip, tiempo, peso]
	var w_agachado := agachado if reposo_agachado else 0.0
	if peso_marcha < 0.999 and not externa:
		if w_agachado < 0.999:
			partes.append([reposo, fposmod(tiempo_reposo, reposo.largo), (1.0 - peso_marcha) * (1.0 - w_agachado)])
		if w_agachado > 0.001:
			partes.append([reposo_agachado, fposmod(tiempo_reposo, reposo_agachado.largo), (1.0 - peso_marcha) * w_agachado])
	if peso_marcha > 0.001:
		for par in _grupos():
			var w: float = par[1]
			if w < 0.001:
				continue
			for clip: Clip in par[0]:
				if clip.peso > 0.001:
					partes.append([clip, fase * clip.largo, peso_marcha * clip.peso * w])

	for parte in partes:
		var clip: Clip = parte[0]
		var t: float = parte[1]
		var w: float = parte[2]
		for k in clip.pistas.size():
			var q := clip.anim.rotation_track_interpolate(clip.pistas[k], t)
			var b := clip.huesos[k]
			if suma_rot[b].dot(q) < 0.0:
				q = -q
			suma_rot[b] += q * w
		if clip.pista_cadera != -1:
			cadera += clip.anim.position_track_interpolate(clip.pista_cadera, t) * w
			peso_cadera += w
		contactos[0] += clip.contacto(IZQUIERDA, t) * w
		contactos[1] += clip.contacto(DERECHA, t) * w

	for i in animados:
		var q := suma_rot[i]
		if q.length_squared() > 1e-10:
			sk.set_bone_pose_rotation(i, q.normalized())
	if peso_cadera > 0.0:
		sk.set_bone_pose_position(huesos["Hips"], cadera / peso_cadera)
	for i in 2:
		pies[i].contacto_antes = pies[i].contacto
		pies[i].contacto = contactos[i]
		if marcha and pies[i].contacto >= 0.5 and pies[i].contacto_antes < 0.5:
			paso.emit(pies[i].lado, clampf(velocidad / 4.0, 0.15, 1.0))


# La cadera (y con ella todo el cuerpo) gira hacia yaw_cuerpo, baja al agacharse,
# al aterrizar y lo necesario para que los pies lleguen al piso, y sigue suave los escalones.
func _poner_cadera(dt: float) -> void:
	var T := sk.global_transform
	var T_inv := T.affine_inverse()
	var R := T.basis.orthonormalized()
	var R_inv := R.transposed()
	var K := global_basis.orthonormalized()
	var cad: int = huesos["Hips"]
	var g := sk.get_bone_global_pose(cad)
	var p := T * g.origin

	var giro := Basis(K.y, _yaw_relativo())
	p = global_position + giro * (p - global_position)

	# balanceo de la cámara: lo que sube, baja y se mece la cadera en la animación
	var local := global_transform.affine_inverse() * p
	if altura_media < 0.0:
		altura_media = local.y
		lateral_medio = local.x
	altura_media = lerpf(altura_media, local.y, 1.0 - exp(-2.0 * dt))
	lateral_medio = lerpf(lateral_medio, local.x, 1.0 - exp(-2.0 * dt))

	var resorte := _resorte(hundimiento, vel_hundimiento, 0.0, 10.0, dt)
	hundimiento = resorte.x
	vel_hundimiento = resorte.y
	resorte = _resorte(bajada_alcance, vel_bajada_alcance, objetivo_alcance, 14.0, dt)
	bajada_alcance = resorte.x
	vel_bajada_alcance = resorte.y

	# Agachado, la cabeza tiene que quedar debajo de la cámara (si no, la cámara queda
	# adentro del pecho o detrás de la nuca, y la cabeza atraviesa los techos bajos): la
	# cadera baja lo que sobre y el cuerpo se corre para atrás lo que la cabeza se adelante.
	var frente := giro * -K.z
	var cabeza_w := global_position + giro * (T * sk.get_bone_global_pose(huesos["Head"]).origin - global_position)
	var sobra := 0.0
	var adelantada := 0.0
	if camara and agachado > 0.01:
		sobra = maxf((cabeza_w.y - camara.global_position.y) / esc + cabeza_bajo_camara, 0.0) * agachado
		adelantada = clampf((cabeza_w - global_position).dot(frente) / esc + cabeza_detras_camara, 0.0, 0.45) * agachado
	bajada_cabeza = lerpf(bajada_cabeza, sobra, 1.0 - exp(-6.0 * dt))
	retroceso = lerpf(retroceso, adelantada, 1.0 - exp(-6.0 * dt))

	var bajar := bajada_agachado * _agachado_a_mano() + bajada_cabeza + bajada_alcance - hundimiento - desfase_escalon
	desplazamiento_cadera = -K.y * bajar * esc + frente * 0.06 * _agachado_a_mano() * esc
	p += desplazamiento_cadera - frente * retroceso * esc   # los pies acompañan el retroceso
	var q := giro * Basis(K.x, -deg_to_rad(12.0) * _agachado_a_mano())
	g.basis = R_inv * q * R * g.basis
	g.origin = T_inv * p
	sk.set_bone_global_pose(cad, g)

	offset_camara = Vector3((local.x - lateral_medio) * 0.15, (local.y - altura_media) * 0.8 + hundimiento * 0.9, 0.0)


# La columna se dobla al mirar arriba/abajo y al acelerar, y gira hacia la cámara si el
# cuerpo quedó atrás (parado); el cuello y la cabeza miran adonde mira la cámara.
func _poner_columna_y_cabeza() -> void:
	var T := sk.global_transform
	var R := T.basis.orthonormalized()
	var R_inv := R.transposed()
	var K := global_basis.orthonormalized()
	var yaw_rel := _yaw_relativo()
	var frente := Basis(K.y, yaw_rel) * -K.z

	var pitch_camara := camara.rotation.x if camara else 0.0
	# En primera persona se dobla menos: si no, el cuello queda delante de la cámara
	var sigue := seguir_mirada * (0.35 if primera_persona else 1.0)
	var acel_frente := clampf(acel.dot(frente) / esc, -4.0, 6.0)
	var doblez := deg_to_rad(inclinacion_por_aceleracion) * acel_frente + deg_to_rad(18.0) * _agachado_a_mano() \
		- pitch_camara * sigue
	var q_columna := Basis(K.y, -yaw_rel * 0.6 / 3.0) * Basis(K.x, -doblez / 3.0)
	for nombre in ["Spine", "Spine1", "Spine2"]:
		var i: int = huesos[nombre]
		var g := sk.get_bone_global_pose(i)
		g.basis = R_inv * q_columna * R * g.basis
		sk.set_bone_global_pose(i, g)

	if camara:
		var mirar := R_inv * (camara.global_basis.orthonormalized() * K.transposed()) * R
		_girar_hacia(huesos["Neck"], mirar * giro_reposo * rest[huesos["Neck"]].basis, 0.45)
		_girar_hacia(huesos["Head"], mirar * giro_reposo * rest[huesos["Head"]].basis, 1.0)


# Los brazos se mueven con la animación; con la linterna encendida, el derecho la levanta (IK)
func _poner_brazos(dt: float) -> void:
	if not con_linterna:
		return
	var T := sk.global_transform
	var T_inv := T.affine_inverse()
	var R := T.basis.orthonormalized()
	var R_inv := R.transposed()
	var K := global_basis.orthonormalized()

	var gm := get_node_or_null("/root/GameManager")
	var tiene_linterna: bool = gm != null and gm.get("has_flashlight") == true
	var encendida := tiene_linterna and luz != null and luz.visible
	peso_linterna = move_toward(peso_linterna, 1.0 if encendida else 0.0, dt * 3.5)
	var w := smoothstep(0.0, 1.0, peso_linterna)
	var mano_w := Vector3.ZERO
	var dir_w := Vector3.ZERO
	if camara:
		# La mano sigue a la cámara con un poco de retraso: se balancea al girar
		var pitch := clampf(camara.rotation.x, deg_to_rad(-55.0), deg_to_rad(60.0))
		var base := Transform3D(K * Basis(Vector3.RIGHT, pitch), camara.global_position)
		var objetivo_local := global_transform.affine_inverse() * (base * (mano_linterna * esc))
		mano_local = mano_local.lerp(objetivo_local, 1.0 - exp(-14.0 * dt))
		mano_w = global_transform * mano_local
		var mira := camara.global_position - camara.global_basis.z.normalized() * 6.0 * esc
		var dir_obj := K.transposed() * (mira - mano_w).normalized()
		dir_linterna_local = dir_linterna_local.slerp(dir_obj, 1.0 - exp(-12.0 * dt)).normalized()
		dir_w = K * dir_linterna_local

	var brazo := brazos[1]
	if w > 0.001 and camara:
		var hombro := sk.get_bone_global_pose(brazo.brazo).origin
		var codo := sk.get_bone_global_pose(brazo.antebrazo).origin
		var muneca := sk.get_bone_global_pose(brazo.mano).origin
		var d := (codo - hombro).normalized()
		var e := (muneca - codo).normalized()
		var bisagra := d.cross(e)
		bisagra = bisagra.normalized() if bisagra.length_squared() > 1e-6 else d.cross(R_inv * -K.z).normalized()
		var polo := R_inv * (-K.y + K.x * 0.55 + K.z * 0.25).normalized()
		var ik := _dos_huesos(hombro, T_inv * mano_w, brazo.largo_brazo, brazo.largo_antebrazo, polo)
		var d_ik: Vector3 = ik[0] - hombro
		var e_ik: Vector3 = ik[1] - ik[0]
		var b_ik := d_ik.cross(e_ik)
		b_ik = b_ik.normalized() if b_ik.length_squared() > 1e-10 else bisagra
		_alinear(brazo.brazo, brazo.dir_brazo, brazo.bisagra_brazo, d.slerp(d_ik.normalized(), w), bisagra.slerp(b_ik, w))
		_alinear(brazo.antebrazo, brazo.dir_antebrazo, brazo.bisagra_antebrazo, e.slerp(e_ik.normalized(), w), bisagra.slerp(b_ik, w))
	_poner_linterna(brazo, w, dir_w, T, R, R_inv, K)


# La linterna va en la mano derecha: colgando si está apagada, apuntando si está encendida
func _poner_linterna(brazo: Brazo, peso: float, dir_w: Vector3, T: Transform3D, R: Basis, R_inv: Basis, K: Basis) -> void:
	var gm := get_node_or_null("/root/GameManager")
	var tiene: bool = gm != null and gm.get("has_flashlight") == true
	if malla_linterna:
		malla_linterna.visible = tiene
	if not tiene:
		if luz:
			luz.transform = luz_local
		return

	# muñeca hacia donde apunta la luz
	var g := sk.get_bone_global_pose(brazo.mano)
	var dir_mano := (g.basis.orthonormalized() * rest[brazo.mano].basis.orthonormalized().transposed()) * brazo.dir_mano
	if peso > 0.001 and dir_w != Vector3.ZERO:
		var giro := Quaternion(dir_mano.normalized(), (R_inv * dir_w).normalized())
		g.basis = Basis(Quaternion.IDENTITY.slerp(giro, 0.6 * peso)) * g.basis
		sk.set_bone_global_pose(brazo.mano, g)
		dir_mano = (g.basis.orthonormalized() * rest[brazo.mano].basis.orthonormalized().transposed()) * brazo.dir_mano

	var mano_w := T * g.origin
	var dir_mano_w := (R * dir_mano).normalized()
	var colgando := (-K.z * 0.8 - K.y * 0.6).normalized()   # apagada: apunta adelante y abajo
	var eje := colgando.slerp(dir_w, peso).normalized() if dir_w != Vector3.ZERO else colgando
	var centro := mano_w + dir_mano_w * 0.07 * esc
	if malla_linterna:
		malla_linterna.global_transform = Transform3D(_marco_x(eje, K.y), centro).scaled_local(Vector3.ONE * escala_linterna * esc)
	if luz:
		if peso > 0.001:
			var lente := centro + eje * escala_linterna * esc
			var desde_mano := Transform3D(Basis.looking_at(eje, K.y), lente)
			var desde_camara := (camara.global_transform * luz_local).orthonormalized() if camara else desde_mano
			luz.global_transform = desde_camara.interpolate_with(desde_mano, peso)
		else:
			luz.transform = luz_local


# ----------------------------------------------------------
#  Piernas: la animación dice dónde va cada pie; acá se alarga el
#  paso, se apoya sobre el piso real y, parado, se clava.
# ----------------------------------------------------------
func _poner_piernas(dt: float) -> void:
	if rigido:
		return
	var T := sk.global_transform
	var T_inv := T.affine_inverse()
	var R := T.basis.orthonormalized()
	var R_inv := R.transposed()
	var escala_s := T.basis.get_scale().x
	var cadera_w := T * sk.get_bone_global_pose(huesos["Hips"]).origin
	var derecha := Basis(Vector3.UP, yaw_cuerpo) * Vector3.RIGHT
	var base := global_position
	var quieto := peso_marcha < 0.3 and en_suelo and not en_el_aire

	if not en_suelo and tiempo_aire > 0.06:
		en_el_aire = true
	elif en_el_aire and en_suelo:
		en_el_aire = false
		var golpe := clampf(-vel_caida * 0.06, 0.0, 0.35)
		vel_hundimiento -= golpe * 7.0
		vel_caida = 0.0
		paso.emit(0.0, clampf(golpe * 4.0, 0.2, 1.0))

	# 1. Adónde lleva la animación a cada pie
	for pie in pies:
		var gm := sk.get_bone_global_pose(pie.muslo)
		var gr := sk.get_bone_global_pose(pie.rodilla)
		var gt := sk.get_bone_global_pose(pie.tobillo)
		# La rodilla apunta adonde la dobla la animación. Con la pierna casi derecha eso no
		# dice nada (podía salir para cualquier lado, hasta para atrás): ahí manda la punta del pie.
		var pierna := gt.origin - gm.origin
		var eje := pierna.normalized()
		var rodilla := gr.origin - gm.origin
		var punta := sk.get_bone_global_pose(pie.punta).origin - gt.origin
		pie.frente = (punta - eje * punta.dot(eje)).normalized()
		pie.polo = (rodilla - eje * rodilla.dot(eje)) + pie.frente * pierna.length() * 0.08
		pie.rot_anim = gt.basis
		var tob := T * gt.origin - desplazamiento_cadera
		# paso más largo (solo lo que se aparta de donde iría parado)
		if peso_marcha > 0.0 and direccion_mov != Vector3.ZERO:
			var neutro := Vector3(cadera_w.x, 0.0, cadera_w.z) + derecha * pie.lado * separacion_pies * esc
			var d := Vector3(tob.x - neutro.x, 0.0, tob.z - neutro.z)
			tob += direccion_mov * d.dot(direccion_mov) * (estirar - 1.0) * peso_marcha
		var alto := tob.y - base.y
		if en_el_aire:
			# en el aire recoge las piernas
			pie.libre = tob + Vector3.UP * (0.12 + 0.1 * float(vel_y > 0.0)) * esc * factor_aire
			pie.suelo = base.y
			pie.normal = Vector3.UP
			continue
		var suelo := _suelo(tob)
		var rapido := 25.0 if suelo.pos.y > pie.suelo else 12.0
		pie.suelo = lerpf(pie.suelo, suelo.pos.y, 1.0 - exp(-rapido * dt))
		pie.normal = pie.normal.lerp(suelo.normal, 1.0 - exp(-15.0 * dt)).normalized()   # slerp falla con normales casi iguales
		pie.libre = Vector3(tob.x, pie.suelo + alto, tob.z)

	# 2. Parado: los pies quedan clavados y, si quedaron lejos o torcidos, dan un pasito
	_pies_quietos(dt, quieto)

	# 3. La cadera baja lo necesario para que los pies apoyados lleguen al piso
	# (puede dar negativo: si a la pierna le sobra, la cadera vuelve a subir. Antes solo
	# podía bajar y, después de una escalera, el cuerpo quedaba agachado para siempre)
	var falta := -INF
	for pie in pies:
		var apoyo := maxf(pie.contacto, pie.peso_fijo)
		if apoyo < 0.3 or en_el_aire:
			continue
		var muslo_w := T * sk.get_bone_global_pose(pie.muslo).origin
		var largo := (pie.largo_muslo + pie.largo_pierna) * escala_s * 0.985
		var h := Vector2(pie.objetivo.x - muslo_w.x, pie.objetivo.z - muslo_w.z).length()
		if h >= largo:
			continue
		falta = maxf(falta, (muslo_w.y - (pie.objetivo.y + sqrt(largo * largo - h * h))) / esc)
	if falta == -INF:
		objetivo_alcance = bajada_alcance if en_suelo and not en_el_aire else 0.0
	else:
		objetivo_alcance = clampf(bajada_alcance + falta, 0.0, 0.3)

	# 4. IK: muslo y pierna hasta el tobillo; el pie con el giro de la animación
	for pie in pies:
		var muslo := sk.get_bone_global_pose(pie.muslo).origin
		var ik := _dos_huesos(muslo, T_inv * pie.objetivo, pie.largo_muslo, pie.largo_pierna, pie.polo)
		var rodilla_n: Vector3 = ik[0]
		var tobillo_n: Vector3 = ik[1]
		if (ik[2] as Vector3).dot(pie.frente) < -0.3:
			rodillas_al_reves += 1   # (para las pruebas: no debería pasar nunca)
		var rodilla_a := sk.get_bone_global_pose(pie.rodilla).origin
		var tobillo_a := sk.get_bone_global_pose(pie.tobillo).origin
		var gm := sk.get_bone_global_pose(pie.muslo)
		gm.basis = _giro_muslo(muslo, rodilla_a, tobillo_a, rodilla_n, tobillo_n) * gm.basis
		sk.set_bone_global_pose(pie.muslo, gm)
		var gr := sk.get_bone_global_pose(pie.rodilla)
		var a := (sk.get_bone_global_pose(pie.tobillo).origin - gr.origin).normalized()
		var b := (tobillo_n - gr.origin).normalized()
		if a.dot(b) < 0.999999:
			gr.basis = Basis(Quaternion(a, b)) * gr.basis
			sk.set_bone_global_pose(pie.rodilla, gr)
		var extra := Basis(Vector3.UP, pie.yaw_extra)
		var apoyo := maxf(pie.contacto, pie.peso_fijo) if not en_el_aire else 0.0
		if apoyo > 0.01 and pie.normal.dot(Vector3.UP) < 0.9999:
			extra = Basis(Quaternion.IDENTITY.slerp(Quaternion(Vector3.UP, pie.normal), apoyo)) * extra
		var gt := sk.get_bone_global_pose(pie.tobillo)
		gt.basis = R_inv * extra * R * pie.rot_anim
		sk.set_bone_global_pose(pie.tobillo, gt)


func _pies_quietos(dt: float, quieto: bool) -> void:
	if not quieto:
		for pie in pies:
			pie.fijo = false
			pie.en_paso = false
			pie.peso_fijo = move_toward(pie.peso_fijo, 0.0, dt * 7.0)
	else:
		for pie in pies:
			if not pie.fijo and not pie.en_paso and pie.contacto > 0.5:
				pie.fijo = true
				pie.fijo_pos = pie.objetivo if pie.peso_fijo > 0.0 else pie.libre
				pie.fijo_yaw = yaw_cuerpo + pie.yaw_extra
		espera_reacomodo -= dt
		if not (pies[0].en_paso or pies[1].en_paso) and espera_reacomodo <= 0.0:
			var elegido: Pie = null
			var mayor := 1.0
			for pie in pies:
				if not pie.fijo:
					continue
				var lejos := Vector2(pie.fijo_pos.x - pie.libre.x, pie.fijo_pos.z - pie.libre.z).length() / (umbral_reacomodo * esc)
				var torcido := absf(wrapf(pie.fijo_yaw - yaw_cuerpo, -PI, PI)) / deg_to_rad(28.0)
				var error := maxf(lejos, torcido)
				if error > mayor:
					mayor = error
					elegido = pie
			if elegido:
				elegido.fijo = false
				elegido.en_paso = true
				elegido.t = 0.0
				elegido.desde = elegido.fijo_pos
				elegido.desde_yaw = elegido.fijo_yaw
		for pie in pies:
			if pie.en_paso:
				pie.t += dt / 0.28
				var s := smoothstep(0.0, 1.0, minf(pie.t, 1.0))
				pie.paso_pos = pie.desde.lerp(pie.libre, s) + Vector3.UP * altura_pasito * esc * sin(PI * minf(pie.t, 1.0))
				pie.paso_yaw = lerp_angle(pie.desde_yaw, yaw_cuerpo, s)
				if pie.t >= 1.0:
					pie.en_paso = false
					pie.fijo = true
					pie.fijo_pos = pie.libre
					pie.fijo_yaw = yaw_cuerpo
					espera_reacomodo = 0.05
					paso.emit(pie.lado, 0.15)
			pie.peso_fijo = move_toward(pie.peso_fijo, 1.0 if (pie.fijo or pie.en_paso) else 0.0, dt * 6.0)

	for pie in pies:
		var clavado := pie.libre
		var yaw := yaw_cuerpo
		if pie.en_paso:
			clavado = pie.paso_pos
			yaw = pie.paso_yaw
		elif pie.fijo:
			clavado = pie.fijo_pos
			yaw = pie.fijo_yaw
		pie.objetivo = pie.libre.lerp(clavado, pie.peso_fijo)
		pie.yaw_extra = wrapf(yaw - yaw_cuerpo, -PI, PI) * pie.peso_fijo


func _suelo(punto: Vector3) -> Dictionary:
	if rigido or not is_inside_tree():
		return {"pos": punto, "normal": global_basis.y.normalized()}
	var base := global_position
	consulta_suelo.from = Vector3(punto.x, base.y + 0.65 * esc, punto.z)
	consulta_suelo.to = Vector3(punto.x, base.y - 0.9 * esc, punto.z)
	var choque := get_world_3d().direct_space_state.intersect_ray(consulta_suelo)
	if choque.is_empty():
		return {"pos": Vector3(punto.x, base.y, punto.z), "normal": Vector3.UP}
	var normal: Vector3 = choque.normal
	if normal.y < 0.6:
		normal = Vector3.UP   # una pared: el pie no se dobla contra ella
	return {"pos": choque.position, "normal": normal}


# ----------------------------------------------------------
#  Matemática
# ----------------------------------------------------------
# IK analítica de dos huesos (ley del coseno). Devuelve [codo/rodilla, punta, dirección del polo].
func _dos_huesos(raiz: Vector3, objetivo: Vector3, a: float, b: float, polo: Vector3) -> Array:
	var hacia := objetivo - raiz
	var d := clampf(hacia.length(), absf(a - b) + 0.001, (a + b) * 0.9999)
	var dir := hacia.normalized() if hacia.length_squared() > 1e-10 else -arriba_s
	var perp := polo - dir * polo.dot(dir)
	if perp.length_squared() < 1e-10:
		perp = adelante_s - dir * adelante_s.dot(dir)
	perp = perp.normalized()
	var cos_a := clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0)
	var medio := raiz + dir * (a * cos_a) + perp * (a * sqrt(1.0 - cos_a * cos_a))
	return [medio, raiz + dir * d, perp]


# Giro del muslo que lleva la rodilla y el plano de la pierna de donde están a donde van
func _giro_muslo(muslo: Vector3, rodilla_a: Vector3, tobillo_a: Vector3, rodilla_n: Vector3, tobillo_n: Vector3) -> Basis:
	var n_a := (rodilla_a - muslo).cross(tobillo_a - rodilla_a)
	var n_n := (rodilla_n - muslo).cross(tobillo_n - rodilla_n)
	if n_a.length_squared() < 1e-10 or n_n.length_squared() < 1e-10:
		var de := (rodilla_a - muslo).normalized()
		var a := (rodilla_n - muslo).normalized()
		return Basis(Quaternion(de, a)) if de.dot(a) < 0.999999 else Basis.IDENTITY
	return _marco(rodilla_n - muslo, n_n) * _marco(rodilla_a - muslo, n_a).transposed()


# Rota un hueso para que su dirección de reposo pase a `dir` y su referencia (el eje
# del codo) pase a `ref`. Todo en el espacio del esqueleto.
func _alinear(hueso: int, dir_reposo: Vector3, ref_reposo: Vector3, dir: Vector3, ref: Vector3) -> void:
	var q := _marco(dir, ref) * _marco(dir_reposo, ref_reposo).transposed()
	var g := sk.get_bone_global_pose(hueso)
	g.basis = q * rest[hueso].basis
	sk.set_bone_global_pose(hueso, g)


func _girar_hacia(hueso: int, objetivo: Basis, peso: float) -> void:
	var g := sk.get_bone_global_pose(hueso)
	var escala := g.basis.get_scale()
	var q := g.basis.orthonormalized().get_rotation_quaternion().slerp(objetivo.orthonormalized().get_rotation_quaternion(), peso)
	g.basis = Basis(q) * Basis.from_scale(escala)
	sk.set_bone_global_pose(hueso, g)


func _marco(dir: Vector3, ref: Vector3) -> Basis:
	var y := dir.normalized()
	var z := ref - y * ref.dot(y)
	if z.length_squared() < 1e-10:
		z = y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.UP)
	z = z.normalized()
	return Basis(y.cross(z), y, z)


func _marco_x(eje: Vector3, arriba: Vector3) -> Basis:
	var x := eje.normalized()
	var z := x.cross(arriba)
	if z.length_squared() < 1e-10:
		z = x.cross(Vector3.FORWARD)
	z = z.normalized()
	return Basis(x, z.cross(x), z)


func _yaw_de(base: Basis) -> float:
	var frente := -base.z
	return atan2(-frente.x, -frente.z)


func _yaw_relativo() -> float:
	return wrapf(yaw_cuerpo - _yaw_de(global_basis), -PI, PI)


# Resorte críticamente amortiguado (sin rebotes). Devuelve (posición, velocidad).
func _resorte(x: float, v: float, objetivo: float, frecuencia: float, dt: float) -> Vector2:
	var f := 1.0 + 2.0 * dt * frecuencia
	var oo := frecuencia * frecuencia
	var hoo := dt * oo
	var hhoo := dt * hoo
	var det := 1.0 / (f + hhoo)
	return Vector2((f * x + dt * v + hhoo * objetivo) * det, (v + hoo * (objetivo - x)) * det)


# ----------------------------------------------------------
#  Depuración: esferas en los pies (verde clavado o apoyado, naranja en el aire)
# ----------------------------------------------------------
func _crear_depuracion() -> void:
	for marca in marcas:
		marca.queue_free()
	marcas.clear()
	if not depurar:
		return
	for i in 2:
		var marca := MeshInstance3D.new()
		var esfera := SphereMesh.new()
		esfera.radius = 0.035
		esfera.height = 0.07
		marca.mesh = esfera
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.no_depth_test = true
		material.albedo_color = Color.GREEN
		marca.material_override = material
		marca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		marca.top_level = true
		add_child(marca)
		marcas.append(marca)


func _actualizar_depuracion() -> void:
	if marcas.size() < 2:
		return
	for i in 2:
		var pie := pies[i]
		marcas[i].global_position = pie.objetivo
		var apoyado := pie.fijo or pie.contacto > 0.5
		marcas[i].material_override.albedo_color = Color.GREEN if apoyado else Color.ORANGE

class_name Gestos
extends RefCounted

# ============================================================
#  GESTOS — animaciones de diálogo hechas por código
#
#  Los modelos MPFB (Mateo, Valeria, Lucas) no traen animaciones
#  propias: caminan y están parados con la captura de movimiento
#  (models/animaciones/locomocion_*.res). Los gestos de los
#  diálogos (asentir, señalar, enojarse...) se arman acá, encima
#  del clip de reposo de cada uno: se toma la pose de la captura
#  cuadro a cuadro y se le suman giros a algunos huesos.
#
#  Los giros se escriben en grados y en los ejes del personaje
#  (X = su izquierda, Y = arriba, Z = adelante), así se leen igual
#  en los tres esqueletos. Cada giro se aplica al hueso "en el
#  mundo", después de que heredó el movimiento del padre.
#  Referencias para escribir gestos nuevos:
#    brazo colgando, levantarlo adelante:  X negativo
#    brazo derecho hacia afuera: Z negativo (el izquierdo, positivo)
#    doblar el codo (antebrazo hacia adelante): X negativo
#    cabeza o torso hacia abajo / adelante: X positivo
#    girar la cabeza a su izquierda: Y positivo
#    subir el hombro derecho: Z negativo (el izquierdo, positivo)
#
#  Uso:
#    var ap := Gestos.preparar(modelo, LOCOMOCION)   # crea el AnimationPlayer
#    Dialogos.registrar_personaje("lucas", modelo, Gestos.REPOSO)
#    # en dialogos/guion.json:  "animacion": "gestos/asentir"
# ============================================================

const REPOSO := "loco/reposo"
const FPS := 30.0

# nombre -> {duracion, claves: [[segundo, {hueso: Vector3 grados}], ...]}
# Entre claves se interpola suave. La primera y la última van en cero (vuelve al reposo).
const GESTOS := {
	# Pensativo: baja la cabeza dos veces, despacio
	"asentir": {"duracion": 2.4, "claves": [
		[0.0, {}],
		[0.55, {"Head": Vector3(14, 0, 0), "Neck": Vector3(5, 0, 0)}],
		[0.95, {"Head": Vector3(3, 0, 0), "Neck": Vector3(2, 0, 0)}],
		[1.4, {"Head": Vector3(11, 0, 0), "Neck": Vector3(4, 0, 0)}],
		[2.4, {}]]},
	# "Calmate": la mano derecha sube y despide algo con un gesto hacia afuera
	"desestimar": {"duracion": 1.9, "claves": [
		[0.0, {}],
		[0.45, {"RightArm": Vector3(-22, 0, -12), "RightForeArm": Vector3(-75, 0, 0), "RightHand": Vector3(0, 25, 0), "Head": Vector3(0, -6, 0)}],
		[0.8, {"RightArm": Vector3(-20, 0, -28), "RightForeArm": Vector3(-55, 0, 0), "RightHand": Vector3(0, -25, 0), "Head": Vector3(0, -8, 0)}],
		[1.9, {}]]},
	# Señala adelante con el brazo derecho
	"senalar": {"duracion": 2.6, "claves": [
		[0.0, {}],
		[0.6, {"RightArm": Vector3(-72, 0, -6), "RightForeArm": Vector3(-8, 0, 0), "Spine1": Vector3(0, -5, 0)}],
		[1.9, {"RightArm": Vector3(-70, 0, -6), "RightForeArm": Vector3(-8, 0, 0), "Spine1": Vector3(0, -5, 0)}],
		[2.6, {}]]},
	# Enojo que estalla: se inclina, los brazos se abren con las manos arriba
	"enojo": {"duracion": 2.2, "claves": [
		[0.0, {}],
		[0.35, {"Spine": Vector3(6, 0, 0), "Head": Vector3(6, 0, 0),
			"RightArm": Vector3(-30, 0, -18), "LeftArm": Vector3(-30, 0, 18),
			"RightForeArm": Vector3(-85, 0, 0), "LeftForeArm": Vector3(-85, 0, 0)}],
		[0.75, {"Spine": Vector3(9, 0, 0), "Head": Vector3(8, 0, 0),
			"RightArm": Vector3(-25, 0, -35), "LeftArm": Vector3(-25, 0, 35),
			"RightForeArm": Vector3(-60, 0, 0), "LeftForeArm": Vector3(-60, 0, 0)}],
		[1.2, {"Spine": Vector3(7, 0, 0), "Head": Vector3(5, 0, 0),
			"RightArm": Vector3(-30, 0, -20), "LeftArm": Vector3(-30, 0, 20),
			"RightForeArm": Vector3(-90, 0, 0), "LeftForeArm": Vector3(-90, 0, 0)}],
		[2.2, {}]]},
	# Mira el piso un momento
	"mirar_suelo": {"duracion": 3.0, "claves": [
		[0.0, {}],
		[0.7, {"Head": Vector3(24, 0, 0), "Neck": Vector3(10, 0, 0), "Spine2": Vector3(4, 0, 0)}],
		[2.2, {"Head": Vector3(26, 4, 0), "Neck": Vector3(10, 0, 0), "Spine2": Vector3(4, 0, 0)}],
		[3.0, {}]]},
	# Se encoge de hombros
	"hombros": {"duracion": 1.7, "claves": [
		[0.0, {}],
		[0.45, {"RightShoulder": Vector3(0, 0, -12), "LeftShoulder": Vector3(0, 0, 12),
			"RightArm": Vector3(-10, 0, -12), "LeftArm": Vector3(-10, 0, 12),
			"RightForeArm": Vector3(-50, 0, 0), "LeftForeArm": Vector3(-50, 0, 0), "Head": Vector3(0, 0, 6)}],
		[0.9, {"RightShoulder": Vector3(0, 0, -10), "LeftShoulder": Vector3(0, 0, 10),
			"RightArm": Vector3(-10, 0, -12), "LeftArm": Vector3(-10, 0, 12),
			"RightForeArm": Vector3(-45, 0, 0), "LeftForeArm": Vector3(-45, 0, 0), "Head": Vector3(0, 0, 5)}],
		[1.7, {}]]},
	# Suspira: el pecho sube y después se afloja
	"suspiro": {"duracion": 2.6, "claves": [
		[0.0, {}],
		[0.9, {"Spine1": Vector3(-3, 0, 0), "Spine2": Vector3(-3, 0, 0), "Head": Vector3(-4, 0, 0),
			"RightShoulder": Vector3(0, 0, -5), "LeftShoulder": Vector3(0, 0, 5)}],
		[1.8, {"Spine1": Vector3(4, 0, 0), "Spine2": Vector3(4, 0, 0), "Head": Vector3(7, 0, 0),
			"RightShoulder": Vector3(0, 0, 3), "LeftShoulder": Vector3(0, 0, -3)}],
		[2.6, {}]]},
	# Mira a un costado (su izquierda), como si escuchara algo o esquivara la mirada
	"mirar_costado": {"duracion": 2.8, "claves": [
		[0.0, {}],
		[0.6, {"Head": Vector3(4, 32, 0), "Neck": Vector3(0, 10, 0)}],
		[2.0, {"Head": Vector3(5, 30, 0), "Neck": Vector3(0, 10, 0)}],
		[2.8, {}]]},
	# Valeria se arrodilla junto a Mateo y le toma la mano (y se queda así: no vuelve al reposo).
	# Rodilla derecha en el piso, pierna izquierda adelante.
	"tomar_mano": {"duracion": 3.4, "claves": [
		[0.0, {}],
		[1.4, {"_cadera": Vector3(0, -0.42, -0.08), "LeftUpLeg": Vector3(-82, 0, 0), "LeftLeg": Vector3(80, 0, 0),
			"RightUpLeg": Vector3(-8, 0, 0), "RightLeg": Vector3(84, 0, 0), "RightFoot": Vector3(30, 0, 0),
			"Spine": Vector3(14, 0, 0), "Spine1": Vector3(6, 0, 0), "Head": Vector3(22, 0, 0)}],
		[2.6, {"_cadera": Vector3(0, -0.44, -0.08), "LeftUpLeg": Vector3(-84, 0, 0), "LeftLeg": Vector3(82, 0, 0),
			"RightUpLeg": Vector3(-8, 0, 0), "RightLeg": Vector3(86, 0, 0), "RightFoot": Vector3(30, 0, 0),
			"Spine": Vector3(20, 0, 0), "Spine1": Vector3(8, 0, 0), "Head": Vector3(26, 0, 0),
			"RightArm": Vector3(-28, 0, 6), "RightForeArm": Vector3(-6, 0, 0), "RightHand": Vector3(14, 0, 0)}],
		[3.4, {"_cadera": Vector3(0, -0.44, -0.08), "LeftUpLeg": Vector3(-84, 0, 0), "LeftLeg": Vector3(82, 0, 0),
			"RightUpLeg": Vector3(-8, 0, 0), "RightLeg": Vector3(86, 0, 0), "RightFoot": Vector3(30, 0, 0),
			"Spine": Vector3(22, 0, 0), "Spine1": Vector3(8, 0, 0), "Head": Vector3(28, 0, 0),
			"RightArm": Vector3(-30, 0, 6), "RightForeArm": Vector3(-6, 0, 0), "RightHand": Vector3(16, 0, 0)}]]},
	# Sentado (Lucas en el tren, después de los créditos): las manos sobre las rodillas,
	# temblando apenas. Loop.
	"sentado": {"duracion": 2.4, "loop": true, "claves": [
		[0.0, {"_cadera": Vector3(0, -0.43, -0.06), "LeftUpLeg": Vector3(-88, 0, 0), "RightUpLeg": Vector3(-88, 0, 0),
			"LeftLeg": Vector3(86, 0, 0), "RightLeg": Vector3(86, 0, 0), "Spine": Vector3(6, 0, 0), "Head": Vector3(8, 0, 0),
			"LeftArm": Vector3(-24, 0, -4), "RightArm": Vector3(-24, 0, 4), "LeftForeArm": Vector3(-30, 0, 0), "RightForeArm": Vector3(-30, 0, 0),
			"LeftHand": Vector3(2, 0, 0), "RightHand": Vector3(-2, 0, 0)}],
		[0.6, {"_cadera": Vector3(0, -0.43, -0.06), "LeftUpLeg": Vector3(-88, 0, 0), "RightUpLeg": Vector3(-88, 0, 0),
			"LeftLeg": Vector3(86, 0, 0), "RightLeg": Vector3(86, 0, 0), "Spine": Vector3(6, 0, 0), "Head": Vector3(8, 0, 0),
			"LeftArm": Vector3(-24, 0, -4), "RightArm": Vector3(-24, 0, 4), "LeftForeArm": Vector3(-30, 0, 0), "RightForeArm": Vector3(-30, 0, 0),
			"LeftHand": Vector3(-2, 0, 1), "RightHand": Vector3(3, 0, -1)}],
		[1.3, {"_cadera": Vector3(0, -0.43, -0.06), "LeftUpLeg": Vector3(-88, 0, 0), "RightUpLeg": Vector3(-88, 0, 0),
			"LeftLeg": Vector3(86, 0, 0), "RightLeg": Vector3(86, 0, 0), "Spine": Vector3(6, 0, 0), "Head": Vector3(9, 0, 0),
			"LeftArm": Vector3(-24, 0, -4), "RightArm": Vector3(-24, 0, 4), "LeftForeArm": Vector3(-30, 0, 0), "RightForeArm": Vector3(-30, 0, 0),
			"LeftHand": Vector3(3, 0, -1), "RightHand": Vector3(-2, 0, 1)}],
		[2.4, {"_cadera": Vector3(0, -0.43, -0.06), "LeftUpLeg": Vector3(-88, 0, 0), "RightUpLeg": Vector3(-88, 0, 0),
			"LeftLeg": Vector3(86, 0, 0), "RightLeg": Vector3(86, 0, 0), "Spine": Vector3(6, 0, 0), "Head": Vector3(8, 0, 0),
			"LeftArm": Vector3(-24, 0, -4), "RightArm": Vector3(-24, 0, 4), "LeftForeArm": Vector3(-30, 0, 0), "RightForeArm": Vector3(-30, 0, 0),
			"LeftHand": Vector3(2, 0, 0), "RightHand": Vector3(-2, 0, 0)}]]},
	# Se pasa la mano por la cara (cansancio, angustia)
	"mano_cara": {"duracion": 2.8, "claves": [
		[0.0, {}],
		[0.7, {"RightArm": Vector3(-42, 0, 18), "RightForeArm": Vector3(-115, 0, 0), "Head": Vector3(16, 0, 0)}],
		[1.8, {"RightArm": Vector3(-40, 0, 16), "RightForeArm": Vector3(-112, 0, 0), "Head": Vector3(20, 0, 0)}],
		[2.8, {}]]},
}

const PREFIJOS := ["mixamorig_", "mixamorig:", "mixamorig1_", ""]


## Crea (o reusa) el AnimationPlayer del modelo con la locomoción ("loco/...") y los
## gestos ("gestos/..."), y deja el reposo andando en loop.
static func preparar(modelo: Node3D, locomocion: AnimationLibrary) -> AnimationPlayer:
	var ap: AnimationPlayer = null
	var hay := modelo.find_children("*", "AnimationPlayer", true, false)
	if not hay.is_empty():
		ap = hay[0]
	else:
		ap = AnimationPlayer.new()
		ap.name = "AnimationPlayer"
		modelo.add_child(ap)
	if not ap.has_animation_library("loco"):
		ap.add_animation_library("loco", locomocion)
	var reposo := locomocion.get_animation("reposo")
	reposo.loop_mode = Animation.LOOP_LINEAR
	var esqueletos := modelo.find_children("*", "Skeleton3D", true, false)
	if not ap.has_animation_library("gestos") and not esqueletos.is_empty():
		ap.add_animation_library("gestos", biblioteca(esqueletos[0], locomocion))
	ap.play(REPOSO)
	return ap


## Arma los gestos para ese esqueleto a partir de los clips de captura del personaje
## (cada gesto parte del reposo, o del clip que diga su "base").
static func biblioteca(sk: Skeleton3D, locomocion: AnimationLibrary) -> AnimationLibrary:
	var lib := AnimationLibrary.new()
	var n := sk.get_bone_count()
	# orden: padres antes que hijos
	var orden := PackedInt32Array()
	var puesto := {}
	while orden.size() < n:
		for i in n:
			var p := sk.get_bone_parent(i)
			if not puesto.has(i) and (p < 0 or puesto.has(p)):
				orden.append(i)
				puesto[i] = true

	# Giro del esqueleto respecto del modelo (el personaje mira a +Z del modelo): los
	# giros escritos en ejes del personaje se pasan a ejes del esqueleto.
	var b := Basis.IDENTITY
	var nodo: Node = sk
	while nodo != null and nodo != sk.owner and nodo is Node3D:
		b = (nodo as Node3D).transform.basis.orthonormalized() * b
		nodo = nodo.get_parent()
	var a_esqueleto := b.get_rotation_quaternion().inverse()

	for nombre in GESTOS:
		var def: Dictionary = GESTOS[nombre]
		var base := locomocion.get_animation(def.get("base", "reposo"))
		if base == null:
			continue
		var pista := PackedInt32Array()
		pista.resize(n)
		pista.fill(-1)
		var pista_pos := -1
		for t in base.get_track_count():
			var hueso := sk.find_bone(base.track_get_path(t).get_concatenated_subnames())
			if hueso == -1:
				continue
			if base.track_get_type(t) == Animation.TYPE_ROTATION_3D:
				pista[hueso] = t
			elif base.track_get_type(t) == Animation.TYPE_POSITION_3D:
				pista_pos = t
		var claves: Array = []
		for c in def["claves"]:
			var giros := {}
			for h in c[1]:
				if h == "_cadera":
					giros[h] = a_esqueleto * (c[1][h] as Vector3)   # metros, en ejes del esqueleto
					continue
				var i := _hueso(sk, h)
				if i != -1:
					var g: Vector3 = c[1][h]
					var q := Quaternion.from_euler(Vector3(deg_to_rad(g.x), deg_to_rad(g.y), deg_to_rad(g.z)))
					giros[i] = a_esqueleto * q * a_esqueleto.inverse()
			claves.append([float(c[0]), giros])
		var anim := Animation.new()
		anim.length = def["duracion"]
		anim.loop_mode = Animation.LOOP_LINEAR if def.get("loop", false) else Animation.LOOP_NONE
		var nuevas := {}
		for i in n:
			if pista[i] != -1:
				var t := anim.add_track(Animation.TYPE_ROTATION_3D)
				anim.track_set_path(t, base.track_get_path(pista[i]))
				nuevas[i] = t
		var t_pos := -1
		if pista_pos != -1:
			t_pos = anim.add_track(Animation.TYPE_POSITION_3D)
			anim.track_set_path(t_pos, base.track_get_path(pista_pos))
		var cuadros := int(ceil(anim.length * FPS))
		var local: Array[Quaternion] = []
		local.resize(n)
		var glob: Array[Quaternion] = []
		glob.resize(n)
		for k in cuadros + 1:
			var tiempo := minf(k / FPS, anim.length)
			var tr := fmod(tiempo, base.length)
			for i in n:
				local[i] = base.rotation_track_interpolate(pista[i], tr) if pista[i] != -1 \
					else sk.get_bone_rest(i).basis.get_rotation_quaternion()
			var giros := _giros_en(claves, tiempo)
			for i in orden:
				var p := sk.get_bone_parent(i)
				var padre_g := glob[p] if p >= 0 else Quaternion.IDENTITY
				var g := padre_g * local[i]
				if giros.has(i):
					g = (giros[i] as Quaternion) * g
				glob[i] = g
				if nuevas.has(i):
					anim.rotation_track_insert_key(nuevas[i], tiempo, (padre_g.inverse() * g).normalized())
			if t_pos != -1:
				var cadera: Vector3 = base.position_track_interpolate(pista_pos, tr)
				if giros.has("_cadera"):
					cadera += giros["_cadera"]
				anim.position_track_insert_key(t_pos, tiempo, cadera)
		lib.add_animation(nombre, anim)
	return lib


# Giros de cada hueso en ese instante (interpolación suave entre claves)
static func _giros_en(claves: Array, tiempo: float) -> Dictionary:
	var res := {}
	for j in range(claves.size() - 1):
		var a: Array = claves[j]
		var b: Array = claves[j + 1]
		if tiempo < a[0] or tiempo > b[0]:
			continue
		var k := smoothstep(0.0, 1.0, (tiempo - a[0]) / maxf(b[0] - a[0], 0.001))
		var huesos := {}
		for h in a[1]:
			huesos[h] = true
		for h in b[1]:
			huesos[h] = true
		for h in huesos:
			if h is String:   # "_cadera": un corrimiento, no un giro
				res[h] = (a[1].get(h, Vector3.ZERO) as Vector3).lerp(b[1].get(h, Vector3.ZERO), k)
				continue
			var qa: Quaternion = a[1].get(h, Quaternion.IDENTITY)
			var qb: Quaternion = b[1].get(h, Quaternion.IDENTITY)
			res[h] = qa.slerp(qb, k)
		break
	return res


static func _hueso(sk: Skeleton3D, nombre: String) -> int:
	for prefijo in PREFIJOS:
		var i := sk.find_bone(prefijo + nombre)
		if i != -1:
			return i
	return -1

extends SceneTree

# ============================================================
#  IMPORTADOR DE CAPTURA DE MOVIMIENTO — RENCOR
#
#  Lee los BVH del dataset 100STYLE (tools/mocap/bvh/, captura
#  real hecha con trajes XSens), busca en cada uno el ciclo de
#  pasos más limpio (o, para el reposo, un tramo quieto que
#  empalme bien), lo deja en el lugar (sin avanzar) y lo pasa al
#  esqueleto de cada modelo del juego. Guarda una AnimationLibrary
#  por modelo.
#
#  Uso (desde la raíz del proyecto):
#    godot --headless --path . -s res://tools/mocap/importar_mocap.gd
#
#  Cada animación guarda metadatos:
#    velocidad      m/s a la que avanza la persona capturada
#    direccion      Vector2: x a la derecha, y adelante
#    alto_cadera    m, de la persona capturada (para escalar la velocidad)
#    contacto_izq / contacto_der   PackedFloat32Array, 1 si el pie apoya (uno por clave)
#  Todos los ciclos arrancan cuando apoya el pie izquierdo: así se
#  pueden mezclar en fase.
#
#  Cómo se pasa de un esqueleto a otro: cada hueso copia el giro
#  "en el mundo" del hueso equivalente de la captura, medido desde
#  la pose de reposo. Antes, cada hueso del modelo se alinea con la
#  dirección que tiene en la captura en reposo (por si el modelo
#  está en pose A y la captura en pose T).
# ============================================================

const CARPETA := "res://tools/mocap/bvh/"
const FPS := 30.0
const SUAVIZADO := 0.4   # s: suavizado del recorrido de la cadera (saca el balanceo de cada paso)

const OBJETIVOS := [
	{"modelo": "res://models/characters/protas/mateo/mateo.glb",
	 "salida": "res://models/animaciones/locomocion_mateo.res"},
	{"modelo": "res://models/characters/protas/valeria/valeria.glb",
	 "salida": "res://models/animaciones/locomocion_valeria.res",
	 "abrir_brazos": 6.0, "adelantar_brazos": 6.0},   # hombros angostos y más cadera
	{"modelo": "res://models/characters/protas/lucas/lucas.glb",
	 "salida": "res://models/animaciones/locomocion_lucas.res"},
]

# Frames útiles de cada archivo (Frame_Cuts.csv del dataset: saca las poses T del principio y el final)
const CORTES := {
	"Neutral_BR": [338, 5481], "Neutral_BW": [380, 8235], "Neutral_FR": [357, 4227],
	"Neutral_FW": [327, 7445], "Neutral_ID": [655, 1555], "Neutral_SR": [340, 3066],
	"Neutral_SW": [354, 5730], "Neutral_TR1": [304, 6775],
	"Crouched_BW": [441, 7526], "Crouched_FW": [430, 6762], "Crouched_ID": [568, 1250], "Crouched_SW": [503, 5153],
}

# [nombre, archivo, dirección buscada (x izquierda, y adelante, en el BVH)]
const CLIPS := [
	["reposo", "Neutral_ID", Vector2.ZERO],
	["caminar_adelante", "Neutral_FW", Vector2(0, 1)],
	["caminar_atras", "Neutral_BW", Vector2(0, -1)],
	["caminar_izquierda", "Neutral_SW", Vector2(1, 0)],
	["caminar_derecha", "Neutral_SW", Vector2(-1, 0)],
	["correr_adelante", "Neutral_FR", Vector2(0, 1)],
	["correr_atras", "Neutral_BR", Vector2(0, -1)],
	["correr_izquierda", "Neutral_SR", Vector2(1, 0)],
	["correr_derecha", "Neutral_SR", Vector2(-1, 0)],
	["agachado_reposo", "Crouched_ID", Vector2.ZERO],
	["agachado_adelante", "Crouched_FW", Vector2(0, 1)],
	["agachado_atras", "Crouched_BW", Vector2(0, -1)],
	["agachado_izquierda", "Crouched_SW", Vector2(1, 0)],
	["agachado_derecha", "Crouched_SW", Vector2(-1, 0)],
]

# hueso del BVH -> hueso del modelo (nombres de Mixamo, sin prefijo). Chest3 no tiene
# equivalente: su giro queda incluido en el de Spine2, porque se copian giros globales.
const MAPA := {
	"Hips": "Hips", "Chest": "Spine", "Chest2": "Spine1", "Chest4": "Spine2",
	"Neck": "Neck", "Head": "Head",
	"LeftCollar": "LeftShoulder", "LeftShoulder": "LeftArm", "LeftElbow": "LeftForeArm", "LeftWrist": "LeftHand",
	"RightCollar": "RightShoulder", "RightShoulder": "RightArm", "RightElbow": "RightForeArm", "RightWrist": "RightHand",
	"LeftHip": "LeftUpLeg", "LeftKnee": "LeftLeg", "LeftAnkle": "LeftFoot", "LeftToe": "LeftToeBase",
	"RightHip": "RightUpLeg", "RightKnee": "RightLeg", "RightAnkle": "RightFoot", "RightToe": "RightToeBase",
}

# hueso del modelo -> [hijo en el modelo, punto del BVH]: hacia dónde apunta cada hueso en reposo
const DIRECCIONES := {
	"Hips": ["Spine", "Chest"], "Spine": ["Spine1", "Chest2"], "Spine1": ["Spine2", "Chest4"],
	"Spine2": ["Neck", "Neck"], "Neck": ["Head", "Head"], "Head": ["HeadTop_End", "Head_fin"],
	"LeftShoulder": ["LeftArm", "LeftShoulder"], "LeftArm": ["LeftForeArm", "LeftElbow"],
	"LeftForeArm": ["LeftHand", "LeftWrist"], "LeftHand": ["LeftHandIndex1", "LeftWrist_fin"],
	"RightShoulder": ["RightArm", "RightShoulder"], "RightArm": ["RightForeArm", "RightElbow"],
	"RightForeArm": ["RightHand", "RightWrist"], "RightHand": ["RightHandIndex1", "RightWrist_fin"],
	"LeftUpLeg": ["LeftLeg", "LeftKnee"], "LeftLeg": ["LeftFoot", "LeftAnkle"],
	"LeftFoot": ["LeftToeBase", "LeftToe"], "LeftToeBase": ["LeftToe_End", "LeftToe_fin"],
	"RightUpLeg": ["RightLeg", "RightKnee"], "RightLeg": ["RightFoot", "RightAnkle"],
	"RightFoot": ["RightToeBase", "RightToe"], "RightToeBase": ["RightToe_End", "RightToe_fin"],
}

# Solo brazos y piernas se alinean con la pose de reposo de la captura. La columna, el
# cuello, la cabeza, las manos y los pies conservan la postura del modelo (si no, por
# ejemplo, un modelo con la cabeza un poco adelantada la tendría tirada para atrás).
const ALINEADOS := ["LeftArm", "LeftForeArm", "LeftHand", "RightArm",
	"RightForeArm", "RightHand", "LeftUpLeg", "LeftLeg", "RightUpLeg", "RightLeg"]

const PREFIJOS := ["mixamorig_", "mixamorig:", "mixamorig1_", ""]


# ----------------------------------------------------------
#  BVH
# ----------------------------------------------------------
class Bvh:
	const EJES := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	var nombres := PackedStringArray()
	var padres := PackedInt32Array()
	var offsets := PackedVector3Array()
	var canales: Array[PackedInt32Array] = []   # 0..2 posición X/Y/Z, 3..5 rotación X/Y/Z
	var columna := PackedInt32Array()
	var ancho := 0
	var frames := 0
	var dt := 1.0 / 60.0
	var datos := PackedFloat64Array()

	func agregar(nombre: String, padre: int) -> int:
		nombres.append(nombre)
		padres.append(padre)
		offsets.append(Vector3.ZERO)
		canales.append(PackedInt32Array())
		columna.append(-1)
		return nombres.size() - 1

	func indice(nombre: String) -> int:
		return nombres.find(nombre)

	func rotacion_local(f: int, j: int) -> Quaternion:
		var q := Quaternion.IDENTITY
		if columna[j] < 0:
			return q
		var base := f * ancho + columna[j]
		var cod := canales[j]
		for k in cod.size():
			if cod[k] >= 3:
				q = q * Quaternion(EJES[cod[k] - 3], deg_to_rad(datos[base + k]))
		return q

	func posicion_raiz(f: int) -> Vector3:
		var p := offsets[0]
		var base := f * ancho + columna[0]
		var cod := canales[0]
		for k in cod.size():
			if cod[k] < 3:
				p[cod[k]] += datos[base + k]
		return p

	# Cinemática directa de un frame: rotaciones y posiciones globales
	func fk(f: int, rot: Array[Quaternion], pos: PackedVector3Array) -> void:
		for j in nombres.size():
			var p := padres[j]
			var l := rotacion_local(f, j)
			if p < 0:
				rot[j] = l
				pos[j] = posicion_raiz(f)
			else:
				rot[j] = rot[p] * l
				pos[j] = pos[p] + rot[p] * offsets[j]

	# Posiciones en reposo (todas las rotaciones en cero: pose T)
	func reposo() -> PackedVector3Array:
		var pos := PackedVector3Array()
		pos.resize(nombres.size())
		for j in nombres.size():
			pos[j] = offsets[j] if padres[j] < 0 else pos[padres[j]] + offsets[j]
		return pos


func _leer_bvh(ruta: String) -> Bvh:
	var b := Bvh.new()
	var f := FileAccess.open(ruta, FileAccess.READ)
	if f == null:
		push_error("No se pudo abrir " + ruta)
		return null
	var pila: Array[int] = []
	var ultimo := -1
	var movimiento := false
	while not f.eof_reached():
		var linea := f.get_line().replace("\t", " ").strip_edges()
		if linea.is_empty():
			continue
		if movimiento:
			if linea.begins_with("Frames:"):
				b.frames = int(linea.get_slice(":", 1))
			elif linea.begins_with("Frame Time:"):
				b.dt = float(linea.get_slice(":", 1))
			else:
				b.datos.append_array(linea.split_floats(" ", false))
			continue
		var partes := linea.split(" ", false)
		match partes[0]:
			"ROOT", "JOINT":
				ultimo = b.agregar(partes[1], pila.back() if not pila.is_empty() else -1)
			"End":
				ultimo = b.agregar(b.nombres[pila.back()] + "_fin", pila.back())
			"{":
				pila.append(ultimo)
			"}":
				pila.pop_back()
			"OFFSET":
				b.offsets[ultimo] = Vector3(float(partes[1]), float(partes[2]), float(partes[3]))
			"CHANNELS":
				var cod := PackedInt32Array()
				for nombre in partes.slice(2):
					var eje := "XYZ".find(nombre[0])
					cod.append(eje + (3 if nombre.ends_with("rotation") else 0))
				b.canales[ultimo] = cod
				b.columna[ultimo] = b.ancho
				b.ancho += cod.size()
			"MOTION":
				movimiento = true
	b.frames = mini(b.frames, b.datos.size() / b.ancho)
	return b


# ----------------------------------------------------------
#  Análisis: recorrido, rumbo, velocidad y apoyos de los pies
# ----------------------------------------------------------
func _analizar(b: Bvh, desde: int, hasta: int) -> Dictionary:
	var n := hasta - desde
	var cadera := b.indice("Hips")
	var pecho := b.indice("Chest4")
	var puntos := {
		"tob_i": b.indice("LeftAnkle"), "tob_d": b.indice("RightAnkle"),
		"pun_i": b.indice("LeftToe_fin"), "pun_d": b.indice("RightToe_fin"),
	}
	var rot: Array[Quaternion] = []
	rot.resize(b.nombres.size())
	var pos := PackedVector3Array()
	pos.resize(b.nombres.size())

	var cx := PackedFloat32Array()
	var cz := PackedFloat32Array()
	var yaw := PackedFloat32Array()
	var p := {}
	for clave in puntos:
		p[clave] = PackedVector3Array()
	var anterior := 0.0
	for f in range(desde, hasta):
		b.fk(f, rot, pos)
		cx.append(pos[cadera].x)
		cz.append(pos[cadera].z)
		var frente: Vector3 = rot[cadera] * Vector3.BACK + rot[pecho] * Vector3.BACK
		var y := atan2(frente.x, frente.z)
		if f > desde:
			y = anterior + wrapf(y - anterior, -PI, PI)   # sin saltos de 360°
		anterior = y
		yaw.append(y)
		for clave in puntos:
			p[clave].append(pos[puntos[clave]])

	var sigma := SUAVIZADO / b.dt
	var rx := _suavizar(cx, sigma)
	var rz := _suavizar(cz, sigma)
	var ryaw := _suavizar(yaw, sigma)

	# piso: casi siempre hay una punta apoyada
	var minimos := PackedFloat32Array()
	for i in n:
		minimos.append(minf(p["pun_i"][i].y, p["pun_d"][i].y))
	var ordenados := minimos.duplicate()
	ordenados.sort()
	var piso := ordenados[int(n * 0.05)]

	var vel := PackedVector2Array()   # cm/s en el marco del cuerpo: x izquierda, y adelante
	var omega := PackedFloat32Array() # °/s
	for i in n:
		var a := maxi(i - 1, 0)
		var c := mini(i + 1, n - 1)
		var dt := (c - a) * b.dt
		var v := Vector3(rx[c] - rx[a], 0.0, rz[c] - rz[a]) / dt
		var local := Quaternion(Vector3.UP, ryaw[i]).inverse() * v
		vel.append(Vector2(local.x, local.z))
		omega.append(rad_to_deg(ryaw[c] - ryaw[a]) / dt)

	var reposo := b.reposo()
	var alto_tobillo := reposo[puntos["tob_i"]].y - reposo[puntos["pun_i"]].y
	var contactos := {}
	for lado in ["i", "d"]:
		var tob: PackedVector3Array = p["tob_" + lado]
		var pun: PackedVector3Array = p["pun_" + lado]
		var c := PackedFloat32Array()
		for i in n:
			var a := maxi(i - 1, 0)
			var s := mini(i + 1, n - 1)
			var v_tob := tob[s].distance_to(tob[a]) / ((s - a) * b.dt)
			var v_pun := pun[s].distance_to(pun[a]) / ((s - a) * b.dt)
			var apoya := (tob[i].y - piso < alto_tobillo + 5.0 and v_tob < 45.0) \
				or (pun[i].y - piso < 4.0 and v_pun < 45.0)
			c.append(1.0 if apoya else 0.0)
		contactos[lado] = _limpiar(c, 4)
	var aterrizajes := PackedInt32Array()
	var ci: PackedFloat32Array = contactos["i"]
	for i in range(1, n):
		if ci[i] > 0.5 and ci[i - 1] < 0.5:
			aterrizajes.append(i)

	return {"desde": desde, "n": n, "dt": b.dt, "rx": rx, "rz": rz, "yaw": ryaw, "piso": piso,
		"vel": vel, "omega": omega, "contacto_i": contactos["i"], "contacto_d": contactos["d"],
		"aterrizajes": aterrizajes}


func _suavizar(x: PackedFloat32Array, sigma: float) -> PackedFloat32Array:
	var r := int(ceil(sigma * 3.0))
	var pesos := PackedFloat32Array()
	for k in range(-r, r + 1):
		pesos.append(exp(-0.5 * pow(k / sigma, 2.0)))
	var salida := PackedFloat32Array()
	salida.resize(x.size())
	var ultimo := x.size() - 1
	for i in x.size():
		var suma := 0.0
		var total := 0.0
		for k in range(-r, r + 1):
			var w := pesos[k + r]
			suma += x[clampi(i + k, 0, ultimo)] * w
			total += w
		salida[i] = suma / total
	return salida


# Saca apoyos y huecos de menos de `minimo` frames (ruido)
func _limpiar(c: PackedFloat32Array, minimo: int) -> PackedFloat32Array:
	for valor in [1.0, 0.0]:
		var i := 0
		while i < c.size():
			if c[i] != valor:
				i += 1
				continue
			var j := i
			while j < c.size() and c[j] == valor:
				j += 1
			if j - i < minimo and i > 0 and j < c.size():
				for k in range(i, j):
					c[k] = 1.0 - valor
			i = j
	return c


# Pose de un frame relativa al recorrido: rotaciones locales (la de la cadera sin el
# rumbo) y la posición de la cadera respecto del punto del piso debajo del recorrido.
func _pose(b: Bvh, an: Dictionary, f: float) -> Array:
	var f0 := int(floor(f))
	var t := f - f0
	var a := _pose_entera(b, an, f0)
	if t < 0.0001:
		return a
	var c := _pose_entera(b, an, f0 + 1)
	var locales: Array[Quaternion] = []
	for j in a[0].size():
		locales.append((a[0][j] as Quaternion).slerp(c[0][j], t))
	return [locales, (a[1] as Vector3).lerp(c[1], t)]


func _pose_entera(b: Bvh, an: Dictionary, f: int) -> Array:
	var i := clampi(f - an["desde"], 0, an["n"] - 1)
	var g: int = an["desde"] + i
	var raiz := Quaternion(Vector3.UP, an["yaw"][i])
	var locales: Array[Quaternion] = []
	for j in b.nombres.size():
		locales.append(b.rotacion_local(g, j))
	locales[0] = raiz.inverse() * locales[0]
	var p := b.posicion_raiz(g)
	var rel := raiz.inverse() * Vector3(p.x - an["rx"][i], p.y - an["piso"], p.z - an["rz"][i])
	return [locales, rel]


func _diferencia(a: Array, c: Array) -> float:
	var total := 0.0
	for j in a[0].size():
		total += (a[0][j] as Quaternion).angle_to(c[0][j])
	return total + (a[1] as Vector3).distance_to(c[1]) / 5.0


# ----------------------------------------------------------
#  Elegir el tramo
# ----------------------------------------------------------
# Un ciclo (de un apoyo del pie izquierdo al siguiente) yendo lo más derecho posible en
# la dirección pedida, que empalme bien consigo mismo. En la captura la persona se mueve
# en una sala chica y casi siempre va doblando: se prefiere el ciclo más recto y, entre
# los parecidos, el más rápido (en el juego se camina más rápido que en la captura).
func _elegir_ciclo(b: Bvh, an: Dictionary, direccion: Vector2) -> Dictionary:
	var at: PackedInt32Array = an["aterrizajes"]
	var vel: PackedVector2Array = an["vel"]
	var omega: PackedFloat32Array = an["omega"]
	var candidatos := []
	for k in at.size() - 1:
		var a := at[k]
		var c := at[k + 1]
		var dur: float = (c - a) * an["dt"]
		if dur < 0.45 or dur > 1.8:
			continue
		var bien := true
		var giro := 0.0
		for i in range(a, c):
			var v := vel[i]
			if v.length() < 20.0 or v.normalized().dot(direccion) < cos(deg_to_rad(30.0)) or absf(omega[i]) > 60.0:
				bien = false
				break
		if not bien:
			continue
		giro = absf(an["yaw"][c] - an["yaw"][a]) / dur   # rad/s de giro neto en el ciclo
		var raiz := Quaternion(Vector3.UP, an["yaw"][(a + c) / 2])
		var mov := raiz.inverse() * Vector3(an["rx"][c] - an["rx"][a], 0.0, an["rz"][c] - an["rz"][a])
		var mov2 := Vector2(mov.x, mov.z)
		if mov2.normalized().dot(direccion) < cos(deg_to_rad(20.0)):
			continue
		candidatos.append({"a": a, "c": c, "dur": dur, "rapidez": mov2.length() / dur,
			"mov": mov2, "giro": rad_to_deg(giro)})
	if candidatos.is_empty():
		return {}
	var rapideces := []
	for cand in candidatos:
		rapideces.append(cand["rapidez"])
	rapideces.sort()
	var mediana: float = rapideces[rapideces.size() / 2]
	var mejor := {}
	var menor := INF
	for cand in candidatos:
		if cand["rapidez"] < mediana * 0.85 or cand["giro"] > 25.0:
			continue
		var costo: float = _diferencia(_pose(b, an, an["desde"] + cand["a"]), _pose(b, an, an["desde"] + cand["c"])) \
			+ cand["giro"] * 0.06 - 2.0 * (cand["rapidez"] / mediana - 1.0)
		if costo < menor:
			menor = costo
			mejor = cand
	mejor["costo"] = menor
	mejor["candidatos"] = candidatos.size()
	return mejor


# Reposo: un tramo quieto de 3 a 5 s cuyo final se parezca al principio
func _elegir_reposo(b: Bvh, an: Dictionary) -> Dictionary:
	var vel: PackedVector2Array = an["vel"]
	var paso := int(0.2 / an["dt"])
	var mejor := {}
	var menor := INF
	for largo_s in [3.0, 3.5, 4.0, 4.5, 5.0]:
		var largo := int(largo_s / an["dt"])
		var a := 0
		while a + largo < an["n"]:
			var quieto := true
			for i in range(a, a + largo, 6):
				if vel[i].length() > 12.0:
					quieto = false
					break
			if quieto:
				var costo := _diferencia(_pose(b, an, an["desde"] + a), _pose(b, an, an["desde"] + a + largo))
				if costo < menor:
					menor = costo
					mejor = {"a": a, "c": a + largo, "dur": largo * an["dt"], "rapidez": 0.0, "mov": Vector2.ZERO, "costo": costo}
			a += paso
	return mejor


# Muestrea el tramo a FPS y lo hace empalmar: la diferencia entre el final y el
# principio se reparte a lo largo del ciclo.
func _muestrear(b: Bvh, an: Dictionary, tramo: Dictionary) -> Array:
	var claves := maxi(int(round(tramo["dur"] * FPS)), 2)
	var a: float = an["desde"] + tramo["a"]
	var c: float = an["desde"] + tramo["c"]
	var poses := []
	for k in claves + 1:
		poses.append(_pose(b, an, lerpf(a, c, float(k) / claves)))
	var primera: Array = poses[0]
	var ultima: Array = poses[claves]
	for j in primera[0].size():
		var delta: Quaternion = (ultima[0][j] as Quaternion) * (primera[0][j] as Quaternion).inverse()
		for k in claves + 1:
			var u := float(k) / claves
			poses[k][0][j] = Quaternion.IDENTITY.slerp(delta.inverse(), u) * poses[k][0][j]
	var deriva: Vector3 = (ultima[1] as Vector3) - (primera[1] as Vector3)
	for k in claves + 1:
		poses[k][1] = (poses[k][1] as Vector3) - deriva * (float(k) / claves)
	poses.resize(claves)
	_enderezar_cabeza(b, poses)
	return poses


# La persona capturada camina mirando el piso (estaba en una sala con marcas). Se levanta
# la cabeza (mitad el cuello, mitad la cabeza) hasta que en promedio mire MIRADA grados.
const MIRADA := -6.0

func _enderezar_cabeza(b: Bvh, poses: Array) -> void:
	var cuello := b.indice("Neck")
	var cabeza := b.indice("Head")
	var suma := 0.0
	for pose in poses:
		var frente := _global(b, pose[0], cabeza) * Vector3.BACK
		suma += rad_to_deg(asin(clampf(frente.y, -1.0, 1.0)))
	var subir := MIRADA - suma / poses.size()
	var rx := Quaternion(Vector3.RIGHT, deg_to_rad(-subir * 0.5))
	for pose in poses:
		var gp := _global(b, pose[0], b.padres[cuello])
		pose[0][cuello] = gp.inverse() * rx * gp * pose[0][cuello]
		var gc := _global(b, pose[0], cuello)
		pose[0][cabeza] = gc.inverse() * rx * gc * pose[0][cabeza]
	print("    cabeza: miraba %.0f°, se levanta %.0f°" % [suma / poses.size(), subir])


func _global(b: Bvh, locales: Array, j: int) -> Quaternion:
	var q: Quaternion = locales[j]
	var p := b.padres[j]
	while p >= 0:
		q = (locales[p] as Quaternion) * q
		p = b.padres[p]
	return q


# ----------------------------------------------------------
#  Modelo de destino
# ----------------------------------------------------------
func _preparar_objetivo(ruta: String, b: Bvh, ajustes: Dictionary = {}) -> Dictionary:
	var escena := (load(ruta) as PackedScene).instantiate()
	var sk: Skeleton3D = escena.find_children("*", "Skeleton3D", true, false)[0]
	var reproductores := escena.find_children("*", "AnimationPlayer", true, false)
	var raiz: Node = escena
	if not reproductores.is_empty():
		var ap: AnimationPlayer = reproductores[0]
		raiz = ap.get_node(ap.root_node)
		var lista := ap.get_animation_list()
		if not lista.is_empty():
			print("  ejemplo de pista existente: ", ap.get_animation(lista[0]).track_get_path(0))
	var ruta_esqueleto := str(raiz.get_path_to(sk))

	var n := sk.get_bone_count()
	var pt := PackedVector3Array()
	var rt: Array[Quaternion] = []
	var rest_local: Array[Quaternion] = []
	var padre := PackedInt32Array()
	for i in n:
		var g := sk.get_bone_global_rest(i)
		pt.append(g.origin)
		rt.append(g.basis.orthonormalized().get_rotation_quaternion())
		rest_local.append(sk.get_bone_rest(i).basis.orthonormalized().get_rotation_quaternion())
		padre.append(sk.get_bone_parent(i))
	var orden := PackedInt32Array()
	var agregado := {}
	while orden.size() < n:
		for i in n:
			if not agregado.has(i) and (padre[i] < 0 or agregado.has(padre[i])):
				orden.append(i)
				agregado[i] = true

	var hueso := func(nombre: String) -> int:
		for prefijo in PREFIJOS:
			var i := sk.find_bone(prefijo + nombre)
			if i != -1:
				return i
		return -1

	# marco del cuerpo del modelo: arriba, izquierda, adelante (en el espacio del esqueleto).
	# "Arriba" es el arriba de la escena del modelo (no la columna, que puede estar inclinada).
	var a_escena := Transform3D.IDENTITY
	var nodo: Node = sk
	while nodo != escena:
		a_escena = (nodo as Node3D).transform * a_escena
		nodo = nodo.get_parent()
	# "Adelante" en reposo sale de las puntas de los pies (las caderas de los modelos con
	# rig automático suelen tener una pierna más adelantada que la otra).
	var arriba := (a_escena.basis.inverse() * Vector3.UP).normalized()
	var adelante := Vector3.ZERO
	for lado in ["Left", "Right"]:
		var d: Vector3 = pt[hueso.call(lado + "ToeBase")] - pt[hueso.call(lado + "Foot")]
		adelante += (d - arriba * d.dot(arriba)).normalized()
	adelante = adelante.normalized()
	var izquierda := arriba.cross(adelante).normalized()
	var m := Basis(izquierda, arriba, adelante)
	var qm := m.get_rotation_quaternion()
	# Las animaciones salen mirando al +Z de la escena (el frente de glTF), aunque el
	# modelo en reposo mire para otro lado: así las usa cualquier escena igual.
	var frente_escena := a_escena.basis.inverse() * Vector3.BACK
	frente_escena = (frente_escena - arriba * frente_escena.dot(arriba)).normalized()
	var giro := Quaternion(adelante, frente_escena) if adelante.dot(frente_escena) > -0.9999 \
		else Quaternion(arriba, PI)
	print("  arriba=", arriba, " adelante en reposo=", adelante, " -> se gira %d° para mirar a +Z" \
		% rad_to_deg(adelante.signed_angle_to(frente_escena, arriba)))

	# reposo de la captura
	var ps := b.reposo()
	var bajo_s := INF
	for j in ps.size():
		bajo_s = minf(bajo_s, ps[j].y)
	var alto_s := ps[b.indice("Hips")].y - bajo_s

	var cadera: int = hueso.call("Hips")
	var bajo_t := INF
	for nombre in ["LeftFoot", "LeftToeBase", "LeftToe_End", "RightFoot", "RightToeBase", "RightToe_End"]:
		var i: int = hueso.call(nombre)
		if i != -1:
			bajo_t = minf(bajo_t, pt[i].dot(arriba))
	var alto_t := pt[cadera].dot(arriba) - bajo_t
	var suelo := pt[cadera] - arriba * alto_t

	var fuente := PackedInt32Array()
	fuente.resize(n)
	fuente.fill(-1)
	var alinear: Array[Quaternion] = []
	alinear.resize(n)
	for origen in MAPA:
		var i: int = hueso.call(MAPA[origen])
		if i == -1:
			push_warning("  el modelo no tiene " + MAPA[origen])
			continue
		fuente[i] = b.indice(origen)
		alinear[i] = Quaternion.IDENTITY
		if not MAPA[origen] in ALINEADOS:
			continue
		var par: Array = DIRECCIONES.get(MAPA[origen], [])
		var hijo: int = hueso.call(par[0]) if not par.is_empty() else -1
		if hijo == -1:
			continue
		var dir_t := (pt[hijo] - pt[i]).normalized()
		var dir_s := m * (ps[b.indice(par[1])] - ps[b.indice(origen)]).normalized()
		if dir_t.dot(dir_s) < 0.9999:
			alinear[i] = Quaternion(dir_t, dir_s)
		if dir_t.angle_to(dir_s) > deg_to_rad(10.0):
			print("  %s: el modelo y la captura difieren %d° en reposo" % [MAPA[origen], rad_to_deg(dir_t.angle_to(dir_s))])

	var info := {"ruta_esqueleto": ruta_esqueleto, "nombres": [], "n": n, "padre": padre, "orden": orden,
		"rt": rt, "rest_local": rest_local, "fuente": fuente, "alinear": alinear, "qm": qm, "m": m, "giro": giro,
		"k": alto_t / alto_s, "suelo": suelo, "cadera": cadera, "alto_s": alto_s}
	for i in n:
		info["nombres"].append(sk.get_bone_name(i))

	# Ajuste de brazos por modelo (abrir / adelantar, en grados), sobre toda la cadena del
	# brazo. Sirve para cuerpos más angostos o con más cadera que la persona capturada: los
	# brazos de la captura les quedarían metidos en la cadera o atrás de la espalda.
	var extra: Array[Quaternion] = []
	extra.resize(n)
	extra.fill(Quaternion.IDENTITY)
	var abrir := deg_to_rad(float(ajustes.get("abrir_brazos", 0.0)))
	var adelantar := deg_to_rad(float(ajustes.get("adelantar_brazos", 0.0)))
	if abrir != 0.0 or adelantar != 0.0:
		var izq := giro * izquierda
		var abajo := -arriba
		var s_abrir := signf(frente_escena.cross(abajo).dot(izq))
		var s_adelantar := signf(izq.cross(abajo).dot(frente_escena))
		for lado in [["LeftArm", 1.0], ["RightArm", -1.0]]:
			var raiz_brazo: int = hueso.call(lado[0])
			if raiz_brazo == -1:
				continue
			var q := Quaternion(izq, adelantar * s_adelantar) * Quaternion(frente_escena, abrir * s_abrir * lado[1])
			for i in n:
				var j := i
				while j != -1 and j != raiz_brazo:
					j = padre[j]
				if j == raiz_brazo:
					extra[i] = q
	info["extra"] = extra
	print("  esqueleto en '%s', %d huesos, escala captura→modelo %.4f" % [ruta_esqueleto, n, info["k"]])
	escena.free()
	return info


# Pasa una pose de la captura al modelo: [rotaciones locales, posición de la cadera]
func _retargetear(b: Bvh, pose: Array, obj: Dictionary) -> Array:
	var locales: Array = pose[0]
	var g_s: Array[Quaternion] = []
	g_s.resize(locales.size())
	for j in locales.size():
		var p := b.padres[j]
		g_s[j] = locales[j] if p < 0 else g_s[p] * locales[j]

	var n: int = obj["n"]
	var g_t: Array[Quaternion] = []
	g_t.resize(n)
	var qm: Quaternion = obj["qm"]
	var giro: Quaternion = obj["giro"]
	for i in obj["orden"]:
		var f: int = obj["fuente"][i]
		var p: int = obj["padre"][i]
		if f >= 0:
			g_t[i] = obj["extra"][i] * giro * qm * g_s[f] * qm.inverse() * obj["alinear"][i] * obj["rt"][i]
		else:
			g_t[i] = (g_t[p] if p >= 0 else giro) * obj["rest_local"][i]
	var l_t: Array[Quaternion] = []
	l_t.resize(n)
	for i in n:
		var p: int = obj["padre"][i]
		l_t[i] = (g_t[p].inverse() * g_t[i]).normalized() if p >= 0 else g_t[i].normalized()
	var pos: Vector3 = obj["suelo"] + giro * ((obj["m"] as Basis) * ((pose[1] as Vector3) * obj["k"]))
	return [l_t, pos]


func _crear_animacion(b: Bvh, poses: Array, tramo: Dictionary, obj: Dictionary, an: Dictionary) -> Animation:
	var anim := Animation.new()
	var claves := poses.size()
	anim.length = tramo["dur"]
	anim.loop_mode = Animation.LOOP_LINEAR
	var resultado := []
	for pose in poses:
		resultado.append(_retargetear(b, pose, obj))
	for i in obj["n"]:
		var pista := anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(pista, NodePath(obj["ruta_esqueleto"] + ":" + obj["nombres"][i]))
		if obj["fuente"][i] < 0:
			anim.rotation_track_insert_key(pista, 0.0, resultado[0][0][i])
			continue
		for k in claves:
			anim.rotation_track_insert_key(pista, tramo["dur"] * k / claves, resultado[k][0][i])
	var pista_pos := anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(pista_pos, NodePath(obj["ruta_esqueleto"] + ":" + obj["nombres"][obj["cadera"]]))
	for k in claves:
		anim.position_track_insert_key(pista_pos, tramo["dur"] * k / claves, resultado[k][1])

	var mov: Vector2 = tramo["mov"]
	anim.set_meta("velocidad", tramo["rapidez"] / 100.0)
	anim.set_meta("direccion", Vector2(-mov.x, mov.y).normalized() if mov.length() > 0.001 else Vector2.ZERO)
	anim.set_meta("alto_cadera", obj["alto_s"] / 100.0)
	for lado in ["i", "d"]:
		var c := PackedFloat32Array()
		var origen: PackedFloat32Array = an["contacto_" + lado]
		for k in claves:
			c.append(origen[clampi(int(round(lerpf(tramo["a"], tramo["c"], float(k) / claves))), 0, an["n"] - 1)])
		anim.set_meta("contacto_izq" if lado == "i" else "contacto_der", c)
	return anim


# ----------------------------------------------------------
func _init() -> void:
	var inicio := Time.get_ticks_msec()
	var archivos := {}
	var analisis := {}
	var tramos := {}
	for clip in CLIPS:
		var archivo: String = clip[1]
		if not archivos.has(archivo):
			var b := _leer_bvh(CARPETA + archivo + ".bvh")
			if b == null:
				quit(1)
				return
			archivos[archivo] = b
			var corte: Array = CORTES[archivo]
			analisis[archivo] = _analizar(b, corte[0], mini(corte[1], b.frames))
			print("%s: %d frames, %d apoyos del pie izquierdo" % [archivo, b.frames, analisis[archivo]["aterrizajes"].size()])
		var an: Dictionary = analisis[archivo]
		var tramo := _elegir_reposo(archivos[archivo], an) if clip[2] == Vector2.ZERO \
			else _elegir_ciclo(archivos[archivo], an, clip[2])
		if tramo.is_empty():
			push_error("No se encontró un tramo para " + clip[0])
			continue
		tramos[clip[0]] = tramo
		print("  %-18s frames %5d-%5d  %.2f s  %.2f m/s  mov=%s  costo %.2f  (%s candidatos)" % [clip[0],
			tramo["a"] + an["desde"], tramo["c"] + an["desde"], tramo["dur"], tramo["rapidez"] / 100.0,
			tramo["mov"].normalized(), tramo["costo"], tramo.get("candidatos", "-")])

	for objetivo in OBJETIVOS:
		print("Modelo ", objetivo["modelo"])
		var cualquiera: Bvh = archivos.values()[0]
		var obj := _preparar_objetivo(objetivo["modelo"], cualquiera, objetivo)
		var biblioteca := AnimationLibrary.new()
		for clip in CLIPS:
			if not tramos.has(clip[0]):
				continue
			var b: Bvh = archivos[clip[1]]
			var an: Dictionary = analisis[clip[1]]
			var poses := _muestrear(b, an, tramos[clip[0]])
			biblioteca.add_animation(clip[0], _crear_animacion(b, poses, tramos[clip[0]], obj, an))
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(objetivo["salida"].get_base_dir()))
		var err := ResourceSaver.save(biblioteca, objetivo["salida"])
		print("  guardado ", objetivo["salida"], " (", error_string(err), ")")
	print("Listo en %.1f s" % ((Time.get_ticks_msec() - inicio) / 1000.0))
	quit()

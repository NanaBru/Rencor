extends Node

# ============================================================
#  CONSTRUCTOR DE LA CALLE — herramienta, no es parte del juego.
#  Arma scenes/levels/calle.tscn (escena 2 del guion):
#   - el edificio de Mateo por dentro: pasillo del 1° piso,
#     escalera en U y hall de planta baja;
#   - la cuadra de Mateo, la intersección en T y la cuadra que
#     lleva a la boca del subte, con la escuela al fondo;
#   - faroles, postes con cables, bolsas de basura, la pared con
#     los nombres, el recorrido de Lucas y los disparadores.
#  La geometría se junta en pocas mallas (una por material y por
#  bloque) para que el renderer no tenga cientos de objetos.
#
#  Correrlo:  godot --path . res://tools/construir_calle/construir_calle.tscn
#  OJO: genera la escena de cero y pisa los cambios hechos a mano.
#  Medidas en metros. +X = este, -Z = norte. Vereda a 0,15 m.
# ============================================================

const RUTA_ESCENA := "res://scenes/levels/calle.tscn"
const M := "res://materials/calle/"
const MODELOS := "res://models/modelos organizados/"

const PISO_PB := 0.3
const PISO_1P := 3.6
const DESCANSO := 1.95
const VEREDA := 0.15

var raiz: Node3D
var mat := {}
var _caja := BoxMesh.new()
var _cilindro := CylinderMesh.new()
var _esfera := SphereMesh.new()
var _azar := RandomNumberGenerator.new()


# ----------------------------------------------------------
#  Grupo: muchas cajas → una malla por material + colisiones
# ----------------------------------------------------------
class Grupo:
	var nombre := ""
	var superficies := {}          # Material -> SurfaceTool
	var formas: Array = []         # [Transform3D, Vector3]
	var caja: BoxMesh
	var cilindro: CylinderMesh
	var esfera: SphereMesh

	func _init(n: String, c: BoxMesh, ci: CylinderMesh, e: SphereMesh) -> void:
		nombre = n
		caja = c
		cilindro = ci
		esfera = e

	func _st(m: Material) -> SurfaceTool:
		if not superficies.has(m):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			superficies[m] = st
		return superficies[m]

	## Caja por dos esquinas (alineada a los ejes)
	func caja_ab(m: Material, a: Vector3, b: Vector3, colision := true) -> void:
		var lo := a.min(b)
		var hi := a.max(b)
		agregar(m, (lo + hi) * 0.5, hi - lo, Basis.IDENTITY, colision)

	func agregar(m: Material, centro: Vector3, tam: Vector3, giro := Basis.IDENTITY, colision := true) -> void:
		var t_seguro := Vector3(maxf(tam.x, 0.001), maxf(tam.y, 0.001), maxf(tam.z, 0.001))
		var t := Transform3D(giro * Basis.from_scale(t_seguro), centro)
		_st(m).append_from(caja, 0, t)
		if colision:
			formas.append([Transform3D(giro, centro), t_seguro])

	## Cilindro de `desde` a `hasta` (caños, barandas, cables, postes)
	func tubo(m: Material, desde: Vector3, hasta: Vector3, radio: float) -> void:
		var eje := hasta - desde
		var largo := eje.length()
		if largo < 0.001:
			return
		var y := eje / largo
		var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
		var z := x.cross(y)
		var b := Basis(x, y, z) * Basis.from_scale(Vector3(radio * 2.0, largo, radio * 2.0))
		_st(m).append_from(cilindro, 0, Transform3D(b, (desde + hasta) * 0.5))

	func bulto(m: Material, centro: Vector3, tam: Vector3, giro := Basis.IDENTITY) -> void:
		_st(m).append_from(esfera, 0, Transform3D(giro * Basis.from_scale(tam), centro))

	func construir(padre: Node3D, sombras := true) -> Node3D:
		var nodo := Node3D.new()
		nodo.name = nombre
		padre.add_child(nodo)
		if not superficies.is_empty():
			var malla := ArrayMesh.new()
			for m in superficies:
				var st: SurfaceTool = superficies[m]
				st.commit(malla)
				malla.surface_set_material(malla.get_surface_count() - 1, m)
			var mi := MeshInstance3D.new()
			mi.name = "Malla"
			mi.mesh = malla
			if not sombras:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			nodo.add_child(mi)
		if not formas.is_empty():
			var cuerpo := StaticBody3D.new()
			cuerpo.name = "Colision"
			nodo.add_child(cuerpo)
			for f in formas:
				var cs := CollisionShape3D.new()
				var bs := BoxShape3D.new()
				bs.size = f[1]
				cs.shape = bs
				cs.transform = f[0]
				cuerpo.add_child(cs)
		return nodo


func _grupo(n: String) -> Grupo:
	return Grupo.new(n, _caja, _cilindro, _esfera)


# ----------------------------------------------------------
func _ready() -> void:
	_azar.seed = 1983
	_caja.size = Vector3.ONE
	_cilindro.top_radius = 0.5
	_cilindro.bottom_radius = 0.5
	_cilindro.height = 1.0
	_cilindro.radial_segments = 8
	_cilindro.rings = 1
	_esfera.radius = 0.5
	_esfera.height = 1.0
	_esfera.radial_segments = 10
	_esfera.rings = 6

	raiz = Node3D.new()
	raiz.name = "Calle"
	raiz.set_script(load("res://scripts/levels/calle.gd"))

	_materiales()
	_ambiente()
	_edificio_mateo()
	_cuadras()
	_calles()
	_faroles()
	_postes_y_cables()
	_subte()
	_escuela()
	_pared_nombres()
	_detalles()
	_jugador_y_lucas()

	_duenio(raiz, raiz)
	var empaquetada := PackedScene.new()
	var error := empaquetada.pack(raiz)
	if error != OK:
		push_error("No se pudo empaquetar la escena: %d" % error)
	else:
		error = ResourceSaver.save(empaquetada, RUTA_ESCENA)
		print("Guardada %s (error %d)" % [RUTA_ESCENA, error])
	raiz.free()
	get_tree().quit()


func _duenio(nodo: Node, duenio: Node) -> void:
	for hijo in nodo.get_children():
		hijo.owner = duenio
		# Las escenas instanciadas guardan solo la instancia, no sus hijos
		if hijo.scene_file_path == "":
			_duenio(hijo, duenio)


# ----------------------------------------------------------
#  Materiales
# ----------------------------------------------------------
var _tex_ruido: NoiseTexture2D

func _shader(nombre: String, params := {}) -> ShaderMaterial:
	if _tex_ruido == null:
		# Un solo ruido precalculado para todos los materiales (manchas, humedad, desgaste)
		var ruido := FastNoiseLite.new()
		ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		ruido.frequency = 0.06
		ruido.fractal_octaves = 4
		_tex_ruido = NoiseTexture2D.new()
		_tex_ruido.width = 256
		_tex_ruido.height = 256
		_tex_ruido.seamless = true
		_tex_ruido.generate_mipmaps = true
		_tex_ruido.noise = ruido
	var m := ShaderMaterial.new()
	m.shader = load(M + nombre + ".gdshader")
	m.set_shader_parameter("tex_ruido", _tex_ruido)
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m


func _std(color: Color, rugosidad := 0.8, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rugosidad
	m.metallic = metal
	return m


func _materiales() -> void:
	mat.pared_pb = _shader("pared_interior", {piso = PISO_PB, color_pared = Color(0.55, 0.52, 0.45), color_zocalo = Color(0.22, 0.19, 0.16), mugre = 0.85})
	mat.pared_1p = _shader("pared_interior", {piso = PISO_1P, color_pared = Color(0.55, 0.52, 0.45), color_zocalo = Color(0.22, 0.19, 0.16), mugre = 0.85})
	mat.pared_escalera = _shader("pared_interior", {piso = -50.0, alto_zocalo = 0.0, color_pared = Color(0.52, 0.49, 0.43), mugre = 0.95})
	mat.techo = _shader("pared_interior", {piso = -50.0, alto_zocalo = 0.0, color_pared = Color(0.6, 0.58, 0.53), mugre = 0.7})
	mat.piso_pb = _shader("baldosas", {tam = 0.3, damero = 1.0, color_a = Color(0.55, 0.52, 0.47), color_b = Color(0.14, 0.13, 0.12)})
	mat.piso_1p = _shader("baldosas", {tam = 0.25, damero = 0.0, color_a = Color(0.45, 0.4, 0.33), granito = 0.9, brillo = 0.4})
	mat.escalon = _shader("baldosas", {tam = 0.6, damero = 0.0, color_a = Color(0.42, 0.41, 0.39), granito = 1.0, brillo = 0.5})
	mat.vereda = _shader("vereda", {})
	mat.cordon = _std(Color(0.42, 0.41, 0.39), 0.9)
	mat.azulejo = _shader("azulejos", {})
	mat.persiana = _shader("persiana", {})
	mat.persiana_verde = _shader("persiana", {color_chapa = Color(0.22, 0.3, 0.26)})
	mat.vidrio = _shader("ventana", {prendida = 0.0})
	mat.ventana_luz = _shader("ventana", {prendida = 1.0})
	mat.ventana_fria = _shader("ventana", {prendida = 1.0, color_luz = Color(0.6, 0.72, 1.0), intensidad = 0.9})
	var vidrio_claro := StandardMaterial3D.new()
	vidrio_claro.albedo_color = Color(0.2, 0.22, 0.24, 0.22)
	vidrio_claro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vidrio_claro.roughness = 0.05
	vidrio_claro.metallic = 0.3
	mat.vidrio_claro = vidrio_claro
	mat.carpinteria = _std(Color(0.08, 0.08, 0.075), 0.55, 0.2)
	mat.hierro = _std(Color(0.06, 0.065, 0.06), 0.5, 0.6)
	mat.baranda = _std(Color(0.12, 0.16, 0.13), 0.55, 0.5)
	mat.madera = _std(Color(0.2, 0.12, 0.07), 0.45)
	mat.madera_clara = _std(Color(0.32, 0.21, 0.12), 0.5)
	mat.bronce = _std(Color(0.5, 0.38, 0.18), 0.35, 0.8)
	mat.chapa = _std(Color(0.32, 0.33, 0.33), 0.4, 0.7)
	mat.poste = _std(Color(0.18, 0.14, 0.1), 0.95)
	mat.cable = _std(Color(0.02, 0.02, 0.02), 0.8)
	mat.bolsa = _std(Color(0.03, 0.03, 0.032), 0.42)
	mat.ascensor = _std(Color(0.36, 0.37, 0.35), 0.6, 0.35)
	mat.tierra = _std(Color(0.07, 0.06, 0.05), 1.0)
	mat.tapia = _shader("revoque", {color_pintura = Color(0.52, 0.48, 0.42), rayas = 0.0, suciedad = 1.0})
	mat.papel = _std(Color(0.78, 0.76, 0.7), 0.95)
	var plafon := StandardMaterial3D.new()
	plafon.albedo_color = Color(0.9, 0.85, 0.75)
	plafon.emission_enabled = true
	plafon.emission = Color(1.0, 0.8, 0.55)
	plafon.emission_energy_multiplier = 1.6
	mat.plafon = plafon
	var tubo_frio := StandardMaterial3D.new()
	tubo_frio.albedo_color = Color(0.9, 0.95, 1.0)
	tubo_frio.emission_enabled = true
	tubo_frio.emission = Color(0.85, 0.93, 1.0)
	tubo_frio.emission_energy_multiplier = 2.0
	mat.tubo_frio = tubo_frio
	var piloto := StandardMaterial3D.new()
	piloto.albedo_color = Color(0.2, 0.08, 0.02)
	piloto.emission_enabled = true
	piloto.emission = Color(1.0, 0.42, 0.08)
	piloto.emission_energy_multiplier = 1.2
	mat.piloto = piloto
	# Revoques de las fachadas: colores apagados, distintos por edificio
	mat.revoques = []
	for c in [Color(0.62, 0.56, 0.47), Color(0.55, 0.55, 0.53), Color(0.6, 0.5, 0.4), Color(0.5, 0.47, 0.43),
			Color(0.66, 0.62, 0.55), Color(0.52, 0.44, 0.4)]:
		mat.revoques.append(_shader("revoque", {color_pintura = c}))
	var asfalto := StandardMaterial3D.new()
	asfalto.albedo_texture = load("res://textures/calle.jpg")
	asfalto.albedo_color = Color(0.62, 0.62, 0.62)
	asfalto.roughness = 0.62
	var humedad := NoiseTexture2D.new()
	var ruido := FastNoiseLite.new()
	ruido.frequency = 0.012
	humedad.noise = ruido
	humedad.seamless = true
	asfalto.roughness_texture = humedad
	mat.asfalto = asfalto


# ----------------------------------------------------------
#  Ambiente: noche, niebla baja, luna muy tenue
# ----------------------------------------------------------
func _ambiente() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.035, 0.045)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.3, 0.33, 0.4)
	env.ambient_light_energy = 0.16
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.13, 0.135, 0.15)
	env.fog_density = 0.017
	env.fog_height = 2.2
	env.fog_height_density = 0.12
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	var we := WorldEnvironment.new()
	we.name = "Ambiente"
	we.environment = env
	raiz.add_child(we)
	var luna := DirectionalLight3D.new()
	luna.name = "Luna"
	luna.light_color = Color(0.55, 0.62, 0.8)
	luna.light_energy = 0.12
	luna.rotation_degrees = Vector3(-38, -150, 0)
	raiz.add_child(luna)


# ----------------------------------------------------------
#  El edificio de Mateo (frente sobre z = 0, mira al norte)
# ----------------------------------------------------------
func _edificio_mateo() -> void:
	var g := _grupo("EdificioMateo")
	var e := Node3D.new()
	e.name = "EdificioMateo"
	raiz.add_child(e)

	# --- Planta baja: hall (x -1.1..1.1, z 0.3..9) y caja de escalera (x -1.1..2.5, z 9..13.7)
	g.caja_ab(mat.piso_pb, Vector3(-1.1, 0.0, 0.3), Vector3(1.1, PISO_PB, 9.0))
	g.caja_ab(mat.piso_pb, Vector3(-1.1, 0.0, 9.0), Vector3(2.5, PISO_PB, 13.7))
	# Umbral de la puerta (un escalón desde la vereda)
	g.caja_ab(mat.escalon, Vector3(-0.6, 0.0, -0.05), Vector3(0.6, PISO_PB, 0.3))
	# Paredes del hall. Al pie de la escalera el hall se ensancha (x 1.1..2.5, z 7.8..9):
	# si no, entre el último escalón y la pared no hay lugar para darse vuelta
	g.caja_ab(mat.pared_pb, Vector3(-1.3, PISO_PB, 0.3), Vector3(-1.1, 3.3, 13.9))
	g.caja_ab(mat.pared_pb, Vector3(1.1, PISO_PB, 0.3), Vector3(1.3, 3.3, 7.8))
	g.caja_ab(mat.pared_pb, Vector3(1.1, PISO_PB, 7.6), Vector3(2.7, 3.6, 7.8))
	g.caja_ab(mat.piso_pb, Vector3(1.1, 0.0, 7.8), Vector3(2.5, PISO_PB, 9.0))
	# Techo del hall y losa del 1° piso (el piso del pasillo va encima, aparte)
	g.caja_ab(mat.techo, Vector3(-1.1, 3.3, 0.3), Vector3(1.1, PISO_1P - 0.02, 9.0))
	g.caja_ab(mat.techo, Vector3(1.1, 3.3, 7.8), Vector3(2.7, PISO_1P, 9.0))
	# Caja de escalera: paredes de punta a punta (dos pisos)
	g.caja_ab(mat.pared_escalera, Vector3(2.5, PISO_PB, 9.0), Vector3(2.7, 6.6, 13.9))
	g.caja_ab(mat.pared_escalera, Vector3(-1.3, PISO_PB, 13.7), Vector3(2.7, 6.6, 13.9))
	g.caja_ab(mat.pared_escalera, Vector3(-1.3, 3.3, 9.0), Vector3(-1.1, 6.6, 13.9))
	g.caja_ab(mat.techo, Vector3(-1.3, 6.4, 8.8), Vector3(2.7, 6.6, 13.9))
	# Debajo del primer tramo: el cuarto de medidores (macizo)
	g.caja_ab(mat.pared_escalera, Vector3(-1.1, PISO_PB, 9.9), Vector3(0.1, DESCANSO, 12.2))
	g.caja_ab(mat.madera, Vector3(0.1, PISO_PB, 10.5), Vector3(0.13, 1.55, 11.3), false)    # puertita de medidores
	# Descanso
	g.caja_ab(mat.escalon, Vector3(-1.1, PISO_PB, 12.2), Vector3(2.5, DESCANSO, 13.7))
	# Primer tramo: del 1° piso (z 9.4) baja hasta el descanso (z 12.2), del lado izquierdo
	var escalones := 10
	var alto := (PISO_1P - DESCANSO) / escalones
	var huella := (12.2 - 9.4) / escalones
	# (el último escalón de cada tramo queda a la altura del piso: no se arma, porque una
	# caja de altura cero tiene un borde en el que el jugador se traba)
	for i in escalones - 1:
		var arriba := PISO_1P - (i + 1) * alto
		g.caja_ab(mat.escalon, Vector3(-1.1, DESCANSO, 9.4 + i * huella), Vector3(0.1, arriba, 9.4 + (i + 1) * huella))
	# Segundo tramo: del descanso baja a planta baja, del lado derecho, volviendo hacia z 9.4
	alto = (DESCANSO - PISO_PB) / escalones
	for i in escalones - 1:
		var arriba2 := DESCANSO - (i + 1) * alto
		g.caja_ab(mat.escalon, Vector3(1.3, PISO_PB, 12.2 - (i + 1) * huella), Vector3(2.5, arriba2, 12.2 - i * huella))
	# Piso del 1° piso en el arranque del primer tramo
	g.caja_ab(mat.piso_1p, Vector3(-1.1, 3.3, 9.0), Vector3(0.1, PISO_1P, 9.4))
	# Barandas: borde del 1° piso hacia el hueco y lado interno de los tramos
	_baranda(g, Vector3(0.1, PISO_1P, 9.0), Vector3(1.1, PISO_1P, 9.0), 0.95)
	_baranda(g, Vector3(0.12, PISO_1P, 9.4), Vector3(0.12, DESCANSO, 12.2), 0.9)
	_baranda(g, Vector3(1.28, DESCANSO, 12.2), Vector3(1.28, PISO_PB, 9.4), 0.9)

	# --- 1° piso: pasillo (x -1.1..1.1, z 0.3..9)
	g.caja_ab(mat.piso_1p, Vector3(-1.1, PISO_1P - 0.02, 0.3), Vector3(1.1, PISO_1P, 9.0), false)
	g.caja_ab(mat.pared_1p, Vector3(-1.3, PISO_1P, 0.3), Vector3(-1.1, 6.4, 9.0))
	g.caja_ab(mat.pared_1p, Vector3(1.1, PISO_1P, 0.3), Vector3(1.3, 6.4, 9.0))
	g.caja_ab(mat.pared_1p, Vector3(1.1, PISO_1P, 8.8), Vector3(2.7, 6.4, 9.0))
	g.caja_ab(mat.techo, Vector3(-1.3, 6.2, 0.3), Vector3(1.3, 6.4, 9.0))

	# Puertas de los departamentos (1°A es la de Mateo)
	_puerta_depto(e, g, Vector3(-1.1, PISO_1P, 2.4), 1.0, "1° A")
	_puerta_depto(e, g, Vector3(-1.1, PISO_1P, 6.3), 1.0, "1° B")
	_puerta_depto(e, g, Vector3(1.1, PISO_1P, 3.2), -1.0, "1° C")
	_ascensor(e, g, Vector3(1.1, PISO_1P, 6.6), true)
	_ascensor(e, g, Vector3(1.1, PISO_PB, 6.6), false)
	# Planta baja: buzones y un felpudo gastado
	for fila in 3:
		for col in 5:
			var z0 := 2.2 + col * 0.3
			var y0 := 1.15 + fila * 0.26
			g.caja_ab(mat.bronce, Vector3(-1.1, y0, z0), Vector3(-1.07, y0 + 0.22, z0 + 0.26), false)
			g.caja_ab(mat.hierro, Vector3(-1.07, y0 + 0.16, z0 + 0.06), Vector3(-1.06, y0 + 0.17, z0 + 0.2), false)
	g.caja_ab(mat.carpinteria, Vector3(-1.1, 1.08, 2.12), Vector3(-1.08, 1.98, 3.78), false)
	g.caja_ab(mat.madera_clara, Vector3(-0.45, PISO_PB, 1.0), Vector3(0.45, PISO_PB + 0.012, 1.6), false)

	# Pulsadores de la luz (luz de pasillo con temporizador)
	_pulsador(e, Vector3(-1.1, PISO_1P + 1.2, 2.95), Vector3.RIGHT)
	_pulsador(e, Vector3(1.1, PISO_1P + 1.2, 8.2), Vector3.LEFT)
	_pulsador(e, Vector3(-1.1, PISO_PB + 1.2, 1.4), Vector3.RIGHT)
	_pulsador(e, Vector3(1.1, PISO_PB + 1.2, 8.3), Vector3.LEFT)

	# Luces (las prende y apaga calle.gd); los plafones van en su propia malla
	var plafones := _grupo("Plafones")
	_plafon(e, plafones, "LuzPasillo", Vector3(0.0, 6.2, 4.6), 0.95, 7.0, true)
	_plafon(e, plafones, "LuzEscalera", Vector3(0.7, 6.4, 11.6), 1.1, 9.0, true)
	_plafon(e, plafones, "LuzHall", Vector3(0.0, 3.3, 5.0), 0.95, 7.0, true)
	_plafon(e, plafones, "LuzEntrada", Vector3(0.0, 3.3, 1.3), 0.6, 5.0, false)
	plafones.construir(e, false)

	# --- Bloques macizos alrededor (los departamentos), no se ven desde adentro
	var rev: Material = mat.revoques[0]
	g.caja_ab(rev, Vector3(-6.0, 0.0, 0.3), Vector3(-1.3, 18.0, 14.0))
	g.caja_ab(rev, Vector3(1.3, 0.0, 0.3), Vector3(6.0, 3.6, 7.6))
	g.caja_ab(rev, Vector3(2.7, 0.0, 7.6), Vector3(6.0, 3.6, 8.8))
	g.caja_ab(rev, Vector3(1.3, 3.6, 0.3), Vector3(6.0, 6.6, 8.8))
	g.caja_ab(rev, Vector3(2.7, 0.0, 8.8), Vector3(6.0, 6.6, 14.0))
	g.caja_ab(rev, Vector3(-1.3, 6.6, 0.3), Vector3(6.0, 18.0, 14.0))
	g.caja_ab(rev, Vector3(-1.3, 0.0, 13.9), Vector3(2.7, 6.6, 14.0))

	# --- Fachada (frente en z = 0): planta baja con la entrada en el medio.
	# Va en su propio objeto: la iluminan los faroles; el interior, las luces de adentro
	# (el renderer ilumina cada objeto con 8 luces como mucho).
	var fachada := _grupo("Fachada")
	_fachada(fachada, Vector3(6.0, 0.0, 0.0), Vector3.LEFT, Vector3.FORWARD, 12.0, 5, rev, {
		entrada = 6.0, persianas = true, balcones = true, ventana_pasillo = 6.0, sin_cuerpo = true, columnas = 3})
	# Colisión de la fachada, dejando libre la puerta (x -0.6..0.6, hasta 2.6 m)
	for caja in [[Vector3(-6.0, 0.0, -0.05), Vector3(-0.6, 3.4, 0.3)], [Vector3(0.6, 0.0, -0.05), Vector3(6.0, 3.4, 0.3)],
			[Vector3(-0.6, 2.6, -0.05), Vector3(0.6, 3.4, 0.3)], [Vector3(-6.0, 3.4, -0.05), Vector3(6.0, 18.0, 0.3)]]:
		fachada.formas.append([Transform3D(Basis.IDENTITY, (caja[0] + caja[1]) * 0.5), caja[1] - caja[0]])
	fachada.construir(e)
	# Puerta de la calle: hierro y vidrio, gira sobre la bisagra (x -0.6)
	_puerta_calle(e)
	g.construir(e)


func _baranda(g: Grupo, desde: Vector3, hasta: Vector3, alto: float) -> void:
	var largo := desde.distance_to(hasta)
	var n := maxi(int(largo / 0.13), 1)
	for i in n + 1:
		var p := desde.lerp(hasta, float(i) / n)
		g.tubo(mat.hierro, p, p + Vector3.UP * alto, 0.008)
	g.tubo(mat.madera, desde + Vector3.UP * alto, hasta + Vector3.UP * alto, 0.025)
	# Colisión: tramos verticales que siguen la pendiente, sin pasarse de las puntas.
	# (Una sola caja inclinada asomaba en las puntas y el jugador quedaba metido adentro.)
	var dir := hasta - desde
	var horizontal := Vector3(dir.x, 0, dir.z)
	var giro := Basis(Vector3.UP, atan2(horizontal.x, horizontal.z)) if horizontal.length() > 0.01 else Basis.IDENTITY
	var tramos := maxi(int(ceil(horizontal.length() / 0.5)), 1)
	for i in tramos:
		var a := desde.lerp(hasta, float(i) / tramos)
		var b := desde.lerp(hasta, float(i + 1) / tramos)
		var abajo := minf(a.y, b.y) - 0.1
		var arriba := maxf(a.y, b.y) + alto
		var centro := Vector3((a.x + b.x) * 0.5, (abajo + arriba) * 0.5, (a.z + b.z) * 0.5)
		g.formas.append([Transform3D(giro, centro), Vector3(0.06, arriba - abajo, Vector2(b.x - a.x, b.z - a.z).length())])


# Puerta de departamento sobre una pared (lado: +1 si la pared está a la izquierda, x negativa)
func _puerta_depto(padre: Node3D, g: Grupo, base: Vector3, lado: float, numero: String) -> void:
	var x := base.x + 0.02 * lado
	g.caja_ab(mat.carpinteria, Vector3(base.x, base.y, base.z - 0.55), Vector3(x + 0.02 * lado, base.y + 2.15, base.z + 0.55), false)
	g.caja_ab(mat.madera, Vector3(x, base.y, base.z - 0.46), Vector3(x + 0.03 * lado, base.y + 2.05, base.z + 0.46), false)
	g.caja_ab(mat.madera_clara, Vector3(x + 0.03 * lado, base.y + 0.3, base.z - 0.32), Vector3(x + 0.035 * lado, base.y + 1.75, base.z + 0.32), false)
	g.caja_ab(mat.bronce, Vector3(x + 0.03 * lado, base.y + 0.98, base.z + 0.3 * lado), Vector3(x + 0.09 * lado, base.y + 1.01, base.z + 0.4 * lado), false)
	g.caja_ab(mat.bronce, Vector3(x + 0.03 * lado, base.y + 1.6, base.z - 0.08), Vector3(x + 0.04 * lado, base.y + 1.72, base.z + 0.08), false)
	var l := Label3D.new()
	l.name = "Numero " + numero
	l.text = numero
	l.font_size = 48
	l.pixel_size = 0.0016
	l.modulate = Color(0.12, 0.09, 0.05)
	l.outline_size = 0
	l.shaded = true
	l.position = Vector3(x + 0.045 * lado, base.y + 1.66, base.z)
	l.rotation.y = PI * 0.5 * lado
	padre.add_child(l)


func _ascensor(padre: Node3D, g: Grupo, base: Vector3, cartel: bool) -> void:
	var x := base.x - 0.02
	g.caja_ab(mat.ascensor, Vector3(x, base.y, base.z - 0.6), Vector3(base.x, base.y + 2.2, base.z + 0.6), false)
	g.caja_ab(mat.carpinteria, Vector3(x - 0.01, base.y, base.z - 0.02), Vector3(x, base.y + 2.1, base.z + 0.02), false)
	g.caja_ab(mat.vidrio, Vector3(x - 0.015, base.y + 1.3, base.z - 0.4), Vector3(x - 0.005, base.y + 1.75, base.z - 0.2), false)
	if cartel:
		g.caja_ab(mat.papel, Vector3(x - 0.02, base.y + 1.25, base.z + 0.08), Vector3(x - 0.015, base.y + 1.55, base.z + 0.38), false)
		var l := Label3D.new()
		l.name = "FueraDeServicio"
		l.text = "FUERA DE\nSERVICIO"
		l.font_size = 40
		l.pixel_size = 0.0014
		l.modulate = Color(0.05, 0.05, 0.05)
		l.outline_size = 0
		l.shaded = true
		l.position = Vector3(x - 0.025, base.y + 1.4, base.z + 0.23)
		l.rotation = Vector3(0, -PI * 0.5, deg_to_rad(-3))
		padre.add_child(l)


func _pulsador(padre: Node3D, pos: Vector3, mira: Vector3) -> void:
	var cuerpo := StaticBody3D.new()
	cuerpo.name = "Pulsador"
	cuerpo.collision_layer = 4
	cuerpo.collision_mask = 0
	cuerpo.set_script(load("res://scripts/props/interactuable.gd"))
	cuerpo.set("texto", "Presiona E para prender la luz")
	cuerpo.set("metodo", "prender_luces")
	cuerpo.position = pos
	padre.add_child(cuerpo)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.18, 0.22, 0.18)
	cs.shape = bs
	cuerpo.add_child(cs)
	var caja := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.02, 0.1, 0.07) if absf(mira.x) > 0.5 else Vector3(0.07, 0.1, 0.02)
	caja.mesh = bm
	caja.material_override = mat.papel
	cuerpo.add_child(caja)
	var luz := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(0.012, 0.018, 0.018)
	luz.mesh = lm
	luz.material_override = mat.piloto
	luz.position = mira * 0.012
	cuerpo.add_child(luz)


# Plafón de techo: una luz hacia abajo (la que da sombra, en una sola pasada)
# y un relleno tenue sin sombra para el techo y las paredes. Una luz omni con
# sombra costaba seis pasadas: dentro del edificio el juego bajaba a 5 FPS.
func _plafon(padre: Node3D, g: Grupo, nombre: String, pos: Vector3, energia: float, rango: float, sombra: bool) -> void:
	g.bulto(mat.plafon, pos + Vector3.DOWN * 0.05, Vector3(0.28, 0.12, 0.28))
	var luz := SpotLight3D.new()
	luz.name = nombre
	luz.add_to_group("luz_edificio", true)
	luz.light_color = Color(1.0, 0.78, 0.55)
	luz.light_energy = energia * 1.6
	luz.spot_range = rango
	luz.spot_angle = 84.0              # casi media esfera: sin un borde marcado en las paredes
	luz.spot_angle_attenuation = 0.6
	luz.spot_attenuation = 1.1
	luz.shadow_enabled = sombra
	luz.shadow_bias = 0.08            # sin rayas de sombra en las paredes rasantes
	luz.shadow_normal_bias = 1.8
	luz.set_meta("sombra", sombra)
	luz.position = pos + Vector3.DOWN * 0.18
	luz.rotation_degrees = Vector3(-90, 0, 0)
	padre.add_child(luz)
	var relleno := OmniLight3D.new()
	relleno.name = nombre + "Relleno"
	relleno.add_to_group("luz_edificio", true)
	relleno.light_color = Color(1.0, 0.78, 0.55)
	relleno.light_energy = energia * 0.35
	relleno.omni_range = rango * 0.8
	relleno.omni_attenuation = 1.4
	relleno.shadow_enabled = false
	relleno.position = pos + Vector3.DOWN * 0.3
	padre.add_child(relleno)


func _puerta_calle(padre: Node3D) -> void:
	var bisagra := Node3D.new()
	bisagra.name = "PuertaCalle"
	bisagra.position = Vector3(-0.6, PISO_PB, 0.15)
	padre.add_child(bisagra)
	var g := _grupo("Hoja")
	# Marco de hierro, vidrio y reja con barrotes
	g.caja_ab(mat.hierro, Vector3(0.0, 0.0, -0.03), Vector3(1.2, 0.12, 0.03))
	g.caja_ab(mat.hierro, Vector3(0.0, 2.2, -0.03), Vector3(1.2, 2.3, 0.03))
	g.caja_ab(mat.hierro, Vector3(0.0, 0.0, -0.03), Vector3(0.08, 2.3, 0.03))
	g.caja_ab(mat.hierro, Vector3(1.12, 0.0, -0.03), Vector3(1.2, 2.3, 0.03))
	g.caja_ab(mat.hierro, Vector3(0.0, 0.95, -0.03), Vector3(1.2, 1.02, 0.03), false)
	for i in 6:
		var x := 0.2 + i * 0.16
		g.tubo(mat.hierro, Vector3(x, 1.02, -0.035), Vector3(x, 2.2, -0.035), 0.008)
	g.caja_ab(mat.vidrio_claro, Vector3(0.08, 0.12, -0.005), Vector3(1.12, 2.2, 0.005), false)
	g.caja_ab(mat.bronce, Vector3(1.0, 1.05, -0.08), Vector3(1.05, 1.08, 0.08), false)
	g.formas.append([Transform3D(Basis.IDENTITY, Vector3(0.6, 1.15, 0.0)), Vector3(1.2, 2.3, 0.08)])
	var hoja := g.construir(bisagra)
	hoja.name = "Hoja"
	# La hoja se puede abrir con E (si el jugador llega antes que Lucas)
	var cuerpo := hoja.get_node("Colision") as StaticBody3D
	cuerpo.collision_layer = 5
	cuerpo.set_script(load("res://scripts/props/interactuable.gd"))
	cuerpo.set("texto", "Presiona E para abrir la puerta")
	cuerpo.set("metodo", "abrir_puerta_calle")


# ----------------------------------------------------------
#  Fachada genérica
#  `desde`: esquina de abajo a la izquierda (mirando la fachada desde la
#  calle), `eje`: hacia la derecha, `frente`: hacia la calle.
#  Opciones: persianas (locales cerrados en PB), balcones, entrada (u del
#  centro de una puerta de edificio), sin_cuerpo, color_ventanas.
# ----------------------------------------------------------
# Contexto de la fachada que se está armando (lo usa _cf)
var _f_g: Grupo
var _f_desde := Vector3.ZERO
var _f_eje := Vector3.RIGHT
var _f_z := Vector3.BACK
var _f_signo := 1.0
var _f_base := Basis.IDENTITY


# Caja en coordenadas de la fachada: u (a lo largo), v (alto), w (hacia la calle).
# Sin colisión: cada edificio tiene una sola caja de colisión.
func _cf(m: Material, u0: float, u1: float, v0: float, v1: float, w0: float, w1: float) -> void:
	var c := _f_desde + _f_eje * ((u0 + u1) * 0.5) + Vector3.UP * ((v0 + v1) * 0.5) + _f_z * (_f_signo * (w0 + w1) * 0.5)
	_f_g.agregar(m, c, Vector3(absf(u1 - u0), absf(v1 - v0), absf(w1 - w0)), _f_base, false)


func _fachada(g: Grupo, desde: Vector3, eje: Vector3, frente: Vector3, ancho: float, pisos: int, rev: Material, op := {}) -> void:
	_f_g = g
	_f_desde = desde
	_f_eje = eje
	_f_z = eje.cross(Vector3.UP)
	_f_signo = signf(frente.dot(_f_z))
	_f_base = Basis(eje, Vector3.UP, _f_z)
	var alto_pb := 3.4
	var alto_piso := 2.9
	var tope := alto_pb + pisos * alto_piso
	if not op.get("sin_cuerpo", false):
		_cf(rev, 0.0, ancho, 0.0, tope, -14.0, -0.3)
		# Una sola colisión para todo el edificio, hasta la línea de la fachada
		var c := desde + eje * (ancho * 0.5) + Vector3.UP * (tope * 0.5) + _f_z * (_f_signo * -7.0)
		g.formas.append([Transform3D(_f_base, c), Vector3(ancho, tope, 14.0)])
	# --- Planta baja
	var entrada: float = op.get("entrada", -1.0)
	var vanos := maxi(int(ancho / 3.4), 1)
	var paso_pb := ancho / vanos
	for i in vanos:
		var u0 := i * paso_pb
		var u1 := u0 + paso_pb
		_cf(rev, u0, u0 + 0.35, 0.0, alto_pb, -0.3, 0.05)                    # pilar
		_cf(rev, u0 + 0.35, u1, alto_pb - 0.55, alto_pb, -0.3, 0.05)         # dintel
		if entrada >= u0 and entrada < u1:
			# Vano de la puerta del edificio: paredes a los costados y vidrio arriba
			_cf(rev, u0 + 0.35, entrada - 0.66, 0.0, alto_pb - 0.55, -0.3, 0.0)
			_cf(rev, entrada + 0.66, u1, 0.0, alto_pb - 0.55, -0.3, 0.0)
			_cf(mat.vidrio_claro, entrada - 0.6, entrada + 0.6, PISO_PB + 2.34, alto_pb - 0.55, -0.2, -0.18)
			_cf(mat.hierro, entrada - 0.6, entrada + 0.6, PISO_PB + 2.3, PISO_PB + 2.36, -0.24, -0.14)
			_cf(mat.hierro, entrada - 0.66, entrada - 0.6, 0.0, alto_pb - 0.55, -0.3, -0.04)
			_cf(mat.hierro, entrada + 0.6, entrada + 0.66, 0.0, alto_pb - 0.55, -0.3, -0.04)
		elif op.get("persianas", true):
			# Local cerrado: persiana metálica baja y el cajón arriba
			var m: Material = mat.persiana if _azar.randf() < 0.6 else mat.persiana_verde
			_cf(m, u0 + 0.35, u1, 0.0, alto_pb - 0.85, -0.2, -0.12)
			_cf(mat.chapa, u0 + 0.35, u1, alto_pb - 0.85, alto_pb - 0.55, -0.16, 0.0)
		else:
			_cf(rev, u0 + 0.35, u1, 0.0, alto_pb - 0.55, -0.3, 0.0)
	_cf(rev, ancho - 0.35, ancho, 0.0, alto_pb, -0.3, 0.05)
	_cf(rev, 0.0, ancho, alto_pb - 0.1, alto_pb + 0.05, -0.3, 0.15)          # cornisa de planta baja

	# --- Pisos
	var columnas := maxi(int(op.get("columnas", int(ancho / 3.0))), 1)
	var paso := ancho / columnas
	var ventana_pasillo: float = op.get("ventana_pasillo", -1.0)
	for p in pisos:
		var v0 := alto_pb + p * alto_piso
		var balcon_piso: bool = op.get("balcones", false) and p >= 1
		for c in columnas:
			var u0 := c * paso
			var u1 := u0 + paso
			var cu := (u0 + u1) * 0.5
			var es_pasillo := p == 0 and ventana_pasillo >= u0 and ventana_pasillo < u1
			var balcon := balcon_piso and not es_pasillo and _azar.randf() < 0.6
			var media := 0.6 if not balcon else 0.7
			var antepecho := 0.9 if not balcon else 0.05
			var dintel := 2.3
			# Paredes alrededor de la ventana
			_cf(rev, u0, u1, v0, v0 + antepecho, -0.3, 0.0)
			_cf(rev, u0, u1, v0 + dintel, v0 + alto_piso, -0.3, 0.0)
			_cf(rev, u0, cu - media, v0 + antepecho, v0 + dintel, -0.3, 0.0)
			_cf(rev, cu + media, u1, v0 + antepecho, v0 + dintel, -0.3, 0.0)
			# Ventana hundida, con marco (algunas con luz: alguien despierto)
			var vidrio: Material = mat.vidrio
			if es_pasillo:
				vidrio = mat.vidrio_claro
			else:
				var r := _azar.randf()
				if r < 0.15:
					vidrio = mat.ventana_luz
				elif r < 0.19:
					vidrio = mat.ventana_fria
			_cf(vidrio, cu - media, cu + media, v0 + antepecho, v0 + dintel, -0.2, -0.18)
			_cf(mat.carpinteria, cu - media, cu + media, v0 + antepecho, v0 + antepecho + 0.05, -0.2, -0.12)
			_cf(mat.carpinteria, cu - media, cu + media, v0 + dintel - 0.05, v0 + dintel, -0.2, -0.12)
			_cf(mat.carpinteria, cu - 0.02, cu + 0.02, v0 + antepecho, v0 + dintel, -0.19, -0.14)
			# Persiana de enrollar a medio bajar en algunas
			if not es_pasillo and _azar.randf() < 0.35:
				var baja := _azar.randf_range(0.25, 0.85)
				_cf(mat.persiana, cu - media, cu + media, v0 + dintel - (dintel - antepecho) * baja, v0 + dintel, -0.17, -0.15)
			if not balcon:
				_cf(rev, cu - media - 0.08, cu + media + 0.08, v0 + antepecho - 0.06, v0 + antepecho, -0.3, 0.08)   # alféizar
			else:
				_cf(rev, cu - media - 0.35, cu + media + 0.35, v0 - 0.08, v0 + 0.06, 0.0, 0.85)                     # losa del balcón
				var izq := desde + eje * (cu - media - 0.3) + _f_z * (_f_signo * 0.82) + Vector3.UP * v0
				var der := desde + eje * (cu + media + 0.3) + _f_z * (_f_signo * 0.82) + Vector3.UP * v0
				_baranda_balcon(g, izq, der, eje, _f_z * _f_signo)
		_cf(rev, 0.0, ancho, v0 - 0.04, v0 + 0.04, -0.3, 0.06)              # moldura entre pisos
	_cf(rev, 0.0, ancho, tope - 0.35, tope, -0.3, 0.35)                    # cornisa de arriba


func _baranda_balcon(g: Grupo, izq: Vector3, der: Vector3, eje: Vector3, afuera: Vector3) -> void:
	var largo := izq.distance_to(der)
	var n := int(largo / 0.12)
	for i in n + 1:
		var p := izq.lerp(der, float(i) / n)
		g.tubo(mat.hierro, p, p + Vector3.UP * 0.95, 0.007)
	g.tubo(mat.hierro, izq + Vector3.UP * 0.95, der + Vector3.UP * 0.95, 0.018)
	for extremo in [izq, der]:
		var adentro: Vector3 = extremo - afuera * 0.8
		g.tubo(mat.hierro, extremo + Vector3.UP * 0.95, adentro + Vector3.UP * 0.95, 0.015)


# ----------------------------------------------------------
#  Las cuadras
# ----------------------------------------------------------
func _cuadras() -> void:
	var n := 0
	# Lado sur de la cuadra de Mateo (frentes en z = 0, miran al norte)
	var tramos_sur := [[-44.0, 13.0, 4], [-31.0, 11.0, 6], [-20.0, 14.0, 3], [-6.0 - 0.0, 0.0, 0],
		[6.0, 10.0, 7], [16.0, 13.0, 4], [29.0, 9.0, 2], [38.0, 12.0, 5], [50.0, 11.0, 3], [61.0, 15.0, 6]]
	for t in tramos_sur:
		if t[1] <= 0.0:
			continue
		var g := _grupo("Fachada%d" % n)
		var u0: float = t[0]
		var w: float = t[1]
		_fachada(g, Vector3(u0 + w, 0.0, 0.0), Vector3.LEFT, Vector3.FORWARD, w, t[2], mat.revoques[n % 6],
			{persianas = true, balcones = _azar.randf() < 0.5})
		g.construir(raiz)
		n += 1
	# Lado norte (frentes en z = -14.4, miran al sur)
	var x := -44.0
	var i := 0
	while x < 76.0:
		var w := minf(_azar.randf_range(9.0, 15.0), 76.0 - x)
		if i == 3 or i == 7:
			_edificio_glb(Vector3(x + w * 0.5, 0.0, -14.4), 0.0)
			x += 15.0
			i += 1
			continue
		var g := _grupo("Fachada%d" % n)
		_fachada(g, Vector3(x, 0.0, -14.4), Vector3.RIGHT, Vector3.BACK, w, _azar.randi_range(2, 7), mat.revoques[n % 6],
			{persianas = true, balcones = _azar.randf() < 0.5})
		g.construir(raiz)
		x += w
		n += 1
		i += 1
	# Esquina sur-oeste de la T: la esquina de la cuadra de Mateo, sobre la calle B (frentes en x = 76, miran al este)
	var tramos_b := [[0.0, 18.0, 6], [26.0, 12.0, 4], [38.0, 11.0, 5], [49.0, 12.0, 3]]
	for t in tramos_b:
		var g := _grupo("Fachada%d" % n)
		var z0: float = t[0]
		var w: float = t[1]
		_fachada(g, Vector3(76.0, 0.0, z0), Vector3.BACK, Vector3.RIGHT, w, t[2], mat.revoques[n % 6],
			{persianas = true, balcones = _azar.randf() < 0.5})
		g.construir(raiz)
		n += 1
	# Lado norte de la T sobre la calle B (frentes en x = 76, z < -14.4)
	for t in [[-44.0, 14.0, 5], [-30.0, 15.6, 4]]:
		var g := _grupo("Fachada%d" % n)
		_fachada(g, Vector3(76.0, 0.0, t[0]), Vector3.BACK, Vector3.RIGHT, t[1], t[2], mat.revoques[n % 6], {persianas = true})
		g.construir(raiz)
		n += 1
	# Frente de la T: el lado este de la calle B (frentes en x = 91.2, miran al oeste)
	var z := 62.0
	i = 0
	while z > -44.0:
		var w := minf(_azar.randf_range(10.0, 15.0), z + 44.0)
		var g := _grupo("Fachada%d" % n)
		_fachada(g, Vector3(91.2, 0.0, z), Vector3.FORWARD, Vector3.LEFT, w, _azar.randi_range(2, 7), mat.revoques[n % 6],
			{persianas = true, balcones = _azar.randf() < 0.6})
		g.construir(raiz)
		z -= w
		n += 1
		i += 1
	# Del otro lado: la calle A sigue hacia el oeste y se pierde en la niebla (edificios de fondo)
	var fondo := _grupo("FondoOeste")
	_fachada(fondo, Vector3(-44.0, 0.0, -14.4), Vector3.BACK, Vector3.RIGHT, 14.4, 4, mat.revoques[3], {persianas = true})
	fondo.construir(raiz)


# Los edificios de ladrillo del patio (edificios.glb tiene dos; se usa el de la derecha)
func _edificio_glb(centro_frente: Vector3, giro_y: float) -> void:
	var escena: PackedScene = load(MODELOS + "accesorios/edificios.glb")
	var e: Node3D = escena.instantiate()
	e.name = "EdificioLadrillo%d" % raiz.get_child_count()
	e.add_to_group("edificio_ladrillo", true)    # calle.gd oculta el edificio izquierdo del modelo
	var s := 0.19
	e.scale = Vector3.ONE * s
	e.rotation.y = giro_y
	# En el modelo el edificio derecho va de x -1.6 a 75.6 y el frente está en z ≈ 4.2; el piso en y -6.8
	e.position = centro_frente + Basis(Vector3.UP, giro_y) * Vector3(-37.0 * s, 6.81 * s, -4.2 * s)
	raiz.add_child(e)
	var g := _grupo(e.name + "Colision")
	g.formas.append([Transform3D(Basis(Vector3.UP, giro_y), centro_frente + Basis(Vector3.UP, giro_y) * Vector3(0, 9.0, -9.0)),
		Vector3(15.0, 18.0, 18.0)])
	g.construir(raiz)


# ----------------------------------------------------------
#  Calles y veredas
# ----------------------------------------------------------
func _calles() -> void:
	var g := _grupo("Veredas")
	# Calle A (este-oeste): asfalto z -11.2..-3.2, de x -46 a 80
	_asfalto("CalleA", Vector3(17.0, 0.0, -7.2), Vector2(126.0, 8.0), 0.0)
	# Calle B (norte-sur): asfalto x 80..88, de z -46 a 62
	_asfalto("CalleB", Vector3(84.0, 0.0, 8.0), Vector2(108.0, 8.0), PI * 0.5)
	# Base de las calles (colisión)
	g.formas.append([Transform3D(Basis.IDENTITY, Vector3(17.0, -0.15, -7.2)), Vector3(126.0, 0.3, 8.0)])
	g.formas.append([Transform3D(Basis.IDENTITY, Vector3(84.0, -0.15, 8.0)), Vector3(8.0, 0.3, 108.0)])
	# Veredas (0,15 m), en tramos de ~20 m: cada tramo es un objeto aparte, así
	# cada uno recibe la luz de los faroles que tiene cerca (máximo 8 por objeto)
	_vereda(Vector3(-46.0, -0.3, -3.2), Vector3(76.0, VEREDA, 0.0))           # cuadra de Mateo
	_vereda(Vector3(-46.0, -0.3, -14.4), Vector3(76.0, VEREDA, -11.2))        # enfrente
	_vereda(Vector3(76.0, -0.3, -46.0), Vector3(80.0, VEREDA, -11.2))         # B oeste, al norte
	_vereda(Vector3(76.0, -0.3, -3.2), Vector3(80.0, VEREDA, 25.5))           # B oeste, al sur (hasta el subte)
	_vereda(Vector3(76.0, -0.3, 25.5), Vector3(77.8, VEREDA, 31.4))           # al costado de la boca del subte
	_vereda(Vector3(79.7, -0.3, 25.5), Vector3(80.0, VEREDA, 31.4))
	_vereda(Vector3(76.0, -0.3, 31.4), Vector3(80.0, VEREDA, 62.0))
	_vereda(Vector3(88.0, -0.3, -46.0), Vector3(91.2, VEREDA, 62.0))         # B este
	_vereda(Vector3(62.0, -0.3, 62.0), Vector3(106.0, VEREDA, 65.0))         # frente de la escuela
	# Cordón: un borde de piedra más clara
	for borde in [[Vector3(-46, 0, -3.25), Vector3(76, VEREDA + 0.005, -3.2)], [Vector3(-46, 0, -11.2), Vector3(76, VEREDA + 0.005, -11.15)],
			[Vector3(79.95, 0, -46), Vector3(80, VEREDA + 0.005, -11.2)], [Vector3(79.95, 0, -3.2), Vector3(80, VEREDA + 0.005, 25.5)],
			[Vector3(79.95, 0, 31.4), Vector3(80, VEREDA + 0.005, 62)], [Vector3(88, 0, -46), Vector3(88.05, VEREDA + 0.005, 62)],
			[Vector3(76, 0, -3.25), Vector3(80, VEREDA + 0.005, -3.2)], [Vector3(76, 0, -11.2), Vector3(80, VEREDA + 0.005, -11.15)]]:
		g.caja_ab(mat.cordon, borde[0], borde[1], false)
	# Límites invisibles: la calle sigue en la niebla, pero no se puede ir más allá
	for limite in [[Vector3(-38.0, 0, -14.4), Vector3(-37.5, 6, 0.0)], [Vector3(76.0, 0, -36.0), Vector3(91.2, 6, -35.5)],
			[Vector3(62.0, 0, 65.0), Vector3(106.0, 6, 65.5)], [Vector3(69.5, 0, 58.0), Vector3(70.0, 6, 65.0)],
			[Vector3(100.0, 0, 58.0), Vector3(100.5, 6, 65.0)]]:
		g.formas.append([Transform3D(Basis.IDENTITY, (limite[0] + limite[1]) * 0.5), (limite[1] - limite[0]).abs()])
	g.construir(raiz)


var _veredas := 0

func _vereda(a: Vector3, b: Vector3) -> void:
	var lo := a.min(b)
	var hi := a.max(b)
	var largo_x := hi.x - lo.x
	var largo_z := hi.z - lo.z
	var en_x := largo_x >= largo_z
	var largo := largo_x if en_x else largo_z
	var pedazos := maxi(int(ceil(largo / 20.0)), 1)
	for i in pedazos:
		var g := _grupo("Vereda%d" % _veredas)
		_veredas += 1
		var p0 := lo
		var p1 := hi
		if en_x:
			p0.x = lo.x + largo * i / pedazos
			p1.x = lo.x + largo * (i + 1) / pedazos
		else:
			p0.z = lo.z + largo * i / pedazos
			p1.z = lo.z + largo * (i + 1) / pedazos
		g.caja_ab(mat.vereda, p0, p1)
		g.construir(raiz)


func _asfalto(nombre: String, centro: Vector3, tam: Vector2, giro: float) -> void:
	# En pedazos de ~25 m: el renderer ilumina cada objeto con 8 luces como mucho
	var pedazos := maxi(int(tam.x / 25.0), 1)
	var largo := tam.x / pedazos
	var dir := Vector3(cos(giro), 0.0, -sin(giro))
	for i in pedazos:
		var pm := PlaneMesh.new()
		pm.size = Vector2(largo, tam.y)
		var m: StandardMaterial3D = mat.asfalto.duplicate()
		m.uv1_scale = Vector3(largo / 13.0, 1.0, 1.0)
		m.uv1_offset = Vector3(i * largo / 13.0, 0.0, 0.0)
		pm.material = m
		var mi := MeshInstance3D.new()
		mi.name = "%s%d" % [nombre, i]
		mi.mesh = pm
		mi.rotation.y = giro
		mi.position = centro + dir * ((i + 0.5) * largo - tam.x * 0.5)
		raiz.add_child(mi)


# ----------------------------------------------------------
#  Faroles de sodio (los mismos que el patio)
# ----------------------------------------------------------
func _faroles() -> void:
	var nodo := Node3D.new()
	nodo.name = "Faroles"
	raiz.add_child(nodo)
	# [posición del pie, dirección del brazo (hacia la calle), sombra]
	var lista := [
		[Vector3(5.0, VEREDA, -2.95), Vector3.FORWARD, true],
		[Vector3(27.0, VEREDA, -2.95), Vector3.FORWARD, true],
		[Vector3(49.0, VEREDA, -2.95), Vector3.FORWARD, true],
		[Vector3(71.0, VEREDA, -2.95), Vector3.FORWARD, true],
		[Vector3(-16.0, VEREDA, -2.95), Vector3.FORWARD, false],
		[Vector3(-6.0, VEREDA, -11.45), Vector3.BACK, false],
		[Vector3(16.0, VEREDA, -11.45), Vector3.BACK, false],
		[Vector3(38.0, VEREDA, -11.45), Vector3.BACK, false],
		[Vector3(60.0, VEREDA, -11.45), Vector3.BACK, false],
		[Vector3(79.75, VEREDA, 12.0), Vector3.RIGHT, true],
		[Vector3(79.75, VEREDA, 23.5), Vector3.RIGHT, true],
		[Vector3(79.75, VEREDA, 42.0), Vector3.RIGHT, false],
		[Vector3(88.25, VEREDA, -24.0), Vector3.LEFT, false],
		[Vector3(88.25, VEREDA, -2.0), Vector3.LEFT, false],
		[Vector3(88.25, VEREDA, 30.0), Vector3.LEFT, false],
		[Vector3(88.25, VEREDA, 54.0), Vector3.LEFT, false],
		[Vector3(74.0, VEREDA, 62.5), Vector3.BACK, false],
		[Vector3(95.0, VEREDA, 62.5), Vector3.BACK, false],
	]
	var escena: PackedScene = load(MODELOS + "accesorios/lampara/buena lampara/street_lampp.glb")
	var s := 0.56
	var k := 0
	for f in lista:
		var pie: Vector3 = f[0]
		var brazo: Vector3 = f[1]
		var giro := atan2(-brazo.z, brazo.x)     # el brazo del modelo apunta a +X
		var farol: Node3D = escena.instantiate()
		farol.name = "Farol%d" % k
		farol.scale = Vector3.ONE * s
		farol.rotation.y = giro
		# En el modelo el pie está en (-1.55, -7.67, 0.46) y la lámpara en (2.1, 6.14, 0.46)
		farol.position = pie - Basis(Vector3.UP, giro) * (Vector3(-1.55, -7.67, 0.46) * s)
		nodo.add_child(farol)
		var cabeza := pie + Basis(Vector3.UP, giro) * (Vector3(3.65, 13.75, 0.0) * s)
		var luz := SpotLight3D.new()
		luz.name = "Luz%d" % k
		luz.add_to_group("luz_calle", true)       # calle.gd prende la sombra solo de las más cercanas
		luz.light_color = Color(1.0, 0.64, 0.25)
		luz.light_energy = 26.0
		luz.spot_range = 13.0
		luz.spot_angle = 52.0
		luz.spot_attenuation = 0.9
		luz.shadow_enabled = false
		luz.shadow_normal_bias = 2.0
		luz.position = cabeza + Vector3.DOWN * 0.45     # debajo de la lámpara: que no se tape a sí misma
		luz.rotation_degrees = Vector3(-90, 0, 0)
		nodo.add_child(luz)
		k += 1


# Postes de madera con cables de luz cruzando (como en el patio)
func _postes_y_cables() -> void:
	var g := _grupo("Cables")
	var postes_a := [Vector3(-10, VEREDA, -12.0), Vector3(12, VEREDA, -12.0), Vector3(34, VEREDA, -12.0), Vector3(56, VEREDA, -12.0), Vector3(78.4, VEREDA, -12.0)]
	var postes_b := [Vector3(88.8, VEREDA, -20.0), Vector3(88.8, VEREDA, 6.0), Vector3(88.8, VEREDA, 32.0), Vector3(88.8, VEREDA, 58.0)]
	for lista in [postes_a, postes_b]:
		for p: Vector3 in lista:
			g.agregar(mat.poste, p + Vector3.UP * 4.6, Vector3(0.24, 9.2, 0.24), Basis(Vector3.UP, 0.3))
			g.agregar(mat.poste, p + Vector3.UP * 8.7, Vector3(1.6, 0.12, 0.12), Basis(Vector3.UP, 0.0 if lista == postes_b else PI * 0.5))
		for i in lista.size() - 1:
			for c in 3:
				var off := Vector3((c - 1) * 0.6, 0, 0) if lista == postes_a else Vector3(0, 0, (c - 1) * 0.6)
				if lista == postes_a:
					off = Vector3(0, 0, (c - 1) * 0.6)
				else:
					off = Vector3((c - 1) * 0.6, 0, 0)
				_cable(g, lista[i] + Vector3.UP * (8.65 - c * 0.15) + off, lista[i + 1] + Vector3.UP * (8.65 - c * 0.15) + off, 0.55 + c * 0.1)
	# Un cable que cruza la calle B hacia la esquina
	_cable(g, postes_a[4] + Vector3.UP * 8.6, postes_b[1] + Vector3.UP * 8.6, 0.7)
	g.formas.clear()
	for lista in [postes_a, postes_b]:
		for p: Vector3 in lista:
			g.formas.append([Transform3D(Basis.IDENTITY, p + Vector3.UP * 1.5), Vector3(0.3, 3.0, 0.3)])
	g.construir(raiz, false)


func _cable(g: Grupo, a: Vector3, b: Vector3, panza: float) -> void:
	var tramos := 10
	var anterior := a
	for i in range(1, tramos + 1):
		var t := float(i) / tramos
		var p := a.lerp(b, t) + Vector3.DOWN * (panza * 4.0 * t * (1.0 - t))
		g.tubo(mat.cable, anterior, p, 0.012)
		anterior = p


# ----------------------------------------------------------
#  Boca del subte (vereda oeste de la calle B, baja hacia el sur)
# ----------------------------------------------------------
func _subte() -> void:
	var g := _grupo("Subte")
	var nodo := Node3D.new()
	nodo.name = "BocaSubte"
	raiz.add_child(nodo)
	var fondo := -2.91
	# Paredes de azulejos (debajo de la vereda, que termina en -0.3)
	g.caja_ab(mat.azulejo, Vector3(77.6, -3.4, 25.5), Vector3(77.8, -0.3, 38.0))
	g.caja_ab(mat.azulejo, Vector3(79.7, -3.4, 25.5), Vector3(79.9, -0.3, 38.0))
	g.caja_ab(mat.azulejo, Vector3(77.6, -3.4, 37.8), Vector3(79.9, -0.3, 38.0))
	# Techo del túnel (justo debajo de la vereda) y piso
	g.caja_ab(mat.azulejo, Vector3(77.8, -0.34, 31.4), Vector3(79.7, -0.31, 37.8), false)
	g.caja_ab(mat.escalon, Vector3(77.8, -3.4, 30.9), Vector3(79.7, fondo, 37.8))
	# Escalones
	for i in 18:
		var arriba := VEREDA - (i + 1) * 0.17
		g.caja_ab(mat.escalon, Vector3(77.8, -3.4, 25.5 + i * 0.3), Vector3(79.7, arriba, 25.5 + (i + 1) * 0.3))
		g.caja_ab(mat.cordon, Vector3(77.8, arriba - 0.004, 25.5 + i * 0.3), Vector3(79.7, arriba + 0.002, 25.5 + i * 0.3 + 0.04), false)
	# Pasamanos a los costados
	for x in [77.86, 79.64]:
		g.tubo(mat.chapa, Vector3(x, VEREDA + 0.9, 25.4), Vector3(x, fondo + 0.9, 30.9), 0.02)
		g.tubo(mat.chapa, Vector3(x, fondo + 0.9, 30.9), Vector3(x, fondo + 0.9, 34.0), 0.02)
	# Baranda sobre la vereda: a los dos costados y al fondo (la entrada queda al norte)
	_baranda_calle(g, Vector3(77.72, VEREDA, 25.5), Vector3(77.72, VEREDA, 31.4))
	_baranda_calle(g, Vector3(79.78, VEREDA, 25.5), Vector3(79.78, VEREDA, 31.4))
	_baranda_calle(g, Vector3(77.72, VEREDA, 31.42), Vector3(79.78, VEREDA, 31.42))
	# Tubo fluorescente abajo: luz fría contra el sodio de la calle
	g.agregar(mat.tubo_frio, Vector3(78.75, -0.36, 34.5), Vector3(0.06, 0.04, 1.2), Basis.IDENTITY, false)
	var luz := OmniLight3D.new()
	luz.name = "LuzSubte"
	luz.light_color = Color(0.82, 0.9, 1.0)
	luz.light_energy = 1.4
	luz.omni_range = 8.0
	luz.omni_attenuation = 1.2
	luz.position = Vector3(78.75, -0.6, 34.3)
	nodo.add_child(luz)
	# Cartel en un poste
	g.tubo(mat.baranda, Vector3(77.5, VEREDA, 25.2), Vector3(77.5, VEREDA + 2.55, 25.2), 0.04)
	g.caja_ab(mat.hierro, Vector3(77.05, VEREDA + 2.3, 25.15), Vector3(77.95, VEREDA + 2.85, 25.25), false)
	for lado in [-1.0, 1.0]:
		var l := Label3D.new()
		l.name = "CartelSubte"
		l.text = "SUBTE"
		l.font_size = 120
		l.pixel_size = 0.0021
		l.modulate = Color(0.78, 0.8, 0.82)
		l.outline_size = 0
		l.position = Vector3(77.5, VEREDA + 2.575, 25.2 + lado * 0.052)
		l.rotation.y = 0.0 if lado > 0 else PI
		nodo.add_child(l)
		var fondo_cartel := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.86, 0.5)
		fondo_cartel.mesh = qm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.05, 0.12, 0.28)
		m.emission_enabled = true
		m.emission = Color(0.06, 0.14, 0.32)
		m.emission_energy_multiplier = 0.6
		fondo_cartel.material_override = m
		fondo_cartel.position = Vector3(77.5, VEREDA + 2.575, 25.2 + lado * 0.051)
		fondo_cartel.rotation.y = 0.0 if lado > 0 else PI
		nodo.add_child(fondo_cartel)
	g.construir(nodo)


func _baranda_calle(g: Grupo, desde: Vector3, hasta: Vector3) -> void:
	var largo := desde.distance_to(hasta)
	var n := maxi(int(largo / 1.4), 1)
	for i in n + 1:
		var p := desde.lerp(hasta, float(i) / n)
		g.tubo(mat.baranda, p, p + Vector3.UP * 1.0, 0.025)
	g.tubo(mat.baranda, desde + Vector3.UP * 1.0, hasta + Vector3.UP * 1.0, 0.028)
	g.tubo(mat.baranda, desde + Vector3.UP * 0.5, hasta + Vector3.UP * 0.5, 0.018)
	var centro := (desde + hasta) * 0.5 + Vector3.UP * 0.55
	var d := hasta - desde
	g.formas.append([Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)), centro), Vector3(0.08, 1.1, largo)])


# ----------------------------------------------------------
#  La escuela al fondo de la calle B (la misma del patio)
# ----------------------------------------------------------
func _escuela() -> void:
	var nodo := Node3D.new()
	nodo.name = "Escuela"
	raiz.add_child(nodo)
	var escuela: Node3D = load(MODELOS + "Escuela/otra Escuela/high_school.glb").instantiate()
	escuela.name = "EdificioEscuela"
	# Frente del modelo en z ≈ -14.3, centro en x ≈ -3
	escuela.position = Vector3(87.0, VEREDA, 82.0)
	nodo.add_child(escuela)
	# Reja (el muro con rejas del patio)
	var muro: PackedScene = load(MODELOS + "accesorios/nuevo muro/muro.glb")
	var s := 0.55
	for x0 in [65.5, 74.7, 88.4, 97.6]:
		var m: Node3D = muro.instantiate()
		m.name = "Reja%d" % int(x0)
		m.scale = Vector3.ONE * s
		# En el modelo va de x -12.97 a 3.74
		m.position = Vector3(x0 + 12.97 * s, VEREDA, 65.3)
		nodo.add_child(m)
	# Portón cerrado en el medio
	var g := _grupo("Porton")
	for i in 22:
		var x := 83.95 + i * 0.19
		g.tubo(mat.hierro, Vector3(x, VEREDA, 65.0), Vector3(x, VEREDA + 2.1, 65.0), 0.012)
	g.tubo(mat.hierro, Vector3(83.9, VEREDA + 2.05, 65.0), Vector3(88.1, VEREDA + 2.05, 65.0), 0.03)
	g.tubo(mat.hierro, Vector3(83.9, VEREDA + 1.0, 65.0), Vector3(88.1, VEREDA + 1.0, 65.0), 0.025)
	g.caja_ab(mat.cordon, Vector3(83.6, VEREDA, 64.8), Vector3(83.9, VEREDA + 2.3, 65.2))
	g.caja_ab(mat.cordon, Vector3(88.1, VEREDA, 64.8), Vector3(88.4, VEREDA + 2.3, 65.2))
	# Cartel de la escuela, apenas legible
	g.caja_ab(mat.chapa, Vector3(84.7, VEREDA + 2.35, 64.95), Vector3(87.3, VEREDA + 2.85, 65.0), false)
	g.construir(nodo)
	var cartel := Label3D.new()
	cartel.name = "CartelEscuela"
	cartel.text = "ESCUELA Nº 17"
	cartel.font_size = 64
	cartel.pixel_size = 0.0028
	cartel.modulate = Color(0.55, 0.53, 0.48, 0.55)
	cartel.outline_size = 0
	cartel.shaded = true
	cartel.position = Vector3(86.0, VEREDA + 2.6, 64.93)
	cartel.rotation.y = PI
	nodo.add_child(cartel)
	# Valla policial vieja, todavía atada a la reja
	# Luces de la escuela: el farol de seguridad sobre la entrada y una luz baja
	# que la recorta en la niebla (así se ve desde la esquina)
	var entrada := OmniLight3D.new()
	entrada.name = "LuzEntradaEscuela"
	entrada.light_color = Color(1.0, 0.75, 0.45)
	entrada.light_energy = 2.2
	entrada.omni_range = 9.0
	entrada.position = Vector3(84.0, 4.2, 66.6)
	nodo.add_child(entrada)
	var reflector := SpotLight3D.new()
	reflector.name = "ReflectorEscuela"
	reflector.light_color = Color(1.0, 0.68, 0.32)
	reflector.light_energy = 9.0
	reflector.spot_range = 26.0
	reflector.spot_angle = 38.0
	reflector.position = Vector3(84.0, 1.0, 58.0)
	reflector.rotation_degrees = Vector3(28, 180, 0)
	nodo.add_child(reflector)
	var valla: Node3D = load(MODELOS + "accesorios/valla.glb").instantiate()
	valla.name = "VallaPolicial"
	valla.scale = Vector3.ONE * 1.15
	valla.rotation_degrees = Vector3(0, 84, -6)
	valla.position = Vector3(81.5, VEREDA, 64.7)
	nodo.add_child(valla)
	var cinta := _grupo("Cinta")
	for i in 6:
		var a := Vector3(81.0 + i * 0.05, VEREDA + 0.75 - i * 0.02, 64.95)
		cinta.tubo(mat.papel, a, a + Vector3(0.35, -0.25 - i * 0.05, -0.02), 0.006)
	cinta.construir(nodo, false)


# ----------------------------------------------------------
#  La pared con los nombres (antes de bajar al subte)
# ----------------------------------------------------------
func _pared_nombres() -> void:
	var nodo := Node3D.new()
	nodo.name = "ParedNombres"
	raiz.add_child(nodo)
	var g := _grupo("Tapia")
	# Tapia de un terreno baldío entre dos edificios (z 18..26), revoque viejo
	g.caja_ab(mat.tapia, Vector3(75.7, 0.0, 18.0), Vector3(76.0, 2.9, 26.0))
	g.caja_ab(mat.tapia, Vector3(75.6, 2.9, 17.95), Vector3(76.05, 3.0, 26.05), false)
	# Detrás, nada: oscuridad del baldío (un piso de tierra para que no se vea el vacío)
	g.caja_ab(mat.tierra, Vector3(62.0, -0.1, 18.0), Vector3(75.7, 0.05, 26.0), false)
	g.construir(nodo)
	var fuente := load("res://ui/fuentes/PermanentMarker.ttf")
	# Mirando la pared desde la calle, +Z queda a la izquierda: MATEO, VALERIA, LUCAS
	# Viejos y gastados: la humedad y el tiempo se los fueron comiendo
	var nombres := [["MATEO", Vector3(76.02, 1.55, 23.95), -4.0, Color(0.07, 0.08, 0.13, 0.62)],
		["VALERIA", Vector3(76.02, 1.62, 22.15), 2.0, Color(0.07, 0.08, 0.13, 0.66)],
		["LUCAS", Vector3(76.02, 1.5, 20.4), -2.0, Color(0.07, 0.08, 0.13, 0.6)]]
	for n in nombres:
		var l := Label3D.new()
		l.name = "Nombre" + n[0].capitalize()
		l.text = n[0]
		l.font = fuente
		l.font_size = 96
		l.pixel_size = 0.0024
		l.modulate = n[3]
		l.outline_size = 14
		l.outline_modulate = Color(n[3].r, n[3].g, n[3].b, 0.18)   # el rocío del aerosol
		l.shaded = true
		l.double_sided = false
		l.position = n[1]
		l.rotation = Vector3(0, PI * 0.5, deg_to_rad(n[2]))
		nodo.add_child(l)
	# La línea que tacha a LUCAS: otro color, más reciente
	var tachado := Label3D.new()
	tachado.name = "Tachado"
	tachado.text = "————"
	tachado.font = fuente
	tachado.font_size = 110
	tachado.pixel_size = 0.0024
	tachado.modulate = Color(0.45, 0.06, 0.05, 0.92)
	tachado.outline_size = 10
	tachado.outline_modulate = Color(0.45, 0.06, 0.05, 0.2)
	tachado.shaded = true
	tachado.position = Vector3(76.03, 1.53, 20.4)
	tachado.rotation = Vector3(0, PI * 0.5, deg_to_rad(5))
	nodo.add_child(tachado)


# ----------------------------------------------------------
#  Detalles: bolsas de basura en la vereda
# ----------------------------------------------------------
func _detalles() -> void:
	var g := _grupo("Basura")
	for pila: Vector3 in [Vector3(12.5, VEREDA, -2.7), Vector3(44.0, VEREDA, -2.75), Vector3(30.0, VEREDA, -11.7), Vector3(79.3, VEREDA, 6.0)]:
		for i in _azar.randi_range(2, 4):
			# Una bolsa: un cuerpo aplastado y caído, más el nudo arriba
			var off := Vector3(_azar.randf_range(-0.45, 0.45), 0.0, _azar.randf_range(-0.2, 0.2))
			var tam := Vector3(_azar.randf_range(0.42, 0.58), _azar.randf_range(0.32, 0.45), _azar.randf_range(0.36, 0.5))
			var giro := Basis(Vector3.UP, _azar.randf() * TAU) * Basis(Vector3.FORWARD, _azar.randf_range(-0.35, 0.35))
			var centro := pila + off + Vector3.UP * (tam.y * 0.4)
			g.bulto(mat.bolsa, centro, tam, giro)
			g.bulto(mat.bolsa, centro + giro * Vector3(0.05, -0.08, 0.0), tam * Vector3(0.9, 0.7, 1.05), giro)
			g.bulto(mat.bolsa, centro + giro * Vector3(0.0, tam.y * 0.5, 0.0), Vector3(0.11, 0.13, 0.09), giro)
	g.construir(raiz, true)


# ----------------------------------------------------------
#  Jugador, Lucas, recorrido de Lucas y disparadores
# ----------------------------------------------------------
func _jugador_y_lucas() -> void:
	var jugador: Node3D = load("res://scenes/characters/jugador.tscn").instantiate()
	jugador.name = "Jugador"
	jugador.position = Vector3(-0.25, PISO_1P + 1.01, 2.75)
	jugador.rotation.y = PI          # mirando hacia el fondo del pasillo (+Z)
	raiz.add_child(jugador)

	var lucas: Node3D = load("res://models/characters/protas/amigo con animaciones y textura/amigo.glb").instantiate()
	lucas.name = "Lucas"
	lucas.scale = Vector3.ONE * 0.094
	lucas.position = Vector3(0.35, PISO_1P, 8.1)
	lucas.rotation.y = PI            # mira hacia -Z (al jugador)
	raiz.add_child(lucas)

	# Recorrido de Lucas: un paso adelante del jugador. Metadatos:
	#  espera = "jugador" (no sigue hasta que el jugador esté cerca), "dialogo" (hasta que termine la charla)
	#  accion = "abrir_puerta"; mira = punto que mira mientras espera
	var recorrido := Node3D.new()
	recorrido.name = "RecorridoLucas"
	raiz.add_child(recorrido)
	var puntos := [
		[Vector3(0.35, PISO_1P, 8.1), {espera = "jugador", distancia = 3.2}],
		[Vector3(-0.5, PISO_1P, 9.25), {}],
		[Vector3(-0.5, DESCANSO, 12.15), {}],
		[Vector3(0.6, DESCANSO, 12.95), {}],
		[Vector3(1.9, DESCANSO, 12.15), {}],
		[Vector3(1.9, PISO_PB, 9.25), {}],
		[Vector3(0.45, PISO_PB, 8.4), {}],
		[Vector3(0.1, PISO_PB, 1.7), {accion = "abrir_puerta"}],
		[Vector3(0.1, VEREDA, -0.9), {}],
		[Vector3(2.0, VEREDA, -1.75), {}],
		[Vector3(74.4, VEREDA, -1.75), {}],
		[Vector3(78.0, VEREDA, 1.6), {espera = "dialogo", mira = Vector3(86.0, 6.0, 72.0)}],
		[Vector3(78.5, VEREDA, 20.0), {}],
		[Vector3(78.75, VEREDA, 25.3), {espera = "jugador", distancia = 3.2}],
		[Vector3(78.75, -2.91, 30.95), {}],
		[Vector3(78.75, -2.91, 35.5), {}],
	]
	for i in puntos.size():
		var marca := Marker3D.new()
		marca.name = "P%02d" % i
		marca.position = puntos[i][0]
		for k in puntos[i][1]:
			marca.set_meta(k, puntos[i][1][k])
		recorrido.add_child(marca)

	# La charla de la intersección (al doblar, cuando aparece la escuela)
	var disparador := Area3D.new()
	disparador.name = "DialogoInterseccion"
	disparador.set_script(load("res://scripts/dialogos/disparador_dialogo.gd"))
	disparador.set("conversacion", "ciudad_camino")
	disparador.set("retraso", 0.0)
	disparador.position = Vector3(78.0, 1.0, 1.6)
	raiz.add_child(disparador)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(5.0, 2.4, 6.5)
	cs.shape = bs
	disparador.add_child(cs)

	# Viento (ambiente exterior) y sonido de la puerta
	var viento := AudioStreamPlayer.new()
	viento.name = "Viento"
	viento.set_script(load("res://scripts/audio/viento.gd"))
	viento.volume_db = -60.0
	raiz.add_child(viento)
	var puerta := AudioStreamPlayer3D.new()
	puerta.name = "SonidoPuerta"
	puerta.stream = load("res://audio/sfx/puerta.mp3")
	puerta.position = Vector3(0.0, 1.4, 0.2)
	raiz.add_child(puerta)

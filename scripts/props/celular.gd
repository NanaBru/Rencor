class_name Celular
extends StaticBody3D

# ============================================================
#  CELULAR — el teléfono de Mateo, apoyado sobre un mueble.
#  Se arma por código (cuerpo oscuro + pantalla), así no hace falta
#  un modelo. Al sonar vibra contra la madera (el sonido también se
#  genera por código), se le prende la pantalla con una luz tenue y se
#  atiende con E. Al atenderlo, Mateo se lo lleva (desaparece del mueble).
#
#      $Celular.sonar()
#      await $Celular.atendido
#
#  Va en la capa 3 para que lo detecte el rayo de interacción del jugador.
# ============================================================

signal atendido

@export var escala := 1.2                 # la casa está a escala 1.2
@export var volumen := -6.0               # dB de la vibración

const TAMANO := Vector3(0.072, 0.0085, 0.152)   # un celular común, en metros
const PATRON := [0.55, 0.3, 0.55, 1.5]          # vibra, pausa, vibra, pausa (segundos)
const MUESTRAS_POR_SEGUNDO := 22050

var sonando := false

var _cuerpo: MeshInstance3D
var _pantalla: MeshInstance3D
var _material_pantalla: StandardMaterial3D
var _luz: OmniLight3D
var _audio: AudioStreamPlayer3D
var _colision: CollisionShape3D
var _reposo := Transform3D.IDENTITY
var _t := 0.0
var _deriva := 0.0


func _ready() -> void:
	collision_layer = 4      # capa 3: la ve el RayCast3D del jugador (máscara 12)
	collision_mask = 0
	var tam := TAMANO * escala

	_cuerpo = MeshInstance3D.new()
	_cuerpo.name = "Cuerpo"
	var caja := BoxMesh.new()
	caja.size = tam
	_cuerpo.mesh = caja
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.035, 0.035, 0.04)
	material.metallic = 0.4
	material.roughness = 0.35
	_cuerpo.material_override = material
	_cuerpo.position.y = tam.y * 0.5
	add_child(_cuerpo)

	# Pantalla: vidrio negro brillante; al sonar, se prende con un degradé suave
	_pantalla = MeshInstance3D.new()
	_pantalla.name = "Pantalla"
	var plano := PlaneMesh.new()
	plano.size = Vector2(tam.x * 0.9, tam.z * 0.93)
	_pantalla.mesh = plano
	_material_pantalla = StandardMaterial3D.new()
	_material_pantalla.albedo_color = Color(0.01, 0.01, 0.012)
	_material_pantalla.roughness = 0.12
	_material_pantalla.metallic = 0.2
	var degrade := Gradient.new()
	degrade.set_color(0, Color(0.42, 0.47, 0.55))
	degrade.set_color(1, Color(0.1, 0.11, 0.14))
	var textura := GradientTexture2D.new()
	textura.gradient = degrade
	textura.fill_from = Vector2(0.5, 0.0)
	textura.fill_to = Vector2(0.5, 1.0)
	textura.width = 4
	textura.height = 64
	_material_pantalla.emission_texture = textura
	_material_pantalla.emission = Color.WHITE
	_material_pantalla.emission_energy_multiplier = 0.0
	_material_pantalla.emission_enabled = true
	_pantalla.material_override = _material_pantalla
	_pantalla.position.y = tam.y + 0.0004
	add_child(_pantalla)

	# La luz de la pantalla apenas ilumina el mueble y la pared
	_luz = OmniLight3D.new()
	_luz.name = "LuzPantalla"
	_luz.light_color = Color(0.78, 0.84, 0.95)
	_luz.light_energy = 0.0
	_luz.omni_range = 1.1 * escala
	_luz.omni_attenuation = 1.6
	_luz.position.y = tam.y + 0.08 * escala
	_luz.visible = false
	add_child(_luz)

	_colision = CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = Vector3(tam.x + 0.06, 0.06, tam.z + 0.05)   # un poco más grande: fácil de apuntar
	_colision.shape = forma
	_colision.position.y = 0.03
	add_child(_colision)

	_audio = AudioStreamPlayer3D.new()
	_audio.name = "Vibracion"
	_audio.stream = _sonido_vibracion()
	_audio.volume_db = volumen
	_audio.unit_size = 2.0
	add_child(_audio)

	_reposo = transform


func sonar() -> void:
	if sonando:
		return
	sonando = true
	_t = 0.0
	_luz.visible = true
	_audio.play()
	var tween := create_tween().set_parallel()
	tween.tween_property(_material_pantalla, "emission_energy_multiplier", 0.5, 0.25)
	tween.tween_property(_luz, "light_energy", 0.3, 0.25)


# --- Interacción (la usa jugador.gd) ---
func get_interaction_text() -> String:
	if sonando:
		return "Presiona E para atender"
	# antes de que suene se puede mirar (las llamadas perdidas de Val): lo maneja la escena
	var escena := get_tree().current_scene
	if _cuerpo.visible and escena and escena.has_method("mirar_celular"):
		return "Presiona E para mirar el celular"
	return ""


func interact(_jugador) -> void:
	if not sonando:
		var escena := get_tree().current_scene
		if _cuerpo.visible and escena and escena.has_method("mirar_celular"):
			escena.call("mirar_celular")
		return
	sonando = false
	_audio.stop()
	# Mateo lo agarra y se lo lleva
	_cuerpo.visible = false
	_pantalla.visible = false
	_luz.visible = false
	_colision.disabled = true
	transform = _reposo
	atendido.emit()


func _process(delta: float) -> void:
	if not sonando:
		return
	_t += delta
	# Mientras vibra, tiembla contra la madera y se corre un poquito
	var vibrando := _vibrando(fmod(_t, _largo_patron()))
	if vibrando > 0.0:
		_deriva += delta * 0.6
	var temblor := Vector3(sin(_t * 173.0), 0.0, sin(_t * 151.0 + 1.0)) * 0.0006 * escala * vibrando
	transform = _reposo
	position += _reposo.basis * temblor
	rotate_object_local(Vector3.UP, deg_to_rad(_deriva))


# ----------------------------------------------------------
#  Sonido: zumbido de motor contra madera, en el patrón de una llamada
# ----------------------------------------------------------
func _largo_patron() -> float:
	var total := 0.0
	for s in PATRON:
		total += s
	return total


# 1 mientras vibra (con ataque y caída cortos), 0 en las pausas
func _vibrando(t: float) -> float:
	var inicio := 0.0
	for i in PATRON.size():
		var largo: float = PATRON[i]
		if t < inicio + largo:
			if i % 2 == 1:
				return 0.0
			var dentro := t - inicio
			return minf(smoothstep(0.0, 0.03, dentro), 1.0 - smoothstep(largo - 0.05, largo, dentro))
		inicio += largo
	return 0.0


func _sonido_vibracion() -> AudioStreamWAV:
	var total := int(_largo_patron() * MUESTRAS_POR_SEGUNDO)
	var datos := PackedByteArray()
	datos.resize(total * 2)
	var semilla := RandomNumberGenerator.new()
	semilla.seed = 7
	var fase := 0.0
	var filtrado := 0.0
	for n in total:
		var t := float(n) / MUESTRAS_POR_SEGUNDO
		var envolvente := _vibrando(t)
		var muestra := 0.0
		if envolvente > 0.0:
			var frecuencia := 168.0 + 5.0 * sin(TAU * 2.7 * t)       # el motor nunca es parejo
			fase += TAU * frecuencia / MUESTRAS_POR_SEGUNDO
			var motor := sin(fase) + 0.5 * sin(2.0 * fase + 0.3) + 0.28 * sin(3.0 * fase + 1.1) + 0.12 * sin(5.0 * fase)
			var golpeteo := 0.65 + 0.35 * sin(TAU * 29.0 * t)          # rebota contra la madera
			var ruido := semilla.randf_range(-1.0, 1.0) * 0.25
			muestra = (motor * golpeteo * 0.5 + ruido) * envolvente
		filtrado = lerpf(filtrado, muestra, 0.4)                       # le saca lo chillón
		datos.encode_s16(n * 2, int(clampf(filtrado * 0.42, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MUESTRAS_POR_SEGUNDO
	wav.stereo = false
	wav.data = datos
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = total
	return wav

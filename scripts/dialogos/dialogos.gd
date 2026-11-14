extends Node

# ============================================================
#  DIÁLOGOS — RENCOR
#  Autoload "Dialogos". Lee dialogos/guion.json y reproduce las
#  conversaciones: subtítulos, voces, opciones, eventos y cámara.
#  Formato del JSON y reglas de diseño: docs/dialogos.md.
#
#      Dialogos.iniciar("oficina_monologo")
#      Dialogos.avisar("lucas_llega")      # arranca la de "evento:lucas_llega"
#      Dialogos.registrar_personaje("lucas", $amigo, "CharacterArmature|Waiting_Idle")
#
#  Los eventos que no maneja este script (Valeria, Lucas, sonidos,
#  objetos...) salen por la señal `evento` para que los maneje la
#  escena. Si la escena necesita que la conversación espere (por
#  ejemplo, a que Lucas termine de entrar), llama a retener() al
#  recibir el evento y a soltar() cuando termina.
# ============================================================

signal conversacion_iniciada(id: String)
signal linea_iniciada(id: String, personaje: String, texto: String)
signal opciones_mostradas(id: String)
signal opcion_elegida(id: String)
signal evento(nombre: String, parametros: Dictionary)
signal conversacion_terminada(id: String)
signal _soltado

const RUTA_GUION := "res://dialogos/guion.json"
const UiDialogos := preload("res://scripts/dialogos/ui_dialogos.gd")

const PAUSA_ENTRE_LINEAS := 0.35   # silencio entre una línea y la siguiente
const SEGUNDOS_BASE := 1.2         # sin audio, la línea dura esto + el largo del texto
const SEGUNDOS_POR_LETRA := 0.055  # ~18 letras por segundo
const DURACION_MINIMA := 2.0
const DURACION_MAXIMA := 9.0

# Eventos que resuelve este script. El resto los maneja la escena.
const EVENTOS_PROPIOS := [
	"esperar", "bloquear_jugador", "desbloquear", "temblor_camara",
	"vista_nublada", "fundido_negro", "fundido_blanco", "mostrar_titulo",
]

# Razones con las que se bloquea al jugador (se liberan al terminar)
const BLOQUEO_OPCIONES := "dialogo_opciones"
const BLOQUEO_GUION := "dialogo_guion"
const BLOQUEO_CONVERSACION := "dialogo"

var idioma := "es"
var activa := ""                    # id de la conversación en curso ("" si no hay)

var _conversaciones := {}           # id -> conversación
var _nodos := {}                    # id de conversación -> {id de nodo -> nodo}
var _personajes := {}
var _ruta_audio := "res://audio/voces/{idioma}/{id}.ogg"
var _actores := {}                  # personaje -> nodo 3D en la escena
var _vistas := {}                   # conversaciones que ya se reprodujeron
var _token := 0                     # cambia al detener: corta las corrutinas viejas
var _retenciones := 0
var _modo_camara := "libre"
var _modo_conversacion := "libre"
var _foco: Node3D = null            # a quién mira el jugador mientras hablan
var _foco_id := ""
var _escena_conversacion: Node = null
var _avisados := {}                 # eventos sin manejar ya avisados por consola
var _ui
var _voz: AudioStreamPlayer


func _ready() -> void:
	_cargar_guion()
	_ui = UiDialogos.new()
	add_child(_ui)
	_voz = AudioStreamPlayer.new()
	add_child(_voz)
	get_tree().scene_changed.connect(_al_cambiar_escena)


# ----------------------------------------------------------
#  API pública
# ----------------------------------------------------------

## Empieza una conversación. Devuelve false si ya hay otra en curso o no existe.
func iniciar(id: String) -> bool:
	if activa != "":
		return false
	if not _conversaciones.has(id):
		push_error("Dialogos: no existe la conversación '%s'" % id)
		return false
	_correr(id)
	return true

## Arranca la conversación cuyo disparador es "evento:<nombre>".
func avisar(nombre: String) -> bool:
	for id in _conversaciones:
		if _conversaciones[id].get("disparador", "") == "evento:" + nombre:
			return iniciar(id)
	return false

## Corta la conversación en curso (sin terminarla).
func detener() -> void:
	if activa == "":
		return
	_token += 1
	_voz.stop()
	_retenciones = 0
	_soltado.emit()
	_terminar()

func esta_activa() -> bool:
	return activa != ""

## Ids de todas las conversaciones, en el orden del JSON.
func lista_conversaciones() -> Array[String]:
	var lista: Array[String] = []
	for id in _conversaciones:
		lista.append(id)
	return lista

func ya_vista(id: String) -> bool:
	return _vistas.has(id)

## Olvida qué conversaciones ya se vieron (al empezar una partida nueva).
func reiniciar() -> void:
	detener()
	_vistas.clear()

## Devuelve el disparador del JSON ("al_entrar", "zona:patio"...), o "" si no existe.
func disparador_de(id: String) -> String:
	if not _conversaciones.has(id):
		return ""
	return _conversaciones[id].get("disparador", "manual")

## Le dice al sistema qué nodo de la escena es un personaje: lo usa para que el
## jugador lo mire mientras habla y para sus animaciones. `reposo` es la
## animación en loop a la que vuelve después de cada gesto.
func registrar_personaje(personaje: String, nodo: Node3D, reposo := "") -> void:
	_actores[personaje] = nodo
	var ap := _reproductor(nodo)
	if ap == null:
		return
	ap.set_meta("dialogos_reposo", reposo)
	if not ap.has_meta("dialogos_conectado"):
		ap.set_meta("dialogos_conectado", true)
		ap.animation_finished.connect(_al_terminar_animacion.bind(ap))
	if reposo != "" and ap.has_animation(reposo):
		ap.get_animation(reposo).loop_mode = Animation.LOOP_LINEAR
		ap.play(reposo)

## Para que la conversación espere a la escena después de un evento.
func retener() -> void:
	_retenciones += 1

func soltar() -> void:
	_retenciones = maxi(_retenciones - 1, 0)
	_soltado.emit()

## Punto que mira la cámara del jugador cuando este personaje habla: la cabeza.
func punto_mirada(nodo: Node3D) -> Vector3:
	if nodo.has_method("punto_mirada"):
		return nodo.call("punto_mirada")
	if not nodo.has_meta("dialogos_cabeza"):
		nodo.set_meta("dialogos_cabeza", _buscar_cabeza(nodo))
	var cabeza: Array = nodo.get_meta("dialogos_cabeza")
	if not cabeza.is_empty() and is_instance_valid(cabeza[0]):
		var esqueleto: Skeleton3D = cabeza[0]
		return esqueleto.global_transform * esqueleto.get_bone_global_pose(cabeza[1]).origin
	return nodo.global_position + Vector3.UP * 1.6

## Hace que el jugador mire a este personaje aunque no esté hablando
## (por ejemplo, cuando Lucas entra al cuarto). Solo con una conversación en curso.
func enfocar(personaje: String) -> void:
	if activa != "":
		_actualizar_foco(personaje)

## Saca el fundido de un evento fundido_negro / fundido_blanco.
func quitar_fundido(segundos := 1.0) -> void:
	_ui.quitar_fundido(segundos)


# ----------------------------------------------------------
#  Reproducción
# ----------------------------------------------------------

func _correr(id: String) -> void:
	_token += 1
	var token := _token
	var conv: Dictionary = _conversaciones[id]
	activa = id
	_vistas[id] = true
	_retenciones = 0
	_foco = null
	_foco_id = ""
	_escena_conversacion = get_tree().current_scene
	_modo_conversacion = conv.get("camara", "libre")
	conversacion_iniciada.emit(id)

	var nodo_id: String = conv.get("inicio", "")
	while nodo_id != "" and token == _token:
		var nodo: Dictionary = _nodos[id].get(nodo_id, {})
		if nodo.is_empty():
			push_error("Dialogos: '%s' apunta a un nodo que no existe ('%s')" % [id, nodo_id])
			break
		_poner_camara(nodo.get("camara", _modo_conversacion))
		nodo_id = await _ejecutar_nodo(nodo, token)

	if token == _token:
		_terminar()


func _ejecutar_nodo(nodo: Dictionary, token: int) -> String:
	var siguiente: String = nodo.get("siguiente", "")
	match nodo.get("tipo", ""):
		"linea":
			_disparar_eventos(nodo.get("eventos", []))
			await _decir(nodo["id"], nodo.get("personaje", ""), _texto(nodo), nodo.get("animacion", ""), token)

		"opciones":
			var opciones: Array = nodo.get("opciones", [])
			var opcion: Dictionary = await _elegir(nodo, token)
			if token != _token:
				return ""
			if opcion.is_empty():
				# Se acabó el tiempo sin opción por defecto: Mateo se queda callado
				if siguiente == "" and not opciones.is_empty():
					siguiente = opciones[0].get("siguiente", "")
				return siguiente
			opcion_elegida.emit(opcion["id"])
			# La animación de una opción es la reacción del otro personaje
			await _decir(opcion["id"], "mateo", _texto(opcion), "", token, opcion.get("animacion", ""))
			siguiente = opcion.get("siguiente", "")

		"evento":
			var espera := _disparar_eventos(nodo.get("eventos", []))
			await _esperar(espera)

	await _esperar_retenciones(token)
	return siguiente


func _decir(id: String, personaje: String, texto: String, animacion: String, token: int, reaccion := "") -> void:
	var datos: Dictionary = _personajes.get(personaje, {})
	var nombre: String = datos.get("nombre", personaje.capitalize())
	var color := Color.from_string(datos.get("color", "#cccccc"), Color(0.8, 0.8, 0.8))

	var duracion := clampf(SEGUNDOS_BASE + texto.length() * SEGUNDOS_POR_LETRA, DURACION_MINIMA, DURACION_MAXIMA)
	if datos.get("con_voz", false):
		var audio := _audio(id)
		if audio:
			_voz.stream = audio
			_voz.play()
			duracion = maxf(audio.get_length(), 0.5)

	_actualizar_foco(personaje)
	if animacion != "":
		_animar(personaje, animacion)
	if reaccion != "" and _foco_id != "":
		_animar(_foco_id, reaccion)

	_ui.mostrar_linea(nombre, color, texto)
	linea_iniciada.emit(id, personaje, texto)
	await _esperar(duracion)
	if token != _token:
		return
	_ui.ocultar_linea()
	await _esperar(PAUSA_ENTRE_LINEAS)


func _elegir(nodo: Dictionary, token: int) -> Dictionary:
	var opciones: Array = nodo.get("opciones", [])
	if opciones.is_empty():
		return {}
	var textos: Array[String] = []
	for opcion in opciones:
		textos.append(_texto(opcion))

	_bloquear_jugador(BLOQUEO_OPCIONES, true, true)
	_ui.mostrar_opciones(textos, float(nodo.get("tiempo_limite", 0)))
	opciones_mostradas.emit(nodo["id"])
	var indice: int = await _ui.opcion_confirmada
	_bloquear_jugador(BLOQUEO_OPCIONES, false, false)

	if token != _token:
		return {}
	if indice >= 0 and indice < opciones.size():
		return opciones[indice]

	# Se acabó el tiempo: opción por defecto (por id o por número)
	var por_defecto = nodo.get("opcion_por_defecto", "")
	for opcion in opciones:
		if opcion["id"] == str(por_defecto):
			return opcion
	if por_defecto is float and int(por_defecto) >= 0 and int(por_defecto) < opciones.size():
		return opciones[int(por_defecto)]
	return {}


func _terminar() -> void:
	var id := activa
	activa = ""
	_foco = null
	_foco_id = ""
	_ui.ocultar_linea()
	_ui.cerrar_opciones()
	_modo_camara = "libre"
	var jugador = _jugador()
	if jugador:
		jugador.camara_dialogo("libre", null)
		for razon in [BLOQUEO_OPCIONES, BLOQUEO_GUION, BLOQUEO_CONVERSACION]:
			jugador.bloquear_movimiento(razon, false)
			jugador.bloquear_interaccion(razon, false)
	conversacion_terminada.emit(id)


func _esperar(segundos: float) -> void:
	if segundos > 0.0:
		# process_always = false: se frena con la pausa
		await get_tree().create_timer(segundos, false).timeout

func _esperar_retenciones(token: int) -> void:
	while _retenciones > 0 and token == _token:
		await _soltado


# ----------------------------------------------------------
#  Eventos
# ----------------------------------------------------------

# Dispara todos los eventos juntos y devuelve cuánto hay que esperar
# (el más largo de los que tienen duración: esperar, fundidos, título).
func _disparar_eventos(eventos: Array) -> float:
	var espera := 0.0
	for e in eventos:
		var nombre: String = e.get("nombre", "")
		var parametros: Dictionary = e.get("parametros", {})
		espera = maxf(espera, _evento_propio(nombre, parametros))
		evento.emit(nombre, parametros)
		if not nombre in EVENTOS_PROPIOS and evento.get_connections().is_empty() and not _avisados.has(nombre):
			_avisados[nombre] = true
			print("[Dialogos] Nadie maneja todavía el evento '%s'." % nombre)
	return espera


func _evento_propio(nombre: String, p: Dictionary) -> float:
	var jugador = _jugador()
	var segundos := float(p.get("segundos", 1.0))
	match nombre:
		"esperar":
			return segundos
		"bloquear_jugador":
			if jugador:
				jugador.bloquear_movimiento(BLOQUEO_GUION, bool(p.get("activo", true)))
		"desbloquear":
			_desbloquear(str(p.get("objeto", "")))
		"temblor_camara":
			if jugador:
				jugador.temblar(segundos, float(p.get("fuerza", 0.3)))
		"vista_nublada":
			if jugador:
				jugador.vista_nublada(segundos)
		"fundido_negro":
			_ui.fundir(Color.BLACK, segundos)
			return segundos
		"fundido_blanco":
			_ui.fundir(Color.WHITE, segundos)
			return segundos
		"mostrar_titulo":
			_ui.mostrar_titulo(str(p.get("texto", "")), segundos)
			return segundos
	return 0.0


# Busca el objeto por nombre en la escena y le saca el bloqueo
func _desbloquear(objeto: String) -> void:
	var escena := get_tree().current_scene
	var nodo: Node = null
	if escena:
		nodo = escena.find_child(objeto, true, false)
	if nodo == null:
		push_warning("Dialogos: desbloquear no encontró '%s' en la escena" % objeto)
		return
	if nodo.has_method("desbloquear"):
		nodo.call("desbloquear")
	elif "bloqueada" in nodo:
		nodo.set("bloqueada", false)
	else:
		push_warning("Dialogos: '%s' no se puede desbloquear (no tiene desbloquear() ni 'bloqueada')" % objeto)


# ----------------------------------------------------------
#  Cámara, jugador y personajes
# ----------------------------------------------------------

func _poner_camara(modo: String) -> void:
	_modo_camara = modo
	var jugador = _jugador()
	if jugador == null:
		return
	jugador.camara_dialogo(modo, _foco)
	# Con cámara pesada o fija no se puede usar nada (abrir una puerta mientras
	# Lucas habla sería hablarle a la pared)
	jugador.bloquear_interaccion(BLOQUEO_CONVERSACION, modo != "libre")


# El que habla pasa a ser el foco (si está en la escena y se ve).
# Cuando habla Mateo, el foco sigue en el último que habló.
func _actualizar_foco(personaje: String) -> void:
	var nodo := _actor(personaje)
	if nodo == null or not nodo.is_visible_in_tree() or nodo == _foco:
		return
	_foco = nodo
	_foco_id = personaje
	var jugador = _jugador()
	if jugador:
		jugador.camara_dialogo(_modo_camara, _foco)


func _bloquear_jugador(razon: String, movimiento: bool, interaccion: bool) -> void:
	var jugador = _jugador()
	if jugador:
		jugador.bloquear_movimiento(razon, movimiento)
		jugador.bloquear_interaccion(razon, interaccion)


# Sin tipo a propósito: se le llaman métodos de jugador.gd
func _jugador():
	return get_tree().get_first_node_in_group("jugador")


func _actor(personaje: String) -> Node3D:
	var nodo = _actores.get(personaje)
	if nodo == null:
		return null
	if not is_instance_valid(nodo) or not nodo.is_inside_tree():
		_actores.erase(personaje)
		return null
	return nodo


func _animar(personaje: String, animacion: String) -> void:
	var nodo := _actor(personaje)
	if nodo == null:
		return
	if nodo.has_method("animar"):
		nodo.call("animar", animacion)
		return
	var ap := _reproductor(nodo)
	if ap == null or not ap.has_animation(animacion):
		push_warning("Dialogos: '%s' no tiene la animación '%s'" % [personaje, animacion])
		return
	ap.play(animacion, 0.3)


# Después de un gesto, vuelve a la animación de reposo
func _al_terminar_animacion(nombre: StringName, ap: AnimationPlayer) -> void:
	var reposo: String = ap.get_meta("dialogos_reposo", "")
	if reposo != "" and String(nombre) != reposo and ap.has_animation(reposo):
		ap.play(reposo, 0.4)


func _reproductor(nodo: Node) -> AnimationPlayer:
	if nodo is AnimationPlayer:
		return nodo
	var encontrados := nodo.find_children("*", "AnimationPlayer", true, false)
	if encontrados.is_empty():
		return null
	return encontrados[0] as AnimationPlayer


# [esqueleto, índice del hueso de la cabeza], o [] si no tiene
func _buscar_cabeza(nodo: Node) -> Array:
	for esqueleto: Skeleton3D in nodo.find_children("*", "Skeleton3D", true, false):
		var hueso := esqueleto.find_bone("mixamorig_Head")
		if hueso == -1:
			for i in esqueleto.get_bone_count():
				if esqueleto.get_bone_name(i).to_lower().ends_with("head"):
					hueso = i
					break
		if hueso != -1:
			return [esqueleto, hueso]
	return []


# ----------------------------------------------------------
#  Datos
# ----------------------------------------------------------

func _cargar_guion() -> void:
	var texto := FileAccess.get_file_as_string(RUTA_GUION)
	if texto.is_empty():
		push_error("Dialogos: no se pudo leer %s" % RUTA_GUION)
		return
	var datos = JSON.parse_string(texto)
	if typeof(datos) != TYPE_DICTIONARY:
		push_error("Dialogos: %s no es un JSON válido" % RUTA_GUION)
		return
	_personajes = datos.get("personajes", {})
	_ruta_audio = datos.get("ruta_audio", _ruta_audio)
	for conv in datos.get("conversaciones", []):
		_conversaciones[conv["id"]] = conv
		var nodos := {}
		for nodo in conv.get("nodos", []):
			nodos[nodo["id"]] = nodo
		_nodos[conv["id"]] = nodos


func _texto(datos: Dictionary) -> String:
	var textos: Dictionary = datos.get("texto", {})
	var texto: String = textos.get(idioma, "")
	if texto == "":
		texto = textos.get("es", "")   # si falta la traducción, en español
	return texto


# Voz de la línea: audio/voces/{idioma}/{id}.ogg (si no está, prueba en español)
func _audio(id: String) -> AudioStream:
	for idi in [idioma, "es"]:
		var ruta := _ruta_audio.format({"idioma": idi, "id": id})
		if ResourceLoader.exists(ruta):
			return load(ruta)
	return null


func _al_cambiar_escena() -> void:
	# La conversación era de la escena anterior: se corta
	if activa != "" and _escena_conversacion != get_tree().current_scene:
		detener()
	_ui.quitar_fundido(0.0)

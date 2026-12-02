extends Node
## Multijugador (hasta 3 jugadores) para la versión web.
##
## Instalar como autoload con el nombre "Multijugador".
## La partida se crea o se une desde la pantalla de inicio de la web (multijugador.js);
## este script recibe a los otros jugadores y los dibuja en tu nivel.
##
## Qué hace solo:
## - Cada jugador manda dónde está su personaje y qué animación tiene (15 veces por segundo).
## - Si otro jugador está en tu mismo nivel, aparece como un "muñeco" con su nombre y su color.
##
## Encuentra solo a tu personaje (el nodo con pix_jugador.gd). Si algún día cambia,
## poné el jugador en el grupo "jugador" o, en su _ready():  Multijugador.jugador_local = self
##
## Para mandar tus propios mensajes (por ejemplo, golpes en Batallas):
##   Multijugador.enviar("golpe", {"danio": 2})        # a todos
##   Multijugador.enviar("golpe", {"danio": 2}, 3)     # solo al jugador 3
##   Multijugador.mensaje_recibido.connect(func(de, tipo, datos): ...)

signal conectado                                  # se unió o creó una partida
signal desconectado(motivo: String)               # salió de la partida
signal jugador_entro(id: int, nombre: String, color: Color)
signal jugador_salio(id: int)
signal mensaje_recibido(de: int, tipo: String, datos: Variant)

const GRUPO_JUGADOR := "jugador"
const SCRIPT_JUGADOR := "pix_jugador.gd"  # si no está en el grupo, se busca por este script
const ENVIOS_POR_SEGUNDO := 15.0
const SEGUNDOS_SIN_NOTICIAS := 3.0
## Pelear juntos: los golpes a las criaturas se comparten entre los que están en el mismo nivel.
const BATALLAS_COMPARTIDAS := true
## Si alguien empieza una batalla a esta distancia o menos, entrás con él.
const DISTANCIA_PARA_UNIRSE := 220.0  # si un jugador no manda nada en este tiempo, se esconde

## El personaje que controlás. Si queda vacío, se busca en el grupo "jugador".
var jugador_local: Node2D

var activo := false     # true mientras estás en una partida
var anfitrion := false  # true si creaste la partida
var mi_id := 0          # 1 = anfitrión, 2 y 3 = invitados
var codigo := ""
var jugadores := {}     # id -> {"nombre": String, "color": Color} (sin contarte a vos)

var _red: JavaScriptObject
var _espera_envio := 0.0
var _estados := {}  # id -> último estado recibido
var _vistos := {}   # id -> segundos desde el último estado
var _munecos := {}  # id -> muñeco en el nivel
var _encontrado: Node2D
var _vidas := {}           # criatura -> vida que tenía (para notar los golpes)
var _nivel_batalla: Node
var _en_batalla_antes := false
var _batalla_pendiente := {}  # aviso que llegó mientras estabas ocupado (en un diálogo)
var _pendiente_desde := 0.0
var _espera_busqueda := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.has_feature("web"):
		_red = JavaScriptBridge.get_interface("MA_Red")


func _process(delta: float) -> void:
	if _red == null:
		return
	_leer_red()
	if not activo:
		return
	_espera_envio -= delta
	if _espera_envio <= 0.0:
		_espera_envio = 1.0 / ENVIOS_POR_SEGUNDO
		_mandar_estado()
	_mover_munecos(delta)
	if BATALLAS_COMPARTIDAS:
		_vigilar_batallas()


## Manda un mensaje a todos (a = 0) o a un jugador. "datos" puede ser cualquier
## cosa que se pueda pasar a JSON (números, textos, listas, diccionarios).
func enviar(tipo: String, datos: Variant = null, a: int = 0) -> void:
	if _red == null or not activo:
		return
	_red.enviar(tipo, JSON.stringify(datos), a)


## Nombre de un jugador (o el tuyo con mi_id).
func nombre_de(id: int) -> String:
	if jugadores.has(id):
		return jugadores[id]["nombre"]
	return "Jugador %d" % id


# ---------- mensajes de la web ----------

func _leer_red() -> void:
	var crudo = _red.recibir()
	if typeof(crudo) != TYPE_STRING or crudo == "[]":
		return
	var eventos = JSON.parse_string(crudo)
	if typeof(eventos) != TYPE_ARRAY:
		return
	for e in eventos:
		match String(e.get("ev", "")):
			"inicio":
				_empezar()
			"entro":
				var id := int(e["id"])
				var color := Color.from_string(String(e.get("color", "#ffffff")), Color.WHITE)
				jugadores[id] = {"nombre": String(e.get("nombre", "Jugador")), "color": color}
				jugador_entro.emit(id, jugadores[id]["nombre"], color)
			"salio":
				var id := int(e["id"])
				_quitar(id)
				jugadores.erase(id)
				jugador_salio.emit(id)
			"msg":
				var de := int(e["de"])
				var tipo := String(e.get("tipo", ""))
				if tipo == "_estado":
					_estados[de] = e.get("datos", {})
					_vistos[de] = 0.0
				elif tipo == "_golpe":
					_recibir_golpe(de, e.get("datos", {}))
				elif tipo == "_batalla":
					_recibir_batalla(e.get("datos", {}))
				else:
					mensaje_recibido.emit(de, tipo, e.get("datos"))
			"fin":
				_terminar(String(e.get("motivo", "")))


func _empezar() -> void:
	var info = JSON.parse_string(String(_red.info()))
	if typeof(info) != TYPE_DICTIONARY:
		return
	activo = true
	anfitrion = bool(info.get("anfitrion", false))
	mi_id = int(info.get("miId", 0))
	codigo = String(info.get("codigo", ""))
	jugadores.clear()
	conectado.emit()


func _terminar(motivo: String) -> void:
	for id in _munecos.keys():
		_quitar(id)
	var ids := jugadores.keys()
	jugadores.clear()
	for id in ids:
		jugador_salio.emit(id)
	activo = false
	anfitrion = false
	mi_id = 0
	codigo = ""
	_estados.clear()
	_vistos.clear()
	desconectado.emit(motivo)


# ---------- mi personaje ----------

func _buscar_jugador() -> Node2D:
	if is_instance_valid(jugador_local) and jugador_local.is_inside_tree():
		return jugador_local
	var n := get_tree().get_first_node_in_group(GRUPO_JUGADOR)
	if n is Node2D:
		return n
	# Si no está en el grupo, lo busca por su script (pix_jugador.gd).
	if is_instance_valid(_encontrado) and _encontrado.is_inside_tree():
		return _encontrado
	_espera_busqueda -= get_process_delta_time()
	if _espera_busqueda > 0.0:
		return null
	_espera_busqueda = 0.5
	var raiz := get_tree().current_scene
	if raiz == null:
		return null
	for c in raiz.find_children("*", "CharacterBody2D", true, false):
		var s: Script = c.get_script()
		if s and s.resource_path.ends_with(SCRIPT_JUGADOR):
			_encontrado = c
			return c
	return null


## Identifica el nivel: la escena más cercana que contiene al jugador.
func _nivel_de(j: Node) -> String:
	var n := j.get_parent()
	while n != null:
		if n.scene_file_path != "":
			return n.scene_file_path
		n = n.get_parent()
	return ""


## El dibujo del personaje: el primer AnimatedSprite2D o Sprite2D que encuentre.
func _dibujo_de(j: Node) -> Node2D:
	if j is AnimatedSprite2D or j is Sprite2D:
		return j as Node2D
	for hijo in j.find_children("*", "AnimatedSprite2D", true, false):
		return hijo as Node2D
	for hijo in j.find_children("*", "Sprite2D", true, false):
		return hijo as Node2D
	return null


func _mandar_estado() -> void:
	var j := _buscar_jugador()
	if j == null:
		enviar("_estado", {"nivel": ""})
		return
	var estado := {
		"nivel": _nivel_de(j),
		"x": snappedf(j.global_position.x, 0.1),
		"y": snappedf(j.global_position.y, 0.1),
		"ex": j.scale.x,
	}
	var dibujo := _dibujo_de(j)
	if dibujo is AnimatedSprite2D:
		var a := dibujo as AnimatedSprite2D
		estado["anim"] = String(a.animation)
		estado["frame"] = a.frame
		estado["flip"] = a.flip_h
		estado["dx"] = a.scale.x
	elif dibujo is Sprite2D:
		var s := dibujo as Sprite2D
		estado["frame"] = s.frame
		estado["flip"] = s.flip_h
		estado["dx"] = s.scale.x
	enviar("_estado", estado)


# ---------- los otros jugadores ----------

func _mover_munecos(delta: float) -> void:
	var j := _buscar_jugador()
	var mi_nivel := _nivel_de(j) if j != null else ""
	for id in _estados.keys():
		_vistos[id] = float(_vistos.get(id, 0.0)) + delta
		var est: Dictionary = _estados[id]
		var en_mi_nivel := j != null and mi_nivel != "" and String(est.get("nivel", "")) == mi_nivel
		if not en_mi_nivel or _vistos[id] > SEGUNDOS_SIN_NOTICIAS:
			_quitar(id)
			continue
		var m = _munecos.get(id)
		# si cambiaste de nivel, el muñeco se vuelve a crear en el nivel nuevo
		if m == null or not is_instance_valid(m) or m.get_parent() != j.get_parent():
			_quitar(id)
			m = _crear_muneco(id, j)
			_munecos[id] = m
			m.global_position = Vector2(float(est.get("x", 0.0)), float(est.get("y", 0.0)))
		_aplicar(m, est, delta)


func _crear_muneco(id: int, j: Node2D) -> Node2D:
	var m := Node2D.new()
	m.name = "Jugador%d" % id
	m.z_index = j.z_index
	m.z_as_relative = j.z_as_relative
	var color: Color = jugadores.get(id, {}).get("color", Color.WHITE)
	m.modulate = Color.WHITE.lerp(color, 0.35)

	var alto := 16.0
	var dibujo := _dibujo_de(j)
	if dibujo != null:
		# copia del dibujo de tu personaje (sin scripts) en la misma posición relativa
		var copia := dibujo.duplicate(0) as Node2D
		copia.name = "Dibujo"
		m.add_child(copia)
		copia.transform = j.global_transform.affine_inverse() * dibujo.global_transform
		if copia is AnimatedSprite2D:
			(copia as AnimatedSprite2D).pause()  # el cuadro lo pone la red, no la animación
		if dibujo is Sprite2D:
			alto = (dibujo as Sprite2D).get_rect().size.y * absf(copia.scale.y)
		elif dibujo is AnimatedSprite2D:
			var a := dibujo as AnimatedSprite2D
			if a.sprite_frames and a.sprite_frames.get_frame_count(a.animation) > 0:
				var tex := a.sprite_frames.get_frame_texture(a.animation, 0)
				if tex:
					alto = tex.get_height() * absf(copia.scale.y)
	else:
		var cuadro := ColorRect.new()
		cuadro.color = color
		cuadro.size = Vector2(10, 16)
		cuadro.position = Vector2(-5, -16)
		m.add_child(cuadro)

	var etiqueta := Label.new()
	etiqueta.text = nombre_de(id)
	etiqueta.add_theme_font_size_override("font_size", 8)
	etiqueta.add_theme_color_override("font_color", color.lightened(0.3))
	etiqueta.add_theme_color_override("font_outline_color", Color.BLACK)
	etiqueta.add_theme_constant_override("outline_size", 3)
	etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiqueta.size = Vector2(80, 12)
	etiqueta.position = Vector2(-40, -alto - 12)
	etiqueta.pivot_offset = etiqueta.size / 2.0  # para darlo vuelta sobre su centro
	etiqueta.z_index = 50  # que no lo tapen las barras de vida
	m.add_child(etiqueta)
	m.set_meta("etiqueta", etiqueta)

	j.get_parent().add_child(m)
	return m


func _aplicar(m: Node2D, est: Dictionary, delta: float) -> void:
	var destino := Vector2(float(est.get("x", 0.0)), float(est.get("y", 0.0)))
	if m.global_position.distance_to(destino) > 300.0:
		m.global_position = destino  # muy lejos: aparece directo
	else:
		m.global_position = m.global_position.lerp(destino, minf(1.0, delta * 15.0))
	m.scale.x = absf(m.scale.x) * _signo(est.get("ex", 1.0))
	var etiqueta: Label = m.get_meta("etiqueta")
	etiqueta.scale.x = _signo(m.scale.x)  # que el nombre no se vea al revés

	var copia := m.get_node_or_null("Dibujo")
	if copia is AnimatedSprite2D:
		var a := copia as AnimatedSprite2D
		var anim := StringName(est.get("anim", a.animation))
		if a.sprite_frames and a.sprite_frames.has_animation(anim):
			if a.animation != anim:
				a.animation = anim
			a.frame = int(est.get("frame", 0))
		a.flip_h = bool(est.get("flip", false))
		a.scale.x = absf(a.scale.x) * _signo(est.get("dx", 1.0))
	elif copia is Sprite2D:
		var s := copia as Sprite2D
		var f := int(est.get("frame", 0))
		if f < s.hframes * s.vframes:
			s.frame = f
		s.flip_h = bool(est.get("flip", false))
		s.scale.x = absf(s.scale.x) * _signo(est.get("dx", 1.0))


func _signo(v: Variant) -> float:
	return -1.0 if float(v) < 0.0 else 1.0


func _quitar(id: int) -> void:
	var m = _munecos.get(id)
	if m != null and is_instance_valid(m):
		m.queue_free()
	_munecos.erase(id)


# ---------- pelear juntos ----------
# Cada criatura se identifica por su lugar en la lista "creatures" del nivel,
# que es igual para todos porque el nivel las crea siempre en el mismo orden.
# Se manda la vida como fracción de la máxima, por si cada uno juega en otra dificultad.

func _nivel_con_batallas(j: Node2D) -> Node:
	if j == null:
		return null
	var lvl := j.get_parent()
	if lvl == null or not ("creatures" in lvl) or not ("enc_on" in lvl):
		return null
	return lvl


func _vigilar_batallas() -> void:
	var j := _buscar_jugador()
	var lvl := _nivel_con_batallas(j)
	if lvl == null:
		return
	if lvl != _nivel_batalla:
		_nivel_batalla = lvl
		_vidas.clear()
		_en_batalla_antes = false
	var nivel := _nivel_de(j)
	var lista: Array = lvl.creatures
	for i in lista.size():
		var c = lista[i]
		if not is_instance_valid(c):
			continue
		var clave: int = c.get_instance_id()
		var vida := float(c.hp)
		var maxima := maxf(0.001, float(c.max_hp))
		if _vidas.has(clave) and vida < float(_vidas[clave]) - 0.001:
			# esta criatura recibió un golpe en mi pantalla: avisar a los demás
			enviar("_golpe", {"n": nivel, "i": i, "k": String(c.kind),
				"df": (float(_vidas[clave]) - vida) / maxima, "f": vida / maxima})
		_vidas[clave] = vida

	var en_batalla := bool(lvl.enc_on) and not bool(lvl.busy)
	if en_batalla and not _en_batalla_antes:
		var r: Rect2 = lvl.enc_rect
		var cuales := []
		for c in lvl.enc_enemies:
			cuales.append(lista.find(c))
		enviar("_batalla", {"n": nivel, "i": cuales, "r": [r.position.x, r.position.y, r.size.x, r.size.y]})
	_en_batalla_antes = en_batalla

	# entrar a una batalla que te avisaron mientras estabas ocupado
	if not _batalla_pendiente.is_empty():
		if Time.get_ticks_msec() / 1000.0 - _pendiente_desde > 30.0 or bool(lvl.enc_on):
			_batalla_pendiente = {}
		elif not bool(lvl.busy):
			var d := _batalla_pendiente
			_batalla_pendiente = {}
			_recibir_batalla(d)


func _recibir_golpe(de: int, d: Dictionary) -> void:
	var j := _buscar_jugador()
	var lvl := _nivel_con_batallas(j)
	if lvl == null or String(d.get("n", "")) != _nivel_de(j):
		return
	var lista: Array = lvl.creatures
	var i := int(d.get("i", -1))
	if i < 0 or i >= lista.size():
		return
	var c = lista[i]
	if not is_instance_valid(c) or c.dead or String(c.kind) != String(d.get("k", "")):
		return
	var maxima := float(c.max_hp)
	var objetivo := minf(float(c.hp) - float(d.get("df", 0.0)) * maxima, float(d.get("f", 1.0)) * maxima)
	var dano := float(c.hp) - objetivo
	if dano <= 0.0:
		return
	# take_hit hace todo lo del juego: animación, fases del jefe, barra de vida y muerte.
	# Con dirección 0 no hay empujón ni bloqueos de frente.
	c.take_hit(dano, 0.0, false)
	if not c.dead and float(c.hp) > objetivo:
		c.hp = objetivo
		if objetivo <= 0.0:
			c.take_hit(1.0, 0.0, false)
	_vidas[c.get_instance_id()] = float(c.hp)
	# número de daño con el color del compañero
	if lvl.get("vfx") and lvl.vfx.has_method("number") and lvl.has_method("num"):
		var color: Color = jugadores.get(de, {}).get("color", Color.WHITE)
		lvl.vfx.number(c.position + Vector2(0, -24), lvl.num(dano), color)


func _recibir_batalla(d: Dictionary) -> void:
	var j := _buscar_jugador()
	var lvl := _nivel_con_batallas(j)
	if lvl == null or String(d.get("n", "")) != _nivel_de(j):
		return
	if bool(lvl.enc_on) or not bool(lvl.get("combat")):
		return
	if bool(lvl.busy):
		_batalla_pendiente = d  # cuando termine lo que está haciendo, entra
		_pendiente_desde = Time.get_ticks_msec() / 1000.0
		return
	var a: Array = d.get("r", [])
	if a.size() != 4:
		return
	var r := Rect2(float(a[0]), float(a[1]), float(a[2]), float(a[3]))
	var p := j.global_position
	if absf(p.x - r.get_center().x) > r.size.x / 2.0 + DISTANCIA_PARA_UNIRSE or absf(p.y - r.get_center().y) > 160.0:
		return  # está lejos: sigue con lo suyo (igual comparte los golpes)
	var lista: Array = lvl.creatures
	for i in d.get("i", []):
		var k := int(i)
		if k >= 0 and k < lista.size() and is_instance_valid(lista[k]) and not lista[k].dead:
			lvl.start_encounter(lista[k], 0.0, {"rect": r})
			return

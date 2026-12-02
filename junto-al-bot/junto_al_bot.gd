extends Node
## Compañero bot: un segundo personaje manejado por el bot, como si fuera otro jugador.
##
## Autoload "JuntoAlBot".
## - Menú principal: "COMPAÑERO BOT: SÍ / NO". Con SÍ, en toda la historia te acompaña:
##   te sigue por los niveles, entra a las batallas con vos y pelea a tu lado.
## - Menú de Batallas: "MODO: BOT SOLO / TÚ + BOT". Con TÚ + BOT jugás vos y el bot
##   pelea a tu lado (con BOT SOLO, como siempre, el bot maneja a tu personaje).
## Las dos opciones se cambian tocándolas, con clic o con C / L1 (bloquear), y quedan guardadas.

const ARCHIVO := "user://junto_al_bot.cfg"
const SCRIPT_MENU := "scripts/menu.gd"
const SCRIPT_BATALLAS := "scripts/batallas.gd"
const SCRIPT_ARENA := "scripts/nivel/arena.gd"
const ACCIONES := ["mover_izq", "mover_der", "saltar", "golpe", "bloquear", "esquivar", "mover_abajo", "especial"]
const COLOR_COMPANERO := Color(0.72, 1.0, 0.78)

var junto := false:     # Batallas: TÚ + BOT
	set(v):
		junto = v
		_guardar()
		_pintar()
var historia := false:  # Historia: compañero bot
	set(v):
		historia = v
		_guardar()
		_pintar()

var _boton: Label         # la opción que se ve en el menú actual
var _boton_es_historia := false
var _escena_lista: Node
var _arena_junto: Node
var _cargando := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 100  # después de la arena, para corregir su cartel
	var cfg := ConfigFile.new()
	if cfg.load(ARCHIVO) == OK:
		_cargando = true
		junto = bool(cfg.get_value("batallas", "junto", false))
		historia = bool(cfg.get_value("historia", "companero", false))
		_cargando = false


func _guardar() -> void:
	if _cargando:
		return
	var cfg := ConfigFile.new()
	cfg.set_value("batallas", "junto", junto)
	cfg.set_value("historia", "companero", historia)
	cfg.save(ARCHIVO)


func _process(_delta: float) -> void:
	var cs := get_tree().current_scene
	# en la arena con compañero, el cartel de arriba dice "TÚ + BOT"
	if cs != null and cs == _arena_junto and cs.get("panel") is Label:
		var cartel: Label = cs.panel
		if cartel.text.begins_with("BOT x2 de ti"):
			cartel.text = cartel.text.replace("BOT x2 de ti", "TÚ + BOT")
	if cs == null or cs == _escena_lista:
		return
	var ruta := _ruta_script(cs)
	if ruta.ends_with(SCRIPT_MENU):
		if cs.is_node_ready():
			_poner_boton(cs, true)
			_escena_lista = cs
	elif ruta.ends_with(SCRIPT_BATALLAS):
		if cs.is_node_ready():
			_poner_boton(cs, false)
			_escena_lista = cs
	elif ruta.ends_with(SCRIPT_ARENA):
		if not junto:
			_escena_lista = cs
		elif cs.get("bot") != null and cs.get("player") != null:
			_poner_en_arena(cs)
			_escena_lista = cs
	elif _es_nivel(cs):
		if not historia:
			_escena_lista = cs
		elif cs.get("player") != null and (cs.player as Node).is_inside_tree():
			_poner_en_historia(cs)
			_escena_lista = cs
	else:
		_escena_lista = cs


func _unhandled_input(event: InputEvent) -> void:
	if _boton == null or not is_instance_valid(_boton) or not _boton.is_inside_tree():
		return
	if event.is_action_pressed("bloquear") and not event.is_echo():
		_cambiar()
		get_viewport().set_input_as_handled()


func _ruta_script(n: Node) -> String:
	var s: Script = n.get_script()
	return s.resource_path if s else ""


func _es_nivel(n: Node) -> bool:
	return "creatures" in n and "enc_on" in n and "player" in n


# ---------- opciones en los menús ----------

func _poner_boton(menu: Node, es_historia: bool) -> void:
	_boton_es_historia = es_historia
	var pos := Vector2(276, 316) if es_historia else Vector2(470, 276)
	if menu.has_method("_lbl"):
		_boton = menu._lbl("", 12, Color("fff6dc"), pos)
	else:
		_boton = Label.new()
		_boton.position = pos
		if es_historia and ResourceLoader.exists("res://fonts/pixel_font.fnt"):
			_boton.add_theme_font_override("font", load("res://fonts/pixel_font.fnt"))
			_boton.add_theme_font_size_override("font_size", 12)
		menu.add_child(_boton)
	_boton.size = Vector2(300, 16) if es_historia else Vector2(160, 18)
	if es_historia:
		_boton.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_boton.mouse_filter = Control.MOUSE_FILTER_STOP
	_boton.set_meta("ma_tocable", true)  # Arreglos no le saca los toques
	_boton.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed:
			_cambiar())
	_pintar()


func _cambiar() -> void:
	if _boton_es_historia:
		historia = not historia
	else:
		junto = not junto


func _pintar() -> void:
	if _boton == null or not is_instance_valid(_boton):
		return
	var ayuda := "(toca)" if DisplayServer.is_touchscreen_available() else "(C)"
	var activo := historia if _boton_es_historia else junto
	if _boton_es_historia:
		_boton.text = ("compañero bot: SÍ  " if historia else "compañero bot: no  ") + ayuda
	else:
		_boton.text = ("MODO: TÚ + BOT  " if junto else "MODO: BOT SOLO  ") + ayuda
	_boton.add_theme_color_override("font_color", Color("7ee08a") if activo else Color("ffe066") if not _boton_es_historia else Color("8a8a98"))


# ---------- el compañero ----------

func _crear_companero(nivel: Node) -> CharacterBody2D:
	var jugador: Node2D = nivel.player
	var companero := CharacterBody2D.new()
	companero.set_script(load("res://junto-al-bot/aliado_bot.gd"))
	companero.name = "CompaneroBot"
	companero.position = jugador.position + Vector2(-20, 0)
	companero.z_index = jugador.z_index
	# lo mismo que el nivel le da a tu personaje: poder pelear, habilidades y estadísticas
	for prop in ["combat", "can_attack", "can_double_jump", "can_down", "can_wall", "air_dash", "dash_time", "st", "arma"]:
		var v = jugador.get(prop)
		if v != null:
			companero.set(prop, v)
	nivel.add_child(companero)
	companero.collision_layer = 0  # no te empuja; sí choca con el piso y las paredes
	companero.collision_mask = 1
	companero.modulate = COLOR_COMPANERO

	var nombre := Label.new()
	nombre.text = "BOT"
	nombre.add_theme_font_size_override("font_size", 8)
	nombre.add_theme_color_override("font_color", COLOR_COMPANERO)
	nombre.add_theme_color_override("font_outline_color", Color.BLACK)
	nombre.add_theme_constant_override("outline_size", 3)
	nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nombre.size = Vector2(40, 12)
	nombre.position = Vector2(-20, -42)
	nombre.z_index = 50
	companero.add_child(nombre)

	var cerebro: Node = load("res://junto-al-bot/bot_aliado.gd").new()
	companero.add_child(cerebro)
	cerebro.set_physics_process(false)  # piensa cuando el compañero se lo pide
	cerebro.setup(nivel, companero)
	companero.cerebro = cerebro
	return companero


# Historia: te sigue y pelea con vos. El nivel no se entera (su "bot" sigue vacío),
# así que tus estadísticas, la magia y los esquives siguen siendo tuyos.
func _poner_en_historia(nivel: Node) -> void:
	if nivel.has_node("CompaneroBot"):
		return
	var companero := _crear_companero(nivel)
	companero.seguir_a = nivel.player


# Batallas con TÚ + BOT: el bot de siempre deja de manejar a tu personaje
# y maneja al compañero.
func _poner_en_arena(arena: Node) -> void:
	var viejo: Node = arena.bot
	viejo.set_physics_process(false)
	viejo.queue_free()
	for a in ACCIONES:
		if InputMap.has_action(a):
			Input.action_release(a)
	var companero := _crear_companero(arena)
	companero.position = (arena.player as Node2D).position + Vector2(28, 0)
	# la arena usa "bot" para el cartel de arriba y el resumen final
	arena.bot = companero.cerebro
	_arena_junto = arena

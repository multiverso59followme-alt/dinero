extends Node
## "TÚ + BOT" en Batallas: jugás vos y el bot pelea a tu lado con su propio personaje.
##
## Autoload "JuntoAlBot". Agrega al menú de Batallas la opción
##   MODO: BOT SOLO   (como siempre: el bot maneja a tu personaje)
##   MODO: TÚ + BOT   (vos manejás a tu personaje y el bot a un compañero)
## Se cambia tocándola, con clic o con C / L1 (bloquear). Queda guardada.

const ARCHIVO := "user://junto_al_bot.cfg"
const SCRIPT_MENU := "scripts/batallas.gd"
const SCRIPT_ARENA := "scripts/nivel/arena.gd"
const ACCIONES := ["mover_izq", "mover_der", "saltar", "golpe", "bloquear", "esquivar", "mover_abajo", "especial"]
const COLOR_COMPANERO := Color(0.72, 1.0, 0.78)

var junto := false:
	set(v):
		junto = v
		var cfg := ConfigFile.new()
		cfg.set_value("batallas", "junto", junto)
		cfg.save(ARCHIVO)
		_pintar()

var _boton: Label
var _escena_lista: Node


var _arena_junto: Node


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 100  # después de la arena, para corregir su cartel
	var cfg := ConfigFile.new()
	if cfg.load(ARCHIVO) == OK:
		junto = bool(cfg.get_value("batallas", "junto", false))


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
			_poner_boton(cs)
			_escena_lista = cs
	elif ruta.ends_with(SCRIPT_ARENA):
		if junto and cs.get("bot") != null and cs.get("player") != null:
			_poner_companero(cs)
			_escena_lista = cs
	else:
		_escena_lista = cs


func _unhandled_input(event: InputEvent) -> void:
	if _boton == null or not is_instance_valid(_boton) or not _boton.is_inside_tree():
		return
	if event.is_action_pressed("bloquear") and not event.is_echo():
		junto = not junto
		get_viewport().set_input_as_handled()


func _ruta_script(n: Node) -> String:
	var s: Script = n.get_script()
	return s.resource_path if s else ""


# ---------- menú de Batallas ----------

func _poner_boton(menu: Node) -> void:
	if menu.has_method("_lbl"):
		_boton = menu._lbl("", 12, Color("fff6dc"), Vector2(470, 276))
	else:
		_boton = Label.new()
		_boton.position = Vector2(470, 276)
		menu.add_child(_boton)
	_boton.size = Vector2(160, 18)
	_boton.mouse_filter = Control.MOUSE_FILTER_STOP
	_boton.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed:
			junto = not junto)
	_pintar()


func _pintar() -> void:
	if _boton == null or not is_instance_valid(_boton):
		return
	var ayuda := "(toca)" if DisplayServer.is_touchscreen_available() else "(C)"
	_boton.text = ("MODO: TÚ + BOT  " if junto else "MODO: BOT SOLO  ") + ayuda
	_boton.add_theme_color_override("font_color", Color("7ee08a") if junto else Color("ffe066"))


# ---------- arena ----------

func _poner_companero(arena: Node) -> void:
	# el bot de siempre deja de manejar a tu personaje
	var viejo: Node = arena.bot
	viejo.set_physics_process(false)
	viejo.queue_free()
	for a in ACCIONES:
		if InputMap.has_action(a):
			Input.action_release(a)

	var jugador: Node2D = arena.player
	var companero := CharacterBody2D.new()
	companero.set_script(load("res://junto-al-bot/aliado_bot.gd"))
	companero.name = "CompaneroBot"
	companero.position = jugador.position + Vector2(28, 0)
	companero.z_index = jugador.z_index
	# lo mismo que el nivel le da a tu personaje: poder pelear, habilidades y estadísticas
	for prop in ["combat", "can_attack", "can_double_jump", "can_down", "can_wall", "air_dash", "dash_time", "st", "arma"]:
		var v = jugador.get(prop)
		if v != null:
			companero.set(prop, v)
	arena.add_child(companero)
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
	cerebro.setup(arena, companero)
	companero.cerebro = cerebro
	# la arena usa "bot" para el cartel de arriba y el resumen final
	arena.bot = cerebro
	_arena_junto = arena

extends Node
## Control de PS4 (sirve para cualquier mando con mapeo estándar: PS5, Xbox, etc.).
##
## Instalar como autoload con el nombre "MandoPS4".
## Al arrancar, agrega los botones del mando a las mismas acciones que ya usan
## las teclas del juego. Así el mando hace exactamente lo mismo que el teclado,
## sin entradas duplicadas en los menús.
##
## Si una acción ya tiene botones de mando puestos en el proyecto, no se toca.
## Si una tecla no pertenece a ninguna acción, el botón se convierte en esa tecla.
##
##   ✕ saltar · □ golpe/hablar · ○ o R1 esquivar · L1 bloquear · △ puño
##   R2 disparar · L2 respirar · Options pausa · cruceta y stick izquierdo para moverse

const BOTONES := {
	JOY_BUTTON_A: KEY_SPACE,               # ✕
	JOY_BUTTON_X: KEY_X,                   # □
	JOY_BUTTON_B: KEY_SHIFT,               # ○
	JOY_BUTTON_RIGHT_SHOULDER: KEY_SHIFT,  # R1
	JOY_BUTTON_LEFT_SHOULDER: KEY_C,       # L1
	JOY_BUTTON_Y: KEY_V,                   # △
	JOY_BUTTON_START: KEY_ESCAPE,          # Options
	JOY_BUTTON_DPAD_UP: KEY_UP,
	JOY_BUTTON_DPAD_DOWN: KEY_DOWN,
	JOY_BUTTON_DPAD_LEFT: KEY_LEFT,
	JOY_BUTTON_DPAD_RIGHT: KEY_RIGHT,
}
const GATILLOS := {
	JOY_AXIS_TRIGGER_RIGHT: KEY_F,  # R2
	JOY_AXIS_TRIGGER_LEFT: KEY_R,   # L2
}
## [eje, sentido, tecla, umbral]: arriba pide más recorrido para no saltar sin querer
const STICK := [
	[JOY_AXIS_LEFT_X, -1.0, KEY_LEFT, 0.5],
	[JOY_AXIS_LEFT_X, 1.0, KEY_RIGHT, 0.5],
	[JOY_AXIS_LEFT_Y, -1.0, KEY_UP, 0.75],
	[JOY_AXIS_LEFT_Y, 1.0, KEY_DOWN, 0.6],
]

var _con_mando_propio := {}  # acciones que ya traían botones de mando
var _sin_accion := {}        # teclas que no están en ninguna acción
var _fuentes := {}           # tecla -> {fuente: true} (solo para las teclas sin acción)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for accion in InputMap.get_actions():
		for e in InputMap.action_get_events(accion):
			if e is InputEventJoypadButton or e is InputEventJoypadMotion:
				_con_mando_propio[accion] = true
				break

	for boton in BOTONES:
		var ev := InputEventJoypadButton.new()
		ev.device = -1  # todos los mandos
		ev.button_index = boton
		_agregar(int(BOTONES[boton]), ev)
	for eje in GATILLOS:
		var ev := InputEventJoypadMotion.new()
		ev.device = -1
		ev.axis = eje
		ev.axis_value = 1.0
		_agregar(int(GATILLOS[eje]), ev)
	for s in STICK:
		var ev := InputEventJoypadMotion.new()
		ev.device = -1
		ev.axis = s[0]
		ev.axis_value = s[1]
		_agregar(int(s[2]), ev)


func _agregar(tecla: int, ev: InputEvent) -> void:
	var encontrada := false
	for accion in InputMap.get_actions():
		if not _accion_tiene_tecla(accion, tecla):
			continue
		encontrada = true
		# Las acciones de Godot (ui_*) ya traen el mando de fábrica.
		if String(accion).begins_with("ui_") or _con_mando_propio.has(accion):
			continue
		InputMap.action_add_event(accion, ev)
	if not encontrada:
		_sin_accion[tecla] = true


func _accion_tiene_tecla(accion: StringName, tecla: int) -> bool:
	for e in InputMap.action_get_events(accion):
		if e is InputEventKey:
			var k := e as InputEventKey
			if k.keycode == tecla or k.physical_keycode == tecla:
				return true
	return false


# ---------- teclas que no están en ninguna acción ----------

func _input(event: InputEvent) -> void:
	if _sin_accion.is_empty():
		return
	if event is InputEventJoypadButton:
		var b := event as InputEventJoypadButton
		if BOTONES.has(b.button_index):
			_poner("b%d" % b.button_index, int(BOTONES[b.button_index]), b.pressed)
	elif event is InputEventJoypadMotion:
		var m := event as InputEventJoypadMotion
		if GATILLOS.has(m.axis):
			_poner("g%d" % m.axis, int(GATILLOS[m.axis]), m.axis_value > 0.5)
		for s in STICK:
			if s[0] == m.axis:
				_poner("s%d%d" % [m.axis, int(s[1])], int(s[2]), m.axis_value * float(s[1]) > float(s[3]))


func _poner(fuente: String, tecla: int, apretada: bool) -> void:
	if not _sin_accion.has(tecla):
		return
	var activas: Dictionary = _fuentes.get(tecla, {})
	var antes := not activas.is_empty()
	if apretada:
		activas[fuente] = true
	else:
		activas.erase(fuente)
	_fuentes[tecla] = activas
	var ahora := not activas.is_empty()
	if antes == ahora:
		return
	var ev := InputEventKey.new()
	ev.keycode = tecla as Key
	ev.physical_keycode = tecla as Key
	ev.key_label = tecla as Key
	ev.pressed = ahora
	ev.shift_pressed = ahora and tecla == KEY_SHIFT
	Input.parse_input_event(ev)

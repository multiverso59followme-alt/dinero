extends CanvasLayer
## Controles táctiles en pantalla (cruceta + botones), iguales a los del launcher web.
##
## Instalar como autoload con el nombre "ControlesTactiles".
## Simulan las mismas teclas que usa el juego con el teclado, así que no hace
## falta cambiar el mapa de entradas: si el juego funciona con teclado, funciona con esto.
##
## Desde el menú de opciones se puede cambiar:
##   ControlesTactiles.modo = "launcher"   # estos controles
##   ControlesTactiles.modo = "juego"      # ninguno de estos (para usar los táctiles propios del juego)
##   ControlesTactiles.modo = "apagado"    # ningún control táctil
##   ControlesTactiles.opacidad = 0.7      # de 0.2 a 1.0
## Los ajustes se guardan solos.

signal ajustes_cambiados

const ARCHIVO_AJUSTES := "user://controles_tactiles.cfg"
## Ponelo en true para ver y probar los botones en la PC con el mouse
## (activá también "Emulate Touch From Mouse" en la configuración del proyecto).
## Volvelo a false antes de exportar.
const PROBAR_EN_PC := false
## Fuente del juego para los textos de los botones (si no existe, usa la de Godot).
const RUTA_FUENTE := "res://fonts/pixel_font.fnt"

## Las medidas están pensadas para una pantalla de 400 de alto
## y se escalan al tamaño real.
const ALTO_BASE := 400.0

## "der": distancia al borde derecho · "abajo"/"arriba": distancia a ese borde · "d": diámetro
const BOTONES := [
	{"tecla": KEY_ESCAPE, "texto": "II",            "der": 16,  "arriba": 12, "d": 52},
	{"tecla": KEY_SPACE,  "texto": "SALTAR",        "der": 96,  "abajo": 20,  "d": 76},
	{"tecla": KEY_X,      "texto": "GOLPE\nHABLAR", "der": 180, "abajo": 70,  "d": 64},
	{"tecla": KEY_SHIFT,  "texto": "ESQUIVAR",      "der": 16,  "abajo": 84,  "d": 64},
	{"tecla": KEY_C,      "texto": "BLOQ.",         "der": 100, "abajo": 118, "d": 64},
	{"tecla": KEY_V,      "texto": "PUÑO",          "der": 28,  "abajo": 170, "d": 56},
	{"tecla": KEY_F,      "texto": "DISPARAR",      "der": 262, "abajo": 24,  "d": 60},
	{"tecla": KEY_R,      "texto": "RESPIRAR",      "der": 184, "abajo": 158, "d": 56},
]
const CRUCETA := {"izq": 24, "abajo": 24, "d": 150, "lado": 46, "borde": 6}
const DIRECCIONES := {"u": KEY_UP, "d": KEY_DOWN, "l": KEY_LEFT, "r": KEY_RIGHT}
const VECTORES := {"u": Vector2.UP, "d": Vector2.DOWN, "l": Vector2.LEFT, "r": Vector2.RIGHT}

const COLOR_RELLENO := Color(1, 1, 1, 0.14)
const COLOR_BORDE := Color(1, 1, 1, 0.35)
const COLOR_APRETADO := Color(0.184, 0.702, 0.651, 0.55)
const COLOR_TEXTO := Color(1, 1, 1, 0.95)
const COLOR_CRUCETA := Color(1, 1, 1, 0.08)
const COLOR_CRUCETA_BORDE := Color(1, 1, 1, 0.25)

var modo: String = "launcher":
	set(valor):
		modo = valor
		_guardar()
		_actualizar_visibilidad()
		ajustes_cambiados.emit()

var opacidad: float = 0.7:
	set(valor):
		opacidad = clampf(valor, 0.2, 1.0)
		if _lienzo:
			_lienzo.modulate.a = opacidad
		_guardar()
		ajustes_cambiados.emit()

var _lienzo: Control
var _fuente: Font
var _cargando := false
var _oculto_por_mando := false

var _dedos := {}      # índice del dedo -> índice del botón (-1 = cruceta)
var _apretados := {}  # índice del botón -> cuántos dedos lo aprietan
var _dirs := {}       # direcciones de la cruceta apretadas ("u", "d", "l", "r")
var _cuenta := {}     # tecla -> cuántas fuentes la mantienen apretada

var _escala := 1.0
var _centros: Array[Vector2] = []
var _radios: Array[float] = []
var _cruceta_centro := Vector2.ZERO
var _cruceta_radio := 0.0
var _caja_normal := StyleBoxFlat.new()
var _caja_apretada := StyleBoxFlat.new()


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS  # que la pausa no congele los botones

	_fuente = ThemeDB.fallback_font
	if ResourceLoader.exists(RUTA_FUENTE):
		var f := load(RUTA_FUENTE)
		if f is Font:
			_fuente = f

	_caja_normal.bg_color = COLOR_RELLENO
	_caja_apretada.bg_color = COLOR_APRETADO

	_lienzo = Control.new()
	_lienzo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lienzo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lienzo.draw.connect(_dibujar)
	_lienzo.resized.connect(_calcular_posiciones)
	add_child(_lienzo)

	_cargar()
	_lienzo.modulate.a = opacidad
	_calcular_posiciones()
	_actualizar_visibilidad()


# ---------- entrada ----------

func _input(event: InputEvent) -> void:
	# Al usar el mando, los botones táctiles se esconden; vuelven al tocar la pantalla.
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		var usado := false
		if event is InputEventJoypadButton:
			usado = (event as InputEventJoypadButton).pressed
		else:
			usado = absf((event as InputEventJoypadMotion).axis_value) > 0.5
		if usado and visible:
			_oculto_por_mando = true
			_actualizar_visibilidad()
		return

	if not (event is InputEventScreenTouch or event is InputEventScreenDrag):
		return
	if modo != "launcher" or not _hay_tactil():
		return

	if _oculto_por_mando:
		if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
			_oculto_por_mando = false
			_actualizar_visibilidad()
		return

	var pos: Vector2 = _lienzo.make_input_local(event).get("position")

	if event is InputEventScreenTouch:
		var toque := event as InputEventScreenTouch
		if toque.pressed:
			var i := _boton_en(pos)
			if i == -2:
				return  # tocó fuera de los botones: se lo dejamos al juego
			_dedos[toque.index] = i
			if i == -1:
				_mover_cruceta(pos)
			else:
				_apretados[i] = int(_apretados.get(i, 0)) + 1
				_apretar(int(BOTONES[i]["tecla"]))
				_lienzo.queue_redraw()
			get_viewport().set_input_as_handled()
		elif _dedos.has(toque.index):
			_soltar_dedo(toque.index)
			get_viewport().set_input_as_handled()
	else:
		var arrastre := event as InputEventScreenDrag
		# Un botón apretado sigue apretado aunque el dedo se corra;
		# en la cruceta, deslizar el dedo cambia la dirección.
		if int(_dedos.get(arrastre.index, -2)) == -1:
			_mover_cruceta(pos)
			get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_soltar_todo()


func _boton_en(pos: Vector2) -> int:
	if pos.distance_to(_cruceta_centro) <= _cruceta_radio * 1.1:
		return -1
	var mejor := -2
	var mejor_dist := INF
	for i in _centros.size():
		var dist := pos.distance_to(_centros[i]) / _radios[i]
		if dist <= 1.15 and dist < mejor_dist:
			mejor = i
			mejor_dist = dist
	return mejor


func _mover_cruceta(pos: Vector2) -> void:
	var v := pos - _cruceta_centro
	var nuevas := {}
	if v.length() > _cruceta_radio * 0.24:
		var a := rad_to_deg(atan2(v.y, v.x))  # 0 = derecha, 90 = abajo
		if a > -67.5 and a < 67.5:
			nuevas["r"] = true
		if a > 112.5 or a < -112.5:
			nuevas["l"] = true
		if a > 22.5 and a < 157.5:
			nuevas["d"] = true
		if a < -67.5 and a > -112.5:
			nuevas = {"u": true}  # arriba = saltar: solo casi vertical
	_poner_direcciones(nuevas)


func _poner_direcciones(nuevas: Dictionary) -> void:
	for d in _dirs:
		if not nuevas.has(d):
			_soltar(int(DIRECCIONES[d]))
	for d in nuevas:
		if not _dirs.has(d):
			_apretar(int(DIRECCIONES[d]))
	_dirs = nuevas
	if _lienzo:
		_lienzo.queue_redraw()


func _soltar_dedo(indice: int) -> void:
	var i := int(_dedos[indice])
	_dedos.erase(indice)
	if i == -1:
		_poner_direcciones({})
		return
	_apretados[i] = int(_apretados.get(i, 1)) - 1
	if _apretados[i] <= 0:
		_apretados.erase(i)
	_soltar(int(BOTONES[i]["tecla"]))
	if _lienzo:
		_lienzo.queue_redraw()


func _soltar_todo() -> void:
	for indice in _dedos.keys():
		_soltar_dedo(indice)


# ---------- teclas simuladas ----------

func _apretar(tecla: int) -> void:
	_cuenta[tecla] = int(_cuenta.get(tecla, 0)) + 1
	if _cuenta[tecla] == 1:
		_enviar_tecla(tecla, true)


func _soltar(tecla: int) -> void:
	if int(_cuenta.get(tecla, 0)) <= 0:
		return
	_cuenta[tecla] -= 1
	if _cuenta[tecla] == 0:
		_enviar_tecla(tecla, false)


func _enviar_tecla(tecla: int, apretada: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = tecla as Key
	ev.physical_keycode = tecla as Key
	ev.key_label = tecla as Key
	ev.pressed = apretada
	ev.shift_pressed = apretada and tecla == KEY_SHIFT
	Input.parse_input_event(ev)


# ---------- dibujo ----------

func _calcular_posiciones() -> void:
	var tam := _lienzo.size
	if tam.y <= 0.0:
		return
	_escala = tam.y / ALTO_BASE
	_centros.clear()
	_radios.clear()
	for b in BOTONES:
		var r := float(b["d"]) * _escala / 2.0
		var x := tam.x - float(b["der"]) * _escala - r
		var y: float
		if b.has("arriba"):
			y = float(b["arriba"]) * _escala + r
		else:
			y = tam.y - float(b["abajo"]) * _escala - r
		_centros.append(Vector2(x, y))
		_radios.append(r)
	_cruceta_radio = float(CRUCETA["d"]) * _escala / 2.0
	_cruceta_centro = Vector2(
		float(CRUCETA["izq"]) * _escala + _cruceta_radio,
		tam.y - float(CRUCETA["abajo"]) * _escala - _cruceta_radio)
	var esquina := roundi(10.0 * _escala)
	_caja_normal.set_corner_radius_all(esquina)
	_caja_apretada.set_corner_radius_all(esquina)
	_lienzo.queue_redraw()


func _dibujar() -> void:
	var grosor := maxf(1.0, 2.0 * _escala)

	# cruceta
	_lienzo.draw_circle(_cruceta_centro, _cruceta_radio, COLOR_CRUCETA)
	_lienzo.draw_arc(_cruceta_centro, _cruceta_radio, 0.0, TAU, 64, COLOR_CRUCETA_BORDE, grosor, true)
	var lado := float(CRUCETA["lado"]) * _escala
	var distancia := _cruceta_radio - float(CRUCETA["borde"]) * _escala - lado / 2.0
	for d in DIRECCIONES:
		var centro: Vector2 = _cruceta_centro + VECTORES[d] * distancia
		var caja := _caja_apretada if _dirs.has(d) else _caja_normal
		caja.draw(_lienzo.get_canvas_item(), Rect2(centro - Vector2(lado, lado) / 2.0, Vector2(lado, lado)))

	# botones
	var tam_letra := maxi(8, roundi(12.0 * _escala))
	var alto_linea := _fuente.get_height(tam_letra)
	var subida := _fuente.get_ascent(tam_letra)
	for i in BOTONES.size():
		var c := _centros[i]
		var r := _radios[i]
		_lienzo.draw_circle(c, r, COLOR_APRETADO if _apretados.has(i) else COLOR_RELLENO)
		_lienzo.draw_arc(c, r, 0.0, TAU, 48, COLOR_BORDE, grosor, true)
		var lineas := String(BOTONES[i]["texto"]).split("\n")
		var y0 := c.y - alto_linea * lineas.size() / 2.0 + subida
		for j in lineas.size():
			_lienzo.draw_string(_fuente, Vector2(c.x - r, y0 + j * alto_linea), lineas[j],
				HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, tam_letra, COLOR_TEXTO)


# ---------- ajustes ----------

func _actualizar_visibilidad() -> void:
	if _lienzo == null:
		return
	visible = modo == "launcher" and _hay_tactil() and not _oculto_por_mando
	if not visible:
		_soltar_todo()


func _hay_tactil() -> bool:
	return PROBAR_EN_PC or DisplayServer.is_touchscreen_available()


func _cargar() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(ARCHIVO_AJUSTES) != OK:
		return
	_cargando = true
	modo = String(cfg.get_value("tactil", "modo", modo))
	opacidad = float(cfg.get_value("tactil", "opacidad", opacidad))
	_cargando = false


func _guardar() -> void:
	if _cargando or _lienzo == null:
		return
	var cfg := ConfigFile.new()
	cfg.set_value("tactil", "modo", modo)
	cfg.set_value("tactil", "opacidad", opacidad)
	cfg.save(ARCHIVO_AJUSTES)

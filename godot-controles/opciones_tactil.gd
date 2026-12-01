extends VBoxContainer
## Selector del táctil para el menú de opciones, como el del launcher:
##   Táctil: [Launcher] [Del juego] [No]
##   Opacidad: ----o----
##
## Uso: agregá un nodo VBoxContainer a tu escena de opciones y ponele este script.
## Necesita el autoload "ControlesTactiles".

const MODOS := [["launcher", "Launcher"], ["juego", "Del juego"], ["apagado", "No"]]

var _botones := {}
var _deslizador: HSlider


func _ready() -> void:
	var ct := get_node_or_null("/root/ControlesTactiles")
	if ct == null:
		push_warning("Falta el autoload ControlesTactiles")
		return

	var fila_modo := HBoxContainer.new()
	add_child(fila_modo)
	var etiqueta := Label.new()
	etiqueta.text = "Táctil:"
	fila_modo.add_child(etiqueta)
	var grupo := ButtonGroup.new()
	for m in MODOS:
		var b := Button.new()
		b.text = m[1]
		b.toggle_mode = true
		b.button_group = grupo
		b.button_pressed = ct.modo == m[0]
		b.pressed.connect(func() -> void: ct.modo = m[0])
		fila_modo.add_child(b)
		_botones[m[0]] = b

	var fila_opacidad := HBoxContainer.new()
	add_child(fila_opacidad)
	var etiqueta2 := Label.new()
	etiqueta2.text = "Opacidad"
	fila_opacidad.add_child(etiqueta2)
	_deslizador = HSlider.new()
	_deslizador.min_value = 20
	_deslizador.max_value = 100
	_deslizador.step = 5
	_deslizador.custom_minimum_size.x = 160
	_deslizador.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_deslizador.value = ct.opacidad * 100.0
	_deslizador.value_changed.connect(func(v: float) -> void: ct.opacidad = v / 100.0)
	fila_opacidad.add_child(_deslizador)

	# si el modo cambia desde otro lado, que el selector lo muestre
	ct.ajustes_cambiados.connect(_refrescar.bind(ct))


func _refrescar(ct: Node) -> void:
	if _botones.has(ct.modo):
		_botones[ct.modo].set_pressed_no_signal(true)
	_deslizador.set_value_no_signal(ct.opacidad * 100.0)

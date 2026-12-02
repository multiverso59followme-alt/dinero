extends Node
## Arreglos para la versión web, sin tocar el proyecto. Autoload "Arreglos".
##
## Menú principal: al arrancar pone una capa negra (boot_layer) que se desvanece y se borra.
## En celulares lentos la animación termina antes del "await tw.finished" de _boot(),
## ese await nunca vuelve y la capa queda invisible encima de todo, comiéndose
## los toques y los clics. Si el menú ya está listo y la capa sigue, la escondemos.
##
## Arreglo en el proyecto (menu.gd, _boot):
##   black.mouse_filter = Control.MOUSE_FILTER_IGNORE
##   ...
##   if tw.is_running():
##       await tw.finished
##
## Además, el menú lee los toques y clics en _unhandled_input, pero la ventana "menu.exe"
## y otros fondos son Controls que se quedan con el clic (mouse_filter STOP o PASS), así que
## nunca le llegan. Acá se pasan a IGNORE. En el proyecto: poner
##   mouse_filter = Control.MOUSE_FILTER_IGNORE
## al propio menú (el nodo raíz) y a los Control y ColorRect que crea menu.gd (win, body, fondos).

const SCRIPT_MENU := "scripts/menu.gd"

var _espera := 0.0
var _repaso := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	var menu := get_tree().current_scene
	if menu == null or not _es_menu(menu):
		_espera = 0.0
		return
	# las piezas del menú no deben atrapar los toques (las opciones se crean y se borran)
	_repaso -= delta
	if _repaso <= 0.0:
		_repaso = 0.3
		if menu is Control:
			(menu as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		for c in menu.find_children("*", "Control", true, false):
			if (c as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE and not c.has_meta("ma_tocable"):
				(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	if String(menu.get("state")) != "main":
		_espera = 0.0
		return
	var capa = menu.get("boot_layer")
	if capa == null or not is_instance_valid(capa):
		_espera = 0.0
		return
	# el menú ya está listo: la capa del arranque no debe tapar nada
	var transparente := true
	for c in capa.find_children("*", "Control", true, false):
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		if c is ColorRect and (c as ColorRect).color.a > 0.01:
			transparente = false
	# Solo si ya se desvaneció del todo y sigue ahí, el arranque quedó trabado.
	# Si todavía se está desvaneciendo (equipo lento), no se toca: el menú la borra solo.
	if not transparente:
		_espera = 0.0
		return
	_espera += delta
	if _espera > 2.0:
		_espera = 0.0
		# No se borra (el arranque trabado todavía la tiene): se esconde y el menú
		# deja de esperarla, así vuelve a aceptar teclas y toques.
		capa.visible = false
		menu.set("boot_layer", null)


func _es_menu(n: Node) -> bool:
	var s: Script = n.get_script()
	return s != null and s.resource_path.ends_with(SCRIPT_MENU)

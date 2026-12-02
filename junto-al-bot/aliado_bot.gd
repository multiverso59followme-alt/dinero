# Compañero bot para "TÚ + BOT" en Batallas.
# Es una copia del personaje del juego (pix_jugador.gd) que en vez del teclado
# obedece a un control virtual ("entrada") que maneja el bot (bot_aliado.gd).
# Sus golpes van solo a las criaturas de la batalla y no cuentan para tu perfil.
extends CharacterBody2D
const SPEED: = 96.0
const ACCEL: = 900.0
const FRICTION: = 1200.0
const AIR_CTRL: = 0.75
const GRAVITY: = 920.0
const JUMP_V: = -300.0
const MAX_FALL: = 400.0
const COYOTE: = 0.1
const BUFFER: = 0.12
const PUNCH_T: = 0.22
const PUNCH_ACTIVE: = Vector2(0.04, 0.13)
const COMBO_WINDOW: = 0.32
const CHARGE_FULL: = 0.55
const CHARGED_T: = 0.36
const PARRY_WINDOW: = 0.22
const DASH_T: = 0.17
const DASH_SPEED: = 270.0
const DASH_CD: = 0.4
const INV_HURT: = 1.5
const DJUMP_V: = -275.0
const DOWN_T: = 0.3
const POGO_V: = -300.0
const GUARD_MAX: = 100.0
const Vestir: = preload("res://scripts/nivel/vestir.gd")
const TIPO: = { "punos": "puno", "guantes_cuero": "puno", "nudillos_piedra": "puno", "manopla_neon": "puno", "lanza_rama": "estocada" }
const FILO: = { "punos":["ffffff", "c8d8ff"], "guantes_cuero":["ffe8c0", "c89858"], "daga_hueso":["ffffff", "e0d0a0"],
	"nudillos_piedra":["f0e8d8", "a09888"], "lanza_rama":["e8ffc8", "78b848"], "espada_hierro":["ffffff", "a8c0e0"],
	"martillo_raiz":["ffe0a0", "c07830"], "colmillo_musgo":["f8ffe0", "88c848"], "manopla_neon":["e0ffff", "48e8ff"],
	"katana_neon":["ffffff", "ff58c8"], "baston_agente":["ffffff", "60d8ff"] }
var frozen: = false
var sprite: AnimatedSprite2D
var coyote: = 0.0
var buffer: = 0.0
var was_floor: = true
var landing: = 0.0
var blink_t: = 3.0
var face: = 1
var combat: = false
var can_attack: = true
var state: = "normal"
var state_t: = 0.0
var combo: = 0
var combo_t: = 0.0
var swing: = 0
var charge_t: = 0.0
var block_t: = 0.0
var dash_cd: = 0.0
var air_dash: = true
var inv: = 0.0
var fists: Array =[]
var charge_snd: AudioStreamPlayer
var air_jumps: = 1
var djump_t: = 0.0
var fall_peak: = 0.0
var dust_t: = 0.0
var ghost_t: = 0.0
var charge_fx_t: = 0.0
var charged_ready: = false
var no_cut_t: = 0.0
var can_double_jump: = true
var can_down: = true
var dash_time: = DASH_T
var can_wall: = false
var wall_lock: = 0.0
var wall_dir: = 0
var on_wall_t: = 0.0
var has_gun: = false
var ammo: = 0
var gun_cd: = 0.0
var jumped_now: = false
var dash_count: = 0
var cine_dir: = 0.0
var cine_anim: = ""
var arma: = "punos"
var st: = { "dano": 0.0, "critico": 0.0, "alcance": 0.0, "corazones": 0.0, "golpe": 1.0, "carga": 1.0, "vel": 1.0, "salto": 1.0,
	"dist": 1.0, "rec": 1.0, "parry": 1.0, "guardia": 1.0, "tp": 1.0 }
var weapon: Sprite2D
var guard: = GUARD_MAX
var guard_broken: = 0.0
var guard_wait: = 0.0
var squash_tw: Tween
func _ready() -> void:
	_inputs()
	var shape: = CollisionShape2D.new()
	var r: = RectangleShape2D.new()
	r.size = Vector2(14, 19)
	shape.shape = r
	shape.position = Vector2(0, -9.5)
	add_child(shape)
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = _frames()
	sprite.centered = false
	sprite.offset = Vector2(-12, -27)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)
	sprite.play("quieto")
	var fist_tex: Texture2D = load("res://sprites/pix/puno.png")
	for k in 2:
		var f: = Sprite2D.new()
		var at: = AtlasTexture.new()
		at.atlas = fist_tex
		at.region = Rect2(0, 0, 10, 10)
		f.texture = at
		f.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		f.visible = false
		f.z_index = 1
		add_child(f)
		fists.append(f)
	weapon = Sprite2D.new()
	weapon.centered = false
	weapon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	weapon.visible = false
	weapon.z_index = 1
	add_child(weapon)
	charge_snd = AudioStreamPlayer.new()
	charge_snd.stream = load("res://audio/sfx/carga.wav")
	charge_snd.volume_db = -8.0
	add_child(charge_snd)
static func _inputs() -> void:
	var map: = { "mover_izq":[KEY_LEFT, KEY_A], "mover_der":[KEY_RIGHT, KEY_D], "saltar":[KEY_Z, KEY_SPACE, KEY_UP, KEY_W],
		"accion":[KEY_X, KEY_E], "golpe":[KEY_X, KEY_J], "bloquear":[KEY_C, KEY_K], "esquivar":[KEY_SHIFT, KEY_L],
		"mover_abajo":[KEY_DOWN, KEY_S], "especial":[KEY_V, KEY_I], "pausa":[KEY_ESCAPE, KEY_P], "disparar":[KEY_F, KEY_U], "respirar":[KEY_R, KEY_O] }
	for a in map:
		if InputMap.has_action(a):
			continue
		InputMap.add_action(a)
		for k in map[a]:
			var ev: = InputEventKey.new()
			ev.keycode = k
			InputMap.action_add_event(a, ev)
func wear(stats: Dictionary, arma_id: String, casco: String, pechera: String, botas: String) -> void:
	st = stats
	arma = arma_id
	if sprite == null:
		return
	var anim: = sprite.animation
	if casco == "sin_casco" and pechera == "nada" and botas == "descalzo":
		sprite.sprite_frames = _frames()
		sprite.offset = Vector2(-12, -27)
	else:
		sprite.sprite_frames = Vestir.frames(casco, pechera, botas)
		sprite.offset = Vector2(-20, -35)
	sprite.play(anim)
	var path: = "res://sprites/equipo/%s.png" % arma
	weapon.texture = load(path) if ResourceLoader.exists(path) else null
func _tipo() -> String:
	return TIPO.get(arma, "tajo")
func filo() -> Array:
	var f: Array = FILO.get(arma, FILO["punos"])
	return[Color(f[0]), Color(f[1])]
func _punch_t() -> float:
	return PUNCH_T * float(st["golpe"])
func _punch_on() -> Vector2:
	return PUNCH_ACTIVE * float(st["golpe"])
func _frames() -> SpriteFrames:
	var sf: = SpriteFrames.new()
	sf.remove_animation("default")
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://sprites/pix/pix_anim.json"))
	var sheet: Texture2D = load("res://sprites/pix/pix_anim.png")
	var fw: int = meta["frame_w"]
	var fh: int = meta["frame_h"]
	var per: int = meta["per_row"]
	for a in meta["anims"]:
		var n: String = a["name"]
		sf.add_animation(n)
		sf.set_animation_speed(n, float(a["fps"]))
		sf.set_animation_loop(n, bool(a["loop"]))
		for i in int(a["count"]):
			var idx: int = int(a["first"]) + i
			var at: = AtlasTexture.new()
			at.atlas = sheet
			at.region = Rect2((idx % per) * fw,(idx / per) * fh, fw, fh)
			sf.add_frame(n, at)
	return sf
func _fisica(delta: float) -> void:
	var dir: = cine_dir if frozen else entrada.get_axis("mover_izq", "mover_der")
	var on_floor: = is_on_floor()
	jumped_now = false
	state_t += delta
	combo_t = maxf(0.0, combo_t - delta)
	dash_cd = maxf(0.0, dash_cd - delta)
	inv = maxf(0.0, inv - delta)
	block_t += delta
	if on_floor:
		air_dash = true
	if combat and not frozen:
		_combat_input(dir)
	elif frozen and state != "normal" and state != "herido":
		_set_state("normal")
	if not on_floor and state != "esquivar":
		velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL)
	var ctrl: = 1.0 if on_floor else AIR_CTRL
	var speed_mult: = 1.0
	match state:
		"golpe", "cargado":
			speed_mult = 0.25
		"carga":
			speed_mult = 0.35
		"bloqueo", "parry", "roto":
			speed_mult = 0.0
	if state == "esquivar":
		velocity.x = face * DASH_SPEED * float(st["dist"])
		velocity.y = 0.0
	elif state == "herido":
		velocity.x = move_toward(velocity.x, 0.0, 300.0 * delta)
	elif wall_lock > 0.0:
		pass
	elif dir != 0.0 and speed_mult > 0.0:
		velocity.x = move_toward(velocity.x, dir * SPEED * float(st["vel"]) * speed_mult, ACCEL * ctrl * delta)
		if state == "normal" or state == "carga":
			face = 1 if dir > 0 else -1
	else:
		velocity.x = move_toward(velocity.x, 0.0, FRICTION * ctrl * delta)
	coyote = COYOTE if on_floor else maxf(0.0, coyote - delta)
	buffer = maxf(0.0, buffer - delta)
	if not frozen and entrada.just_pressed("saltar"):
		buffer = BUFFER
	no_cut_t = maxf(0.0, no_cut_t - delta)
	djump_t = maxf(0.0, djump_t - delta)
	wall_lock = maxf(0.0, wall_lock - delta)
	gun_cd = maxf(0.0, gun_cd - delta)
	if on_floor:
		air_jumps = 1
	on_wall_t = maxf(0.0, on_wall_t - delta)
	if can_wall and not on_floor and is_on_wall() and state in["normal", "rebote"]:
		var n: = get_wall_normal()
		wall_dir = - int(signf(n.x))
		on_wall_t = 0.12
		if dir != 0.0 and signf(dir) == wall_dir and velocity.y > 0.0:
			velocity.y = minf(velocity.y, 55.0)
			face = - wall_dir
			if fmod(state_t, 0.12) < delta:
				_fx("dust", global_position + Vector2(wall_dir * 7, -6))
	if can_wall and not frozen and not on_floor and on_wall_t > 0.0 and entrada.just_pressed("saltar"):
		velocity = Vector2(- wall_dir * 175.0, -285.0)
		face = - wall_dir
		wall_lock = 0.16
		on_wall_t = 0.0
		buffer = 0.0
		air_jumps = 1
		jumped_now = true
		_sfx_jump(1.1)
		_squash(Vector2(0.8, 1.2))
		_fx("dust", global_position + Vector2(wall_dir * 7, -8))
	if has_gun and combat and not frozen and entrada.just_pressed("disparar") and gun_cd <= 0.0 and state in["normal", "rebote", "carga"]:
		gun_cd = 0.3
		var lvl: = get_parent()
		if ammo > 0 and lvl.has_method("player_shoot"):
			ammo -= 1
			lvl.player_shoot(global_position + Vector2(face * 10, -12), face)
			velocity.x -= face * 40.0
			_squash(Vector2(1.12, 0.92))
		else:
			_sfx("tink", -10.0)
	if buffer > 0.0 and coyote > 0.0 and state in["normal", "golpe", "carga", "rebote"]:
		velocity.y = JUMP_V * _jump_k()
		buffer = 0.0
		coyote = 0.0
		_sfx_jump()
		_squash(Vector2(0.78, 1.25))
		_fx("dust", global_position)
	elif can_double_jump and not jumped_now and not frozen and entrada.just_pressed("saltar") and not on_floor and coyote <= 0.0 and air_jumps > 0 and state in["normal", "golpe", "rebote", "golpe_abajo"]:
		air_jumps -= 1
		buffer = 0.0
		velocity.y = DJUMP_V * _jump_k()
		djump_t = 0.26
		_sfx_jump(1.25)
		_squash(Vector2(1.3, 0.75))
		_fx("ring", global_position)
	if not entrada.pressed("saltar") and velocity.y < -80.0 and state != "rebote" and no_cut_t <= 0.0:
		velocity.y = maxf(velocity.y, -80.0)
	if velocity.y > fall_peak:
		fall_peak = velocity.y
	move_and_slide()
	if is_on_floor() and not was_floor and velocity.y >= 0.0:
		landing = 0.14
		if fall_peak > 120.0:
			_squash(Vector2(1.3, 0.72) if fall_peak > 300.0 else Vector2(1.15, 0.85))
			_fx("dust_big" if fall_peak > 300.0 else "dust", global_position)
		fall_peak = 0.0
	if not is_on_floor() and was_floor:
		fall_peak = 0.0
	was_floor = is_on_floor()
	dust_t -= delta
	if is_on_floor() and absf(velocity.x) > 80.0 and dust_t <= 0.0 and state == "normal":
		dust_t = 0.28
		_fx("dust", global_position - Vector2(face * 6, 0))
	ghost_t -= delta
	if(state == "esquivar" or state == "cargado") and ghost_t <= 0.0:
		ghost_t = 0.035
		_fx("ghost", global_position)
	if combat:
		_combat_update(delta)
	_animate(delta, dir)
func _combat_input(dir: float) -> void:
	if state in["herido", "esquivar", "roto"]:
		return
	if entrada.just_pressed("esquivar") and dash_cd <= 0.0 and(is_on_floor() or air_dash):
		if dir != 0.0:
			face = 1 if dir > 0 else -1
		if not is_on_floor():
			air_dash = false
		_set_state("esquivar")
		dash_count += 1
		inv = maxf(inv, dash_time + 0.08)
		dash_cd = DASH_CD * float(st["rec"])
		_sfx("esquivar")
		_squash(Vector2(1.3, 0.8))
		if is_on_floor():
			_fx("dust", global_position)
		return
	if entrada.just_pressed("bloquear"):
		block_t = 0.0
	if entrada.pressed("bloquear") and state in["normal", "bloqueo"] and guard_broken <= 0.0:
		if state != "bloqueo":
			_set_state("bloqueo")
		return
	if state == "bloqueo" and not entrada.pressed("bloquear"):
		_set_state("normal")
	if can_down and can_attack and entrada.just_pressed("golpe") and not is_on_floor() and entrada.pressed("mover_abajo") and state in["normal", "rebote", "golpe"]:
		_set_state("golpe_abajo")
		swing += 1
		velocity.y = maxf(velocity.y, 120.0)
		_sfx("aire", -8.0)
		_fx("swoosh_down", global_position + Vector2(0, 4))
		return
	if can_attack and entrada.just_pressed("golpe"):
		if state in["normal", "rebote"] or(state == "golpe" and state_t > _punch_on().y):
			if state == "golpe" or combo_t > 0.0:
				combo =(combo % 3) + 1
			else:
				combo = 1
			_set_state("golpe")
			swing += 1
			_sfx("aire", -10.0)
			_fx("swoosh", global_position + Vector2(face * 16, -12 -(3 if combo == 2 else 0)))
			sprite.speed_scale = 1.0 / float(st["golpe"])
			if combo == 3 and is_on_floor():
				velocity.x = face * 120.0
			_squash(Vector2(1.15, 0.9))
	if state == "golpe" and state_t >= _punch_t() and entrada.pressed("golpe") and can_attack:
		_set_state("carga")
		charge_t = 0.0
		charge_snd.play()
	if state == "carga":
		var dt: = get_physics_process_delta_time()
		charge_t += dt
		charge_fx_t -= dt
		if charge_fx_t <= 0.0:
			charge_fx_t = 0.08
			_fx("charge", global_position + Vector2(face * 6, -12))
		if charge_t >= CHARGE_FULL and not charged_ready:
			charged_ready = true
			_fx("star", global_position + Vector2(face * 6, -12))
			_sfx("farol", -6.0)
		if not entrada.pressed("golpe"):
			charge_snd.stop()
			charged_ready = false
			if charge_t >= CHARGE_FULL:
				_set_state("cargado")
				swing += 1
				velocity.x = face * 170.0
				_sfx("cargado", -4.0)
				_fx("swoosh_big", global_position + Vector2(face * 22, -12))
				_squash(Vector2(1.35, 0.8))
			else:
				_set_state("normal")
func _combat_update(delta: float) -> void:
	var lvl: = get_parent()
	guard_broken = maxf(0.0, guard_broken - delta)
	guard_wait = maxf(0.0, guard_wait - delta)
	if guard_wait <= 0.0 and not state in["bloqueo", "parry"]:
		guard = minf(GUARD_MAX, guard + 50.0 * delta)
	match state:
		"golpe":
			if state_t >= _punch_on().x and state_t <= _punch_on().y and lvl.has_method("player_attack"):
				var dmg: = 2.0 if combo == 3 else 1.0
				_atacar(_hitbox(26.0 + float(st["alcance"])), dmg, false, swing)
			if state_t >= _punch_t() and not entrada.pressed("golpe"):
				combo_t = COMBO_WINDOW
				_set_state("normal")
			elif state_t >= _punch_t() + 0.12:
				combo_t = COMBO_WINDOW
				if state == "golpe":
					_set_state("normal")
		"cargado":
			if state_t >= 0.06 and state_t <= 0.2 * float(st["golpe"]) and lvl.has_method("player_attack"):
				_atacar(_hitbox(36.0 + float(st["alcance"])), 6.0 * float(st["carga"]), true, swing)
			if state_t >= CHARGED_T * maxf(1.0, float(st["golpe"])):
				_set_state("normal")
		"golpe_abajo":
			if state_t >= 0.03 and lvl.has_method("player_attack"):
				var r: = Rect2(global_position.x - 10.0, global_position.y - 6.0, 20.0, 22.0)
				if _atacar(r, 2.0, false, swing, true):
					velocity.y = POGO_V
					no_cut_t = 0.2
					air_jumps = 1
					air_dash = true
					_squash(Vector2(0.8, 1.25))
					_set_state("normal")
					return
			if state_t >= DOWN_T or is_on_floor():
				_set_state("normal")
		"esquivar":
			if state_t >= dash_time:
				velocity.x = face * SPEED * 0.6
				_set_state("normal")
		"herido":
			if state_t >= 0.32:
				_set_state("normal")
		"roto":
			if state_t >= 0.7:
				_set_state("normal")
		"parry":
			if state_t >= 0.22:
				_set_state("bloqueo" if entrada.pressed("bloquear") else "normal")
	_update_fists()
	sprite.visible = not(inv > 0.0 and state != "esquivar" and fmod(inv, 0.12) < 0.05)
func _jump_k() -> float:
	return sqrt(clampf(float(st["salto"]), 0.88, 1.3))
func spend_guard(amount: float) -> bool:
	guard -= amount / float(st["guardia"])
	guard_wait = 0.9
	if guard > 0.0:
		return false
	guard = 35.0
	guard_broken = 1.6
	_set_state("roto")
	velocity = Vector2(- face * 130.0, -90.0)
	return true
func _hitbox(reach: float) -> Rect2:
	var x0: = global_position.x +(4.0 if face > 0 else -4.0 - reach)
	return Rect2(x0, global_position.y - 24.0, reach, 22.0)
func _set_state(s: String) -> void:
	state = s
	state_t = 0.0
	if s != "carga" and charge_snd:
		charge_snd.stop()
	if s != "golpe" and sprite:
		sprite.speed_scale = 1.0
func _update_fists() -> void:
	var f0: Sprite2D = fists[0]
	var f1: Sprite2D = fists[1]
	f0.visible = false
	f1.visible = false
	f0.rotation = 0.0
	f0.flip_h = face < 0
	f1.flip_h = face < 0
	var fr: = 0
	match state:
		"golpe":
			var k: = clampf(state_t / _punch_on().y, 0.0, 1.0)
			var back: = clampf((state_t - _punch_on().y) /(_punch_t() - _punch_on().y), 0.0, 1.0)
			var reach: = lerpf(6.0, 20.0 if combo < 3 else 24.0, k) - back * 8.0
			f0.visible = true
			f0.position = Vector2(face * reach, -12.0 -(3.0 if combo == 2 else 0.0))
		"carga":
			fr = 1 if charge_t >= CHARGE_FULL else 2
			f0.visible = true
			f0.position = Vector2(face * 6.0 + randf_range(-1, 1) *(1.0 if charge_t >= CHARGE_FULL else 0.5), -12.0)
		"cargado":
			fr = 1
			f0.visible = true
			var k2: = clampf(state_t / 0.08, 0.0, 1.0)
			f0.position = Vector2(face * lerpf(8.0, 28.0, k2), -12.0)
		"golpe_abajo":
			f0.visible = true
			f0.flip_h = false
			f0.rotation = PI / 2.0
			var kd: = clampf(state_t / 0.08, 0.0, 1.0)
			f0.position = Vector2(0, lerpf(-2.0, 10.0, kd))
		"bloqueo", "parry":
			f0.visible = true
			f1.visible = true
			f0.position = Vector2(face * 11.0, -18.0)
			f1.position = Vector2(face * 11.0, -8.0)
			if state == "parry":
				fr = 1
	((f0.texture as AtlasTexture)).region.position.x = fr * 10
	((f1.texture as AtlasTexture)).region.position.x = fr * 10
	_update_weapon(f0, f1)
func _update_weapon(f0: Sprite2D, f1: Sprite2D) -> void:
	weapon.visible = false
	if weapon.texture == null or not state in["golpe", "carga", "cargado", "golpe_abajo", "bloqueo", "parry"]:
		return
	weapon.visible = true
	weapon.scale = Vector2(face, 1)
	weapon.offset = Vector2(-6, -10)
	weapon.rotation = 0.0
	weapon.self_modulate = Color.WHITE
	var ang: = 0.0
	var pos: = Vector2(7.0, -11.0)
	if _tipo() == "puno":
		weapon.offset = Vector2(-10, -10)
		pos = Vector2(absf(f0.position.x), f0.position.y)
		if state == "golpe_abajo":
			ang = PI / 2.0
			pos.x = 0.0
		f0.visible = false
		f1.visible = false
	else:
		f1.visible = false
		match state:
			"golpe":
				var k: = clampf(state_t / _punch_on().y, 0.0, 1.0)
				k = 1.0 - pow(1.0 - k, 3.0)
				if _tipo() == "estocada":
					pos.x += lerpf(-8.0, 12.0 if combo < 3 else 18.0, k) - 14.0 * clampf((state_t - _punch_on().y) / maxf(0.01, _punch_t() - _punch_on().y), 0.0, 1.0)
				else:
					match combo:
						2:
							ang = lerpf(1.1, -1.5, k)
						3:
							ang = lerpf(-2.6, 1.0, k)
							pos.x += 4.0 * k
						_:
							ang = lerpf(-1.9, 0.75, k)
			"carga":
				ang = -2.5 if _tipo() == "tajo" else -0.15
				pos = Vector2(-3.0 if _tipo() == "tajo" else -8.0, -13.0)
				pos += Vector2(randf_range(-0.6, 0.6), randf_range(-0.6, 0.6))
				if charge_t >= CHARGE_FULL:
					weapon.self_modulate = Color(1.7, 1.6, 1.2) if fmod(state_t, 0.12) < 0.06 else Color.WHITE
			"cargado":
				var k2: = 1.0 - pow(1.0 - clampf(state_t / 0.14, 0.0, 1.0), 3.0)
				if _tipo() == "estocada":
					pos.x += lerpf(-8.0, 20.0, k2)
				else:
					ang = lerpf(-2.8, 1.25, k2)
					pos.x += 5.0 * k2
				weapon.self_modulate = Color(1.5, 1.4, 1.15)
			"golpe_abajo":
				ang = PI / 2.0
				pos = Vector2(0.0, -6.0)
			"bloqueo", "parry":
				ang = -1.25
				pos = Vector2(9.0, -7.0)
				if state == "parry":
					weapon.self_modulate = Color(1.8, 1.5, 1.8)
		f0.position = Vector2(face * pos.x, pos.y)
		f0.visible = true
	weapon.position = Vector2(face * pos.x, pos.y)
	weapon.rotation = ang * face
func is_parry_timing() -> bool:
	return state in["bloqueo", "parry"] and block_t <= PARRY_WINDOW * float(st["parry"])
func is_blocking_from(x: float) -> bool:
	return state in["bloqueo", "parry"] and signf(x - global_position.x) == face
func do_parry() -> void:
	_set_state("parry")
	block_t = 99.0
	guard = minf(GUARD_MAX, guard + 30.0)
	inv = maxf(inv, 0.25)
func hurt(from_x: float, unblockable_bounce: = false) -> void:
	_set_state("herido")
	inv = INV_HURT
	var d: = -1.0 if from_x > global_position.x else 1.0
	velocity = Vector2(d * 150.0, -180.0 if not unblockable_bounce else -260.0)
func bounce(v: float) -> void:
	velocity.y = v
	state = "rebote" if state == "normal" else state
	await get_tree().create_timer(0.25).timeout
	if state == "rebote":
		state = "normal"
func _animate(delta: float, _dir: float) -> void:
	sprite.flip_h = face < 0
	landing = maxf(0.0, landing - delta)
	if cine_anim != "" and sprite.sprite_frames.has_animation(cine_anim):
		if sprite.animation != cine_anim:
			sprite.play(cine_anim)
		return
	var want: = "quieto"
	match state:
		"golpe":
			want =["golpe", "golpe_b", "golpe_c"][clampi(combo - 1, 0, 2)]
		"carga":
			want = "cargar"
		"cargado":
			want = "cargado"
		"bloqueo":
			want = "bloquear"
		"parry":
			want = "parry"
		"esquivar":
			want = "esquivar"
		"herido", "roto":
			want = "herido"
		"golpe_abajo":
			want = "golpe_abajo"
	if want == "quieto" and djump_t > 0.0 and not is_on_floor():
		want = "doble_salto"
	elif want == "quieto":
		if not is_on_floor():
			if velocity.y < -90.0:
				want = "salto_subir"
			elif velocity.y < 60.0:
				want = "salto_alto"
			else:
				want = "caer"
		elif landing > 0.0:
			want = "aterrizar"
		elif absf(velocity.x) > 12.0:
			want = "caminar"
		else:
			blink_t -= delta
			if blink_t <= 0.0:
				blink_t = randf_range(2.5, 5.5)
				sprite.play("parpadeo")
			if sprite.animation == "parpadeo" and sprite.is_playing():
				want = "parpadeo"
	if sprite.animation != want:
		sprite.play(want)
func _sfx_jump(pitch: = 0.8) -> void:
	var p: AudioStreamPlayer = get_node_or_null("../SfxSalto")
	if p:
		p.pitch_scale = pitch
		p.play()
func _squash(s: Vector2) -> void:
	if squash_tw and squash_tw.is_valid():
		squash_tw.kill()
	sprite.scale = s
	squash_tw = create_tween()
	squash_tw.tween_property(sprite, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
func _fx(kind: String, pos: Vector2) -> void:
	var v = get_parent().get("vfx")
	if v == null:
		return
	match kind:
		"dust":
			v.dust(pos)
		"dust_big":
			v.dust(pos, true)
		"ring":
			v.ring(pos)
		"swoosh":
			v.slash(global_position + Vector2(face *(6.0 + float(st["alcance"]) * 0.4), -11), face, combo, _tipo(), filo(),
				(26.0 + float(st["alcance"])) / 26.0, float(st["golpe"]))
		"swoosh_big":
			v.slash(global_position + Vector2(face *(8.0 + float(st["alcance"]) * 0.4), -12), face, 4, _tipo(), filo(),
				(34.0 + float(st["alcance"])) / 26.0, maxf(1.0, float(st["golpe"])))
		"swoosh_down":
			v.slash(global_position + Vector2(0, 2), face, 5, _tipo(), filo(), 1.1, 1.0)
		"ghost":
			v.ghost(sprite)
		"charge":
			v.charge(pos, charge_t >= CHARGE_FULL)
		"star":
			v.star(pos)
func _sfx(n: String, db: = -6.0) -> void:
	var lvl: = get_parent()
	if lvl.has_method("sfx_play"):
		lvl.sfx_play(n, db)


# ---------- agregado para el compañero ----------
class EntradaVirtual:
	var ahora := {}
	var recien := {}
	func press(a: String) -> void:
		if not ahora.has(a):
			recien[a] = true
		ahora[a] = true
	func release(a: String) -> void:
		ahora.erase(a)
	func pressed(a: String) -> bool:
		return ahora.has(a)
	func just_pressed(a: String) -> bool:
		return recien.has(a)
	func get_axis(neg: String, pos: String) -> float:
		return (1.0 if ahora.has(pos) else 0.0) - (1.0 if ahora.has(neg) else 0.0)
	func fin_de_cuadro() -> void:
		recien.clear()
	# deja apretado exactamente lo que se pide (lo que ya estaba apretado no cuenta como recién)
	func poner(deseo: Dictionary) -> void:
		for k in ahora.keys():
			if not deseo.has(k):
				ahora.erase(k)
		for k in deseo:
			press(k)

var entrada := EntradaVirtual.new()
var cerebro: Node          # el bot de batalla (bot_aliado.gd)
var seguir_a: Node2D       # en la historia: el jugador al que acompaña
var _salto_cd := 0.0
var _trabado := 0.0
var _ultimo_x := 0.0

const DISTANCIA_COMODA := 30.0   # a esta distancia del jugador deja de caminar
const DISTANCIA_MAXIMA := 340.0  # más lejos que esto, reaparece a tu lado


func _physics_process(delta: float) -> void:
	var lvl: = get_parent()
	var en_batalla: = bool(lvl.get("enc_on"))
	if en_batalla:
		_entrar_al_recuadro(lvl)
	if cerebro and en_batalla:
		cerebro.pensar(delta)       # pelea como el bot de Batallas
	elif seguir_a != null and is_instance_valid(seguir_a):
		entrada.poner(_seguir(lvl, delta))
	else:
		entrada.poner({})
	_fisica(delta)
	entrada.fin_de_cuadro()


# ---------- acompañar en la historia ----------

func _seguir(lvl: Node, delta: float) -> Dictionary:
	var deseo: = {}
	var p: = seguir_a
	if bool(lvl.get("busy")) or bool(p.get("frozen")):
		return deseo  # diálogos y escenas: quieto
	var dx: = p.global_position.x - global_position.x
	var dy: = p.global_position.y - global_position.y
	var fondo: = float(lvl.get("H")) * float(lvl.get("T")) + 48.0 if lvl.get("H") != null and lvl.get("T") != null else 99999.0
	if Vector2(dx, dy).length() > DISTANCIA_MAXIMA or global_position.y > fondo:
		aparecer_junto_a(p)
		return deseo
	var camina: = absf(dx) > DISTANCIA_COMODA
	if camina:
		deseo["mover_der" if dx > 0.0 else "mover_izq"] = true
	# si camina pero no avanza, algo lo traba: saltar
	if camina and absf(global_position.x - _ultimo_x) < 0.3:
		_trabado += delta
	else:
		_trabado = 0.0
	_ultimo_x = global_position.x
	_salto_cd -= delta
	var quiere_subir: = dy < -28.0 and absf(dx) < 140.0
	var pared: = camina and is_on_wall()
	if is_on_floor() and _salto_cd <= 0.0 and (quiere_subir or pared or _trabado > 0.25):
		deseo["saltar"] = true
		_salto_cd = 0.35
		_trabado = 0.0
	elif not is_on_floor() and velocity.y < 0.0 and entrada.pressed("saltar") and (quiere_subir or pared):
		deseo["saltar"] = true  # mantener apretado para saltar alto
	return deseo


func aparecer_junto_a(p: Node2D) -> void:
	var lado: = -1.0 if float(p.get("face")) >= 0.0 else 1.0
	global_position = p.global_position + Vector2(lado * 18.0, -6.0)
	velocity = Vector2.ZERO
	var lvl: = get_parent()
	if lvl.has_method("fx"):
		lvl.fx("hojas", global_position + Vector2(0, -10))


# al empezar una batalla, que quede adentro del recuadro (si no, queda del otro lado de la pared)
func _entrar_al_recuadro(lvl: Node) -> void:
	var r: Rect2 = lvl.get("enc_rect") if lvl.get("enc_rect") != null else Rect2()
	if r.size == Vector2.ZERO:
		return
	if r.grow(-6.0).has_point(global_position + Vector2(0, -6)):
		return
	var p = lvl.get("player")
	if p == null:
		return
	var x: float = clampf(p.global_position.x + 20.0, r.position.x + 14.0, r.end.x - 14.0)
	global_position = Vector2(x, p.global_position.y - 4.0)
	velocity = Vector2.ZERO


func _atacar(rect: Rect2, dmg: float, charged: bool, swing: int, down: = false) -> bool:
	var lvl: = get_parent()
	var golpeo: = false
	for c in lvl.creatures:
		if c.dead or not c.active or not c.battle or c.state in ["espera", "vencida", "rendido"] or c.kind in ["muneco", "ciudadano"]:
			continue
		if int(c.get_meta("golpe_aliado", -1)) == swing or not rect.intersects(c.hurtbox()):
			continue
		c.set_meta("golpe_aliado", swing)
		golpeo = true
		var dir: = signf(c.position.x - global_position.x)
		var donde: = rect.intersection(c.hurtbox()).get_center()
		var antes: float = c.hp
		if c.take_hit(dmg, dir if dir != 0.0 else float(face), charged, down):
			lvl.vfx.impact(donde, filo(), charged)
			lvl.vfx.sparks(donde, dir, charged)
			lvl.vfx.number(donde + Vector2(0, -8), lvl.num(antes - c.hp), Color("b0ffb0"))
			lvl.sfx_play("cargado" if charged else "golpe", -6.0)
		else:
			lvl.sfx_play("tink", -8.0)
	return golpeo

# Cerebro del compañero bot ("TÚ + BOT" en Batallas).
# Es una copia del bot del juego (bot.gd) que maneja al compañero (aliado_bot.gd)
# en vez de a tu personaje. El compañero llama a pensar() en cada cuadro.
extends Node
const Perfil: = preload("res://scripts/perfil.gd")
const Proyectil: = preload("res://scripts/nivel/proyectil.gd")
const DT: = 0.045
const ACC: =["mover_izq", "mover_der", "saltar", "golpe", "bloquear", "esquivar", "mover_abajo", "especial"]
var lvl: Node
var p: CharacterBody2D
var foe: Node2D
var ritmo: = 3.0
var pref_parry: = 0.3
var horizonte: = 0.6
var usa_cargado: = 0.1
var usa_tension: = 1.0
var t: = 0.0
var parries: = 0
var esquives: = 0
var perfectos: = 0
var golpes: = 0
var last_swing: = 0
var atk_cd: = 0.0
var hold_jump: = 0.0
var charging: = 0.0
var think: = 0.0
var plan: = "quieto"
var started: = false
func setup(level: Node, cuerpo: CharacterBody2D = null) -> void:
	lvl = level
	p = cuerpo if cuerpo else lvl.player
	if Perfil.hay_datos():
		var e: = Perfil.estudio()
		ritmo = clampf(float(e["golpes_s"]) * 2.0, 1.2, 6.0)
		pref_parry = clampf(float(e["parry"]) * 2.0, 0.08, 0.9)
		horizonte = clampf(0.35 + float(e["defensa"]) * 2.0 * 0.22, 0.4, 0.85)
		usa_cargado = clampf(float(e["cargado"]) * 2.0, 0.0, 0.6)
		usa_tension = clampf(float(e["tension_min"]) * 2.0, 0.5, 6.0)
func pensar(delta: float) -> void:
	_release()
	if lvl == null or p == null or not lvl.enc_on or lvl.busy or p.frozen:
		return
	foe = null
	for k in lvl.enc_enemies:
		if not k.dead and not k.down and not k.state in["vencida", "rendido"]:
			if foe == null or k.position.distance_to(p.global_position) < foe.position.distance_to(p.global_position):
				foe = k
	if foe == null:
		return
	if foe.kind in["musgo", "admin", "revisor", "tacho", "nulo"]:
		horizonte = maxf(horizonte, 0.8)
	t += delta
	atk_cd -= delta
	hold_jump -= delta
	if p.swing != last_swing:
		golpes += 1
		last_swing = p.swing
	_decide()
	_act(delta)
func _release() -> void:
	for a in ACC:
		if p.entrada.pressed(a):
			p.entrada.release(a)
func _threats() -> Array:
	var out: Array =[]
	var x: = p.global_position.x
	for n in lvl.get_children():
		if n.get_script() == Proyectil and not n.done and not n.reflected and n.kind != "bala_pix" and(absf(n.position.x - x) < 150.0 or n.kind in["rayo_h", "rayo_v"]):
			out.append(n)
	return out
func _rect_at(n: Node2D, s: float) -> Rect2:
	var sp: Dictionary = Proyectil.SPECS[n.kind]
	var life: float = n.life + s
	match n.kind:
		"rayo_v", "rayo_h":
			if life < n.warn - 0.03 or life > n.warn + n.hold + 0.04:
				return Rect2()
			return n._box().grow(3.0)
		"explosion":
			return Rect2(n.position - Vector2(27, 27), Vector2(54, 54)) if life < 0.24 else Rect2()
		"charco":
			return n._box().grow(1.0) if life > 0.35 and life < n.max_life - 0.5 else Rect2()
		"raiz":
			return n._box().grow(2.0) if life > Proyectil.ROOT_WARN - 0.03 and life < Proyectil.ROOT_WARN + 1.1 else Rect2()
		"granada":
			return Rect2(n.position + n.vel * minf(s, maxf(0.0, 1.15 - n.life)) * 0.5 - Vector2(30, 30), Vector2(60, 60)) if absf(life - 1.22) < 0.14 else Rect2()
		"bloque":
			if not n.fired:
				var fall: float = life - n.warn
				if fall < 0.0:
					return Rect2()
				var y: float = lvl.enc_rect.position.y + 4.0 + 60.0 * fall + 450.0 * fall * fall
				return Rect2(n.position.x - 11, y - 12, 22, 24) if y < n.mark.position.y + 6 else Rect2()
			return Rect2(n.position + n.vel * s + Vector2(0, 450.0 * s * s) - Vector2(11, 12), Vector2(22, 24))
		"mina":
			return n._box().grow(3.0)
	var v: Vector2 = n.vel
	var pos: Vector2 = n.position
	if n.kind == "misil":
		var to: =(p.global_position + Vector2(0, -10) - pos).normalized()
		v = v.lerp(to * v.length(), minf(1.0, s * 1.5))
	elif n.kind == "burbuja":
		v =(p.global_position + Vector2(0, -10) - pos).normalized() * 50.0
	if n.turn != 0.0:
		v = v.rotated(n.turn * s * 0.5)
	pos += v * s + Vector2(0, 0.5 * float(sp["g"]) * s * s)
	if n.accel != 0.0:
		pos += v.normalized() * 0.5 * n.accel * s * s
	var b: Rect2 = n._box()
	return Rect2(b.position + pos - n.position, b.size).grow(2.5)
func _foe_rect(k: Node2D, s: float) -> Rect2:
	var touches: bool = not k.kind in["agente", "admin", "spam", "revisor", "nulo"] or k.atk.touch or k.state == "embiste"
	if not touches or k.state in["volteado", "aturdida", "herida"]:
		return Rect2()
	var b: Rect2 = k.contact_box()
	var v: Vector2 = k.vel
	if k.kind == "musgo":
		v = Vector2.ZERO
		var wait: = 99.0
		if k.state == "carga" or(k.atk.running and k.atk.name == "estampida" and not k.atk.warning):
			wait = maxf(0.0, float(k.atk.d.get("wait", 0.0)) - k.atk.t) if k.atk.running else 0.0
		elif k.state == "prepara_carga":
			wait = maxf(0.0, 0.45 - k.st)
		if s > wait:
			var go: float = k.facing *(300.0 if k.fase > 0 else 260.0) *(s - wait)
			return Rect2(b.position + Vector2(go, 0), b.size).grow(4.0)
	elif k.kind in["avispa", "dron"]:
		v = Vector2.ZERO
		if k.atk.running and k.atk.d.has("to"):
			v =((k.atk.d["to"] as Vector2) - k.position).limit_length(260.0)
	else:
		v.y += 350.0 * s if not k.on_floor else 0.0
	return Rect2(b.position + v * s, b.size).grow(2.0)
func _futuro(threats: Array) -> Array:
	var out: Array =[]
	var pc: = p.global_position + Vector2(0, -9)
	var s: = 0.0
	while s < horizonte:
		s += DT
		var alcance: = 34.0 + 190.0 * s
		var l: Array =[]
		for n in threats:
			var rr: = _rect_at(n, s)
			if rr.size.x > 0.0 and absf(rr.get_center().x - pc.x) < alcance + rr.size.x * 0.5:
				l.append(rr)
		for k in lvl.enc_enemies:
			if not k.dead and not k.down:
				var fr: = _foe_rect(k, s)
				if fr.size.x > 0.0:
					l.append(fr)
		out.append(l)
	return out
func _simulate(name: String, futuro: Array) -> Array:
	var pos: = p.global_position
	var vel: = p.velocity
	var floor_y: float = lvl.enc_rect.end.y
	var er: Rect2 = lvl.enc_rect
	var dir: = 0.0
	var jump: = name.begins_with("salto")
	var dash: = name.begins_with("esquive")
	if name.ends_with("izq"):
		dir = -1.0
	elif name.ends_with("der"):
		dir = 1.0
	var on_floor: = p.is_on_floor()
	var sp: float = 96.0 * float(p.st["vel"])
	var inv: float = p.inv
	if jump:
		vel.y = -300.0 if on_floor else -275.0
	var dash_t: = 0.0
	if dash:
		dash_t = p.dash_time
		inv = p.dash_time + 0.08
	var s: = 0.0
	var i: = -1
	while s < horizonte:
		s += DT
		i += 1
		if dash_t > 0.0:
			dash_t -= DT
			vel = Vector2(dir * 270.0 * float(p.st["dist"]), 0.0)
		else:
			vel.x = move_toward(vel.x, dir * sp if not dash else dir * sp, 900.0 * DT)
			vel.y = minf(vel.y + 920.0 * DT, 400.0)
		pos += vel * DT
		if pos.y >= floor_y:
			pos.y = floor_y
			vel.y = 0.0
		pos.x = clampf(pos.x, er.position.x + 8.0, er.end.x - 8.0)
		inv -= DT
		if inv > 0.0:
			continue
		var me: = Rect2(pos.x - 6, pos.y - 17, 12, 16)
		for rr in futuro[i]:
			if(rr as Rect2).intersects(me):
				return[s, pos.x]
	return[horizonte, pos.x]
func _decide() -> void:
	var th: = _threats()
	think -= 1.0
	if think > 0.0:
		return
	think = clampf(floorf(th.size() / 25.0), 1.0, 4.0)
	if th.size() > 26:
		var pp: = p.global_position
		th.sort_custom(func(a, c): return a.position.distance_squared_to(pp) < c.position.distance_squared_to(pp))
		th.resize(26)
	var fut: = _futuro(th)
	var dx: = foe.position.x - p.global_position.x
	var want_x: = _want_x()
	var plans: =["quieto", "camina_izq", "camina_der"]
	if p.is_on_floor() or(p.air_jumps > 0 and p.velocity.y > -60.0):
		plans +=["salto", "salto_izq", "salto_der"]
	if p.dash_cd <= 0.0 and(p.is_on_floor() or p.air_dash):
		plans +=["esquive_izq", "esquive_der"]
	var best: = ""
	var best_v: = -9999.0
	for name in plans:
		var r: = _simulate(name, fut)
		var safe: float = r[0]
		var v: = safe * 100.0
		if safe >= horizonte - 0.001:
			v += 60.0
		v -= absf(float(r[1]) - want_x) * 0.12
		if name.begins_with("salto"):
			v -= 4.0
		if name.begins_with("esquive"):
			v -= 14.0
		if name == plan:
			v += 1.5
		if v > best_v:
			best_v = v
			best = name
	plan = best
	var _unused: = dx
func _want_x() -> float:
	var reach: float = 20.0 + float(p.st["alcance"]) * 0.8 +(foe.hurtbox().size.x * 0.5)
	if foe.atk.running and foe.atk.touch:
		reach += 70.0
	var side: = -1.0 if p.global_position.x < foe.position.x else 1.0
	var er: Rect2 = lvl.enc_rect
	var x: = foe.position.x + side * reach
	if x < er.position.x + 14.0 or x > er.end.x - 14.0:
		x = foe.position.x - side * reach
	return clampf(x, er.position.x + 12.0, er.end.x - 12.0)
func _act(delta: float) -> void:
	var dx: = foe.position.x - p.global_position.x
	if plan.ends_with("izq"):
		p.entrada.press("mover_izq")
	elif plan.ends_with("der"):
		p.entrada.press("mover_der")
	if plan.begins_with("salto"):
		if hold_jump <= -0.12:
			p.entrada.press("saltar")
			hold_jump = 0.22
	if hold_jump > 0.0:
		p.entrada.press("saltar")
	if plan.begins_with("esquive") and p.dash_cd <= 0.0:
		p.face = -1 if plan.ends_with("izq") else 1
		p.entrada.press("esquivar")
		esquives += 1
		return
	if p.state in["esquivar", "herido", "roto"]:
		return
	if lvl.tp >= 50.0 and fmod(t, 60.0 / usa_tension / 4.0) < delta * 1.5:
		p.entrada.press("especial")
	var hb: Rect2 = foe.hurtbox()
	var reach: float = 26.0 + float(p.st["alcance"])
	var face: = 1 if dx > 0 else -1
	var box: = Rect2(p.global_position.x +(4.0 if face > 0 else -4.0 - reach), p.global_position.y - 24.0, reach, 22.0)
	if charging > 0.0:
		charging -= delta
		if charging > 0.0 and p.state in["golpe", "carga"] and not(p.charged_ready and box.grow(8.0).intersects(hb)):
			p.entrada.press("golpe")
		else:
			charging = 0.0
		return
	if box.intersects(hb) and atk_cd <= 0.0 and not plan.begins_with("esquive"):
		p.face = face
		p.entrada.press("golpe")
		atk_cd = maxf(1.0 / ritmo, 0.1)
		if randf() < usa_cargado and(foe.state in["herida", "aturdida", "volteado"] or foe.atk.warning):
			charging = 1.1
	elif not p.is_on_floor() and foe.position.y > p.global_position.y and absf(dx) < 16.0 and atk_cd <= 0.0 and p.velocity.y > 0.0:
		p.entrada.press("mover_abajo")
		p.entrada.press("golpe")
		atk_cd = 0.25
	elif foe.kind in["avispa", "dron", "spam", "virus"] and absf(dx) < 40.0 and p.global_position.y - foe.position.y > 24.0 and p.is_on_floor() and plan in["quieto", "camina_izq", "camina_der"]:
		p.entrada.press("saltar")
		hold_jump = 0.25
func _reflejo_del_bot(from_x: float, unblockable: bool) -> String:
	var can_parry: bool = not unblockable and p.state in["normal", "rebote", "bloqueo", "golpe", "carga"] and p.guard_broken <= 0.0
	var can_dash: bool = p.dash_cd <= 0.0 and not p.state in["herido", "roto"]
	if can_parry and(randf() < pref_parry or not can_dash):
		p.face = 1 if from_x > p.global_position.x else -1
		p._set_state("bloqueo")
		p.block_t = 0.0
		parries += 1
		return "parry"
	if can_dash:
		p._set_state("esquivar")
		p.inv = maxf(p.inv, p.dash_time + 0.08)
		p.dash_cd = p.DASH_CD * float(p.st["rec"])
		lvl.sfx_play("esquivar")
		esquives += 1
		return "dodge"
	perfectos += 1
	p.inv = maxf(p.inv, 0.28)
	lvl.vfx.ghost(p.sprite, Color(1.0, 0.9, 0.5, 0.7))
	lvl.sfx_play("roce", -6.0)
	return "perfecto"


# Cuando el nivel tiene este bot, consulta reflejo() al pegarte a VOS.
# Como jugás vos, no hay esquives automáticos.
func reflejo(_from_x: float, _unblockable: bool) -> String:
	return "none"

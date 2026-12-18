class_name Hero
extends Actor
## Kael: short, broad, 22 years old with a 17-year-old's face. Third-person controls.

signal fell

var cam_yaw := PI
var cam_pitch := 0.38
var cam_dist := 5.2
var can_control := false
var combat := false
var rage_unlocked := false
var rage := 0.0
var rage_t := 0.0
var dodge_t := 0.0
var dodge_dir := Vector3.ZERO
var inv_t := 0.0
var attack_cd := 0.0
var swing_pending := 0.0
var combo := 0
var weak := 0.0
var dmg := 20.0
var aura: Node3D = null
var robe: Node3D = null
var interact_t := 0.0
var block_t := 0.0
var heavy_pending := 0.0
var executing := false
var exec_target = null
var _cam_init := false

func _ready() -> void:
	max_hp = 100.0
	hp = 100.0
	speed = 5.6
	display_name = "Kael"
	setup_rig(Build.hero(), 0.38, 1.55)
	add_to_group("hero")
	Game.player = self
	if Game.robe:
		put_on_robe()

func put_on_robe() -> void:
	if robe != null:
		return
	robe = Build.robe_on_hero()
	var tr: Node3D = parts["torso"]
	robe.position = Vector3(0, 0.5, 0)
	tr.add_child(robe)
	for k in ["collar", "cuff_l", "cuff_r"]:
		if parts.has(k) and is_instance_valid(parts[k]):
			parts[k].visible = false

func rip_collar() -> void:
	_fling(parts.get("collar"), Vector3(1.0, 1.6, 1.4))
	parts["collar"] = null
	Game.shake = 0.7
	Game.sfx("crack")
	Game.hud.flash(Color(1, 0.8, 0.4), 0.4)

func rip_cuffs() -> void:
	_fling(parts.get("cuff_l"), Vector3(-1.6, 1.0, 0.8))
	_fling(parts.get("cuff_r"), Vector3(1.6, 1.0, 0.8))
	parts["cuff_l"] = null
	parts["cuff_r"] = null
	Game.shake = 0.9
	Game.sfx("crack")
	Game.sfx("boom", -6.0)
	Game.hud.flash(Color(1, 0.7, 0.3), 0.5)

func _fling(n: Node3D, off: Vector3) -> void:
	if n == null or not is_instance_valid(n):
		return
	var wp := n.global_position
	var par := get_parent()
	n.get_parent().remove_child(n)
	par.add_child(n)
	n.global_position = wp
	var tw := create_tween().set_parallel(true)
	tw.tween_property(n, "global_position", wp + off, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(n, "rotation", Vector3(6.0, 4.0, 3.0), 0.7)
	tw.chain().tween_property(n, "global_position:y", 0.05, 0.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)

func _physics_process(delta: float) -> void:
	hurt_t = maxf(0.0, hurt_t - delta)
	inv_t = maxf(0.0, inv_t - delta)
	attack_cd -= delta
	if rage_t > 0.0:
		rage_t -= delta
		if rage_t <= 0.0:
			_end_rage()
	gravity(delta)
	var dir := Vector3.ZERO
	var sp := speed * (1.0 - weak) * (1.25 if rage_t > 0.0 else 1.0)
	if dead:
		pass
	elif auto_on:
		dir = auto_dir(delta)
		sp = auto_speed
	elif can_control:
		if Game.bot:
			dir = _bot(delta)
		else:
			var iv := Game.move_vector()
			if iv.length() > 0.08:
				var f := Vector3(-sin(cam_yaw), 0.0, -cos(cam_yaw))
				var r := f.cross(Vector3.UP)
				dir = (f * -iv.y + r * iv.x).limit_length(1.0)
		if dir.length() > 0.05:
			face(dir, delta)
		_actions(delta)
	if dodge_t > 0.0:
		dodge_t -= delta
		velocity.x = dodge_dir.x * 11.0
		velocity.z = dodge_dir.z * 11.0
	else:
		velocity.x = dir.x * sp + kb.x
		velocity.z = dir.z * sp + kb.z
	kb = kb.lerp(Vector3.ZERO, clampf(delta * 8.0, 0.0, 1.0))
	move_and_slide()
	animate(delta)
	_camera(delta)

func _actions(delta: float) -> void:
	if not combat:
		return
	if Game.pressed("dodge") and dodge_t <= 0.0:
		dodge_t = 0.28
		inv_t = 0.42
		dodge_dir = facing()
		var iv := Game.move_vector()
		if iv.length() > 0.2:
			var f := Vector3(-sin(cam_yaw), 0.0, -cos(cam_yaw))
			dodge_dir = (f * -iv.y + f.cross(Vector3.UP) * iv.x).normalized()
			face_instant(dodge_dir)
		Game.sfx("swing", -4.0, 1.3)
	if Game.pressed("rage") and rage_unlocked and rage >= 100.0 and rage_t <= 0.0:
		_activate_rage()
	var want_block: bool = Game.held.get("block", false) or Input.is_key_pressed(KEY_B)
	if want_block and not blocking:
		block_t = 0.0
	blocking = want_block and attack_t <= 0.0 and dodge_t <= 0.0 and heavy_pending <= 0.0
	if blocking:
		block_t += delta
	if Game.pressed("heavy") and attack_cd <= 0.0 and dodge_t <= 0.0 and not blocking:
		attack_t = 0.6
		attack_len = 0.6
		attack_cd = 0.85
		heavy_pending = 0.38
		var nh = _nearest_enemy(4.0)
		if nh != null:
			var dh: Vector3 = nh.global_position - global_position
			dh.y = 0.0
			face_instant(dh)
		kb += facing() * 2.0
		Game.sfx("swing", 0.0, 0.6)
	if heavy_pending > 0.0:
		heavy_pending -= delta
		if heavy_pending <= 0.0:
			_hit(true)
	_exec_check()
	if Game.pressed("attack") and attack_cd <= 0.0 and dodge_t <= 0.0 and not blocking:
		var near = _nearest_enemy(4.0)
		if near != null:
			var d: Vector3 = near.global_position - global_position
			d.y = 0.0
			face_instant(d)
		attack_t = attack_len
		attack_cd = 0.36
		swing_pending = 0.12
		combo = (combo + 1) % 3
		kb += facing() * 3.0
		Game.sfx("swing")
	if swing_pending > 0.0:
		swing_pending -= delta
		if swing_pending <= 0.0:
			_hit()

func _nearest_enemy(maxd: float):
	var best = null
	var bd := maxd
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.dead or not e.visible:
			continue
		var d: float = global_position.distance_to(e.global_position) - e.radius
		if d < bd:
			bd = d
			best = e
	return best

func _hit(heavy := false) -> void:
	var f := facing()
	var mult := 1.0
	if combo == 0:
		mult = 1.6
	if heavy:
		mult = 2.6
	if rage_t > 0.0:
		mult *= 2.0
	if Game.bot:
		mult *= Game.bot_dmg
	var any := false
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.dead or not e.visible:
			continue
		var d: Vector3 = e.global_position - global_position
		d.y = 0.0
		var dist: float = d.length() - e.radius
		if dist < (3.0 if heavy else 2.4) and (d.normalized().dot(f) > 0.1 or dist < 0.9):
			e.take_damage(dmg * mult, global_position)
			if heavy and e.has_method("stagger") and not e.mini:
				e.stagger(1.4)
			any = true
			if rage_unlocked and rage_t <= 0.0:
				rage = minf(100.0, rage + 8.0)
	if any:
		Game.sfx("hit", -2.0, randf_range(0.9, 1.15))
		Game.shake = maxf(Game.shake, 0.25)

func _activate_rage() -> void:
	rage = 0.0
	rage_t = 10.0
	Game.sfx("roar")
	Game.shake = 1.0
	Game.hud.flash(Color(1, 0.2, 0.05), 0.7)
	var ring := Build.tor(get_parent(), 0.9, 1.0, Build.glow(Color(1, 0.4, 0.1), 4.0), global_position + Vector3(0, 0.3, 0))
	var tw := create_tween().set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(8, 1, 8), 0.5)
	tw.tween_property(ring, "position:y", 0.2, 0.5)
	tw.chain().tween_callback(ring.queue_free)
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.dead:
			continue
		if e.global_position.distance_to(global_position) < 8.0 + e.radius:
			e.take_damage(45.0 * (Game.bot_dmg if Game.bot else 1.0), global_position)
	aura = Node3D.new()
	rig.add_child(aura)
	Build.fx(aura, Color(1.0, 0.35, 0.1), 30, 0.9, 1.2, 0.08, Vector3(0, 2.0, 0), Vector3(0, 0.9, 0))
	var l := Build.light(aura, Color(1.0, 0.35, 0.1), 2.5, 7.0, Vector3(0, 1.0, 0))
	l.shadow_enabled = false

func _end_rage() -> void:
	if aura != null and is_instance_valid(aura):
		aura.queue_free()
	aura = null

func _camera(delta: float) -> void:
	if Game.cine or Game.cam == null:
		return
	cam_yaw -= Game.look_dx * 0.0065
	Game.look_dx = 0.0
	if Input.is_key_pressed(KEY_LEFT):
		cam_yaw += 2.2 * delta
	if Input.is_key_pressed(KEY_RIGHT):
		cam_yaw -= 2.2 * delta
	var p := cam_pitch
	var off := Vector3(sin(cam_yaw) * cos(p), sin(p), cos(cam_yaw) * cos(p)) * cam_dist
	var tgt := global_position + Vector3(0, 1.35, 0)
	var want := tgt + off
	if Game.shake > 0.0:
		want += Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * Game.shake * 0.5
	if not _cam_init:
		Game.cam.global_position = want
		_cam_init = true
	else:
		Game.cam.global_position = Game.cam.global_position.lerp(want, clampf(delta * 9.0, 0.0, 1.0))
	var look := tgt + Vector3(0, 0.1, 0)
	var d := look - Game.cam.global_position
	if d.length() > 0.1 and absf(d.normalized().y) < 0.999:
		Game.cam.look_at(look, Vector3.UP)

func snap_camera_back() -> void:
	_cam_init = false
	Game.cine = false

func take_damage(amount: float, _from := Vector3.ZERO, force := false, src = null) -> void:
	if dead:
		return
	if Game.godmode and not force:
		return
	if inv_t > 0.0 and not force:
		return
	if blocking and not force:
		var fwd := _from - global_position
		fwd.y = 0.0
		if fwd.length() < 0.1 or fwd.normalized().dot(facing()) > -0.2:
			if block_t < 0.28 and src != null and is_instance_valid(src) and src.has_method("stagger"):
				Game.sfx("crack", 0.0, 1.5)
				Game.hud.flash(Color(1.0, 0.9, 0.5), 0.25)
				Game.shake = 0.5
				src.stagger(2.2)
				rage = minf(100.0, rage + 15.0)
				inv_t = 0.3
				return
			Game.sfx("hit", -4.0, 0.6)
			amount *= 0.25
			kb += (global_position - _from).normalized() * 3.0
	hp -= amount * (0.6 if rage_t > 0.0 else 1.0)
	hurt_t = 0.25
	inv_t = 0.25
	Game.shake = 0.4
	Game.sfx("hit", 0.0, 0.8)
	Game.hud.flash(Color(0.8, 0.0, 0.0), 0.25)
	if hp <= 0.0:
		hp = 0.0
		die()

func die() -> void:
	dead = true
	_end_rage()
	Game.sfx("boom")
	fell.emit()

func revive(new_hp := -1.0) -> void:
	dead = false
	pose = ""
	hp = max_hp if new_hp < 0.0 else new_hp
	inv_t = 2.0
	rig.rotation.x = 0.0

func _bot(delta: float) -> Vector3:
	var target := Vector3.INF
	var best := 9999.0
	if combat:
		for e in get_tree().get_nodes_in_group("enemy"):
			if e.dead or not e.visible or e.process_mode == Node.PROCESS_MODE_DISABLED or not e.active:
				continue
			var d: float = global_position.distance_to(e.global_position) - e.radius
			if d < best:
				best = d
				target = e.global_position
	var engaged := target != Vector3.INF
	if not engaged and Game.objective_pos != Vector3.INF:
		target = Game.objective_pos
	if target == Vector3.INF:
		return Vector3.ZERO
	var to := target - global_position
	to.y = 0.0
	if engaged:
		if best < 2.0:
			Game.just["attack"] = true
			if exec_target != null:
				Game.just["interact"] = true
		if rage >= 100.0 and rage_unlocked:
			Game.just["rage"] = true
		return to.normalized() if best > 1.6 else Vector3.ZERO
	interact_t -= delta
	if to.length() < 3.0 and interact_t <= 0.0:
		Game.just["interact"] = true
		interact_t = 0.25
	return to.normalized() if to.length() > 1.4 else Vector3.ZERO

func _find_exec():
	var best = null
	var bd := 2.6
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.dead or not e.visible or not e.has_method("stagger"):
			continue
		if e.get("executable") == true:
			var d: float = global_position.distance_to(e.global_position) - e.radius
			if d < bd:
				bd = d
				best = e
	return best

func _exec_check() -> void:
	if executing:
		return
	exec_target = _find_exec()
	var hud: Hud = Game.hud
	if exec_target != null:
		if hud.prompt == "":
			hud.prompt = "EXECUTE"
		if hud.prompt == "EXECUTE" and Game.pressed("interact"):
			_execute(exec_target)
	elif hud.prompt == "EXECUTE":
		hud.prompt = ""

func _execute(e) -> void:
	executing = true
	can_control = false
	Game.hud.prompt = ""
	var d: Vector3 = e.global_position - global_position
	d.y = 0.0
	var stand: Vector3 = e.global_position - d.normalized() * (e.radius + 0.7)
	global_position = Vector3(stand.x, global_position.y, stand.z)
	face_instant(d)
	inv_t = 3.0
	e.executable = false
	var side := d.normalized().cross(Vector3.UP)
	var look: Vector3 = e.global_position + Vector3(0, 1.2, 0)
	Game.shot(global_position + side * 3.4 + Vector3(0, 1.4, 0) - d.normalized() * 1.0, look, 0.0)
	if not Game.fast:
		Engine.time_scale = 0.35
	attack_t = 0.8
	attack_len = 0.8
	Game.sfx("swing", 0.0, 0.5)
	await get_tree().create_timer(0.35, true, false, true).timeout
	Game.sfx("crack", 0.0, 0.8)
	Game.sfx("hit")
	Game.hud.flash(Color(0.7, 0.0, 0.0), 0.35)
	Build.fx(get_parent(), Color(0.9, 0.05, 0.05), 26, 0.9, 5.0, 0.12, Vector3(0, -9, 0), look, 180.0, true)
	Game.shake = 0.9
	if is_instance_valid(e):
		e.executed = true
		e.hp = 0.0
		e._die()
	await get_tree().create_timer(0.5, true, false, true).timeout
	Engine.time_scale = 1.0
	rage = minf(100.0, rage + 20.0)
	Game.cine = false
	snap_camera_back()
	can_control = true
	executing = false

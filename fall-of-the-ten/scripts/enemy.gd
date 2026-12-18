class_name Enemy
extends Actor
## Imps, minibosses (brute / reaper) and guards.

signal killed(e)

var kind := "imp"
var active := true
var target = null
var cd := 1.0
var dmg := 8.0
var atk_range := 1.6
var aggro := 20.0
var state := "idle"
var st_t := 0.0
var mini := false
var slam := false
var patrol_a := Vector3.ZERO
var patrol_b := Vector3.ZERO
var to_b := true
var drops_key := false
var tele_cd := 3.0
var tele: Node3D = null
var strike_len := 0.55
var executable := false
var executed := false
var stagger_t := 0.0

func setup(k: String, pos: Vector3) -> void:
	kind = k
	match k:
		"imp":
			setup_rig(Build.imp(), 0.35, 1.3)
			hp = 36.0
			speed = 4.6
			dmg = 7.0
			atk_range = 1.5
		"brute":
			setup_rig(Build.brute(), 0.9, 2.8)
			hp = 320.0
			speed = 3.0
			dmg = 24.0
			atk_range = 3.2
			mini = true
			slam = true
			strike_len = 1.0
			display_name = "Gorrak, Warden of Bones"
		"reaper":
			setup_rig(Build.reaper(), 0.5, 2.0)
			hp = 260.0
			speed = 5.4
			dmg = 16.0
			atk_range = 2.3
			mini = true
			strike_len = 0.5
			display_name = "Veyra, the Soul Reaper"
		"hound":
			setup_rig(Build.hound(), 0.5, 1.0)
			hp = 30.0
			speed = 8.0
			dmg = 8.0
			atk_range = 1.7
			strike_len = 0.3
		"archer":
			setup_rig(Build.archer(), 0.35, 1.7)
			hp = 40.0
			speed = 3.8
			dmg = 9.0
			atk_range = 18.0
			strike_len = 0.7
			aggro = 26.0
		"king":
			setup_rig(Build.bone_king(), 1.0, 3.2)
			hp = 460.0
			speed = 3.2
			dmg = 26.0
			atk_range = 3.6
			mini = true
			slam = true
			strike_len = 0.9
			display_name = "Ossuar, the Bone King"
		"captain":
			setup_rig(Build.captain(), 0.6, 2.4)
			hp = 420.0
			speed = 4.0
			dmg = 20.0
			atk_range = 2.9
			mini = true
			strike_len = 0.6
			aggro = 40.0
			display_name = "Captain Brannoch, Overseer"
		"guard":
			setup_rig(Build.guard(), 0.4, 1.8)
			hp = 55.0
			speed = 3.6
			dmg = 9.0
			atk_range = 2.0
			aggro = 9.0
	max_hp = hp
	add_to_group("enemy")
	position = pos
	patrol_a = pos

func rise() -> void:
	active = false
	position.y = -2.2
	rig.visible = true
	var tw := create_tween()
	tw.tween_property(self, "position:y", 0.0, 0.7)
	await tw.finished
	active = true

func _sees(dist: float) -> bool:
	if dist < 3.5:
		return true
	if target == null:
		return false
	var to: Vector3 = target.global_position - global_position
	to.y = 0.0
	return dist < aggro and to.normalized().dot(facing()) > 0.2

func _physics_process(delta: float) -> void:
	hurt_t = maxf(0.0, hurt_t - delta)
	gravity(delta)
	if dead or not active:
		velocity.x = 0.0
		velocity.z = 0.0
		if dead:
			velocity.y = 0.0
		move_and_slide()
		animate(delta)
		return
	if stagger_t > 0.0:
		stagger_t -= delta
		velocity.x = kb.x
		velocity.z = kb.z
		kb = kb.lerp(Vector3.ZERO, clampf(delta * 6.0, 0.0, 1.0))
		move_and_slide()
		animate(delta)
		if stagger_t <= 0.0:
			executable = false
			state = "chase"
			cd = 0.8
		return
	var h = Game.player
	target = h if (h != null and is_instance_valid(h) and not h.dead) else null
	var dir := Vector3.ZERO
	var to := Vector3.ZERO
	var dist := 999.0
	if target != null:
		to = target.global_position - global_position
		to.y = 0.0
		dist = to.length() - float(target.radius)
	cd -= delta
	tele_cd -= delta
	var spd := speed
	match state:
		"idle":
			if kind == "guard" and patrol_b != Vector3.ZERO:
				var dest := patrol_b if to_b else patrol_a
				var d := dest - global_position
				d.y = 0.0
				if d.length() < 0.6:
					to_b = not to_b
				else:
					dir = d.normalized()
					face(dir, delta, 5.0)
					spd = 1.7
			if target != null and (kind != "guard" and dist < aggro or kind == "guard" and _sees(dist)):
				state = "chase"
		"chase":
			if target == null:
				state = "idle"
			else:
				face(to, delta)
				if kind == "archer":
					if dist < 6.0:
						dir = -to.normalized()
					elif dist > 14.0:
						dir = to.normalized()
					elif cd > 0.0:
						dir = to.normalized().cross(Vector3.UP) * 0.6
					if cd <= 0.0 and dist < 22.0:
						state = "windup"
						st_t = strike_len
				elif kind == "reaper" and dist > 8.0 and tele_cd <= 0.0:
					_blink(target.global_position - to.normalized() * 2.2)
				if dist > atk_range * 0.85:
					dir = to.normalized()
				elif cd <= 0.0:
					state = "windup"
					st_t = strike_len
					_show_tele()
		"windup":
			st_t -= delta
			windup = 1.0 - clampf(st_t / strike_len, 0.0, 1.0)
			if target != null:
				face(to, delta, 3.0)
			if st_t <= 0.0:
				_strike(dist)
				state = "recover"
				st_t = 0.5
				windup = 0.0
				_hide_tele()
		"recover":
			st_t -= delta
			if st_t <= 0.0:
				state = "chase"
				cd = randf_range(0.5, 1.2) if not mini else randf_range(1.0, 1.8)
	velocity.x = dir.x * spd + kb.x
	velocity.z = dir.z * spd + kb.z
	kb = kb.lerp(Vector3.ZERO, clampf(delta * 7.0, 0.0, 1.0))
	move_and_slide()
	animate(delta)

func _show_tele() -> void:
	if slam:
		tele = Node3D.new()
		tele.position = Vector3(0, 0.06, 0)
		add_child(tele)
		Build.cyl(tele, 4.2, 4.2, 0.04, Build.ghost(Color(1.0, 0.15, 0.1), 0.35, 2.0), Vector3.ZERO, Vector3.ZERO, 32)

func _hide_tele() -> void:
	if tele != null and is_instance_valid(tele):
		tele.queue_free()
	tele = null

func _blink(p: Vector3) -> void:
	tele_cd = 4.0
	Build.fx(get_parent(), Color(0.3, 1.0, 0.95), 18, 0.6, 3.0, 0.1, Vector3(0, 1, 0), global_position + Vector3(0, 1, 0), 180.0, true)
	global_position = Vector3(p.x, global_position.y, p.z)
	Build.fx(get_parent(), Color(0.3, 1.0, 0.95), 18, 0.6, 3.0, 0.1, Vector3(0, 1, 0), global_position + Vector3(0, 1, 0), 180.0, true)

func _strike(dist: float) -> void:
	attack_t = 0.3
	attack_len = 0.3
	Game.sfx("swing", -3.0, 0.8)
	if target == null:
		return
	if kind == "archer":
		var pr := Proj.new()
		pr.color = Color(0.5, 1.0, 0.4)
		pr.dmg = dmg
		get_parent().add_child(pr)
		pr.global_position = global_position + Vector3(0, 1.3, 0) + facing() * 0.5
		pr.vel = (target.global_position + Vector3(0, 1.0, 0) - pr.global_position).normalized() * 14.0
		cd = randf_range(1.6, 2.6)
		return
	if slam:
		Game.shake = 0.9
		Game.sfx("boom", -4.0)
		var ring := Build.tor(get_parent(), 0.9, 1.0, Build.glow(Color(1, 0.4, 0.1), 3.0), global_position + Vector3(0, 0.3, 0))
		var tw := create_tween().set_parallel(true)
		tw.tween_property(ring, "scale", Vector3(4.5, 1, 4.5), 0.35)
		tw.chain().tween_callback(ring.queue_free)
		var dc: float = global_position.distance_to(target.global_position)
		if dc < 4.2:
			target.take_damage(dmg, global_position, false, self)
	elif dist < atk_range * 1.3:
		target.take_damage(dmg, global_position, false, self)
		if kind == "reaper":
			var p: Vector3 = target.global_position + (global_position - target.global_position).normalized().rotated(Vector3.UP, 2.4) * 2.4
			if randf() < 0.5:
				_blink(p)

func snap() -> void:
	# stealth kill: the hero breaks the guard's neck
	if dead:
		return
	hp = 0.0
	_die()

func take_damage(a: float, from := Vector3.ZERO, _force := false) -> void:
	if dead or not active:
		return
	hp -= a
	hurt_t = 0.25
	var d := global_position - from
	d.y = 0.0
	kb = d.normalized() * (4.5 if not mini else 1.2)
	if state == "idle":
		state = "chase"
	if state == "windup" and not mini:
		state = "recover"
		st_t = 0.35
		windup = 0.0
		_hide_tele()
	if hp <= 0.0:
		_die()
	elif not executable and hp <= max_hp * (0.2 if mini else 0.28) and kind != "guard":
		stagger(3.5)
		executable = true

func stagger(t: float) -> void:
	if dead:
		return
	stagger_t = t
	state = "stagger"
	windup = 0.0
	_hide_tele()
	Build.fx(get_parent(), Color(1.0, 0.9, 0.4), 8, 0.5, 2.0, 0.08, Vector3(0, 1, 0), global_position + Vector3(0, 1.6, 0), 180.0, true)

func _die() -> void:
	dead = true
	state = "dead"
	windup = 0.0
	_hide_tele()
	collision_layer = 0
	Game.sfx("crack")
	var par := get_parent()
	if par != null:
		var nh := 1
		var nr := 0
		if mini:
			nh = 4
			nr = 3
		elif executed:
			nh = 2
			nr = 2
		elif randf() < 0.35:
			nr = 1
		else:
			nh = 1 if randf() < 0.45 else 0
		for i in nh:
			Orb.drop(par, global_position, "hp", 18.0)
		for i in nr:
			Orb.drop(par, global_position, "rage", 22.0)
	if Game.boss == self:
		Game.boss = null
	killed.emit(self)
	var tw := create_tween()
	tw.tween_interval(2.0)
	tw.tween_property(rig, "scale", Vector3.ZERO, 0.8)
	tw.tween_callback(queue_free)

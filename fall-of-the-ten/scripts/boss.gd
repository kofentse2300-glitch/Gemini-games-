class_name GodOfDeath
extends Actor
## Mortuun, God of Death. Three phases.

signal phase_changed(n)
signal defeated
signal summon_request(count)

var phase := 1
var active := false
var busy := false
var trans := false
var invuln := false
var cd := 2.0
var target = null
var tele_nodes: Array = []
var center := Vector3.ZERO
var beam: Node3D = null
var kind := "death"

func _ready() -> void:
	display_name = "Mortuun, God of Death"
	max_hp = 800.0
	if kind == "famine":
		display_name = "Ghorra, God of Famine"
		max_hp = 950.0
	hp = max_hp
	setup_rig(Build.famine_god() if kind == "famine" else Build.god_of_death(), 1.2, 3.4)
	rig.scale = Vector3.ONE * 1.9
	base_scale = rig.scale
	radius = 1.5
	speed = 3.2
	add_to_group("enemy")

func phase_marks() -> Array:
	return [0.66, 0.33]

func _physics_process(delta: float) -> void:
	hurt_t = maxf(0.0, hurt_t - delta)
	gravity(delta)
	var dir := Vector3.ZERO
	if not dead and active and not trans:
		var h = Game.player
		target = h if (h != null and is_instance_valid(h) and not h.dead) else null
		if target != null and not busy:
			var to: Vector3 = target.global_position - global_position
			to.y = 0.0
			face(to, delta, 4.0)
			var dist := to.length()
			if dist > 6.0:
				dir = to.normalized()
			cd -= delta
			if cd <= 0.0:
				_run_attack()
	velocity.x = dir.x * (speed + phase * 0.5)
	velocity.z = dir.z * (speed + phase * 0.5)
	if dead:
		velocity = Vector3.ZERO
	move_and_slide()
	animate(delta)

func take_damage(a: float, _from := Vector3.ZERO, _force := false) -> void:
	if dead or invuln or not active:
		return
	hp -= a
	hurt_t = 0.12
	if phase == 1 and hp <= max_hp * 0.66:
		hp = maxf(hp, max_hp * 0.655)
		_transition(2)
	elif phase == 2 and hp <= max_hp * 0.33:
		hp = maxf(hp, max_hp * 0.325)
		_transition(3)
	elif hp <= 0.0:
		hp = 0.0
		_die()

func _transition(n: int) -> void:
	trans = true
	invuln = true
	_clear_tele()
	phase = n
	Game.sfx("roar")
	Game.shake = 1.2
	phase_changed.emit(n)
	windup = 1.0
	await Game.wait(2.6)
	windup = 0.0
	if n >= 2:
		summon_request.emit(3 if n == 2 else 4)
	invuln = false
	trans = false
	cd = 1.2

func _die() -> void:
	dead = true
	trans = true
	invuln = true
	_clear_tele()
	Game.sfx("roar")
	defeated.emit()

func _w(t: float) -> bool:
	await Game.wait(t)
	return not (trans or dead)

func _clear_tele() -> void:
	for n in tele_nodes:
		if is_instance_valid(n):
			n.queue_free()
	tele_nodes.clear()
	if beam != null and is_instance_valid(beam):
		beam.queue_free()
	beam = null
	windup = 0.0
	if rig != null:
		rig.visible = true

func _telegraph(pos: Vector3, r: float, col := Color(1.0, 0.15, 0.15)) -> Node3D:
	var n := Node3D.new()
	n.position = Vector3(pos.x, 0.07, pos.z)
	get_parent().add_child(n)
	Build.cyl(n, r, r, 0.04, Build.ghost(col, 0.35, 2.0), Vector3.ZERO, Vector3.ZERO, 32)
	tele_nodes.append(n)
	return n

func _run_attack() -> void:
	busy = true
	var pool: Array = []
	match phase:
		1: pool = ["sweep", "volley", "sweep"] if kind == "death" else ["sweep", "summon", "volley"]
		2: pool = ["sweep", "volley", "spikes", "slam", "summon"]
		3: pool = ["beam", "spiral", "slam", "spikes", "sweep", "spiral"]
	var pick: String = pool[randi() % pool.size()]
	if pick == "summon":
		var n_alive := 0
		for e in get_tree().get_nodes_in_group("enemy"):
			if e != self and not e.dead:
				n_alive += 1
		if n_alive >= 4:
			pick = "volley"
	match pick:
		"sweep": await _sweep()
		"volley": await _volley()
		"spikes": await _spikes()
		"slam": await _slam()
		"summon": await _summon()
		"beam": await _beam()
		"spiral": await _spiral()
	busy = false
	cd = maxf(0.6, 2.2 - phase * 0.4) + randf() * 0.6

func _hurt_hero(a: float) -> void:
	if target != null and is_instance_valid(target):
		target.take_damage(a, global_position)

func _sweep() -> void:
	var tl := _telegraph(global_position, 8.0)
	windup = 1.0
	if not await _w(1.0):
		return
	windup = 0.0
	attack_t = 0.4
	attack_len = 0.4
	Game.sfx("swing", 0.0, 0.6)
	Game.shake = 0.6
	if target != null and global_position.distance_to(target.global_position) < 8.0 + target.radius:
		_hurt_hero(24.0)
	if is_instance_valid(tl):
		tl.queue_free()
	await _w(0.6)

func _volley() -> void:
	windup = 0.6
	if not await _w(0.6):
		return
	windup = 0.0
	for i in 5:
		if target == null:
			break
		_shoot(target.global_position + Vector3(0, 1.0, 0), (i - 2) * 0.12)
		attack_t = 0.3
		if not await _w(0.28):
			return
	await _w(0.4)

func _shoot(at: Vector3, yaw_off: float) -> void:
	var p := Proj.new()
	if kind == "famine":
		p.color = Color(1.0, 0.85, 0.2)
	get_parent().add_child(p)
	p.global_position = global_position + Vector3(0, 3.0, 0) + facing() * 1.5
	var d := (at - p.global_position).normalized().rotated(Vector3.UP, yaw_off)
	p.vel = d * 11.0
	p.dmg = 11.0 + phase * 2.0
	Game.sfx("magic", -8.0)

func _spikes() -> void:
	var pts: Array = []
	if target != null:
		pts.append(target.global_position)
		for i in 5:
			var a := randf() * TAU
			pts.append(target.global_position + Vector3(cos(a), 0, sin(a)) * randf_range(3.0, 8.0))
	var tls: Array = []
	for p in pts:
		tls.append(_telegraph(p, 2.3, Color(1.0, 0.35, 0.1)))
	windup = 0.7
	if not await _w(1.2):
		return
	windup = 0.0
	Game.sfx("boom", -4.0)
	Game.shake = 0.5
	var made: Array = []
	for p in pts:
		for k in 5:
			var a2 := TAU * k / 5.0
			made.append(Build.cone(get_parent(), 0.28, 2.4, Build.M(Color(0.15, 0.1, 0.14), 0.5, 0.6), Vector3(p.x + cos(a2) * 1.2, 1.0, p.z + sin(a2) * 1.2)))
		made.append(Build.cone(get_parent(), 0.4, 3.2, Build.M(Color(0.15, 0.1, 0.14), 0.5, 0.6), Vector3(p.x, 1.4, p.z)))
		if target != null and Vector2(target.global_position.x - p.x, target.global_position.z - p.z).length() < 2.3:
			_hurt_hero(20.0)
	var spikes_alive := made
	await _w(0.5)
	for s in spikes_alive:
		if is_instance_valid(s):
			s.queue_free()
	for n in tls:
		if is_instance_valid(n):
			n.queue_free()

func _slam() -> void:
	rig.visible = false
	Build.fx(get_parent(), Color(0.75, 0.4, 1.0), 30, 0.8, 4.0, 0.12, Vector3(0, 2, 0), global_position + Vector3(0, 2, 0), 180.0, true)
	if target == null:
		rig.visible = true
		return
	var land: Vector3 = target.global_position
	var tl := _telegraph(land, 5.5)
	if not await _w(1.4):
		return
	global_position = Vector3(land.x, global_position.y, land.z)
	rig.visible = true
	Game.sfx("boom")
	Game.shake = 1.1
	attack_t = 0.4
	Build.fx(get_parent(), Color(0.75, 0.4, 1.0), 30, 0.8, 4.0, 0.12, Vector3(0, 2, 0), global_position + Vector3(0, 1, 0), 180.0, true)
	if target != null and Vector2(target.global_position.x - land.x, target.global_position.z - land.z).length() < 5.5:
		_hurt_hero(28.0)
	if is_instance_valid(tl):
		tl.queue_free()
	await _w(0.8)

func _summon() -> void:
	windup = 1.0
	Game.sfx("magic")
	if not await _w(1.2):
		return
	windup = 0.0
	summon_request.emit(3)
	await _w(1.0)

func _beam() -> void:
	beam = Node3D.new()
	beam.position = Vector3(0, 1.3, 0)
	add_child(beam)
	var bm := Build.box(beam, Vector3(0.3, 0.3, 22.0), Build.ghost(Color(0.8, 0.4, 1.0), 0.25, 3.0), Vector3(0, 0, 11.5))
	windup = 0.5
	if not await _w(1.0):
		return
	bm.material_override = Build.glow(Color(0.85, 0.5, 1.0), 6.0)
	bm.scale = Vector3(2.0, 2.0, 1.0)
	Game.sfx("roar")
	var t_left := 4.5
	var hit_cd := 0.0
	var ang := randf() * TAU
	while t_left > 0.0:
		await get_tree().physics_frame
		if trans or dead:
			_clear_tele()
			return
		var dt := get_physics_process_delta_time()
		t_left -= dt
		hit_cd -= dt
		ang += dt * 1.5
		beam.rotation.y = ang
		if target != null and hit_cd <= 0.0:
			var bd := Vector3(sin(ang), 0, cos(ang))
			var rel: Vector3 = target.global_position - global_position
			rel.y = 0.0
			var along := rel.dot(bd)
			var side := (rel - bd * along).length()
			if along > 0.0 and along < 22.0 and side < 1.0 and target.inv_t <= 0.0:
				_hurt_hero(16.0)
				hit_cd = 0.6
	if beam != null and is_instance_valid(beam):
		beam.queue_free()
	beam = null
	windup = 0.0
	await _w(0.6)

func _spiral() -> void:
	windup = 0.8
	if not await _w(0.8):
		return
	windup = 0.0
	for wv in 3:
		var off := wv * 0.22
		for k in 14:
			var a := TAU * k / 14.0 + off
			var p := Proj.new()
			if kind == "famine":
				p.color = Color(1.0, 0.85, 0.2)
			get_parent().add_child(p)
			p.global_position = global_position + Vector3(0, 1.4, 0)
			p.vel = Vector3(cos(a), 0, sin(a)) * 8.5
			p.dmg = 12.0
		Game.sfx("magic", -6.0)
		if not await _w(0.9):
			return
	await _w(0.4)

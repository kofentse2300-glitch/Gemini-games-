extends LevelBase
## Chapter 1: Chains. The slave camp, the angel's gift, the escape.

const INTRO := [
	"In the beginning there was the Absolute — the one god, maker of all things.",
	"He gave ten mortals the power of gods, to rule beside him.",
	"The Ten betrayed him. They sealed the Absolute beyond the sky.",
	"Then they chained humanity to their fields — to grow their harvests, and to starve.",
	"Among the chained, one man was still not broken.",
]

var guards: Array = []
var key_node: Node3D = null
var has_key := false
var gate_open := false
var doors := {}
var angel: Node3D = null
var gate_pos := Vector3(0, 0, 66)

func _build() -> void:
	World.environment(self, {"sky_top": Color(0.16, 0.22, 0.42), "sky_horizon": Color(0.95, 0.62, 0.4), "ground": Color(0.3, 0.22, 0.15),
		"ambient": Color(0.42, 0.4, 0.5), "ambient_e": 0.45, "fog": Color(0.6, 0.52, 0.5), "fog_d": 0.004, "exposure": 0.85, "contrast": 1.12, "sat": 1.0,
		"sun": Color(1.0, 0.78, 0.58), "sun_e": 1.05, "sun_rot": Vector3(-26, 150, 0)})
	var sand := Build.tex_mat(Color(0.33, 0.28, 0.22), Color(0.56, 0.48, 0.38), 0.012, 0.95, 3.5, 0.11)
	World.ground(self, Vector2(500, 500), sand, Vector3(0, 0, 20))
	var rock := Build.tex_mat(Color(0.3, 0.22, 0.17), Color(0.5, 0.4, 0.3), 0.03, 0.9, 5.0, 0.15)
	for i in 14:
		var a := randf() * TAU
		World.dune(self, Vector3(cos(a), 0, sin(a)) * randf_range(70.0, 160.0) + Vector3(0, 0, 20), randf_range(14.0, 30.0), sand)
	for i in 10:
		World.rock(self, Vector3(randf_range(-80, 80), 0, randf_range(80, 160)), randf_range(1.5, 4.0), rock)
	# camp walls
	World.fence(self, Vector3(-30, 0, -25), Vector3(-30, 0, 66))
	World.fence(self, Vector3(30, 0, -25), Vector3(30, 0, 66))
	World.fence(self, Vector3(-30, 0, -25), Vector3(30, 0, -25))
	World.fence(self, Vector3(-30, 0, 66), Vector3(-9, 0, 66))
	World.fence(self, Vector3(9, 0, 66), Vector3(30, 0, 66))
	doors = World.gate(self, gate_pos)
	World.crops(self, Rect2(-27, -22, 54, 38), 9000, Color(1.0, 0.9, 0.6))
	World.crops(self, Rect2(-27, 16, 12, 44), 2200, Color(0.8, 0.85, 0.5))
	World.crops(self, Rect2(15, 16, 12, 44), 2200, Color(0.8, 0.85, 0.5))
	World.hut(self, Vector3(-22, 0, 34), 0.3)
	World.hut(self, Vector3(-22, 0, 50), -0.2)
	World.hut(self, Vector3(21, 0, 40), PI)
	World.god_statue(self, Vector3(0, 0, -70), 1.4)
	for z in [14.0, 30.0, 46.0, 60.0]:
		World.torch(self, Vector3(-6, 0, z))
		if z > 40.0:
			World.torch(self, Vector3(6, 0, z))
	for i in 6:
		var s := Build.slave(i)
		s.position = Vector3(-18 + i * 6.5, 0, -10 + (i % 3) * 8)
		s.rotation.y = randf() * TAU
		add_child(s)
		var p: Dictionary = s.get_meta("parts")
		p.torso.rotation.x = 0.9
		var tw := create_tween().set_loops()
		tw.tween_property(p.torso, "rotation:x", 1.15, 1.0 + i * 0.1)
		tw.tween_property(p.torso, "rotation:x", 0.85, 1.0 + i * 0.1)
		p.arm_l.rotation.x = -1.0
		p.arm_r.rotation.x = -1.1
	for i in 3:
		var g := Build.guard()
		g.position = Vector3(-26 + i * 26, 0, -22)
		g.rotation.y = 0.0
		add_child(g)

func _spawn_guards() -> void:
	var defs := [
		[Vector3(-10, 0, 30), Vector3(10, 0, 32), false],
		[Vector3(-7, 0, 60), Vector3(-1.5, 0, 60), false],
		[Vector3(1.5, 0, 60), Vector3(7, 0, 60), true],
	]
	for d in defs:
		var e := spawn_enemy("guard", d[0], false)
		e.patrol_b = d[1]
		e.drops_key = d[2]
		e.killed.connect(_on_guard_killed)
		guards.append(e)

func _on_guard_killed(e: Enemy) -> void:
	if e.drops_key:
		key_node = Node3D.new()
		key_node.position = e.global_position + Vector3(0, 0.5, 0)
		add_child(key_node)
		Build.tor(key_node, 0.06, 0.11, Build.glow(Color(1.0, 0.85, 0.3), 3.0), Vector3(0, 0.15, 0))
		Build.box(key_node, Vector3(0.04, 0.3, 0.04), Build.glow(Color(1.0, 0.85, 0.3), 3.0), Vector3(0, -0.05, 0))
		var l := Build.light(key_node, Color(1.0, 0.85, 0.3), 1.5, 4.0)
		l.shadow_enabled = false
		var tw := key_node.create_tween().set_loops()
		tw.tween_property(key_node, "rotation:y", TAU, 2.0).from(0.0)

func _strip_chains() -> void:
	for k in ["collar", "cuff_l", "cuff_r"]:
		var n: Node3D = hero.parts.get(k)
		if n != null and is_instance_valid(n):
			n.queue_free()
			hero.parts[k] = null

func run() -> String:
	var hud: Hud = Game.hud
	begin()
	_build()
	hero = spawn_hero(Vector3(0, 0, 2))
	hero.face_instant(Vector3(0, 0, 1))
	hero.cam_yaw = PI
	Game.ambient("wind", -16)
	if not Game.retry:
		await _intro()
	else:
		_strip_chains()
		hero.position = Vector3(0, 0, 4)
		await hud.fade(0.0, 0.8)
	hud.set_objective("Reach the gate. Take the key from the guard.")
	_spawn_guards()
	control(true, true)
	hud.toast("Walk up behind a guard and SNAP NECK. Or fight them.", 5.0)
	while result == "" and not gate_open:
		await get_tree().process_frame
		_update_play()
	if result == "retry":
		return "retry"
	control(false)
	hud.prompt = ""
	Game.objective_pos = Vector3.INF
	hud.set_objective("")
	await _gate_scene()
	return "next"

func _update_play() -> void:
	var hud: Hud = Game.hud
	# objective marker
	if has_key:
		Game.objective_pos = gate_pos
	elif key_node != null and is_instance_valid(key_node):
		Game.objective_pos = key_node.global_position
	else:
		Game.objective_pos = guards[2].global_position if not guards[2].dead else gate_pos
	var p := ""
	var g: Enemy = null
	for e in guards:
		if is_instance_valid(e) and not e.dead and e.global_position.distance_to(hero.global_position) < 2.4:
			g = e
	if key_node != null and is_instance_valid(key_node) and key_node.global_position.distance_to(hero.global_position) < 2.8:
		p = "TAKE KEY"
	elif has_key and hero.global_position.distance_to(gate_pos) < 7.0:
		p = "OPEN GATE"
	elif g != null:
		p = "SNAP NECK"
	set_prompt(p)
	if p != "" and Game.pressed("interact"):
		match p:
			"TAKE KEY":
				key_node.queue_free()
				key_node = null
				has_key = true
				Game.sfx("ui")
				hud.toast("Gate key acquired. Reach the gate!", 3.0)
			"OPEN GATE":
				gate_open = true
			"SNAP NECK":
				_snap(g)

func _snap(g: Enemy) -> void:
	hero.can_control = false
	var d := g.global_position - hero.global_position
	d.y = 0.0
	var behind := g.global_position - g.facing() * 0.8
	hero.global_position = Vector3(behind.x, hero.global_position.y, behind.z)
	hero.face_instant(g.global_position - hero.global_position)
	hero.attack_t = 0.5
	hero.attack_len = 0.5
	await Game.wait(0.25)
	g.snap()
	Game.shake = 0.6
	Game.hud.flash(Color(1, 1, 1), 0.2)
	await Game.wait(0.5)
	hero.can_control = true

func _intro() -> void:
	var hud: Hud = Game.hud
	await hud.fade(1.0, 0.0)
	Game.cut(Vector3(0, 30, -60), Vector3(0, 4, 20))
	for line in INTRO:
		await hud.show_card(line, 4.6, 38)
	hero.pose = "slump"
	Game.cut(Vector3(-34, 20, -20), Vector3(0, 1, 12))
	await hud.fade(0.0, 1.8)
	await Game.shot(Vector3(12, 5, -10), Vector3(0, 1, 6), 7.0)
	await Game.shot(Vector3(2.0, 1.3, 4.6), Vector3(0, 0.9, 2), 2.5)
	await hud.say("Kael", "Another day. Another harvest I'm not allowed to eat.")
	await hud.say("Kael", "The Ten take everything. Even hunger doesn't feel like mine anymore.")
	# the angel descends
	angel = Build.angel()
	angel.position = Vector3(2.6, 22, 3.8)
	add_child(angel)
	var beam := Node3D.new()
	beam.position = Vector3(2.6, 0, 3.8)
	add_child(beam)
	Build.cyl(beam, 0.9, 0.9, 40.0, Build.ghost(Color(1.0, 0.9, 0.55), 0.22, 3.0), Vector3(0, 20, 0), Vector3.ZERO, 20)
	Game.sfx("magic")
	await Game.shot(Vector3(-2.4, 1.8, 0.4), Vector3(2.6, 6, 3.8), 1.0)
	var tw := create_tween()
	tw.tween_property(angel, "position:y", 1.1, 3.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	angel.rotation.y = atan2(-2.6, -3.8 + 2.0)
	await Game.shot(Vector3(-2.0, 1.6, 0.6), Vector3(2.6, 1.7, 3.8), 3.0)
	beam.queue_free()
	await hud.say("Seraphine", "Kael. Don't look up, and don't speak. The overseers must not see me.")
	await hud.say("Kael", "...Are you a dream? Starvation does that, you know.")
	await hud.say("Seraphine", "I served the Absolute — the god the Ten betrayed and sealed away.")
	await hud.say("Seraphine", "I cannot break his seal. But I can give you a piece of the power they stole. Enough to make gods bleed.")
	await hud.say("Kael", "Why me? Look at me. I'm five foot three and I haven't eaten in days.")
	await hud.say("Seraphine", "Because you are still standing. Because you refuse to kneel. Take it, Kael.")
	Game.sfx("magic")
	Game.shot(Vector3(-1.8, 1.3, 2.9), Vector3(0, 1.0, 2.0), 0.0)
	hero.pose = "kneel"
	await Game.wait(0.5)
	hud.flash(Color(1.0, 0.9, 0.5), 1.2)
	Game.shake = 1.0
	Build.fx(hero.rig, Color(1.0, 0.85, 0.35), 40, 1.6, 2.0, 0.05, Vector3(0, 1.5, 0), Vector3(0, 1.0, 0), 180.0, true)
	var gl := Build.light(hero.rig, Color(1.0, 0.8, 0.3), 2.0, 6.0, Vector3(0, 1.2, 0.4))
	gl.shadow_enabled = false
	get_tree().create_timer(3.0).timeout.connect(gl.queue_free)
	hero.smile(false)
	await Game.wait(1.5)
	await Game.shot(Vector3(0.6, 1.9, 3.6), Vector3(0, 1.8, 2.0), 0.0)
	await hud.mash("RIP OFF THE COLLAR!")
	hero.rip_collar()
	await Game.wait(0.9)
	await hud.say("Kael", "Aaagh— ...I can breathe.", 1.8)
	await hud.mash("BREAK THE CUFFS!")
	hero.rip_cuffs()
	hero.pose = ""
	await Game.wait(1.0)
	await Game.shot(Vector3(2.4, 1.4, 5.8), Vector3(0, 1.2, 2.2), 1.8)
	await hud.say("Kael", "I can feel it. Every chain they put on me... it was never strong enough.")
	await hud.say("Seraphine", "The gate lies north. The guards carry the key. Be silent, or be loud — the choice is yours.")
	var tw2 := create_tween()
	tw2.tween_property(angel, "position", Vector3(2.0, 3.5, 8.0), 1.5)
	tw2.tween_property(angel, "scale", Vector3.ZERO, 0.4)
	tw2.tween_callback(angel.queue_free)

func _gate_scene() -> void:
	var hud: Hud = Game.hud
	Game.sfx("boom")
	var d := hero.global_position
	await Game.shot(Vector3(0, 3.5, gate_pos.z - 12), Vector3(0, 3, gate_pos.z), 1.0)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(doors["l"], "rotation:y", 1.6, 3.0)
	tw.tween_property(doors["r"], "rotation:y", -1.6, 3.0)
	Game.shake = 0.5
	await Game.wait(3.2)
	var a := Build.angel()
	a.position = hero.global_position + Vector3(2.4, 1.1, 1.5)
	a.rotation.y = atan2(-2.4, -1.5)
	add_child(a)
	Game.sfx("magic", -6.0)
	await Game.shot(Vector3(-3.5, 1.7, hero.global_position.z - 3.5), Vector3(0.5, 1.5, hero.global_position.z + 1), 2.0)
	await hud.say("Seraphine", "The Ten will feel this. Every field, every chain, every starving child — they will hear what you have done tonight.")
	await hud.say("Seraphine", "Tell me, Kael... which god shall we kill first?")
	await Game.shot(Vector3(1.8, 1.5, hero.global_position.z + 4.0), Vector3(0, 1.4, hero.global_position.z), 1.5)
	hero.smile(true)
	await hud.say("Kael", "The god of death.")
	await hud.say("Seraphine", "...Bold. Then follow me.")
	await hud.fade(1.0, 1.5)

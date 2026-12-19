extends LevelBase
## Chapter 4: The Pit of Echoes. Light four braziers (each calls an ambush), then break the Bone King.

var braziers: Array = []
var lit: Array = []
var gate_door: StaticBody3D = null
var king_done := false

func _build() -> void:
	World.environment(self, {"sky": false, "bg": Color(0.03, 0.01, 0.03), "ambient": Color(0.35, 0.2, 0.3), "ambient_e": 0.8,
		"fog": Color(0.18, 0.05, 0.1), "fog_d": 0.016, "contrast": 1.1})
	var dl := DirectionalLight3D.new()
	dl.light_color = Color(0.9, 0.5, 0.45)
	dl.light_energy = 0.4
	dl.rotation_degrees = Vector3(-55, 30, 0)
	add_child(dl)
	var rock := Build.tex_mat(Color(0.07, 0.05, 0.07), Color(0.22, 0.16, 0.18), 0.02, 0.85, 5.0, 0.12)
	World.ground(self, Vector2(80, 80), rock, Vector3(0, 0, 0))
	World.ground(self, Vector2(40, 40), rock, Vector3(0, 0, 62))
	World.ground(self, Vector2(14, 30), rock, Vector3(0, 0, 36))
	for i in 28:
		var a := TAU * i / 28.0
		World.wall_box(self, Vector3(6.5, 12.0, 1.6), rock, Vector3(sin(a) * 36.0, 5.0, cos(a) * 36.0 - 0.0), Vector3(0, a, 0))
	World.wall_box(self, Vector3(40, 12, 1.6), rock, Vector3(0, 5, 83))
	World.wall_box(self, Vector3(1.6, 12, 30), rock, Vector3(-20, 5, 62))
	World.wall_box(self, Vector3(1.6, 12, 30), rock, Vector3(20, 5, 62))
	World.wall_box(self, Vector3(14, 12, 1.6), rock, Vector3(0, 5, -37))
	World.lava(self, Vector3(0, -0.5, 36), Vector2(200, 24))
	World.stalactites(self, Rect2(-30, -30, 60, 110), 40, 26.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for i in 18:
		World.bones(self, Vector3(rng.randf_range(-28, 28), 0, rng.randf_range(-28, 28)))
	for k in 6:
		var a2 := TAU * k / 6.0
		World.pillar(self, Vector3(sin(a2) * 30.0, 0, cos(a2) * 30.0), 16.0, rock)
	for p in [Vector3(-17, 0, -17), Vector3(17, 0, -17), Vector3(-17, 0, 17), Vector3(17, 0, 17)]:
		var b := Build.brazier()
		b.position = p
		add_child(b)
		braziers.append(b)
		lit.append(false)
		var ring := Build.tor(self, 1.4, 1.55, Build.glow(Color(0.5, 1.0, 0.85), 1.5), p + Vector3(0, 0.03, 0))
	gate_door = StaticBody3D.new()
	gate_door.position = Vector3(0, 0, 22)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(14, 9, 1.4)
	cs.shape = bs
	cs.position.y = 4.5
	gate_door.add_child(cs)
	Build.box(gate_door, Vector3(14, 9, 1.4), rock, Vector3(0, 4.5, 0))
	Build.box(gate_door, Vector3(2, 6, 0.2), Build.glow(Color(1.0, 0.25, 0.15), 1.6), Vector3(0, 4.5, -0.75))
	add_child(gate_door)
	World.torch(self, Vector3(-5, 0, 60), Color(0.9, 0.4, 0.2), 1.6)
	World.torch(self, Vector3(5, 0, 80), Color(0.9, 0.4, 0.2), 1.6)

func _wave(i: int) -> void:
	var c: Vector3 = braziers[i].position
	var spots := []
	for k in 6:
		var a := TAU * k / 6.0
		spots.append(Vector3(clampf(c.x * 0.3 + cos(a) * 8.0, -30, 30), 0, clampf(c.z * 0.3 + sin(a) * 8.0, -30, 30)))
	match i:
		0:
			for k in 4:
				spawn_enemy("imp", spots[k])
		1:
			for k in 2:
				spawn_enemy("hound", spots[k])
			for k in 2:
				spawn_enemy("imp", spots[k + 2])
		2:
			for k in 2:
				spawn_enemy("archer", spots[k])
			for k in 3:
				spawn_enemy("imp", spots[k + 2])
		3:
			spawn_enemy("reaper", spots[0])
			for k in 2:
				spawn_enemy("hound", spots[k + 1])

func run() -> String:
	var hud: Hud = Game.hud
	begin()
	_build()
	Game.ambient("drone", -8)
	hero = spawn_hero(Vector3(0, 0, -30))
	hero.cam_yaw = PI
	hero.rage_unlocked = true
	hero.rage = maxf(hero.rage, 40.0)
	hero.hp = hero.max_hp
	if not Game.retry:
		await hud.fade(1.0, 0.0)
		Game.cut(Vector3(0, 4, -40), Vector3(0, 2, 0))
		await hud.show_card("CHAPTER IV\nThe Pit of Echoes", 3.2, 44)
		await hud.fade(0.0, 1.5)
		await Game.shot(Vector3(0, 14, -34), Vector3(0, 0, 10), 5.0)
		await hud.say("Seraphine", "The Pit is sealed by the dead king's will. Four flames lit with a living hand will break it.", 4.0)
		await hud.say("Kael", "And every flame calls something hungry. Fine. I'm hungry too.", 3.0)
	else:
		await hud.fade(0.0, 0.8)
	control(true, true)
	hud.set_objective("Light the four braziers. Survive what they summon.")
	var lit_count := 0
	while result == "" and lit_count < 4:
		await get_tree().process_frame
		var nxt := -1
		var bd := 9999.0
		for i in 4:
			if not lit[i]:
				var d: float = hero.global_position.distance_to(braziers[i].position)
				if d < bd:
					bd = d
					nxt = i
		var calm := alive_count() == 0 and not reviving
		Game.objective_pos = braziers[nxt].position if (nxt >= 0 and calm) else Vector3.INF
		if nxt >= 0 and calm and bd < 3.0:
			set_prompt("LIGHT BRAZIER")
			if Game.pressed("interact"):
				lit[nxt] = true
				lit_count += 1
				var fl: Node3D = braziers[nxt].get_meta("flame")
				fl.visible = true
				Game.sfx("magic")
				Game.shake = 0.5
				hud.toast("Brazier %d / 4 lit — something answers the flame!" % lit_count, 2.5)
				set_prompt("")
				_wave(nxt)
		else:
			set_prompt("")
	await wait_clear()
	if result == "retry":
		return "retry"
	# gate opens
	control(false)
	hud.set_objective("")
	Game.objective_pos = Vector3.INF
	Game.sfx("boom")
	await Game.shot(Vector3(0, 6, 4), Vector3(0, 4, 22), 1.5)
	var tw := create_tween()
	tw.tween_property(gate_door, "position:y", -10.0, 3.0)
	Game.shake = 0.7
	await Game.wait(3.2)
	gate_door.queue_free()
	await hud.say("Seraphine", "The way is open. But the Bone King will not give up his hall quietly.", 3.0)
	control(true, true)
	hud.set_objective("Cross the bridge and destroy Ossuar, the Bone King.")
	Game.objective_pos = Vector3(0, 0, 55)
	await _until_z(48.0)
	if result == "retry":
		return "retry"
	control(false)
	var hp := hero.global_position
	Game.shot(hp + Vector3(3, 2, 6), hp + Vector3(0, 2, 20), 0.0)
	await hud.say("Ossuar", "Mortal flesh... in the Pit of Echoes? I will hang your ribs from my throne.", 3.4)
	control(true, true)
	var king := spawn_enemy("king", Vector3(0, 0, 70))
	for k in 2:
		spawn_enemy("imp", Vector3(-6 + k * 12, 0, 68))
	await wait_clear()
	Game.boss = null
	if result == "retry":
		return "retry"
	hero.hp = hero.max_hp
	Game.objective_pos = Vector3(0, 0, 80)
	hud.set_objective("Descend to the River Styx.")
	await _until_z(78.0)
	control(false)
	await hud.fade(1.0, 1.2)
	return "next"

func _until_z(z: float) -> void:
	while hero.global_position.z < z and result == "":
		await get_tree().process_frame

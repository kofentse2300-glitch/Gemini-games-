extends LevelBase
## Chapter 8: The Starving Fields. Kael returns to the surface, immortal. Free the chained, break the overseers.

var gate_doors := {}
var gate_z := 150.0
var captives: Array = []
var freed := 0

func _build() -> void:
	World.environment(self, {"sky_top": Color(0.25, 0.32, 0.5), "sky_horizon": Color(1.0, 0.7, 0.45), "ground": Color(0.35, 0.25, 0.15),
		"ambient": Color(0.6, 0.5, 0.45), "ambient_e": 0.8, "fog": Color(0.95, 0.7, 0.5), "fog_d": 0.006,
		"sun": Color(1.0, 0.78, 0.5), "sun_e": 1.7, "sun_rot": Vector3(-18, 30, 0)})
	var dirt := Build.tex_mat(Color(0.36, 0.26, 0.15), Color(0.58, 0.45, 0.28), 0.015, 0.95, 3.0, 0.09)
	World.ground(self, Vector2(500, 500), dirt, Vector3(0, 0, 80))
	var rock := Build.tex_mat(Color(0.3, 0.24, 0.18), Color(0.5, 0.42, 0.32), 0.03, 0.9, 5.0, 0.15)
	World.wall_box(self, Vector3(3, 14, 230), rock, Vector3(-40, 6, 70))
	World.wall_box(self, Vector3(3, 14, 230), rock, Vector3(40, 6, 70))
	World.wall_box(self, Vector3(80, 14, 3), rock, Vector3(0, 6, -42))
	World.crops(self, Rect2(-36, -30, 72, 170), 1600)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for i in 8:
		World.hut(self, Vector3(rng.randf_range(-34, -26) if i % 2 == 0 else rng.randf_range(26, 34), 0, 10 + i * 16), rng.randf() * 0.5)
	for i in 14:
		World.dead_tree(self, Vector3(rng.randf_range(-36, 36), 0, rng.randf_range(-20, 140)), rng.randf_range(2.5, 4))
	for i in 10:
		World.bones(self, Vector3(rng.randf_range(-30, 30), 0, rng.randf_range(0, 140)))
	for z in [20.0, 60.0, 100.0, 140.0]:
		World.torch(self, Vector3(-8, 0, z), Color(1.0, 0.65, 0.3), 1.4)
		World.torch(self, Vector3(8, 0, z), Color(1.0, 0.65, 0.3), 1.4)
	doors_build()
	World.god_statue(self, Vector3(0, 0, 215), 1.6)
	for p in [Vector3(-10, 0, 28), Vector3(11, 0, 76), Vector3(-11, 0, 120)]:
		var s := Build.slave(int(p.z))
		s.position = p
		s.rotation.y = randf() * TAU
		add_child(s)
		var parts: Dictionary = s.get_meta("parts")
		parts.torso.rotation.x = 0.4
		parts.head.rotation.x = 0.5
		var cu := Build.tor(parts.arm_l, 0.07, 0.11, Build.M(Color(0.16, 0.16, 0.18), 0.4, 0.9), Vector3(0, -0.45, 0))
		captives.append(s)

func doors_build() -> void:
	gate_doors = World.gate(self, Vector3(0, 0, gate_z))
	World.fence(self, Vector3(-40, 0, gate_z), Vector3(-9, 0, gate_z))
	World.fence(self, Vector3(9, 0, gate_z), Vector3(40, 0, gate_z))

func _pack(z: float, kinds: Array) -> void:
	var n := 0
	for k in kinds:
		var x := -9.0 + n * (18.0 / maxf(kinds.size() - 1, 1))
		var e := spawn_enemy(k, Vector3(x, 0, z + (n % 2) * 3.0), false)
		n += 1

func run() -> String:
	var hud: Hud = Game.hud
	begin()
	_build()
	Game.ambient("wind", -16)
	hero = spawn_hero(Vector3(0, 0, -30))
	hero.cam_yaw = PI
	hero.rage_unlocked = true
	hero.hp = hero.max_hp
	if not Game.retry:
		await hud.fade(1.0, 0.0)
		Game.cut(Vector3(0, 30, -90), Vector3(0, 0, 40))
		await hud.show_card("CHAPTER VIII\nThe Starving Fields", 3.2, 44)
		await hud.fade(0.0, 2.0)
		await Game.shot(Vector3(-6, 3.0, -44), Vector3(0, 1.5, -30), 3.0)
		await hud.say("Seraphine", "Hunger itself has a god, Kael. Ghorra, the God of Famine. Every field here feeds his table — and the people feed nothing.", 5.0)
		await hud.say("Kael", "Then we start by breaking the ones who guard his harvest.", 3.0)
		await hud.say("Seraphine", "Free the chained when you find them. They will remember who gave them back their freedom.", 4.0)
	else:
		await hud.fade(0.0, 0.8)
	control(true, true)
	hud.set_objective("March on the Temple of Famine. Free the chained you find.")
	var stage := 0
	var packs := [[40.0, ["guard", "guard", "guard", "hound"]], [92.0, ["guard", "guard", "hound", "hound", "archer", "archer"]]]
	while result == "" and stage < 2:
		Game.objective_pos = Vector3(0, 0, packs[stage][0])
		await _until_z(packs[stage][0] - 28.0)
		if result == "retry":
			return "retry"
		_pack(packs[stage][0], packs[stage][1])
		hud.toast("Overseers ahead!", 2.0)
		await _fight_with_captives()
		if result == "retry":
			return "retry"
		stage += 1
	hero.hp = hero.max_hp
	Game.objective_pos = Vector3(0, 0, gate_z - 14)
	await _until_z(gate_z - 30.0)
	if result == "retry":
		return "retry"
	control(false)
	var hp := hero.global_position
	Game.shot(hp + Vector3(3, 2, 5), hp + Vector3(0, 2, 24), 0.0)
	await hud.say("Brannoch", "That's him! The one who slipped the collar! Cut him down — the Famine God wants his hunger FED!", 4.0)
	control(true, true)
	spawn_enemy("captain", Vector3(0, 0, gate_z - 10), false)
	for k in 3:
		spawn_enemy("guard", Vector3(-6 + k * 6, 0, gate_z - 6), false)
	spawn_enemy("hound", Vector3(-9, 0, gate_z - 14), false)
	spawn_enemy("hound", Vector3(9, 0, gate_z - 14), false)
	await wait_clear()
	Game.boss = null
	if result == "retry":
		return "retry"
	control(false)
	Game.objective_pos = Vector3.INF
	hud.set_objective("")
	hud.prompt = ""
	Game.sfx("boom")
	await Game.shot(Vector3(0, 3.5, gate_z - 12), Vector3(0, 3, gate_z), 1.0)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(gate_doors["l"], "rotation:y", 1.6, 3.0)
	tw.tween_property(gate_doors["r"], "rotation:y", -1.6, 3.0)
	Game.shake = 0.5
	await Game.wait(3.2)
	if freed > 0:
		await hud.say("Seraphine", "Those you freed are watching from the ridge. Hope is spreading, Kael.", 3.2)
	await hud.say("Kael", "Ghorra. I'm coming for your table.", 2.4)
	await hud.fade(1.0, 1.4)
	return "next"

func _fight_with_captives() -> void:
	while (alive_count() > 0 or reviving) and result == "":
		await get_tree().process_frame
		_captive_logic()
	Game.boss = null

func _captive_logic() -> void:
	for c in captives:
		if is_instance_valid(c) and c.global_position.distance_to(hero.global_position) < 2.6 and alive_count() == 0:
			set_prompt("FREE THE CHAINED")
			if Game.pressed("interact"):
				_free(c)
			return
	set_prompt("")

func _free(c: Node3D) -> void:
	captives.erase(c)
	freed += 1
	Game.sfx("ui")
	hero.max_hp += 12.0
	hero.hp = hero.max_hp
	Game.hud.toast("Freed! Max health +12", 2.5)
	set_prompt("")
	var tw := create_tween()
	tw.tween_property(c, "position", c.position + Vector3(14, 0, 30), 6.0)
	tw.tween_callback(c.queue_free)
	var parts: Dictionary = c.get_meta("parts")
	parts.torso.rotation.x = 0.0
	parts.head.rotation.x = 0.0

func _until_z(z: float) -> void:
	while hero.global_position.z < z and result == "":
		await get_tree().process_frame
		_free_check_walk()

func _free_check_walk() -> void:
	if alive_count() == 0:
		_captive_logic()

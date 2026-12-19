extends LevelBase
## Chapter 3: The Underworld. Wake, fight demons, two minibosses, pay the ferryman, cross the Styx.

var rock_m: StandardMaterial3D
var gate_wall: Node3D = null
var souls: Array = []

func _build() -> void:
	World.environment(self, {"sky": false, "bg": Color(0.03, 0.02, 0.04), "ambient": Color(0.38, 0.34, 0.5), "ambient_e": 0.75,
		"fog": Color(0.16, 0.07, 0.09), "fog_d": 0.011, "sat": 1.0, "exposure": 1.0, "contrast": 1.12})
	var dl := DirectionalLight3D.new()
	dl.light_color = Color(0.75, 0.8, 1.0)
	dl.light_energy = 0.55
	dl.rotation_degrees = Vector3(-60, 20, 0)
	add_child(dl)
	rock_m = Build.tex_mat(Color(0.14, 0.12, 0.13), Color(0.34, 0.3, 0.3), 0.02, 0.85, 5.0, 0.12)
	World.ground(self, Vector2(60, 260), rock_m, Vector3(0, 0, 120))
	# cavern walls
	World.wall_box(self, Vector3(4, 30, 270), rock_m, Vector3(-31, 14, 120))
	World.wall_box(self, Vector3(4, 30, 270), rock_m, Vector3(31, 14, 120))
	World.wall_box(self, Vector3(66, 30, 4), rock_m, Vector3(0, 14, -10))
	World.stalactites(self, Rect2(-28, -5, 56, 250), 36, 26.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for z in range(10, 250, 18):
		World.torch(self, Vector3(-12, 0, z), Color(0.9, 0.4, 0.2), 1.6)
		World.torch(self, Vector3(12, 0, z + 9), Color(0.9, 0.4, 0.2), 1.6)
	for i in 22:
		World.bones(self, Vector3(rng.randf_range(-26, 26), 0, rng.randf_range(0, 240)))
	for i in 6:
		World.ribcage(self, Vector3(rng.randf_range(-24, 24), 0, rng.randf_range(20, 230)) , rng.randf_range(0.6, 1.1))
	for z in range(30, 240, 40):
		World.pillar(self, Vector3(-20, 0, z), 14.0, rock_m)
		World.pillar(self, Vector3(20, 0, z + 20), 14.0, rock_m)
	World.lava(self, Vector3(-27, 0.1, 120), Vector2(8, 250))
	World.lava(self, Vector3(27, 0.1, 120), Vector2(8, 250))
	# River Styx beyond the dock
	World.water(self, Vector3(0, -0.4, 330), Vector2(60, 160))
	World.ground(self, Vector2(60, 40), rock_m, Vector3(0, 0, 262))
	var far := Build.tex_mat(Color(0.05, 0.04, 0.06), Color(0.14, 0.1, 0.12), 0.02, 0.85, 5.0, 0.12)
	World.ground(self, Vector2(60, 60), far, Vector3(0, 0, 450))
	World.wall_box(self, Vector3(4, 30, 400), rock_m, Vector3(-31, 14, 330))
	World.wall_box(self, Vector3(4, 30, 400), rock_m, Vector3(31, 14, 330))
	for i in 14:
		var sx := -22.0 if i % 2 == 0 else 22.0
		var soul := Build.sph(self, 0.35, Build.ghost(Color(0.5, 0.9, 1.0), 0.5, 2.0), Vector3(sx * rng.randf_range(0.3, 1.0), 0.8, rng.randf_range(290, 420)), Vector3(1, 1.6, 1))
		souls.append(soul)
	World.torch(self, Vector3(-4, 0, 262), Color(0.4, 1.0, 0.85), 2.0)
	World.torch(self, Vector3(4, 0, 262), Color(0.4, 1.0, 0.85), 2.0)

func run() -> String:
	var hud: Hud = Game.hud
	begin()
	_build()
	Game.ambient("drone", -8)
	var start := Vector3(0, 0, 2)
	if Game.checkpoint >= 1:
		start = Vector3(0, 0, 110)
	if Game.checkpoint >= 2:
		start = Vector3(0, 0, 215)
	hero = spawn_hero(start)
	hero.cam_yaw = PI
	hero.hp = hero.max_hp
	if Game.checkpoint == 0 and not Game.retry:
		await _wake()
	else:
		await hud.fade(0.0, 1.0)
	hero.rage_unlocked = true
	hero.rage = 50.0
	control(true, true)
	hud.set_objective("Explore the underworld. Cut down the demons.")
	if Game.checkpoint == 0:
		hud.toast("Strike to fill your RAGE. At full, unleash the God of Rage's power.", 5.0)
		Game.objective_pos = Vector3(0, 0, 38)
		await _until_z(30.0)
		if result == "retry":
			return "retry"
		for i in 3:
			spawn_enemy("imp", Vector3(-6 + i * 6, 0, 52))
		await wait_clear()
		if result == "retry":
			return "retry"
		Game.objective_pos = Vector3(0, 0, 95)
		await _until_z(88.0)
		if result == "retry":
			return "retry"
		for i in 4:
			spawn_enemy("imp", Vector3(-9 + i * 6, 0, 108))
		await wait_clear()
		if result == "retry":
			return "retry"
		control(false, false)
		await _miniboss_intro("Gorrak", "Another soul for the pit? You smell of... the Absolute.")
		control(true, true)
		var brute := spawn_enemy("brute", Vector3(0, 0, 125))
		await wait_clear()
		Game.boss = null
		if result == "retry":
			return "retry"
		Game.checkpoint = 1
		hud.toast("Checkpoint reached", 2.0)
	if Game.checkpoint <= 1:
		hero.hp = minf(hero.max_hp, hero.hp + 40.0)
		Game.objective_pos = Vector3(0, 0, 150)
		await _until_z(145.0)
		if result == "retry":
			return "retry"
		for i in 3:
			spawn_enemy("imp", Vector3(-8 + i * 8, 0, 168))
		spawn_enemy("imp", Vector3(0, 0, 176))
		spawn_enemy("hound", Vector3(-6, 0, 182))
		spawn_enemy("hound", Vector3(6, 0, 182))
		await wait_clear()
		if result == "retry":
			return "retry"
		Game.objective_pos = Vector3(0, 0, 200)
		await _until_z(195.0)
		control(false, false)
		await _miniboss_intro("Veyra", "Footsteps. Warm ones. How delicious.")
		control(true, true)
		spawn_enemy("reaper", Vector3(0, 0, 220))
		spawn_enemy("imp", Vector3(-6, 0, 214))
		spawn_enemy("imp", Vector3(6, 0, 214))
		spawn_enemy("archer", Vector3(-10, 0, 236))
		spawn_enemy("archer", Vector3(10, 0, 236))
		await wait_clear()
		Game.boss = null
		if result == "retry":
			return "retry"
		Game.checkpoint = 2
	hero.hp = hero.max_hp
	hud.toast("Checkpoint reached", 2.0)
	Game.objective_pos = Vector3(0, 0, 255)
	await _until_z(247.0)
	if result == "retry":
		return "retry"
	control(false)
	Game.objective_pos = Vector3.INF
	hud.set_objective("")
	await hud.say("Seraphine", "Kael... the Pit of Echoes lies below. Nothing leaves it unburnt.", 3.0)
	await hud.fade(1.0, 1.2)
	return "next"

func _until_z(z: float) -> void:
	while hero.global_position.z < z and result == "":
		await get_tree().process_frame

func _wake() -> void:
	var hud: Hud = Game.hud
	hero.pose = "lying"
	hero.rig.rotation.x = -1.5
	Game.cut(Vector3(2.0, 0.55, 3.0), Vector3(0, 0.2, 0))
	await hud.fade(1.0, 0.0)
	await hud.show_card("CHAPTER III\nThe Underworld", 3.2, 44)
	await hud.fade(0.0, 3.0)
	await Game.wait(1.5)
	# rise
	hero.pose = ""
	var tw := create_tween()
	tw.tween_property(hero.rig, "rotation:x", 0.0, 1.4).set_trans(Tween.TRANS_SINE)
	await tw.finished
	await Game.shot(Vector3(0.9, 1.7, 3.4), Vector3(0, 1.4, 0), 1.5)
	var hd: Node3D = hero.parts["head"]
	var tl := create_tween()
	tl.tween_property(hd, "rotation:y", 0.7, 0.7)
	tl.tween_property(hd, "rotation:y", -0.7, 1.2)
	tl.tween_property(hd, "rotation:y", 0.0, 0.6)
	await hud.say("Kael", "...Where... am I?", 2.4)
	await tl.finished
	await Game.shot(Vector3(-1.4, 1.3, 2.2), Vector3(0, 1.3, 0), 1.2)
	await hud.say("Kael", "The sky is gone. The sand is gone. The pain is gone.")
	await Game.wait(0.8)
	hero.smile(true)
	await Game.shot(Vector3(0.5, 1.7, 1.9), Vector3(0, 1.62, 0), 1.0)
	await Game.wait(1.2)
	await hud.say("Kael", "...Ha. So that's how she meant to get me here. Fine. I was going to kill death anyway.", 4.0)
	hud.flash(Color(1.0, 0.3, 0.1), 0.8)
	Game.sfx("roar", -6.0)
	await hud.say("Kael", "I can feel it... the rage. The power of the god of rage — it came with me.", 3.4)

func _miniboss_intro(who: String, line: String) -> void:
	var hud: Hud = Game.hud
	var p := hero.global_position
	Game.shot(p + Vector3(2.5, 1.6, 4.0), p + Vector3(0, 1.3, 14), 0.0)
	await hud.say(who, line, 3.0)
	await Game.wait(0.2)
	Game.cine = false
	hero.snap_camera_back()

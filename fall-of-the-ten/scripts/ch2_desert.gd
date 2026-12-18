extends LevelBase
## Chapter 2: The Long Walk. Follow the angel across the desert as life drains away.

const WP := [Vector3(0, 0, 0), Vector3(26, 0, 48), Vector3(-16, 0, 102), Vector3(22, 0, 158), Vector3(-6, 0, 212), Vector3(8, 0, 272)]

var angel: Node3D
var trav := 0.0
var seg := 0
var total_len := 0.0
var line_idx := 0
var dbg := 0
var lines := [
	[0.10, "Kael", "Where are you taking me? There's nothing out here but sand."],
	[0.10, "Seraphine", "The dead gather where the living cannot follow. Keep walking."],
	[0.36, "Kael", "My chest... the power is burning through me."],
	[0.36, "Seraphine", "It takes what it needs. Keep walking."],
	[0.62, "Kael", "Seraphine... my legs... why is it so dark?"],
	[0.84, "Kael", "I can't... feel my hands..."],
]

func _build() -> void:
	World.environment(self, {"sky_top": Color(0.01, 0.02, 0.08), "sky_horizon": Color(0.08, 0.1, 0.22), "ground": Color(0.05, 0.06, 0.1),
		"ambient": Color(0.25, 0.3, 0.5), "ambient_e": 0.8, "fog": Color(0.1, 0.13, 0.25), "fog_d": 0.01, "glow": 1.1,
		"sun": Color(0.5, 0.6, 1.0), "sun_e": 0.8, "sun_rot": Vector3(-40, 200, 0), "sat": 0.9})
	var sand := Build.tex_mat(Color(0.14, 0.16, 0.26), Color(0.34, 0.36, 0.5), 0.015, 0.95, 3.0, 0.09)
	World.ground(self, Vector2(700, 700), sand, Vector3(0, 0, 130))
	var rock := Build.tex_mat(Color(0.12, 0.12, 0.18), Color(0.28, 0.28, 0.38), 0.03, 0.9, 5.0, 0.15)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 40:
		var side := -1.0 if i % 2 == 0 else 1.0
		World.dune(self, Vector3(side * rng.randf_range(35, 110), 0, rng.randf_range(-20, 320)), rng.randf_range(8, 24), sand)
	for i in 30:
		var z := rng.randf_range(10, 290)
		var x := rng.randf_range(-35, 35)
		match i % 4:
			0: World.cactus(self, Vector3(x, 0, z), rng.randf_range(1.5, 3.2))
			1: World.rock(self, Vector3(x, 0, z), rng.randf_range(0.8, 2.4), rock)
			2: World.bones(self, Vector3(x, 0, z))
			3: World.dead_tree(self, Vector3(x, 0, z), rng.randf_range(2.5, 4.5))
	World.ribcage(self, Vector3(-30, 0, 120), 1.6)
	# stars + moon
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var sm := SphereMesh.new()
	sm.radius = 0.6
	sm.height = 1.2
	sm.radial_segments = 4
	sm.rings = 2
	mm.mesh = sm
	mm.instance_count = 260
	for i in 260:
		var a := rng.randf() * TAU
		var e := rng.randf_range(0.15, 1.4)
		var p := Vector3(cos(a) * cos(e), sin(e), sin(a) * cos(e)) * 380.0
		mm.set_instance_transform(i, Transform3D(Basis(), p + Vector3(0, 0, 130)))
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color.WHITE
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.disable_fog = true
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = smat
	add_child(mmi)
	var moon_mat := StandardMaterial3D.new()
	moon_mat.albedo_color = Color(0.9, 0.93, 1.0)
	moon_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	moon_mat.disable_fog = true
	var moon := Build.sph(self, 22.0, moon_mat, Vector3(-120, 170, 330))
	moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in range(WP.size() - 1):
		total_len += WP[i].distance_to(WP[i + 1])

func run() -> String:
	var hud: Hud = Game.hud
	begin()
	_build()
	Game.retry = false
	hero = spawn_hero(Vector3(0, 0, -3))
	hero.cam_yaw = PI
	angel = Build.angel()
	angel.position = Vector3(0, 1.1, 4)
	add_child(angel)
	Game.ambient("wind", -10)
	Game.hud.set_controls(false, false, false)
	await hud.fade(1.0, 0.0)
	Game.cut(Vector3(3, 1.8, -7), Vector3(0, 1.4, 4))
	await hud.fade(0.0, 1.5)
	await hud.show_card("CHAPTER II\nThe Long Walk", 3.0, 44)
	await hud.say("Seraphine", "Follow me. The way to the dead lies through the sands.")
	hud.set_objective("Follow the angel.")
	control(true, false)
	hero.max_hp = 100.0
	hero.hp = 100.0
	var tick := 0.0
	while result == "":
		await get_tree().process_frame
		var delta := get_process_delta_time()
		var prog := _move_angel(delta)
		Game.objective_pos = angel.global_position
		hero.weak = prog * 0.7
		hero.hp = lerpf(100.0, 5.0, prog)
		Game.vignette = prog * 0.8 + (sin(Time.get_ticks_msec() * 0.004) * 0.04 * prog)
		tick -= delta
		if tick <= 0.0:
			Game.sfx("boom", -22.0 + prog * 12.0, 0.8)
			tick = lerpf(1.3, 0.55, prog)
		if line_idx < lines.size() and prog >= lines[line_idx][0] and not Game.bot:
			var l: Array = lines[line_idx]
			line_idx += 1
			control(false)
			await hud.say(l[1], l[2])
			control(true, false)
		elif line_idx < lines.size() and prog >= lines[line_idx][0]:
			line_idx += 1
		if prog >= 0.999 and hero.global_position.distance_to(angel.global_position) < 9.0:
			break
	control(false)
	await _collapse()
	return "next"

func _move_angel(delta: float) -> float:
	if seg < WP.size() - 1:
		var dist_h := angel.global_position.distance_to(hero.global_position)
		if dist_h < 11.0:
			var dest: Vector3 = WP[seg + 1] + Vector3(0, 1.1, 0)
			var d := dest - angel.global_position
			d.y = 0.0
			var step := minf(d.length(), 3.9 * delta)
			angel.global_position += d.normalized() * step
			trav += step
			angel.rotation.y = lerp_angle(angel.rotation.y, atan2(d.x, d.z), delta * 4.0)
			if d.length() < 0.8:
				seg += 1
		else:
			angel.rotation.y = lerp_angle(angel.rotation.y, atan2(hero.global_position.x - angel.global_position.x, hero.global_position.z - angel.global_position.z), delta * 3.0)
	angel.position.y = 1.1 + sin(Time.get_ticks_msec() * 0.003) * 0.12
	if seg >= WP.size() - 1:
		return 1.0
	return clampf(trav / total_len, 0.0, 0.999)

func _collapse() -> void:
	var hud: Hud = Game.hud
	var hp := hero.global_position
	Game.shot(hp + Vector3(2.0, 1.0, 3.2), hp + Vector3(0, 0.8, 0), 0.0)
	await hud.say("Kael", "Seraphine... why... does it... hurt...", 2.4)
	Game.sfx("boom")
	hero.pose = "lying"
	var tw := create_tween().set_parallel(true)
	tw.tween_property(hero.rig, "rotation:x", 1.5, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	Game.shake = 0.8
	await tw.finished
	Game.shot(hp + Vector3(1.5, 0.5, 2.6), hp + Vector3(0, 0.2, 0), 0.0)
	await Game.wait(1.0)
	await hud.say("Seraphine", "Forgive me, Kael. There is only one road to the god of death — and the living cannot walk it.", 4.0)
	var vt := create_tween()
	vt.tween_property(Game, "vignette", 1.0, 2.0)
	await Game.wait(2.0)
	Game.ambient("")
	await hud.fade(1.0, 1.6)

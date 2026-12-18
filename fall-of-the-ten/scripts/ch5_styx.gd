extends LevelBase
## Chapter 5: The River Styx. Offer a finger to the Ferryman, then fight off the drowned during the crossing.

var boat: AnimatableBody3D
var ferry: Node3D
var sail: Tween
var arrived := false
var stern: CollisionShape3D = null
var dbg := 0
const DOCK_Z := 0.0
const FAR_Z := 250.0

func _build() -> void:
	World.environment(self, {"sky": false, "bg": Color(0.02, 0.03, 0.05), "ambient": Color(0.15, 0.3, 0.32), "ambient_e": 0.7,
		"fog": Color(0.06, 0.16, 0.18), "fog_d": 0.014, "glow": 1.4, "sat": 1.1})
	var dl := DirectionalLight3D.new()
	dl.light_color = Color(0.5, 0.9, 0.85)
	dl.light_energy = 0.4
	dl.rotation_degrees = Vector3(-50, 10, 0)
	add_child(dl)
	var rock := Build.tex_mat(Color(0.06, 0.07, 0.08), Color(0.16, 0.2, 0.22), 0.02, 0.85, 5.0, 0.12)
	World.ground(self, Vector2(50, 40), rock, Vector3(0, 0, -16))
	World.ground(self, Vector2(50, 40), rock, Vector3(0, 0, FAR_Z + 22))
	World.water(self, Vector3(0, -0.5, 125), Vector2(120, 260))
	World.wall_box(self, Vector3(4, 30, 360), rock, Vector3(-30, 12, 120))
	World.wall_box(self, Vector3(4, 30, 360), rock, Vector3(30, 12, 120))
	World.stalactites(self, Rect2(-28, -30, 56, 320), 40, 26.0)
	World.torch(self, Vector3(-6, 0, -4), Color(0.4, 1.0, 0.85), 2.0)
	World.torch(self, Vector3(6, 0, -4), Color(0.4, 1.0, 0.85), 2.0)
	World.torch(self, Vector3(-6, 0, FAR_Z + 8), Color(0.4, 1.0, 0.85), 2.0)
	World.torch(self, Vector3(6, 0, FAR_Z + 8), Color(0.4, 1.0, 0.85), 2.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 24:
		var x := rng.randf_range(-24, 24)
		Build.sph(self, 0.35, Build.ghost(Color(0.5, 0.9, 1.0), 0.5, 2.0), Vector3(x, 0.8, rng.randf_range(15, 235)), Vector3(1, 1.7, 1))
	for i in 8:
		World.rock(self, Vector3(rng.randf_range(-24, 24), -0.5, rng.randf_range(15, 235)), rng.randf_range(1.5, 3.5), rock)

func _make_boat() -> void:
	boat = AnimatableBody3D.new()
	boat.sync_to_physics = true
	boat.position = Vector3(0, -0.51, 7.0)
	boat.rotation.y = 0.0
	var vis := Build.boat()
	vis.rotation.y = PI
	boat.add_child(vis)
	var deck := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(2.3, 0.3, 5.6)
	deck.shape = bs
	deck.position = Vector3(0, 0.36, 0)
	boat.add_child(deck)
	for spec in [[Vector3(-1.3, 1.5, 0), Vector3(0.2, 3.0, 5.8)], [Vector3(1.3, 1.5, 0), Vector3(0.2, 3.0, 5.8)], [Vector3(0, 1.5, 2.9), Vector3(2.6, 3.0, 0.2)], [Vector3(0, 1.5, -2.9), Vector3(2.6, 3.0, 0.2)]]:
		var w := CollisionShape3D.new()
		var ws := BoxShape3D.new()
		ws.size = spec[1]
		w.shape = ws
		w.position = spec[0]
		boat.add_child(w)
		if spec[0].z < -2.0:
			stern = w
			w.disabled = true
	add_child(boat)
	ferry = Build.ferryman()
	ferry.position = Vector3(0, 0.5, 2.0)
	ferry.rotation.y = PI
	boat.add_child(ferry)

func run() -> String:
	var hud: Hud = Game.hud
	begin()
	_build()
	Game.ambient("drone", -10)
	_make_boat()
	hero = spawn_hero(Vector3(0, 0, -24))
	hero.cam_yaw = PI
	hero.cam_dist = 4.4
	hero.rage_unlocked = true
	hero.hp = hero.max_hp
	var dock_ferry: Node3D = null
	if not Game.retry:
		await hud.fade(1.0, 0.0)
		Game.cut(Vector3(0, 3, -34), Vector3(0, 1, 0))
		await hud.show_card("CHAPTER V\nThe River Styx", 3.0, 44)
		await hud.fade(0.0, 1.4)
		boat.position = Vector3(0, -0.51, 30.0)
		await hero.walk_to(Vector3(0, 0, -4), 3.6)
		ferry.reparent(self)
		ferry.position = Vector3(4.5, 0, 0)
		ferry.rotation.y = -1.4
		Game.shot(Vector3(-4.5, 1.6, -7.5), Vector3(2.5, 1.6, -1), 0.0)
		await hud.say("Ferryman", "The living do not cross the Styx. The dead pay with what they carry. You carry nothing.")
		Game.shot(Vector3(2.0, 1.5, -8.0), Vector3(0, 1.3, -3.5), 0.0)
		await hud.say("Kael", "I carry a hand.")
		await hud.say("Ferryman", "Then give me a finger. Freely taken, freely given.")
		await hud.say("Kael", "...Fine.", 1.5)
		Game.shot(Vector3(-1.0, 1.4, -5.8), Vector3(0.4, 1.1, -3.5), 0.0)
		await hud.mash("PULL OUT YOUR FINGER!")
		hud.flash(Color(0.8, 0.0, 0.0), 0.6)
		Game.shake = 1.0
		Game.sfx("crack")
		Game.sfx("hit", 0.0, 0.7)
		await Game.wait(0.8)
		await hud.say("Kael", "Nngh—! ...Take it.", 2.0)
		await hud.say("Ferryman", "Board.", 1.4)
		ferry.reparent(boat)
		ferry.position = Vector3(0, 0.5, 2.0)
		ferry.rotation.y = PI
		var bt := create_tween()
		bt.tween_property(boat, "position:z", 7.0, 2.0)
		Game.shot(Vector3(-6, 3, -10), Vector3(0, 1, 5), 0.0)
		await bt.finished
		await hero.walk_to(Vector3(0, 0, 5.5), 3.2)
	else:
		hero.global_position = Vector3(0, 0.3, 7.5)
		await hud.fade(0.0, 0.8)
	stern.disabled = false
	hero.max_hp = maxf(hero.max_hp, 120.0)
	control(true, true)
	hud.set_objective("Cross the Styx. Hold the deck against the drowned.")
	sail = create_tween()
	sail.tween_property(boat, "position:z", FAR_Z, 78.0 if not Game.fast else 30.0)
	sail.tween_callback(func() -> void: arrived = true)
	var events := [[22.0, 0], [60.0, 1], [100.0, 2], [150.0, 3], [200.0, 4]]
	var ei := 0
	var spoke := false
	while result == "" and not arrived:
		await get_tree().process_frame
		Game.objective_pos = boat.global_position
		if ei < events.size() and boat.position.z > events[ei][0]:
			_ambush(events[ei][1])
			ei += 1
		if not spoke and boat.position.z > 40.0 and alive_count() == 0 and not Game.bot:
			spoke = true
			hud.toast("Ferryman: \"All who cross are claimed. None have returned.\"", 3.5)
	if result == "retry":
		sail.kill()
		return "retry"
	await wait_clear()
	if result == "retry":
		return "retry"
	control(false)
	Game.objective_pos = Vector3.INF
	hud.set_objective("")
	hud.prompt = ""
	await hud.say("Kael", "...Told you. First one back.", 2.0)
	await hud.say("Ferryman", "Mortuun waits in the hall. He has not been challenged in ten thousand years.", 3.4)
	await hud.fade(1.0, 1.4)
	return "next"

func _ambush(i: int) -> void:
	var z: float = boat.position.z
	var kinds: Array = []
	match i:
		0: kinds = ["imp", "imp", "imp"]
		1: kinds = ["hound", "hound", "imp"]
		2: kinds = ["imp", "imp", "imp", "hound"]
		3: kinds = ["reaper", "imp", "imp"]
		4: kinds = ["hound", "hound", "imp", "imp"]
	Game.sfx("boom", -6.0)
	Game.hud.toast("The drowned climb aboard!", 2.0)
	var n := 0
	for k in kinds:
		var side := -1.0 if n % 2 == 0 else 1.0
		var e := spawn_enemy(k, Vector3(side * 0.6, 0.6, z + (-1.8 + n * 0.9)), false)
		Build.fx(self, Color(0.4, 0.9, 1.0), 12, 0.7, 2.5, 0.1, Vector3(0, -2, 0), Vector3(side * 1.4, 0.6, z + (-1.8 + n * 0.9)), 90.0, true)
		n += 1

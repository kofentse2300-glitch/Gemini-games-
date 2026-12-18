class_name LevelBase
extends Node3D
## Shared helpers for chapters.

var hero: Hero = null
var result := ""

func run() -> String:
	return "next"

func begin() -> void:
	Game.vignette = 0.0
	Game.boss = null
	Game.objective_pos = Vector3.INF
	Game.cine = true
	Game.hud.prompt = ""
	Game.hud.set_objective("")
	Game.hud.set_controls(false, false, false)

func spawn_hero(pos: Vector3) -> Hero:
	var h := Hero.new()
	h.position = pos
	add_child(h)
	h.fell.connect(_on_hero_fell)
	return h

var reviving := false
var trial_id := 0

func set_prompt(p: String) -> void:
	if p == "" and Game.hud.prompt == "EXECUTE":
		return
	Game.hud.prompt = p

func _on_hero_fell() -> void:
	if Game.immortal:
		_revive_trial()
	else:
		result = "retry"

func trial_alive() -> int:
	var n := 0
	for e in get_tree().get_nodes_in_group("trial"):
		if not e.dead:
			n += 1
	return n

## Immortality: after dying, fight a few demons to return to life.
func _revive_trial() -> void:
	var hud: Hud = Game.hud
	trial_id += 1
	var my := trial_id
	reviving = true
	for e in get_tree().get_nodes_in_group("trial"):
		e.remove_from_group("trial")
		e.remove_from_group("enemy")
		e.queue_free()
	for p in get_tree().get_nodes_in_group("proj"):
		p.queue_free()
	hero.can_control = false
	hud.prompt = ""
	hud.flash(Color(0, 0, 0), 1.0)
	hud.toast("YOU ARE IMMORTAL — fight your way back to life!", 4.0)
	var tw := create_tween()
	tw.tween_property(Game, "vignette", 0.6, 1.0)
	await Game.wait(1.6)
	if my != trial_id:
		return
	for e in get_tree().get_nodes_in_group("enemy"):
		if not e.dead and not e.is_in_group("trial"):
			e.process_mode = Node.PROCESS_MODE_DISABLED
			e.visible = false
	var spot := hero.global_position
	hero.revive(45.0)
	hero.can_control = true
	hero.combat = true
	Game.hud.set_controls(true, true, true)
	for i in 3:
		var a := TAU * i / 3.0
		var e := spawn_enemy("imp", spot + Vector3(cos(a), 0, sin(a)) * 7.0)
		e.add_to_group("trial")
	while trial_alive() > 0 and trial_id == my and not hero.dead:
		await get_tree().process_frame
	if my != trial_id or hero.dead:
		return
	for e in get_tree().get_nodes_in_group("enemy"):
		if not e.dead and not e.is_in_group("trial"):
			e.process_mode = Node.PROCESS_MODE_INHERIT
			e.visible = true
	hero.hp = hero.max_hp
	var vt := create_tween()
	vt.tween_property(Game, "vignette", 0.0, 1.0)
	hud.flash(Color(1.0, 0.85, 0.4), 1.0)
	Game.sfx("magic")
	hud.toast("BACK FROM THE DEAD", 2.5)
	reviving = false

func spawn_enemy(kind: String, pos: Vector3, rise := true) -> Enemy:
	var e := Enemy.new()
	e.setup(kind, pos)
	add_child(e)
	if rise:
		e.rise()
		Build.fx(self, Color(1.0, 0.4, 0.1), 14, 0.8, 2.5, 0.1, Vector3(0, 2, 0), pos + Vector3(0, 0.3, 0), 60.0, true)
	if e.mini:
		Game.boss = e
	return e

func alive_count() -> int:
	var n := 0
	for e in get_tree().get_nodes_in_group("enemy"):
		if not e.dead and is_ancestor_of(e):
			n += 1
	return n

func wait_clear() -> void:
	await Game.wait(0.5)
	while (alive_count() > 0 or reviving) and result == "":
		await get_tree().process_frame

func wait_frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func control(on: bool, combat := false) -> void:
	hero.can_control = on
	hero.combat = combat
	Game.hud.set_controls(on, combat, true)
	if on:
		hero.snap_camera_back()
	else:
		Game.hud.prompt = ""

func rubble_ring(center: Vector3, radius: float, mat: Material, n := 28) -> void:
	for i in n:
		var a := TAU * i / n
		World.wall_box(self, Vector3(radius * TAU / n + 0.4, 3.0, 1.2), mat, center + Vector3(cos(a), 1.5, sin(a)) * Vector3(radius, 1.0, radius), Vector3(0, -a + PI / 2.0, 0))

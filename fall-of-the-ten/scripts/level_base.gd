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

func _on_hero_fell() -> void:
	result = "retry"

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
	while alive_count() > 0 and result == "":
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

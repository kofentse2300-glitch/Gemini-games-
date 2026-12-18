extends LevelBase
## Chapter 4: Mortuun, God of Death. Three-phase boss.

var boss: GodOfDeath
var key_light: OmniLight3D
var boss_dead := false
var boss_kind := "death"

func _make_arena() -> Dictionary:
	return World.arena(self)

func _make_boss() -> GodOfDeath:
	var b := GodOfDeath.new()
	b.kind = boss_kind
	return b

func run() -> String:
	var hud: Hud = Game.hud
	begin()
	var a := _make_arena()
	key_light = a["key"]
	Game.ambient("drone", -6)
	hero = spawn_hero(Vector3(0, 0, -19))
	hero.max_hp = 140.0
	hero.hp = 140.0
	hero.rage_unlocked = true
	hero.rage = 60.0
	boss = _make_boss()
	boss.position = Vector3(0, 2.3, 36.0)
	add_child(boss)
	boss.rig.rotation.y = PI
	boss.center = Vector3.ZERO
	boss.summon_request.connect(_on_summon)
	boss.phase_changed.connect(_on_phase)
	boss.defeated.connect(func() -> void: boss_dead = true)
	if not Game.retry:
		await _intro()
	else:
		await hud.fade(0.0, 0.8)
		boss.position = Vector3(0, 0, 14)
		boss.rig.rotation.y = PI
	boss.active = true
	Game.boss = boss
	control(true, true)
	hud.set_objective("Defeat Mortuun, God of Death.")
	Game.objective_pos = Vector3.INF
	while result == "" and not boss_dead:
		await get_tree().process_frame
		Game.objective_pos = boss.global_position if (Game.bot and not boss.dead) else Vector3.INF
	if result == "retry":
		return "retry"
	await _outro()
	return "next"

func _intro() -> void:
	var hud: Hud = Game.hud
	await hud.fade(1.0, 0.0)
	Game.cut(Vector3(0, 3, -24), Vector3(0, 3, 10))
	await hud.show_card("CHAPTER VI\nThe Hall of the Dead", 3.0, 44)
	await hud.fade(0.0, 1.5)
	Game.shot(Vector3(-5, 2.0, -17), Vector3(0, 1.5, -2), 0.0)
	await hero.walk_to(Vector3(0, 0, -7), 3.2)
	await Game.shot(Vector3(0, 6.0, 12), Vector3(0, 5.0, 36), 3.5)
	await Game.shot(Vector3(0, 3.0, 26), Vector3(0, 5.2, 36), 2.0)
	await hud.say("Mortuun", "...A living soul. In my hall.", 2.6)
	Game.sfx("roar", -4.0)
	Game.shake = 0.6
	await Game.shot(Vector3(4, 1.5, -3.0), Vector3(0, 1.4, 4), 1.2)
	await hud.say("Kael", "Mortuun.", 1.6)
	await Game.shot(Vector3(5, 5.0, 24), Vector3(0, 5.0, 36), 1.2)
	await hud.say("Mortuun", "Foolish mortal. The Absolute's light still clings to you. How... irritating.", 4.0)
	await hud.say("Kael", "Funny. I came to give it back. Through your skull.", 3.2)
	await hud.say("Mortuun", "FOOLISH MORTAL! Death is the one thing no god — and no man — can defy!", 3.6)
	# boss leaps down
	boss.set_physics_process(false)
	Game.sfx("boom")
	var z0 := boss.position.z
	var tw := create_tween().set_parallel(true)
	tw.tween_property(boss, "position:z", 12.0, 1.0)
	var ty := create_tween()
	ty.tween_property(boss, "position:y", 9.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	ty.tween_property(boss, "position:y", 0.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await Game.shot(Vector3(0, 4, -1), Vector3(0, 4, 14), 1.0)
	await tw.finished
	Game.shake = 1.4
	Game.sfx("boom")
	boss.set_physics_process(true)
	await Game.wait(0.8)

func _on_phase(n: int) -> void:
	var hud: Hud = Game.hud
	hero.hp = minf(hero.max_hp, hero.hp + 30.0)
	var tw := create_tween()
	if n == 2:
		tw.tween_property(key_light, "light_color", Color(1.0, 0.2, 0.12), 1.5)
		hud.say("Mortuun", "You bleed like any mortal — and I have ended ten thousand of you!", 2.6)
	else:
		tw.tween_property(key_light, "light_color", Color(0.9, 0.9, 1.0), 1.5)
		hud.say("Mortuun", "ENOUGH! Let the void swallow you whole!", 2.6)
	hud.flash(Color(0.8, 0.2, 1.0), 0.8)

func _on_summon(count: int) -> void:
	for i in count:
		var a := randf() * TAU
		var p := Vector3(cos(a), 0, sin(a)) * randf_range(9.0, 18.0)
		spawn_enemy("imp", p)

func _outro() -> void:
	var hud: Hud = Game.hud
	control(false)
	hud.prompt = ""
	for e in get_tree().get_nodes_in_group("enemy"):
		if e != boss and not e.dead:
			e.take_damage(9999.0)
	Game.boss = null
	Game.objective_pos = Vector3.INF
	hud.set_objective("")
	var bp := boss.global_position
	Game.shot(bp + Vector3(7, 2.5, 7), bp + Vector3(0, 3.0, 0), 0.0)
	if not Game.fast:
		Engine.time_scale = 0.25
		await get_tree().create_timer(1.6, true, false, true).timeout
		Engine.time_scale = 1.0
	Game.sfx("boom")
	Game.shake = 1.2
	hud.flash(Color(1, 1, 1), 1.0)
	boss.windup = 0.0
	await Game.wait(1.0)
	await hud.say("Mortuun", "Impossible... death... cannot be defied...", 3.0)
	await hud.say("Kael", "Today it can.", 1.8)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(boss.rig, "scale", Vector3.ZERO, 2.4)
	Build.fx(self, Color(0.75, 0.4, 1.0), 60, 2.4, 4.0, 0.14, Vector3(0, 2.0, 0), bp + Vector3(0, 2, 0), 180.0, true)
	await tw.finished
	boss.queue_free()
	Game.immortal = true
	Game.sfx("magic")
	hud.flash(Color(1.0, 0.85, 0.4), 1.2)
	await hud.show_card("IMMORTALITY GAINED\n\nDeath will no longer hold you.", 4.0, 44)
	await hud.fade(1.0, 1.2)

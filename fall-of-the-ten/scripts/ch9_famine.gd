extends "res://scripts/ch6_boss.gd"
## Chapter 9: The Temple of Famine. Ghorra, God of Famine (three phases). Immortality applies here.

func _init() -> void:
	boss_kind = "famine"

func _make_arena() -> Dictionary:
	return World.arena(self, false, Color(0.85, 0.85, 0.2, 1.0))

func _intro() -> void:
	var hud: Hud = Game.hud
	await hud.fade(1.0, 0.0)
	Game.cut(Vector3(0, 3, -24), Vector3(0, 3, 10))
	await hud.show_card("CHAPTER IX\nThe Temple of Famine", 3.2, 44)
	await hud.fade(0.0, 1.5)
	Game.shot(Vector3(-5, 2.0, -17), Vector3(0, 1.5, -2), 0.0)
	await hero.walk_to(Vector3(0, 0, -7), 3.2)
	await Game.shot(Vector3(0, 6.0, 12), Vector3(0, 5.0, 36), 3.5)
	await Game.shot(Vector3(0, 3.0, 26), Vector3(0, 5.2, 36), 2.0)
	await hud.say("Ghorra", "Do you hear that? The stomachs of ten thousand villages... singing me to sleep.", 4.0)
	Game.sfx("roar", -4.0)
	Game.shake = 0.6
	await Game.shot(Vector3(4, 1.5, -3.0), Vector3(0, 1.4, 4), 1.2)
	await hud.say("Kael", "Ghorra. Their hunger ends tonight.", 2.2)
	await Game.shot(Vector3(5, 5.0, 24), Vector3(0, 5.0, 36), 1.2)
	await hud.say("Ghorra", "Little man. I have starved empires. What are you but another mouth?", 3.6)
	await hud.say("Kael", "The last one you'll ever feel.", 2.0)
	boss.set_physics_process(false)
	Game.sfx("boom")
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
		tw.tween_property(key_light, "light_color", Color(1.0, 0.5, 0.1), 1.5)
		hud.say("Ghorra", "Hunger is patient! Hunger always wins!", 2.6)
	else:
		tw.tween_property(key_light, "light_color", Color(0.9, 1.0, 0.4), 1.5)
		hud.say("Ghorra", "DEVOUR! DEVOUR EVERYTHING!", 2.6)
	hud.flash(Color(1.0, 0.9, 0.2), 0.8)

func _on_summon(count: int) -> void:
	for i in count:
		var a := randf() * TAU
		var p := Vector3(cos(a), 0, sin(a)) * randf_range(9.0, 18.0)
		spawn_enemy("hound" if i % 2 == 0 else "imp", p)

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
	hud.flash(Color(1, 1, 0.7), 1.0)
	await Game.wait(1.0)
	await hud.say("Ghorra", "I was... so hungry...", 2.4)
	await hud.say("Kael", "Rest. The fields are ours again.", 2.4)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(boss.rig, "scale", Vector3.ZERO, 2.4)
	Build.fx(self, Color(1.0, 0.85, 0.2), 60, 2.4, 4.0, 0.14, Vector3(0, 2.0, 0), bp + Vector3(0, 2, 0), 180.0, true)
	await tw.finished
	boss.queue_free()
	Game.sfx("magic")
	hud.flash(Color(1.0, 0.95, 0.5), 1.2)
	await hud.show_card("THE GOD OF FAMINE HAS FALLEN\n\nThe harvest belongs to the people.", 4.0, 40)
	await hud.fade(1.0, 1.2)

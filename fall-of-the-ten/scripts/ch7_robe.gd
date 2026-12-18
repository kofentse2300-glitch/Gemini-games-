extends LevelBase
## Chapter 5: Seraphine wraps around Kael as an ancient robe.

func run() -> String:
	var hud: Hud = Game.hud
	begin()
	var a := World.arena(self, true)
	Game.ambient("drone", -14)
	hero = spawn_hero(Vector3(0, 0, 0))
	hero.rig.rotation.y = 0.0
	hero.hp = hero.max_hp
	var angel := Build.angel()
	angel.position = Vector3(0, 30, 2)
	add_child(angel)
	var beam := Node3D.new()
	add_child(beam)
	Build.cyl(beam, 1.2, 1.2, 80.0, Build.ghost(Color(1.0, 0.9, 0.55), 0.2, 3.0), Vector3(0, 40, 2), Vector3.ZERO, 20)
	Game.cut(Vector3(0, 1.6, -5.5), Vector3(0, 1.3, 0))
	await hud.fade(1.0, 0.0)
	await hud.fade(0.0, 1.5)
	await hud.say("Kael", "...It's quiet.", 1.8)
	Game.sfx("magic")
	var tw := create_tween()
	tw.tween_property(angel, "position:y", 1.2, 3.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await Game.shot(Vector3(-3.5, 1.8, -3.5), Vector3(0, 3.0, 1.5), 2.5)
	await tw.finished
	angel.rotation.y = PI
	beam.queue_free()
	await Game.shot(Vector3(-2.5, 1.5, -2.8), Vector3(0.0, 1.4, 1.0), 1.5)
	await hud.say("Seraphine", "It is done, Kael. Death itself has bowed to you.")
	await hud.say("Seraphine", "From now on it will not claim you. Should you fall, you will cut your way back through the damned.")
	await hud.say("Kael", "You knew I'd die in that desert.")
	await hud.say("Seraphine", "I knew you would live again. The Absolute's last gift needed a living man to cross through death — and a will strong enough to come back.")
	hero.smile(true)
	await hud.say("Kael", "Nine gods left... who next?")
	await hud.say("Seraphine", "Famine is next — Ghorra, who starves the fields you were chained in. Let me walk with you, Kael, closer than I ever could before.")
	Game.sfx("magic")
	await Game.shot(Vector3(2.6, 1.8, -2.8), Vector3(0, 1.4, 0), 0.0)
	var wrap := create_tween()
	wrap.tween_method(func(u: float) -> void:
		var ang := u * TAU * 3.0
		var r := lerpf(1.7, 0.4, u)
		angel.global_position = hero.global_position + Vector3(sin(ang) * r, 0.3 + u * 1.1, cos(ang) * r)
		angel.rotation.y = ang + PI
		angel.scale = Vector3.ONE * lerpf(1.0, 0.3, u)
		Game.cam_pos = hero.global_position + Vector3(sin(ang * 0.5 + 1.0) * 3.2, 1.8, cos(ang * 0.5 + 1.0) * 3.2)
		, 0.0, 1.0, 0.1 if Game.fast else 4.0)
	await wrap.finished
	hud.flash(Color(1, 1, 1), 1.2)
	Game.sfx("boom")
	angel.queue_free()
	Game.robe = true
	hero.put_on_robe()
	Game.shake = 0.8
	await Game.wait(0.8)
	await Game.shot(Vector3(0, 1.7, -3.6), Vector3(0, 1.3, 0), 1.0)
	await Game.wait(1.0)
	await Game.shot(Vector3(2.0, 1.6, -3.2), Vector3(0, 1.3, 0), 2.5)
	await hud.say("Seraphine", "I am with you, Kael. Every step. Every blow.", 3.0)
	await hud.say("Kael", "Then let's go and break the rest of them.", 2.6)
	await hud.fade(1.0, 1.4)
	return "next"

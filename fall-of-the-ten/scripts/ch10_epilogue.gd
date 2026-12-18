extends LevelBase
## Chapter 6: Epilogue Trial. Demonstrates immortality: die, then fight demons to return to life.

var bot_died := false

func run() -> String:
	var hud: Hud = Game.hud
	begin()
	World.arena(self, true)
	Game.ambient("drone", -14)
	hero = spawn_hero(Vector3(0, 0, -4))
	hero.rage_unlocked = true
	hero.rage = 100.0
	hero.max_hp = 140.0
	hero.hp = 140.0
	Game.cut(Vector3(0, 1.6, -9), Vector3(0, 1.3, -4))
	await hud.fade(1.0, 0.0)
	await hud.show_card("CHAPTER X\nThe Trial of the Immortal", 3.2, 42)
	await hud.fade(0.0, 1.2)
	await hud.say("Seraphine", "Death no longer holds you, Kael. Try it. Fall — and see what waits for you.", 3.6)
	control(true, true)
	hud.set_objective("Defeat the demons. If you fall, fight your way back.")
	var waves := [[["imp", 4]], [["imp", 4], ["reaper", 1]], [["brute", 1], ["imp", 3]]]
	var wi := 0
	for w in waves:
		wi += 1
		hud.toast("Wave %d / %d" % [wi, waves.size()], 2.0)
		for spec in w:
			for i in spec[1]:
				var a := randf() * TAU
				spawn_enemy(spec[0], Vector3(cos(a), 0, sin(a)) * randf_range(10.0, 17.0))
		await Game.wait(1.0)
		while (alive_count() > 0 or reviving) and result == "":
			await get_tree().process_frame
			if Game.bot and wi == 1 and not bot_died and alive_count() <= 2 and not reviving:
				bot_died = true
				Game.note("bot: forcing death to test revival trial")
				hero.take_damage(9999.0, Vector3.ZERO, true)
		Game.boss = null
		hero.hp = minf(hero.max_hp, hero.hp + 50.0)
	Game.objective_pos = Vector3.INF
	control(false)
	await hud.say("Seraphine", "Eight gods remain. But for tonight... rest, my champion.", 3.4)
	await hud.fade(1.0, 1.5)
	await hud.show_card("FALL OF THE TEN\n\nTo be continued...\nEight gods remain.", 5.0, 44)
	Game.finished = true
	return "end"

extends Node
## Plays emergencies with the bot, without a window. Arguments: the kinds to play.

var main: Main
var bot := Bot.new()
var fails := 0


func _ready() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 11)
	Game.quiet = true; main = Main.new(); main.set_meta("bare", true); add_child(main)
	await main.assemble(func(_p: float) -> void: pass)
	Game.playing = true; Game.director.enabled = false; Game.paused_clock = true; Game.s.tut = 4; Game.s.path = "hero"; Game.s.xp_hero = 400
	var hud := Hud.new(); main.add_child(hud); main.move_child(hud, 0)
	add_child(bot); bot.h = main.hero
	main.hero.global_position = Vector3(88, .3, 40); main.hero.change(); main.hero.set_mode_walk()
	await _secs(1.0)
	var res := {}
	Game.director.settled.connect(func(i: Incident, ok: bool, r: Dictionary) -> void: res[i.kind] = [ok, r, i.saved, i.total])
	for k in OS.get_cmdline_user_args():
		Game.s.saves = maxi(Game.s.saves, 5 if k != "boss" else 8); if k == "boss": Game.s.saves = 8; k = "machine"
		main.hero.revive(); main.hero.charge = 100; res.clear()
		var at := Vector3.INF
		if k.begins_with("raid"): at = Plan.sidewalk_near(Vector3(-300, 0, 200))
		var i := Game.director.call_out(k, at); var tries := 0
		while i == null and tries < 6: i = Game.director.call_out(k); tries += 1
		if i == null: print("CALL %s: no place found" % k); fails += 1; continue
		var t := 0.0; var from := main.hero.global_position; var stage := ""
		while Game.director.now and t < float(OS.get_environment("MAXT") if OS.has_environment("MAXT") else "240"):
			await get_tree().physics_frame; var dt := get_physics_process_delta_time(); t += dt; bot.play(dt)
			if OS.has_environment("TRACE") and int(t / 3.0) != int((t - dt) / 3.0): print("   %5.1fs hero %s hp %d charge %d mode %d  %s  pos %s time %d saved %d note '%s'" % [t, main.hero.global_position.snapped(Vector3.ONE), main.hero.hp, main.hero.charge, main.hero.mode, i.status(), i.pos.snapped(Vector3.ONE), i.time, i.saved, i.note])
		bot.free_all(); var r: Array = res.get(k, [false, {}, 0, 0])
		if not r[0]: fails += 1
		print("CALL %-9s %s  %5.1f s (%.0f m away)  saved %d/%d  grade %s  $%d  hp left %d/%d  wear %d%%" % [k, "ok  " if r[0] else "FAIL", t, from.distance_to(i.pos), r[2], r[3], r[1].get("letter", "-"), r[1].get("cash", 0), main.hero.hp, main.hero.max_hp(), int(Game.wear() * 100)])
		if Game.hud: Game.hud.cool = 0.0
		if main.hero.mode == Hero.KO: Game.playing = true; for q: Control in Game.hud.screens.duplicate(): Game.hud.close(q)
		await _secs(1.5)
	print("DONE fails ", fails); get_tree().quit(fails)


func _secs(s: float) -> void:
	for i in int(s * 60): await get_tree().physics_frame

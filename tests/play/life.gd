extends Node
## Lives a few days in Metro City from the title screen on: work, class, calls, shopping, sleep.
## Arguments: path (star, college, hero), home, days. Prints a ledger at the end.

var main: Main
var bot := LifeBot.new()


func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var path := a[0]; var home := a[1]; var days := int(a[2]); seed(int(a[3]) if a.size() > 3 else 7)
	Game.quiet = true; main = Main.new(); add_child(main); add_child(bot); bot.path = path; bot.home = home
	Game.money_changed.connect(func(n: int, w: String) -> void: bot.ledger.append([Game.s.day, n, w]))
	Game.toast.connect(func(t: String, k: String) -> void: if k == "bad" or OS.has_environment("TRACE"): print("  toast d%d %s: %s" % [Game.s.day, Rules.clock_text(Game.s.hour), t]))
	var t := 0.0; var lim := float(OS.get_environment("MAXT")) if OS.has_environment("MAXT") else 1500.0; var seen := {}; var last_goal := ""; var same := 0.0; var fight := 0.0; var stuck := 0
	while t < lim:
		await get_tree().physics_frame; var dt := get_physics_process_delta_time(); t += dt
		if main.hero == null or Game.places == null: continue
		bot.live(dt)
		if not Game.playing: continue
		var g: String = Goals.now().get("text", ""); var where := g + str(Game.s.day)
		same = same + dt if where == last_goal and g != "" and Game.director.now == null else 0.0; last_goal = where
		fight = fight + dt if Game.director.now else 0.0
		if fight > 300.0:
			var i := Game.director.now; print("STUCK in %s, age %.0f, arrived %s, clock held %s, hero %s mode %d act %s held %s gripped %s, center %s" % [i.kind, i.age, i.arrived, i.holds_clock(), main.hero.global_position.snapped(Vector3.ONE), main.hero.mode, main.hero.act, main.hero.held, main.hero.gripped, i.pos.snapped(Vector3.ONE)])
			for f: Variant in i.foes: if is_instance_valid(f): print("STUCK   %s at %s state %d hp %.0f down %s" % [f.kind, f.global_position.snapped(Vector3.ONE * .1), f.state, f.hp, f.down])
			stuck += 1; break
		if same > 100.0: print("STUCK on '%s' at %s, %s, indoors %s, screens %d" % [g, main.hero.global_position.snapped(Vector3.ONE), Rules.clock_text(Game.s.hour), main.hero.indoors, Game.hud.screens.size()]); stuck += 1; break
		if OS.has_environment("TRACE") and int(t / 5.0) != int((t - dt) / 5.0): print("  %5.0fs d%d %s %s | %s | %s mode %d hp %d %s" % [t, Game.s.day, Rules.clock_text(Game.s.hour), Ink.money(Game.s.money), g, main.hero.global_position.snapped(Vector3.ONE), main.hero.mode, main.hero.hp, Game.director.now.kind if Game.director.now else ""])
		if Game.s.day > days: break
	var by := {}; var tot := {}
	for e: Array in bot.ledger:
		var k: String = (e[2] as String).get_slice(":", 0).get_slice(" upgraded", 0)
		by[k] = by.get(k, 0) + e[1]; tot[e[0]] = tot.get(e[0], 0) + (e[1] if e[1] > 0 else 0)
	print("LIFE %s at %s: %.0f s played, day %d, tut %d, saves %d, chapter %d, level %d/%d, money %d, fines %d, kos %d" % [path, home, t, Game.s.day, Game.s.tut, Game.s.saves, Game.s.chapter, Game.level(), Game.level("civ"), Game.s.money, Game.s.fines, Game.s.log.get("kos", 0)])
	print("LIFE earned per day ", tot); print("LIFE ledger ", by); print("LIFE powers ", Game.s.powers, " suits ", Game.s.owned.size(), " cards ", Game.s.cards.size(), " marks ", Game.s.marks)
	var ok: bool = stuck == 0 and Game.s.day > days and Game.s.tut >= 4 and Game.s.saves > 0; print("LIFE ", "ok" if ok else "FAIL"); get_tree().quit(0 if ok else 1)

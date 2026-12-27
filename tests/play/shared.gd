extends Node
## Two copies of the game share a city: the host calls out a mugging, the guest flies in and does the punching.
## Arguments: host or guest.

var main: Main
var bot := Bot.new()


func _ready() -> void:
	var role := OS.get_cmdline_user_args()[0]; seed(5 if role == "host" else 6)
	Game.quiet = true; main = Main.new(); main.set_meta("bare", true); add_child(main)
	await main.assemble(func(_p: float) -> void: pass)
	Game.playing = true; Game.director.enabled = false; Game.s.tut = 4; Game.s.name = role.capitalize(); Game.s.hero_name = role.capitalize() + "man"; Game.s.suit = "keystone" if role == "host" else "night_shift"
	var hud := Hud.new(); main.add_child(hud); main.move_child(hud, 0); add_child(bot); var h := main.hero; bot.h = h
	h.global_position = Vector3(88 if role == "host" else 110, .3, 40); h.change(); h.set_mode_walk(); Game.s.hour = 9.0 if role == "host" else 20.0
	var got := []; Game.director.settled.connect(func(i: Incident, ok: bool, r: Dictionary) -> void: got.append([i.kind, ok, r.cash]))
	if role == "host": check("opens", Net.host())
	else: Net.join("127.0.0.1")
	var t := 0.0
	while Net.peers.is_empty() and t < 40.0: await get_tree().process_frame; t += get_process_delta_time()
	check("sees the other hero", not Net.peers.is_empty())
	if Net.peers.is_empty(): _end(); return
	var other: Hero = Net.peers.values()[0].hero; await _secs(1.5)
	check("friend stands where they should", other.global_position.distance_to(Vector3(110 if role == "host" else 88, 0, 40)) < 4.0)
	check("friend wears their suit", other.suited and other.suit_id == ("night_shift" if role == "host" else "keystone"))
	if role == "guest": check("shares the clock", absf(Game.s.hour - 9.0) < 1.0)
	if role == "host":
		Game.director.call_out("mugging", Plan.sidewalk_near(Vector3(150, 0, 60))); var moved := 0.0; var worst := 0.0; t = 0.0
		while got.is_empty() and t < 60.0:
			await get_tree().process_frame; t += get_process_delta_time(); moved = maxf(moved, other.global_position.distance_to(Vector3(110, 0, 40))); worst = maxf(worst, main.hero.max_hp() - main.hero.hp)
		check("watched the friend travel", moved > 15.0)
	else:
		t = 0.0
		while Game.director.now == null and t < 20.0: await get_tree().process_frame; t += get_process_delta_time()
		check("hears the call", Game.director.now is Mirror); t = 0.0; var most := 0; var first := {}; var strode := 0.0
		while got.is_empty() and t < 55.0:
			await get_tree().physics_frame; var dt := get_physics_process_delta_time(); t += dt; bot._t += dt; Game.hud.cool = 0.0; most = maxi(most, Foe.all.size()); var i := Game.director.now
			for f: Foe in Foe.all:
				if not f.down and f.state in [Foe.IDLE, Foe.CHASE]: strode = maxf(strode, f.global_position.distance_to(first.get_or_add(f.net_id, f.global_position)))
			if i and i.arrived and i.foes_left() > 0: bot.fight(dt)
			elif i: bot.go(i.pos + Vector3(0, 2, 0), 5.0, dt)
		bot.free_all(); check("saw the crooks", most >= 2); check("saw them move (%.1f m)" % strode, strode > 1.0)
	check("the call is won for both", got.size() > 0 and got[0][1] == true); print("SHARED %s result %s" % [role, got])
	await _secs(1.0); Net.leave(); await _secs(.3); check("leaves cleanly", Net.peers.is_empty() and not Net.online()); _end()


var bad := 0
func check(what: String, ok: bool) -> void:
	print("SHARED %s %s: %s" % [OS.get_cmdline_user_args()[0], "ok  " if ok else "FAIL", what]); if not ok: bad += 1


func _end() -> void: print("SHARED %s done, %d failed" % [OS.get_cmdline_user_args()[0], bad]); get_tree().quit(bad)
func _secs(s: float) -> void: await get_tree().create_timer(s).timeout

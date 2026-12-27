extends Node
## Save, close, open again and carry on, through the real title screen. Run it with XDG_DATA_HOME set to a
## throwaway folder: it writes a save file.

var bad := 0
func check(what: String, ok: bool) -> void: print("RESUME %s %s" % ["ok  " if ok else "FAIL", what]); if not ok: bad += 1
func _secs(s: float) -> void: await get_tree().create_timer(s).timeout
func _press(start: String) -> void:
	for b: Button in Game.hud.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and not b.disabled and b.text.to_lower().begins_with(start.to_lower()): b.pressed.emit(); return
	check("there is a '%s' button" % start, false)


func _open() -> Main:
	var m := Main.new(); add_child(m)
	while Game.hud == null or Game.hud.screens.is_empty() or not Game.hud.screens[0] is Title or not (Game.hud.screens[0] as Title).ready_: await get_tree().process_frame
	return m


func _ready() -> void:
	get_tree().create_timer(80.0).timeout.connect(func() -> void: print("RESUME FAIL ran out of time"); get_tree().quit(9))
	if OS.get_environment("XDG_DATA_HOME") == "": print("RESUME needs XDG_DATA_HOME"); get_tree().quit(2); return
	Game.s.merge({"name": "Robin", "hero_name": "Tall Order", "money": 777, "day": 4, "hour": 15.5, "path": "college", "home": "loft", "tut": 5, "saves": 12, "suit": "night_shift", "chapter": 2}, true); Game.s.powers.heat = 2; Game.save()
	Game.s = Game.fresh(); var m := await _open(); var t: Title = Game.hud.screens[0]
	_press("New life"); await _secs(.4); check("a new life asks before replacing the old one", Game.hud.screens.size() == 2 and Game.hud.screens[1] is Screen.Ask); _press("Keep it"); await _secs(.4); check("keeping it goes back to the title", Game.hud.screens.size() == 1 and Game.hud.screens[0] == t)
	_press("Continue"); await _secs(2.0); check("the game starts", Game.playing and not Game.hud.modal)
	check("the same person", Game.s.name == "Robin" and Game.s.hero_name == "Tall Order" and Game.s.path == "college" and Game.s.home == "loft" and Game.s.chapter == 2); var owed := 0; for i: int in Game.s.medals: owed += int(Medals.LIST[i][4])      # an old save has some coming to it
	check("the same money and powers", Game.s.money == 777 + owed and Game.s.powers.heat == 2 and Game.s.suit == "night_shift")
	check("the same time", Game.s.day == 4 and absf(Game.s.hour - 15.5) < .3); check("standing somewhere sensible", m.hero.global_position.y > -1.0 and m.hero.global_position.y < 40.0 or m.hero.indoors)
	Game.s.money = 900; Game.hud.open(Options.Pause.new()); await _secs(.3); _press("Save and quit"); await _secs(1.0); check("back on the title", not Game.playing and Game.hud.screens.size() == 1 and Game.hud.screens[0] is Title); check("the clock is not paused", not get_tree().paused)
	Game.s = Game.fresh(); _press("Continue"); await _secs(1.5); check("and in again", Game.playing and Game.s.money == 900)
	print("RESUME done, %d failed" % bad); get_tree().quit(bad)

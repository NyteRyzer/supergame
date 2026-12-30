extends Node
## Headless checks: godot --headless --path . res://tests/test_runner.tscn
## Exits with the number of failures, so a build stops on the first broken rule.

var ran := 0
var bad := 0


func _ready() -> void:
	Game.quiet = true; var t0 := Time.get_ticks_msec()
	for s: String in ["_mask_rule", "_money", "_progress", "_calls", "_data", "_saves", "_controls", "_suits", "_lines", "_small_things", "_friends", "_economy", "_pace"]: print("- ", s.trim_prefix("_").replace("_", " ")); call(s)
	print("- the city"); await _city()
	print("- fines in the street"); await _street()
	print("- fights that cannot get stuck"); await _fights()
	print("- effects that tidy up"); await _effects()
	print("%d checks, %d failed, %.1f s" % [ran, bad, (Time.get_ticks_msec() - t0) / 1000.0]); get_tree().quit(mini(bad, 100))


func ok(what: String, yes: bool) -> void:
	ran += 1
	if not yes: bad += 1; print("  FAIL ", what)


func eq(what: String, a: Variant, b: Variant) -> void: ok("%s: %s should be %s" % [what, a, b], a == b)


# ------------------------------------------------------------------ keeping it smooth
## Pretends to be a device: ms the processor needs, ms the graphics chip needs for the full picture, and how the two shrink with the setting.
func _device(cpu: float, gpu: float, secs: float, q := 1, screen := 60.0) -> Dictionary:
	Pacer.reset(); Game.opts.quality = q; var t := 0.0; var moves := 0; var late := 0.0; var beat := 1.0 / screen
	while t < secs:
		var s: float = [.62, .82, 1.0][Game.opts.quality] * Pacer.STEPS[Pacer.at]; var c: float = cpu * [.6, .8, 1.0][Game.opts.quality]
		var need := maxf(c, gpu * s * s) * .001; var dt := ceilf(need / beat - .02) * beat if need > beat else beat      # the screen only takes a picture on its own beat
		t += dt; if t > secs - 20.0 and dt > 1.0 / 58.0: late += dt
		match Pacer.frame(dt, 1.0 / 60.0):
			"sharp": moves += 1
			"lower": Game.opts.quality -= 1; moves += 1
	return {"at": Pacer.at, "q": Game.opts.quality, "moves": moves, "late": late / 20.0}


func _pace() -> void:
	var o: Dictionary = Game.opts.duplicate(true); Game.opts.merge({"dyn": true, "auto_q": true}, true)
	var d := _device(6, 9, 60); ok("a quick phone is left alone: %s" % d, d.at == 0 and d.q == 1 and d.moves == 0)
	d = _device(8, 34, 12); ok("a slow graphics chip gets a softer picture within seconds: %s" % d, d.at > 0 and d.q == 1)
	d = _device(8, 34, 240); ok("and then keeps up, with a rare try at more: %s" % d, d.late < .12 and d.q == 1 and d.moves < 30)
	d = _device(22, 8, 40); ok("a slow processor gets the lower setting and its sharp picture back: %s" % d, d.q == 0 and d.late < .1 and d.at == 0)
	d = _device(9, 90, 60); ok("a very slow chip gets both: %s" % d, d.q == 0 and d.at > 0)
	d = _device(60, 90, 120); ok("one that cannot manage settles down: %s" % d, d.q == 0 and d.moves < 24)
	Game.opts.auto_q = false; d = _device(22, 8, 60); ok("a setting you chose yourself stays: %s" % d, d.q == 1)
	Game.opts.dyn = false; d = _device(8, 34, 30); ok("and with softening off nothing changes: %s" % d, d.at == 0 and d.moves == 0)
	for r: Array in [[60.0, 60, 60], [120.0, 60, 60], [90.0, 60, 90], [144.0, 60, 72], [165.0, 60, 55], [120.0, 30, 30], [90.0, 30, 30], [60.0, 0, 0], [0.0, 60, 60]]: eq("asked for %d on a %d Hz screen" % [r[1], r[0]], Pacer.rate(r[0], r[1]), r[2])
	Pacer.at = 4; Game.opts.dyn = true; ok("the softest picture can still be read", Pacer.sharpness(0, 720, false) * 720 > 390 and Pacer.sharpness(0, 1080, true) * 1080 > 380); Game.opts = o; Pacer.reset(); ok("phones are not drawn sharper than a hand can see", Pacer.sharpness(1, 1440, true) < .6 and Pacer.sharpness(1, 1080, false) > .8)


# ------------------------------------------------------------------ rules
func _mask_rule() -> void:
	eq("seen without a mask", Rules.fine_due(false, 1, 99), 20)
	eq("seen with a mask", Rules.fine_due(true, 5, 99), 0)
	eq("nobody saw", Rules.fine_due(false, 0, 99), 0)
	eq("straight after another fine", Rules.fine_due(false, 3, 1.0), 0)
	eq("the next time", Rules.fine_due(false, 3, 6.0), 20)
	ok("sees ahead", Rules.in_view(Vector3.ZERO, Vector3(0, 0, -1), Vector3(0, 0, -30)))
	ok("not behind", not Rules.in_view(Vector3.ZERO, Vector3(0, 0, -1), Vector3(0, 0, 30)))
	ok("hears close by", Rules.in_view(Vector3.ZERO, Vector3(0, 0, -1), Vector3(0, 0, 5)))
	ok("not across town", not Rules.in_view(Vector3.ZERO, Vector3(0, 0, -1), Vector3(0, 0, -60)))
	ok("notices a flyer", Rules.in_view(Vector3.ZERO, Vector3(0, 0, -1), Vector3(0, 25, -20)))


func _money() -> void:
	eq("Ma and Pa charge nothing", Rules.rent("farmhouse"), 0)
	var last := -1
	for h in ["farmhouse", "studio", "loft", "penthouse"]: ok("%s costs more than the one before" % h, Rules.rent(h) > last); last = Rules.rent(h)
	ok("full-time heroes earn more a call", Rules.bounty("robbery", .8, "hero") > Rules.bounty("robbery", .8, "star"))
	ok("doing it well pays", Rules.bounty("fire", 1.0, "hero") > Rules.bounty("fire", .2, "hero"))
	eq("late copy pays half", Rules.shift_pay(1, 1, 18), roundi(Rules.shift_pay(1, 1, 12) * .5))
	ok("no work, no pay", Rules.shift_pay(0, 0, 12) == 0 and Rules.stipend([]) == 0)
	ok("good marks pay", Rules.stipend([1.0, 1.0]) > Rules.stipend([.5, .5]))
	eq("a clean suit is free to repair", Rules.repair_cost(0, "keystone", "studio"), 0)
	ok("the loft mends cheaper", Rules.repair_cost(.8, "monument", "loft") < Rules.repair_cost(.8, "monument", "studio"))
	ok("students pay less for powers", Rules.power_price("heat", 0, "college") < Rules.power_price("heat", 0, "hero"))
	eq("nothing left to buy", Rules.power_price("heat", 99), -1)


func _progress() -> void:
	eq("day one", Rules.level_of(0)[0], 1); eq("one level up", Rules.level_of(Rules.xp_for(1))[0], 2); eq("levels stop", Rules.level_of(99999999)[0], int(Rules.bal().levels.max))
	for i in range(1, 19): ok("level %d asks more" % i, Rules.xp_for(i + 1) > Rules.xp_for(i))
	eq("clock", Rules.clock_text(0.0) + Rules.clock_text(13.5), "12:00 AM1:30 PM"); eq("weekday", Rules.weekday(8), "Monday")
	for id: String in Rules.bal().powers:
		var p: Dictionary = Rules.bal().powers[id]
		for k: String in p:
			if p[k] is Array and k != "cost": eq("%s has a %s for every tier" % [id, k], p[k].size(), p.cost.size() + 1)


func _calls() -> void:
	for i in 40: ok("a first call is one you can handle", not Rules.pick_incident(i / 40.0, [], 0) in ["machine", "robbery", "airliner", "meteor", "jets", "bomb", "train"])
	var seen := {}
	for i in 400: seen[Rules.pick_incident(i / 400.0, [], 20)] = 1
	eq("every ordinary emergency turns up", seen.size(), 12); ok("raids only come from the story", not seen.has("raid1"))
	ok("no repeats", Rules.pick_incident(0.01, ["mugging"], 9) != "mugging")
	for g: Array in [[.96, "A+"], [.9, "A"], [.6, "C"], [.1, "D"]]: eq("grade", Rules.letter(g[0]), g[1])


func _data() -> void:
	var s := Rules.suits(); eq("three suits to start with", s.starter.size(), 3)
	for id: String in s.starter: eq("%s is free" % id, int(s.suits[id].price), 0)
	eq("every suit is listed once", s.order.size(), s.suits.size()); var buy := 0
	for id: String in s.order:
		ok("%s exists" % id, s.suits.has(id))
		if not id in s.starter and not s.suits[id].get("reward", false): buy += 1; ok("%s has a price" % id, s.suits[id].price > 0)
	ok("plenty to buy", buy >= 6)
	for q in ["m_title", "m_day", "m_night", "m_home", "m_action", "l_wind", "l_city", "l_country", "l_engine"]: ok("sound: %s" % q, ResourceLoader.exists("res://assets/audio/%s.ogg" % q))


func _saves() -> void:
	var keep := Game.s; Game.s = Game.fresh(); Game.s.merge({"name": "Test", "money": 1234, "day": 9, "hour": 17.25, "path": "college", "home": "loft", "suit": "neon_noodle", "marks": [.5, 1.0], "saves": 14}, true); Game.s.powers.heat = 2; Game.s.owned.append("neon_noodle"); Game.s.look.hairc = 3
	var was: Dictionary = Game.s.duplicate(true); Game.apply(JSON.parse_string(JSON.stringify(Game.s)))
	for k: String in was: ok("%s survives a save (%s, %s)" % [k, was[k], Game.s.get(k)], JSON.stringify(was[k]) == JSON.stringify(Game.s[k]) and typeof(was[k]) == typeof(Game.s[k]))
	Game.apply({"suit": "nonsense", "home": "moon", "path": 7, "money": 5.0, "powers": {"heat": 99}}); eq("a damaged save still loads", [Game.s.suit, Game.s.home, Game.s.path, Game.s.money], ["keystone", "studio", "star", 5]); ok("powers stay in range", Rules.power_price("heat", Game.s.powers.heat) == -1)
	Game.s = keep


## Changing keys never leaves two actions on one key, nor one without any, and survives being saved.
func _rebinding() -> void:
	var was: Variant = Game.opts.get("binds"); var disk := Game.quiet; Game.quiet = true; Game.opts.erase("binds"); Game.bind_keys()
	var twice := func() -> String:
		var seen := {}
		for a: String in Game.KEYS:
			for c: int in Game.bound(a):
				if seen.has(c): return "%s and %s" % [a, seen[c]]
				seen[c] = a
		return ""
	eq("no key does two things", twice.call(), "")
	eq("taking a key swaps it", Game.rebind("dodge", 0, KEY_E), "use"); eq("the other one gets the old key", [Game.bound("dodge"), Game.bound("use")], [[KEY_E], [KEY_Q]]); eq("prompts follow", [Game.key_text("dodge"), Game.key_text("use")], ["E", "Q"])
	ok("the engine hears the new key", InputMap.action_get_events("dodge").any(func(e: InputEvent) -> bool: return e is InputEventKey and e.physical_keycode == KEY_E)); ok("the controller still works", InputMap.action_get_events("dodge").any(func(e: InputEvent) -> bool: return e is InputEventJoypadButton))
	Game.rebind("block", 1, -MOUSE_BUTTON_RIGHT); eq("a second key can be taken too", [Game.bound("block"), Game.bound("heavy")], [[KEY_R, -MOUSE_BUTTON_RIGHT], [KEY_K]]); Game.unbind("block", 1); eq("and cleared", Game.bound("block"), [KEY_R]); Game.unbind("block", 0); eq("the last key stays", Game.bound("block"), [KEY_R])
	Game.set_arrows(true); ok("arrows can walk", Game.arrows_walk() and Game.bound("look_up").is_empty()); eq("arrows leave no doubles", twice.call(), ""); Game.set_arrows(false); ok("and go back", Game.bound("look_up") == [KEY_UP] and Game.bound("fwd") == [KEY_W])
	Game.rebind("grab", 0, KEY_B); Game.opts = JSON.parse_string(JSON.stringify(Game.opts)); Game.bind_keys(); eq("keys survive a save", [Game.bound("grab"), Game.key_text("grab")], [[KEY_B], "B"])
	Game.usual_keys(); eq("and all go back", Game.bound("dodge"), [KEY_Q]); eq("walking keys are named together", Game.key_text("move"), "WASD")
	if was != null: Game.opts["binds"] = was
	Game.bind_keys(); Game.quiet = disk


## Every suit, masked and not, is made only of parts with a real colour.
func _suits() -> void:
	for id: String in Rules.suits().suits:
		for on: bool in [true, false]:
			var spec := Parts.hero({"skin": 1, "hair": "short", "hairc": 0}, Rules.suits().suits[id], on)
			ok("%s is fully coloured%s" % [id, "" if on else " without the mask"], spec.all(func(q: Array) -> bool: return q.size() > 1 and q[0] is String and q[1] is Color))


## In GDScript an "if" later on a line takes the "else" of the next line for itself. That once left a robot unable to shoot.
func _lines() -> void:
	var todo := ["res://scripts"]; var re := RegEx.create_from_string("^\\t*(if|elif)\\b.*[:;]\\s*(for [^:]*:\\s*)?if\\b[^;]*:"); var said := RegEx.create_from_string("\"(\\\\.|[^\"\\\\])*\"")
	while not todo.is_empty():
		var at: String = todo.pop_back(); todo.append_array(Array(DirAccess.get_directories_at(at)).map(func(d: String) -> String: return at + "/" + d))
		for f in DirAccess.get_files_at(at):
			if not f.ends_with(".gd"): continue
			var last := ""; var n := 0; var bad_at := []
			for l in FileAccess.get_file_as_string(at + "/" + f).split("\n"):
				n += 1; var bare := l.strip_edges()
				if bare == "" or bare.begins_with("#"): continue
				if (bare.begins_with("else") or bare.begins_with("elif")) and l.find(bare[0]) == last.find(last.strip_edges()[0]) and re.search(said.sub(last, "", true)): bad_at.append(n)
				last = l
			ok("%s: no else is taken by the line above %s" % [f, bad_at], bad_at.is_empty())


func _controls() -> void:
	for a: String in Game.KEYS:
		var kinds := {}
		for e in InputMap.action_get_events(a): kinds["pad" if e is InputEventJoypadButton or e is InputEventJoypadMotion else "keys"] = 1
		if not a in ["map", "track", "wave", "slam", "whirl", "flare", "heat", "frost", "cruise", "keys", "look_left", "look_right", "look_up", "look_down"]: ok("%s works from a controller" % a, kinds.has("pad"))
		ok("%s works from keys or mouse" % a, kinds.has("keys"))
		ok("%s has a name on the keyboard" % a, not Game.key_text(a) in ["", "None", a])
		for t: Dictionary in [Game.PAD_TEXT, Game.TOUCH_TEXT]: ok("%s has a name in every scheme" % a, t.has(a) or a in ["fwd", "back", "left", "right", "next_power", "prev_power", "cruise", "keys", "look_left", "look_right", "look_up", "look_down"])
	_rebinding()
	for q: Array in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B]]: ok("%s on a controller" % q[0], InputMap.action_get_events(q[0]).any(func(e: InputEvent) -> bool: return e is InputEventJoypadButton and e.button_index == q[1]))
	var used := {}
	for id: String in TouchPad.BTNS: used[TouchPad.BTNS[id][0]] = 1
	for a in ["light", "heavy", "jump", "sink", "dodge", "cast", "next_power", "grab", "block", "fast", "use", "sight", "suit", "mask", "phone", "menu"]: ok("%s has a touch button" % a, used.has(a))


## Medals, challenges, dyes, pages, fame, weather.
func _small_things() -> void:
	var code := ""
	for d: String in ["core", "hero", "incidents", "life", "ui", "world"]: for f in DirAccess.get_files_at("res://scripts/" + d): if f.ends_with(".gd"): code += FileAccess.get_file_as_string("res://scripts/%s/%s" % [d, f])
	var known := func(k: String) -> bool: return k in ["saves", "rep", "day", "fans", "money", "pages", "cards", "suits", "runs"] or code.contains("bump(\"%s\")" % k) or Rules.bal().incidents.has(k)
	ok("thirty medals", Medals.LIST.size() == 30); var names := {}; var cash := 0
	for m: Array in Medals.LIST: names[m[0]] = 1; cash += int(m[4]); ok("medal %s can be earned" % m[0], known.call(m[2]) and m[3] > 0)
	ok("every medal has its own name", names.size() == 30); ok("medals pay $%d in all" % cash, cash > 3000 and cash < 6000)
	for q: Array in Daily.POOL: ok("challenge '%s' can be finished" % q[1], known.call(q[0]))
	var seen := {}
	for day in range(1, 60): var a := Daily.pick(day); ok("three different challenges on day %d" % day, a.size() == 3 and a[0] != a[1] and a[1] != a[2] and a[0] != a[2] and a == Daily.pick(day)); for i: int in a: seen[i] = 1
	ok("every challenge comes round", seen.size() == Daily.POOL.size())
	var at := []; for i in Favours.PAGES: at.append(Favours.page_at(i))
	for i in Favours.PAGES: var gap := INF; for j in Favours.PAGES: if i != j: gap = minf(gap, at[i].distance_to(at[j])); ok("page %d lies on its own, %d m from the next" % [i, gap], gap > 60.0 and at[i] == Favours.page_at(i))
	for c: Array in Favours.CARTS: ok("%s are sold in the city" % c[1], Plan.in_city(c[0]))
	var raw: Dictionary = Rules.suits().suits.keystone.duplicate(true); var red := Rules.dyed("keystone", {"dyes": {"keystone": {"main": "ff0000", "second": "nonsense"}}})
	ok("a dye changes the suit", red.main == "ff0000"); ok("a bad colour is ignored", red.second == raw.second); ok("the suit in the shop is untouched", Rules.suits().suits.keystone == raw); ok("junk dyes are ignored", Rules.dyed("keystone", {"dyes": 4}) == raw and Rules.dyed("keystone", {"dyes": {"keystone": "x"}}) == raw)
	var keep := Game.s; Game.s = Game.fresh(); Game.s.fans = 100; ok("shirts sell a little", Favours.merch() == 2); Game.s.fans = 9999999; ok("and never too much", Favours.merch() == 90)
	Game.s.pages = [1, 2]; ok("pages are counted", Daily.count("pages") == 2); Daily.roll(); var one: Dictionary = Game.s.daily.duplicate(true); Daily.roll(); ok("challenges stay put all day", Game.s.daily == one); Game.s.day = 2; Daily.roll(); ok("and change overnight", Game.s.daily.day == 2); Game.s = keep
	var kinds := {}; for day in range(1, 80): for part in 4: var k := Weather.on(day, part); kinds[k] = int(kinds.get(k, 0)) + 1; ok("weather repeats itself exactly", k == Weather.on(day, part))
	ok("every kind of weather turns up: %s" % kinds, kinds.size() == Weather.KINDS.size()); ok("mostly fine", int(kinds.get("clear", 0)) + int(kinds.get("cloudy", 0)) > 150)


## A person who answers six or seven calls a day. How many days until there is nothing left to buy?
func _friends() -> void:
	for id: String in Folk.ALL:
		ok("%s has something to say" % id, Friends.CHATS.has(id) and Friends.CHATS[id].size() >= 4); ok("%s is worth knowing" % id, Friends.PERKS[id].size() == 2)
		for c: Array in Friends.CHATS[id]: ok("%s: '%s' has an answer that goes down well" % [id, c[0]], c.size() >= 3 and c.slice(1).any(func(o: Array) -> bool: return o.size() == 3 and o[2] == true))
	for m: Array in Mail.DAILY: ok("a text from somebody real, with two answers", Folk.ALL.has(m[0]) and m.size() == 4 and (m[2] as Array).size() == 2)
	var was: Dictionary = Game.s; Game.s = Game.fresh(); var s := Game.s
	eq("strangers first", Friends.level("bess"), 0); eq("no favours yet", Friends.repair(100), 100); ok("a good talk counts", Friends.warm("bess")); ok("once a day", not Friends.warm("bess")); eq("a familiar face", Friends.level("bess"), 1)
	for d in range(2, 9): s.day = d; Friends.warm("bess"); Friends.warm("odette"); Friends.warm("rook")
	eq("close friends after eight days", Friends.level("bess"), 4); eq("repairs get cheaper", Friends.repair(100), 70); eq("shifts pay more", Friends.shift(100), 110); ok("Rook tears one up", Friends.forgives()); ok("but not two", not Friends.forgives())
	s.job = {}; ok("no photo without a job", Scoop.subject().is_empty())
	for n: String in Scoop.SIGHT: ok("%s is a sight on the map" % n, Plan.SIGHTS.has(n)); var a: Array = Scoop.SIGHT[n]; ok("%s is photographed from the pavement" % n, (a[2] as Vector3).y < 1.0 and (a[2] as Vector3).distance_to(a[0]) > float(a[1]))
	Game.s = was


func _economy() -> void:
	var avg := 0.0; var w := 0.0
	for k: String in Rules.bal().incidents: var i: Dictionary = Rules.bal().incidents[k]; avg += i.weight * i.bounty; w += i.weight
	avg /= w; var days := {}; var first := {}
	for path in ["star", "college", "hero"]:
		var all := 0; for id: String in Rules.bal().powers: for t in range(int(Rules.bal().powers[id].start), Rules.bal().powers[id].cost.size()): all += Rules.power_price(id, t, path)
		for id: String in Rules.suits().order: all += int(Rules.suits().suits[id].price)
		for m: Array in Medals.LIST: if m[4] <= 150: all -= int(m[4])      # the easier medals come along the way
		var calls := 7 if path == "hero" else 6; var day: float = calls * avg * Rules.bal().paths[path].bounty * (.6 + .6 * .75) - Rules.rent("studio") - 55.0 + 2 * 48.0 + 2 * 25.0      # two of the day's challenges and a couple of favours
		if path == "star": day += Rules.shift_pay(.75, .8, 12)
		if path == "college": day += Rules.stipend([.8])
		days[path] = all / day; first[path] = Rules.power_price("heat", 0, path) / day; print("  %s: $%d a day, $%d to buy everything, %.1f days (%.1f hours)" % [path, day, all, days[path], days[path] * 800.0 / 3600.0])
		ok("%s: something new on the first day" % path, first[path] < 1.0); ok("%s: a grind, but not a long one" % path, days[path] > 8 and days[path] < 28)
		ok("%s: can afford the penthouse and still save" % path, day + Rules.rent("studio") - Rules.rent("penthouse") > 100)
	ok("no path is a mistake", days.values().max() / days.values().min() < 1.6)


# ------------------------------------------------------------------ the world
var main: Main
func _city() -> void:
	main = Main.new(); main.set_meta("bare", true); add_child(main); await main.assemble(func(_p: float) -> void: pass)
	var city := main.world.city; var ar := city.ar; var lines: Array = ar.written + main.world.town.ar.written + main.world.wilds._tx.written; var logs: Array = ar.sg.log + main.world.town.ar.sg.log
	city.attend(main.hero.global_position); city.set_process(false); var empty := 0; var fronts := 0
	for b: Vector2i in city.todo:
		var d := Mesher.new(); ar.begin(d, d); ar.sg.tally = {}
		for j: Array in city.todo[b]:
			var n := d.v.size(); ar.fr.draw(d, j); fronts += 1
			if d.v.size() == n: empty += 1
		lines.append_array(ar.sg.near.lines); lines.append_array(ar.sg.far.lines)
	var names := {}; var looks := {}; var shops := 0; var lost := {}; var texts := {}
	for l: Array in logs:
		if l[3] is int: shops += 1; names[l[0]] = true; looks[[l[1], l[2], l[3]]] = true
	for l: Array in lines:
		texts[l[0]] = true
		for ch in Glyphs.say(l[0], l[1]):
			if ch != " " and not (Glyphs.face(l[1])["g"] as Dictionary).has(ch): lost["%s in %s" % [ch, l[1]]] = l[0]
	print("  %d towers, no two alike; %d shops, %d looks, %d names; %d lines of lettering, %d different; %d fronts" % [ar.made.size(), shops, looks.size(), names.size(), lines.size(), texts.size(), fronts])
	for q: Array in [["Sandwiches", "Sandwich"], ["Watches", "Watch"], ["Mattresses", "Mattress"], ["Hobbies", "Hobby"], ["Smoothies", "Smoothie"], ["Books", "Book"], ["Delicatessen", "Delicatessen"], ["Eyeglasses", "Eyeglasses"]]: eq("one of " + q[0], Names.single(q[0]), q[1])
	for t: Array in Names.TRADES.values():
		for w in (t[2] as String).split("|"):
			var one := Names.single(w); ok("%s is spelled right" % one, one == w or not (one.ends_with("che") or one.ends_with("sse") or one.ends_with("she") or (one.ends_with("ie") and one != "Smoothie")))
	await get_tree().physics_frame; var sp := main.get_world_3d().direct_space_state; var ball := PhysicsShapeQueryParameters3D.new(); var sph := SphereShape3D.new(); sph.radius = 6.0; ball.shape = sph; ball.collision_mask = 1
	for r: Dictionary in Races.RUNS:
		for j in r.pts.size(): ball.transform.origin = Races._pt(r.pts[j]); ok("ring %d of %s hangs in clear air" % [j + 1, r.name], sp.intersect_shape(ball, 1).is_empty())
	for i in Favours.PAGES: var up := Game.places.fav._perch(Favours.page_at(i)); ok("page %d is up high, at %d m" % [i, up.y], up.y > (4.5 if i < 18 else .5))
	ok("a real skyline", ar.made.size() >= 60); ok("signs everywhere", texts.size() > 2500); eq("fronts with nothing in them", empty, 0)
	eq("no two shops share a sign", looks.size(), shops); eq("no two shops share a name", names.size(), shops); ok("every letter can be painted %s" % [lost], lost.is_empty())
	# a street looks the same after you have been away
	var was := _count(city); for b: Vector2i in city.live.keys(): (city.live[b] as Node).free(); city.live.erase(b)
	city.attend(main.hero.global_position); eq("the same street again", _count(city), was); ok("and there is something in it", was[1] > 10000); city.set_process(true)
	# traffic lights
	var both := 0; var each := [0, 0]
	for i in 180:
		var p := Vector3(44, 0, 44 + 88 * (i % 3)); var a := Traffic.light(i * .1, p, true); var b := Traffic.light(i * .1, p, false); both += int(a > 0 and b > 0); each[0] += int(a == 2); each[1] += int(b == 2)
	eq("never green both ways", both, 0); ok("everybody gets a turn", each[0] > 40 and each[1] > 40)
	var car := Game.traffic.add_car("sedan", Vector3(46.3, 0, 58), 0.0); car.speed = 8.0; Game.traffic.clock = 0.0; var stops := {}
	for i in 36: Game.traffic.clock = i * .5; stops[[Traffic.light(i * .5, Vector3(44, 0, 44), true) < 2, Game.traffic.held(car)]] = true
	eq("cars wait at red and go on green", stops.keys().filter(func(q: Array) -> bool: return q[0] != q[1]).size(), 0); car.queue_free(); Game.traffic.cars.erase(car)
	ok("Tamarack is a long way off", Plan.TOWN.distance_to(Vector3.ZERO) > 5000)


func _count(city: City) -> Array:
	var n := [city.live.size(), 0]
	for b: Vector2i in city.live:
		for m: MeshInstance3D in (city.live[b] as Node).find_children("*", "MeshInstance3D", true, false): n[1] += (m.mesh as ArrayMesh).surface_get_array_len(0) if m.mesh.get_surface_count() > 0 else 0
	return n


## A crook nobody can reach comes out by themselves, and flying off ends the call.
func _fights() -> void:
	var h := main.hero; var d := Game.director; h.masked = true; h.suited = true; h.hp = h.max_hp()
	for kind: String in ["mugging", "getaway", "robbery"]:
		h.global_position = Vector3(88, .3, 44); h.velocity = Vector3.ZERO; d.now = null; var i := d.call_out(kind, h.global_position + Vector3(8, 0, 0))
		if kind == "getaway": i.call("_crew", h.global_position + Vector3(6, 0, 0))
		i.arrived = true; await get_tree().physics_frame; await get_tree().physics_frame
		for f: Foe in i.foes: f.global_position = Vector3(150, -40, 90); f.set_physics_process(false)      # held there
		await get_tree().physics_frame; i._idle = 29.9; for k in 12: await get_tree().physics_frame
		var far := 0.0; for f: Foe in i.foes: far = maxf(far, f.global_position.distance_to(h.global_position)); f.set_physics_process(true)
		ok(kind + ": hidden crooks come out (%.0f m)" % far, i.foes.size() > 0 and far < 60.0); ok(kind + ": the fight is still on", d.now == i)
		h.global_position += Vector3(0, 0, 400); await get_tree().physics_frame; await get_tree().physics_frame; ok(kind + ": leaving ends it", d.now == null)

	h.global_position = Vector3(60, .3, 44); h.velocity = Vector3.ZERO; h.eye.yaw = -PI / 2; h.eye.pitch = 0.0
	var big := Foe.spawn(main, "boss", Vector3(66, 0, 44), PI / 2); big._wait = 0.0; var shots := {}; var hurt_at := h.hp
	for k in 240:
		h.set_mode_walk(); h.velocity = Vector3.ZERO; h.global_position = Vector3(60, 16, 44); await get_tree().physics_frame
		for s in Game.fx.get_children(): if s is Shot: shots[s.get_instance_id()] = 1
	ok("the big machine shoots at someone overhead (%d shots)" % shots.size(), shots.size() >= 4); big.queue_free(); await get_tree().physics_frame; h.hp = maxf(hurt_at, h.max_hp()); h.global_position = Vector3(60, .3, 44)
	for kind: String in ["thug", "shell"]:
		var f := Foe.spawn(main, kind, Vector3(66, 0, 44), PI / 2); await get_tree().physics_frame; f.freeze(3.0); ok(kind + ": enough cold freezes solid", f.state == Foe.ICE and is_instance_valid(f._iced))
		var p := f.global_position; for k in 60: await get_tree().physics_frame
		ok(kind + ": and stays put", f.global_position.distance_to(p) < .2); f.t = 6.0; await get_tree().physics_frame; await get_tree().physics_frame; ok(kind + ": then thaws", f.state != Foe.ICE); f.queue_free(); await get_tree().physics_frame


func _effects() -> void:
	var h := main.hero; var fx := Game.fx; var p := Vector3(132, .1, 10); h.global_position = p; h.velocity = Vector3.ZERO; h.set_mode_walk(); h.act = ""; h.beam = ""; Engine.time_scale = 12.0
	for i in 160: await get_tree().physics_frame
	await fx.warm(); ok("models for fights are kept ready", fx._kept.get_child_count() > 3); for i in 60: await get_tree().physics_frame
	var before := fx.get_child_count(); var up := p + Vector3(0, 2, -4)
	for k: String in Fx.WORDS: fx.word(k, up)
	fx.sonic(h, up, Vector3.FORWARD, h.colours()); fx.quake(p, 9.0, Fx.HOT); fx.blast(up, 3.0); fx.flare(up, Vector3.UP, 5.0, .5, 2.0, Fx.COLD); fx.bubble(up, 4.0, "ffffff"); fx.glints(up, 8, 1.0, Fx.COLD); fx.spikes(p, 2.0); fx.ghost(h.rig, Color.WHITE)
	for i in 60: fx.mark(p + Vector3(i * 1.5, 0, 0), Vector3.UP, 1.0, ["ffffff", "000000"], 5.0)
	ok("effects are drawn", fx.get_child_count() > before + 40); ok("only so many marks are kept", fx._marks.size() <= 29)
	h.global_position = p + Vector3(0, 40, 0); h.velocity = Vector3(0, -50, 0); h.mode = Hero.AIR; h._land_t = 9.0
	for i in 400: if h.mode == Hero.AIR: await get_tree().physics_frame
	ok("a long fall ends in a hard landing", h._land_t < 1.0 and h.mode == Hero.WALK)
	for i in 700: if fx.get_child_count() > before: await get_tree().physics_frame
	Engine.time_scale = 1.0; ok("and all cleared away (%d left)" % (fx.get_child_count() - before), fx.get_child_count() <= before)


func _street() -> void:
	Game.playing = true; Game.director.enabled = false; Game.paused_clock = true; Game.s.tut = 9; var h := main.hero; h.global_position = Vector3(88, .3, 44); h.set_mode_walk(); h.suited = true; h.masked = false
	for i in 30: await get_tree().physics_frame
	var c := Game.crowd; for p: Person in c.people.duplicate(): p.global_position = Vector3(900, 0, 900)
	var m: int = Game.s.money; h._seen_t = 99.0; h._use_t = 99.0; h.power("wave"); eq("nobody around, no fine", Game.s.money, m)
	var who: Person = c.people[0]; who.visible = true; who.state = "walk"; who.global_position = h.global_position + Vector3(4, 0, 0); h._seen_t = 99.0; h._use_t = 99.0; h.power("wave"); eq("a pedestrian saw it", Game.s.money, m - 20)
	h.masked = true; h._seen_t = 99.0; h._use_t = 99.0; h.power("wave"); eq("mask on, no fine", Game.s.money, m - 20)
	h.masked = false; h.indoors = true; h._seen_t = 99.0; h._use_t = 99.0; h.power("wave"); eq("indoors, no fine", Game.s.money, m - 20); h.indoors = false

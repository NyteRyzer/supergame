extends Node
## Autoload "Game": the save file, the clock and the wallet. Everything else reads from here.

signal money_changed(delta: int, why: String)
signal toast(text: String, tone: String)
signal caption(text: String)
signal day_started(day: int)
signal progressed(kind: String, level: int)
signal look_changed

const SAVE := "user://save.json"

var s := {}
var playing := false
var hud: Hud               # set by the HUD
var world: World
var hero: Hero
var crowd: Crowd
var traffic: Traffic
var director: Director
var places: Places
var main: Main
var fx: Fx
var style: Style
var paused_clock := false
var touch := false
var quiet := false         # tests: no saving
var opts := {"music": .6, "sfx": .85, "sens": 1.0, "invert": false, "quality": 1 if OS.has_feature("mobile") else 2, "auto_q": true, "dyn": true, "fps": 60 if OS.has_feature("mobile") else 0, "sharp": 0, "shake": true, "flash": true, "rumble": true, "slowmo": true, "hard": "normal"}


func _init() -> void:
	s = fresh()


func fresh() -> Dictionary:
	var b := Rules.bal()
	return {"v": 1, "name": "Alex Reyes", "hero_name": "Highrise", "body": "m", "look": {"skin": 1, "hair": "short", "hairc": 0, "top": "hoodie", "topc": "2f8f8a", "bottom": "jeans", "bottomc": "35507a", "extra": []},
		"suit": "keystone", "owned": Rules.suits().starter.duplicate(), "wear": {}, "money": int(b.start_money), "day": 1, "hour": float(b.clock.start_hour), "path": "star", "home": "studio",
		"trust": float(b.star.trust_start), "marks": [], "hw_due": false, "class_done": 0, "shift_day": 0, "hero_xp": 0, "civ_xp": 0, "rep": 0, "saves": 0, "fines": 0, "fronts": [], "msgs": [], "tut": 0, "pages": [], "fans": 0, "daily": {}, "medals": [], "ghosts": {}, "log": {}, "owed": 0, "powers": Rules.powers_at_start(), "cards": [], "job": {}, "way": {}, "runs": {}, "mail": [], "chapter": 0, "at": {}}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	touch = OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")
	if FileAccess.file_exists("user://options.json"):
		var o: Variant = JSON.parse_string(FileAccess.get_file_as_string("user://options.json"))
		if o is Dictionary: opts.merge(o, true)
	_actions()


func save_opts() -> void:
	if quiet: return
	var f := FileAccess.open("user://options.json", FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(opts))


func _process(dt: float) -> void:
	if not playing or paused_clock or get_tree().paused: return
	if Net.guest(): return
	s.hour += dt / float(Rules.bal().clock.seconds_per_hour)
	if s.hour >= 24.0:
		s.hour -= 24.0
		new_day()


## Midnight, or waking up: rent is taken, stipends are paid.
func new_day() -> void:
	s.day += 1
	var r := Rules.rent(s.home)
	if r > 0: pay(-r, "Rent: " + Rules.bal().homes[s.home].name)
	if s.path == "college" and not s.marks.is_empty():
		var st := Rules.stipend(s.marks)
		if st > 0: pay(st, "Student stipend")
	if Favours.merch() > 0: pay(Favours.merch(), "T-shirt sales")
	day_started.emit(s.day)
	save()


## Moves the clock on, through midnight if need be.
func skip(hours: float) -> void:
	s.hour += hours
	while s.hour >= 24.0: s.hour -= 24.0; new_day()


func pay(n: int, why: String) -> void:
	if n == 0: return
	s.money += n
	money_changed.emit(n, why)


func say(t: String, tone := "note") -> void:
	toast.emit(t, tone)


func gain(kind: String, n: int) -> void:
	var before: int = Rules.level_of(s[kind + "_xp"])[0]
	s[kind + "_xp"] += n
	var after: int = Rules.level_of(s[kind + "_xp"])[0]
	if after > before: progressed.emit(kind, after)


func level(kind := "hero") -> int:
	return Rules.level_of(s[kind + "_xp"])[0]


func wear() -> float:
	return float(s.wear.get(s.suit, 0.0))


func set_wear(v: float) -> void:
	s.wear[s.suit] = clampf(v, 0, 1)


## A suit the way you have dyed it.
func suit_of(id: String) -> Dictionary: return Rules.dyed(id, s.look)


func body_id(heroic: bool) -> String:
	return ("h" if heroic else "c") + s.body


func has_save() -> bool:
	return FileAccess.file_exists(SAVE)


var _pen := -1

func save() -> void:
	if quiet: return
	if playing and places and hero: places.remember()
	saved(); var t := JSON.stringify(s)
	if OS.has_feature("web"): _write(t)
	else: _pen = WorkerThreadPool.add_task(_write.bind(t), false, "saving")


## Beside the game, since a phone's storage can take its time; and into a second file first, so a flat battery cannot spoil the old one.
func _write(t: String) -> void:
	var f := FileAccess.open(SAVE + ".new", FileAccess.WRITE); if f == null: return
	if not f.store_string(t): return
	f.close(); DirAccess.rename_absolute(SAVE + ".new", SAVE)


## Waits until it is all on the disk.
func saved() -> void: if _pen >= 0: WorkerThreadPool.wait_for_task_completion(_pen); _pen = -1
func _exit_tree() -> void: saved()


func load_save() -> bool:
	saved()
	if not has_save(): return false
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if not d is Dictionary: return false
	apply(d)
	return true


## Takes a loaded dictionary, filling anything missing and fixing number types JSON loses.
func apply(d: Dictionary) -> void:
	var f := fresh()
	for k: String in f:
		if not d.has(k): continue
		if f[k] is int: f[k] = int(d[k])
		elif typeof(f[k]) == typeof(d[k]): f[k] = d[k]
	if not Rules.suits().suits.has(f.suit): f.suit = "keystone"
	if not Rules.bal().homes.has(f.home): f.home = "studio"
	if not Rules.bal().paths.has(f.path): f.path = "star"
	f.pages = f.pages.map(func(v: Variant) -> int: return int(v)); f.medals = f.medals.map(func(v: Variant) -> int: return int(v))
	f.look.skin = int(f.look.get("skin", 1)); f.look.hairc = int(f.look.get("hairc", 0))
	var have := Rules.powers_at_start()
	for id: String in have: have[id] = clampi(int(f.powers.get(id, have[id])), have[id], Rules.bal().powers[id].cost.size())
	f.powers = have
	s = f


func tier(id: String) -> int:
	return s.powers[id]


func stat(id: String, k: String) -> float:
	return Rules.power(id, k, s.powers[id])


## Buys the next tier. Returns false if you cannot afford it or it is maxed out.
func upgrade(id: String) -> bool:
	var c := Rules.power_price(id, s.powers[id], s.path)
	if c < 0 or not Rules.can_buy(s.money, c): return false
	pay(-c, Rules.bal().powers[id].name + (" learned" if s.powers[id] == 0 else " upgraded"))
	s.powers[id] += 1
	save()
	return true


func bump(k: String) -> int:
	s.log[k] = int(s.log.get(k, 0)) + 1
	return s.log[k]


# ------------------------------------------------------------------ input map
## Keys are stored by where they sit on the keyboard, so WASD is the same shape on every layout. Mouse buttons are negative numbers.
const KEYS := {
	"fwd": [KEY_W], "back": [KEY_S], "left": [KEY_A], "right": [KEY_D], "jump": [KEY_SPACE], "sink": [KEY_C, KEY_CTRL], "fast": [KEY_SHIFT], "cruise": [KEY_Z],
	"look_left": [KEY_LEFT], "look_right": [KEY_RIGHT], "look_up": [KEY_UP], "look_down": [KEY_DOWN],
	"light": [-MOUSE_BUTTON_LEFT, KEY_J], "heavy": [-MOUSE_BUTTON_RIGHT, KEY_K], "cast": [-MOUSE_BUTTON_MIDDLE, KEY_L], "dodge": [KEY_Q], "block": [KEY_R], "grab": [KEY_F], "use": [KEY_E],
	"wave": [KEY_1], "slam": [KEY_2], "heat": [KEY_3], "frost": [KEY_4], "sight": [KEY_5, KEY_V], "whirl": [KEY_6], "flare": [KEY_7], "next_power": [-MOUSE_BUTTON_WHEEL_DOWN], "prev_power": [-MOUSE_BUTTON_WHEEL_UP],
	"suit": [KEY_T], "mask": [KEY_H], "fly": [KEY_X], "phone": [KEY_TAB, KEY_P], "map": [KEY_M], "track": [KEY_G], "keys": [KEY_F1], "menu": [KEY_ESCAPE],
}
const WALK_KEYS := {"fwd": KEY_UP, "back": KEY_DOWN, "left": KEY_LEFT, "right": KEY_RIGHT}
const PADS := {"jump": JOY_BUTTON_A, "grab": JOY_BUTTON_B, "use": JOY_BUTTON_B, "light": JOY_BUTTON_X, "heavy": JOY_BUTTON_Y, "dodge": JOY_BUTTON_LEFT_SHOULDER, "cast": JOY_BUTTON_RIGHT_SHOULDER, "fly": JOY_BUTTON_LEFT_STICK, "sight": JOY_BUTTON_RIGHT_STICK,
	"suit": JOY_BUTTON_DPAD_UP, "mask": JOY_BUTTON_DPAD_DOWN, "prev_power": JOY_BUTTON_DPAD_LEFT, "next_power": JOY_BUTTON_DPAD_RIGHT, "phone": JOY_BUTTON_BACK, "menu": JOY_BUTTON_START}
const AXES := {"left": [JOY_AXIS_LEFT_X, -1.0], "right": [JOY_AXIS_LEFT_X, 1.0], "fwd": [JOY_AXIS_LEFT_Y, -1.0], "back": [JOY_AXIS_LEFT_Y, 1.0], "block": [JOY_AXIS_TRIGGER_LEFT, 1.0], "sink": [JOY_AXIS_TRIGGER_LEFT, 1.0], "fast": [JOY_AXIS_TRIGGER_RIGHT, 1.0]}
const PAD_TEXT := {"jump": "A", "grab": "B", "use": "B", "light": "X", "heavy": "Y", "dodge": "LB", "cast": "RB", "wave": "RB", "slam": "RB", "heat": "RB", "frost": "RB", "whirl": "RB", "flare": "RB", "sight": "R3", "fly": "L3", "suit": "D-pad up", "mask": "D-pad down", "phone": "View", "map": "View", "menu": "Menu", "block": "LT", "sink": "LT", "fast": "RT", "track": "View", "move": "Left stick", "look": "Right stick"}
const TOUCH_TEXT := {"jump": "UP", "grab": "GRAB", "use": "USE", "light": "HIT", "heavy": "HEAVY", "dodge": "BOOST", "cast": "POWER", "wave": "POWER", "slam": "POWER", "heat": "POWER", "frost": "POWER", "whirl": "POWER", "flare": "POWER", "suit": "SUIT", "mask": "MASK", "phone": "PHONE", "map": "MAP", "menu": "MENU", "block": "GUARD", "sink": "DOWN", "fast": "FAST", "fly": "FLY", "sight": "X-RAY", "track": "PHONE", "move": "Left thumb", "look": "Right thumb"}

var pad := false            # the last thing touched was a controller


func _actions() -> void:
	for a: String in KEYS: _act(a)
	bind_keys()
	for a in ["ui_focus_next", "ui_focus_prev"]: InputMap.action_erase_events(a)      # Tab is the phone; arrows and WASD move around a page
	for a: String in PADS:
		var j := InputEventJoypadButton.new(); j.button_index = PADS[a]; j.device = -1; InputMap.action_add_event(a, j)
	for a: String in AXES:
		var j := InputEventJoypadMotion.new(); j.axis = AXES[a][0]; j.axis_value = AXES[a][1]; j.device = -1; InputMap.action_add_event(a, j)


	# Godot leaves A and B out of its menu actions, so a controller could move around a menu but not press anything.
	for q: Array in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B]]:
		var j := InputEventJoypadButton.new(); j.button_index = q[1]; j.device = -1; InputMap.action_add_event(q[0], j)


## The keys an action has now: yours if you changed them, otherwise the usual ones.
func bound(a: String) -> Array:
	var mine: Dictionary = opts.get("binds", {})
	if mine.has(a) and mine[a] is Array: return (mine[a] as Array).map(func(v: Variant) -> int: return int(v))
	var k: Array = KEYS.get(a, []).duplicate()
	# Ctrl with W closes a browser tab, and Ctrl with an arrow or a click means something else on a Mac
	if a == "sink" and (OS.has_feature("web") or OS.has_feature("macos") or OS.has_feature("web_macos")): k.erase(KEY_CTRL)
	return k


## Hands every action its keys and mouse buttons, leaving controller buttons alone.
func bind_keys() -> void:
	_names.clear()
	for a: String in KEYS:
		for e in InputMap.action_get_events(a): if e is InputEventKey or e is InputEventMouseButton: InputMap.action_erase_event(a, e)
		for c: int in bound(a):
			if c > 0: var e := InputEventKey.new(); e.physical_keycode = c as Key; InputMap.action_add_event(a, e)
			elif c < 0: var m := InputEventMouseButton.new(); m.button_index = -c as MouseButton; InputMap.action_add_event(a, m)


## Gives an action a key. Whoever had that key gets the old one in return, so nothing is left without one by accident.
## Returns the action it was taken from, or "".
func rebind(a: String, slot: int, code: int) -> String:
	var k := bound(a); var old: int = k[slot] if slot < k.size() else 0; var from := ""
	if code in k:
		if slot < k.size() and k[slot] != code: k[k.find(code)] = old; k[slot] = code
	else:
		for b: String in KEYS:
			var q := bound(b)
			if b == a or not code in q: continue
			from = b
			if old != 0: q[q.find(code)] = old
			else: q.erase(code)
			_keep(b, q)
		if slot < k.size(): k[slot] = code
		else: k.append(code)
	_keep(a, k); bind_keys(); save_opts(); return from


func unbind(a: String, slot: int) -> void:
	var k := bound(a)
	if slot < k.size() and k.size() > 1: k.remove_at(slot); _keep(a, k); bind_keys(); save_opts()


func _keep(a: String, k: Array) -> void:
	if not opts.get("binds") is Dictionary: opts["binds"] = {}
	opts.binds[a] = k


func usual_keys() -> void: opts.erase("binds"); bind_keys(); save_opts()


## Arrow keys either turn the camera or walk.
func arrows_walk() -> bool: return KEY_UP in bound("fwd")
func set_arrows(walk: bool) -> void:
	for a: String in WALK_KEYS:
		var look: String = {"fwd": "look_up", "back": "look_down"}.get(a, "look_" + a); var k := bound(a); var l := bound(look); var c: int = WALK_KEYS[a]
		k.erase(c); l.erase(c)
		if walk: k.append(c)
		else: l.append(c)
		_keep(a, k); _keep(look, l)
	bind_keys(); save_opts()


var _names := {}           # action -> what its key says
var _caps := {}            # key position -> the letter printed there, learned as you type

## What is written on a key or mouse button.
func code_name(c: int) -> String:
	if c == 0: return "None"
	if c < 0: return {-1: "Left click", -2: "Right click", -3: "Middle click", -4: "Wheel up", -5: "Wheel down", -8: "Side button 1", -9: "Side button 2"}.get(c, "Mouse %d" % -c)
	if _caps.has(c): return _caps[c]
	if c in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]: return {KEY_UP: "Up arrow", KEY_DOWN: "Down arrow", KEY_LEFT: "Left arrow", KEY_RIGHT: "Right arrow"}[c]
	if c == KEY_ESCAPE: return "Esc"
	var k := c
	if c < 128 and c != KEY_SPACE and DisplayServer.get_name() in ["Windows", "macOS", "X11", "Wayland"]: k = DisplayServer.keyboard_get_keycode_from_physical(c as Key)
	return OS.get_keycode_string(k as Key)


func key_text(a: String) -> String:
	if _names.has(a): return _names[a]
	var t := ""
	match a:
		"move":
			var p: Array = ["fwd", "left", "back", "right"].map(func(q: String) -> String: return code_name(bound(q)[0] if not bound(q).is_empty() else 0))
			t = "Arrow keys" if p[0] == "Up arrow" else "".join(p) if p.all(func(q: String) -> bool: return q.length() == 1) else ", ".join(p)
		"look": t = "Mouse"
		_: var k := bound(a); t = code_name(k[0] if not k.is_empty() else 0)
	_names[a] = t; return t


func _act(a: String) -> void:
	if not InputMap.has_action(a): InputMap.add_action(a, .25)


func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > .4): pad = true
	elif e is InputEventScreenTouch: touch = true; pad = false
	elif e.device == InputEvent.DEVICE_ID_EMULATION: pass      # a tap also arrives as a pretend mouse
	elif e is InputEventKey or e is InputEventMouseButton or (e is InputEventMouseMotion and e.relative.length() > 3.0):
		pad = false; touch = touch and OS.has_feature("mobile")
	if e is InputEventKey and e.pressed and e.physical_keycode >= KEY_A and e.physical_keycode <= KEY_Z and e.keycode >= KEY_A and e.keycode <= KEY_Z:
		var was: String = code_name(e.physical_keycode); _caps[int(e.physical_keycode)] = OS.get_keycode_string(e.keycode)
		if was != _caps[int(e.physical_keycode)]: _names.clear()


## Hides the pointer and lets it steer the camera, on machines that have one.
func grab_mouse() -> void:
	if not touch and not OS.has_feature("mobile"): Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## What to call a control in prompts, for whatever the player is holding.
func key(a: String) -> String:
	return PAD_TEXT.get(a, a) if pad else TOUCH_TEXT.get(a, a) if touch else key_text(a)


## Short buzz on a controller or phone.
func rumble(weak: float, strong: float, secs: float) -> void:
	if not opts.get("rumble", true): return
	if pad: Input.start_joy_vibration(0, weak, strong, secs)
	elif touch and strong > .4: Input.vibrate_handheld(int(secs * 160.0))


## A beat of frozen time on a hard hit. Never in shared cities, where it would desync.
func hitstop(secs: float) -> void:
	if Net.online() or quiet: return
	Engine.time_scale = .04
	await get_tree().create_timer(secs, true, false, true).timeout
	Engine.time_scale = _slow


var _slow := 1.0
var _slow_n := 0
## Everything slows for a moment (in real seconds), then eases back.
func slowmo(k: float, secs: float) -> void:
	if Net.online() or quiet or not opts.get("slowmo", true): return
	_slow_n += 1; var me := _slow_n; _slow = k; Engine.time_scale = k
	await get_tree().create_timer(secs, true, false, true).timeout
	for i in 6:
		if me != _slow_n: return
		_slow = lerpf(k, 1.0, (i + 1) / 6.0); Engine.time_scale = _slow; await get_tree().create_timer(.03, true, false, true).timeout


## The chosen difficulty, as one number: "take", "foe", "clock" or "pay".
func hard(k: String) -> float: return Rules.hard(opts.get("hard", "normal"), k)


func crowd_look(p: Vector3) -> void:
	if crowd: crowd.wow(p, 60.0)


## Headlines and gossip about what you just did. Feeds the phone and the newsroom.
func story(kind: String, n: int, grade: float, where: String) -> void:
	s.fronts.push_front({"kind": kind, "n": n, "grade": grade, "where": where, "day": s.day, "suit": Rules.suits().suits[s.suit].name})
	s.fronts = s.fronts.slice(0, 12)
	bump(kind)
	for t: String in Chatter.about(kind, n, grade, where): post(t)


func post(t: String) -> void:
	s.msgs.push_front({"who": Chatter.handle(), "text": t, "day": s.day, "hour": s.hour, "new": true}); s.msgs = s.msgs.slice(0, 30)


signal knocked
## Frees a node after a while. The timer belongs to the node, so it is fine if it goes sooner.
func expire(n: Node, secs: float) -> void:
	var t := Timer.new(); t.one_shot = true; t.wait_time = secs; t.autostart = true; t.timeout.connect(n.queue_free); n.add_child(t)


func knocked_out() -> void:
	bump("kos"); knocked.emit()

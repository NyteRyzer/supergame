class_name Hud
extends CanvasLayer
## Everything printed over the game: captions, bars, the map, the scanner, prompts and result covers.

var modal := false            # a screen is open and owns the controls
var board: Board
var pins: Marks
var _beat := 0.0
var mini: MiniMap
var root: Control
var safe: Control            # the part of the screen clear of camera holes and rounded corners
var screens: Array[Control] = []
var toasts: Array = []        # [text, tone, age]
var pays: Array = []          # [amount, why, age]
var radio := {}               # the current scanner call
var cover := {}               # result card
var prizes: Array = []        # medals and challenges waiting to be shown: [title, words, medal, age]
var banner := ""              # district or chapter caption
var banner_t := 9.0
var slash: Array = []         # a name slammed across the screen: [name, words, seconds up]
var prompt := ""              # what the use button does here
var goal := {}                # objective {text, pos}
var hint := ""
var hint_t := 0.0
var _area := ""
var spot := ""                # the name of the part of town you just came into, by the little map
var spot_t := 9.0
var fade: ColorRect
var touch: TouchPad
var cool := 0.0              # a moment after a page closes, so its last press is not a jump
var hidden := false


func _ready() -> void:
	layer = 5; process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new(); root.set_anchors_preset(Control.PRESET_FULL_RECT); root.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.theme = Ink.theme(); add_child(root)
	pins = Marks.new(); pins.hud = self; pins.set_anchors_preset(Control.PRESET_FULL_RECT); pins.mouse_filter = Control.MOUSE_FILTER_IGNORE; board = Board.new(); board.hud = self; board.set_anchors_preset(Control.PRESET_FULL_RECT); board.mouse_filter = Control.MOUSE_FILTER_IGNORE; safe = Control.new(); safe.set_anchors_preset(Control.PRESET_FULL_RECT); safe.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(safe); safe.add_child(pins); safe.add_child(board)
	mini = MiniMap.new(); mini.hud = self; mini.mouse_filter = Control.MOUSE_FILTER_IGNORE; safe.add_child(mini)
	fade = ColorRect.new(); fade.color = Ink.LINE; fade.color.a = 0; fade.set_anchors_preset(Control.PRESET_FULL_RECT); fade.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(fade)
	Game.hud = self
	touch = TouchPad.new(); safe.add_child(touch); safe.move_child(touch, 1)
	get_viewport().size_changed.connect(fit); fit()
	if Game.director: wire()


## Keeps captions and buttons off a phone's camera hole. area is the clear part of the screen, in pixels.
func fit(area := Rect2()) -> void:
	var win := Vector2(get_window().size)
	if area.size == Vector2.ZERO:
		if not OS.has_feature("mobile"): return
		area = Rect2(DisplayServer.get_display_safe_area())
	if win.x < 1.0 or area.size.x < win.x * .5 or area.size.y < win.y * .5: return
	var k := get_viewport().get_visible_rect().size / win
	safe.offset_left = maxf(area.position.x, 0) * k.x; safe.offset_top = maxf(area.position.y, 0) * k.y
	safe.offset_right = -maxf(win.x - area.end.x, 0) * k.x; safe.offset_bottom = -maxf(win.y - area.end.y, 0) * k.y


## Slides the page up while a phone's keyboard would cover the box being typed in.
func _keyboard() -> void:
	if not DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD): return
	var up := DisplayServer.virtual_keyboard_get_height() * get_viewport().get_visible_rect().size.y / maxf(DisplayServer.window_get_size().y, 1.0); var f := get_viewport().gui_get_focus_owner(); var y := 0.0
	if up > 1.0 and f is LineEdit: y = minf(root.size.y - up - 16.0 - (f.get_global_rect().end.y - root.position.y), 0.0)
	root.position.y = y


## Listens to the game once the world exists.
func wire() -> void:
	Game.toast.connect(func(t: String, tone: String) -> void: toasts.push_front([t, tone, 0.0]); toasts = toasts.slice(0, 4))
	Game.money_changed.connect(func(n: int, why: String) -> void: pays.push_front([n, why, 0.0]); pays = pays.slice(0, 4); Sfx.play("cash" if n > 0 else "spend"))
	Game.progressed.connect(func(kind: String, lv: int) -> void: toasts.push_front([("Hero" if kind == "hero" else "Civilian") + " level %d" % lv, "level", 0.0]); Sfx.play("level"))
	Game.director.called.connect(func(i: Incident) -> void:
		if not Game.opts.get("scanner", true) and Game.s.path != "hero": return
		Game.rumble(.6, .5, .3)
		radio = {"t": 0.0, "i": i, "title": i.title(), "where": Plan.corner(i.pos)})
	Game.director.settled.connect(func(i: Incident, ok: bool, r: Dictionary) -> void:
		radio = {}
		pays = pays.filter(func(a: Array) -> bool: return not (ok and a[0] == r.cash and a[2] < .1))      # the result card says it
		if r.there: cover = r.merged({"t": 0.0, "ok": ok, "title": i.title(), "saved": i.saved, "total": i.total, "kind": i.kind, "crooks": i is Crooks or (i is Chase and i.kind == "getaway")}))


## Long enough to read it.
static func stay(t: String) -> float: return 5.5 + maxf(t.length() - 60.0, 0.0) * .06


# ------------------------------------------------------------------ screens
func open(c: Control) -> void:
	if not screens.is_empty(): screens.back().focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED      # a controller stays on the top screen
	c.theme = Ink.theme(); root.add_child(c); root.move_child(fade, -1); screens.append(c); modal = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	focus_first(c)


func focus_first(c: Control, always := false) -> void:
	await get_tree().process_frame
	if not is_instance_valid(c) or not (Game.pad or always): return
	for b: Control in c.find_children("*", "Control", true, false):
		if b.focus_mode == Control.FOCUS_ALL and b.is_visible_in_tree() and not (b is Button and b.disabled): b.grab_focus(); return


func close(c: Control) -> void:
	screens.erase(c)
	if is_instance_valid(c): c.queue_free()
	modal = not screens.is_empty(); cool = .16
	if modal: screens.back().focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED; focus_first(screens.back())
	if not modal and Game.playing: Game.grab_mouse()


## A medal or a finished challenge. They queue, so each gets its moment.
func award(title: String, words: String, medal := false) -> void: prizes.append([title, words, medal, 0.0]); Sfx.play("level")


func fade_through(mid: Callable, words := "") -> void:
	var tw := create_tween(); tw.tween_property(fade, "color:a", 1.0, .28); await tw.finished
	if words != "": banner = words; banner_t = 0.0
	await mid.call()
	await get_tree().process_frame
	tw = create_tween(); tw.tween_property(fade, "color:a", 0.0, .4)


# ------------------------------------------------------------------ frame
func _process(dt: float) -> void:
	_keyboard(); _edges(dt)
	for a: Array in toasts: if cover.is_empty() or a[2] > .3: a[2] += dt      # the news waits for the result
	toasts = toasts.filter(func(a: Array) -> bool: return a[2] < stay(a[0]))
	for a: Array in pays: a[2] += dt
	pays = pays.filter(func(a: Array) -> bool: return a[2] < 3.6)
	cool -= dt; banner_t += dt; spot_t += dt
	if cover.is_empty() and banner_t > 2.2: hint_t -= dt      # one big thing at a time
	if not slash.is_empty(): slash[2] += dt; if slash[2] > 2.3: slash = []
	if not prizes.is_empty() and (prizes[0][3] > 0.0 or (hint_t <= 0.0 and banner_t > 3.4 and cover.is_empty())): prizes[0][3] += dt; if prizes[0][3] > 4.2: prizes.pop_front()
	if not radio.is_empty():
		radio.t += dt
		if radio.t > 9.0: radio = {}
	if not cover.is_empty():
		cover.t += dt
		if cover.t > 5.5: cover = {}
	var h := Game.hero
	if h == null: return
	if not h.indoors and Game.playing:
		var a := Plan.area(h.global_position)
		if a != _area and h.global_position.y < 260.0: _area = a; spot = a; spot_t = 0.0
	if Input.is_action_just_pressed("track") and Game.director.now: Game.director.tracking = not Game.director.tracking; Sfx.play("tick")
	var show := Game.playing and screens.is_empty() and not hidden
	board.visible = show; mini.visible = show and not h.indoors and slash.is_empty()
	pins.visible = show and slash.is_empty(); pins.queue_redraw(); mini.queue_redraw(); _beat += dt      # what follows the world moves with it; the rest is printed thirty times a second
	if _beat >= .031 or not slash.is_empty(): _beat = fmod(_beat, .031); board.queue_redraw()


func _unhandled_input(e: InputEvent) -> void:
	if modal: _page_keys(e); return
	if not Game.playing: return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: Game.hero.eye.mouse(e.screen_relative)
	elif e is InputEventMouseMotion and _loose > 1 and not Game.touch: Game.hero.eye.mouse(e.relative)
	elif e is InputEventMouseButton and e.pressed and e.button_index <= MOUSE_BUTTON_MIDDLE and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and e.device != InputEvent.DEVICE_ID_EMULATION: _take_mouse()


## The click that takes the mouse back is not a punch. Some browsers never hand the mouse over: after two tries clicks count
## as punches again, moving the pointer turns the view, and holding it at the edge of the picture keeps turning.
var _loose := 0
func _take_mouse() -> void:
	Game.grab_mouse()
	if _loose < 2: cool = .16
	if DisplayServer.get_name() == "headless": return
	await get_tree().create_timer(.7).timeout
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: _loose = 0
	elif not modal: _loose += 1


func _edges(dt: float) -> void:
	if _loose < 2 or modal or not Game.playing or Game.pad or Game.touch or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: return
	var v := get_viewport().get_visible_rect().size; var p := get_viewport().get_mouse_position() / v * 2.0 - Vector2.ONE; var k := Vector2(signf(p.x) * smoothstep(.72, 1.0, absf(p.x)), signf(p.y) * smoothstep(.8, 1.0, absf(p.y)))
	if maxf(absf(p.x), absf(p.y)) <= 1.0 and k.length() > .01: Game.hero.eye.look(k.x * 900.0 * dt, k.y * 420.0 * dt)


## Every page works without a mouse: the walking keys or the arrows move, the use key or Enter chooses.
func _page_keys(e: InputEvent) -> void:
	if not e is InputEventKey or not e.pressed: return
	var at := get_viewport().gui_get_focus_owner(); var top: Control = screens.back(); var here := at != null and top.is_ancestor_of(at)
	for q: Array in [["fwd", "ui_up"], ["back", "ui_down"], ["left", "ui_left"], ["right", "ui_right"]]:
		if not (e.is_action(q[0]) or e.is_action(q[1])): continue
		get_viewport().set_input_as_handled()
		if here: _send_ui(q[1])
		else: focus_first(top, true)
		return
	if e.echo or not (e.is_action("use") or e.is_action("ui_accept")): return
	get_viewport().set_input_as_handled()
	if here: _send_ui("ui_accept")
	elif top is Screen.Ask and (top as Screen.Ask).options.size() == 1: (top as Screen).close(0)
	else: focus_first(top, true)


func _send_ui(a: String) -> void:
	for on: bool in [true, false]: var ev := InputEventAction.new(); ev.action = a; ev.pressed = on; Input.parse_input_event(ev)


class Board extends Control:
	var hud: Hud
	var _t := 0.0

	func _process(dt: float) -> void: _t += dt

	func _draw() -> void:
		var h := Game.hero; if h == null or Game.world == null: return
		var w := size.x; var hh := size.y; var S := Game.s
		if not hud.slash.is_empty(): Film.Page.card(self, hud.slash[0], hud.slash[1], hud.slash[2], Rect2(0, 0, w, hh - 30)); return      # nothing else while a name is up
		# time and place, like a narration caption
		var line := "%s, %s" % [Rules.weekday(S.day), Rules.clock_text(S.hour)]
		var cw := Ink.width(line, 24, true) + 34
		Ink.panel(self, Rect2(22, 20, cw, 38), Ink.SUN, 5)
		Ink.text(self, Vector2(38, 48), line, 24, Ink.LINE, true)
		var sub: String = hud.goal.get("text", "")
		if sub != "":
			var lines := _wrap(sub, 17, 300); Ink.panel(self, Rect2(22, 66, 324, 16 + lines.size() * 21), Ink.PAPER, 0, 3, 4)
			for i in lines.size(): Ink.text(self, Vector2(34, 88 + i * 21), lines[i], 17)
		# money
		var m := Ink.money(S.money); var mw := Ink.width(m, 34, true)
		Ink.text(self, Vector2(w - 26 - mw, 52), m, 34, Color("fff3c0") if S.money >= 0 else Color("ff9a8a"), true, 12, Ink.LINE)
		var y := 84.0
		for a: Array in hud.pays:
			var k: float = clampf(a[2] * 6.0, 0, 1); var al := clampf((3.6 - a[2]) * 2.0, 0, 1)
			var s: String = ("+" if a[0] > 0 else "") + Ink.money(a[0]) + "  " + a[1]
			Ink.text(self, Vector2(w - 26 + (1 - k) * 60, y), s, 19, Color("e9ffd8" if a[0] > 0 else "ffd8ce", al), false, 8, Color(Ink.LINE, al), HORIZONTAL_ALIGNMENT_RIGHT); y += 25
		_hero_bars(h, w, hh)
		_powers(h, w, hh)
		_prompts(h, w, hh)
		_incident(w)
		_radio(w, hh)
		_toasts(w, hh)
		if not hud.cover.is_empty(): _cover(w, hh)
		if hud.banner_t < 3.4 and hud.banner != "":
			var k := clampf(hud.banner_t * 5.0, 0, 1) * clampf((3.4 - hud.banner_t) * 4.0, 0, 1)
			Ink.text(self, Vector2(w * .5, hh * .27), hud.banner.to_upper(), int(46 * (.7 + .3 * k)), Color("fffaf0", k), true, 16, Color(Ink.LINE, k), HORIZONTAL_ALIGNMENT_CENTER)
		_style(w, hh); _prize(w); _where(hh)
		if h.suited and not h.busy() and (h.beam != "" or h.held or h.mode == Hero.FLY):
			var c := size * .5; draw_arc(c, 9, 0, TAU, 20, Ink.LINE, 5, true); draw_arc(c, 9, 0, TAU, 20, Color("fffaf0"), 2, true)

	## The run of hits: how many, what it is called, how long before it goes cold.
	func _style(w: float, hh: float) -> void:
		var st := Game.style; if st == null or (st.n < 3 and st.over <= 0.0) or not hud.cover.is_empty(): return
		var p := Vector2(w - (150 if not Game.touch else 190), hh * (.44 if Game.touch else .40)); var pop := clampf((st.t - Style.HOLD + .35) / .35, 0, 1); var r := Style.rank_of(st.n); var k: Color = Color(Style.RANKS[r][2]) if r >= 0 else Ink.PAPER
		if st.over > 0.0:
			var c := (600.0 + w - 470.0) * .5 if not Game.touch else w * .5; var q := Rect2(c - 98, hh - 34, 196, 12); Ink.bar(self, q, st.over / 8.0, Ink.ORANGE if fmod(_t, .24) < .12 else Ink.SUN); Ink.text(self, Vector2(c, hh - 41), "OVERDRIVE", 24, Ink.SUN, true, 10, Ink.LINE, HORIZONTAL_ALIGNMENT_CENTER)
		if st.n < 3: return
		Ink.burst(self, p, 44.0 + pop * 16.0 + maxi(r, 0) * 3.0, k, 11 + maxi(r, 0) * 2, _t * .3); Ink.text(self, p + Vector2(0, 14), "%d" % st.n, 44 + int(pop * 10), Ink.RED, true, 0, Ink.PAPER, HORIZONTAL_ALIGNMENT_CENTER)
		if r >= 0: Ink.text(self, p + Vector2(0, 78 + r * 3), Style.RANKS[r][1] + "!", 28 + r * 3, k, true, 12, Ink.LINE, HORIZONTAL_ALIGNMENT_CENTER)
		Ink.bar(self, Rect2(p.x - 50, p.y + 88 + r * 3, 100, 8), st.t / Style.HOLD, k)

	## A street-sign with the name of the neighbourhood, over the little map for a moment.
	func _where(hh: float) -> void:
		if hud.spot_t > 4.0 or hud.spot == "" or Game.hero.indoors: return
		var k := clampf(hud.spot_t * 5.0, 0, 1) * clampf((4.0 - hud.spot_t) * 4.0, 0, 1); var s := hud.spot.to_upper(); var wd := Ink.width(s, 20, true) + 24.0; var y := hh - 240.0 if not Game.touch else 360.0
		var x := 24.0 - (1.0 - k) * (wd + 60.0); Ink.panel(self, Rect2(x, y, wd, 30), Ink.TEAL, 0, 3, 3); Ink.text(self, Vector2(x + 12, y + 22), s, 20, Color("fffaf0"), true)

	func _wrap(s: String, sz: int, wd: float) -> Array:
		var out := []; var cur := ""
		for word in s.split(" "):
			if Ink.width(cur + " " + word, sz) > wd and cur != "": out.append(cur); cur = word
			else: cur = word if cur == "" else cur + " " + word
		out.append(cur); return out

	func _hero_bars(h: Hero, w: float, hh: float) -> void:
		if not (h.suited or h.hp < h.max_hp() - 1.0 or h.mode == Hero.FLY or h.held): return
		var x := 230.0 if not Game.touch else 330.0; var y := hh - 74
		Ink.text(self, Vector2(x, y - 6), (Game.s.hero_name if h.suited else Game.s.name).to_upper(), 24, Color("fffaf0"), true, 10, Ink.LINE)
		Ink.bar(self, Rect2(x, y + 4, 250, 17), h.hp / h.max_hp(), Ink.RED if h.hp > h.max_hp() * .3 or fmod(_t, .4) < .2 else Color("ffb0a0"))
		Ink.bar(self, Rect2(x, y + 30, 190, 11), h.charge / 100.0, Ink.SUN)
		Ink.text(self, Vector2(x + 200, y + 42), "LOAD", 16, Color("fffaf0"), true, 7, Ink.LINE)
		if h.suited:
			var wr := Game.wear()
			Ink.text(self, Vector2(x + 262, y + 21), "Suit %d%%" % int((1.0 - wr) * 100.0), 16, Color("ffd8ce") if wr > .6 else Color("fffaf0"), false, 7, Ink.LINE)
		if not h.masked and (h.mode == Hero.FLY or h.held or h.suited):
			Ink.text(self, Vector2(x + 262, y + 41), "No mask: $20 if seen", 15, Color("ffb0a0"), false, 7, Ink.LINE)

	func _powers(h: Hero, w: float, hh: float) -> void:
		if not h.suited and h.mode != Hero.FLY: return
		if Game.touch and not Game.pad: return
		var ids := ["wave", "slam", "heat", "frost", "sight", "whirl", "flare"]; var x := w - 26.0 - ids.size() * 62.0; var y := hh - 80.0
		var art := {"wave": "8fdbe0", "slam": "e0a03a", "heat": "f2703a", "frost": "cfeef6", "sight": "3a6fb0", "whirl": "b6e0d0", "flare": "ffd23f"}
		for i in ids.size():
			var id: String = ids[i]; var own := Game.tier(id) > 0; var r := Rect2(x + i * 62, y, 52, 52); var on := h.pick == id and own
			Ink.panel(self, r.grow(3) if on else r, Color(art[id]) if own else Color("7a7086"), 0, 5 if on else 3, 4)
			_glyph(id, r.get_center(), own)
			var cd: float = h._cd.get(id, 0.0)
			if cd > 0.0: draw_rect(Rect2(r.position, Vector2(52, 52 * clampf(cd / 1.4, 0, 1))), Color(Ink.LINE, .55))
			if not Game.pad: Ink.text(self, r.position + Vector2(4, 16), Game.key(id).left(7), 15, Color("fffaf0"), true, 7, Ink.LINE)
		Ink.text(self, Vector2(x + ids.size() * 62 - 10, y - 10), Rules.bal().powers[h.pick].name if Game.tier(h.pick) else "", 18, Color("fffaf0"), true, 8, Ink.LINE, HORIZONTAL_ALIGNMENT_RIGHT)

	func _glyph(id: String, c: Vector2, own: bool) -> void:
		var k := Ink.LINE if own else Color("4a4058")
		match id:
			"wave": for i in 3: draw_arc(c + Vector2(-14, 0), 9.0 + i * 8.0, -.8, .8, 12, k, 4, true)
			"slam": draw_colored_polygon(PackedVector2Array([c + Vector2(-7, -18), c + Vector2(7, -18), c + Vector2(7, 0), c + Vector2(15, 0), c + Vector2(0, 14), c + Vector2(-15, 0), c + Vector2(-7, 0)]), k); draw_line(c + Vector2(-18, 18), c + Vector2(18, 18), k, 4)
			"heat": for s: float in [-6.0, 6.0]: draw_line(c + Vector2(-18, s), c + Vector2(18, s * 1.6), k, 5); draw_circle(c + Vector2(-16, s), 5, k)
			"frost": for i in 3: var a := i * PI / 3; draw_line(c - Vector2(cos(a), sin(a)) * 18, c + Vector2(cos(a), sin(a)) * 18, k, 4)
			"whirl":
				for i in 5: draw_set_transform(c + Vector2([0.0, 2.0, -1.0, 2.0, -1.0][i], -15 + i * 7.6), -.10, Vector2(1, .34)); draw_arc(Vector2.ZERO, 19.0 - i * 3.9, -.5, TAU - 1.3, 20, k, 5.5)
				draw_set_transform(Vector2.ZERO)
			"flare":
				draw_circle(c, 8, k)
				for i in 8: var a := i * TAU / 8; draw_line(c + Vector2.from_angle(a) * 12, c + Vector2.from_angle(a) * (20 if i % 2 == 0 else 17), k, 4)
			"sight": draw_arc(c + Vector2(0, 8), 20, PI + .5, TAU - .5, 14, Color("fffaf0") if own else k, 4, true); draw_arc(c - Vector2(0, 8), 20, .5, PI - .5, 14, Color("fffaf0") if own else k, 4, true); draw_circle(c, 6, Color("fffaf0") if own else k)

	func _prompts(h: Hero, w: float, hh: float) -> void:
		if h.busy(): return
		var list := []
		if hud.prompt != "": list.append([Game.key("use"), hud.prompt])
		if not h._near.is_empty() and not (hud.prompt != "" and Game.pad) and (h.suited or h._near.do in ["person", "brace", "release", "down", "drop", "scenery", "car"]): list.append([Game.key("grab"), h._near.label])
		if h.held: list.append([Game.key("light"), "Swing" if h.held.is_long() else "Throw"]); if h.held.is_long(): list.append([Game.key("heavy"), "Throw"])
		if h.gripped: list.append([Game.key("light"), "Throw"])
		if not h.auto.is_empty(): list.append([Game.key("cruise") if not (Game.touch or Game.pad) else "AUTO", "Flying to %s. Steer to take over" % h.auto.name])
		if h.cruise: list.append([Game.key("cruise"), "Cruising. Press to stop"])
		var y := hh - 96.0 - (30.0 if Game.touch else 0.0)
		if hud.hint_t > 0.0 and hud.hint != "" and hud.cover.is_empty() and hud.banner_t > 2.2:
			var lines := _wrap(hud.hint, 20, 640); var bw := 0.0
			for s: String in lines: bw = maxf(bw, Ink.width(s, 20))
			var r := Rect2(maxf(w * .5 - bw * .5 - 18, 356.0), 122.0 if Game.director.now and Game.director.tracking else 84.0, bw + 36, lines.size() * 25 + 18); Ink.panel(self, r, Ink.PAPER, 4, 3, 5)
			for i in lines.size(): Ink.text(self, Vector2(r.get_center().x, r.position.y + 28 + i * 25), lines[i], 20, Ink.LINE, false, 0, Ink.PAPER, HORIZONTAL_ALIGNMENT_CENTER)
		for i in list.size():
			var q: Array = list[list.size() - 1 - i]; var kw := maxf(Ink.width(q[0], 20) + 14, 30.0); var tw := Ink.width(q[1], 21); var x := w * .5 - (kw + 10 + tw) * .5
			Ink.key(self, Vector2(x, y), q[0]); Ink.text(self, Vector2(x + kw + 10, y), q[1], 21, Color("fffaf0"), false, 10, Ink.LINE); y -= 36

	## A ribbon for a medal or a challenge, dropping in from the top.
	func _prize(w: float) -> void:
		if hud.prizes.is_empty(): return
		var a: Array = hud.prizes[0]; var k := clampf(a[3] * 5.0, 0, 1) * clampf((4.2 - a[3]) * 5.0, 0, 1); var pop := k + sin(k * PI) * .12; var busy: bool = Game.director.now != null and Game.director.tracking
		var tw := maxf(Ink.width(a[0], 28, true), Ink.width(a[1], 17)) + 104.0; var x := w * .5 - tw * .5; var y := (140.0 if busy else 20.0) - (1.0 - pop) * 190.0
		Ink.panel(self, Rect2(x + 26, y, tw - 26, 66), Ink.SUN if a[2] else Ink.PAPER, 0, 4, 6); Ink.text(self, Vector2(x + 86, y + 31), a[0], 28, Ink.RED, true); Ink.text(self, Vector2(x + 86, y + 55), a[1], 17)
		var c := Vector2(x + 38, y + 34)
		if a[2]:
			for s: float in [-1.0, 1.0]: draw_colored_polygon(PackedVector2Array([c + Vector2(s * 4, 12), c + Vector2(s * 24, 12), c + Vector2(s * 26, 50), c + Vector2(s * 15, 42), c + Vector2(s * 5, 50)]), Ink.LINE); draw_colored_polygon(PackedVector2Array([c + Vector2(s * 8, 12), c + Vector2(s * 20, 12), c + Vector2(s * 21, 43), c + Vector2(s * 15, 37), c + Vector2(s * 9, 43)]), Ink.RED if s < 0 else Ink.TEAL)
		Ink.burst(self, c, 37, Ink.LINE, 14, _t * .3); Ink.burst(self, c, 31, Color("ffb52e") if a[2] else Color("8fdbe0"), 14, _t * .3)
		if a[2]: draw_circle(c, 17, Color("fff3c0")); Ink.burst(self, c, 13, Ink.RED, 5, -PI * .5)
		else: draw_polyline(PackedVector2Array([c + Vector2(-11, 1), c + Vector2(-3, 10), c + Vector2(13, -10)]), Ink.LINE, 7.0)

	var _said := ""
	var _said_t := 0.0
	func _incident(w: float) -> void:
		var i := Game.director.now if Game.director else null
		if i == null or not Game.director.tracking: return
		var t := i.title().to_upper(); var tw := maxf(Ink.width(t, 26, true) + 40, 250); var x := w * .5 - tw * .5
		Ink.panel(self, Rect2(x, 16, tw, 36), Ink.RED, 6); Ink.text(self, Vector2(w * .5, 44), t, 26, Color("fffaf0"), true, 0, Ink.LINE, HORIZONTAL_ALIGNMENT_CENTER)
		Ink.bar(self, Rect2(x + 4, 62, tw - 8, 9), i.time / i.limit, Ink.SUN if i.time > 20.0 or fmod(_t, .5) < .25 else Color("ffffff"))
		var st := i.status(); if st == "": st = Plan.corner(i.pos)
		# what to do comes first, and then how it is going
		var say: String = i.note if i.arrived else ""
		if say != _said: _said = say; _said_t = _t
		if say != "" and _t - _said_t < 6.0: Ink.text(self, Vector2(w * .5, 98), say, 21, Color("fff3c0"), false, 10, Ink.LINE, HORIZONTAL_ALIGNMENT_CENTER)
		else: Ink.text(self, Vector2(w * .5, 98), st, 21, Color("fffaf0"), true, 10, Ink.LINE, HORIZONTAL_ALIGNMENT_CENTER)

	## World markers, pinned to the screen edge when out of view.
	func _marks(h: Hero) -> void:
		var cam := get_viewport().get_camera_3d(); if cam == null: return
		var list := []
		var i := Game.director.now if Game.director else null
		if i and Game.director.tracking and not h.indoors:
			for p: Vector3 in i.marks(): list.append([p, "!", Ink.RED])
		if hud.goal.has("pos") and not h.indoors: list.append([hud.goal.pos, "*", Ink.SUN])
		var small: Variant = Game.places.fav.mark() if Game.places and not h.indoors else null
		if small != null: list.append([small, "?", Color("8fdbe0")])
		for q: Array in list:
			var p: Vector3 = q[0]; var d := h.global_position.distance_to(p); var v := cam.global_transform.affine_inverse() * p
			var s := cam.unproject_position(p) - global_position; var c := size * .5; var off := v.z > -.5 or not Rect2(Vector2(60, 60), size - Vector2(120, 170)).has_point(s)
			if off:
				var dir := Vector2(v.x, -v.y).normalized(); if v.z > 0 and dir.length() < .1: dir = Vector2.DOWN
				var lim := size * .5 - Vector2(80, 110); var k := minf(lim.x / maxf(absf(dir.x), .001), lim.y / maxf(absf(dir.y), .001)); s = c + dir * k
				var a := dir.angle(); draw_colored_polygon(PackedVector2Array([s + Vector2.from_angle(a) * 34, s + Vector2.from_angle(a + 2.5) * 20, s + Vector2.from_angle(a - 2.5) * 20]), Ink.LINE)
			var r := 15.0 + sin(_t * 5.0) * 1.5
			if d < 14.0 and not off: r = 9.0
			Ink.burst(self, s, r, q[2], 9, _t * .4); Ink.text(self, s + Vector2(0, 8), q[1], int(r * 1.4), Color("fffaf0") if q[1] == "!" else Ink.LINE, true, 0, Ink.LINE, HORIZONTAL_ALIGNMENT_CENTER)
			if d > 25.0: Ink.text(self, s + Vector2(0, 38), "%d m" % int(d) if d < 1000 else "%.1f km" % (d / 1000.0), 16, Color("fffaf0"), false, 8, Ink.LINE, HORIZONTAL_ALIGNMENT_CENTER)
		if h.sight: _sight(h, cam)

	## Blueprint: people and trouble through the walls.
	func _sight(h: Hero, cam: Camera3D) -> void:
		var reach := Game.stat("sight", "reach")
		var list := []
		for f in Foe.all: if not f.down: list.append([f.center(), f.reach, Color("ff7a4a")])
		for q: Array in Game.places.fav._pages: if q[2] != null: list.append([q[2].global_position, .8, Ink.SUN])
		for p in Game.crowd.people: if p.visible: list.append([p.global_position + Vector3(0, 1.0, 0), .45, Color("ffe07a") if not p.free else Color("cfeef6")])
		for q: Array in list:
			var d := cam.global_position.distance_to(q[0])
			if d > reach or cam.is_position_behind(q[0]): continue
			var s := cam.unproject_position(q[0]) - global_position; var r: float = clampf(620.0 * q[1] / d, 3.0, 120.0)
			draw_circle(s - Vector2(0, r * 1.45), r * .52, q[2]); draw_rect(Rect2(s - Vector2(r * .62, r * .85), Vector2(r * 1.24, r * 1.5)), q[2]); draw_rect(Rect2(s + Vector2(-r * .5, r * .65), Vector2(r * .4, r * 1.2)), q[2]); draw_rect(Rect2(s + Vector2(r * .1, r * .65), Vector2(r * .4, r * 1.2)), q[2])

	func _radio(w: float, hh: float) -> void:
		var r := hud.radio; if r.is_empty(): return
		var i: Incident = r.i; if not is_instance_valid(i) or i.arrived: return
		var k := clampf(r.t * 5.0, 0, 1) * clampf((9.0 - r.t) * 4.0, 0, 1); var x := w - 366.0 * k + 0.0; var y := hh * .30
		Ink.panel(self, Rect2(x, y, 344, 118), Ink.NIGHT, 0, 4, 6)
		draw_rect(Rect2(x + 4, y + 4, 336, 26), Ink.RED if fmod(_t, .5) < .25 else Color("3a6fb0")); Ink.text(self, Vector2(x + 14, y + 25), "POLICE SCANNER", 20, Color("fffaf0"), true)
		for b in 9: var bh := 4.0 + absf(sin(_t * 9.0 + b * 1.7)) * 14.0; draw_rect(Rect2(x + 236 + b * 11, y + 24 - bh, 6, bh), Color("fffaf0"))
		Ink.text(self, Vector2(x + 14, y + 57), r.title, 24, Ink.SUN, true)
		var extra := ""
		if Game.tier("hear") >= 2: extra = ", %d in danger" % i.total
		Ink.text(self, Vector2(x + 14, y + 80), r.where + ", %d m" % int(Game.hero.global_position.distance_to(i.pos)) + extra, 16, Color("fffaf0"))
		var pay := int(Rules.bal().incidents[i.kind].bounty * Rules.bal().paths[Game.s.path].bounty)
		Ink.text(self, Vector2(x + 14, y + 104), "Pays about $%d" % pay, 16, Color("cfe9a8")); Ink.text(self, Vector2(x + 330, y + 104), "%s %s" % [Game.key("track"), "untrack" if Game.director.tracking else "track"], 16, Color("fffaf0"), false, 0, Ink.LINE, HORIZONTAL_ALIGNMENT_RIGHT)

	func _toasts(w: float, hh: float) -> void:
		var y := 170.0
		for a: Array in hud.toasts:
			if a[2] <= .3 and not hud.cover.is_empty(): continue
			var k: float = clampf(a[2] * 6.0, 0, 1) * clampf((Hud.stay(a[0]) - a[2]) * 3.0, 0, 1); var lines := _wrap(a[0], 17, 290); var fill: Color = {"bad": Color("ffcfc0"), "level": Ink.SUN, "good": Color("d6efb4")}.get(a[1], Ink.PAPER)
			var r := Rect2(22 - (1 - k) * 360, y, 316, 16 + lines.size() * 21); Ink.panel(self, r, fill, 0, 3, 4)
			for i in lines.size(): Ink.text(self, r.position + Vector2(12, 23 + i * 21), lines[i], 17)
			y += r.size.y + 12

	## The result, printed like the corner box of an issue: to one side, so the hero has the middle of the picture.
	func _cover(w: float, hh: float) -> void:
		var c := hud.cover; var k := clampf(c.t * 5.0, 0, 1) * clampf((5.5 - c.t) * 4.0, 0, 1); var pop := k + sin(k * PI) * .06; var x := w - 26.0 - (356.0 + (180.0 if Game.touch else 0.0)) * pop; var y := hh * .26
		if k < .02: return
		Ink.panel(self, Rect2(x, y, 340, 176), Ink.SUN if c.ok else Color("b9aebc"), 0, 5, 8)
		draw_rect(Rect2(x + 5, y + 5, 330, 42), Ink.RED if c.ok else Ink.DIM); Ink.text(self, Vector2(x + 170, y + 37), ("SAVED THE DAY!" if c.ok else "THEY GOT AWAY!" if c.crooks else "NOT THIS TIME!"), 30, Color("fffaf0"), true, 0, Ink.LINE, HORIZONTAL_ALIGNMENT_CENTER)
		var g := Vector2(x + 274, y + 112); Ink.burst(self, g, 54, Ink.LINE, 13, _t * .2); Ink.burst(self, g, 48, Color("fffaf0"), 13, _t * .2); Ink.text(self, g + Vector2(0, 22), c.letter, 58, Ink.RED, true, 0, Ink.LINE, HORIZONTAL_ALIGNMENT_CENTER)
		Ink.text(self, Vector2(x + 18, y + 76), c.title, 21, Ink.LINE, true)
		if c.ok: Ink.text(self, Vector2(x + 18, y + 118), "+$%d" % c.cash, 36, Ink.TEAL, true); Ink.text(self, Vector2(x + 18, y + 142), "+%d hero XP" % c.xp, 17)
		else: Ink.text(self, Vector2(x + 18, y + 108), "No pay for that one.", 18)
		if not c.crooks: Ink.text(self, Vector2(x + 18, y + 163), "%d of %d safe" % [c.saved, c.total], 17)


## Pointers to places out in the world, which have to keep up with the camera.
class Marks extends Board:
	func _draw() -> void: if Game.hero and Game.world: _marks(Game.hero)


## The ground on the little map: drawn in metres when you reach another block, then only moved and turned.
class Ground extends Node2D:
	var key: Array = []
	var at := Vector2.ZERO

	func follow(p: Vector3, yaw: float, c: Vector2, k: float) -> void:
		var town := Plan.in_city(p); var b := Plan.block_at(p) if town else Vector2i(floori(p.x / 40.0), floori(p.z / 40.0)); var now := [town, b, Game.s.home, Game.s.cards.size(), k]
		if now != key: key = now; at = Vector2(p.x, p.z); queue_redraw()
		transform = Transform2D(yaw, Vector2(k, k), 0.0, c) * Transform2D(0.0, at - Vector2(p.x, p.z))

	func _draw() -> void:
		if key.is_empty(): return
		var k: float = key[4]; var p := Vector3(at.x, 0, at.y); var far := MiniMap.R * 1.3 + 90.0
		if key[0]:
			var b0: Vector2i = key[1]
			for i in range(b0.x - 3, b0.x + 4):
				for j in range(b0.y - 3, b0.y + 4):
					var q := Vector2(i * 88.0, j * 88.0) - at
					if absi(i) > Plan.NX or absi(j) > Plan.NZ: _slab(q, 44.0, Color("3f9aa8")); continue
					var kd := Plan.district(Vector2i(i, j)); _slab(q, 44.0 if kd == "river" else 36.0, Color("3f9aa8") if kd == "river" else Color("8fc06a") if kd in ["park", "quad", "memorial"] else Color("d9cbb4"))
		else: draw_line(Vector2(-460, Plan.HIGHWAY_Z - p.z), Vector2(minf(460.0, -900.0 - p.x), Plan.HIGHWAY_Z - p.z), Color("5d5574"), 14.4)
		for id: String in Plan.PLACES: _dot(Plan.PLACES[id].pos, p, far, Ink.SUN if id != Game.s.home else Ink.TEAL, 6.0 / k, k)
		for n: String in Plan.SIGHTS: if not n in Game.s.cards: _dot(Plan.SIGHTS[n], p, far, Color("8fdbe0"), 6.0 / k, k)
		for q: Array in Favours.CARTS: _dot(q[0], p, far, Color("f2703a"), 5.0 / k, k)

	func _slab(q: Vector2, r: float, k: Color) -> void: draw_rect(Rect2(q - Vector2(r, r), Vector2(r, r) * 2.0), k)

	func _dot(q: Vector3, p: Vector3, far: float, c: Color, r: float, k: float) -> void:
		var v := Vector2(q.x - p.x, q.z - p.z); if v.length() > far: return
		draw_circle(v, r + 2.5 / k, Ink.LINE); draw_circle(v, r, c)


class MiniMap extends Control:
	var hud: Hud
	const R := 190.0
	var _back := ColorRect.new()
	var _land := Ground.new()

	func _ready() -> void:
		for n: CanvasItem in [_back, _land]: n.show_behind_parent = true; add_child(n)
		_back.set_anchors_preset(Control.PRESET_FULL_RECT); _back.mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_d: float) -> void:
		var s := 178.0; size = Vector2(s, s); position = Vector2(24, get_parent_control().size.y - s - 24) if not Game.touch else Vector2(24, 170 if hud.toasts.is_empty() else -400); clip_contents = true
		var h := Game.hero; if h == null or not visible: return
		_back.color = Color("5d5574") if Plan.in_city(h.global_position) else Color("9fc070"); _land.follow(h.global_position, h.eye.yaw, size * .5, size.x * .5 / R)

	func _draw() -> void:
		var h := Game.hero; if h == null: return
		var c := size * .5; var k := size.x * .5 / R; var p := h.global_position; var yaw := h.eye.yaw
		var to := func(q: Vector3) -> Vector2: return c + Vector2(q.x - p.x, q.z - p.z).rotated(yaw) * k
		if Game.director and Game.director.now and Game.director.tracking: _edge(to.call(Game.director.now.pos), Ink.RED)
		if hud.goal.has("pos"): _edge(to.call(hud.goal.pos), Ink.SUN)
		var small: Variant = Game.places.fav.mark() if Game.places and not h.indoors else null
		if small != null: _edge(to.call(small), Color("8fdbe0"))
		var a := h.yaw - yaw; var f := Vector2(0, -1).rotated(-a)
		draw_colored_polygon(PackedVector2Array([c + f * 13, c + f.rotated(2.4) * 11, c - f * 3, c + f.rotated(-2.4) * 11]), Ink.LINE); draw_colored_polygon(PackedVector2Array([c + f * 9, c + f.rotated(2.4) * 7, c - f * 2, c + f.rotated(-2.4) * 7]), Ink.ORANGE)
		var nn: Vector2 = c + Vector2(0, -1).rotated(yaw) * (size.x * .5 - 14); Ink.text(self, nn + Vector2(0, 6), "N", 17, Color("fffaf0"), true, 7, Ink.LINE, HORIZONTAL_ALIGNMENT_CENTER)
		draw_rect(Rect2(Vector2.ZERO, size), Ink.LINE, false, 9)

	func _edge(v: Vector2, k: Color) -> void:
		var m := 16.0; v = Vector2(clampf(v.x, m, size.x - m), clampf(v.y, m, size.y - m)); Ink.burst(self, v, 11, k, 7)

class_name Phone
extends Screen
## The phone: scanner, map, work, powers, suits, homes, city feed, texts, sky runs, records, camera, radio, shared city, settings.

const APPS := [["scanner", "Scanner", "3a6fb0"], ["map", "Map", "8fc06a"], ["work", "Work", "e0a03a"], ["powers", "Powers", "f2703a"], ["suits", "Suits", "2f8f8a"], ["homes", "Homes", "f0a8b0"], ["feed", "Chatter", "8fdbe0"], ["mail", "Texts", "d9483b"], ["runs", "Sky runs", "7a68c0"], ["today", "Today", "f27ab0"], ["medals", "Medals", "ffb52e"], ["records", "Records", "3a7ca5"], ["camera", "Camera", "ffd23f"], ["radio", "Radio", "b6e04a"], ["together", "Together", "c23b5a"], ["settings", "Settings", "b9aebc"]]
var app := ""
var sc: ScrollContainer
var page: VBoxContainer
var bar: Label
var back: Button
var _again := 0.0


func build() -> void:
	dim = .32; var a := MarginContainer.new(); a.set_anchors_preset(Control.PRESET_FULL_RECT); a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k in ["margin_top", "margin_bottom"]: a.add_theme_constant_override(k, 18)
	a.add_theme_constant_override("margin_right", 60); add_child(a)
	card = PanelContainer.new(); card.size_flags_horizontal = Control.SIZE_SHRINK_END; card.custom_minimum_size.x = 470; a.add_child(card); var sb := Ink.box(Color("fdf6e4"), 9, 14, 8); sb.set_corner_radius_all(30); card.add_theme_stylebox_override("panel", sb)
	var c := Ink.col(10); card.add_child(c); var top := Ink.row(8); c.add_child(top); back = Ink.button("Back", go_back, 17); top.add_child(back); bar = Ink.label("", 22, true, Ink.TEAL); bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL; bar.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; top.add_child(bar)
	sc = ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL; sc.follow_focus = true; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; c.add_child(sc); page = Ink.col(12); page.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(page)
	Game.hero.pose_hint = "phone"; done.connect(func(_r: Variant) -> void: Game.hero.pose_hint = ""); show_app(app)


func _process(dt: float) -> void:
	super(dt); _again += dt
	if card: card.pivot_offset = Vector2(card.size.x * .5, card.size.y); card.scale = Vector2.ONE; card.rotation = (1.0 - _in) * .25
	bar.text = "%s   %s" % [Rules.clock_text(Game.s.hour), Ink.money(Game.s.money)]
	if app == "scanner" and _again > .5: _again = 0.0; _scanner_live()


func go_back() -> void:
	if app == "": close()
	else: show_app("")


func _unhandled_input(e: InputEvent) -> void:
	if Game.hud.screens.back() != self: return
	if e.is_action_pressed("phone"): get_viewport().set_input_as_handled(); close()
	elif e.is_action_pressed("ui_cancel") or e.is_action_pressed("menu"): get_viewport().set_input_as_handled(); go_back()


func show_app(id: String) -> void:
	app = id; back.text = "Close" if id == "" else "Back"
	for n in page.get_children(): page.remove_child(n); n.queue_free()
	sc.scroll_vertical = 0; Sfx.play("tick")
	if id == "": _home()
	else:
		var nm := ""; for a: Array in APPS: if a[0] == id: nm = a[1]
		page.add_child(Ink.label(nm.to_upper(), 34, true, Ink.RED)); call("_" + id)
	if Game.pad: Game.hud.focus_first(page)


func note(t: String, k := Ink.LINE, big := false, sz := 18) -> Label: var l := Ink.label(t, sz, big, k, 400); page.add_child(l); return l


## A bordered row with text on the left and a button on the right.
func line(head: String, sub: String, btn := "", act := Callable(), on := true, k := Ink.PAPER) -> void:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", Ink.box(k, 3, 9, 3)); page.add_child(p); var r := Ink.row(8); p.add_child(r); var v := Ink.col(2); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; r.add_child(v)
	v.add_child(Ink.label(head, 21, true)); if sub != "": v.add_child(Ink.label(sub, 16, false, Ink.LINE, 235 if btn != "" else 370))
	if btn != "": var b := Ink.button(btn, act, 17, Ink.SUN if on else Ink.PAPER, true); b.disabled = not on; b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; r.add_child(b)


func _home() -> void:
	var g := GridContainer.new(); g.columns = 4; g.add_theme_constant_override("h_separation", 24); g.add_theme_constant_override("v_separation", 12); page.add_child(g)
	for a: Array in APPS:
		var n := 0
		if a[0] == "scanner" and Game.director.now: n = 1
		if a[0] == "today": for q: Array in Daily.today(): n += 0 if q[4] else 1
		if a[0] == "mail": for m: Dictionary in Game.s.mail: n += 1 if m.new else 0
		if a[0] == "feed": for m: Dictionary in Game.s.msgs: n += 1 if m.new else 0
		g.add_child(AppIcon.make(a[0], a[1], a[2], show_app.bind(a[0]), n))
	note(Weather.forecast() + ".", Ink.TEAL, false, 17); _magpie()
	if Story.ready(): line(Story.NAMES[Game.s.chapter], Story.teaser(), "Go", _chapter, Game.director.now == null and not Game.hero.indoors, Color("ffd8c0"))


## The kid who wants to help.
func _magpie() -> void:
	var w := Sidekick.wait_left(); var here := is_instance_valid(Sidekick.here)
	if Game.s.saves < Sidekick.UNLOCK: line("Someone is watching you", "A kid in a home-made mask keeps turning up in the news photos. Answer %d calls and they might say hello." % Sidekick.UNLOCK); return
	line("Magpie", "Right behind you." if here else "At chess club for another %d:%02d." % [w / 60, w % 60] if w > 0 else "Your sidekick. Fights beside you for a minute and a half.", "Call in", func() -> void: close(); Sidekick.summon(), not here and w == 0 and Game.hero.suited and not Game.hero.indoors and not (Net.online() and not multiplayer.is_server()))


func _today() -> void:
	note("Three challenges, new every midnight. Finish all three for another %s." % Ink.money(Daily.BONUS))
	for q: Array in Daily.today(): line(q[0], "Done. %s paid." % Ink.money(q[3]) if q[4] else "%d of %d. Pays %s." % [q[1], q[2], Ink.money(q[3])], "", Callable(), true, Color("d6efb4") if q[4] else Ink.PAPER)
	note("WEATHER", Ink.TEAL, true, 22); note(Weather.forecast() + ".")
	note("SMALL FAVOURS", Ink.TEAL, true, 22); note("Between calls, watch for a blue question mark: lost cats, loose balloons, people with pens. Food carts are the orange dots on the little map, open 7 to 11.")
	var h := Game.places.fav.page_hint(); note("LOST COMIC PAGES", Ink.TEAL, true, 22); note("%d of %d found. %s" % [Game.s.pages.size(), Favours.PAGES, h if h != "" else "The whole issue, back together."])


func _medals() -> void:
	note("%d of %d. Each one pays once." % [Game.s.medals.size(), Medals.LIST.size()], Ink.TEAL)
	for i in Medals.LIST.size():
		var m: Array = Medals.LIST[i]; var got := Medals.has(i); line(m[0], "%s. %s" % [m[1], "Paid " + Ink.money(m[4]) if got else "%d of %d, pays %s" % [mini(Daily.count(m[2]), m[3]), m[3], Ink.money(m[4])]], "", Callable(), true, Color("ffe08a") if got else Ink.PAPER)


func _chapter() -> void: close(); Story.begin()


# ------------------------------------------------------------------ apps
func _scanner() -> void:
	note("Metro City police band. Calls ring through as they happen."); var live := Ink.col(8); live.name = "Live"; page.add_child(live); live.set_meta("k", "?")
	line("Alerts", "Pop up and buzz when a call comes in.", "On" if Game.opts.get("scanner", true) else "Off", func() -> void: Game.opts["scanner"] = not Game.opts.get("scanner", true); Game.save_opts(); show_app("scanner"))
	note("RECENT CALLS", Ink.TEAL, true, 22)
	for f: Dictionary in Game.s.fronts.slice(0, 6): line(Rules.bal().incidents.get(f.kind, {"name": "Special call"}).name, "Day %d, %s. Graded %s." % [f.day, f.where, Rules.letter(f.grade)])
	if Game.s.fronts.is_empty(): note("Nothing logged yet.")
	_scanner_live()


func _scanner_live() -> void:
	var live: Node = page.get_node_or_null("Live"); if live == null: return
	var i := Game.director.now; var k := "none" if i == null else "%s%s" % [i.get_instance_id(), Game.director.tracking]
	if live.get_meta("k") == k: return
	live.set_meta("k", k); for n in live.get_children(): n.queue_free()
	var keep := page; page = live
	if i: line(i.title(), "%s, %d m. %d seconds left." % [Plan.corner(i.pos), int(Game.hero.global_position.distance_to(i.pos)), int(i.time)], "Tracking" if Game.director.tracking else "Track", func() -> void: Game.director.tracking = not Game.director.tracking; _scanner_live(), true, Color("ffcfc0")); line("Autopilot", "Suit up and fly straight there.", "Fly", func() -> void: Game.director.tracking = true; close(); Game.hero.autopilot(i.title(), i.pos, true), not Game.hero.indoors and not i.arrived)
	else: line("All quiet", "Static, a cough, someone ordering noodles.", "Call in", func() -> void: Game.director.next = minf(Game.director.next, 2.5); Game.say("\"Dispatch, anything near me?\" \"Stand by.\""); close(), not Game.hero.indoors)
	page = keep


func _map() -> void: close(); Game.hud.open(BigMap.new())


func _work() -> void:
	var s := Game.s
	for id: String in Rules.bal().paths:
		var p: Dictionary = Rules.bal().paths[id]; var me: bool = id == s.path
		line(p.name, p.line, "Current" if me else "Switch", func() -> void: _switch(id), not me, Color("fff0b8") if me else Ink.PAPER)
	match s.path:
		"star": note("Trust with Odette: %d of 100. She pays %+d%%." % [int(s.trust), int(roundf((Rules.trust_factor(s.trust) - 1) * 100))]); note("Weekdays 8 to 5. Get an assignment, shoot the photo, write the headline.")
		"college": note("GPA %.2f from %d marks. Stipend %s a day." % [Rules.gpa(s.marks.slice(-8)), s.marks.size(), Ink.money(Rules.stipend(s.marks))]); note("Class any weekday from 8 to 5:30, homework at your desk, an exam every fifth class.")
		"hero": note("Full bounty on every call. No boss, no health plan.")


func _switch(id: String) -> void:
	if await Screen.ask("Change of life", "Switch to %s? Your record at the old place is kept." % Rules.bal().paths[id].name, ["Switch", "Stay put"]) == 0: Game.s.path = id; Game.s.job = {}; Game.s.hw_due = false; if Game.s.tut < 2: Game.s.tut = 2 if id == "hero" else 0
	Game.save(); show_app("work")


func _powers() -> void:
	var off: float = Rules.bal().paths[Game.s.path].get("upgrade_off", 0.0); if off > 0: note("University lab discount: %d%% off." % int(off * 100), Ink.TEAL)
	for id: String in Rules.bal().powers:
		var p: Dictionary = Rules.bal().powers[id]; var t := Game.tier(id); var top: int = p.cost.size(); var c := Rules.power_price(id, t, Game.s.path); var pips := ""; for i in range(int(p.start), top): pips += "#" if i < t else "-"
		var sub: String = p.blurb if t == 0 else ("Next: " + p.notes[mini(t, p.notes.size() - 1)] if c > 0 else "Mastered.")
		var h := PanelContainer.new(); h.add_theme_stylebox_override("panel", Ink.box(Color("fff0b8") if c < 0 else Ink.PAPER, 3, 9, 3)); page.add_child(h); var r := Ink.row(8); h.add_child(r); var v := Ink.col(3); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; r.add_child(v); v.add_child(Ink.label(p.name, 21, true)); v.add_child(Ink.label(sub, 16, false, Ink.LINE, 235)); v.add_child(Pips.make(t, top))
		var b := Ink.button("Max" if c < 0 else Ink.money(c), _buy.bind(id), 19, Ink.SUN, true); b.disabled = c < 0 or Game.s.money < c; b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; b.set_meta("id", id); r.add_child(b)


func _buy(id: String) -> void:
	var y := sc.scroll_vertical
	if Game.upgrade(id):
		Sfx.play("upgrade"); if id in Hero.CYCLE: Game.hero.pick = id
		show_app("powers"); await get_tree().process_frame; sc.scroll_vertical = y
		if Game.pad: for b: Button in page.find_children("*", "Button", true, false): if b.has_meta("id") and b.get_meta("id") == id: b.grab_focus()


func _suits() -> void: close(); var s := SuitShop.new(); s.shop = Game.places.room != null and Game.places.room.kind == "tailor"; Game.hud.open(s)


func _homes() -> void:
	for id: String in Rules.bal().homes:
		var h: Dictionary = Rules.bal().homes[id]; var me: bool = id == Game.s.home
		line(h.name, "%s a day. %s. %s" % [Ink.money(int(h.rent)) if h.rent > 0 else "Free", h.where, h.perk], "Home" if me else "Move in", func() -> void: if Places.move_in(id): show_app("homes"), not me and Game.s.money >= h.rent, Color("fff0b8") if me else Ink.PAPER)


func _feed() -> void:
	note("%s: %d %s, reputation %d" % [Game.s.hero_name, Game.s.saves, "rescue" if Game.s.saves == 1 else "rescues", Game.s.rep], Ink.TEAL)
	if Game.s.msgs.is_empty(): line("@metro_mags", "Rent is due at midnight and so am I"); line("@pigeon.fancier", "They are plotting. The pigeons. Not me.")
	for m: Dictionary in Game.s.msgs: line(m.who, m.text, "", Callable(), true, Color("d9f2f0") if m.new else Ink.PAPER); m.new = false


func _mail() -> void:
	if Game.s.mail.is_empty(): note("No texts yet.")
	for m: Dictionary in Game.s.mail:
		line(m.who, m.text + ("\nYou: " + String(m.said) if m.get("said", "") != "" else ""), "", Callable(), true, Color("ffe0d8") if m.new else Ink.PAPER); m.new = false
		var i := 0
		for o: Array in m.get("opts", []): var b := Ink.button(o[0], _answer.bind(m, i), 16, Ink.SUN); b.size_flags_horizontal = Control.SIZE_SHRINK_END; page.add_child(b); i += 1
	note("Friends", Ink.TEAL, true, 24)
	for id: String in Folk.ALL:
		var l := Friends.level(id); line(Folk.ALL[id].name, "%s. %s%s" % [Folk.ALL[id].job, Friends.NAMES[l], (". " + Friends.PERKS[id][Friends.perk(id) - 1]) if Friends.perk(id) > 0 else ""], "", Callable(), true, Color("ffe9e2") if l > 0 else Ink.PAPER)
		if l > 0: page.get_child(-1).get_child(0).add_child(Friends.Hearts.new(l))


func _answer(m: Dictionary, i: int) -> void: Mail.reply(m, i); show_app("mail")


func _runs() -> void:
	note("Fly the rings. Medal money pays once, bragging is forever.")
	for i in Races.RUNS.size():
		var r: Dictionary = Races.RUNS[i]; var m := int(Game.s.log.get("medal%d" % i, 3)); var best: float = Game.s.runs.get(str(i), 0.0)
		line(r.name, "%s %s" % [["Gold.", "Silver.", "Bronze.", "No medal yet."][m], "Best %.1fs." % best if best > 0 else "Gold is %ds." % int(r.par[0])], "Guide me", func() -> void: Game.s.way = {"name": r.name, "x": r.at.x, "z": r.at.z}; close())


func _records() -> void:
	var s := Game.s; var hx := Rules.level_of(s.hero_xp); var cx := Rules.level_of(s.civ_xp); var p := HBoxContainer.new(); page.add_child(p); p.add_child(Ink.label("Hero level %d\n%d of %d XP" % hx, 19, true, Ink.RED)); var g := Control.new(); g.size_flags_horizontal = Control.SIZE_EXPAND_FILL; p.add_child(g); p.add_child(Ink.label("Civilian level %d\n%d of %d XP" % cx, 19, true, Ink.TEAL)); var e := Control.new(); e.custom_minimum_size.x = 14; p.add_child(e)
	for q: Array in [["Rescues", s.saves], ["Reputation", s.rep], ["Followers", "%d, buying %s of T-shirts a day" % [s.fans, Ink.money(Favours.merch())]], ["Comic pages", "%d of %d" % [s.pages.size(), Favours.PAGES]], ["Fines", "%d, %s in all" % [s.fines, Ink.money(s.fines * int(Rules.bal().fine.amount))]], ["Postcards", "%d of %d" % [s.cards.size(), Plan.SIGHTS.size()]], ["Days in Metro City", s.day], ["Knockouts", int(s.log.get("kos", 0))]]: line(q[0], str(q[1]))
	var left := Plan.SIGHTS.keys().filter(func(n: String) -> bool: return not n in s.cards)
	if not left.is_empty(): note("Still to find: " + ", ".join(left.slice(0, 4)) + ("..." if left.size() > 4 else ""))


func _camera() -> void: close(); Game.hud.open(PhotoMode.new())


func _radio() -> void:
	for st: Array in Sfx.STATIONS: line(st[1], st[2], "Playing" if Sfx.station == st[0] else "Play", func() -> void: Sfx.tune(st[0]); show_app("radio"), Sfx.station != st[0])


func _together() -> void:
	if OS.has_feature("web"): note("Shared cities need the desktop or Android version, because browsers cannot host one."); return
	if Net.online():
		note("%s. %d in this city." % ["You are hosting" if multiplayer.is_server() else "You are visiting", 1 + Net.peers.size()]); if multiplayer.is_server(): note("Friends on your network join with: " + Net.address(), Ink.TEAL)
		line("Leave the shared city", "", "Leave", func() -> void: Net.leave(); show_app("together")); return
	note("Share one city with up to three friends. Calls, crooks and pay are shared."); line("Host", "Your city, your clock.", "Host", func() -> void: Net.host(); show_app("together"), not Game.hero.indoors)
	var e := LineEdit.new(); e.text = str(Game.opts.get("join", "")); e.placeholder_text = "Host address, like 192.168.1.20"; page.add_child(e); page.add_child(Ink.button("Join", func() -> void: Game.opts["join"] = e.text; Game.save_opts(); Net.join(e.text); show_app("together"), 20, Ink.SUN, true))


func _settings() -> void: Options.fill(page)


class Pips extends Control:
	var on := 0
	var n := 0
	static func make(a: int, b: int) -> Pips: var p := Pips.new(); p.on = a; p.n = b; p.custom_minimum_size = Vector2(150, 14); return p
	func _draw() -> void:
		for i in n: draw_rect(Rect2(i * 24, 0, 20, 12), Ink.LINE); draw_rect(Rect2(i * 24 + 2.5, 2.5, 15, 7), Ink.ORANGE if i < on else Color("e3d8c4"))

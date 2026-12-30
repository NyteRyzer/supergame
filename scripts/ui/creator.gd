class_name Creator
extends Screen
## Who you are, who you pretend to be, where you sleep.

var st: Stage3
var page: VBoxContainer
var tab := 0
var _tabs: Array[Button] = []
var _on: Button
var _booth: Booth
const TOPN := {"hoodie": "Hoodie", "tee": "Tee", "shirt": "Shirt", "tie": "Shirt and tie", "blazer": "Blazer", "jacket": "Jacket", "suit": "Suit", "tank": "Tank"}


func build() -> void:
	dim = 1.0; closable = false; var c := make_card(1120, 640, "A new life in Metro City"); var r := Ink.row(20); r.size_flags_vertical = Control.SIZE_EXPAND_FILL; c.add_child(r)
	var left := Ink.col(10); r.add_child(left); _booth = Booth.new(); left.add_child(_booth); st = Stage3.new(Vector2i(400, 430)); _booth.add_child(st); st.position.y = 30
	var two := Ink.row(8); left.add_child(two); two.add_child(Ink.button("Back", _back, 19)); two.add_child(Ink.button("Surprise me", _dice, 19, Color("b8e0dc"))); for q: Control in two.get_children(): q.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_on = Ink.button("Next", func() -> void: if tab < 2: _tab(tab + 1) else: _go(), 28, Ink.SUN, true); _on.custom_minimum_size.y = 54; left.add_child(_on); var v := Ink.col(12); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; r.add_child(v); var tb := Ink.row(8); v.add_child(tb)
	for i in 3: var b := Ink.button(["You", "The other you", "Your life"][i], _tab.bind(i), 20, Ink.PAPER, true); tb.add_child(b); _tabs.append(b)
	var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL; sc.follow_focus = true; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(sc); page = Ink.col(9); page.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(page); _tab(0)


func _tab(i: int) -> void:
	var spot := _spots().find(get_viewport().gui_get_focus_owner()) if i == tab else -1
	tab = i; _on.text = "Next" if i < 2 else "Begin issue one"; for k in 3: _tabs[k].add_theme_stylebox_override("normal", Ink.box(Ink.SUN if k == i else Ink.PAPER))
	for n in page.get_children(): page.remove_child(n); n.queue_free()
	var L: Dictionary = Game.s.look
	match i:
		0:
			_line("Name", "name"); _pick("Build", {"m": "Broad", "f": "Slim"}, Game.s.body, func(k: Variant) -> void: Game.s.body = k; if k == "m" and L.bottom == "skirt": L.bottom = "jeans")
			_swatch("Skin", Parts.SKIN, L.skin, func(k: int) -> void: L.skin = k); var hs := {}; for h: String in Parts.HAIR: hs[h] = h.capitalize()
			_pick("Hair", hs, L.hair, func(k: Variant) -> void: L.hair = k); _swatch("Hair color", Parts.HAIRC, L.hairc, func(k: int) -> void: L.hairc = k); _pick("Top", TOPN, L.top, func(k: Variant) -> void: L.top = k)
			_swatch("Top color", Person.COLS, Person.COLS.find(L.topc), func(k: int) -> void: L.topc = Person.COLS[k]); _pick("Bottoms", {"jeans": "Jeans", "shorts": "Shorts", "skirt": "Skirt"} if Game.s.body == "f" else {"jeans": "Jeans", "shorts": "Shorts"}, L.bottom, func(k: Variant) -> void: L.bottom = k)
			_pick("Extras", {"": "None", "glasses": "Glasses", "backpack": "Backpack", "beard": "Beard"}, L.extra[0] if not L.extra.is_empty() else "", func(k: Variant) -> void: L.extra = [] if k == "" else [k])
		1:
			_line("Hero name", "hero_name"); var ss := {}; for id: String in Rules.suits().starter: ss[id] = Rules.suits().suits[id].name
			_pick("First suit", ss, Game.s.suit, func(k: Variant) -> void: Game.s.suit = k); page.add_child(Ink.label(Rules.suits().suits[Game.s.suit].blurb, 19, false, Ink.LINE, 600)); page.add_child(Ink.label("Two more are already in your closet. Eleven others hang in Bess Rivet's shop.", 17, false, Ink.DIM, 600))
			page.add_child(Ink.label("Wear the mask. If a pedestrian sees you use powers with your face showing, the city fines you $20 every time.", 19, false, Ink.RED, 600))
		2:
			page.add_child(Ink.label("WHAT YOU DO ALL DAY", 24, true, Ink.TEAL)); for id: String in Rules.bal().paths: _card(Rules.bal().paths[id].name, Rules.bal().paths[id].line, Game.s.path == id, func() -> void: Game.s.path = id)
			page.add_child(Ink.label("WHERE YOU SLEEP", 24, true, Ink.TEAL)); for id in ["farmhouse", "studio", "loft"]: var h: Dictionary = Rules.bal().homes[id]; _card("%s, %s" % [h.name, "free" if h.rent == 0 else "$%d a day" % h.rent], h.perk, Game.s.home == id, func() -> void: Game.s.home = id)
			page.add_child(Ink.label("You can change jobs and homes at any time on your phone.", 17, false, Ink.DIM))
	_show(); var all := _spots()
	if Game.pad and spot >= 0 and spot < all.size(): all[spot].grab_focus()        # the page was rebuilt: stay where the player was
	elif Game.pad: Game.hud.focus_first(page)


## Everything on the page that a controller can stop at, in order.
func _spots() -> Array[Node]:
	return page.find_children("*", "Button", true, false) + page.find_children("*", "LineEdit", true, false)


func _back() -> void:
	if tab > 0: _tab(tab - 1)
	else: close("back")


const FIRST := ["Alex", "Sam", "Robin", "Jo", "Casey", "Morgan", "Riley", "Quinn", "Jordan", "Noor", "Kai", "Remy", "Ash", "Lou", "Toni", "Sky"]
const LAST := ["Reyes", "Okoro", "Lindqvist", "Park", "Haddad", "Moreau", "Castellano", "Birch", "Tanaka", "Flores", "Whitlock", "Mbeki", "Novak", "Sharma", "Gallo", "Reed"]
const HERO := ["Highrise", "Tall Order", "Overpass", "Skylark", "Upswing", "The Fourteenth", "Daybreaker", "Vantage", "Updraft", "Longshot", "Kid Comet", "Northstar Nine", "Big Lift", "Rooftop", "Slipstream", "High Noon"]

## Somebody new, on this page only.
func _dice() -> void:
	if tab == 0:
		var l := Person.random_look(randi()); Game.s.body = "m" if l.body == "cm" else "f"; var n: String = "%s %s" % [FIRST.pick_random(), LAST.pick_random()]; Game.s.name = n
		for k: String in ["skin", "hair", "hairc", "top", "topc", "bottom", "bottomc"]: Game.s.look[k] = l[k]
		Game.s.look.extra = l.extra.slice(0, 1)
	elif tab == 1: Game.s.hero_name = HERO.pick_random(); Game.s.suit = Rules.suits().starter.pick_random()
	else: Game.s.path = Rules.bal().paths.keys().pick_random(); Game.s.home = ["farmhouse", "studio", "loft"].pick_random()
	Sfx.play("page"); _tab(tab)


func _go() -> void:
	if (Game.s.name as String).strip_edges() == "": Game.s.name = "Alex Reyes"
	if (Game.s.hero_name as String).strip_edges() == "": Game.s.hero_name = "Highrise"
	close("go")


func _show() -> void:
	st.clear(); _booth.mood = tab
	if tab == 1: st.add_cape(st.add_actor(Game.body_id(true), Parts.hero(Game.s.look, Game.suit_of(Game.s.suit), true), "akimbo", Vector3.ZERO, 8, "happy"), Game.suit_of(Game.s.suit))
	else: st.add_actor(Game.body_id(false), Parts.civilian(Game.s.look), "idle" if tab == 0 else {"star": "photo", "college": "phone", "hero": "arms"}[Game.s.path], Vector3.ZERO, 8, "happy")


func _line(t: String, k: String) -> void:
	var r := Ink.row(10); page.add_child(r); var l := Ink.label(t, 19); l.custom_minimum_size.x = 110; r.add_child(l); var e := LineEdit.new(); e.text = Game.s[k]; e.max_length = 18; e.custom_minimum_size.x = 300; r.add_child(e); e.text_changed.connect(func(v: String) -> void: Game.s[k] = v)


func _pick(t: String, opts: Dictionary, cur: Variant, f: Callable) -> void:
	var r := Ink.row(10); page.add_child(r); var l := Ink.label(t, 19); l.custom_minimum_size.x = 110; r.add_child(l); var fl := HFlowContainer.new(); fl.size_flags_horizontal = Control.SIZE_EXPAND_FILL; fl.add_theme_constant_override("h_separation", 7); fl.add_theme_constant_override("v_separation", 7); r.add_child(fl)
	for k: Variant in opts: var b := Ink.button(opts[k], func() -> void: f.call(k); _tab(tab), 16, Ink.SUN if k == cur else Ink.PAPER); fl.add_child(b)


func _swatch(t: String, cols: Array, cur: int, f: Callable) -> void:
	var r := Ink.row(10); page.add_child(r); var l := Ink.label(t, 19); l.custom_minimum_size.x = 110; r.add_child(l); var fl := HFlowContainer.new(); fl.size_flags_horizontal = Control.SIZE_EXPAND_FILL; fl.add_theme_constant_override("h_separation", 9); fl.add_theme_constant_override("v_separation", 9); r.add_child(fl)
	for i in cols.size():
		var b := Ink.button("", func() -> void: f.call(i); _tab(tab), 16, Color(cols[i])); b.custom_minimum_size = Vector2(36, 36); fl.add_child(b)
		if i == cur: b.add_theme_stylebox_override("normal", Ink.box(Color(cols[i]), 7, 8, 5))


func _card(t: String, sub: String, on: bool, f: Callable) -> void:
	var b := Ink.button("%s\n%s" % [t, sub], func() -> void: f.call(); _tab(2), 18, Ink.SUN if on else Ink.PAPER); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; b.custom_minimum_size = Vector2(600, 66); page.add_child(b)


## Somewhere to stand: a sunburst over the city, by day for you and by night for the other you.
class Booth extends Control:
	var mood := 0
	var _t := 0.0
	func _init() -> void: custom_minimum_size = Vector2(400, 430); clip_contents = true; mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _process(dt: float) -> void: _t += dt; queue_redraw()
	func _draw() -> void:
		var k: Array = [["9fdbe6", "b8e6ec", "5a86a8"], ["f2a02a", "ffd23f", "3a2f5a"], ["f6c79a", "fbdcb4", "8a5f7a"]][mood]; draw_rect(Rect2(Vector2.ZERO, size), Color(k[0])); var m := Vector2(size.x * .5, size.y * .62)
		for i in 14: var a := i * TAU / 14 + _t * .05; draw_colored_polygon(PackedVector2Array([m, m + Vector2.from_angle(a) * 520, m + Vector2.from_angle(a + TAU / 28) * 520]), Color(k[1]))
		for i in 11:
			var h := 60.0 + absf(sin(i * 2.4 + 1.0)) * 130.0; var x := i * 38.0 - 8.0; draw_rect(Rect2(x, size.y - 46 - h, 35, h), Color(k[2]))
			for y in int(h / 20): if (i * 7 + y * 5) % 3 != 0: draw_rect(Rect2(x + 6, size.y - 38 - h + y * 20, 8, 10), Color("ffe08a") if mood == 1 else Color(k[1])); draw_rect(Rect2(x + 21, size.y - 38 - h + y * 20, 8, 10), Color("ffe08a") if mood == 1 else Color(k[1]))
		draw_rect(Rect2(0, size.y - 48, size.x, 48), Color("e8dcc6") if mood != 1 else Color("5a5480")); draw_line(Vector2(0, size.y - 48), Vector2(size.x, size.y - 48), Ink.LINE, 4)
		draw_set_transform(Vector2(size.x * .5, size.y - 22), 0, Vector2(1, .22)); draw_circle(Vector2.ZERO, 78, Color(Ink.LINE, .35)); draw_set_transform(Vector2.ZERO); draw_rect(Rect2(Vector2.ZERO, size), Ink.LINE, false, 6)

class_name Creator
extends Screen
## Who you are, who you pretend to be, where you sleep.

var st: Stage3
var page: VBoxContainer
var tab := 0
var _tabs: Array[Button] = []
var _on: Button
const TOPN := {"hoodie": "Hoodie", "tee": "Tee", "shirt": "Shirt", "tie": "Shirt and tie", "blazer": "Blazer", "jacket": "Jacket", "suit": "Suit", "tank": "Tank"}


func build() -> void:
	dim = 1.0; closable = false; var c := make_card(1120, 640, "A new life in Metro City"); var r := Ink.row(20); r.size_flags_vertical = Control.SIZE_EXPAND_FILL; c.add_child(r)
	var left := Ink.col(10); r.add_child(left); st = Stage3.new(Vector2i(400, 470)); left.add_child(st)
	_on = Ink.button("Next", func() -> void: if tab < 2: _tab(tab + 1) else: _go(), 28, Ink.SUN, true); _on.custom_minimum_size.y = 60; left.add_child(_on); var v := Ink.col(12); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; r.add_child(v); var tb := Ink.row(8); v.add_child(tb)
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


func _go() -> void:
	if (Game.s.name as String).strip_edges() == "": Game.s.name = "Alex Reyes"
	if (Game.s.hero_name as String).strip_edges() == "": Game.s.hero_name = "Highrise"
	close("go")


func _show() -> void:
	st.clear()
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

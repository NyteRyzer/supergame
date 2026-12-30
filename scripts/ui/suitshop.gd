class_name SuitShop
extends Screen
## Wardrobe at home, or Bess's shop with prices.

var shop := false
var at := ""
var st: Stage3
var _name: Label
var _blurb: Label
var _act: Button
var _fix: Button
var _dye: Button
var _money: Label
var _list: GridContainer


func build() -> void:
	at = Game.s.suit
	var c := make_card(980, 590, "Thimble & Rivet" if shop else "Your suits"); var r := Ink.row(18); r.size_flags_vertical = Control.SIZE_EXPAND_FILL; c.add_child(r)
	var lc := Ink.col(8); lc.custom_minimum_size.x = 480; r.add_child(lc); _money = Ink.label("", 24, true, Ink.TEAL); lc.add_child(_money)
	var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL; sc.follow_focus = true; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; lc.add_child(sc)
	_list = GridContainer.new(); _list.columns = 2; _list.add_theme_constant_override("h_separation", 12); _list.add_theme_constant_override("v_separation", 12); sc.add_child(_list)
	for id: String in Rules.suits().order:
		if not id in Game.s.owned and (not shop or Rules.suits().suits[id].get("reward", false)): continue
		_list.add_child(_tile(id))
	var rc := Ink.col(8); r.add_child(rc); rc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	st = Stage3.new(Vector2i(420, 320)); st.auto = .5; rc.add_child(st); _name = Ink.label("", 30, true, Ink.RED); rc.add_child(_name); _blurb = Ink.label("", 17, false, Ink.LINE, 420); _blurb.custom_minimum_size.y = 62; rc.add_child(_blurb)
	var b := Ink.row(10); rc.add_child(b); _act = Ink.button("", act, 21, Ink.SUN, true); b.add_child(_act); _fix = Ink.button("", fix, 18); b.add_child(_fix); _dye = Ink.button("Dye it", dye, 18); b.add_child(_dye); choose(at)


func _tile(id: String) -> Button:
	var su: Dictionary = Rules.suits().suits[id]; var own: bool = id in Game.s.owned
	var b := Ink.button("%s\n%s" % [su.name, ("Wearing" if id == Game.s.suit else "Owned") if own else Ink.money(int(su.price))], choose.bind(id), 18, Color(su.main).lightened(.1), true); b.custom_minimum_size = Vector2(222, 74); b.focus_entered.connect(choose.bind(id)); b.set_meta("id", id)
	b.add_theme_color_override("font_color", Ink.PAPER if Color(su.main).get_luminance() < .5 else Ink.LINE); return b


func choose(id: String) -> void:
	at = id; var su := Game.suit_of(id); var own: bool = id in Game.s.owned; st.clear(); st.add_cape(st.add_actor(Game.body_id(true), Parts.hero(Game.s.look, su, true), "akimbo", Vector3.ZERO, 0, "happy"), su)
	_name.text = su.name; _blurb.text = su.blurb; _money.text = "You have " + Ink.money(Game.s.money); var worn := float(Game.s.wear.get(id, 0.0)); var cost := Friends.repair(Rules.repair_cost(worn, id, Game.s.home))
	_act.text = ("Wearing it" if id == Game.s.suit else "Wear this") if own else "Buy for " + Ink.money(int(su.price)); _act.disabled = id == Game.s.suit or (not own and Game.s.money < su.price); _dye.visible = own; _fix.visible = own and worn > .01 and shop; _fix.text = "Repair %d%%: %s" % [int(worn * 100), Ink.money(cost)]; _fix.disabled = Game.s.money < cost
	if own and worn > .01 and not shop: _blurb.text += " (%d%% worn)" % int(worn * 100)


func act() -> void:
	var su: Dictionary = Rules.suits().suits[at]
	if not at in Game.s.owned:
		if not Rules.can_buy(Game.s.money, int(su.price)): return
		Game.pay(-int(su.price), su.name + " suit"); Game.s.owned.append(at); Sfx.play("buy")
	Game.s.suit = at; Game.hero.suit_id = at; Game.hero.redress(); Game.look_changed.emit(); Game.save(); _again()


func dye() -> void:
	var d := Dyes.new(); d.id = at; Game.hud.open(d); await d.done; if is_inside_tree(): _again()


func fix() -> void:
	var cost := Friends.repair(Rules.repair_cost(float(Game.s.wear.get(at, 0.0)), at, Game.s.home))
	if Game.s.money < cost: return
	Game.pay(-cost, "Repair"); Game.s.wear[at] = 0.0; Game.hero.set_wear(Game.wear()); Sfx.play("sew"); Game.save(); _again()


func _again() -> void:
	var keep := at
	for b in _list.get_children(): b.queue_free()
	for id: String in Rules.suits().order: if id in Game.s.owned or (shop and not Rules.suits().suits[id].get("reward", false)): _list.add_child(_tile(id))
	choose(keep)
	if Game.pad: for b: Button in _list.get_children(): if not b.is_queued_for_deletion() and b.get_meta("id") == keep: b.grab_focus()

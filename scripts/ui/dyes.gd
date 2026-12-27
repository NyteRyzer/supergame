class_name Dyes
extends Screen
## Any suit you own, in any colours you like. Bess mixes them while you wait.

const INKS := ["d9342b", "f2703a", "ffd23f", "8fc06a", "2f8f8a", "8fdbe0", "3a6fb0", "24305e", "7a68c0", "f27ab0", "8a5a3c", "fffaf0", "b9aebc", "26202f"]
const COST := 25
var id := ""
var st: Stage3
var _try := {}
var _rows := {}
var _pay: Button


func build() -> void:
	_try = _saved().duplicate(); var su: Dictionary = Rules.suits().suits[id]; var c := make_card(1000, 560, "Dye: " + su.name); var r := Ink.row(20); r.size_flags_vertical = Control.SIZE_EXPAND_FILL; c.add_child(r); var l := Ink.col(9); l.custom_minimum_size.x = 540; r.add_child(l)
	for q: Array in [["main", "Suit"], ["second", "Trim"], ["accent", "Gloves and boots"], ["capec", "Cape"]]:
		if q[0] == "capec" and su.get("cape", "none") == "none": continue
		l.add_child(Ink.label(q[1], 20, true, Ink.TEAL)); var g := Ink.row(5); l.add_child(g); _rows[q[0]] = g
		for k: String in INKS: var b := Pot.new(); b.ink = Color(k); b.set_meta("k", k); b.pressed.connect(_dip.bind(q[0], k)); g.add_child(b)
	var f := Ink.row(10); l.add_child(f); _pay = Ink.button("", _wear, 20, Ink.SUN, true); f.add_child(_pay); f.add_child(Ink.button("Original colours", _plain, 18)); f.add_child(Ink.button("Back", close, 18))
	st = Stage3.new(Vector2i(400, 420)); st.auto = .6; r.add_child(st); _show()


func _saved() -> Dictionary: var d: Variant = Game.s.look.get("dyes", {}); return d.get(id, {}) if d is Dictionary else {}


func _dip(part: String, k: String) -> void: _try[part] = k; Sfx.play("tick"); _show()


func _show() -> void:
	var look: Dictionary = Game.s.look.duplicate(); look["dyes"] = {id: _try}; var su := Rules.dyed(id, look); st.clear(); st.add_cape(st.add_actor(Game.body_id(true), Parts.hero(look, su, true), "akimbo", Vector3.ZERO, 0, "happy"), su)
	for p: String in _rows: for b: Pot in _rows[p].get_children(): b.on = Color(b.get_meta("k")).is_equal_approx(Color(su.get(p, "000000"))); b.queue_redraw()
	var same := _try.hash() == _saved().hash(); _pay.text = "These are your colours" if same else "Use these, " + Ink.money(COST) if Game.s.money >= COST else "You need " + Ink.money(COST); _pay.disabled = same or Game.s.money < COST


func _wear() -> void: Game.pay(-COST, "Dye"); _keep(_try.duplicate()); Sfx.play("sew"); Game.bump("dyes"); close()


func _plain() -> void:
	_try = {}
	if not _saved().is_empty(): _keep({}); Sfx.play("sew")
	_show()


func _keep(d: Dictionary) -> void:
	var all: Dictionary = Game.s.look.get("dyes", {}).duplicate(); if d.is_empty(): all.erase(id)
	else: all[id] = d
	Game.s.look["dyes"] = all; if Game.s.suit == id: Game.hero.redress(); Game.look_changed.emit()
	Game.save()


## One pot of colour.
class Pot extends Button:
	var ink := Color.WHITE
	var on := false
	func _init() -> void: custom_minimum_size = Vector2(33, 40); flat = true; add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	func _process(_d: float) -> void: queue_redraw()
	func _draw() -> void:
		var up := 4.0 if is_hovered() or has_focus() else 0.0; var r := Rect2(1, 4 - up, 31, 33); if has_focus(): Ink.panel(self, r.grow(4), Ink.RED, 0, 2, 0)
		Ink.panel(self, r, ink, 0, 3, 3)
		if on: var c := r.get_center(); var k := Ink.LINE if ink.get_luminance() > .45 else Ink.PAPER; draw_polyline(PackedVector2Array([c + Vector2(-8, 0), c + Vector2(-2, 7), c + Vector2(9, -8)]), k, 5.0)

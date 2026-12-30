class_name Paper
extends Control
## The Daily Star, set and printed: masthead, headline, your picture, and whatever else happened in Metro City.

const W := 560.0
const H := 660.0
const SIDE := [
	["RAVENS BY FOURTEEN", "Coach credits practice, soup, and a goat nobody will explain. Parade route to follow the bus route."], ["WHO MENDS THE CAPES?", "Tailors across the city deny everything, then ask how you heard."], ["PIGEON ELECTED", "Block association calls it a protest vote. Pigeon calls it nothing."], ["LOST: ONE BOOT", "Red, scorched, size eleven. Found on a roof on Fourteenth. Owner may ask quietly."],
	["RENT UP, CITY DOWN", "Landlords cite views of heroism. Tenants cite noise."], ["BRIDGE STILL HERE", "Engineers pleased. Commuters would like it to be shorter."], ["DUMPLINGS: A REVIEW", "Four and a half stars. The half is for the window, which was replaced twice."], ["SKY LANES PROPOSED", "Council to vote on a speed limit at four hundred feet."], ["GOAT FOUND SAFE", "Tamarack relieved. Goat unmoved."],
	["MACHINE PARTS WANTED", "Collector pays cash, asks no questions, answers fewer."], ["CAT HAS BIRTHDAY", "Guests describe the cake as fish and the mood as tense."], ["TROLLEY ON TIME", "Officials investigating."], ["LETTERS", "Sir: if the flier must land on my awning, the flier could at least buy a melon."], ["CROSSWORD ERROR", "Seven down should read CAPE. We regret the entire weekend."],
]
const SKYNAME := ["Fair, light wind", "Cloudy, brighter later", "Rain. Bring a coat", "Fog on the river"]

static var _title: Font
static var _head: Font

var headline := ""             # printed in one or two lines, or
var slots: Array = []          # three words, some still missing
var sub := ""
var caption := ""
var day := 1
var page := 1
var stamp := ""
var picture: TextureRect
var _stage: Stage3
var _t := 0.0


func _init() -> void:
	size = Vector2(W, H); custom_minimum_size = size; mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _title == null: _title = load("res://assets/fonts/pirata-one.woff2"); _head = load("res://assets/fonts/abril-fatface.woff2")
	picture = TextureRect.new(); picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; picture.clip_contents = true; picture.position = Vector2(22, 246); picture.size = Vector2(342, 228); picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/newsprint.gdshader"); picture.material = m; add_child(picture)


func with_photo(t: Texture2D) -> Paper: picture.texture = t; return self


## No photographer was there, so the art desk drew it: you, and whoever regrets it.
func with_drawing(kind: String, suit: String) -> Paper:
	_stage = Stage3.new(Vector2i(684, 456)); _stage.scale = Vector2(.5, .5); _stage.position = picture.position; add_child(_stage); var s := Game.s
	var crooks := kind in ["mugging", "robbery", "getaway", "jets"] or kind.begins_with("raid"); var pose: String = "akimbo" if crooks else {"bus": "brace", "train": "brace", "machine": "heavy", "bomb": "overhead"}.get(kind, "fly")
	var su: Dictionary = Rules.suits().suits.get(suit, Rules.suits().suits[s.suit]); var r := _stage.add_actor(Game.body_id(true), Parts.hero(s.look, Rules.dyed(suit, s.look) if Rules.suits().suits.has(suit) else su, true), pose, Vector3(-.35 if crooks else 0.0, 1.1 if pose == "fly" else 0.0, 0), 16.0 if pose != "fly" else 62.0, "happy"); _stage.add_cape(r, su)
	if crooks: for i in 2: var o: Array = Foe.outfit("thug", day * 3 + i * 5); _stage.add_actor(o[0], o[1], "hands", Vector3(1.05 + i * .85, 0, .5 + i * .3), -24.0, "scared")
	_stage.shot(Vector3(.2, 1.35, -3.9) if pose != "fly" else Vector3(.3, 1.2, -4.4), Vector3(.25 if crooks else 0.0, 1.2, 0), 34.0); return self


static func _fit(f: Font, s: String, size_: int, w: float) -> int:
	while size_ > 12 and f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x > w: size_ -= 1
	return size_


func _mid(f: Font, s: String, y: float, sz: int, k := Ink.LINE) -> void: draw_string(f, Vector2((W - f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x) * .5, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, k)
func _rule(y: float, w := 2.0, a := 20.0, b := W - 20.0) -> void: draw_line(Vector2(a, y), Vector2(b, y), Ink.LINE, maxf(w, 1.6), true)


func _star(c: Vector2) -> void:
	var p := PackedVector2Array(); for i in 10: p.append(c + Vector2.from_angle(-PI * .5 + i * PI / 5.0) * (24.0 if i % 2 == 0 else 10.0))
	draw_colored_polygon(p, Ink.RED); p.append(p[0]); draw_polyline(p, Ink.LINE, 3.0, true)


func _process(dt: float) -> void: _t += dt; if not slots.is_empty(): queue_redraw()


func _draw() -> void:
	var paper := Color("f7f0dc"); draw_rect(Rect2(7, 9, W, H), Color(Ink.LINE, .85)); draw_rect(Rect2(0, 0, W, H), paper); draw_rect(Rect2(W * .5 - 1, 0, 2, H), Color(Ink.LINE, .05)); draw_rect(Rect2(0, H * .5 - 1, W, 3), Color(Ink.LINE, .06)); draw_rect(Rect2(0, 0, W, H), Ink.LINE, false, 4)
	var small := Color("4a4058")
	if page == 1:
		_mid(_title, "The Daily Star", 74, 78); _star(Vector2(46, 50)); _star(Vector2(W - 46, 50))
	else: draw_string(_title, Vector2(22, 60), "The Daily Star", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Ink.LINE); Ink.text(self, Vector2(W - 24, 58), "Page %d, by the crossword" % page, 17, small, false, 0, Ink.LINE, HORIZONTAL_ALIGNMENT_RIGHT)
	_rule(88, 3); _rule(108, 1); var d := "%s, DAY %d" % [Rules.weekday(day).to_upper(), day]
	Ink.text(self, Vector2(24, 103), d, 12, small); Ink.text(self, Vector2(W * .5, 103), "ALL THE CITY, ALL THE TIME", 12, small, false, 0, Ink.LINE, HORIZONTAL_ALIGNMENT_CENTER); Ink.text(self, Vector2(W - 24, 103), "25 CENTS", 12, small, false, 0, Ink.LINE, HORIZONTAL_ALIGNMENT_RIGHT)
	_big()
	_rule(238, 1)
	# the picture, and what is under it
	var r := Rect2(picture.position, picture.size)
	if _stage: _backdrop(r)
	elif picture.texture == null: draw_rect(r, Color("cfc6b0")); Ink.text(self, r.get_center(), "photo to come", 18, small, false, 0, Ink.LINE, HORIZONTAL_ALIGNMENT_CENTER)
	var y := 492.0
	for l: String in Ink.wrap(caption, 13, 336.0).slice(0, 2): Ink.text(self, Vector2(24, y), l, 13, small); y += 16
	# everything else that happened
	var rng := RandomNumberGenerator.new(); rng.seed = day * 131 + 7; var a := range(SIDE.size()); for i in range(a.size() - 1, 0, -1): var j := rng.randi() % (i + 1); var q: int = a[i]; a[i] = a[j]; a[j] = q
	draw_line(Vector2(376, 246), Vector2(376, 640), Ink.LINE, 1.6, true); y = 262.0
	for i in 3: y = _story(SIDE[a[i]], 388, y, 152.0, 640.0) + 12.0
	_rule(520, 2, 20, 364); var y2 := 540.0; _story(SIDE[a[3]], 24, y2, 160.0, 646.0); draw_line(Vector2(194, 528), Vector2(194, 640), Ink.LINE, 1.6, true); _story(SIDE[a[4]], 204, y2, 160.0, 646.0)
	if stamp != "": draw_set_transform(Vector2(W - 120, 236), -.16); draw_rect(Rect2(-96, -24, 192, 48), Color(paper, .82)); draw_rect(Rect2(-96, -24, 192, 48), Ink.RED, false, 5); Ink.text(self, Vector2(0, 12), stamp, 32, Ink.RED, true, 0, Ink.LINE, HORIZONTAL_ALIGNMENT_CENTER); draw_set_transform(Vector2.ZERO)


func _big() -> void:
	if slots.is_empty():
		var w := headline.split(" "); var best := [headline]; var most := _fit(_head, headline, 64, W - 44)
		for i in range(1, w.size()):      # wherever it breaks into the two fullest lines
			var u := " ".join(w.slice(0, i)); var v := " ".join(w.slice(i)); var z := mini(_fit(_head, u, 60, W - 44), _fit(_head, v, 60, W - 44))
			if z * 1.35 > most: most = int(z * 1.35); best = [u, v]
		var sz := mini(_fit(_head, best[0], 60 if best.size() > 1 else 74, W - 44), _fit(_head, best[-1], 60 if best.size() > 1 else 74, W - 44)); var y := 113.0 + (114.0 - sz * best.size() * 1.0) * .5 + sz * .82
		if sub != "": y -= 8.0
		for l: String in best: _mid(_head, l, y, sz); y += sz * 1.0
		if sub != "": Ink.text(self, Vector2(W * .5, 230), sub, 15, Color("4a4058"), false, 0, Ink.LINE, HORIZONTAL_ALIGNMENT_CENTER)
		return
	# still being written: the words you have, and gaps for the ones you have not
	var line := [String(slots[0]) + "  " + String(slots[1]), String(slots[2])]
	for i in 2:
		var parts: Array = [slots[0], slots[1]] if i == 0 else [slots[2]]; var full: String = "  ".join(parts.map(func(s: String) -> String: return s if s != "" else "????????")); var sz := _fit(_head, full, 50, W - 60); var x := (W - _head.get_string_size(full, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x) * .5
		for s: String in parts:
			var ww := _head.get_string_size(s if s != "" else "????????", HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
			if s == "": draw_rect(Rect2(x, 130 + i * 54 - 4, ww, 42), Color(Ink.SUN, .55 + .3 * sin(_t * 5.0))); draw_rect(Rect2(x, 130 + i * 54 - 4, ww, 42), Ink.LINE, false, 2)
			else: draw_string(_head, Vector2(x, 166 + i * 54), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Ink.LINE)
			x += ww + _head.get_string_size("  ", HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x


## A headline and as much of the story as fits. Returns where it stopped.
func _story(s: Array, x: float, y: float, w: float, stop: float) -> float:
	var sz := _fit(_head, s[0], 19, w); draw_string(_head, Vector2(x, y + 6), s[0], HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Ink.LINE); y += 23
	for l: String in Ink.wrap(s[1], 12, w):
		if y > stop: break
		Ink.text(self, Vector2(x, y), l, 12, Color("3a3148")); y += 14
	return y + 6


## Rays and rooftops behind the drawn hero.
func _backdrop(r: Rect2) -> void:
	draw_rect(r, Color("f2cf6a")); var c := r.position + r.size * Vector2(.5, .62)
	for i in 18: var a := i * TAU / 18.0; draw_colored_polygon(_clip(PackedVector2Array([c, c + Vector2.from_angle(a) * 420, c + Vector2.from_angle(a + TAU / 36.0) * 420]), r), Color("f7e3a4"))
	var rng := RandomNumberGenerator.new(); rng.seed = 5; var x := r.position.x
	while x < r.end.x - 4: var w := rng.randf_range(16, 34); var hh := rng.randf_range(40, 130) * (1.15 - absf((x - c.x) / r.size.x)); w = minf(w, r.end.x - x); draw_rect(Rect2(x, r.end.y - hh, w, hh), Color("5a4a78")); x += w
	draw_rect(r, Ink.LINE, false, 3)


static func _clip(p: PackedVector2Array, r: Rect2) -> PackedVector2Array:
	var q := Geometry2D.intersect_polygons(p, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])); return q[0] if not q.is_empty() else PackedVector2Array([r.position, r.position + Vector2(1, 0), r.position + Vector2(0, 1)])


## The page, spinning up out of nowhere like it does in the pictures.
class Show extends Screen:
	var page: Paper
	var foot := ""
	var _u := 0.0
	func build() -> void: dim = .72; page.pivot_offset = page.size * .5; add_child(page); page.scale = Vector2.ONE * .01; Sfx.play("swish")
	func _process(dt: float) -> void:
		super(dt); var was := _u; _u = minf(_u + dt / .85, 1.0); var e := 1.0 - pow(1.0 - _u, 3.0); var fit := minf(1.0, (size.y - 40.0) / Paper.H); page.position = (size - page.size) * .5; page.rotation = -(1.0 - e) * TAU * 2.6 - .035; page.scale = Vector2.ONE * maxf(e * fit * (1.0 + sin(e * PI) * .12), .01)
		if was < 1.0 and _u >= 1.0: Sfx.play("shutter"); Game.rumble(.2, .3, .1)
	func _over(e: InputEvent) -> void: if _u >= 1.0 and not e.is_echo(): get_viewport().set_input_as_handled(); close()
	func _gui_input(e: InputEvent) -> void: if e is InputEventMouseButton and e.pressed: _over(e)
	func _unhandled_input(e: InputEvent) -> void:
		if e.is_action_pressed("ui_accept") or e.is_action_pressed("use") or e.is_action_pressed("light") or e.is_action_pressed("ui_cancel") or e.is_action_pressed("menu"): _over(e)
	func _draw() -> void:
		super(); var c := size * .5
		for i in 24: var a := i * TAU / 24.0 + _u * .4; draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(a) * size.x, c + Vector2.from_angle(a + TAU / 48.0) * size.x]), Color(Ink.SUN, .13 * _in))
		if _u >= 1.0: Ink.text(self, Vector2(size.x - 34, size.y - 28), ("Tap" if Game.touch else "A" if Game.pad else "Click") + " to carry on", 20, Color("fffaf0"), false, 8, Ink.LINE, HORIZONTAL_ALIGNMENT_RIGHT)


static func present(p: Paper) -> void: var s := Show.new(); s.page = p; Game.hud.open(s); await s.done


## The morning paper, when you gave it something to print yesterday.
static func morning() -> void:
	var s := Game.s; var top := {}
	for f: Dictionary in s.fronts: if int(f.day) == int(s.day) - 1 and (top.is_empty() or f.grade > top.grade): top = f
	if top.is_empty() or DisplayServer.get_name() == "headless": return
	var p := Paper.new(); p.day = s.day; p.headline = Headlines.auto(top); p.sub = "%s, %s" % [top.where, "everyone safe" if top.grade > .6 else "bruised, but standing"]; p.caption = "Artist's impression of %s, who would not stop for questions." % s.hero_name; p.with_drawing(top.kind, _suit_id(top.get("suit", ""))); await present(p)


static func _suit_id(nm: String) -> String:
	for id: String in Rules.suits().suits: if Rules.suits().suits[id].name == nm: return id
	return Game.s.suit

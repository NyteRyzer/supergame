class_name ComicPage
extends Screen
## A printed page of story panels. Each advances with a tap.

var panels: Array = []
var head := ""
var shown := 0
var _t := 0.0
var _boxes: Array[Control] = []


func build() -> void:
	dim = 1.0; closable = false
	for i in panels.size(): var s := _panel(panels[i]); _boxes.append(s); add_child(s); s.visible = false
	_show()


func _panel(d: Dictionary) -> Control:
	var c := Control.new(); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; var st := Stage3.new(Vector2i(640, 720)); st.stretch = true; st.set_anchors_preset(Control.PRESET_FULL_RECT); c.clip_contents = true; c.add_child(st); c.set_meta("d", d)
	if d.get("low", false): st.shot(Vector3(.8, .3, -3.9), Vector3(0, 1.05, 0), 40)
	else: st.shot(Vector3(0, 1.4, -4.2), Vector3(0, 1.12, 0), 34)
	for a: Array in d.cast:
		var who: Dictionary = a[0]; var s := Game.s; var parts: Array; var b := "cm"
		if who.has("hero"): b = Game.body_id(true); parts = Parts.hero(s.look, Rules.suits().suits[s.suit], true)
		elif who.has("me"): b = Game.body_id(false); parts = Parts.civilian(s.look)
		else: b = who.body; parts = Parts.civilian(who.look)
		st.add_actor(b, parts, a[1], a[2], a[3], a[4])
	return c


func _show() -> void:
	if shown < _boxes.size(): _boxes[shown].visible = true; shown += 1; _t = 0.0; Sfx.play("page")


func _process(dt: float) -> void:
	super(dt); _t += dt; var n := _boxes.size(); var g := 16.0; var top := 74.0; var w := (size.x - g * (n + 1)) / n
	for i in n: _boxes[i].position = Vector2(g + i * (w + g), top); _boxes[i].size = Vector2(w, size.y - top - 60)


func _next() -> void:
	if _t < .25: return
	if shown < _boxes.size(): _show()
	else: close()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: _next()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_accept") or e.is_action_pressed("jump") or e.is_action_pressed("use"): get_viewport().set_input_as_handled(); _next()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("fbf3dd", _in)); Ink.text(self, Vector2(22, 54), head.to_upper(), 42, Ink.RED, true)
	Ink.text(self, Vector2(size.x - 24, size.y - 22), ("Tap" if Game.touch else Game.key("jump")) + (" for the next panel" if shown < _boxes.size() else " to go on"), 20, Ink.DIM, false, 0, Ink.PAPER, HORIZONTAL_ALIGNMENT_RIGHT)
	for i in shown:
		var b := _boxes[i]; var d: Dictionary = b.get_meta("d"); var r := Rect2(b.position, b.size); draw_rect(r.grow(5), Ink.LINE); draw_rect(r, Color(d.bg[0]))
		var c2 := Color(d.bg[1]); var mid := r.position + r.size * Vector2(.5, .46)
		for k in 22: var a := k * TAU / 22; var a2 := a + TAU / 44; var q := PackedVector2Array([mid, _rim(r, mid, a), _rim(r, mid, a2)]); draw_colored_polygon(q, Color(c2, .55))
		for y in int(r.size.y * .3 / 11.0): for x in int(r.size.x / 11.0): draw_circle(r.position + Vector2(x * 11 + (y % 2) * 5.5 + 3, r.size.y - y * 11 - 4), 4.2 * (1.0 - y / (r.size.y * .3 / 11.0)), c2)


static func _rim(r: Rect2, m: Vector2, a: float) -> Vector2:
	var d := Vector2(cos(a), sin(a)); var kx := r.size.x * .5 / maxf(absf(d.x), .0001); var ky := ((r.end.y - m.y) if d.y > 0 else (m.y - r.position.y)) / maxf(absf(d.y), .0001); return m + d * minf(kx, ky)


## Captions and balloons sit above the figures.
class Letters extends Control:
	var page: ComicPage
	func _process(_d: float) -> void: queue_redraw()
	func _draw() -> void:
		for i in page.shown:
			var b: Control = page._boxes[i]; var d: Dictionary = b.get_meta("d"); var w: float = b.size.x - 40; var ls: Array = Letters.wrap(d.cap, 20, w - 24)
			var r := Rect2(b.position + Vector2(14, 14), Vector2(w, ls.size() * 25 + 16)); Ink.panel(self, r, Ink.SUN, 0, 3, 4)
			for k in ls.size(): Ink.text(self, r.position + Vector2(12, 27 + k * 25), ls[k], 20)
			if d.has("say"):
				var s: Array = Letters.wrap(d.say, 22, b.size.x * .62); var sw := 0.0; for q: String in s: sw = maxf(sw, Ink.width(q, 22))
				var c: Vector2 = b.position + Vector2(b.size.x * .5, b.size.y - 40 - s.size() * 15.0); var e := Vector2(sw * .5 + 34, s.size() * 15 + 22); var tail := PackedVector2Array([c + Vector2(-16, -e.y * .8), c + Vector2(6, -e.y - 34), c + Vector2(18, -e.y * .8)]); _oval(c, e + Vector2(4, 4), Ink.LINE); var o := tail.duplicate(); for k in 3: o[k] += [Vector2(-6, 2), Vector2(1, -9), Vector2(6, 2)][k]
				draw_colored_polygon(o, Ink.LINE); _oval(c, e, Color("fffdf4")); draw_colored_polygon(tail, Color("fffdf4"))
				for k in s.size(): Ink.text(self, c + Vector2(0, 8 + (k - (s.size() - 1) * .5) * 28), s[k], 22, Ink.LINE, false, 0, Ink.PAPER, HORIZONTAL_ALIGNMENT_CENTER)
	func _oval(c: Vector2, e: Vector2, k: Color) -> void:
		var p := PackedVector2Array(); for a in 28: p.append(c + Vector2(cos(a * TAU / 28), sin(a * TAU / 28)) * e)
		draw_colored_polygon(p, k)
	static func wrap(s: String, sz: int, wd: float) -> Array:
		var out := []; var cur := ""
		for q in s.split(" "):
			if cur != "" and Ink.width(cur + " " + q, sz) > wd: out.append(cur); cur = q
			else: cur = q if cur == "" else cur + " " + q
		out.append(cur); return out


func _ready() -> void:
	super(); var l := Letters.new(); l.page = self; l.set_anchors_preset(Control.PRESET_FULL_RECT); l.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(l)

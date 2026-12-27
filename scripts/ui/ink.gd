class_name Ink
## The printed look of the interface: cream paper, heavy ink, flat colour, lettered type.

const PAPER := Color("fbf3dd")
const LINE := Color("26202f")
const SUN := Color("ffd23f")
const RED := Color("d9342b")
const TEAL := Color("0f7f86")
const SKY := Color("8fdbe0")
const ORANGE := Color("f2703a")
const NIGHT := Color("2b2850")
const DIM := Color("6a6072")

static var _loud: Font
static var _plain: Font
static var _theme: Theme


static func loud() -> Font:
	if _loud == null: _loud = load("res://assets/fonts/bangers.woff2")
	return _loud


static func plain() -> Font:
	if _plain == null: _plain = load("res://assets/fonts/comic-neue-bold.woff2")
	return _plain


## A panel with a thick outline and a solid offset shadow. skew leans the ends like a comic caption.
static func panel(c: CanvasItem, r: Rect2, fill := PAPER, skew := 0.0, w := 3.0, drop := 5.0) -> void:
	var p := PackedVector2Array([r.position + Vector2(skew, 0), Vector2(r.end.x + skew, r.position.y), r.end - Vector2(skew, 0), Vector2(r.position.x - skew, r.end.y)])
	if drop > 0.0:
		var q := p.duplicate()
		for i in 4: q[i] += Vector2(drop, drop)
		c.draw_colored_polygon(q, LINE)
	c.draw_colored_polygon(p, fill)
	p.append(p[0]); c.draw_polyline(p, LINE, w, true)


static func text(c: CanvasItem, p: Vector2, s: String, size: int, k := LINE, big := false, outline := 0, ok := PAPER, align := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
	var f := loud() if big else plain()
	if align == HORIZONTAL_ALIGNMENT_CENTER and w < 0.0: p.x -= width(s, size, big) * .5
	if align == HORIZONTAL_ALIGNMENT_RIGHT and w < 0.0: p.x -= width(s, size, big)
	var a := align if w > 0.0 else HORIZONTAL_ALIGNMENT_LEFT
	if outline > 0: c.draw_string_outline(f, p, s, a, w, size, outline, ok)
	c.draw_string(f, p, s, a, w, size, k)


static func width(s: String, size: int, big := false) -> float:
	return (loud() if big else plain()).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


## A bar printed in flat colour with a ragged ink edge at the fill line.
static func bar(c: CanvasItem, r: Rect2, v: float, k: Color, back := Color("4a4058")) -> void:
	c.draw_rect(r.grow(3), LINE); c.draw_rect(r, back)
	var w := r.size.x * clampf(v, 0, 1)
	if w > 1.0:
		c.draw_rect(Rect2(r.position, Vector2(w, r.size.y)), k)
		c.draw_rect(Rect2(r.position + Vector2(0, 2), Vector2(w, r.size.y * .22)), k.lightened(.35))
		if v < .99: c.draw_colored_polygon(PackedVector2Array([r.position + Vector2(w, 0), r.position + Vector2(w + 5, 0), r.position + Vector2(w, r.size.y)]), k)


static func burst(c: CanvasItem, p: Vector2, r: float, k: Color, n := 12, turn := 0.0) -> void:
	var a := PackedVector2Array(); var b := PackedVector2Array()
	for i in n * 2:
		var t := turn + i * PI / n; var q := r * (1.0 + .15 * sin(i * 2.3)) if i % 2 == 0 else r * .68
		a.append(p + Vector2(cos(t), sin(t)) * q); b.append(p + Vector2(cos(t), sin(t)) * (q + 4))
	c.draw_colored_polygon(b, LINE); c.draw_colored_polygon(a, k)


static func key(c: CanvasItem, p: Vector2, s: String, size := 20) -> float:
	var w := maxf(width(s, size) + 14, size + 10)
	c.draw_rect(Rect2(p.x, p.y - size * .95, w, size * 1.35), LINE); c.draw_rect(Rect2(p.x + 2.5, p.y - size * .95 + 2.5, w - 5, size * 1.35 - 7), PAPER)
	text(c, Vector2(p.x + w * .5, p.y), s, size - 2, LINE, false, 0, PAPER, HORIZONTAL_ALIGNMENT_CENTER)
	return w


static func box(fill: Color, border := 3, pad := 10, shadow := 4) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = fill; s.border_color = LINE; s.set_border_width_all(border); s.set_content_margin_all(pad); s.content_margin_left = pad + 4; s.content_margin_right = pad + 4
	if shadow > 0: s.shadow_color = LINE; s.shadow_offset = Vector2(shadow, shadow); s.shadow_size = 1
	s.anti_aliasing = true
	return s


static func theme() -> Theme:
	if _theme: return _theme
	var t := Theme.new(); t.default_font = plain(); t.default_font_size = 18
	t.set_stylebox("normal", "Button", box(PAPER)); t.set_stylebox("hover", "Button", box(SUN)); t.set_stylebox("focus", "Button", _ring()); t.set_stylebox("disabled", "Button", box(Color("cfc6ba"), 3, 10, 0))
	var pr := box(SUN, 3, 10, 0); pr.expand_margin_left = -2; pr.content_margin_top = 13; pr.content_margin_bottom = 7; t.set_stylebox("pressed", "Button", pr); t.set_stylebox("hover_pressed", "Button", pr)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: t.set_color(k, "Button", LINE)
	t.set_color("font_disabled_color", "Button", DIM)
	t.set_color("font_color", "Label", LINE)
	t.set_stylebox("panel", "PanelContainer", box(PAPER, 4, 14, 7)); t.set_stylebox("normal", "LineEdit", box(Color("fffdf4"), 3, 8, 0)); t.set_stylebox("focus", "LineEdit", box(Color("fffdf4"), 4, 8, 0)); t.set_color("font_color", "LineEdit", LINE); t.set_color("caret_color", "LineEdit", LINE); t.set_color("font_placeholder_color", "LineEdit", DIM); t.set_font_size("font_size", "LineEdit", 20)
	var g := StyleBoxFlat.new(); g.bg_color = LINE; g.set_content_margin_all(4); t.set_stylebox("slider", "HSlider", g)
	var ga := StyleBoxFlat.new(); ga.bg_color = ORANGE; ga.set_content_margin_all(4); t.set_stylebox("grabber_area", "HSlider", ga); t.set_stylebox("grabber_area_highlight", "HSlider", ga)
	var sb := StyleBoxFlat.new(); sb.bg_color = Color(0, 0, 0, .12); sb.set_content_margin_all(4); t.set_stylebox("scroll", "VScrollBar", sb)
	var sg := StyleBoxFlat.new(); sg.bg_color = LINE; sg.set_content_margin_all(4)
	for k in ["grabber", "grabber_highlight", "grabber_pressed"]: t.set_stylebox(k, "VScrollBar", sg)
	_theme = t
	return t


static func _ring() -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.draw_center = false; s.border_color = RED; s.set_border_width_all(3); s.set_expand_margin_all(4)
	return s


# ------------------------------------------------------------------ building blocks for screens
static func label(s: String, size := 18, big := false, k := LINE, wrap := 0.0) -> Label:
	var l := Label.new(); l.text = s; l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", k)
	if big: l.add_theme_font_override("font", loud())
	if wrap > 0.0: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = wrap
	return l


static func button(s: String, act: Callable, size := 18, k := PAPER, big := false) -> Button:
	var b := Button.new(); b.text = s; b.add_theme_font_size_override("font_size", size)
	if big: b.add_theme_font_override("font", loud())
	if k != PAPER:
		b.add_theme_stylebox_override("normal", box(k))
		if k.get_luminance() < .45:
			b.add_theme_color_override("font_color", PAPER)
	b.pressed.connect(func() -> void: Sfx.play("click"); act.call())
	return b


static func row(gap := 10) -> HBoxContainer:
	var b := HBoxContainer.new(); b.add_theme_constant_override("separation", gap); return b


static func col(gap := 10) -> VBoxContainer:
	var b := VBoxContainer.new(); b.add_theme_constant_override("separation", gap); return b


static func money(n: int) -> String:
	var s := str(absi(n)); var o := ""
	while s.length() > 3: o = "," + s.right(3) + o; s = s.left(-3)
	return ("-$" if n < 0 else "$") + s + o


## Breaks words into lines no wider than wd.
static func wrap(s: String, sz: int, wd: float) -> Array:
	var out := []; var cur := ""
	for q in s.split(" "):
		if cur != "" and Ink.width(cur + " " + q, sz) > wd: out.append(cur); cur = q
		else: cur = q if cur == "" else cur + " " + q
	out.append(cur); return out

class_name AppIcon
extends Button
## A phone app: a coloured tile with an inked pictogram.

var id := ""
var fill := Color.WHITE
var badge := 0


static func make(p_id: String, label: String, k: String, act: Callable, n := 0) -> VBoxContainer:
	var v := Ink.col(4); var b := AppIcon.new(); b.id = p_id; b.fill = Color(k); b.badge = n; b.custom_minimum_size = Vector2(78, 78); b.flat = true; b.add_theme_stylebox_override("focus", StyleBoxEmpty.new()); b.pressed.connect(func() -> void: Sfx.play("click"); act.call()); v.add_child(b)
	var l := Ink.label(label, 15); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(l); return v


func _process(_d: float) -> void: queue_redraw()


func _draw() -> void:
	var up := 3.0 if is_hovered() or has_focus() else 0.0; var r := Rect2(3, 3 - up, 72, 72); var c := r.get_center(); var L := Ink.LINE; var P := Ink.PAPER
	if has_focus(): Ink.panel(self, r.grow(4), Ink.RED, 0, 2, 0)
	Ink.panel(self, r, fill, 0, 4, 5)
	var ln := func(a: Vector2, b: Vector2, k: Color, w: float) -> void: draw_line(c + a, c + b, k, w)
	match id:
		"scanner": draw_rect(Rect2(c + Vector2(-13, -10), Vector2(26, 34)), L); draw_rect(Rect2(c + Vector2(-8, -5), Vector2(16, 10)), Ink.SUN); ln.call(Vector2(9, -10), Vector2(9, -28), L, 5.0); for i in 3: draw_arc(c + Vector2(9, -26), 7.0 + i * 5, PI * .75, PI * 1.25, 8, P, 3); ln.call(Vector2(-7, 11 ), Vector2(7, 11), P, 3.0); ln.call(Vector2(-7, 17), Vector2(7, 17), P, 3.0)
		"map": for i in 3: draw_colored_polygon(PackedVector2Array([c + Vector2(-27 + i * 18, -18 + (i % 2) * 6), c + Vector2(-9 + i * 18, -12 - (i % 2) * 6), c + Vector2(-9 + i * 18, 22 - (i % 2) * 6), c + Vector2(-27 + i * 18, 16 + (i % 2) * 6)]), P if i % 2 else Color("cfe9a8")); draw_circle(c + Vector2(8, -8), 9, Ink.RED); draw_circle(c + Vector2(8, -8), 3.5, P); draw_colored_polygon(PackedVector2Array([c + Vector2(1, -3), c + Vector2(15, -3), c + Vector2(8, 11)]), Ink.RED)
		"powers": Ink.burst(self, c, 27, P, 9, .2); draw_colored_polygon(PackedVector2Array([c + Vector2(4, -18), c + Vector2(-12, 4), c + Vector2(-1, 4), c + Vector2(-5, 19), c + Vector2(12, -4), c + Vector2(1, -4)]), Ink.RED)
		"suits": draw_colored_polygon(PackedVector2Array([c + Vector2(-26, -6), c + Vector2(-18, -14), c + Vector2(18, -14), c + Vector2(26, -6), c + Vector2(20, 8), c + Vector2(6, 8), c + Vector2(0, 0), c + Vector2(-6, 8), c + Vector2(-20, 8)]), L); draw_circle(c + Vector2(-11, -3), 5, P); draw_circle(c + Vector2(11, -3), 5, P)
		"homes": draw_colored_polygon(PackedVector2Array([c + Vector2(-26, 0), c + Vector2(0, -24), c + Vector2(26, 0)]), L); draw_rect(Rect2(c + Vector2(-18, 0), Vector2(36, 24)), P); draw_rect(Rect2(c + Vector2(-5, 8), Vector2(10, 16)), Ink.RED)
		"work": draw_rect(Rect2(c + Vector2(-25, -10), Vector2(50, 32)), L); draw_rect(Rect2(c + Vector2(-10, -20), Vector2(20, 12)), L, false, 5); draw_rect(Rect2(c + Vector2(-25, 3), Vector2(50, 4)), P); draw_rect(Rect2(c + Vector2(-5, 0), Vector2(10, 10)), Ink.SUN)
		"feed": draw_rect(Rect2(c + Vector2(-25, -20), Vector2(50, 32)), P); draw_colored_polygon(PackedVector2Array([c + Vector2(-14, 10), c + Vector2(0, 10), c + Vector2(-16, 25)]), P); for i in 3: ln.call(Vector2(-18, -12 + i * 9), Vector2(18 - i * 7, -12 + i * 9), L, 4.0)
		"mail": draw_rect(Rect2(c + Vector2(-26, -17), Vector2(52, 36)), P); draw_polyline(PackedVector2Array([c + Vector2(-26, -17), c + Vector2(0, 6), c + Vector2(26, -17)]), L, 5)
		"records": for i in 3: draw_rect(Rect2(c + Vector2(-24 + i * 17, 20 - [18, 38, 28][i]), Vector2(14, [18, 38, 28][i])), [P, Ink.SUN, P][i])
		"camera": draw_rect(Rect2(c + Vector2(-27, -13), Vector2(54, 34)), L); draw_rect(Rect2(c + Vector2(-9, -21), Vector2(18, 9)), L); draw_circle(c + Vector2(0, 4), 13, P); draw_circle(c + Vector2(0, 4), 7, Ink.TEAL)
		"radio": draw_circle(c + Vector2(-12, 14), 9, L); draw_circle(c + Vector2(14, 9), 9, L); ln.call(Vector2(-5, 14), Vector2(-5, -20), L, 5.0); ln.call(Vector2(21, 9), Vector2(21, -25), L, 5.0); ln.call(Vector2(-7, -18), Vector2(23, -24), L, 8.0)
		"together": for x: float in [-12.0, 12.0]: draw_circle(c + Vector2(x, -10), 9, P if x < 0 else Ink.SUN); draw_colored_polygon(PackedVector2Array([c + Vector2(x - 13, 22), c + Vector2(x - 8, 2), c + Vector2(x + 8, 2), c + Vector2(x + 13, 22)]), P if x < 0 else Ink.SUN)
		"runs": draw_arc(c, 21, 0, TAU, 32, P, 9, true); draw_colored_polygon(PackedVector2Array([c + Vector2(-26, 8), c + Vector2(12, -4), c + Vector2(6, -14), c + Vector2(28, -10), c + Vector2(18, 10), c + Vector2(15, 3), c + Vector2(-22, 16)]), L)
		"today": draw_rect(Rect2(c + Vector2(-22, -20), Vector2(44, 42)), L); draw_rect(Rect2(c + Vector2(-17, -8), Vector2(34, 25)), P); draw_rect(Rect2(c + Vector2(-17, -15), Vector2(34, 7)), Ink.RED); draw_polyline(PackedVector2Array([c + Vector2(-10, 4), c + Vector2(-2, 12), c + Vector2(12, -4)]), Ink.TEAL, 6)
		"medals": draw_colored_polygon(PackedVector2Array([c + Vector2(-17, -27), c + Vector2(-4, -27), c + Vector2(5, 0), c + Vector2(-7, 4)]), Ink.RED); draw_colored_polygon(PackedVector2Array([c + Vector2(17, -27), c + Vector2(4, -27), c + Vector2(-5, 0), c + Vector2(7, 4)]), Ink.TEAL); draw_circle(c + Vector2(0, 11), 17, L); draw_circle(c + Vector2(0, 11), 13, P); Ink.burst(self, c + Vector2(0, 11), 10, Ink.RED, 5, -PI * .5)
		"settings": for i in 8: ln.call(Vector2.from_angle(i * PI / 4) * 12, Vector2.from_angle(i * PI / 4) * 25, L, 9.0); draw_circle(c, 17, L); draw_circle(c, 7, fill)
	if badge > 0: var b := r.position + Vector2(68, 4); draw_circle(b, 14, L); draw_circle(b, 11, Ink.RED); Ink.text(self, b + Vector2(0, 7), str(badge), 18, P, true, 0, L, HORIZONTAL_ALIGNMENT_CENTER)

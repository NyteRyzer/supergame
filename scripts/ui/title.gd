class_name Title
extends Screen
## The cover of issue one, with the real city flying past underneath.

var ready_ := false
var progress := 0.0
var _t := 0.0
var _col: VBoxContainer
var _tip := randi() % 5
const TIPS := ["Rent comes out at midnight. Crime comes out whenever.", "Twenty dollars every time someone sees you fly without a mask.", "A street light is a bat. A bus is a bus.", "Ma and Pa charge nothing. The commute charges plenty.", "Louder scanner, longer head start: buy Party Line."]


func build() -> void:
	dim = 0.0; closable = false; mouse_filter = Control.MOUSE_FILTER_IGNORE; _col = Ink.col(12); add_child(_col); _col.visible = false; _col.custom_minimum_size.x = 300
	if Game.has_save(): _col.add_child(_b("Continue", close.bind("continue"), Ink.SUN))
	_col.add_child(_b("New life", _new, Ink.SUN if not Game.has_save() else Ink.PAPER)); _col.add_child(_b("Options", func() -> void: var o := OptionsPage.new(); Game.hud.open(o)))
	if not OS.has_feature("web"): _col.add_child(_b("Quit", func() -> void: get_tree().quit()))


func _b(t: String, f: Callable, k := Ink.PAPER) -> Button: var b := Ink.button(t, f, 28, k, true); b.custom_minimum_size = Vector2(300, 56); return b


func _new() -> void:
	if Game.has_save() and await Screen.ask("New life", "This replaces the life you have saved.", ["Start over", "Keep it"]) != 0: return
	close("new")


func loaded() -> void: ready_ = true; _col.visible = true; if Game.pad: Game.hud.focus_first(self)


func _process(dt: float) -> void:
	super(dt); _t += dt; _col.position = Vector2(64, size.y - _col.size.y - 54)
	if ready_ and Game.hero: var a := _t * .06 + 2.2; var c := Vector3(20, 96, -60); Game.hero.eye.cine = [c + Vector3(cos(a) * 330, 62 + sin(_t * .11) * 34, sin(a) * 330), c + Vector3(0, 24, 0)]


func _draw() -> void:
	if not ready_:
		draw_rect(Rect2(Vector2.ZERO, size), Color("f9c834")); var m := size * Vector2(.5, .62)
		for k in 26: var a := k * TAU / 26 + _t * .05; draw_colored_polygon(PackedVector2Array([m, m + Vector2.from_angle(a) * 1700, m + Vector2.from_angle(a + TAU / 52) * 1700]), Color("f2a02a"))
		for i in 15: var h := 90.0 + absf(sin(i * 2.4)) * 230.0; draw_rect(Rect2(i * size.x / 15, size.y - h, size.x / 15 + 1, h), Ink.NIGHT); for y in int(h / 26): if (i * 7 + y * 5) % 3 != 0: draw_rect(Rect2(i * size.x / 15 + 12 + (y % 2) * 24, size.y - h + 12 + y * 26, 11, 13), Ink.SUN)
		Ink.bar(self, Rect2(size.x * .5 - 210, size.y - 74, 420, 20), progress, Ink.RED); Ink.text(self, Vector2(size.x * .5, size.y - 92), TIPS[_tip], 21, Color("fffaf0"), false, 10, Ink.LINE, HORIZONTAL_ALIGNMENT_CENTER)
	else: draw_rect(Rect2(0, 0, size.x, size.y), Color(Ink.LINE, .08))
	var s := minf(size.x / 1280.0, 1.4); var o := Vector2(58, 60) * s
	draw_rect(Rect2(0, 0, size.x, 34), Ink.RED); Ink.text(self, Vector2(20, 26), "METRO CITY COMICS   ISSUE 1   FREE", 21, Color("fffaf0"), true); Ink.text(self, Vector2(size.x - 20, 26), "RENT DUE DAILY", 21, Color("fffaf0"), true, 0, Ink.LINE, HORIZONTAL_ALIGNMENT_RIGHT)
	Ink.text(self, o + Vector2(7, 137 * s), "HIGHRISE", int(170 * s), Ink.LINE, true, int(34 * s), Ink.LINE); Ink.text(self, o + Vector2(0, 130 * s), "HIGHRISE", int(170 * s), Ink.SUN if ready_ else Ink.RED, true, int(22 * s), Ink.LINE)
	Ink.panel(self, Rect2(o + Vector2(8, 158 * s), Vector2(372, 56) * s), Ink.RED if ready_ else Ink.PAPER, 8 * s, 4, 6); Ink.text(self, o + Vector2(28 * s, 200 * s), "DOUBLE LIFE", int(46 * s), Color("fffaf0") if ready_ else Ink.LINE, true)


class OptionsPage extends Screen:
	func build() -> void: Options.fill(make_card(560, 600, "Options", true))

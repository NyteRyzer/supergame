class_name TouchPad
extends Control
## On-screen controls for phones. Hidden while a controller is in use. Sizes, places and opacity are all adjustable.

# id: [action, x from the right edge, y from the bottom edge, radius, label, colour, when]  (x < 0 means from the left)
const BTNS := {
	"light": ["light", 120, 118, 50, "HIT", "f2703a", "hero"], "heavy": ["heavy", 226, 84, 38, "HEAVY", "d9342b", "hero"], "jump": ["jump", 78, 236, 40, "UP", "0f7f86", ""], "sink": ["sink", 168, 224, 32, "DOWN", "3a6fb0", "air"],
	"dodge": ["dodge", 262, 172, 34, "BOOST", "ffd23f", ""], "cast": ["cast", 334, 78, 36, "POWER", "8fdbe0", "hero"], "next": ["next_power", 392, 136, 23, "NEXT", "b9aebc", "hero"], "grab": ["grab", 236, 262, 34, "GRAB", "e0a03a", "near"], "block": ["block", 342, 158, 30, "GUARD", "b9aebc", "hero"],
	"fast": ["fast", -212, 200, 32, "FAST", "ffd23f", ""], "use": ["use", 330, 246, 40, "USE", "a6e06a", "use"], "sight": ["sight", 78, 330, 26, "X-RAY", "3a6fb0", "sight"],
	"suit": ["suit", 78, 400, 28, "SUIT", "0f5c63", ""], "mask": ["mask", 150, 372, 24, "MASK", "b9aebc", ""], "phone": ["phone", 60, -120, 28, "PHONE", "fbf3dd", ""], "menu": ["menu", 128, -110, 24, "MENU", "fbf3dd", ""]}
var stick := -1
var stick_at := Vector2.ZERO
var stick_to := Vector2.ZERO
var look := -1
var held := {}                # finger -> button
var latched := false          # FAST toggles


func _init() -> void: set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE


static func wanted() -> bool:
	match int(Game.opts.get("t_show", 0)):
		1: return true
		2: return false
	return Game.touch and not Game.pad


static func place(id: String, area: Vector2) -> Vector2:
	var b: Array = BTNS[id]; var o: Dictionary = Game.opts.get("t_pos", {}); var p: Vector2
	if o.has(id): p = Vector2(o[id][0], o[id][1]) * area
	else:
		var k := float(Game.opts.get("t_size", 1.0)); p = Vector2(area.x - b[1] * k if b[1] > 0 else -b[1] * k, area.y - b[2] * k if b[2] > 0 else -b[2] * k)
	if Game.opts.get("t_left", false): p.x = area.x - p.x
	return p


static func radius(id: String) -> float: return BTNS[id][3] * float(Game.opts.get("t_size", 1.0))


func shown(id: String) -> bool:
	var h := Game.hero; if h == null: return false
	match BTNS[id][6]:
		"hero": return h.suited or h.held != null or h.gripped != null or h.mode == Hero.FLY
		"air": return h.mode == Hero.FLY
		"near": return h.held != null or h.carrying != null or h.gripped != null or not h._near.is_empty()
		"use": return Game.hud.prompt != ""
		"sight": return Game.tier("sight") > 0
	return true


var _was: Array = []        # what the buttons looked like when last drawn


func _process(_dt: float) -> void:
	var on := wanted() and Game.playing and not Game.hud.modal and not Game.hud.hidden and Game.hud.slash.is_empty()
	if on != visible: visible = on; _drop_all()
	if not on: _was = []; return
	var o := Game.opts; var cd: float = Game.hero._cd.get(Game.hero.pick, 0.0); var now := [stick, stick_to if stick >= 0 else Vector2.ZERO, held.values(), latched, Game.hero.pick, snappedf(cd, .02), size, o.get("t_alpha", .72), o.get("t_size", 1.0), o.get("t_left", false)]
	for id: String in BTNS: now.append(shown(id))
	if now != _was: _was = now; queue_redraw()


func _drop_all() -> void:
	for f: int in held: Input.action_release(BTNS[held[f]][0])
	# Only what the thumbs were holding: a controller stick may already be pushed when these buttons hide.
	if stick >= 0:
		for a in ["left", "right", "fwd", "back"]: Input.action_release(a)
	if latched: Input.action_release("fast")
	held.clear(); stick = -1; look = -1; latched = false


func _input(e: InputEvent) -> void:
	if not visible: return
	if e is InputEventScreenTouch:
		if e.pressed: _down(e.index, e.position - global_position)
		else: _up(e.index)
	elif e is InputEventScreenDrag:
		if e.index == stick: stick_to = e.position - global_position; _steer()
		elif e.index == look: var s := float(Game.opts.get("t_sens", 1.0)); Game.hero.eye.look(e.relative.x * 1.7 * s, e.relative.y * 1.7 * s)


func _down(f: int, p: Vector2) -> void:
	for id: String in BTNS:
		if shown(id) and p.distance_to(place(id, size)) < radius(id) * 1.18:
			if id == "fast": latched = not latched; _send("fast", latched); return
			held[f] = id; _send(BTNS[id][0], true)
			if id == "light" or id == "heavy": look = f if look < 0 else look
			return
	var left := p.x < size.x * .42; if Game.opts.get("t_left", false): left = p.x > size.x * .58
	if left and stick < 0: stick = f; stick_at = p; stick_to = p
	elif look < 0: look = f


func _up(f: int) -> void:
	if held.has(f): _send(BTNS[held[f]][0], false); held.erase(f)
	if f == stick:
		stick = -1
		for a in ["left", "right", "fwd", "back"]: Input.action_release(a)
	if f == look: look = -1


## Sent as a real event, so menus hear it as well as the hero.
func _send(a: String, on: bool) -> void:
	var ev := InputEventAction.new(); ev.action = a; ev.pressed = on; ev.strength = 1.0 if on else 0.0; Input.parse_input_event(ev)
	if on: Game.rumble(.2, .0, .02)


func _steer() -> void:
	var d := (stick_to - stick_at) / (74.0 * float(Game.opts.get("t_size", 1.0)))
	if d.length() > 1.0: d = d.normalized()
	for q: Array in [["left", -d.x], ["right", d.x], ["fwd", -d.y], ["back", d.y]]:
		if q[1] > .12: Input.action_press(q[0], q[1])
		else: Input.action_release(q[0])


func _draw() -> void:
	var al := float(Game.opts.get("t_alpha", .72)); var k := float(Game.opts.get("t_size", 1.0))
	var c := stick_at if stick >= 0 else Vector2(118 * k if not Game.opts.get("t_left", false) else size.x - 118 * k, size.y - 122 * k)
	draw_arc(c, 74 * k, 0, TAU, 40, Color(Ink.LINE, al), 8, true); draw_arc(c, 74 * k, 0, TAU, 40, Color(Ink.PAPER, al), 4, true); var t := c + (stick_to - stick_at).limit_length(74 * k) if stick >= 0 else c
	draw_circle(t, 34 * k, Color(Ink.LINE, al)); draw_circle(t, 30 * k, Color(Ink.SUN, al))
	for id: String in BTNS: if shown(id): paint(self, id, place(id, size), radius(id), al, id in held.values() or (id == "fast" and latched))


static func paint(ci: CanvasItem, id: String, p: Vector2, r: float, al: float, down: bool) -> void:
	var b: Array = BTNS[id]; var f := Color(b[5]); var pick: String = Game.hero.pick if Game.hero else "wave"; var t: String = b[4]
	if id == "cast": t = {"wave": "SHOCK", "slam": "SLAM", "heat": "HEAT", "frost": "FROST", "whirl": "WHIRL", "flare": "FLARE"}[pick]
	ci.draw_circle(p + Vector2(0, 4 if not down else 0), r + 3, Color(Ink.LINE, al)); ci.draw_circle(p, r, Color(f.lightened(.3) if down else f, al)); var s := clampi(int(r * 1.5 / maxf(t.length() * .42, 1.6)), 11, 26); Ink.text(ci, p + Vector2(0, s * .36), t, s, Color(Ink.LINE if f.get_luminance() > .45 else Ink.PAPER, minf(al + .2, 1)), true, 0, Ink.LINE, HORIZONTAL_ALIGNMENT_CENTER)
	if id == "cast" and Game.hero and Game.hero._cd.get(pick, 0.0) > 0.0: ci.draw_arc(p, r - 3, -PI / 2, -PI / 2 + TAU * clampf(Game.hero._cd[pick] / 1.4, 0, 1), 24, Color(Ink.LINE, al), 6)


## Drag the buttons where your thumbs are.
class Editor extends Screen:
	var grabbed := ""

	func build() -> void:
		dim = .75; var r := Ink.row(14); r.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); r.position = Vector2(-250, 30); add_child(r); r.add_child(Ink.button("Done", close, 20, Ink.SUN, true)); r.add_child(Ink.button("Put them all back", func() -> void: Game.opts["t_pos"] = {}; Game.save_opts(), 18)); r.add_child(Ink.label("Drag buttons where you want them", 20, false, Ink.PAPER))

	# Drawn over the same part of the screen the buttons use, which on some phones is not all of it.
	func _pad() -> Rect2: return (Game.hud.touch as TouchPad).get_global_rect()

	func _gui_input(e: InputEvent) -> void:
		var o := _pad()
		if e is InputEventMouseButton or e is InputEventScreenTouch:
			if e.pressed: for id: String in BTNS: if (e.position - o.position).distance_to(TouchPad.place(id, o.size)) < TouchPad.radius(id) * 1.2: grabbed = id
			if not e.pressed: grabbed = ""; Game.save_opts()
		elif (e is InputEventMouseMotion or e is InputEventScreenDrag) and grabbed != "":
			if not Game.opts.has("t_pos"): Game.opts["t_pos"] = {}
			var x: float = (e.position.x - o.position.x) / o.size.x; if Game.opts.get("t_left", false): x = 1.0 - x
			Game.opts["t_pos"][grabbed] = [clampf(x, .03, .97), clampf((e.position.y - o.position.y) / o.size.y, .05, .95)]

	func _draw() -> void:
		super(); var o := _pad(); for id: String in BTNS: TouchPad.paint(self, id, o.position + TouchPad.place(id, o.size), TouchPad.radius(id), 1.0, id == grabbed)

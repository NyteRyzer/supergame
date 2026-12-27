class_name Pacer
## Keeps the picture moving. When frames come late it draws the city a little less sharp, a step at a time, and sharpens
## it again when there is room. If that does not help, the processor is what is busy: the sharpness comes back and the
## graphics setting goes down instead.

const STEPS := [1.0, .88, .77, .67, .58]
const SPAN := .7                # seconds looked at together

static var at := 0              # how many steps down
static var _n := 0
static var _sum := 0.0
static var _over := 0
static var _calm := 0.0
static var _wait := 15.0        # how long all must be well before it tries a sharper picture
static var _trial := 0.0
static var _first := 0.0        # seconds a frame when it began to step down, and from where
static var _from := 0
static var _bound := 0.0        # the processor is the limit: leave the sharpness alone this long
static var _last := 0


static func reset() -> void: at = 0; _n = 0; _sum = 0.0; _over = 0; _calm = 0.0; _wait = 15.0; _trial = 0.0; _first = 0.0; _from = 0; _bound = 0.0


## The speed the screen shows, and the speed we ask for: a whole fraction of it, or every second or third frame would stay up longer than its neighbours.
static func rate(screen: float, wish: int) -> int:
	if wish <= 0: return 0
	if screen < 20.0: return wish
	return roundi(screen / maxf(floorf(screen / wish + .3), 1.0))


static func screen() -> float: return DisplayServer.screen_get_refresh_rate() if DisplayServer.get_name() != "headless" else 60.0


## Seconds a frame may take.
static func goal() -> float:
	var s := screen(); var w := rate(s, int(Game.opts.get("fps", 0))); if s < 20.0: s = 60.0
	return 1.0 / minf(minf(s, float(w)) if w > 0 else s, 60.0)


## How much of the screen's own sharpness to draw with.
static func sharpness(q: int, high: float, phone: bool) -> float:
	var most: float = ([600.0, 800.0, 1080.0] if phone else [900.0, 1440.0, 1e6])[q]
	return clampf(minf([.62, .82, 1.0][q], most / maxf(high, 1.0)) * STEPS[at if Game.opts.get("dyn", true) else 0], clampf(400.0 / maxf(high, 1.0), .36, .62), 1.0)      # never so few lines that faces go


static func step() -> void:
	var now := Time.get_ticks_usec(); var dt := (now - _last) * 1e-6; _last = now
	if Game.quiet or dt > .25 or not DisplayServer.window_can_draw(): _n = 0; _sum = 0.0; return      # loading, or nobody is looking
	match frame(dt, goal()):
		"sharp": Options.apply_scale(); Game.opts["sharp"] = at
		"lower": Game.opts.quality = int(Game.opts.quality) - 1; Options.apply(); Game.save_opts(); Game.say("Graphics turned down to keep things smooth.")


## Takes one frame's time and says what to change, if anything.
static func frame(dt: float, want: float) -> String:
	_n += 1; _sum += dt; if _sum < SPAN: return ""
	var a := _sum / _n; _n = 0; _sum = 0.0; _bound = maxf(_bound - SPAN, 0.0); _trial = maxf(_trial - SPAN, 0.0); var dyn: bool = Game.opts.get("dyn", true)
	if a < want * 1.10:
		_over = 0; _calm += SPAN; if _calm > 4.0: _first = 0.0
		if at > 0 and _calm >= _wait and dyn: at -= 1; _calm = 0.0; _trial = 5.0; return "sharp"
		return ""
	_calm = 0.0; _over += 1
	if _trial > 0.0: _trial = 0.0; _wait = minf(_wait * 2.0, 300.0); at = mini(at + 1, STEPS.size() - 1); _over = 0; return "sharp"      # that was too much to ask
	if _over < 2: return ""
	if dyn and _bound <= 0.0 and at < STEPS.size() - 1:
		if _first == 0.0: _first = a; _from = at
		at = mini(at + (2 if a > want * 1.8 else 1), STEPS.size() - 1); _over = 1; return "sharp"
	if _first > 0.0 and a > _first * .92: at = _from; _bound = 60.0; _first = 0.0; _over = 1; return "sharp"      # a blurrier picture did not make it any quicker
	_first = 0.0
	if a > want * 1.25 and Game.opts.get("auto_q", true) and int(Game.opts.quality) > 0 and _over >= 3: _over = 0; _bound = 0.0; return "lower"
	return ""

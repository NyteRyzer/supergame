class_name Style
extends Node
## Keeps the run of hits: names it, pays for it, and sets off Overdrive when it gets silly.

const RANKS := [[5, "SOLID", "fff3dc"], [10, "SUPER", "ffd23f"], [18, "SPECTACULAR", "ff9a2a"], [28, "SENSATIONAL", "ff6a4a"], [40, "LEGENDARY", "c88ad0"]]
const HOLD := 3.2             # seconds before a run goes cold
const ODDS := 20              # hits in one run that set off Overdrive
var n := 0
var t := 0.0
var over := 0.0               # seconds of Overdrive left
var _to_over := 0             # hits since the last one


static func rank_of(hits: int) -> int:
	var r := -1
	for i in RANKS.size(): if hits >= RANKS[i][0]: r = i
	return r


## What a finished run is worth: a couple of dollars a hit, with a ceiling.
static func bonus(hits: int) -> int: return 0 if hits < 5 else mini(int(roundf(hits * 1.5 / 5.0)) * 5, 75)


func hit(times := 1) -> void:
	var was := rank_of(n); n += times; t = HOLD; var now := rank_of(n)
	if over <= 0.0: _to_over += times
	if was < 2 and now >= 2: Game.bump("spectacular")
	if now > was:
		Sfx.play("level" if now > 1 else "tick"); if n > int(Game.s.log.get("best_run", 0)): Game.s.log["best_run"] = n
	if _to_over >= ODDS and over <= 0.0: overdrive()


func overdrive() -> void:
	over = 8.0; _to_over = 0; var h := Game.hero; h.charge = Rules.bal().hero.load_max; Game.bump("overdrives"); Sfx.play("change")
	if Game.hud: Game.hud.banner = "Overdrive!"; Game.hud.banner_t = 0.0
	Game.fx.quake(h.global_position, 6.0, ["f2703a", "ffd23f", "fff8d8"], false); Game.fx.bubble(h.chest(), 7.0, "ffd23f", .5); Game.fx.facing(Fx.LINES, h.chest(), 6.0, ["ffd23f", "fffaf0"], .45, true, 0.0); h.shake(.5); Game.rumble(.6, .8, .4)


func _process(dt: float) -> void:
	if get_tree().paused: return
	over = maxf(over - dt, 0.0)
	if n == 0: return
	t -= dt
	if t <= 0.0: bank()


## The run is over: pay for it if it happened on the job.
func bank() -> void:
	var c := bonus(n); var r := rank_of(n); n = 0; _to_over = 0
	if c > 0 and Game.playing and Game.hero.suited and (paid_until > Time.get_ticks_msec() or (Game.director.now != null and Game.director.now.arrived)): Game.pay(c, "Style: " + (RANKS[r][1] as String).capitalize())


var paid_until := 0           # the job may end a moment before the run does

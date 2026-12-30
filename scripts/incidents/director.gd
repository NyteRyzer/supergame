class_name Director
extends Node3D
## Decides when the city needs somebody, puts the call out on the scanner, and pays up afterwards.

signal called(i: Incident)
signal arrived(i: Incident)
signal settled(i: Incident, ok: bool, result: Dictionary)

var now: Incident
var next := 22.0
var recent: Array = []
var enabled := true
var tracking := true


func _physics_process(dt: float) -> void:
	if not Game.playing or get_tree().paused: return
	if now:
		now.run(dt); return
	if Net.guest() or not enabled or (Game.s.tut < 4 and Game.s.path != "hero") or Game.hero.indoors or Game.hero.mode == Hero.KO: return
	var x := Game.hero.global_position.x
	if x < -1500.0 and x > Plan.TOWN.x + 420.0: return       # nothing goes wrong on the open road
	next -= dt * (1.0 if x > -1500.0 else .5)                 # and not much does in Tamarack
	if next <= 0.0:
		if x < -1500.0: call_out("mugging", _in_town())
		elif Game.s.tut < 4: call_out("mugging", Plan.sidewalk_near(Game.hero.global_position + Vector3(120, 0, 90)))      # the first one is close by and simple
		else: call_out(Rules.pick_incident(randf(), recent, int(Game.s.saves)))


## The nearest open bit of street or main road.
static func street(p: Vector3) -> Vector3:
	return Vector3(clampf(p.x, Plan.TOWN.x - 150.0, Plan.TOWN.x + 150.0), 0, Plan.TOWN.z) if p.x < -1500.0 else Plan.road_near(p)[0]


## Somewhere along the main street out west.
static func _in_town() -> Vector3:
	var p := Vector3(Plan.TOWN.x + randf_range(-120, 120), 0, Plan.TOWN.z + [-9.0, 9.0][randi() % 2]); p.y = Plan.ground(p.x, p.z); return p


static func _make(kind: String) -> Incident:
	match kind:
		"getaway", "bus": return Chase.new()
		"fire": return Blaze.new()
		"scaffold": return ScaffoldFall.new()
		"airliner": return Airliner.new()
		"meteor": return Meteor.new()
		"train": return RunawayTrain.new()
		"bomb": return Bomb.new()
		"raid1", "raid2", "raid3": return Raid.new()
	return Crooks.new()


## Drops whatever is going on, without a result.
func drop() -> void:
	if now == null: return
	now.over = true; now.wrap(); settled.emit(now, false, {"there": false}); now = null


## A call that belongs to the host of a shared city.
func mirror(kind: String, p: Vector3, _sd: int, limit: float) -> void:
	drop(); var i := Mirror.new(); i.kind = kind; i.pos = p; i.limit = limit; i.time = limit; add_child(i); now = i; tracking = true; called.emit(i); Sfx.play("scanner")


func call_out(kind: String, at := Vector3.INF) -> Incident:
	if Net.guest(): return null
	if Net.hosting() and not kind.begins_with("raid") and not kind in ["mugging", "robbery", "machine", "jets"]: kind = ["mugging", "robbery", "machine", "jets"][randi() % 4]
	var i := _make(kind); i.kind = kind
	i.pos = at if at != Vector3.INF else Vector3(-88, Plan.CURB, 34.6) if kind == "robbery" and randf() < .6 else Incident.spot()
	i.limit = float(Rules.bal().incidents[kind].time) * Game.hard("clock") + (Game.stat("hear", "head") if Game.tier("hear") > 0 else 0.0) + Game.hero.global_position.distance_to(i.pos) * .02
	i.time = i.limit; add_child(i); now = i
	i.begin()
	if i.time <= .02: i.queue_free(); now = null; next = 1.0; return null      # nowhere suitable for this one
	if not kind.begins_with("raid"): recent.append(kind)
	if recent.size() > 3: recent.pop_front()
	tracking = Game.s.path == "hero" or Game.hero.suited or Game.s.tut < 4
	called.emit(i); Sfx.play("scanner"); Net.called(i, 0)
	return i


func settle(i: Incident, ok: bool) -> void:
	Net.settled(ok, i.saved)
	now = null; next = randf_range(26.0, 48.0)
	var grade := Rules.incident_grade(float(i.saved) / maxf(i.total, 1), i.time / i.limit, i.hits / 90.0) if ok else 0.0
	var cash := 0; var xp := 0
	var there := i.arrived
	if ok and there:
		cash = int(Rules.bounty(i.kind, grade, Game.s.path) * Game.hard("pay")); xp = int(Rules.bal().incidents[i.kind].xp * (.6 + .5 * grade))
		if Game.hero.suited or Game.hero.masked: Game.s.rep += int(4 + grade * 6)
		else: cash = int(cash * .5)
		Favours.famous(25 + int(grade * 35.0)); Game.s.saves += 1; Game.pay(cash, i.title() + (" stopped" if i is Crooks or i is Chase else ": everyone safe")); Game.gain("hero", xp)
		Game.crowd.wow(Game.hero.global_position, 60.0); Sfx.play("win"); Game.story(i.kind, i.saved, grade, Plan.corner(i.pos))
	elif there: Game.s.rep = maxi(Game.s.rep - 2, 0); Sfx.play("lose")
	i.wrap()
	if ok and i is Raid and not Net.guest(): Story.won(int(i.kind.right(1)))
	if ok and Game.s.tut == 2: Goals.first_save(); next = 45.0
	elif Game.s.tut == 2: next = 9999.0; get_tree().create_timer(6.0).timeout.connect(func() -> void: if Game.playing and now == null: call_out("mugging", Plan.sidewalk_near(Game.hero.global_position + Vector3(120, 0, 90))))
	settled.emit(i, ok, {"grade": grade, "letter": Rules.letter(grade) if ok else "F", "cash": cash, "xp": xp, "there": there})
	Game.save()


# the hero, traffic and thrown things report in here
func grab_point(p: Vector3) -> Dictionary: return now.grab_point(p) if now else {}
func grabbed(t: Dictionary) -> void: if now: now.grabbed(t)
func delivered(w: Node3D, p: Vector3) -> void:
	if w is Critter: return
	if now: now.delivered(w, p)
	else: (w as Person).free = true
func gust(o: Vector3, f: Vector3, r: float) -> void: if now: now.gust(o, f, r)
func chill(o: Vector3, f: Vector3, r: float, n: float) -> void: if now: now.chill(o, f, r, n)
func heat(p: Vector3, dt: float) -> void: if now: now.heat(p, dt)
func vehicle_stopped(c: Car) -> void: if now: now.vehicle_stopped(c)
func vehicle_gone(c: Car) -> void: if now: now.vehicle_gone(c)
func holding() -> bool: return now != null and now.holding()

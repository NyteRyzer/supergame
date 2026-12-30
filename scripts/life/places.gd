class_name Places
extends Node3D
## Doors, desks, buses and people: works out what the use button does here, and does it.

var room: Room
var spot := {}
var outdoors := {}            # id -> Person, named people out in the open
var busy := false
var races: Races
var fav: Favours
var first: FirstFlight
var scoop: Scoop
var _t := 0.0


func _ready() -> void:
	races = Races.new(); add_child(races); fav = Favours.new(); add_child(fav); first = FirstFlight.new(); add_child(first); scoop = Scoop.new(); add_child(scoop)
	Game.knocked.connect(_knocked)
	Game.day_started.connect(_new_day)


func _physics_process(dt: float) -> void:
	if not Game.playing or Game.hud == null: return
	var h := Game.hero; var hud := Game.hud; _t -= dt
	if busy or hud.modal: hud.prompt = ""; return
	if _t < 0.0:
		_t = .1; spot = room.nearest(h.global_position) if room else _outside(h)
		if not room: _named(h); _sights(h)
	hud.prompt = spot.get("label", "") if h.mode == Hero.WALK and h.held == null and h.carrying == null else ""
	if hud.prompt != "" and Input.is_action_just_pressed("use") and not h.busy(): _use(spot.id)


func _outside(h: Hero) -> Dictionary:
	var p := h.global_position; var s := Game.s
	if h.mode != Hero.WALK: return {}
	if Scoop.can_shoot(h): return {"label": "Take the photo" if not s.job.has("score") else "Try for a better photo (best %d)" % int(s.job.score * 100), "id": "photo"}      # a rooftop is as good as the street
	if absf(p.y - Plan.ground(p.x, p.z)) > 3.0: return {}
	for id: String in outdoors:
		var w: Person = outdoors[id]
		if w.global_position.distance_to(p) < 2.6: return {"label": "Talk to " + (Folk.ALL[id].name as String), "id": "talk:" + id}
	for id: String in Plan.PLACES:
		var q: Vector3 = Plan.PLACES[id].pos
		if Vector2(p.x - q.x, p.z - q.z).length() > 4.2: continue
		var nm: String = Plan.PLACES[id].name
		match id:
			"bus_city", "bus_town": return {"label": "Take the bus to %s, $%d" % ["Tamarack" if id == "bus_city" else "Metro City", int(Rules.bal().bus.fare)], "id": id}
			"hospital": return {"label": "Get patched up, $15", "id": "hospital"}
			"precinct": return {"label": "Ask dispatch who needs help", "id": "precinct"}
			"bank": return {"label": "Use the cash machine", "id": "bank"}
		if Plan.PLACES[id].room == "home" and s.home != id: return {"label": "See the place: %s" % nm, "id": "view:" + id}
		return {"label": "Enter " + nm, "id": "enter:" + id}
	var small := fav.near(p); if not small.is_empty(): return small
	return races.near(p)


func _use(id: String) -> void:
	var a := id.split(":"); Sfx.play("use")
	match a[0]:
		"enter": enter(a[1])
		"exit": leave()
		"roof": leave(true)
		"view": _view_home(a[1])
		"talk": _talk(a[1])
		"race": races.start(int(a[1]))
		"food", "sign": fav.use(a[0], int(a[1]))
		"bus_city", "bus_town": _bus(a[0])
		"photo": _photo()
		"hospital": if _spend(15, "St. Brigid's clinic"): Game.hero.hp = Game.hero.max_hp(); Game.say("Patched up. They did not ask about the cape.", "good")
		"precinct":
			if Game.director.now: Game.say("Dispatch: %s at %s. Go!" % [Game.director.now.title(), Plan.corner(Game.director.now.pos)])
			else: Game.director.next = minf(Game.director.next, 2.0); Game.say("Dispatch is patching a call through.")
		"bank": Screen.ask("First Metro Bank", "Balance: %s. Rent of %s comes out at midnight." % [Ink.money(Game.s.money), Ink.money(Rules.rent(Game.s.home))], ["Thanks"])
		"coffee": if _spend(4, "Coffee"): Game.hero.charge = 100.0; Game.say("Newsroom coffee. Your Load is full and your hands are shaking.", "good")
		"headline": _headline()
		"class": _class()
		"desk": _desk()
		"sleep": _sleep()
		"eat": _eat()
		"wardrobe": Game.hud.open(SuitShop.new())
		"shop": var s := SuitShop.new(); s.shop = true; Game.hud.open(s)
		"repair": _repair()


func _spend(n: int, why: String) -> bool:
	if Game.s.money < n: Game.say("You need %s for that." % Ink.money(n), "bad"); return false
	Game.pay(-n, why); return true


# ------------------------------------------------------------------ doors
func enter(id: String) -> void:
	if busy: return
	var h := Game.hero
	if h.suited and Plan.PLACES[id].room != "tailor":
		var here := Game.crowd.witness(h.chest())
		if here: Game.crowd.gasp(here)
		h.change(); Game.say("You change in the alley first.")
	busy = true; h.frozen = true; Sfx.play("door")
	await Game.hud.fade_through(func() -> void:
		_build(id); h.global_position = Room.BASE + room.door + Vector3(0, 0, -1.2); h.yaw = 0.0; h.rotation.y = 0.0; h.eye.yaw = 0.0; h.eye.pitch = -.2; h.velocity = Vector3.ZERO; h.eye.snap(), Plan.PLACES[id].name)
	h.frozen = false; busy = false; Goals.reached(id)


func _build(id: String) -> void:
	if room: room.queue_free()
	room = Room.make(id); add_child(room); Game.hero.indoors = true; Game.hero.room = room; Game.hero.mode = Hero.WALK; Game.hero.beam = ""; Game.world.set_inside(true); Game.traffic.visible = false; _clear_named()


func leave(roof := false) -> void:
	if busy or room == null: return
	var id := room.place; var h := Game.hero; busy = true; h.frozen = true; Sfx.play("door")
	await Game.hud.fade_through(func() -> void:
		_unroom(); var q: Vector3 = Plan.PLACES[id].pos; h.global_position = Vector3(q.x, Plan.ground(q.x, q.z + 1.6) + .1, q.z + 1.6)
		if roof: h.global_position = roof_of(Plan.block_center(Plan.block_at(q)))
		h.yaw = PI; h.rotation.y = PI; h.eye.yaw = PI; h.eye.pitch = -.12; h.velocity = Vector3.ZERO; h.eye.snap())
	h.frozen = false; busy = false; Goals.left(id)


static func roof_of(p: Vector3) -> Vector3:
	var hit := Game.world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(5, 600, 5), p + Vector3(5, 0, 5), 1))
	return hit.position + Vector3(0, .1, 0) if not hit.is_empty() else p + Vector3(0, 1, 40)


func _unroom() -> void:
	if room: room.queue_free(); room = null
	Game.hero.indoors = false; Game.hero.room = null; Game.hero.pose_hint = ""; Game.world.set_inside(false); Game.traffic.visible = true; spot = {}


## Where you are, kept with the save, so tomorrow starts where tonight stopped.
func remember() -> void:
	var h := Game.hero; if busy or h.mode == Hero.KO or h.frozen and room == null: return
	var p := h.global_position; var down: bool = h.mode == Hero.WALK and h.is_on_floor(); Game.s.at = {"room": room.place if room else "", "x": snappedf(p.x, .01), "y": snappedf(p.y, .01), "z": snappedf(p.z, .01), "yaw": snappedf(h.yaw, .01), "down": down, "suited": h.suited, "masked": h.masked}


## Loading a save: the same room, the same roof, or the nearest pavement to wherever you were flying.
func resume() -> void:
	var a: Dictionary = Game.s.get("at", {}); var h := Game.hero
	if a.is_empty() or String(a.room) == String(Game.s.home): wake_at_home(); return
	if a.room != "" and Plan.PLACES.has(a.room): _build(a.room); h.global_position = room.keep_in(Room.BASE + room.door + Vector3(0, 0, -1.4)); h.yaw = 0.0; h.rotation.y = 0.0; h.eye.yaw = 0.0; h.eye.pitch = -.12; h.velocity = Vector3.ZERO; h.eye.snap(); return
	var p := Vector3(a.x, a.y, a.z)
	if not a.down: var c := Plan.block_center(Plan.block_at(p)); if absf(p.x) < (Plan.NX + 1) * Plan.PITCH and absf(p.z) < (Plan.NZ + 1) * Plan.PITCH: c.x = clampf(c.x, -Plan.NX * Plan.PITCH, Plan.NX * Plan.PITCH) - (Plan.PITCH if Plan.block_at(p).x == Plan.RIVER else 0.0); c.z = clampf(c.z, -Plan.NZ * Plan.PITCH, Plan.NZ * Plan.PITCH); p = Vector3(c.x + Plan.WALK, Plan.CURB, c.z + 2.0)      # you were in the air: the pavement below
	if not a.down: p.y = Plan.ground(p.x, p.z)
	h.suited = a.suited; h.masked = a.masked; h.redress(); h.global_position = p + Vector3(0, .15, 0); h.yaw = a.yaw; h.rotation.y = h.yaw; h.eye.yaw = h.yaw; h.eye.pitch = -.12; h.velocity = Vector3.ZERO; h.eye.snap()


## Used by loading a save and by knockouts: straight home, no walking.
func wake_at_home() -> void:
	_build(Game.s.home); var b: Dictionary = room.spots.filter(func(q: Dictionary) -> bool: return q.id == "sleep")[0]
	var h := Game.hero; h.global_position = room.keep_in(Room.BASE + b.p); h.yaw = 0.0; h.rotation.y = 0.0; h.eye.yaw = -.5; h.eye.pitch = -.2; h.velocity = Vector3.ZERO; h.eye.snap()


# ------------------------------------------------------------------ people
func _named(h: Hero) -> void:
	for id: String in Folk.ALL:
		var at := Folk.now(id, Game.s.hour); var near: bool = not at.is_empty() and at[0] == "out" and at[2].distance_to(h.global_position) < 130.0
		if near and not outdoors.has(id):
			var w := Person.new(); add_child(w); w.dress(Folk.ALL[id].look); w.free = false; var p: Vector3 = at[2]; w.global_position = Vector3(p.x, Plan.ground(p.x, p.z), p.z); w.yaw = deg_to_rad(at[3]); w.rotation.y = w.yaw; w.state = at[1]; w.set_meta("home", at[1]); outdoors[id] = w
		elif not near and outdoors.has(id): outdoors[id].queue_free(); outdoors.erase(id)


func _clear_named() -> void:
	for id: String in outdoors: outdoors[id].queue_free()
	outdoors.clear()


func _process(dt: float) -> void:
	for id: String in outdoors: var w: Person = outdoors[id]; w.t += dt; w.animate(dt, 0.0)


func _talk(id: String) -> void:
	var w: Person = room.people.get(id) if room else outdoors.get(id); var f: Dictionary = Folk.ALL[id]; if w == null: return
	var was := w.state; if not was in ["sit", "type"]: w.state = "talk"; w.t = 0.0
	Game.hero.pose_hint = "talk"
	var d := Game.hero.global_position - w.global_position; w.yaw = atan2(-d.x, -d.z); w.rotation.y = w.yaw
	_close_up(w)
	if id == "odette" and Game.s.path == "star" and room and _errand(): await _assignment()
	elif id in ["june", "walt"] and Game.s.log.get("allowance", 0) != Game.s.day and Game.s.money < 60: Game.s.log["allowance"] = Game.s.day; await Screen.ask(f.name, "You look thin. Here, take this. No, take it.", ["Thank you"]); Game.pay(40, "From home")
	else:
		await Friends.chat(id)
		if id == "walt" and Friends.perk("walt") > 0 and Game.wear() > .01: Game.set_wear(Game.wear() - .12 * Friends.perk("walt")); Game.hero.set_wear(Game.wear()); Sfx.play("sew"); Game.say("Pa put a few stitches in the suit while you talked.", "good")
	_wide(w); Game.hero.pose_hint = ""


## Does the editor have something for you, or is there time to talk?
func _errand() -> bool: var s := Game.s; return s.job.is_empty() and s.shift_day != s.day or s.job.has("score") or s.tut < 4


## Cuts to whoever is talking: from your side if it can, from wherever the face can be seen if not.
func _close_up(w: Person) -> void:
	var h := Game.hero; var seated: bool = w.state in ["sit", "type"]; var head := w.global_position + Vector3(0, 1.62 - .44 * float(seated), 0); var to := h.global_position - w.global_position; var mine := 1.0 if angle_difference(w.yaw, atan2(-to.x, -to.z)) >= 0.0 else -1.0
	var sp := get_world_3d().direct_space_state; var best := head + w.fwd() * 1.3
	for a: float in ([48.0, -48.0, 66.0, -66.0, 84.0, -84.0, 30.0, -30.0] if seated else [22.0, -22.0, 48.0, -48.0, 75.0, -75.0]):
		var d := Vector3(0, 0, -1).rotated(Vector3.UP, w.yaw + deg_to_rad(a * mine)); var at := head + d * 1.35 + Vector3(0, .16, 0); var clear := true
		for o: float in [-.22, 0.0, .22]: if not sp.intersect_ray(PhysicsRayQueryParameters3D.create(head + d * .30 + d.cross(Vector3.UP) * o - Vector3(0, .1, 0), at + d * .1, 1)).is_empty(): clear = false
		if clear: best = at; break
	h.eye.cine = [best, head - Vector3(0, .17, 0), 36.0]; h.tilt.visible = false; w.mood = "happy"; w.gaze = best


func _wide(w: Person) -> void: Game.hero.eye.cine = []; Game.hero.tilt.visible = true; Game.hero.eye.snap(); w.mood = ""; w.gaze = Vector3.INF


# ------------------------------------------------------------------ the Daily Star
func _assignment() -> void:
	var s := Game.s; var j: Dictionary = s.job
	if s.shift_day == s.day: await Screen.ask("Odette Marsh", "Tonight's edition is locked. Go home. Sleep. Whatever it is you do.", ["Good night, chief"]); return
	if j.has("score"): await Screen.ask("Odette Marsh", "That's the shot? Good. Now I need a headline. Your desk, by five.", ["On it"]); return
	if not j.is_empty(): await Screen.ask("Odette Marsh", "You're still here? I need a photo of %s." % j.place, ["Going"]); return
	var own: Dictionary = {}
	for f: Dictionary in s.fronts: if f.day >= s.day - 1 and not f.get("used", false): own = f; break
	var names := Plan.SIGHTS.keys().filter(func(n: String) -> bool: return Plan.SIGHTS[n].x > -925 and n != "Lantern Island")
	if not own.is_empty():
		own["used"] = true; var it: Dictionary = Rules.bal().incidents[own.kind]; var p := Plan.sidewalk_near(Vector3(randf_range(-260, 260), 0, randf_range(-260, 260)))
		Scoop.send(s, own.kind, own.where, p)
		var r := await Screen.ask("Odette Marsh", "%s, and that caped flier in the middle of it, at %s. I want the scene on my desk. You always seem to be close by. Funny, that." % [it.name, own.where], ["Lucky, I guess"])
		if r < -1: return
	else:
		var n: String = names[(s.day * 3) % names.size()]; Scoop.send(s, "sight", n)
		await Screen.ask("Odette Marsh", "Slow news morning. Get me %s, and make people want to go there. Photo first, headline after. Deadline's five." % n, ["On my way, chief"])
	Goals.reached("assignment")


func _photo() -> void:
	var h := Game.hero; var j: Dictionary = Game.s.job
	if h.suited: Game.say("You can't file photos in a cape. Change first (%s)." % Game.key("suit"), "bad"); return
	var q := Scoop.subject(); var g := Games.Photo.new(); g.what = j.place; g.c = q[0]; g.r = q[1]; var r := await Games.run(g)
	if r <= 0.0: return
	var had: float = j.get("score", -1.0); if r <= had: Game.say("Not as good as the one you have.", "bad"); return
	j["score"] = r; var n := int(r * 100)
	Game.say(["That's a front page: %d out of 100. Back to the desk.", "Got the shot: %d out of 100. Back to the desk, or try for a better one.", "%d out of 100. Odette has seen better. Try again, or take it back to the desk."][0 if r > .85 else 1 if r > .5 else 2] % n, "good" if r > .5 else "bad"); Goals.reached("photo"); Game.save()


func _headline() -> void:
	var s := Game.s; var h := Game.hero
	if s.path != "star": await Screen.ask("", "This desk belongs to a reporter. You could be one: switch paths from the Work app on your phone.", ["Okay"]); return
	if not s.job.has("score"): Game.say("You need a photo to run with it. Talk to Odette for the assignment.", "bad"); return
	h.frozen = true; h.global_position = Room.BASE + Vector3(-5.8, 0, 3.05); h.yaw = 0.0; h.rotation.y = 0.0; h.pose_hint = "type"
	var g := Games.Headline.new(); g.kind = s.job.story; g.place = s.job.place; g.lead = "Your photo scored %d. Now the headline: pick the words that tell what really happened at %s." % [int(s.job.score * 100), s.job.place]
	var r := await Games.run(g); h.pose_hint = ""; h.frozen = false
	var late: bool = s.hour > Rules.bal().star.deadline; var pay := Friends.shift(int(Rules.shift_pay(s.job.score, r, s.hour) * Rules.trust_factor(s.trust))); s.trust = clampf(s.trust + (6.0 if r > .8 and not late else 2.0 if not late else -4.0), 0, 100)
	var mark: float = float(s.job.score) * .5 + r * .5; var top := mark >= .55 and not late; var cap: String = s.job.place; var photo: float = s.job.score
	Game.pay(pay, "Daily Star shift"); Game.gain("civ", int(60 + 60 * r)); s.shift_day = s.day; s.job = {}; Game.skip(1.5)
	var p := Paper.new(); p.day = s.day + 1; p.headline = g.words(); p.page = 1 if top else 9; p.caption = "%s, by %s." % [cap, s.name]; p.stamp = "FRONT PAGE!" if mark > .85 and top else ""; p.with_photo(Scoop.texture()); await Paper.present(p)
	await Screen.ask("Odette Marsh", "It's late, but it's printed. Page nine. Next to the crossword." if late else "FRONT PAGE! Look at it. That's a newspaper." if mark > .85 else "The headline sings. The photo hums. Front page, just." if top and photo < r else "Lovely picture. I fixed your verbs. Front page." if top else "It ran on page nine, next to the crossword. Tomorrow, get closer.", ["Thanks, chief"]); Goals.reached("work"); Game.save()


# ------------------------------------------------------------------ Metro University
func _class() -> void:
	var s := Game.s; var b: Dictionary = Rules.bal().college; var h := Game.hero
	if s.path != "college": await Screen.ask("Prof. Linus Okafor", "Visitors may sit in, but the quiz is for students. Enroll from the Work app on your phone.", ["Another time"]); return
	if s.class_done == s.day: Game.say("Class is done for today. Homework is due at your desk at home."); return
	if s.hour < b.open or s.hour > b.close - .5: Game.say("Classes run from 8 AM to 5:30 PM.", "bad"); return
	h.frozen = true; h.global_position = Room.BASE + Vector3(-1.5, 0, .05); h.yaw = 0.0; h.rotation.y = 0.0; h.pose_hint = "sit"
	var exam: bool = (s.marks.size() + 1) % int(b.exam_every) == 0; var g := Games.Quiz.new(); g.name_ = "Exam: structures and forces" if exam else "Today's quiz"; g.secs = 20.0 + Friends.quiz_time(); g.questions = Lessons.set_of(6 if exam else int(b.quiz_len), exam)
	var r := await Games.run(g); h.pose_hint = ""; h.frozen = false; s.marks.append(r); s.class_done = s.day; s.hw_due = true; Game.gain("civ", int(50 + 70 * r)); Game.skip(2.0)
	await Screen.ask("Prof. Linus Okafor", "%d percent. %s Homework is due tonight." % [int(r * 100), "Excellent." if r > .9 else "Respectable." if r > .6 else "We all have busy nights."], ["Yes, professor"]); Goals.reached("work"); Game.save()


func _desk() -> void:
	var s := Game.s
	if not s.hw_due: await Screen.ask("Your desk", "A lamp, a mug, and a cork board with %d of %d postcards." % [s.cards.size(), Plan.SIGHTS.size()], ["Nice view"]); return
	Game.hero.frozen = true; var g := Games.Quiz.new(); g.name_ = "Homework"; g.secs = 30.0 + Friends.quiz_time(); g.questions = Lessons.set_of(3); var r := await Games.run(g); Game.hero.frozen = false
	s.hw_due = false; if not s.marks.is_empty(): s.marks[-1] = minf(float(s.marks[-1]) + r * Friends.homework(), 1.0)
	Game.gain("civ", int(40 * r)); Game.skip(.75); Game.say("Homework handed in. GPA %.1f, stipend %s a day." % [Rules.gpa(s.marks.slice(-8)), Ink.money(Rules.stipend(s.marks))], "good"); Game.save()


# ------------------------------------------------------------------ home
func _sleep() -> void:
	var now: float = Game.s.hour; var nap := -1
	if now > 6.0 and now < 19.0:      # nobody loses a day by leaning on the wrong key
		var owe: bool = Rules.weekday(Game.s.day) not in ["Saturday", "Sunday"] and (Game.s.path == "star" and Game.s.shift_day != Game.s.day and now < 17.0 or Game.s.path == "college" and Game.s.class_done != Game.s.day and now < 17.5)
		var o := ["Nap until dark", "Sleep until morning", "Not tired"] if now < 17.5 else ["Sleep until morning", "Not tired"]
		nap = await Screen.ask("Bed", "It is only %s.%s" % [Rules.clock_text(now), " And you still have work today." if owe and Game.s.path == "star" else " And you still have class today." if owe else ""], o)
		if nap < 0 or o[nap] == "Not tired": return
		if now < 17.5 and nap == 0:
			busy = true; Game.hero.frozen = true; Sfx.play("sleep"); await Game.hud.fade_through(func() -> void: Game.s.hour = 19.5; Game.hero.revive(); wake_at_home(); busy = false; Game.save(); busy = true, "Later that day")
			Game.hero.frozen = false; busy = false; return
	busy = true; Game.hero.frozen = true; Sfx.play("sleep")
	await Game.hud.fade_through(func() -> void:
		if Game.s.hour > 7.0: Game.new_day()
		Game.s.hour = 7.0; var hm: Dictionary = Rules.bal().homes[Game.s.home]; Game.set_wear(Game.wear() - float(hm.patch)); Game.hero.revive(); Game.hero.set_wear(Game.wear()); if Game.s.home == "penthouse": Game.hero.charge = 100.0
		wake_at_home(); busy = false; Game.save(); busy = true; await get_tree().create_timer(.5).timeout, "%s, day %d" % [Rules.weekday(Game.s.day + (1 if Game.s.hour > 7.0 else 0)), Game.s.day + (1 if Game.s.hour > 7.0 else 0)])
	await Paper.morning(); Game.hero.frozen = false; busy = false; Goals.reached("sleep")


func _eat() -> void:
	Game.hero.hp = Game.hero.max_hp()
	if Game.s.home == "farmhouse":
		if Game.wear() > 0.0 and Game.s.log.get("mended", 0) != Game.s.day: Game.s.log["mended"] = Game.s.day; Game.set_wear(Game.wear() - .15); Game.say("Pot roast. Ma patched a sleeve while you ate.", "good"); return
		Game.say("Pot roast, and a second plate you did not ask for.", "good")
	else: Game.say(["Toast. Dinner of champions.", "Cold noodles. Still good.", "Cereal, standing up."][randi() % 3], "good")
	Game.skip(.25)


func _repair() -> void:
	var n := Friends.repair(Rules.repair_cost(Game.wear(), Game.s.suit, Game.s.home))
	if n == 0: Game.say("Not a thread out of place."); return
	var nm: String = Rules.suits().suits[Game.s.suit].name
	if await Screen.ask("Repairs", "%s is %d%% worn. Fixing it costs %s." % [nm, int(Game.wear() * 100), Ink.money(n)], ["Repair it", "Not now"]) == 0 and _spend(n, "Repair: " + nm): Game.set_wear(0.0); Game.hero.set_wear(0.0); Sfx.play("sew"); Game.say("Good as new.", "good"); Game.save()


func _view_home(id: String) -> void:
	var hm: Dictionary = Rules.bal().homes[id]
	if await Screen.ask(hm.name, "%s Rent: %s a day, paid at midnight." % [hm.perk, Ink.money(int(hm.rent)) if hm.rent > 0 else "nothing"], ["Move in", "Keep looking"]) == 0: move_in(id); enter(id)


static func move_in(id: String) -> bool:
	var r := Rules.rent(id)
	if r > 0 and Game.s.money < r: Game.say("They want the first night up front: %s." % Ink.money(r), "bad"); return false
	if r > 0: Game.pay(-r, "First night: " + Rules.bal().homes[id].name)
	Game.s.home = id; Game.say("You live at %s now." % Rules.bal().homes[id].name, "good"); Goals.reached("moved"); Game.save(); return true


## Straight to somewhere you already know. In the suit it is a flight nobody needs to see; otherwise it is a cab.
func jump_to(nm: String, p: Vector3) -> void:
	var h := Game.hero; var i := Game.director.now
	if busy or h.mode == Hero.KO: return
	if h.indoors: Game.say("Step outside first."); return
	if (i and i.arrived) or races.on >= 0 or h.carrying or h.held or h.gripped: Game.say("Finish what you are doing first."); return
	if not h.suited and not _spend(int(Rules.bal().bus.fare), "Cab fare"): return
	var d := h.center_dist(p); busy = true; h.frozen = true; h.auto = {}; Sfx.play("takeoff" if h.suited else "bus"); if i: i.time -= d / 72.0
	for r in [0.0, 14.0, 26.0, 40.0, 60.0]:      # on the bank, not at the bottom of the pond
		var found := false
		for a in 8: var q := p + Vector3(r, 0, 0).rotated(Vector3.UP, a * TAU / 8 + .4); if not Plan.is_water(q.x, q.z) and Plan.ground(q.x, q.z) > -.6: p = q; found = true; break
		if found: break
	await Game.hud.fade_through(func() -> void:
		Game.skip(clampf(d / 9000.0, .04, .7)); var hit := h.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, 700, p.z), Vector3(p.x, -30, p.z), 1)); var wet: bool = Plan.is_water(p.x, p.z) and (hit.is_empty() or hit.position.y < 1.0)
		h.velocity = Vector3.ZERO; h.global_position = Vector3(p.x, maxf(Plan.ground(p.x, p.z), hit.position.y if not hit.is_empty() else -99.0) + .1, p.z)
		if wet: var q := Plan.road_near(p)[0] as Vector3; h.global_position = q + Vector3(0, .1, 0)
		h.set_mode_walk(); h.eye.snap(); await get_tree().create_timer(.6).timeout, nm)
	h.frozen = false; busy = false; Game.bump("jumps")


func _bus(id: String) -> void:
	if not _spend(int(Rules.bal().bus.fare), "Bus fare"): return
	var h := Game.hero; busy = true; h.frozen = true; Sfx.play("bus")
	await Game.hud.fade_through(func() -> void:
		var q: Vector3 = Plan.PLACES["bus_town" if id == "bus_city" else "bus_city"].pos; Game.skip(float(Rules.bal().bus.minutes) / 60.0); h.global_position = Vector3(q.x, Plan.ground(q.x, q.z) + .1, q.z); h.velocity = Vector3.ZERO; h.eye.snap(); await get_tree().create_timer(.7).timeout, "Forty minutes later")
	h.frozen = false; busy = false


func _knocked() -> void:
	await get_tree().create_timer(2.6).timeout
	busy = true
	await Game.hud.fade_through(func() -> void:
		_unroom(); Game.hero.revive(); Game.hero.suited = false; Game.hero.masked = false; Game.hero.redress(); Game.pay(-int(Rules.bal().knockout_bill), "Ambulance home"); Game.skip(3.0); wake_at_home(); Game.save(), "Later that day")
	Game.hero.frozen = false; busy = false; Game.say("Someone dragged you home. Rest, repair, and go again.")


func _new_day(_d: int) -> void:
	var s := Game.s; var wd: int = (s.day - 2) % 7       # the day that just ended
	if wd < 5 and s.tut >= 4:
		if s.path == "star" and s.shift_day != s.day - 1: s.trust = maxf(s.trust - 8.0, 0); Game.say("You missed yesterday's shift. Odette noticed.", "bad")
		if s.path == "college" and s.class_done != s.day - 1: s.marks.append(.3); Game.say("You missed class. That goes on the transcript.", "bad")
	if s.job.has("kind") and not s.job.has("score"): s.job = {}
	Mail.morning(); Friends.morning()


# ------------------------------------------------------------------ postcards
func _sights(h: Hero) -> void:
	for n: String in Plan.SIGHTS:
		if n in Game.s.cards: continue
		var q: Vector3 = Plan.SIGHTS[n]
		if Vector2(q.x - h.global_position.x, q.z - h.global_position.z).length() < 85.0 and h.global_position.y < 190.0:
			Game.s.cards.append(n); Game.pay(int(Rules.bal().postcard.cash), "Postcard: " + n); Game.gain("civ", int(Rules.bal().postcard.xp)); Sfx.play("card"); Game.hud.banner = n; Game.hud.banner_t = 0.0
			if Game.s.cards.size() == Plan.SIGHTS.size(): Game.pay(500, "Every postcard found"); Game.say("All the postcards. The cork board is full.", "level")
			Game.save()

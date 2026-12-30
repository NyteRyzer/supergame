class_name LifeBot
extends Bot
## The day-to-day side: menus, jobs, doors, beds and shops.

var path := "star"
var home := "studio"
var ledger: Array = []
var _wait := 0.0
var _setup := 0
var _shop := 0.0
var _calls := 0


func press(want: String) -> bool:
	var hit: Button = null
	for b: Button in Game.hud.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and not b.disabled and not b.is_queued_for_deletion() and b.text.begins_with(want): hit = b; break
	if hit: hit.pressed.emit()
	return hit != null


func event(a: String) -> void:
	var e := InputEventAction.new(); e.action = a; e.pressed = true; Input.parse_input_event(e)
	var u := InputEventAction.new(); u.action = a; Input.parse_input_event(u)


func screen(dt: float) -> void:
	stop(); free_all(); _wait -= dt
	if _wait > 0.0: return
	_wait = .35; var s: Control = Game.hud.screens.back()
	if s is Title:
		if s.ready_: press("New life")
	elif s is Creator:
		_setup += 1
		if _setup == 1: s._tab(2)
		elif _setup == 2: press(Rules.bal().paths[path].name)
		elif _setup == 3: press(Rules.bal().homes[home].name)
		else: press("Begin issue one")
	elif s is Film: event("jump")
	elif s is Games.Photo:
		_wait = .01
		s.frame_up(); if s.ring() < .14 and s._t > .3: event("light"); _wait = .5
	elif s is Games.Headline:
		for i in 3: if s.pick[i] < 0: s.choose(i, s.right[i] if randf() < .85 else randi() % 3); return
		s.send()
	elif s is Games.Quiz: s.answer(s.questions[mini(s.at, s.questions.size() - 1)].right if randf() < .75 else 0)
	elif s is Screen.Ask: s.close(0)
	elif s is Phone: s.close()
	elif s is Screen: s.close()


func live(dt: float) -> void:
	_t += dt; h = Game.hero; _shop -= dt
	if Game.hud == null: return
	if not Game.hud.screens.is_empty(): screen(dt); return
	if not Game.playing or h.mode == Hero.KO or Game.places.busy: stop(); return
	if Game.director.now and not h.indoors:
		if h.carrying == null and not h.suited: stop(); tap("suit", 2.5); return
		play(dt); return
	hold("block", false); hold("left", false); hold("right", false)
	if h.carrying: tap("grab", .6); return
	if h.held or h.gripped: tap("grab", .6); return
	if h.indoors: _indoors(dt); return
	_errands()
	if Story.ready(): Story.begin(); return
	var g := Goals.now(); var s := Game.s
	var goal := Vector3.INF
	if (g.get("text", "") as String).begins_with("Follow the rings"):
		if h.suited: go(g.pos, 3.0, dt)
		else: tap("suit", 2.5)
		return
	if g.has("pos") and not (g.text as String).begins_with("Free time"): goal = g.pos
	if s.hour > 21.5 and s.tut >= 4: goal = Plan.PLACES[s.home].pos
	if goal == Vector3.INF:      # nothing to do: patrol downtown
		_patrol(dt); return
	goal.y = Plan.ground(goal.x, goal.z + 1.0) + .1; var flat := Vector2(goal.x - h.global_position.x, goal.z - h.global_position.z).length()
	if OS.has_environment("DBG") and fmod(_t, 4.0) < .02: print("  toast DBG act '", h.act, "' ", h.act_t, " frozen ", h.frozen, " modal ", Game.hud.modal, " cool ", Game.hud.cool, " cd ", h._cd, " pressed ", Input.is_action_pressed("suit"), " suited ", h.suited, " chain ", h.velocity)
	if s.job.get("kind", "") == "photo" and not s.job.has("score") and s.tut > 0 and Vector2(s.job.x - h.global_position.x, s.job.z - h.global_position.z).length() < s.job.r * .8 and (h.global_position.y < 6.0 or Game.hud.prompt.begins_with("Take the photo")):
		stop(); hold("sink", h.mode == Hero.FLY)
		if h.mode == Hero.WALK:
			if h.suited: tap("suit", 2.0)
			else: tap("use", 1.0)
		return
	if flat > 3.4 or absf(h.global_position.y - goal.y) > 3.0:
		if not h.suited: tap("suit", 2.5)
		else: go(goal + Vector3(0, 0, 1.4), 1.6, dt)
		if flat < 12.0 and h.velocity.length() < 1.0 and randf() < dt: h.global_position = goal + Vector3(0, 0, 1.6)
		return
	stop()
	if h.mode == Hero.FLY: hold("sink"); return
	hold("sink", false)
	if Game.hud.prompt.begins_with("Take the photo") and h.suited: tap("suit", 1.6); return
	if Game.hud.prompt != "": tap("use", 1.0)
	elif s.job.has("kind") and h.suited: tap("suit", 1.6)


func _patrol(dt: float) -> void:
	if not h.suited: tap("suit", 2.5); return
	var a := _t * .05; go(Vector3(cos(a) * 200.0, 60, sin(a) * 200.0), 15.0, dt)


func at(id: String) -> bool:
	for q: Dictionary in Game.places.room.spots:
		if (q.id as String).begins_with(id):
			h.global_position = Game.places.room.keep_in(Room.BASE + q.p); h.velocity = Vector3.ZERO; tap("use", 1.2); return true
	return false


func _indoors(_dt: float) -> void:
	stop(); hold("sink", false); var s := Game.s; var r: String = Game.places.room.kind
	match r:
		"newsroom":
			if s.path == "star" and s.shift_day != s.day and s.hour < 21.0:
				if s.job.has("score"): at("headline"); return
				if not s.job.has("kind"): at("talk:odette"); return
		"lecture":
			if s.path == "college" and s.class_done != s.day and s.hour < 17.4: at("class"); return
		"home", "studio", "loft", "penthouse", "farmhouse":
			if s.hw_due and s.path == "college": at("desk"); return
			if s.hour > 21.0 or s.hour < 5.0: at("sleep"); return
			if h.hp < h.max_hp() * .6 and at("eat"): return
	at("exit")


## Spends money as soon as it can, the way an eager player would.
func _errands() -> void:
	if _shop > 0.0 or Game.s.tut < 4: return
	_shop = 8.0; var best := ""; var bc := 99999
	for id: String in Rules.bal().powers:
		var c := Rules.power_price(id, Game.tier(id), Game.s.path)
		if c > 0 and c < bc: bc = c; best = id
	if best != "" and Game.s.money > bc + Rules.rent(Game.s.home) + 60: Game.upgrade(best); return
	if best == "" or Game.s.money > 1500:
		for id: String in Rules.suits().order:
			if not id in Game.s.owned and Rules.suits().suits[id].price > 0 and Game.s.money > Rules.suits().suits[id].price + 200: Game.pay(-int(Rules.suits().suits[id].price), "suit"); Game.s.owned.append(id); return

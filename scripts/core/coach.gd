class_name Coach
## One tip at a time, the first time it matters, in the names of whatever controls you are using.

static var _t := 0.0


static func reset() -> void: _t = 0.0


static func tip(id: String, text: String, secs := 7.0) -> bool:
	if Game.s.log.has("tip_" + id): return false
	Game.s.log["tip_" + id] = 1; Game.hud.hint = text; Game.hud.hint_t = secs; return true


static func step(dt: float) -> void:
	_t += dt; var h := Game.hero; var k := Game.key
	if Game.hud.hint_t > 0.0 or Game.hud.modal or h.frozen or not Game.hud.cover.is_empty() or Game.places.first.wanted(): return
	if _t > 1.0 and tip("move", "%s to walk, %s to look. Hold %s to run." % [k.call("move"), k.call("look"), k.call("fast")]): return
	var kb := not Game.pad and not Game.touch
	if h.mode == Hero.WALK and h.fast and not h.masked and h.velocity.length() > 8.0 and _t > 8.0 and tip("jog", "Out of the suit you run like anybody else. Suit up with %s to run at super speed." % k.call("suit"), 7.0): return
	if kb and h.suited and tip("fly", "Press %s twice to fly. %s climbs, %s sinks. Hold %s to go fast, or tap it twice and hold to break the sound barrier." % [k.call("jump"), k.call("jump"), k.call("sink"), k.call("fast")], 10.0): return
	if kb and h.mode == Hero.FLY and h.velocity.length() > 20.0 and int(Game.s.tut) >= 3 and tip("cruise", "Long way to go? %s keeps you flying forward by itself." % k.call("cruise"), 7.0): return
	if kb and _t > 40.0 and Game.director.now == null and tip("keys", "%s shows every key, and lets you change them." % k.call("keys"), 7.0): return
	if h.suited and tip("fly", "Press %s twice to fly. %s climbs, %s sinks, %s goes fast, and %s breaks the sound barrier." % [k.call("jump"), k.call("jump"), k.call("sink"), k.call("fast"), k.call("dodge")], 10.0): return
	var i := Game.director.now
	if i and i.arrived and i is Crooks and tip("fight", "%s to punch, %s for a heavy hit, %s to guard, %s to dodge." % [k.call("light"), k.call("heavy"), k.call("block"), k.call("dodge")], 9.0): return
	if i and i.arrived and h.charge > 70 and tip("power", ("%s fires the chosen power. Change it with D-pad left and right." if Game.pad else "POWER fires the chosen power. NEXT changes it." if Game.touch else "%s, %s, %s and %s use powers, and holding {cast} uses the last one again. They spend Load, which refills as you fight." % [k.call("wave"), k.call("slam"), k.call("heat"), k.call("frost")]).replace("%s", k.call("cast")).replace("{cast}", k.call("cast")), 9.0): return
	if h.suited and not h._near.is_empty() and h._near.do in ["car", "scenery"] and tip("lift", "%s picks up cars and street lights. Then %s to throw or swing." % [k.call("grab"), k.call("light")], 8.0): return
	if not h.masked and not h.suited and h.mode == Hero.FLY and tip("bare", "Your face is showing. Every pedestrian who sees you costs $20. Press %s for a mask." % k.call("mask"), 8.0): return
	if int(Game.s.tut) >= 4 and _t > 12.0 and not h.indoors and tip("phone", "%s opens your phone: scanner, powers, suits, homes, sky runs and more." % k.call("phone"), 8.0): return
	if Story.ready() and Game.director.now == null and tip("chapter%d" % Game.s.chapter, "A new chapter is ready. Open your phone to start it.", 8.0): return

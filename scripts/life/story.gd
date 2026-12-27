class_name Story
## The Gantry affair: four chapters that open as you help more people.

const AT := [2, 7, 14, 22]
const NAMES := ["The Card", "Dock Nineteen", "Not My Town", "The Wrecker"]


static func ready() -> bool:
	var c: int = Game.s.chapter; return c < AT.size() and int(Game.s.saves) >= AT[c] and int(Game.s.tut) >= 4


static func teaser() -> String: return ["Sgt. Rook has something to show you", "Chapter 2 is ready: the scanner has a big one", "Chapter 3 is ready: Tamarack is calling", "Chapter 4 is ready: the Halden Tower"][Game.s.chapter]


static func play(c: int) -> void: await Film.run(Reel.scene(c))


## Opens the next chapter: a scene, then (from chapter two) a set-piece fight.
static func begin() -> void:
	var c: int = Game.s.chapter
	if not ready() or Game.director.now: return
	await play(c)
	if c == 0: Game.s.chapter = 1; Game.pay(150, "Tip line reward"); Mail.send("rook", "Keep that card. If the scanner says docks, bring everything you've got."); Game.save(); return
	var h := Game.hero; if h.indoors: return
	var at: Vector3 = [Vector3.ZERO, Vector3(620, Plan.CURB, 566), Vector3(-5600, 0, 50), Vector3(0, Plan.CURB, 40)][c]
	var i := Game.director.call_out("raid%d" % c, at)
	if i: _drop_in(h, [Vector3.ZERO, Vector3(610, 0, 566), Vector3(-5600, 0, 46), Vector3(-2, 0, 44)][c], [0.0, 90.0, -64.0, -90.0][c])


## The scene ended with you landing there, so that is where you are.
static func _drop_in(h: Hero, p: Vector3, yaw: float) -> void:
	if h.held: h.held.throw(Vector3.ZERO, 0.0); h.held = null
	if h.carrying: h.carrying.set_down(h.global_position); h.carrying = null
	if not h.suited: h.suited = true; h.masked = Game.wear() < 1.0; h.redress()
	p.y = Plan.ground(p.x, p.z) + .1; h.auto = {}; h.mode = Hero.WALK; h.velocity = Vector3.ZERO; h.global_position = p; h.yaw = deg_to_rad(yaw); h.rotation.y = h.yaw; h.eye.yaw = h.yaw; h.eye.pitch = -.1; h.hp = h.max_hp(); h.hp_changed.emit(); h.eye.snap(); Game.hud.cool = .5


static func won(c: int) -> void:
	Game.s.chapter = c + 1; Game.pay([0, 400, 600, 1500][c], ["", "Harbor Authority reward", "Tamarack passed a hat around", "Key to the city"][c]); Game.gain("hero", 200 * c)
	if c == 3:
		await play(4)
		if not "city_key" in Game.s.owned: Game.s.owned.append("city_key"); Game.say("New suit: Key to the City. It is in your wardrobe.", "level")
	else: Mail.send("rook", ["", "Dock Nineteen is clear. The crates were built to order. Somebody rich.", "Your town okay? Gantry's lawyers are not. Get some rest."][c])
	Game.save()

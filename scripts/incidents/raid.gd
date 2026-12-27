class_name Raid
extends Crooks
## The set pieces of the Gantry story: waves, then something large.

const WAVES := {
	"raid1": [["thug", "thug", "gun"], ["gun", "thug", "big"], ["shell", "drone"]],
	"raid2": [["drone", "drone", "drone"], ["shell", "drone", "drone"], ["shell", "shell", "big"]],
	"raid3": [["thug", "gun", "big", "gun"], ["shell", "drone", "drone", "drone"], ["boss", "drone", "drone"]],
}
var wave := -1


func title() -> String: return Story.NAMES[int(kind.right(1))]


func begin() -> void:
	total = 1; note = "Get there"; pos.y = Plan.ground(pos.x, pos.z)


func step(_dt: float) -> void:
	if not arrived: return
	if foes_left() > 0: return
	wave += 1
	var w: Array = WAVES[kind]
	if wave >= w.size(): saved = total; close(true); return
	note = ["First wave", "They brought friends", "The big one"][wave]; Game.hud.banner = note; Game.hud.banner_t = 0.0; Sfx.play("scanner")
	var set_: Array = w[wave]; var h := hero()
	if wave > 0: h.hp = minf(h.hp + h.max_hp() * .4, h.max_hp()); h.charge = maxf(h.charge, 60.0); h.hp_changed.emit()      # a breather between waves
	for i in set_.size():
		var a := i * TAU / set_.size() + wave; var f := foe(set_[i], pos + Vector3(cos(a), 0, sin(a)) * (9.0 + 3.0 * float(set_[i] in ["boss", "shell"]))); f.home = f.global_position
		Game.fx.puff(f.global_position + Vector3(0, 1, 0), 6, Color("5a5468"), 1.0, 3.0)
		if set_[i] == "boss": _entrance.call_deferred(f)


## Everything stops while the Wrecker walks on.
func _entrance(f: Foe) -> void:
	if Net.online() or Game.quiet: return
	var h := hero(); var a := f.global_position; var n := h.global_position - a; n.y = 0; n = n.normalized() if n.length() > .5 else Vector3.BACK; var side := n.cross(Vector3.UP); var t := 0.0
	h.frozen = true; for q in foes: if is_instance_valid(q): q.process_mode = Node.PROCESS_MODE_DISABLED if q != f else Node.PROCESS_MODE_INHERIT
	f.set_physics_process(false); if f.anim and f.anim.has_animation("Attack"): f.anim.play("Attack")
	Game.hud.slash = ["THE WRECKER", "Two hundred tonnes. No manners.", 0.0]; Sfx.play("boom"); h.eye.shake(.9)
	while t < 2.2 and is_instance_valid(f) and Game.playing:
		var k := 1.0 - pow(1.0 - t / 2.2, 2.4); h.eye.cine = [a + n * lerpf(19.0, 13.5, k) + side * lerpf(7.0, 5.0, k) + Vector3(0, 4.2, 0), a + Vector3(0, 5.2, 0), lerpf(58.0, 48.0, k), 0.0, .3 * (1.0 - k)]
		await Game.get_tree().process_frame; t += Game.get_process_delta_time()
	if is_instance_valid(f): var d := f.global_position - h.global_position; h.eye.yaw = atan2(-d.x, -d.z); h.eye.pitch = -.02
	h.eye.cine = []; h.eye.snap(); h.frozen = false; Game.hud.slash = []
	for q in foes: if is_instance_valid(q): q.process_mode = Node.PROCESS_MODE_INHERIT
	if is_instance_valid(f): f.set_physics_process(true)


func last_one() -> bool: return wave == WAVES[kind].size() - 1 and foes_left() == 0
func status() -> String: return "Wave %d of 3, %d left" % [wave + 1, foes_left()] if wave >= 0 else ""

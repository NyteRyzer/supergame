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


func last_one() -> bool: return wave == WAVES[kind].size() - 1 and foes_left() == 0
func status() -> String: return "Wave %d of 3, %d left" % [wave + 1, foes_left()] if wave >= 0 else ""

class_name Mirror
extends Incident
## Somebody else's emergency, seen from a friend's city. The host decides; this shows it and passes on your hits.

var words := ""
var name_ := ""


func title() -> String: return name_ if name_ != "" else super()
func status() -> String: return words
func holds_clock() -> bool: return true
func begin() -> void: pass
func step(_dt: float) -> void: pass


func marks() -> Array:
	var a := []
	if arrived: for f: Variant in foes: if is_instance_valid(f) and not f.down: a.append(f.center() + Vector3(0, 1.4, 0))
	return a if not a.is_empty() else [pos]


func follow(s: Array) -> void:
	if s.size() < 6: return
	time = s[0]; saved = s[1]; words = s[2]; note = s[3]; name_ = s[4]
	for q: Array in s[5]:
		var f: Foe = null
		for g: Variant in foes: if is_instance_valid(g) and g.net_id == q[0]: f = g
		if f == null:
			if q[4] == Foe.DOWN or not Foe.KINDS.has(q[1]): continue
			f = Foe.spawn(Game.director, q[1], q[2], q[3], int(q[0]) + 40); f.puppet = true; f.net_id = q[0]; foes.append(f)
		f.told(q)


func told(_e: Array) -> void: pass

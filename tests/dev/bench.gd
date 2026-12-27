extends Node3D
## Times the building of the world, block kind by block kind. Not shipped.
func ms(a: int) -> float: return (Time.get_ticks_usec() - a) / 1000.0
func _ready() -> void:
	var t := Time.get_ticks_usec(); Plan.build_heights(); print("heights ", ms(t)); t = Time.get_ticks_usec(); Mesher.prop("lamp"); Glyphs.face("bungee"); Glyphs.material(); Mesher.material(); print("load ", ms(t))
	var sc := Scatter.new(); add_child(sc); var c := City.new(); add_child(c); c.scatter = sc; c.ar = Arch.new(); c.ar.host = c; c._rng = c.ar.rng
	var by := {}; var tot := {}
	for i in range(-Plan.NX, Plan.NX + 1):
		for j in range(-Plan.NZ, Plan.NZ + 1):
			if i == Plan.RIVER: continue
			t = Time.get_ticks_usec(); c._block(Vector2i(i, j)); var k := Plan.district(Vector2i(i, j)); by[k] = by.get(k, 0.0) + ms(t); tot[k] = tot.get(k, 0) + 1
	var ks := by.keys(); ks.sort_custom(func(a: String, b: String) -> bool: return by[a] > by[b]); var all := 0.0
	for k: String in ks.slice(0, 14): print("%-12s x%-3d %7.0f ms, %5.1f each" % [k, tot[k], by[k], by[k] / tot[k]])
	for k: String in ks: all += by[k]
	print("blocks ", all, " ms; signs ", c.ar.sg.log.size(), "; words ", c.ar.written.size())
	t = Time.get_ticks_usec(); c.attend(Vector3(44, 2, 44)); print("near ", c.live.size(), " blocks ", ms(t)); t = Time.get_ticks_usec(); c.attend(Vector3(-220, 2, 220), 330.0); print("far ", c.live.size(), " blocks ", ms(t))
	t = Time.get_ticks_usec(); var tw := Tamarack.new(); add_child(tw); tw.build(sc); print("tamarack ", ms(t)); t = Time.get_ticks_usec(); var wl := Wilds.new(); add_child(wl); wl.build(sc); print("wilds ", ms(t)); t = Time.get_ticks_usec(); sc.finish(); print("scatter ", ms(t))
	var m := Mesher.new(); c.ar.begin(m, Mesher.new()); c.set_process(false); c.ar.rng.seed = 5; t = Time.get_ticks_usec(); var d := Mesher.new(); c.ar.sg.d = d
	for i in 60: c.ar.fr.shopfront(d, Transform3D(), 8.0, 4.2, c.ar.names.own("cafe", "Cup %d" % i, "", "YES"))
	print("60 shopfronts ", ms(t), " ms, ", d.v.size() / 60, " points and ", c.ar.sg.near.v.size() / 60, " lettering points each"); t = Time.get_ticks_usec(); var q := d.mesh(); print("mesh ", ms(t)); t = Time.get_ticks_usec(); var ln := c.ar.sg.near.node(); print("letters ", ms(t)); t = Time.get_ticks_usec(); m.solids = d.solids; print(d.solids.size(), " solids ")
	for i in 200: c.ar.names.shop()
	print("200 names ", ms(t)); ln.free(); q = null; get_tree().quit()

class_name Signs
## Sign making. Every shop gets its own mix of board, lettering, paint and trimmings; the least used of
## everything is picked first, so nothing repeats down a street and no two signs in the city are alike.

const FONTS := {
	"script": ["lobster", "pacifico", "yellowtail", "kaushan-script", "leckerli-one", "lily-script-one", "oleo-script", "shrikhand"],
	"chunky": ["chango", "titan-one", "rammetto-one", "slackey", "spicy-rice", "luckiest-guy", "modak", "chewy"],
	"pop": ["bangers", "luckiest-guy", "knewave", "bungee", "bungee-inline", "shrikhand", "permanent-marker"],
	"slab": ["alfa-slab-one", "ultra", "holtwood-one-sc", "abril-fatface", "staatliches"],
	"deco": ["limelight", "fascinate", "righteous", "monoton", "abril-fatface"],
	"west": ["rye", "sancreek", "ewert", "vast-shadow", "holtwood-one-sc"],
	"tech": ["audiowide", "press-start-2p", "black-ops-one", "bungee", "bungee-shade", "bungee-inline", "staatliches"],
	"speed": ["faster-one", "racing-sans-one", "knewave", "bangers", "yellowtail"],
	"spook": ["creepster", "metal-mania", "pirata-one", "mystery-quest"],
	"hand": ["permanent-marker", "special-elite", "trade-winds", "spicy-rice", "chewy"],
	"stencil": ["stardos-stencil", "black-ops-one", "staatliches", "bungee"],
	"gilt": ["abril-fatface", "limelight", "rye", "oleo-script", "vast-shadow", "holtwood-one-sc", "righteous"],
}
const FINE := ["monoton", "bungee-shade", "ewert", "vast-shadow", "faster-one", "special-elite", "bungee-inline"]      # fine lines inside the letters: no effects on top
const STYLES := {
	"script": ["ribbon", "oval", "cutout", "lightbox", "plank", "arch", "crest", "channel", "painted", "awning", "sunset"],
	"chunky": ["tiles", "discs", "lightbox", "burst", "sunset", "pennants", "cutout", "pop", "awning", "marquee", "cloud"],
	"pop": ["pop", "burst", "arrow", "marquee", "tiles", "sunset", "cutout", "panels", "awning"],
	"slab": ["plank", "gilt", "channel", "rail", "painted", "checker", "wood", "crest"],
	"deco": ["deco", "neon", "marquee", "channel", "gilt", "boomerang", "rail", "arch"],
	"west": ["wood", "arch", "gilt", "plank", "painted", "ticket", "ribbon"],
	"tech": ["neon", "lightbox", "tiles", "channel", "arrow", "checker", "panels"],
	"speed": ["arrow", "sunset", "burst", "boomerang", "channel", "rail", "checker"],
	"spook": ["wood", "oval", "gilt", "cutout", "painted", "crest"],
	"hand": ["painted", "wood", "plank", "pennants", "awning", "chalk", "cloud"],
	"stencil": ["checker", "plank", "painted", "rail", "channel", "ticket"],
	"gilt": ["gilt", "oval", "ribbon", "deco", "crest", "awning"],
}
## Paint: board, lettering, darkest, accent.
const PAINT := [
	["c8321f", "fff3dc", "26202f", "ffd35c"], ["1f5f5b", "ffe7b0", "16222f", "ff8a5a"], ["26304f", "ffd35c", "141a30", "e0574a"], ["f2b632", "3a1f2f", "8f2f1f", "fff6dc"],
	["fff3dc", "c8321f", "26202f", "2f8f8a"], ["4b2148", "ff9ac0", "22102a", "ffd35c"], ["2f8f8a", "fffdf4", "123a44", "ffb347"], ["e87f3a", "fff3dc", "4a1f18", "2f5f8a"],
	["f7eeda", "2f5f8a", "26202f", "e0574a"], ["7a2230", "f4d9a0", "2a0f18", "d9a441"], ["5f8f4a", "fff6dc", "1f3322", "f2b632"], ["141a24", "f0c060", "05070c", "c8402f"],
	["ff9a8a", "5a1f3a", "3a1228", "fff3dc"], ["9fd8d0", "b8322a", "1f3f4a", "fff6dc"], ["6a4fa0", "ffe07a", "24183f", "7fe0d0"], ["3a5f9a", "fffdf4", "16213f", "f2b632"],
	["d98bb0", "fffdf4", "5a1f4a", "ffe07a"], ["8f5a34", "ffe7b0", "3a2218", "7fb08a"], ["e8e0cc", "2a4f3a", "1f2a22", "c8502f"], ["26202f", "7fe0d0", "0f0c16", "ff7fb8"],
	["b8d46a", "3a2a5a", "26202f", "ff6a4a"], ["c23b5a", "ffe9c8", "3a0f22", "7fd0e0"], ["4fa8d0", "fff6a0", "153a5a", "e0452f"], ["f4c8a0", "7a2a1f", "3a1810", "3f8f7a"],
	["2a4f3a", "f4e3b0", "101f18", "d9483b"], ["fbf4e4", "26202f", "26202f", "f2b632"], ["a03a2a", "9af0e0", "2f100c", "ffe07a"], ["55607a", "ffcf70", "1d2233", "ff8a5a"],
	["ffd0c0", "2f5f5a", "26303f", "e0574a"], ["3f7f5f", "ffd0e0", "14291f", "fff3dc"], ["ffe07a", "2a3f7a", "1a2040", "e0452f"], ["8a2f5f", "ffe07a", "2f0f24", "9af0e0"],
]
const TUBES := ["ff4f86", "4ff0e0", "ffe04f", "ff8a3f", "b088ff", "72ff86", "ff5a4a", "5ac4ff"]
const PINES := ["dba869", "e3bb84", "cf9b5e", "e6c48f"]
const WOODS := ["8f5a34", "a56a3e", "7a4a2c", "b07a4a", "6f4a34"]
const FXS := ["drop", "block", "inline", "split", "fade", "dots", "bars", "shine", "", "drop", "block"]
const BOARDS := ["disc", "round", "shield", "oval", "burst", "diamond", "cut", "arch", "hex", "lantern", "scoop", "drop"]
const DARK := "26202f"

var d: Mesher                 # boards near the street
var m: Mesher                 # things seen from far away
var near: Glyphs
var far: Glyphs
var rng: RandomNumberGenerator
var tally := {}               # how often each typeface, paint and construction has been used
var made := {}                # every combination so far
var bg := .5                  # how light the board being lettered is
var log: Array = []           # [name, construction, typeface, paint, effect]


func K(h: String) -> Color: return Mesher.col(h, Mesher.LIT)
func P(h: String) -> Color: return Mesher.col(h)
func G(h: String) -> Color: return Mesher.col(h, Mesher.GLOW)


static func at(f: Transform3D, x: float, y: float, z := 0.0, turn := 0.0) -> Transform3D:
	return f * Transform3D(Basis(Vector3.BACK, turn), Vector3(x, y, z))


## The frame of a wall: x along it to the right as seen from outside, y up, z outward.
static func wall(p: Vector3, out: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.UP.cross(out), Vector3.UP, out), p)


static func light(h: String) -> float: return Color(h).get_luminance()


## The least used of three random picks.
func choose(kind: String, a: Array) -> Variant:
	var best: Variant = null; var low := 1 << 30
	for i in mini(4, a.size()):
		var q: Variant = a[rng.randi() % a.size()]; var n: int = tally.get([kind, q], 0)
		if n < low: low = n; best = q
	tally[[kind, best]] = low + 1
	return best


func font_for(tags: String) -> String:
	var t := tags.split(" "); return choose("font", FONTS[t[rng.randi() % t.size()]])


# ------------------------------------------------------------------ outlines, counter-clockwise, centred
static func _arc(o: PackedVector2Array, x: float, y: float, rx: float, ry: float, a0: float, a1: float, n: int) -> void:
	for i in n + 1:
		var a := deg_to_rad(lerpf(a0, a1, float(i) / n)); o.append(Vector2(x + cos(a) * rx, y + sin(a) * ry))


static func shape(kind: String, w: float, h: float) -> PackedVector2Array:
	var x := w * .5; var y := h * .5; var o := PackedVector2Array(); var r := minf(x, y)
	match kind:
		"round": r *= .45; _arc(o, x - r, -y + r, r, r, -90, 0, 4); _arc(o, x - r, y - r, r, r, 0, 90, 4); _arc(o, -x + r, y - r, r, r, 90, 180, 4); _arc(o, -x + r, -y + r, r, r, 180, 270, 4)
		"pill": r *= .98; _arc(o, x - r, -y + r, r, r, -90, 0, 5); _arc(o, x - r, y - r, r, r, 0, 90, 5); _arc(o, -x + r, y - r, r, r, 90, 180, 5); _arc(o, -x + r, -y + r, r, r, 180, 270, 5)
		"oval", "disc": _arc(o, 0, 0, x, y, 0, 345, 23)
		"arch":
			var sag := minf(h * .38, x); var R := (x * x + sag * sag) / (2 * sag); var a := rad_to_deg(asin(minf(x / R, 1.0)))
			o.append(Vector2(-x, -y)); o.append(Vector2(x, -y)); _arc(o, 0, y - R, R, R, 90 - a, 90 + a, 12)
		"cut": r *= .4; o = PackedVector2Array([Vector2(-x + r, -y), Vector2(x - r, -y), Vector2(x, -y + r), Vector2(x, y - r), Vector2(x - r, y), Vector2(-x + r, y), Vector2(-x, y - r), Vector2(-x, -y + r)])
		"scoop": r *= .42; _arc(o, x, -y, r, r, 180, 90, 4); _arc(o, x, y, r, r, 270, 180, 4); _arc(o, -x, y, r, r, 0, -90, 4); _arc(o, -x, -y, r, r, 90, 0, 4)
		"ticket": r *= .38; o.append(Vector2(-x, -y)); o.append(Vector2(x, -y)); _arc(o, x, 0, r, r, 270, 90, 6); o.append(Vector2(x, y)); o.append(Vector2(-x, y)); _arc(o, -x, 0, r, r, 90, -90, 6)
		"steps":
			o = PackedVector2Array([Vector2(-x, -y), Vector2(x, -y), Vector2(x, y * .15), Vector2(x * .86, y * .15), Vector2(x * .86, y * .6), Vector2(x * .68, y * .6), Vector2(x * .68, y), Vector2(-x * .68, y), Vector2(-x * .68, y * .6), Vector2(-x * .86, y * .6), Vector2(-x * .86, y * .15), Vector2(-x, y * .15)])
		"hex": var q := minf(y * .8, x * .5); o = PackedVector2Array([Vector2(-x, 0), Vector2(-x + q, -y), Vector2(x - q, -y), Vector2(x, 0), Vector2(x - q, y), Vector2(-x + q, y)])
		"arrow": var q := minf(h * .75, w * .4); o = PackedVector2Array([Vector2(-x, -y * .66), Vector2(x - q, -y * .66), Vector2(x - q, -y), Vector2(x, 0), Vector2(x - q, y), Vector2(x - q, y * .66), Vector2(-x, y * .66)])
		"flag": var q := minf(y * .7, x * .3); o = PackedVector2Array([Vector2(-x, -y), Vector2(x, -y), Vector2(x - q, 0), Vector2(x, y), Vector2(-x, y), Vector2(-x + q, 0)])
		"slant": var q := y * .55; o = PackedVector2Array([Vector2(-x, -y), Vector2(x - q, -y), Vector2(x, y), Vector2(-x + q, y)])
		"googie":
			for i in 24:
				var a := i * TAU / 24; var k := pow(absf(cos(a)), .75) * signf(cos(a)); var kk := pow(absf(sin(a)), .55) * signf(sin(a)); o.append(Vector2(k * x, kk * y * (.62 + .38 * absf(k)) + y * .10 * k))
		"cloud":
			for i in 40:
				var a := i * TAU / 40; var b := .90 + .10 * absf(sin(a * 5.0)); o.append(Vector2(pow(absf(cos(a)), .6) * signf(cos(a)) * x * b, pow(absf(sin(a)), .7) * signf(sin(a)) * y * b))
		"spikes":
			for i in 30:
				var a := i * TAU / 30; var b := (1.0 if i % 2 == 0 else .80) * (1.0 - .07 * float((i * 7) % 3)); o.append(Vector2(pow(absf(cos(a)), .75) * signf(cos(a)) * x * b, pow(absf(sin(a)), .85) * signf(sin(a)) * y * b))
		"burst":
			for i in 24: var a := i * TAU / 24; var b := 1.0 if i % 2 == 0 else .74; o.append(Vector2(cos(a) * x * b, sin(a) * y * b))
		"diamond": o = PackedVector2Array([Vector2(0, -y), Vector2(x, 0), Vector2(0, y), Vector2(-x, 0)])
		"shield": o.append(Vector2(0, -y)); _arc(o, 0, y * .1, x, y * .85, -50, 0, 3); o.append(Vector2(x, y * .85)); o.append(Vector2(x * .5, y)); o.append(Vector2(0, y * .88)); o.append(Vector2(-x * .5, y)); o.append(Vector2(-x, y * .85)); _arc(o, 0, y * .1, x, y * .85, 180, 230, 3)
		"drop": o.append(Vector2(0, y)); _arc(o, 0, -y + x, x, x, 150, 390, 12)
		"gable": o = PackedVector2Array([Vector2(-x, -y), Vector2(x, -y), Vector2(x, y * .3), Vector2(0, y), Vector2(-x, y * .3)])
		_: o = PackedVector2Array([Vector2(-x, -y), Vector2(x, -y), Vector2(x, y), Vector2(-x, y)])
	return o


# ------------------------------------------------------------------ lettering
## Paint for lettering on a board, with an effect that suits the typeface.
func inkfor(font: String, fill: String, dark: String, second: String, fx := "?", lit := .75, deep := 0.0) -> Glyphs.Coat:
	if fx == "?": fx = choose("fx", FXS)
	if font in FINE: return Glyphs.Coat.new(fill, dark, .0, dark, "", lit, deep)
	if absf(light(second) - bg) < .24 and fx in ["fade", "split", "bars", "dots"]: second = Color(fill).lerp(Color(second), .38).to_html(false)
	if light(fill) < .30:      # dark lettering on a pale board: a pale halo or none, and shade in the accent colour
		var hue := second if light(second) > light(fill) + .18 else "f0c060"
		return Glyphs.Coat.new(fill, hue, .0, hue, fx if fx in ["inline", "fade"] or fx in ["drop", "block"] and light(hue) > .55 else "", lit, deep)
	if fx == "drop" or fx == "block": return Glyphs.Coat.new(fill, dark, .05, dark, fx, lit, deep)
	return Glyphs.Coat.new(fill, dark, .075 if light(fill) > light(dark) else .0, second, fx, lit, deep)


func centre(l: Glyphs, t: String, font: String, f: Transform3D, s: float, ink: Glyphs.Coat, bend := "", amt := 0.0) -> void:
	var r := Glyphs.reach(t, font); l.line(t, font, f * Transform3D(Basis(), Vector3(0, -(r.x + r.y) * .5 * s, 0)), s, ink, bend, amt)


## A shop's name in the space w by h round f: on one line, with small words above, or split in two, whichever reads biggest.
func title(l: Glyphs, s: Dictionary, font: String, f: Transform3D, w: float, h: float, ink: Glyphs.Coat, bend := "", amt := 0.0) -> void:
	var nm: String = s["name"]; var one := Glyphs.fit(nm, font, w, h)
	if s["lead"] != "":
		var big := Glyphs.fit(s["main"], font, w, h * .70); var lf := "yellowtail" if Glyphs.face(font)["caps"] else "staatliches"
		if big > one * 1.1:
			var small := minf(Glyphs.fit(s["lead"], lf, w * .8, h * .27), big * .62); var i2 := Glyphs.Coat.new(ink.fill.to_html(false), ink.rim.to_html(false), .05 if ink.w > 0 else .0, "26202f", "", ink.glow)
			centre(l, s["main"], font, at(f, 0, -h * .14), big, ink, bend, amt); centre(l, s["lead"], lf, at(f, 0, h * .5 - h * .13), small, i2); return
	elif nm.length() > 11 and " " in nm:
		var words := nm.split(" "); var best := 0.0; var cut := 1
		for i in range(1, words.size()):
			var a := " ".join(words.slice(0, i)); var b := " ".join(words.slice(i)); var q := minf(Glyphs.fit(a, font, w, h * .47), Glyphs.fit(b, font, w, h * .47))
			if q > best: best = q; cut = i
		if best > one * 1.25:
			var a := " ".join(words.slice(0, cut)); var b := " ".join(words.slice(cut))
			centre(l, a, font, at(f, 0, h * .255), minf(Glyphs.fit(a, font, w, h * .47), best * 1.25), ink); centre(l, b, font, at(f, 0, -h * .245), minf(Glyphs.fit(b, font, w, h * .47), best * 1.25), ink); return
	if bend == "bounce" or bend == "wave": one = minf(one, h / 1.45)
	centre(l, nm, font, f, one, ink, bend, amt)


func pic(l: Glyphs, nm: String, f: Transform3D, s: float, fill: String, rim := DARK, lit := .75, deep := 0.0) -> void:
	l.icon(nm, f, s, Glyphs.Coat.new(fill, rim, .055, rim, "", lit, deep))


func bulbs(l: Glyphs, f: Transform3D, pts: PackedVector2Array, inset: float, z: float, gap := .42, size := .17) -> void:
	var q := Mesher.inset_(pts, inset); var ink := Glyphs.Coat.new("fff0a8", "7a3a1f", .07, "c87a2a", "chase", 1.0); var k := 0; var left := 0.0
	for i in q.size():
		var a := q[i]; var b := q[(i + 1) % q.size()]; var n := a.distance_to(b); var t := left
		while t < n: var e := a.lerp(b, t / n); l.icon("disc", at(f, e.x, e.y, z), size, ink, k); k += 1; t += gap
		left = t - n


# ------------------------------------------------------------------ over the shop window
## Settles how a shop's sign will look: construction, typeface, paint, effect. No two shops get the same.
func look(s: Dictionary, w: float, wants := "") -> void:
	var tags: PackedStringArray = (s["tags"] as String).split(" "); var style := ""; var font := ""; var pi := 0; var fx := ""
	for i in 200:
		var tag := tags[rng.randi() % tags.size()]
		style = wants if wants != "" else choose("style", STYLES[tag]); font = choose("font", FONTS[tag]); pi = choose("paint", range(PAINT.size())); fx = choose("fx", FXS)
		if style in ["tiles", "discs", "pennants"] and (s["main"] as String).length() > (13 if w > 8 else 10):
			if wants == "": continue
			style = "plank"
		if not made.has([style, font, pi]): break
	made[[style, font, pi]] = true; log.append([s["name"], style, font, pi, fx])
	s["look"] = [style, font, pi, fx, [["", 0.0], ["", 0.0], ["", 0.0], ["swell", .35], ["bounce", .12], ["fan", .3], ["wave", .10]][rng.randi() % 7]]; s["paint"] = PAINT[pi]; s["font"] = font


## The sign over a shop, in the band w by h centred on f. Returns the construction, so the front can add an awning to suit.
func shop(f: Transform3D, w: float, h: float, s: Dictionary, wants := "") -> String:
	if not s.has("look"): look(s, w, wants)
	var l: Array = s["look"]; var p: Array = s["paint"]; bg = light(p[0])
	call("_" + (l[0] as String), f, w, h, s, p, l[1], l[3], l[4])
	return l[0]


func _plank(f: Transform3D, w: float, h: float, s: Dictionary, p: Array, font: String, fx: String, b: Array) -> void:
	var t := h * .84; var kind: String = ["", "cut", "scoop", "round"][rng.randi() % 4]; var e := shape(kind, w - .3, t)
	d.plate(f, shape(kind, w - .14, t + .16), .0, .08, K(p[3]), K(p[2])); d.plate(f, e, .06, .15, K(p[0]), K(p[2]))
	if rng.randf() < .5: d.edge(f, e, .09, .04, .165, K(p[3]))
	var i := t * .66; var both := w > 10.0 or (rng.randf() < .4 and w > 8)
	pic(near, s["icon"], at(f, -w * .5 + .4 + i * .5, 0, .17), i, p[3], p[2])
	if both: pic(near, s["icon"], at(f, w * .5 - .4 - i * .5, 0, .17), i, p[3], p[2])
	title(near, s, font, at(f, 0.0 if both else i * .5 + .1, 0, .17), w - 1.0 - i * (2.2 if both else 1.15), t * .74, inkfor(font, p[1], p[2], p[3], fx), b[0], b[1])


func _arch(f: Transform3D, w: float, h: float, s: Dictionary, p: Array, font: String, fx: String, _b: Array) -> void:
	var W := minf(w * .9, 9.0); var H := h * 1.12; var g := at(f, 0, h * .05); var e := shape("arch", W, H)
	d.plate(g, shape("arch", W + .22, H + .2), .0, .08, K(p[3]), K(p[2])); d.plate(g, e, .06, .16, K(p[0]), K(p[2])); d.edge(g, e, .08, .04, .175, K(p[3]))
	var sag := H * .38; var R := (W * W * .25 + sag * sag) / (2 * sag); var nm: String = s["name"] if (s["name"] as String).length() < 20 else s["main"]
	var q := Glyphs.fit(nm, font, W * .84, H * .40); var top := Glyphs.reach(nm, font).y * q
	near.line(nm, font, at(g, 0, H * .5 - .17 - top, .18), q, inkfor(font, p[1], p[2], p[3], fx), "arc", Glyphs.width(nm, font) * q / R)
	var low := -H * .5 + H * .2; var lt: String = s["line"]; var ls := minf(Glyphs.fit(lt, "staatliches", W * .46, H * .16), .3); centre(near, lt, "staatliches", at(g, 0, low, .18), ls, Glyphs.Coat.new(p[1], p[2], .0))
	for k: float in [-1.0, 1.0]: pic(near, s["icon"], at(g, k * W * .37, low + H * .05, .18), H * .30, p[3], p[2])


func _lightbox(f: Transform3D, w: float, h: float, s: Dictionary, p: Array, font: String, fx: String, b: Array) -> void:
	var kind: String = ["pill", "round", "cut", "slant"][rng.randi() % 4]; var W := w * .92; var H := h * .80; var e := shape(kind, W, H); var ink: String = p[0] if light(p[0]) < .42 else p[2]
	var paper: String = ["fff6e0", "fff0b8", "e8fbf4", "ffe6e0"][rng.randi() % 4]
	d.plate(f, e, .0, .30, G(paper), P(p[2])); d.edge(f, e, .03, .10, .315, K(ink)); d.edge(f, e, .17, .03, .315, K(p[3] if light(p[3]) < .7 else ink))
	var i := H * .60; pic(near, s["icon"], at(f, -W * .5 + .42 + i * .5, 0, .32), i, p[3] if light(p[3]) < .8 else p[0], ink, .95)
	var k := inkfor(font, ink, ink, p[3], fx if fx in ["inline", "bars"] else "", .9); k.w = 0.0
	title(near, s, font, at(f, i * .5 + H * .11, 0, .32), W - 1.0 - i - H * .22, H * .68, k, b[0], b[1])


## The letters of a name as separate pieces, each on its own backing.
func _pieces(f: Transform3D, w: float, h: float, s: Dictionary, p: Array, font: String, draw: Callable) -> void:
	var t: String = s["main"]; var n := t.length(); var lead: String = s["lead"]; var room := h * (.70 if lead != "" else .92); var q := minf((w - .5) / (n * 1.05), room); var x := -(n - 1) * q * .525
	var y := -h * .5 + room * .5 + .02
	if lead != "": centre(near, lead, "yellowtail", at(f, 0, h * .5 - h * .13, .06), minf(Glyphs.fit(lead, "yellowtail", w * .7, h * .24), .42), Glyphs.Coat.new("fff3dc", p[2], .06))
	near.lines.append([s["name"], font]); t = Glyphs.say(t, font)
	for i in n:
		if t[i] != " ": draw.call(at(f, x, y, .0), t[i], q, i)
		x += q * 1.05


func _letter(f: Transform3D, ch: String, font: String, s: float, ink: Glyphs.Coat) -> void:
	var r := Glyphs.reach(ch, font); near.glyph(font, ch, at(f, 0, -(r.x + r.y) * .5 * s), s, ink)


func _tiles(f: Transform3D, w: float, h: float, s: Dictionary, p: Array, font: String, _fx: String, _b: Array) -> void:
	var flap := rng.randf() < .3; var kind: String = ["", "round", "cut", "scoop"][rng.randi() % 4]; var set: Array = [[p[0], p[1]], [p[3], p[2]]] if not flap else [["26202f", "fffdf4"], ["26202f", "ffd35c"]]; var tilt := 0.0 if flap else rng.randf_range(.0, .09)
	if light(p[3]) < .35: set[1][1] = "fff3dc"
	_pieces(f, w, h, s, p, font, func(g: Transform3D, ch: String, q: float, i: int) -> void:
		var c: Array = set[i % 2]; var t := at(g, 0, 0 if flap else q * .03 * (1 if i % 2 == 0 else -1), .02, tilt * (1 if i % 2 == 0 else -1))
		d.plate(t, shape(kind, q * .97, q * .97), .0, .12, K(c[0]), K(p[2])); _letter(at(t, 0, 0, .135), ch, font, q * .60, Glyphs.Coat.new(c[1], p[2], .0, p[2], "", .8))
		if flap: d.slab(t, Vector3(-q * .48, -.012, .12), Vector3(q * .48, .012, .15), P("0f0c16")))


func _discs(f: Transform3D, w: float, h: float, s: Dictionary, p: Array, font: String, _fx: String, _b: Array) -> void:
	var kind: String = ["disc", "burst", "hex", "diamond", "drop"][rng.randi() % 5]; var big := 1.0 if kind != "diamond" else 1.18
	_pieces(f, w, h, s, p, font, func(g: Transform3D, ch: String, q: float, i: int) -> void:
		var a: String = p[0] if i % 2 == 0 else p[3]; var t := at(g, 0, q * .05 * (1 if i % 2 == 0 else -1), .02 + .05 * (i % 2)); var ink: String = p[1] if i % 2 == 0 else (p[2] if light(a) > .4 else "fff3dc")
		d.plate(t, shape(kind, q * big, q * big), .0, .10, K(a), K(p[2])); _letter(at(t, 0, -q * .05 if kind == "drop" else 0.0, .115), ch, font, q * (.50 if kind == "disc" else .42), Glyphs.Coat.new(ink, p[2], .0, p[2], "", .8)))


func _pennants(f: Transform3D, w: float, h: float, s: Dictionary, p: Array, font: String, _fx: String, _b: Array) -> void:
	var set := [p[0], p[3], p[1]]; var sq := rng.randf() < .4
	_pieces(f, w, h, s, p, font, func(g: Transform3D, ch: String, q: float, i: int) -> void:
		var a: String = set[i % 3]; var sag := q * .12 * sin(i * 1.3); var t := at(g, 0, sag, .05); var ink: String = p[2] if light(a) > .4 else "fff3dc"; var x := q * .49; var y := q * .5
		var e := PackedVector2Array([Vector2(-x, y), Vector2(-x, -y * .2), Vector2(0, -y), Vector2(x, -y * .2), Vector2(x, y)]) if not sq else PackedVector2Array([Vector2(-x * .8, y), Vector2(-x * .8, -y), Vector2(0, -y * .6), Vector2(x * .8, -y), Vector2(x * .8, y)])
		d.plate(t, e, .0, .04, K(a), K(p[2])); d.slab(t, Vector3(-q * .53, y - .03, -.01), Vector3(q * .53, y + .03, .07), P(p[2])); _letter(at(t, 0, q * .10, .055), ch, font, q * .50, Glyphs.Coat.new(ink, p[2], .0, p[2], "", .8)))


func _crest(f: Transform3D, w: float, h: float, s: Dictionary, p: Array, font: String, fx: String, _b: Array) -> void:
	var H := h * .56; var r := h * .52; d.slab(f, Vector3(-w * .5 + .12, -H * .5, .0), Vector3(w * .5 - .12, H * .5, .10), K(p[0]))
	for y: float in [-H * .5, H * .5 - .07]: d.slab(f, Vector3(-w * .5 + .06, y, .0), Vector3(w * .5 - .06, y + .07, .15), K(p[3]))
	var words := (s["name"] as String).split(" "); var ink := inkfor(font, p[1], p[2], p[3], fx); var kind: String = ["disc", "shield", "scoop", "hex", "drop", "burst"][rng.randi() % 6]; var x := 0.0
	if words.size() >= 2 and w > 6.5:
		var cut := 1; var low := 99.0
		for i in range(1, words.size()):
			var q := maxf(Glyphs.width(" ".join(words.slice(0, i)), font), Glyphs.width(" ".join(words.slice(i)), font))
			if q < low: low = q; cut = i
		var a := " ".join(words.slice(0, cut)); var b := " ".join(words.slice(cut)); var room := w * .5 - r - .30 - w * .035; var q := minf(Glyphs.fit(a, font, room, H * .66), Glyphs.fit(b, font, room, H * .66)) ; var wa := Glyphs.width(a, font) * q; var wb := Glyphs.width(b, font) * q; var gap := r + .18 + w * .008 + (room - maxf(wa, wb)) * .4
		centre(near, a, font, at(f, -gap - wa * .5, 0, .12), q, ink); centre(near, b, font, at(f, gap + wb * .5, 0, .12), q, ink); near.lines.append([s["name"], font])
	else: x = -w * .5 + r + .15; title(near, s, font, at(f, r + .1, 0, .12), w - r * 2 - .7, H * .7, ink)
	d.plate(at(f, x, 0), shape(kind, r * 2 + .16, r * 2 + .16), .0, .17, K(p[3]), K(p[2])); d.plate(at(f, x, 0), shape(kind, r * 2 - .08, r * 2 - .08), .15, .22, K(p[2]), K(p[2])); pic(near, s["icon"], at(f, x, 0, .24), r * (1.25 if kind != "burst" else 1.0), p[1], p[2])


func _neon(f: Transform3D, w: float, h: float, s: Dictionary, p: Array, font: String, _fx: String, b: Array) -> void:
	var a: String = choose("tube", TUBES); var c: String = choose("tube", TUBES); var W := w * .92; var H := h * .92; var e := shape(["round", "pill", "cut", "hex", "steps", "ticket"][rng.randi() % 6], W, H); var back: String = ["1a1428", "14202a", "241018", "101a14"][rng.randi() % 4]
	d.plate(f, e, .0, .12, P(back), P("0f0c16")); d.edge(f, e, .10, .045, .16, G(c))
	if rng.randf() < .5: d.edge(f, e, .19, .03, .16, G(a))
	var i := H * .62; var left := rng.randf() < .5; var k := -1.0 if left else 1.0
	near.icon(s["icon"], at(f, k * (W * .5 - .42 - i * .5), 0, .17), i, Glyphs.Coat.new(c, "0f0c16", .03, "ffffff", "neon", 1.0))
	title(near, s, font, at(f, -k * (i * .5 + .1), 0, .17), W - 1.35 - i, H * .62, Glyphs.Coat.new(a, Color(a).darkened(.7).to_html(false), .0 if font in FINE else .05, "ffffff", "" if font in FINE else "neon", 1.0), b[0], b[1])


func _marquee(f: Transform3D, w: float, h: float, s: Dictionary, p: Array, font: String, fx: String, _b: Array) -> void:
	var W := w * .88; var H := h * .80; var z := .85; var a: String = p[0] if light(p[0]) < .45 else p[2]
	d.slab(f, Vector3(-W * .5, -H * .5, .0), Vector3(W * .5, H * .5, z), K(a), G("fff3d0")); var e := shape("", W, H)
	d.edge(f, e, .0, .2, z + .015, K(a)); bulbs(near, f, e, .10, z + .03)
	d.slab(f, Vector3(-W * .5 + .15, -H * .5 - .02, .1), Vector3(W * .5 - .15, -H * .5, z - .1), G("ffe7a0"))
	for k: float in [-1.0, 1.0]: pic(near, s["icon"], f * Transform3D(Basis(Vector3.UP, k * PI * .5), Vector3(k * (W * .5 + .01), 0, z * .5)), minf(z * .78, H * .6), p[1], p[2])
	var ink := inkfor(font, "b8281f" if light(a) > .2 else a, "26202f", p[3], fx if fx in ["inline", "bars", "fade"] else "", .9); ink.w = 0.0
	title(near, s, font, at(f, 0, 0, z + .03), W - .75, H * .66, ink)
	if h > 1.7: d.plate(at(f, 0, H * .5), shape("burst", .9, .9), .3, .5, K(p[3]), K(p[2]), true); pic(near, "star", at(f, 0, H * .5, .52), .5, "fff3dc", p[2])


func _ribbon(f: Transform3D, w: float, h: float, s: Dictionary, p: Array, font: String, fx: String, b: Array) -> void:
	var W := w * .80; var H := h * .66; var dk := Color(p[0]).darkened(.28).to_html(false); var t := (w * .96 - W) * .5 + .55
	for k: float in [-1.0, 1.0]:
		var x0 := k * (W * .5 - .5); var x1 := k * (W * .5 - .5 + t); var y := -H * .5 - .16; var e := PackedVector2Array([Vector2(x0, y), Vector2(x1, y), Vector2(x1 - k * .38, y + H * .5), Vector2(x1, y + H), Vector2(x0, y + H)])
		if k < 0: e.reverse()
		d.plate(f, e, .0, .05, K(dk), K(p[2])); d.edge(f, e, .07, .035, .06, K(p[3]))
		var g := PackedVector2Array([Vector2(x0, y), Vector2(k * W * .5, -H * .5), Vector2(x0, -H * .5)])
		if k < 0: g.reverse()
		d.plate(f, g, .04, .09, K(p[2]), K(p[2]))
	var body := shape("", W, H); d.plate(f, body, .08, .16, K(p[0]), K(p[2])); d.edge(f, body, .06, .04, .17, K(p[3]))
	title(near, s, font, at(f, 0, 0, .18), W - .55, H * .78, inkfor(font, p[1], p[2], p[3], fx), b[0], b[1])
	if h > 1.5: pic(near, s["icon"], at(f, 0, H * .5 + .14, .2), .52, p[3], p[2])


func _burst(f: Transform3D, w: float, h: float, s: Dictionary, p: Array, font: String, fx: String, _b: Array) -> void:
	var k := 1.0 if rng.randf() < .4 else -1.0; var r := h * .58; var W := w * .93; var e := shape("slant", W - r, h * .68); var g := at(f, -k * r * .5, 0, .0, .025 * -k)
	d.plate(at(g, .08, -.1), e, .0, .08, K(p[2]), K(p[2])); d.plate(g, e, .06, .15, K(p[0]), K(p[2]))
	title(near, s, font, at(g, -k * r * .28, 0, .17), W - r * 2.1 - .4, h * .52, inkfor(font, p[1], p[2], p[3], fx), "fan", .28 if k < 0 else -.22)
	var c := at(f, k * (W * .5 - r * .9), 0); d.plate(c, shape("burst", r * 2.1, r * 2.1), .12, .22, K(p[3]), K(p[2])); d.plate(c, shape("disc", r * 1.36, r * 1.36), .2, .27, K(p[2]), K(p[2])); pic(near, s["icon"], at(c, 0, 0, .29), r * 1.0, p[1] if light(p[1]) > .4 else "fff3dc", p[2])


func _arrow(f: Transform3D, w: float, h: float, s: Dictionary, p: Array, font: String, fx: String, _b: Array) -> void:
	var W := w * .94; var H := h * 1.02; var k: float = s.get("door", 1.0); var g := f
	var e := shape("arrow", W, H)
	if k < 0:
		for i in e.size(): e[i].x = -e[i].x
		e.reverse()
	d.plate(g, e, .0, .22, K(p[0]), K(p[2])); d.edge(g, e, .02, .17, .235, K(p[2])); bulbs(near, g, e, .10, .25, .38, .15)
	title(near, s, font, at(g, -k * H * .24, 0, .24), W - H * .75 - .7, H * .44, inkfor(font, p[1], p[2], p[3], fx)); pic(near, s["icon"], at(g, k * (W * .5 - H * .42), 0, .24), H * .42, p[3], p[2])


func _channel(f: Transform3D, w: float, h: float, s: Dictionary, p: Array, font: String, fx: String, b: Array) -> void:
	# solid letters stood straight on the wall
	var c: String = p[1] if light(p[1]) > light(p[0]) else p[0]; var dk: String = p[2]; var i := h * .56
	d.slab(f, Vector3(-w * .5 + .1, -h * .5 + .04, .0), Vector3(w * .5 - .1, h * .5 - .04, .03), K(dk))
	pic(near, s["icon"], at(f, -w * .5 + .35 + i * .5, 0, .04), i, p[3], dk, .75, .12)
	var ink := inkfor(font, c, dk, Color(c).darkened(.55).to_html(false), fx if fx in ["fade", "shine", "split"] else "", .85, .14); ink.w = .0 if font in FINE else .03
	title(near, s, font, at(f, i * .5 + .1, 0, .04), w - 1.1 - i, h * .66, ink, b[0], b[1]); d.slab(f, Vector3(-w * .5 + .2, -h * .5 + .09, .0), Vector3(w * .5 - .2, -h * .5 + .15, .09), K(p[3]))


func _wood(f: Transform3D, w: float, h: float, s: Dictionary, p: Array, font: String, fx: String, b: Array) -> void:
	var n := 3; var ph := h * .94 / n; var burn := rng.randf() < .35; var k: String = choose("pine", PINES) if burn else choose("wood", WOODS)      # burnt letters want pale boards
	for i in n:
		var y := -h * .47 + i * ph; var x0 := -w * .5 + rng.randf_range(.08, .5); var x1 := w * .5 - rng.randf_range(.08, .5); var e := PackedVector2Array([Vector2(x0, y + .02), Vector2(x1 + rng.randf_range(-.1, .1), y + .02), Vector2(x1, y + ph - .02), Vector2(x0 + rng.randf_range(-.1, .1), y + ph - .02)])
		d.plate(f, e, .0, .13 + .02 * (i % 2), K(Color(k).lightened(rng.randf_range(-.0, .16)).to_html(false)), K("3a2218"))
		for x: float in [x0 + .3, x1 - .3]: near.icon("disc", at(f, x, y + ph * .5, .165), .10, Glyphs.Coat.new("3a2218", "26202f", .0))
	var ink := Glyphs.Coat.new("3a1c14", "3a1c14", .0, "26202f", "", .5) if burn else inkfor(font, "ffe7b0" if rng.randf() < .6 else p[1] if light(p[1]) > .5 else "fff3dc", "2a1610", p[3], fx, .7)
	var i2 := h * .58; pic(near, s["icon"], at(f, -w * .5 + .75 + i2 * .5, 0, .17), i2, "3a1c14" if burn else p[3] if light(p[3]) > .35 else "ffd35c", "2a1610")
	title(near, s, font, at(f, i2 * .5 + .2, 0, .17), w - 2.0 - i2, h * .72, ink, b[0], b[1])


func _gilt(f: Transform3D, w: float, h: float, s: Dictionary, _p: Array, font: String, fx: String, _b: Array) -> void:
	var back: String = ["141a24", "1c3028", "3a1018", "1a2040", "2c1430", "2a1c14"][rng.randi() % 6]; var W := w * .95; var H := h * .90; var e := shape(["scoop", "cut", "", "arch"][rng.randi() % 4], W, H); var au: String = ["f0c060", "ffd98a", "e8b04a"][rng.randi() % 3]
	d.plate(f, e, .0, .13, K(back), K("0f0c16")); d.edge(f, e, .07, .05, .145, K(au)); d.edge(f, e, .16, .018, .145, K(au))
	title(near, s, font, at(f, 0, .0, .15), W - 2.3, H * .66, Glyphs.Coat.new(au, "3a2410", .0 if font in FINE else .045, "a8641f", "" if font in FINE else ["split", "fade", "drop"][rng.randi() % 3] if fx != "" else "", .9))
	for k: float in [-1.0, 1.0]: near.icon(s["icon"], at(f, k * (W * .5 - .72), 0, .15), minf(H * .5, .82), Glyphs.Coat.new(au, "3a2410", .03, "26202f", "", .85))


func _awning(f: Transform3D, w: float, h: float, s: Dictionary, p: Array, _font: String, _fx: String, _b: Array) -> void:
	# the name goes on the canvas below; the wall above carries the picture
	d.slab(f, Vector3(-w * .5 + .1, -h * .5 + .04, .0), Vector3(w * .5 - .1, h * .5 - .04, .03), K(p[2])); var q := h * .40; var kind: String = ["disc", "burst", "scoop", "hex"][rng.randi() % 4]
	d.plate(f, shape(kind, h * .96, h * .96), .02, .14, K(p[3]), K(p[2])); d.plate(f, shape("disc", h * .74, h * .74), .12, .18, K(p[0]), K(p[2])); pic(near, s["icon"], at(f, 0, 0, .2), h * .58, p[1], p[2])
	var t: String = s["word"]; var l2: String = s["line"]; var room := w * .5 - h * .5 - .5; var a := minf(Glyphs.fit(t, "staatliches", room, q), Glyphs.fit(l2, "staatliches", room, q)) * 1.0
	for k: Array in [[-1.0, t], [1.0, l2]]: centre(near, k[1], "staatliches", at(f, float(k[0]) * (h * .5 + .22 + room * .5), 0, .05), minf(Glyphs.fit(k[1], "staatliches", room, q), a * 1.8), Glyphs.Coat.new("fff3dc", p[2], .0))


func _boomerang(f: Transform3D, w: float, h: float, s: Dictionary, p: Array, font: String, fx: String, b: Array) -> void:
	var W := w * .90; var H := h * 1.02; var e := shape("googie", W, H)
	d.plate(at(f, .14, -.12), e, .0, .06, K(p[3]), K(p[2])); d.plate(f, e, .05, .15, K(p[0]), K(p[2]))
	title(near, s, font, at(f, 0, 0, .17, .035), W - 1.7, H * .52, inkfor(font, p[1], p[2], p[3], fx), b[0], b[1])
	for k: Array in [[-.44, .30, .55, "atom"], [.45, -.30, .42, "spark"], [.40, .36, .30, "spark"]]: pic(near, k[3], at(f, W * float(k[0]), H * float(k[1]), .19), float(k[2]) * h * .55, p[3] if light(p[3]) > .4 else "ffd35c", p[2])


func _ticket(f: Transform3D, w: float, h: float, s: Dictionary, p: Array, font: String, fx: String, b: Array) -> void:
	var W := w * .94; var H := h * .84; var e := shape("ticket", W, H); var i := H * .52
	d.plate(f, e, .0, .12, K(p[0]), K(p[2])); d.edge(f, e, .08, .035, .13, K(p[2]))
	for k: float in [-1.0, 1.0]:
		for j in 5: d.slab(f, Vector3(k * (W * .5 - H * .95) - .02, -H * .42 + j * H * .18, .12), Vector3(k * (W * .5 - H * .95) + .02, -H * .42 + j * H * .18 + H * .10, .135), K(p[1]))
		pic(near, s["icon"] if k < 0 else "star", at(f, k * (W * .5 - H * .58), 0, .14), i, p[3], p[2])
	title(near, s, font, at(f, 0, 0, .14), W - H * 2.1, H * .72, inkfor(font, p[1], p[2], p[3], fx), b[0], b[1])


func _oval(f: Transform3D, w: float, h: float, s: Dictionary, p: Array, font: String, fx: String, _b: Array) -> void:
	var W := minf(w * .72, h * 3.6); var H := h * 1.06; var e := shape("oval", W, H); var side := (w - W) * .5
	d.slab(f, Vector3(-w * .5 + .15, -h * .17, .0), Vector3(w * .5 - .15, h * .17, .07), K(p[2])); d.plate(f, shape("oval", W + .2, H + .18), .0, .10, K(p[3]), K(p[2])); d.plate(f, e, .08, .17, K(p[0]), K(p[2])); d.edge(f, e, .09, .035, .18, K(p[3]))
	title(near, s, font, at(f, 0, 0, .19), W * .74, H * .52, inkfor(font, p[1], p[2], p[3], fx))
	if side > .8:
		for k: float in [-1.0, 1.0]: near.icon("scroll" if rng.randf() < .5 else s["icon"], at(f, k * (W * .5 + side * .5), 0, .08), minf(side * .78, h * .30 if side < 1.0 else .8), Glyphs.Coat.new("ffd98a", p[2], .0))


func _sunset(f: Transform3D, w: float, h: float, s: Dictionary, p: Array, font: String, _fx: String, b: Array) -> void:
	var hot: Array = [["ffd35c", "ff9a4a", "e0574a", "8a2f5f"], ["9af0e0", "4fb8c0", "3a7fb0", "3a3f8a"], ["ffe7b0", "f2b632", "c8702f", "7a3a24"], [p[3], p[0], p[2], p[3]], ["ff9ac0", "d9488a", "7a3aa0", "2f2f7a"], ["d8e86a", "7fb04a", "2f8f6a", "1f5f6a"]][rng.randi() % 6]
	d.slab(f, Vector3(-w * .5 + .1, -h * .5 + .03, .0), Vector3(w * .5 - .1, h * .5 - .03, .03), K("26202f" if rng.randf() < .5 else "f7eeda")); var r := h * .47; var sun := PackedVector2Array(); _arc(sun, 0, -h * .06, r, r, 0, 180, 14); d.plate(f, sun, .02, .06, K(hot[0]), K(hot[2]))
	for i in 4: d.slab(f, Vector3(-w * .5 + .1, -h * .06 - (i + 1) * h * .10, .03), Vector3(w * .5 - .1, -h * .06 - i * h * .10, .08 - i * .008), K(hot[i]))
	title(near, s, font, at(f, 0, 0, .12), w - .9, h * .66, Glyphs.Coat.new("fffdf4", "26202f", .0 if font in FINE else .095, hot[1], "" if font in FINE else ["dots", "bars", "fade", "shine"][rng.randi() % 4], .8), b[0], b[1])
	if font in FINE: d.slab(f, Vector3(-w * .5 + .1, -h * .36, .07), Vector3(w * .5 - .1, h * .36, .10), K("26202f"))


func _cutout(f: Transform3D, w: float, h: float, s: Dictionary, p: Array, font: String, fx: String, b: Array) -> void:
	# a big painted cut-out of what they sell, and the name beside it
	var k := -1.0 if rng.randf() < .6 else 1.0; var i := h * 1.12; var c: String = p[0] if light(p[0]) > .12 else p[3]
	d.slab(f, Vector3(-w * .5 + .1, -h * .5 + .03, .0), Vector3(w * .5 - .1, h * .5 - .03, .03), K(p[2] if light(p[2]) < .3 else DARK))
	near.icon(s["icon"], at(f, k * (w * .5 - .2 - i * .5), h * .05, .10), i, Glyphs.Coat.new(c, "fff3dc", .06, Color(c).darkened(.5).to_html(false), "", .85, .14))
	title(near, s, font, at(f, -k * i * .5, h * .02, .05), w - i - .75, h * .66, inkfor(font, "fff3dc" if light(p[1]) < .5 else p[1], DARK, p[3], fx), b[0], b[1])
	d.slab(f, Vector3(-k * i * .5 - (w - i) * .36, -h * .43, .02), Vector3(-k * i * .5 + (w - i) * .36, -h * .43 + .055, .07), K(p[3]))


func _pop(f: Transform3D, w: float, h: float, s: Dictionary, p: Array, font: String, _fx: String, b: Array) -> void:
	var W := w * .90; var H := h * 1.18; var c: String = p[0]; var ink: String = p[1]
	d.slab(f, Vector3(-w * .5 + .1, -h * .32, .0), Vector3(w * .5 - .1, h * .32, .03), K(p[3]))
	d.plate(at(f, .07, -.07), shape("spikes", W + .18, H + .16), .0, .06, K(p[2]), K(p[2])); d.plate(f, shape("spikes", W, H), .05, .13, K(c), K(p[2])); d.plate(f, shape("spikes", W * .93, H * .86), .12, .15, K(Color(c).lightened(.18).to_html(false)), K(p[2]))
	title(near, s, font, at(f, 0, 0, .17, .045), W * .74, H * .46, Glyphs.Coat.new(ink, "26202f" if light(ink) > .3 else "fffdf4", .0 if font in FINE else .09, p[3], "" if font in FINE else "dots", .8), b[0], b[1])


func _painted(f: Transform3D, w: float, h: float, s: Dictionary, p: Array, font: String, _fx: String, b: Array) -> void:
	# paint straight on brick, worn by the weather
	d.slab(f, Vector3(-w * .5 + .1, -h * .5 + .03, .0), Vector3(w * .5 - .1, h * .5 - .03, .03), Mesher.col(["a94f3e", "8f5a4c", "b0866a", "6f5a6a", "c2805f"][rng.randi() % 5], Mesher.BRICK)); var c: String = p[1] if light(p[1]) > .55 else "fff3dc"
	title(near, s, font, at(f, 0, 0, .05), w - 2.6, h * .74, Glyphs.Coat.new(c, DARK, .0, p[3], "worn", .6), b[0], b[1])
	near.icon(s["icon"], at(f, -w * .5 + .8, 0, .05), minf(h * .5, .95), Glyphs.Coat.new(c, DARK, .0, p[3], "worn", .6))
	near.icon((s["show"] as PackedStringArray)[1], at(f, w * .5 - .8, 0, .05), minf(h * .5, .95), Glyphs.Coat.new(c, DARK, .0, p[3], "worn", .6))


func _deco(f: Transform3D, w: float, h: float, s: Dictionary, p: Array, font: String, fx: String, _b: Array) -> void:
	var W := w * .92; var H := h * 1.04; var e := shape("steps", W, H)
	d.plate(f, shape("steps", W + .2, H + .16), .0, .07, K(p[3]), K(p[2])); d.plate(f, e, .05, .15, K(p[0]), K(p[2]))
	for k: float in [-1.0, 1.0]:
		for j in 3: d.slab(f, Vector3(k * (W * .5 - .22 - j * .17) - .04, -H * .5 + .08, .14), Vector3(k * (W * .5 - .22 - j * .17) + .04, H * (.02 if j < 1 else .02 + j * .10), .20), K(p[3]))
	title(near, s, font, at(f, 0, -H * .05, .17), W - 1.7, H * .60, inkfor(font, p[1], p[2], p[3], fx)); pic(near, s["icon"], at(f, 0, H * .5 + .08, .18), h * .36, p[3], p[2])


func _rail(f: Transform3D, w: float, h: float, s: Dictionary, p: Array, font: String, _fx: String, _b: Array) -> void:
	# solid letters standing on a steel rail in front of a panelled wall
	var wall_: String = p[0]; var c: String = p[1]
	if absf(light(wall_) - light(c)) < .38 or light(wall_) > .5: wall_ = p[2]; c = p[1] if light(p[1]) > .55 else p[0] if light(p[0]) > .55 else "fff3dc"
	var z := .42; var nm: String = s["name"]; var i := h * .46; var q := Glyphs.fit(nm, font, w - 1.3 - i * 2.2, h * .60); var len := w * .5 - .25; var y := -h * .5 + h * .20 - minf(Glyphs.reach(nm, font).x, 0.0) * q
	d.slab(f, Vector3(-w * .5 + .1, -h * .5 + .03, .0), Vector3(w * .5 - .1, h * .5 - .03, .03), K(wall_)); var n := maxi(int(w / .62), 6); var dk := K(Color(wall_).darkened(.16).to_html(false))
	for j in range(1, n, 2): var x := -w * .5 + .1 + j * (w - .2) / n; d.slab(f, Vector3(x, -h * .5 + .03, .02), Vector3(x + (w - .2) / n, h * .5 - .03, .04), dk)
	d.slab(f, Vector3(-len, -h * .5 + h * .11, z - .1), Vector3(len, -h * .5 + h * .17, z + .04), K(p[3])); d.slab(f, Vector3(-len, h * .5 - h * .13, .0), Vector3(len, h * .5 - h * .08, .07), K(p[3]))
	for k in 5: var x := lerpf(-len + .2, len - .2, k / 4.0); d.slab(f, Vector3(x - .03, -h * .5 + h * .11, .0), Vector3(x + .03, -h * .5 + h * .16, z - .05), P(DARK))
	near.line(nm, font, at(f, 0, y, z - .06), q, Glyphs.Coat.new(c, p[2], .0 if font in FINE else .04, Color(c).darkened(.5).to_html(false), "", .9, .12))
	for k: float in [-1.0, 1.0]: d.plate(at(f, k * (len - i * .55), .0, .0), shape("disc", i * 1.25, i * 1.25), .03, .12, K(p[3]), K(p[2])); pic(near, s["icon"], at(f, k * (len - i * .55), .0, .13), i * .82, p[1] if absf(light(p[1]) - light(p[3])) > .2 else p[2], p[2])


func _checker(f: Transform3D, w: float, h: float, s: Dictionary, p: Array, font: String, fx: String, b: Array) -> void:
	var H := h * .92; var q := .2; var n := int((w - .2) / q); var haz := rng.randf() < .35
	d.slab(f, Vector3(-w * .5 + .1, -H * .5, .0), Vector3(w * .5 - .1, H * .5, .10), K(p[0]))
	for row in ([0, 1] if not haz else [0]):
		for y0: float in [-H * .5 + row * q, H * .5 - (row + 1) * q]:
			for i in range(row, n, 2):
				var x := -n * q * .5 + i * q
				if haz: d.plate(at(f, x + q * .5, y0 + q * .5), PackedVector2Array([Vector2(-q * .7, -q * .5), Vector2(q * .3, -q * .5), Vector2(q * .7, q * .5), Vector2(-q * .3, q * .5)]), .10, .112, K(p[2]), K(p[2]))
				else: d.slab(f, Vector3(x, y0, .1), Vector3(x + q, y0 + q, .111), K(p[2]))
	var i2 := H * .48; pic(near, s["icon"], at(f, -w * .5 + .35 + i2 * .5, 0, .12), i2, p[3], p[2]); title(near, s, font, at(f, i2 * .5, 0, .12), w - 1.1 - i2, H * (.46 if not haz else .56), inkfor(font, p[1], p[2], p[3], fx), b[0], b[1])


func _cloud(f: Transform3D, w: float, h: float, s: Dictionary, p: Array, font: String, fx: String, b: Array) -> void:
	var W := w * .92; var H := h * 1.08; d.plate(at(f, .09, -.09), shape("cloud", W, H), .0, .06, K(p[2]), K(p[2])); d.plate(f, shape("cloud", W, H), .05, .14, K(p[0]), K(p[2]))
	var i := H * .44; pic(near, s["icon"], at(f, -W * .5 + .55 + i * .5, 0, .16), i, p[3], p[2]); title(near, s, font, at(f, i * .5, 0, .16), W - 1.9 - i, H * .52, inkfor(font, p[1], p[2], p[3], fx), b[0], b[1])


func _panels(f: Transform3D, w: float, h: float, s: Dictionary, p: Array, font: String, fx: String, b: Array) -> void:
	# a strip of comic panels: picture, name, bang
	var W := w - .3; var H := h * .90; var q := H * 1.0; d.slab(f, Vector3(-W * .5, -H * .5, .0), Vector3(W * .5, H * .5, .07), K("fffdf4"))
	var a := at(f, -W * .5 + q * .5, 0); d.slab(a, Vector3(-q * .44, -H * .44, .06), Vector3(q * .42, H * .44, .10), K(p[3])); near.icon("burst", at(a, 0, 0, .105), q * .84, Glyphs.Coat.new(Color(p[3]).lightened(.35).to_html(false), DARK, .0)); pic(near, s["icon"], at(a, 0, 0, .12), q * .62, p[0], DARK)
	var c := at(f, W * .5 - q * .5, 0); d.slab(c, Vector3(-q * .42, -H * .44, .06), Vector3(q * .44, H * .44, .10), K(p[2])); near.icon("burst", at(c, 0, 0, .105), q * .86, Glyphs.Coat.new("ffd35c", DARK, .03)); var bang: String = ["POW", "ZAP", "WOW", "YUM", "BAM", "HEY"][rng.randi() % 6]; centre(near, bang, "bangers", at(c, 0, 0, .12, .16), Glyphs.fit(bang, "bangers", q * .52, q * .4), Glyphs.Coat.new("d9342a", DARK, .07))
	d.slab(f, Vector3(-W * .5 + q, -H * .44, .06), Vector3(W * .5 - q, H * .44, .10), K(p[0])); title(near, s, font, at(f, 0, 0, .12), W - q * 2 - .35, H * .62, inkfor(font, p[1], p[2], p[3], fx), b[0], b[1])


func _chalk(f: Transform3D, w: float, h: float, s: Dictionary, p: Array, font: String, _fx: String, b: Array) -> void:
	var W := w * .92; var H := h * .94; var wood: String = choose("wood", WOODS); d.slab(f, Vector3(-W * .5, -H * .5, .0), Vector3(W * .5, H * .5, .14), K(wood), K(wood)); d.slab(f, Vector3(-W * .5 + .12, -H * .5 + .12, .1), Vector3(W * .5 - .12, H * .5 - .12, .15), K("2f3f3a"))
	var i := H * .5; title(near, s, font, at(f, 0, .04, .165), W - 1.1 - i * 2, H * .62, Glyphs.Coat.new("f4f0e0", DARK, .0, p[3], "worn", .7), b[0], b[1])
	for k: Array in [[-1.0, s["icon"], p[3] if light(p[3]) > .5 else "ffd35c"], [1.0, (s["show"] as PackedStringArray)[1], "9af0e0"]]: near.icon(k[1], at(f, float(k[0]) * (W * .5 - .3 - i * .5), 0, .165), i, Glyphs.Coat.new(k[2], DARK, .0, DARK, "worn", .7))


# ------------------------------------------------------------------ out over the pavement
## A board on an iron bracket, seen as you walk along. f is on the wall at the height of the board's middle.
func hanger(f: Transform3D, s: Dictionary, size := 1.15) -> void:
	var p: Array = s["paint"]; var kind: String = choose("board", BOARDS); var g := f * Transform3D(Basis(Vector3.UP, PI * .5), Vector3(0, 0, .28 + size * .5)); var top := size * .5 + .16
	d.slab(f, Vector3(-.03, top, .0), Vector3(.03, top + .06, .36 + size), P(DARK)); d.slab(f, Vector3(-.03, top - .32, .0), Vector3(.03, top + .22, .05), P(DARK))
	for x: float in [-size * .3, size * .3]: d.slab(g, Vector3(x - .02, size * .36, -.02), Vector3(x + .02, top, .02), P(DARK))
	var wide := size * (1.12 if kind in ["oval", "round", "arch", "hex", "cut"] else 1.0); var tall := size * (.86 if kind in ["oval", "hex"] else 1.0)
	if kind == "lantern":
		for q in 2: d.slab(g * Transform3D(Basis(Vector3.UP, q * PI), Vector3.ZERO), Vector3(-size * .42, -size * .46, .0), Vector3(size * .42, size * .46, .2), K(p[2]), G("fff0c0"))
		kind = ""; wide = size * .84; tall = size * .92
		for q in 2: pic(near, s["icon"], g * Transform3D(Basis(Vector3.UP, q * PI), Vector3(0, 0, .22 * (1 - q * 2))), size * .62, p[0] if light(p[0]) < .6 else p[2], p[2], 1.0)
		return
	d.plate(g, shape(kind, wide + .12, tall + .12), -.05, .05, K(p[3]), K(p[2]), true); d.plate(g, shape(kind, wide, tall), -.08, .08, K(p[0]), K(p[2]), true)
	var word: String = s["word"]; var small := rng.randf() < .45 and kind in ["round", "", "cut", "scoop", "arch", "shield"] and word.length() < 11
	for q in 2:
		var h := g * Transform3D(Basis(Vector3.UP, q * PI), Vector3(0, 0, .10 * (1 - q * 2)))
		pic(near, s["icon"], at(h, 0, size * (.12 if small else .0) - (size * .1 if kind == "drop" else 0.0)), size * (.52 if small else .66 if not kind in ["diamond", "burst", "drop"] else .5), p[1], p[2])
		if small: centre(near, word, "staatliches", at(h, 0, -size * .30), Glyphs.fit(word, "staatliches", size * .72, size * .17), Glyphs.Coat.new(p[1], p[2], .0))


## A tall lit sign standing out from a building, letters down both sides. p is the middle of its inner edge.
func blade(t: String, pic_: String, p: Vector3, out: Vector3, tall: float) -> void:
	t = t.to_upper(); var f := wall(p, out); var font: String = choose("bladefont", ["limelight", "bungee", "righteous", "alfa-slab-one", "luckiest-guy", "bowl", "staatliches", "black-ops-one", "fascinate", "audiowide", "rammetto-one", "monoton", "bungee-inline", "holtwood-one-sc", "chango"].filter(func(q: String) -> bool: return q != "bowl"))
	var n := t.length(); var W := clampf(tall / (n * 1.12 + 2.6) * 1.55, 1.4, 2.7); var body := tall - W; var step := (body - .7) / n; var s := minf(step * .80, W * .60)
	for ch in Glyphs.say(t, font): s = minf(s, W * .70 / maxf(Glyphs.width(ch, font), .1))
	var kind: String = choose("blade", ["head", "arrow", "fin", "step", "zig", "pill", "wave"])
	var paint: Array = PAINT[choose("bladepaint", [0, 1, 2, 5, 6, 9, 11, 14, 15, 19, 21, 24, 26, 27, 29, 31])]; var tube: String = choose("tube", TUBES); var x := W * .5; var y := tall * .5; var e := PackedVector2Array()
	match kind:
		"head": e = PackedVector2Array([Vector2(-x * .8, -y), Vector2(x * .8, -y), Vector2(x * .8, y - W)]); _arc(e, 0, y - W * .5, x * 1.12, x * 1.12, -44, 224, 14); e.append(Vector2(-x * .8, y - W))
		"arrow": e = PackedVector2Array([Vector2(0, -y - W * .55), Vector2(x * 1.35, -y + W * .15), Vector2(x * .8, -y + W * .15), Vector2(x * .8, y), Vector2(-x * .8, y), Vector2(-x * .8, -y + W * .15), Vector2(-x * 1.35, -y + W * .15)])
		"fin": e = PackedVector2Array([Vector2(-x, -y), Vector2(x * .35, -y), Vector2(x, y * .55), Vector2(x * 1.2, y), Vector2(-x, y * .92)])
		"step": e = PackedVector2Array([Vector2(-x * .8, -y), Vector2(x * .8, -y), Vector2(x * .8, y - W * .9), Vector2(x * 1.15, y - W * .9), Vector2(x * 1.15, y - W * .35), Vector2(x * .7, y - W * .35), Vector2(x * .7, y), Vector2(-x * .7, y), Vector2(-x * .7, y - W * .35), Vector2(-x * 1.15, y - W * .35), Vector2(-x * 1.15, y - W * .9), Vector2(-x * .8, y - W * .9)])
		"zig":
			var k := maxi(n, 4)
			for i in k + 1: e.append(Vector2(x * (.72 if i % 2 == 0 else 1.05), -y + tall * i / k))
			for i in k + 1: e.append(Vector2(-x * (.72 if i % 2 == 0 else 1.05), y - tall * i / k))
		"pill": e = shape("pill", W * .92, tall)
		_:
			for i in 9: e.append(Vector2(x * (.86 + .14 * sin(i * 1.57)), -y + tall * i / 8))
			for i in 9: e.append(Vector2(-x * (.86 + .14 * sin(i * 1.57)), y - tall * i / 8))
	var g := f * Transform3D(Basis(Vector3.UP, PI * .5), Vector3(0, 0, W * .5 * 1.2 + .5)); m.plate(g, e, -.24, .24, K(paint[0]), K(paint[2]), true)
	for v: float in [-y * .7, 0, y * .7]: m.slab(f, Vector3(-.08, v - .08, -.3), Vector3(.08, v + .08, .5 + W * .3), P(DARK))
	var neon := rng.randf() < .55; var ink := Glyphs.Coat.new(tube if neon else paint[1], paint[2], .0 if font in FINE else .06, "ffffff" if neon else paint[3], "" if font in FINE else "neon" if neon else "shine", 1.0)
	for q in 2:
		var h := g * Transform3D(Basis(Vector3.UP, q * PI), Vector3(0, 0, .26 * (1 - q * 2))); var er := e
		if q == 1:
			er = PackedVector2Array()
			for v in e: er.append(Vector2(-v.x, v.y))
			er.reverse()
		m.edge(h, er, .07, .07, .015, G(tube)); if W > 1.8 and kind in ["head", "pill", "step"]: bulbs(far, h, er, .26, .03, .6, .2)
		far.icon(pic_, at(h, 0, y - W * (.5 if kind == "head" else .62), .03), W * .66, Glyphs.Coat.new(paint[3], paint[2], .05, "ffffff", "", 1.0)); far.stack(t, font, at(h, 0, -W * .5 + (.0 if kind != "head" else -.1), .03), s, step, ink)
	log.append([t, "blade " + kind, font, paint[0], tube])


## Freestanding letters on a rooftop frame.
func roof(t: String, pic_: String, p: Vector3, yaw: float, w: float, tall := 6.5) -> void:
	var f := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), p); var font: String = choose("rooffont", ["limelight", "lobster", "bungee", "shrikhand", "righteous", "alfa-slab-one", "bangers", "pacifico", "luckiest-guy", "black-ops-one", "yellowtail", "audiowide", "rye", "racing-sans-one", "leckerli-one", "fascinate", "titan-one", "staatliches", "oleo-script", "bungee-inline"])
	var kind: String = choose("roof", ["bare", "ring", "swoosh", "sun", "board", "arch"]); var tube: String = choose("tube", TUBES); var c: String = choose("rooffill", ["ffe07a", "ff7f6a", "9af0e0", "fffdf4", "ff9ac0", "ffb36a", "b8e07a", "c8b0ff"]); var i := 0.0
	var s := clampf(Glyphs.fit(t, font, w * (.80 if kind != "bare" else .96), tall), 1.0, 5.2); var half := Glyphs.width(t, font) * s * .5; var y := .9; var r := Glyphs.reach(t, font); var foot := y - minf(r.x, 0.0) * s; i = s * 1.5 * (0.0 if kind == "bare" or kind == "arch" else 1.0); var cx := i * .55
	if kind == "board": m.plate(at(f, 0, foot + s * .5, -.35), shape(["round", "pill", "steps", "hex", "slant"][rng.randi() % 5], (half + i * .55) * 2 + s, s * 1.9), .0, .25, K(["26304f", "4b2148", "1f4f4b", "7a2230", "2a2438"][rng.randi() % 5]), P(DARK), true)
	for k in 4:
		var x := lerpf(-half, half, k / 3.0) + cx; m.beam(f * Vector3(x, 0, -.3), f * Vector3(x, foot + s * 1.02, -.3), .20, P(DARK)); m.beam(f * Vector3(x, foot + s * .8, -.35), f * Vector3(x, 0, -s * .8 - .3), .16, P(DARK))
	for v: float in [y - .1, foot + s * .5]: m.beam(f * Vector3(cx - half - .3, v, -.3), f * Vector3(cx + half + .3, v, -.3), .16, P(DARK))
	var ink := Glyphs.Coat.new(c, DARK, .0 if font in FINE else .05, Color(c).darkened(.55).to_html(false), "" if font in FINE else ["", "shine", "fade", "split"][rng.randi() % 4], 1.0, s * .10)
	var bk := Glyphs.Coat.new(c, DARK, ink.w, ink.two.to_html(false), "", 1.0)
	far.line(t, font, at(f, cx, foot, .0), s, ink, "arc" if kind == "arch" else "", .45); far.line(t, font, f * Transform3D(Basis(Vector3.UP, PI), Vector3(cx, foot, -.42 if kind != "board" else -.40)), s, bk, "arc" if kind == "arch" else "", .45)
	if kind == "swoosh": m.plate(at(f, cx, foot - s * .22, -.05), _swoosh(half, s), .0, .12, G(tube), G(tube), true)
	if i > 0.0:
		var e := at(f, cx - half - i * .62, foot + s * .5, .0)
		if kind == "ring" or kind == "sun": m.plate(e, shape("disc" if kind == "ring" else "burst", i * 1.15, i * 1.15), -.2, .0, K(["d9483b", "2f8f8a", "3a5f9a", "8a4f9f"][rng.randi() % 4]), P(DARK), true); m.edge(e, shape("disc", i * 1.12, i * 1.12), .0, .12, .02, G(tube))
		far.icon(pic_, at(e, 0, 0, .04), i * .74, Glyphs.Coat.new("fff3dc", DARK, .05, DARK, "", 1.0, .12)); far.icon(pic_, e * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -.3)), i * .74, Glyphs.Coat.new("fff3dc", DARK, .05, DARK, "", 1.0)); m.beam(e * Vector3(0, -foot - s * .5, -.3), e * Vector3(0, 0, -.3), .2, P(DARK))
	log.append([t, "roof " + kind, font, c, tube])


## Painted advertising. a is [headline, small print, picture]; p is the foot of its legs.
func billboard(a: Array, p: Vector3, yaw: float, w := 9.0, legs := 2.2) -> void:
	var f := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), p); var h := w * .46; var q: Array = PAINT[choose("adpaint", range(PAINT.size()))]; var bg: String = q[0]; var ink: String = q[1]; var dk: String = q[2]; var ac: String = q[3]
	var kind: String = choose("ad", ["burst", "split", "stripes", "spot", "sunset", "panel", "rays", "dots", "band", "giant"]); var font: String = choose("adfont", ["lobster", "bangers", "luckiest-guy", "chango", "shrikhand", "limelight", "alfa-slab-one", "pacifico", "racing-sans-one", "titan-one", "fascinate", "rammetto-one", "knewave", "ultra", "oleo-script", "spicy-rice", "righteous", "bungee", "leckerli-one", "holtwood-one-sc", "abril-fatface", "slackey", "kaushan-script", "creepster" if (a[0] as String).length() < 9 else "chewy"])
	for x: float in [-w * .36, w * .36]: m.beam(f * Vector3(x, 0, -.32), f * Vector3(x, legs + h * .9, -.32), .28, P(DARK))
	for x: float in [-w * .36, w * .36]: m.beam(f * Vector3(x, legs + h * .5, -.4), f * Vector3(x, 0, -h * .5), .16, P(DARK))
	var g := at(f, 0, legs + h * .5); m.slab(g, Vector3(-w * .5 - .2, -h * .5 - .2, -.22), Vector3(w * .5 + .2, h * .5 + .2, .0), K("f7eeda") if rng.randf() < .6 else K(dk)); m.quad(g * Vector3(w * .5 + .2, -h * .5 - .2, -.22), g * Vector3(-w * .5 - .2, -h * .5 - .2, -.22), g * Vector3(-w * .5 - .2, h * .5 + .2, -.22), g * Vector3(w * .5 + .2, h * .5 + .2, -.22), -g.basis.z, P(DARK))
	m.slab(g, Vector3(-w * .5, -h * .5, .0), Vector3(w * .5, h * .5, .05), K(bg)); m.slab(f, Vector3(-w * .5, legs - .42, -.1), Vector3(w * .5, legs - .3, .7), P(DARK))
	var side := 1.0 if rng.randf() < .5 else -1.0; var ix := side * w * .30; var tx := -side * w * .18; var tw := w * .56; var pale := Color(bg).lerp(Color(ac), .45).to_html(false); var is_ := h * .80; var iy := 0.0
	match kind:
		"burst": m.plate(at(g, ix, 0), shape("burst", h * 1.08, h * .98), .05, .08, K(ac), K(ac)); is_ = h * .58
		"split":
			var e := PackedVector2Array([Vector2(side * w * .06, -h * .5), Vector2(side * w * .5, -h * .5), Vector2(side * w * .5, h * .5), Vector2(side * w * .16, h * .5)])
			if side < 0: e.reverse()
			m.plate(g, e, .05, .07, K(ac), K(ac))
		"stripes":
			for i in 5: var x := -w * .5 + i * w * .2; m.plate(g, PackedVector2Array([Vector2(x, -h * .5), Vector2(x + w * .09, -h * .5), Vector2(minf(x + w * .19, w * .5), h * .5), Vector2(x + w * .10, h * .5)]), .05, .065, K(Color(bg).lerp(Color(ac), .22).to_html(false)), K(bg))
		"spot": m.plate(at(g, ix, 0), shape("disc", h * .92, h * .92), .05, .08, K(pale), K(ac)); is_ = h * .66
		"sunset":
			for i in 4: m.slab(g, Vector3(-w * .5, -h * .5 + i * h * .09, .05), Vector3(w * .5, -h * .5 + (i + 1) * h * .09, .065), K(Color(ac).lerp(Color(bg), i * .24).to_html(false)))
		"panel": m.slab(g, Vector3(ix - w * .17, -h * .42, .05), Vector3(ix + w * .17, h * .42, .08), K("fffdf4")); m.slab(g, Vector3(ix - w * .155, -h * .38, .07), Vector3(ix + w * .155, h * .38, .10), K(ac)); is_ = h * .60
		"rays":
			for i in 7: var t0 := i * TAU / 14 - PI * .5 * side + (0.0 if side > 0 else PI * .0); var t1 := t0 + .20; m.tri(g * Vector3(ix, 0, .07), g * Vector3(ix + cos(t0 * 2.0) * h * .5, sin(t0 * 2.0) * h * .48, .07), g * Vector3(ix + cos(t1 * 2.0) * h * .5, sin(t1 * 2.0) * h * .48, .07), g.basis.z, K(pale))
			is_ = h * .62
		"dots":
			for i in 14:
				for j in 3: far.icon("disc", at(g, side * (w * .5 - .2 - i * w * .035), -h * .42 + j * h * .42, .09), h * maxf(.30 - i * .021, .04), Glyphs.Coat.new(pale, pale, .0))
		"band": m.slab(g, Vector3(-w * .5, -h * .5, .05), Vector3(w * .5, -h * .16, .07), K(ac)); is_ = h * .74
		"giant": is_ = h * 1.16; ix = side * w * .32; iy = -h * .02
	var far_ink := K(bg); var over: String = ink; var pc: String = ink
	if kind in ["burst", "split", "panel"]: pc = bg if absf(light(bg) - light(ac)) > .18 else "fffdf4"
	if kind == "giant": pc = ac
	far.icon(a[2], at(g, ix, iy, .11, rng.randf_range(-.12, .12)), minf(is_, w * .42) if kind != "giant" else is_ * .9, Glyphs.Coat.new(pc, dk, .05, dk, "", .9, .0 if kind != "giant" else .12))
	var s := {"name": a[0], "lead": "", "main": a[0]}
	title(far, s, font, at(g, tx, h * .10, .12, .04 if rng.randf() < .4 else .0), tw, h * .52, Glyphs.Coat.new(over, dk, .06, ac if absf(light(ac) - light(ink)) > .15 else dk, ["block", "drop", "dots", "shine", "fade"][rng.randi() % 5] if absf(light(ink) - light(dk)) > .2 else "", .9)); far_ink.a = 1.0
	var sc: String = ink if kind != "band" else (dk if light(ac) > .35 else "fffdf4"); centre(far, a[1], "staatliches", at(g, tx, -h * .32, .12), minf(Glyphs.fit(a[1], "staatliches", tw, h * .15), h * .13), Glyphs.Coat.new(sc, dk, .0, dk, "", .9))
	log.append([a[0], "ad " + kind, font, bg, a[2]])


## A whole wall painted: big words, a picture and a pattern behind. f is the foot of the wall in its middle.
func mural(f: Transform3D, w: float, h: float, words: PackedStringArray, pics: Array) -> void:
	var g := at(f, 0, h * .5); var set: Array = [["1f5f6a", "ffd35c", "ff8a5a", "fff3dc"], ["4b2148", "ff7fb8", "ffd35c", "9af0e0"], ["e0574a", "ffe7b0", "2f5f8a", "fff3dc"], ["2a3f7a", "9af0e0", "ff9a5a", "ffe07a"], ["f2b632", "c8321f", "2f8f8a", "fff6dc"], ["2f6f4a", "ffe07a", "ff8a8a", "f4f0e0"], ["ff9a8a", "4b2148", "ffe07a", "fff3dc"]][rng.randi() % 7]; var kind: String = choose("mural", ["rays", "waves", "city", "circles", "bolts"])
	m.slab(g, Vector3(-w * .5, -h * .5, .0), Vector3(w * .5, h * .5, .06), K(set[0])); var cy := -h * .10
	match kind:
		"rays":
			for i in 12:
				var a0 := i * PI / 12.0; var a1 := a0 + PI / 24.0; var R := minf(w * .5, h * .62)
				m.tri(g * Vector3(0, -h * .5, .10), g * Vector3(cos(a0) * R, -h * .5 + sin(a0) * h * .98, .10), g * Vector3(cos(a1) * R, -h * .5 + sin(a1) * h * .98, .10), g.basis.z, K(Color(set[0]).lerp(Color(set[1]), .4).to_html(false)))
		"waves":
			for j in 4:
				var e := PackedVector2Array([Vector2(-w * .5, -h * .5)]); e.append(Vector2(w * .5, -h * .5))
				for i in 17: var x := w * .5 - i * w / 16.0; e.append(Vector2(x, -h * .02 - j * h * .11 + sin(x * .55 + j * 1.7) * h * .035))
				m.plate(g, e, .055, .09 + j * .035, K([set[1], set[2], Color(set[0]).lightened(.2).to_html(false), set[3]][j]), K(set[0]))
		"city":
			for i in 9: var x := -w * .5 + (i + .5) * w / 9.0; var t: float = h * float([.22, .36, .28, .5, .33, .44, .26, .38, .2][i]); m.slab(g, Vector3(x - w / 18.0, -h * .5, .055), Vector3(x + w / 18.0, -h * .5 + t, .10), K(Color(set[0]).lerp(Color(set[1] if i % 2 == 0 else set[2]), .45).to_html(false)))
		"circles":
			for i in 5: m.plate(at(g, 0, -h * .5), _half(minf(w * .5, h * .9) * (1.0 - i * .17)), .055 + i * .035, .09 + i * .035, K([set[1], set[0], set[2], set[0], set[3]][i]), K(set[0]))
		"bolts":
			for i in 3: far.icon("bolt", at(g, (i - 1) * w * .32, -h * .1, .10, -.15), h * .8, Glyphs.Coat.new(Color(set[0]).lerp(Color(set[1]), .35).to_html(false), DARK, .0, DARK, "", .5))
	var font: String = choose("adfont", ["lobster", "bangers", "chango", "shrikhand", "pacifico", "rammetto-one", "knewave", "slackey", "luckiest-guy", "kaushan-script", "modak", "monoton"]); var s := {"name": words[0], "lead": "", "main": words[0]}
	title(far, s, font, at(g, 0, h * .27, .29), w * .86, h * .30, Glyphs.Coat.new(set[3], DARK, .0 if font in FINE else .06, set[2], "" if font in FINE else ["block", "dots", "shine"][rng.randi() % 3], .55)); centre(far, words[1], "staatliches", at(g, 0, h * .055, .29), Glyphs.fit(words[1], "staatliches", w * .74, h * .075), Glyphs.Coat.new(set[3], DARK, .07, DARK, "", .55))
	var n := pics.size()
	for i in n: far.icon(pics[i], at(g, (i - (n - 1) * .5) * w * .8 / n, cy - h * .17, .29, rng.randf_range(-.14, .14)), minf(w * .74 / n, h * .40), Glyphs.Coat.new([set[3], set[1], set[2]][i % 3], DARK, .05, DARK, "", .55))
	log.append([words[0], "mural " + kind, font, set[0], ""])


## An underline drawn with one stroke of a brush.
static func _swoosh(half: float, s: float) -> PackedVector2Array:
	var o := PackedVector2Array(); var n := 14
	for i in n + 1: var t := float(i) / n; o.append(Vector2(lerpf(-half, half * 1.12, t), -s * .26 * sin(t * PI * .92) + s * .10 * t))
	for i in range(n - 1, 0, -1): var t := float(i) / n; o.append(Vector2(lerpf(-half, half * 1.12, t), -s * .26 * sin(t * PI * .92) + s * .10 * t + s * .15 * sin(t * PI) * (.35 + t * .65)))
	return o


static func _half(r: float) -> PackedVector2Array:
	var o := PackedVector2Array(); _arc(o, 0, 0, r, r, 0, 180, 16); return o


## Plain lettering for landmarks: solid letters with an outline, t centred on p and at most w wide.
func plain(t: String, font: String, p: Vector3, yaw: float, size: float, fill: String, rim := DARK, w := 0.0, deep := 0.0, second := "", big := true) -> void:
	var f := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), p); var s := size if w <= 0.0 else minf(size, w / Glyphs.width(t, font))
	centre(far if big else near, t, font, f, s, Glyphs.Coat.new(fill, rim, .0 if font in FINE else .055, second if second != "" else Color(fill).darkened(.5).to_html(false), "", .9, deep))


## One-off signs for the landmarks: the same constructions at any size, everything chosen by hand and made to be read from afar.
func landmark(f: Transform3D, w: float, h: float, nm: String, icon: String, style: String, paint: Array, font: String, fx := "drop", line := "", lead := "", bend := "", amt := 0.0) -> void:
	var a := d; var b := near; d = m; near = far
	call("_" + style, f, w, h, {"name": (lead + " " + nm).strip_edges(), "lead": lead, "main": nm, "trade": "", "icon": icon, "tags": "slab", "word": nm, "line": line, "show": PackedStringArray([icon, icon])}, paint, font, fx, [bend, amt])
	log.append([nm, style, font, paint[0], icon]); d = a; near = b


## The back of a sign that can be walked round.
func back(f: Transform3D, w: float, h: float, k := DARK) -> void:
	m.slab(f * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, 0)), Vector3(-w * .5, -h * .5, .0), Vector3(w * .5, h * .5, .22), P(k))


## A band of bulbs spelling out the news, w metres long.
func ticker(f: Transform3D, w: float, h: float, t: String, tube := "ffb03a") -> void:
	m.slab(f, Vector3(-w * .5, -h * .5, .0), Vector3(w * .5, h * .5, .30), P("14101f")); m.slab(f, Vector3(-w * .5, h * .5, .0), Vector3(w * .5, h * .5 + .12, .4), P("d9a441")); m.slab(f, Vector3(-w * .5, -h * .5 - .12, .0), Vector3(w * .5, -h * .5, .4), P("d9a441"))
	centre(far, t, "press-start-2p", at(f, 0, 0, .32), minf(Glyphs.fit(t, "press-start-2p", w - 1.0, h), h * .52), Glyphs.Coat.new(tube, "14101f", .0, "ffffff", "", 1.0))

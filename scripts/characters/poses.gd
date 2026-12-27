class_name Poses
## Every hand-authored pose. Each function fills the rig's target pose; the rig does the easing.

const R := 0
const LF := 1


static func idle(r: Rig, t: float, hero := false) -> void:
	r.rest_pose()
	var br := sin(t * 1.9)
	if hero:
		r.torso(2.5 + br * 1.2); r.head(-2)
		r.arm(0, -6 + br, 15); r.arm(1, -6 + br, 15); r.elbow(0, 24, 0, -8); r.elbow(1, 24, 0, -8)
		r.leg(0, 3, 4, 0, 8, 12); r.leg(1, -3, 4, 0, 8, 12); r.grip(.95)
		r.toff.y = -.012
	else:
		var sway := sin(t * .7)
		r.torso(-1 + br, sway * 2, sway * 1.5); r.head(sin(t * .43) * 4, sin(t * .37) * 14)
		r.arm(0, br * 1.5, 5); r.arm(1, br * 1.5, 5); r.elbow(0, 14); r.elbow(1, 14)
		r.leg(0, 2, 5, 1, 3, 8); r.leg(1, -2, 3, 1, 3, 6)
		r.toff = Vector3(sway * .012, -.006, 0)


static func akimbo(r: Rig, t: float) -> void:
	idle(r, t, true)
	for s in 2:
		r.arm(s, -28, 44, 0); r.elbow(s, 62, 58, -34); r.wrist(s, -10, 0, 0)
	r.grip(.7); r.torso(5); r.head(-3)


static func walk(r: Rig, ph: float, amt := 1.0) -> void:
	r.rest_pose()
	var s := sin(ph)
	r.b(Rig.PELVIS, -2, s * 7 * amt, 0)
	r.torso(-3, -s * 11 * amt); r.head(1, s * 4)
	for i in 2:
		var a := ph if i == 0 else ph + PI
		r.leg(i, 27 * sin(a) * amt + 3, 6 + 44 * maxf(0, cos(a)) * amt, 6 * sin(a) * amt - 3, 1)
		r.arm(i, -24 * sin(a) * amt, 5); r.elbow(i, 14 + 12 * maxf(0, -sin(a)) * amt)
	r.toff.y = -.022 * amt + absf(cos(ph)) * .028 * amt


static func run(r: Rig, ph: float, amt := 1.0) -> void:
	r.rest_pose()
	var s := sin(ph)
	r.b(Rig.PELVIS, -7, s * 11, 0)
	r.torso(-11 * amt, -s * 20); r.head(12, s * 6)
	for i in 2:
		var a := ph if i == 0 else ph + PI
		r.leg(i, 46 * sin(a) + 14, 18 + 88 * pow(maxf(0, cos(a + .25)), 1.2), 12 * sin(a) - 8)
		r.arm(i, -46 * sin(a) - 4, 9); r.elbow(i, 88 - 14 * sin(a))
	r.grip(.85)
	r.toff.y = -.05 + absf(cos(ph)) * .085


static func speed(r: Rig, ph: float) -> void:
	run(r, ph, 1.0)
	r.b(Rig.PELVIS, -24, sin(ph) * 9, 0); r.torso(-16, -sin(ph) * 9); r.head(34)
	for i in 2:
		var a := ph if i == 0 else ph + PI
		r.leg(i, 58 * sin(a) + 26, 14 + 104 * maxf(0, cos(a + .2)), -10)
		r.arm(i, -58 - 8 * sin(a), 16); r.elbow(i, 12)
	r.toff.y = -.08


static func jump(r: Rig, vy: float) -> void:
	r.rest_pose()
	var up := clampf(vy / 8.0, -1, 1)
	r.torso(-4 + up * 6); r.head(up * -6)
	r.leg(0, 42 - up * 14, 62, -18, 3); r.leg(1, 2 - up * 10, 26, -22, 3)
	r.arm(0, 20 * up, 46 - up * 16); r.arm(1, 20 * up, 46 - up * 16); r.elbow(0, 38); r.elbow(1, 38)


static func hover(r: Rig, t: float, tilt: Vector2) -> void:
	r.rest_pose()
	var br := sin(t * 1.6)
	r.torso(4 + br * 1.5 - tilt.y * 6, 0, 0); r.head(-4)
	r.arm(0, -4 + br * 3 - tilt.y * 20, 22 + br * 2); r.arm(1, -4 - br * 3 - tilt.y * 20, 22 - br * 2)
	r.elbow(0, 26); r.elbow(1, 26); r.wrist(0, -14); r.wrist(1, -14)
	r.leg(0, 30 + br * 3, 58 + br * 4, -34, 2); r.leg(1, 2 - br * 2, 16, -38, 2)
	r.grip(.4); r.toff.y = br * .05


## Prone flight. The node itself is pitched forward, so this only shapes the body.
static func fly(r: Rig, t: float, boost: float, turn: float) -> void:
	r.rest_pose()
	var fl := sin(t * 9.0) * (1.0 + boost)
	r.torso(9 - boost * 4, 0, turn * 10); r.head(46 - boost * 6, -turn * 18)
	r.leg(0, -4 + fl * .6, 7, -58, 1); r.leg(1, -9 - fl * .6, 13, -58, 1)
	# cruising: arms swept back like a ski jumper. boosting: both fists driven forward, elbows locked
	for s in 2:
		var x := lerpf(-13, 172, boost)
		r.arm(s, x + fl, lerpf(17, 5, boost)); r.elbow(s, lerpf(5, 9, boost))
	r.grip(lerpf(.25, 1.0, boost))


static func dive(r: Rig, t: float) -> void:
	fly(r, t, 0.0, 0.0)
	for s in 2: r.arm(s, -8, 6); r.elbow(s, 3)
	r.head(24); r.grip(1.0)


static func land(r: Rig, k: float) -> void:
	r.rest_pose()
	var c := 1.0 - k
	r.torso(-34 * c, 12 * c); r.head(26 * c)
	r.leg(0, 78 * c, 98 * c, 14 * c, 10); r.leg(1, 24 * c, 96 * c, 44 * c, 14)
	r.arm(0, 46 * c, 8, 0); r.elbow(0, 8); r.arm(1, -44 * c, 52 * c); r.elbow(1, 24)
	r.grip(1.0); r.toff.y = -.44 * c


# ------------------------------------------------------------------ fighting
static func guard(r: Rig, t: float) -> void:
	r.rest_pose()
	var bob := sin(t * 5.0)
	r.b(Rig.PELVIS, -4, -24, 0); r.torso(-9, 6); r.head(6, 18)
	r.leg(0, -16, 26 + bob * 3, -8, 9, 18); r.leg(1, 28, 34 + bob * 3, 6, 7)
	r.arm(0, 26, 12, 8); r.elbow(0, 112, 14); r.arm(1, 48, 6, 10); r.elbow(1, 92, 12)
	r.grip(1.0); r.toff.y = -.085 + bob * .008


static func _mix(a: float, k: float, c: float) -> float:
	return lerpf(a, c, k)


## k runs 0..1 over the strike. w: wind-up, s: strike extension.
static func strike(r: Rig, kind: String, k: float) -> void:
	guard(r, 0.0)
	var w := clampf(k / .28, 0, 1) * (1.0 - clampf((k - .28) / .16, 0, 1))
	var s := ease(clampf((k - .24) / .14, 0, 1), .35) * (1.0 - smoothstep(.70, 1.0, k))
	match kind:
		"jab":
			r.b(Rig.PELVIS, -6, -24 + 34 * s - 10 * w, 0); r.torso(-12, 6 + 22 * s - 14 * w); r.head(6, -14 * s)
			r.arm(0, 26 - 46 * w + 66 * s, 14 + 12 * w - 8 * s, 6); r.elbow(0, 112 - 104 * s)
			r.leg(0, -30 * s - 12, 14, -30 * s, 8, 14); r.leg(1, 34, 40, 4, 6)
			r.toff.z = -.16 * s
		"cross":
			r.b(Rig.PELVIS, -6, -24 - 26 * s + 16 * w, 0); r.torso(-10, 6 - 34 * s + 14 * w); r.head(6, 36 * s)
			r.arm(1, 48 - 60 * w + 44 * s, 10 + 18 * w - 6 * s, 4); r.elbow(1, 92 - 86 * s)
			r.toff.z = -.2 * s
		"upper":
			r.b(Rig.PELVIS, -4, -20 + 40 * s - 20 * w, 0); r.torso(-22 * w + 16 * s, 24 * s - 16 * w); r.head(-10 * s)
			r.arm(0, 10 - 40 * w + 142 * s, 12); r.elbow(0, 70 + 26 * w - 34 * s)
			r.leg(0, -12, 18, -34 * s, 8); r.toff.y = -.16 * w + .06 * s
		"kick":
			r.b(Rig.PELVIS, 14 * s, -24 + 70 * s, -10 * s); r.torso(20 * s, -26 * s, 0); r.head(-6)
			r.leg(0, -26 * w + 96 * s, 20 + 60 * w - 16 * s, 10, 22 * s); r.leg(1, 4, 16, 0, 6)
			r.arm(0, -20 * s + 20, 40); r.arm(1, 30, 34)
			r.toff.y = .02 * s
		"heavy":
			r.b(Rig.PELVIS, -8, -46 * w + 44 * s, 0); r.torso(-14 * s + 4 * w, -36 * w + 40 * s); r.head(8, 30 * w - 30 * s)
			r.arm(0, -62 * w + 88 * s + 10, 34 * w + 6 * s); r.elbow(0, 96 * (1 - s) + 6)
			r.arm(1, 30 - 60 * s, 14 + 14 * s); r.elbow(1, 90)
			r.leg(0, -38 * s, 12, -26 * s, 10, 14); r.leg(1, 46 * s + 16, 52 * s + 16, 8, 6)
			r.toff = Vector3(0, -.12 * s - .06 * w, -.34 * s)
		"clap":
			r.b(Rig.PELVIS, -6, 0, 0); r.torso(16 * w - 20 * s); r.head(8 * s - 6 * w)
			for i in 2:
				r.arm(i, 74, 78 * w + 2, 0); r.elbow(i, 24 * (1 - s) + 6)
			r.grip(.05); r.leg(0, -22, 18, -10, 12, 12); r.leg(1, 34, 40, 6, 8); r.toff.y = -.1
		"slam":
			r.torso(22 * w - 46 * s); r.head(10 * s)
			for i in 2:
				r.arm(i, 176 * w + 62 * s, 6); r.elbow(i, 54 * w + 8)
			r.leg(0, 60, 86, 8, 10); r.leg(1, 34, 90, 30, 12); r.toff.y = -.36 * s


static func block(r: Rig, t: float) -> void:
	guard(r, t)
	for i in 2:
		r.arm(i, 66, 10, 22); r.elbow(i, 116, 26)
	r.torso(-16); r.head(14); r.toff.y = -.12


static func hurt(r: Rig, k: float, side: float) -> void:
	guard(r, 0)
	var a := sin(k * PI)
	r.torso(16 * a, 30 * a * side, 12 * a * side); r.head(18 * a, 34 * a * side)
	r.arm(0, -10, 34 * a); r.arm(1, -10, 34 * a)


static func tumble(r: Rig, t: float) -> void:
	r.rest_pose()
	var w := sin(t * 11.0) * 16
	r.torso(26); r.head(-20)
	for i in 2:
		r.arm(i, 96 + w, 48); r.elbow(i, 26); r.leg(i, 38 - w, 48, -10, 14)
	r.grip(0.0)


static func lying(r: Rig, t: float) -> void:
	r.rest_pose()
	r.torso(4, 0, 6); r.head(-6, 34)
	r.arm(0, 10, 74); r.elbow(0, 34); r.arm(1, 6, 38); r.elbow(1, 58)
	r.leg(0, 4, 8, -30, 14); r.leg(1, 24, 46, -20, 16); r.grip(.2)
	r.toff.y = sin(t * 1.5) * .004


# ------------------------------------------------------------------ strength and rescue
static func brace(r: Rig, t: float, strain := 1.0) -> void:
	r.rest_pose()
	var j := sin(t * 38.0) * strain
	r.b(Rig.PELVIS, -18, 0, 0); r.torso(-10 + j * .5); r.head(-4 + j)
	for i in 2: r.arm(i, 104 + j, 12); r.elbow(i, 14 + j)
	r.leg(0, -22, 12, -22, 9, 10); r.leg(1, 58, 62, 8, 8); r.grip(.05); r.toff.y = -.14


static func overhead(r: Rig, legs := true) -> void:
	if legs:
		r.leg(0, 4, 10, 0, 10, 12); r.leg(1, 4, 10, 0, 10, 12)
	r.torso(8); r.head(-6)
	for i in 2: r.arm(i, 164, 22); r.elbow(i, 26); r.wrist(i, -50)
	r.grip(.1)


static func cradle(r: Rig) -> void:
	r.torso(7); r.head(-2)
	r.arm(0, 40, 14, 4); r.elbow(0, 62, 14); r.arm(1, 34, 16, 4); r.elbow(1, 68, 14); r.wrist(0, 20); r.wrist(1, 20); r.grip(.25)


static func carried(r: Rig, t: float) -> void:
	r.rest_pose()
	r.torso(-22, 0, 6); r.head(-8, 24)
	r.arm(0, 74, 34); r.elbow(0, 40); r.arm(1, 24, 8); r.elbow(1, 74)
	r.leg(0, 72 + sin(t * 2) * 2, 74, -20, 3); r.leg(1, 80, 82, -20, 3)


# ------------------------------------------------------------------ civilians
static func cower(r: Rig, t: float) -> void:
	r.rest_pose()
	var j := sin(t * 21.0) * 1.2
	r.b(Rig.PELVIS, -10); r.torso(-40 + j); r.head(-22 + j)
	for i in 2: r.arm(i, 112 + j, 2, 30); r.elbow(i, 140, 0)
	r.leg(0, 104, 132, 18, 5); r.leg(1, 90, 128, 26, 5); r.toff.y = -.50


static func cheer(r: Rig, t: float) -> void:
	r.rest_pose()
	var h := absf(sin(t * 6.0))
	r.torso(7); r.head(8)
	r.arm(0, 168, 16 + 10 * h); r.elbow(0, 20 + 26 * h); r.arm(1, 160, 22 - 8 * h); r.elbow(1, 40 - 24 * h)
	r.leg(0, 6 * h, 14 * h, -14 * h, 5); r.leg(1, 6 * h, 14 * h, -14 * h, 5); r.grip(.9); r.toff.y = h * .09


static func film(r: Rig, t: float) -> void:
	idle(r, t)
	r.torso(3); r.head(12); r.arm(0, 96, 4, 14); r.elbow(0, 38, 12); r.arm(1, 84, 4, 22); r.elbow(1, 50, 16); r.grip(.55)


static func point_up(r: Rig, t: float) -> void:
	idle(r, t)
	r.torso(6); r.head(22); r.arm(0, 142, 14); r.elbow(0, 10); r.grip(.9, 0); r.arm(1, 40, 20); r.elbow(1, 118)


static func hands_up(r: Rig, t: float) -> void:
	idle(r, t)
	for i in 2: r.arm(i, 40, 84); r.elbow(i, 96, 0, 0)
	r.grip(0.0); r.head(-4)


static func aim(r: Rig, t: float, k := 1.0) -> void:
	guard(r, t)
	r.b(Rig.PELVIS, 0, -34, 0); r.torso(0, 8); r.head(4, 26)
	r.arm(0, 90 * k, 2, 0); r.elbow(0, 6); r.arm(1, 70 * k, 4, 34); r.elbow(1, 46, 20); r.grip(.75)


static func swing(r: Rig, k: float) -> void:
	guard(r, 0)
	var w := clampf(k / .45, 0, 1) * (1.0 - clampf((k - .45) / .15, 0, 1))
	var s := clampf((k - .45) / .15, 0, 1) * (1.0 - smoothstep(.75, 1.0, k))
	r.torso(8 * w - 20 * s, -34 * w + 36 * s); r.arm(0, 150 * w + 60 * s + 20, 34 * w); r.elbow(0, 80 * w + 10); r.arm(1, 30, 24)


static func talk(r: Rig, t: float) -> void:
	idle(r, t)
	r.arm(0, 26 + sin(t * 3.1) * 14, 12); r.elbow(0, 74 + sin(t * 4.3) * 18); r.arm(1, 14 + sin(t * 2.3 + 1) * 10, 10); r.elbow(1, 58 + sin(t * 3.7 + 2) * 16)
	r.grip(.15); r.head(sin(t * 4) * 5, sin(t * 1.3) * 6)


static func sit(r: Rig, t: float, typing := false) -> void:
	r.rest_pose()
	r.torso(3 + sin(t * 1.7)); r.leg(0, 88, 86, 0, 6); r.leg(1, 88, 88, 0, 6); r.toff.y = -.44
	for i in 2:
		if typing: r.arm(i, 34 + sin(t * 17 + i * 2) * 1.6, 7, 6); r.elbow(i, 66 + sin(t * 23 + i * 3) * 3)
		else: r.arm(i, 26, 6); r.elbow(i, 48)
	r.grip(.35 if typing else .2); r.head(-10 if typing else 0)


static func phone(r: Rig, t: float) -> void:
	idle(r, t)
	r.head(-24); r.arm(0, 34, 8, 14); r.elbow(0, 92, 16); r.arm(1, 24, 8, 16); r.elbow(1, 84, 22); r.grip(.5)


static func photo(r: Rig, t: float) -> void:
	idle(r, t)
	for i in 2: r.arm(i, 62, 26, 10); r.elbow(i, 122, 20)
	r.head(-3); r.grip(.6); r.leg(0, -12, 12, -4, 7); r.leg(1, 16, 16, 0, 6)

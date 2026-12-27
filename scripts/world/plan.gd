class_name Plan
## The map: street grid, terrain heights and where everything is. No nodes here, only answers.
## Metro City fills a peninsula around the origin, split by a river. Tamarack is five and a half
## kilometres west by highway, with sights worth flying over in between.

const PITCH := 88.0
const ROAD := 7.0            # half width of a street
const SLAB := 37.0           # half width of a block including the pavement
const LOT := 32.0            # half width of the buildable lot
const WALK := 34.3           # pedestrians keep this far from the block centre
const NX := 10
const NZ := 8
const RIVER := 5             # this column of blocks is the Halden River
const BRIDGES := [-484.0, -220.0, 44.0, 308.0, 572.0]
const CURB := 0.15
const HIGHWAY_Z := 44.0
const TOWN := Vector3(-5600, 0, 44)
const SEA := -2.0

# terrain grid
const TX0 := -6600.0
const TX1 := -925.0
const TZ0 := -1500.0
const TZ1 := 1500.0
const TS := 25.0

const BLOCKS := {
	Vector2i(0, 0): "spire", Vector2i(0, 1): "memorial", Vector2i(1, 0): "star", Vector2i(-1, 0): "bank",
	Vector2i(-1, 1): "tailor", Vector2i(1, 1): "loft", Vector2i(2, 0): "penthouse", Vector2i(-1, -1): "precinct",
	Vector2i(2, -1): "hospital", Vector2i(-6, -4): "quad", Vector2i(-7, -4): "campus", Vector2i(3, 4): "studio",
	Vector2i(-2, 1): "depot", Vector2i(0, -2): "cityhall", Vector2i(-3, -1): "museum", Vector2i(-4, 1): "station",
	Vector2i(-4, 5): "arena", Vector2i(-1, -6): "park", Vector2i(0, -6): "park", Vector2i(1, -6): "park",
	Vector2i(-1, -5): "park", Vector2i(0, -5): "park", Vector2i(1, -5): "park", Vector2i(10, 7): "pier", Vector2i(-3, 3): "market",
}

## Places you can walk up to: name, where the door is, and what is behind it.
const PLACES := {
	"star": {"name": "The Daily Star", "pos": Vector3(88, 0, 33.4), "face": 0.0, "room": "newsroom", "icon": "star"},
	"college": {"name": "Metro University", "pos": Vector3(-528, 0, -319.4), "face": 0.0, "room": "lecture", "icon": "book"},
	"tailor": {"name": "Thimble & Rivet", "pos": Vector3(-88, 0, 121.4), "face": 0.0, "room": "tailor", "icon": "suit"},
	"studio": {"name": "Fulton Arms", "pos": Vector3(239, 0, 385.4), "face": 0.0, "room": "home", "icon": "home"},
	"loft": {"name": "Cannery Loft", "pos": Vector3(88, 0, 121.4), "face": 0.0, "room": "home", "icon": "home"},
	"penthouse": {"name": "The Larkspur", "pos": Vector3(176, 0, 33.4), "face": 0.0, "room": "home", "icon": "home"},
	"farmhouse": {"name": "Ma and Pa's", "pos": Vector3(-5692, 0, -66), "face": 0.0, "room": "home", "icon": "home"},
	"bank": {"name": "First Metro Bank", "pos": Vector3(-88, 0, 33.4), "face": 0.0, "room": "", "icon": "bank"},
	"hospital": {"name": "St. Brigid's Hospital", "pos": Vector3(176, 0, -54.6), "face": 0.0, "room": "", "icon": "med"},
	"precinct": {"name": "Ninth Precinct", "pos": Vector3(-88, 0, -54.6), "face": 0.0, "room": "", "icon": "badge"},
	"bus_city": {"name": "Metro Bus Depot", "pos": Vector3(-176, 0, 122.6), "face": 0.0, "room": "", "icon": "bus"},
	"bus_town": {"name": "Tamarack bus stop", "pos": Vector3(-5566, 0, 53), "face": 180.0, "room": "", "icon": "bus"},
}

## Sights to find. The first visit to each earns a postcard.
const SIGHTS := {
	"Halden Bridge": Vector3(440, 0, 44), "Boardwalk Pier": Vector3(880, 0, 616), "Founders Park": Vector3(0, 0, -484), "The Drum": Vector3(-352, 0, 440),
	"Lantern Island": Vector3(330, 0, 1250), "Cobb Field": Vector3(-1850, 0, 470), "Whistle Ridge": Vector3(-1750, 0, -620), "Halfway Diner": Vector3(-3000, 0, 75),
	"The Big Ear": Vector3(-2900, 0, -520), "Marrow Farm": Vector3(-3650, 0, 430), "Cassidy Observatory": Vector3(-4150, 0, -760), "Loon Pond": Vector3(-4650, 0, 330),
	"Harborview": Vector3(704, 0, -88), "Tamarack Water Tower": Vector3(-5522, 0, 140),
}

# islands: x, z, radius
const ISLES := [[330.0, 1250.0, 85.0], [-260.0, 1420.0, 48.0], [1350.0, 380.0, 60.0]]

# ground levelled for the sights: x, z, radius, height
const PADS := [[-1850.0, 470.0, 330.0, 4.0], [-3000.0, 90.0, 60.0, 0.0], [-2900.0, -520.0, 190.0, 30.0], [-3650.0, 430.0, 300.0, 6.0], [-4150.0, -760.0, 70.0, 165.0], [-1750.0, -620.0, 60.0, 95.0]]

static var heights := PackedFloat32Array()
static var hw := 0
static var hh := 0
static var _n1: FastNoiseLite
static var _n2: FastNoiseLite


static func block_center(b: Vector2i) -> Vector3:
	return Vector3(b.x * PITCH, 0, b.y * PITCH)


static func block_at(p: Vector3) -> Vector2i:
	return Vector2i(roundi(p.x / PITCH), roundi(p.z / PITCH))


static func in_city(p: Vector3) -> bool:
	return absf(p.x) < (NX + .5) * PITCH + ROAD + 9.0 and absf(p.z) < (NZ + .5) * PITCH + ROAD + 9.0


static func in_town(p: Vector3) -> bool:
	return Vector2(p.x - TOWN.x, p.z - TOWN.z).length() < 340.0


static func on_road(p: Vector3) -> bool:
	var qx := fposmod(p.x, PITCH) - PITCH * .5
	var qz := fposmod(p.z, PITCH) - PITCH * .5
	return absf(qx) < ROAD or absf(qz) < ROAD


static func district(b: Vector2i) -> String:
	if BLOCKS.has(b): return BLOCKS[b]
	if b.x == RIVER: return "river"
	if b.x > RIVER:
		if b.y >= 3: return "docks"
		return "harborview" if b.x >= 7 and b.x <= 9 and b.y >= -4 and b.y <= 1 else "eastbank"
	if b.y >= 2 and b.y <= 4 and b.x >= -2 and b.x <= 2: return "neon"
	var r := maxf(absf(b.x + .5), absf(b.y) * 1.1)
	if r < 3.4: return "downtown"
	if b.x <= -8 or absi(b.y) >= 7: return "terraces"
	if r < 5.4: return "midtown"
	return "homes"


static func river_x(z: float) -> float:
	return -5438.0 + sin(z * .012) * 14.0


## Shape of the land outside the city.
static func _raw(x: float, z: float) -> float:
	if _n1 == null:
		_n1 = FastNoiseLite.new(); _n1.seed = 7; _n1.frequency = .0016; _n1.fractal_octaves = 3
		_n2 = FastNoiseLite.new(); _n2.seed = 19; _n2.frequency = .009; _n2.fractal_octaves = 2
	var h := (_n1.get_noise_2d(x, z) * .5 + .5) * 150.0 + _n2.get_noise_2d(x, z) * 10.0
	var rim := maxf(absf(z) - 900.0, 0.0) * .17 + maxf(-6000.0 - x, 0.0) * .34
	h = maxf(h - 40.0, 0.0) + rim
	var road := smoothstep(24.0, 190.0, absf(z - HIGHWAY_Z))
	if x < TOWN.x - 170.0: road = maxf(road, smoothstep(170.0, 260.0, TOWN.x - x))
	var town := smoothstep(215.0, 440.0, Vector2(x - TOWN.x, (z - TOWN.z) * 1.05).length())
	var city := smoothstep(-950.0, -1250.0, x)
	h *= road * town * city
	h += 1.2 * smoothstep(20.0, 60.0, absf(z - HIGHWAY_Z)) * city * (.5 + _n2.get_noise_2d(x * 2.0, z * 2.0)) * town
	for q: Array in PADS:
		h = lerpf(q[3], h, smoothstep(q[2], q[2] * 1.7 + q[3] * 1.8, Vector2(x - q[0], z - q[1]).length()))
	# beaches where the peninsula meets the sea
	h = lerpf(h, -7.0, smoothstep(620.0, 800.0, absf(z)) * smoothstep(-1500.0, -1150.0, x))
	# Loon Pond
	h = lerpf(-6.0, h, smoothstep(.75, 1.15, Vector2((x + 4650.0) / 130.0, (z - 330.0) / 90.0).length()))
	# Tamarack's lake, and the river that runs out of it under the covered bridge
	var lk := Vector2((x + 5615.0) / 205.0, (z + 215.0) / 128.0).length()
	h = lerpf(-7.0, h, smoothstep(.80, 1.10, lk))
	if z > -215.0:
		var d := absf(x - river_x(z))
		h = lerpf(-6.0, h, smoothstep(12.0, 30.0, d))
	return h


static func build_heights() -> void:
	hw = int((TX1 - TX0) / TS) + 1
	hh = int((TZ1 - TZ0) / TS) + 1
	heights.resize(hw * hh)
	for j in hh:
		for i in hw:
			heights[j * hw + i] = _raw(TX0 + i * TS, TZ0 + j * TS)


## Walkable ground height anywhere outdoors.
static func ground(x: float, z: float) -> float:
	var ex := (NX + .5) * PITCH + ROAD
	var ez := (NZ + .5) * PITCH + ROAD
	if absf(x) <= ex and absf(z) <= ez:
		if x > 408.0 and x < 472.0:           # the Halden River and its bridges
			for bz: float in BRIDGES:
				if absf(z - bz) < ROAD + 3.5: return 0.0
			return SEA - .9
		if x > 403.0 and x < 477.0: return CURB
		var qx := absf(fposmod(x, PITCH) - PITCH * .5)
		var qz := absf(fposmod(z, PITCH) - PITCH * .5)
		return CURB if qx > ROAD and qz > ROAD else 0.0
	if absf(x) <= ex + 9.0 and absf(z) <= ez + 9.0:
		return CURB
	if x < TX1 and x > TX0 and z > TZ0 and z < TZ1 and not heights.is_empty():
		var fx := (x - TX0) / TS; var fz := (z - TZ0) / TS
		var i := mini(int(fx), hw - 2); var j := mini(int(fz), hh - 2)
		fx -= i; fz -= j
		var a := heights[j * hw + i]; var b := heights[j * hw + i + 1]; var c := heights[(j + 1) * hw + i]; var d := heights[(j + 1) * hw + i + 1]
		# same diagonal as the mesh
		var h := a + (b - a) * fx + (c - a) * fz if fx + fz < 1.0 else d + (c - d) * (1.0 - fx) + (b - d) * (1.0 - fz)
		if absf(x - river_x(z)) < 38.0 and absf(z - HIGHWAY_Z) < 5.0:
			return maxf(h, .05)      # bridge deck
		return maxf(h, SEA - .9)
	if x <= TX0 or (absf(z) >= TZ1 and x < TX1):
		return 60.0
	for q: Array in ISLES:
		var d := Vector2(x - q[0], z - q[1]).length()
		if d < q[2]: return 2.0 if d < q[2] * .86 else SEA - .9
	return SEA - .9


static func is_water(x: float, z: float) -> bool:
	return ground(x, z) <= SEA - .3


## Nearest point on a pavement walking loop.
static func sidewalk_near(p: Vector3) -> Vector3:
	var b := block_at(p)
	b.x = clampi(b.x, -NX, NX); b.y = clampi(b.y, -NZ, NZ)
	if b.x == RIVER: b.x += 1 if p.x > RIVER * PITCH else -1
	var c := block_center(b)
	var d := Vector2(p.x - c.x, p.z - c.z)
	if absf(d.x) > absf(d.y): d = Vector2(signf(d.x) * WALK, clampf(d.y, -WALK, WALK))
	else: d = Vector2(clampf(d.x, -WALK, WALK), signf(d.y) * WALK)
	return Vector3(c.x + d.x, CURB, c.z + d.y)


## Nearest street centre-line point and the direction the street runs.
static func road_near(p: Vector3) -> Array:
	var rx := (floorf(p.x / PITCH) + .5) * PITCH
	var rz := (floorf(p.z / PITCH) + .5) * PITCH
	if absf(p.x - rx) < absf(p.z - rz):
		return [Vector3(rx, 0, p.z), Vector3(0, 0, 1)]
	return [Vector3(p.x, 0, rz), Vector3(1, 0, 0)]


const AVENUES := ["Breakwater", "Alder", "Birch", "Cedar", "Dogwood", "Elm", "Foundry", "Garland", "Hudson", "Ironwood", "Juniper", "Keystone", "Lantern", "Mercer", "Nickel", "West Bank", "East Bank", "Quarry", "Regent", "Sutter", "Tidewater", "Harbor"]
const STREETS := ["North Shore", "Second", "Third", "Fourth", "Fifth", "Sixth", "Seventh", "Eighth", "Ninth", "Bridge", "Fourteenth", "Fifteenth", "Market", "Fulton", "Cannery", "Union", "Pier", "South Shore"]


## The corner nearest a point, the way a dispatcher would say it.
static func corner(p: Vector3) -> String:
	if not in_city(p):
		var best := ""; var bd := 700.0
		for k: String in SIGHTS:
			var d := Vector2(SIGHTS[k].x - p.x, SIGHTS[k].z - p.z).length()
			if d < bd: bd = d; best = k
		return "Tamarack" if in_town(p) else "near " + best if best != "" else "Route 44"
	return "%s & %s" % [AVENUES[clampi(floori(p.x / PITCH) + NX + 1, 0, 21)], STREETS[clampi(floori(p.z / PITCH) + NZ + 1, 0, 17)]]


const AREA := {"downtown": "Downtown", "midtown": "Midtown", "homes": "Brownstone Row", "terraces": "The Terraces", "neon": "Lantern Row", "harborview": "Harborview", "eastbank": "East Bank", "docks": "The Docks", "river": "Halden River", "park": "Founders Park", "quad": "University Hill", "campus": "University Hill", "arena": "The Drum", "pier": "Boardwalk Pier"}

static func area(p: Vector3) -> String:
	if in_town(p): return "Tamarack"
	if not in_city(p): return "The Bay" if x_sea(p) else "Open country"
	return AREA.get(district(block_at(p)), "Downtown")


static func x_sea(p: Vector3) -> bool: return p.x > -950.0

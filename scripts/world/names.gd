class_name Names
## Invented names for shops, towers and products. Nothing is handed out twice.

const TOWERS := ["Ambrose", "Belvoir", "Calloway", "Dunmore", "Eversham", "Fairlight", "Garrick", "Hollis", "Inverness", "Jessamine", "Kestrel", "Lathrop", "Marchetti", "Northgate", "Okonkwo", "Pemberton", "Quillon", "Rosalind", "Stavros", "Thackeray", "Umberland", "Vasquez", "Whitlock", "Yarrow", "Zelner", "Arcadian", "Brightwater", "Corvane", "Delacroix", "Elmhurst", "Foxglove", "Gallant", "Harrow", "Ironwood", "Juniper", "Kingsley", "Lindqvist", "Montrose", "Nakamura", "Oriel", "Paragon", "Quarrystone", "Redfern", "Sablewood", "Tremaine", "Upland", "Verity", "Wexcombe", "Ximenes", "Yellowtail", "Zephyr", "Alderton", "Bancroft", "Cordova", "Driscoll", "Emberley", "Fontaine", "Greystoke", "Hathaway", "Iverson", "Kowalski", "Lockridge", "Mirabel", "Novak", "Osgood", "Prescott", "Radcliffe", "Santoro", "Tillinghast", "Valmont", "Winterbourne"]
const TSUF := ["Tower", "Building", "Plaza", "House", "Center", "Exchange", "Place", "Court"]
const FIRMS := ["COMET AIR", "GULL & PIKE", "ORBITAL", "BIG MAPLE", "HELIO", "TOPAZ LIFE", "NINE BELLS", "KITEWORKS", "PELICAN MUTUAL", "OAKUM", "LUMEN", "SALTBOX", "TANDEM", "QUILL", "FERROUS", "MOONPIE RADIO", "BRASS OWL", "VOLTA", "PAPERCLIP", "SUNDIAL", "HARPOON", "MAGPIE", "TILT", "NIMBUS", "COPPERTOP", "ZIGGURAT", "PARLOR", "WAVELENGTH", "DOVETAIL", "SIDECAR", "ANVIL", "BOBBIN", "LARIAT", "FATHOM", "GIMLET", "JUBILEE", "KEROSENE", "MARZIPAN", "OSPREY", "PINWHEEL", "RIVULET", "SEXTANT", "TUMBLER", "UMBRA", "VESPER", "WINDLASS", "YODEL", "ZINNIA", "BASALT", "CRICKET"]
const SHOPS := ["Slice of Life", "The Daily Grind", "Bao Down", "Lox Smith", "Curl Up & Dye", "Wok This Way", "Pane in the Glass", "Sole Mates", "Basil Instinct", "Loaf and Learn", "Knead to Know", "Vinyl Resting Place", "Lettuce Eat", "Planet of the Grapes", "Tequila Mockingbird", "The Codfather", "Sew What", "Hair Force One", "Brewed Awakening", "Pho Real", "Frying Nemo", "Shear Delight", "Pita Pan", "Spex Appeal", "Barber Seville", "Grate Expectations", "Bagel Ran", "Book Nook", "Nail It", "Plaice to Be", "Rolling Scones", "Grain of Truth", "Tan Your Hide", "Floral & Hardy", "Watch This Space", "Paws & Reflect", "The Merchant of Tennis", "Jean Therapy", "Lamp Post Office", "Ink About It", "Fishful Thinking", "Skewer or Later", "Suds Law", "Wind-Up Merchant", "Juan in a Million", "Scone Age", "Wish You Were Beer", "Melon Collie", "Cane & Able", "Get Stuffed", "Oh Crepe", "Fez Dispenser", "Mister Donut-Hole", "Lucky Radish", "Second Wind Cycles", "Midnight Pancakes", "Ramen Empire", "Penny Farthing", "Umbrella Street", "The Good Egg", "Tin Lizzie Garage", "Moth & Moon", "Blue Plate", "Cat's Pajamas", "Sugar Rushmore", "Owl Drug", "Pocket Aces Diner", "Radio Shed", "Velvet Hammer", "The Hungry I-Beam"]
const OWNERS := ["Abbott", "Baptiste", "Castellano", "Dvorak", "Eze", "Flores", "Goldfarb", "Haddad", "Ibarra", "Jankowski", "Kapoor", "Lindgren", "Mbeki", "Nguyen", "O'Dowd", "Petrov", "Quigley", "Rahman", "Silva", "Tanaka", "Ueda", "Villanueva", "Wozniak", "Xu", "Yilmaz", "Zamora", "Bianchi", "Cho", "Diallo", "Ferreira", "Gruber", "Horvat", "Ito", "Kamau", "Levin", "Moreau", "Okafor", "Park", "Reyes", "Sato"]
const TRADES := ["Hardware", "Deli", "Shoes", "Tailoring", "Pianos", "Books", "Bakery", "Pharmacy", "Florist", "Laundry", "Records", "Cameras", "Hats", "Cycles", "Watches", "Paints", "Grocery", "Antiques", "Luggage", "Jewelers", "Stationery", "Tea", "Toys", "Fabrics", "Lighting", "Produce", "Barber", "Dumplings", "Pizza", "Butcher"]
const HOTELS := ["HOTEL OPAL", "THE GANDER", "HOTEL MIRA", "SEAFARER INN", "THE MARQUIS", "HOTEL COMET", "PALISADE", "THE NIGHTCAP", "HOTEL FERN", "THE WAVERLEY", "HOTEL TANGO", "THE ALMANAC"]
const NEON := ["NOODLES", "ARCADE", "JAZZ", "BOWL", "DANCE", "TACOS", "24 HRS", "CINEMA", "KARAOKE", "BILLIARDS", "SUSHI", "LIVE", "DINER", "COCKTAILS", "PALACE", "ROXY", "ORPHEUM", "STARLITE", "MOONBEAM", "RIALTO", "EMPIRE", "BIJOU", "TROCADERO", "ZANZIBAR", "PINBALL", "MAGIC", "COMEDY", "BAKERY", "RECORDS", "TEA HOUSE"]
const ADS := [["FIZZ-O!", "DRINK THE NOISE", "d9483b", "ffe07a"], ["COMET AIR", "METRO TO ANYWHERE", "2f5fae", "fff3dc"], ["BIG MAPLE", "SYRUP. JUST SYRUP.", "8f4a33", "ffd35c"], ["DR. MOLAR", "SMILE, METRO!", "2f8f8a", "fff3dc"], ["KNUCKLE SOAP", "GETS THE CITY OFF", "f2b632", "26202f"], ["THE DAILY STAR", "FIRST WITH THE FACTS", "c8402f", "fff3dc"], ["ORBIT GUM", "CHEW HIGHER", "6a4fa0", "ffd35c"], ["VOLTA", "BATTERIES INCLUDED", "26202f", "7fe0d0"], ["HATS BY HADDAD", "KEEP YOURS ON", "d98b6a", "26202f"], ["SLEEPWELL", "MATTRESS KINGDOM", "3a5f9a", "ffe07a"], ["NEON NOODLE", "OPEN LATER THAN YOU", "3a1c4f", "ff7fb8"], ["RAVENS FOOTBALL", "FRIDAYS IN TAMARACK", "c8502f", "26202f"], ["TOPAZ LIFE", "INSURED AGAINST ROBOTS", "e0a03a", "26202f"], ["GILL'S CHOWDER", "NOW WITH CLAMS", "5f8fae", "fff3dc"]]

var used := {}
var _rng := RandomNumberGenerator.new()
var _bags := {}


func _init() -> void:
	_rng.seed = 5150


## Next unused entry from a list, shuffled once.
func _next(key: String, src: Array) -> Variant:
	if not _bags.has(key):
		var a := src.duplicate()
		for i in range(a.size() - 1, 0, -1):
			var j := _rng.randi_range(0, i); var t: Variant = a[i]; a[i] = a[j]; a[j] = t
		_bags[key] = a
	return (_bags[key] as Array).pop_back()


func _fresh(make: Callable) -> String:
	for i in 400:
		var t: String = make.call()
		if not used.has(t):
			used[t] = true
			return t
	var n := "No. %d" % (used.size() + 100); used[n] = true
	return n


func shop() -> String:
	var a: Variant = _next("shops", SHOPS)
	if a != null and not used.has(a): used[a] = true; return a
	return _fresh(func() -> String:
		var o: String = OWNERS[_rng.randi() % OWNERS.size()]; var t: String = TRADES[_rng.randi() % TRADES.size()]
		match _rng.randi() % 4:
			0: return "%s's %s" % [o, t]
			1: return "%s & %s %s" % [o, OWNERS[_rng.randi() % OWNERS.size()], t]
			2: return "%s %s Co." % [o, t]
		return "%s Bros. %s" % [o, t])


func tower() -> String:
	var a: Variant = _next("towers", TOWERS)
	if a != null: return _fresh(func() -> String: return "%s %s" % [a, TSUF[_rng.randi() % TSUF.size()]])
	return _fresh(func() -> String: return "%d %s %s" % [_rng.randi_range(2, 98) * 10, TOWERS[_rng.randi() % TOWERS.size()], ["Street", "Avenue", "Square"][_rng.randi() % 3]])


func firm() -> String:
	var a: Variant = _next("firms", FIRMS)
	if a != null: used[a] = true; return a
	return _fresh(func() -> String: return "%s %s" % [OWNERS[_rng.randi() % OWNERS.size()].to_upper(), ["FREIGHT", "TRUST", "FILMS", "STEEL", "LABS", "TELEGRAPH", "OPTICAL", "SHIPPING"][_rng.randi() % 8]])


func hotel() -> String:
	var a: Variant = _next("hotels", HOTELS)
	if a != null: used[a] = true; return a
	return _fresh(func() -> String: return "HOTEL " + TOWERS[_rng.randi() % TOWERS.size()].to_upper())


func neon() -> String:
	var a: Variant = _next("neon", NEON)
	if a != null: used[a] = true; return a
	return _fresh(func() -> String: return ["CLUB ", "CAFE ", "THE "][_rng.randi() % 3] + TOWERS[_rng.randi() % TOWERS.size()].to_upper())


func ad() -> Array:
	var a: Variant = _next("ads", ADS)
	if a == null:
		_bags.erase("ads"); a = _next("ads", ADS)
	return a

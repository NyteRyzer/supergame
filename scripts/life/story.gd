class_name Story
## The Gantry affair: four chapters that open as you help more people.

const AT := [2, 7, 14, 22]
const NAMES := ["The Card", "Dock Nineteen", "Not My Town", "The Wrecker"]


static func ready() -> bool:
	var c: int = Game.s.chapter; return c < AT.size() and int(Game.s.saves) >= AT[c] and int(Game.s.tut) >= 4


static func teaser() -> String: return ["Sgt. Rook has something to show you", "Chapter 2 is ready: the scanner has a big one", "Chapter 3 is ready: Tamarack is calling", "Chapter 4 is ready: the Halden Tower"][Game.s.chapter]


static func pages(c: int) -> Array:
	var me := {"hero": true}; var g := {"look": {"skin": 0, "hair": "parted", "hairc": 5, "top": "suit", "topc": "3a3340", "tiec": "f2b632", "bottom": "jeans", "bottomc": "2b2737", "shoes": "26202f", "extra": ["glasses"]}, "body": "cm"}; var thug := {"look": {"skin": 2, "hair": "beanie", "hatc": "3a3340", "top": "jacket", "topc": "5a5468", "underc": "26202f", "extra": ["m_bandana"], "maskc": "c23b2e"}, "body": "cm"}
	match c:
		-1: return [
			{"bg": ["8fdbe0", "5fb4c4"], "cap": "Six weeks ago. The Halden Tower.", "cast": [[{"me": true}, "point", Vector3(0, 0, 0), 10, "scared"]], "say": "It's coming down!"},
			{"bg": ["ffd23f", "f2703a"], "cap": "Nobody knows how it stayed up long enough for everyone to walk out.", "cast": [[{"me": true}, "overhead", Vector3(0, 0, 0), 0, "angry"]], "low": true, "say": "HRRRNNGH!"},
			{"bg": ["2b2850", "4a4780"], "cap": "Nobody but you. Now you have a name, a mask, and rent.", "cast": [[me, "akimbo", Vector3(0, 0, 0), 0, "happy"]], "low": true}]
		0: return [
			{"bg": ["8fb0d9", "5f7fb0"], "cap": "Ninth Precinct, end of shift.", "cast": [[{"look": Folk.ALL.rook.look, "body": "cf"}, "talk", Vector3(-.5, 0, 0), 20, "neutral"], [me, "arms", Vector3(.6, 0, 0), -30, "neutral"]], "say": "Every crook this week had one of these."},
			{"bg": ["f2b632", "d98b2a"], "cap": "A business card: GANTRY AND DAUGHTERS, DEMOLITION. \"We clear the way.\"", "cast": [[g, "arms", Vector3(0, 0, 0), 0, "happy"]], "say": "Such a crowded little city."}]
		1: return [
			{"bg": ["2b2850", "3a5f7a"], "cap": "The docks. Crates marked FARM EQUIPMENT.", "cast": [[thug, "aim", Vector3(-.6, 0, 0), 20, "angry"], [thug, "arms", Vector3(.6, 0, .4), -10, "angry"]], "say": "That's no tractor."},
			{"bg": ["f2703a", "c23b2e"], "cap": "Somebody is shipping machines into Metro City. Tonight it stops.", "cast": [[me, "heavy", Vector3(0, 0, 0), 25, "angry"]], "low": true}]
		2: return [
			{"bg": ["4a4780", "2b2850"], "cap": "11:52 PM. A number you don't know.", "cast": [[g, "phone", Vector3(0, 0, 0), 15, "happy"]], "say": "Lovely farm. Is that where the pies come from?"},
			{"bg": ["a9c46a", "5f8f4a"], "cap": "Tamarack is five and a half kilometers away. You have done it in forty seconds.", "cast": [[me, "fly", Vector3(0, .4, 0), 70, "angry"]]}]
		3: return [
			{"bg": ["c23b2e", "7a2430"], "cap": "Gantry came for the one building that did not fall.", "cast": [[g, "point", Vector3(0, 0, 0), 0, "angry"]], "say": "It was SUPPOSED to come down!"},
			{"bg": ["ffd23f", "f2703a"], "cap": "Halden Tower. Again. This time you brought a cape.", "cast": [[me, "akimbo", Vector3(0, 0, 0), 0, "angry"]], "low": true, "say": "Not while I'm standing."}]
		4: return [
			{"bg": ["8fdbe0", "ffd23f"], "cap": "The Wrecker is scrap. Gantry is in a cell with a very small window.", "cast": [[me, "cheer", Vector3(0, 0, 0), 0, "happy"]], "low": true},
			{"bg": ["f3ead2", "e0d0a8"], "cap": "On Monday your shift still starts at eight.", "cast": [[{"look": Folk.ALL.odette.look, "body": "cf"}, "talk", Vector3(-.5, 0, 0), 20, "happy"], [{"me": true}, "cheer", Vector3(.6, 0, 0), -20, "happy"]], "say": "Where WERE you?"}]
	return []


static func play(c: int) -> void:
	var p := ComicPage.new(); p.panels = pages(c); p.head = "Highrise: Double Life" if c < 0 else "The end, for now" if c == 4 else "Chapter %d: %s" % [c + 1, NAMES[c]]; Game.hud.open(p); await p.done


## Opens the next chapter: a comic page, then (from chapter two) a set-piece fight.
static func begin() -> void:
	var c: int = Game.s.chapter
	if not ready() or Game.director.now: return
	await play(c)
	if c == 0: Game.s.chapter = 1; Game.pay(150, "Tip line reward"); Mail.send("rook", "Keep that card. If the scanner says docks, bring everything you've got."); Game.save(); return
	Game.director.call_out("raid%d" % c, [Vector3.ZERO, Vector3(620, Plan.CURB, 566), Vector3(-5600, 0, 50), Vector3(0, Plan.CURB, 40)][c])


static func won(c: int) -> void:
	Game.s.chapter = c + 1; Game.pay([0, 400, 600, 1500][c], ["", "Harbor Authority reward", "Tamarack passed a hat around", "Key to the city"][c]); Game.gain("hero", 200 * c)
	if c == 3:
		await play(4)
		if not "city_key" in Game.s.owned: Game.s.owned.append("city_key"); Game.say("New suit: Key to the City. It is in your wardrobe.", "level")
	else: Mail.send("rook", ["", "Dock Nineteen is clear. The crates were built to order. Somebody rich.", "Your town okay? Gantry's lawyers are not. Get some rest."][c])
	Game.save()

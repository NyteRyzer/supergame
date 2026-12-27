class_name Headlines
## Newspaper language: the subject, the verb and the kicker for each story, right and wrong.

const PARTS := {
	"mugging": [["MASKED FLIER", "LOCAL PIGEON", "CITY COUNCIL"], ["STOPS", "INVENTS", "DELAYS"], ["STREET MUGGERS", "LUNCH", "THE MOON"]],
	"robbery": [["MASKED FLIER", "BANK LOBBY FERN", "WEATHER"], ["FOILS", "MARRIES", "TICKLES"], ["BANK ROBBERS", "ACCOUNTANTS", "TUESDAY"]],
	"getaway": [["MASKED FLIER", "PARKING METER", "FOG"], ["HALTS", "SALUTES", "BORROWS"], ["GETAWAY CAR", "PARADE", "UMBRELLA"]],
	"fire": [["MASKED FLIER", "HOUSE CAT", "THE DRUM"], ["CLEARS", "BAKES", "RENTS OUT"], ["BURNING TOWER", "BIRTHDAY CAKE", "SAND"]],
	"bus": [["BARE HANDS", "KIND WORDS", "A COUPON"], ["STOP", "CONFUSE", "FEED"], ["RUNAWAY BUS", "A GOOSE", "THE HARBOR"]],
	"scaffold": [["MASKED FLIER", "WINDOW", "GRAVITY"], ["CATCHES", "PAINTS", "FORGIVES"], ["FALLING WASHERS", "A COLD", "MONDAY"]],
	"machine": [["MASKED FLIER", "OFFICE PRINTER", "BALLET"], ["SCRAPS", "HIRES", "ADOPTS"], ["ROGUE MACHINE", "NEW MAYOR", "SOUP"]],
	"meteor": [["MASKED FLIER", "WINDOW BOX", "A MIME"], ["SHATTERS", "WELCOMES", "MISQUOTES"], ["FALLING METEOR", "THE MAILMAN", "WEDNESDAY"]],
	"train": [["BARE HANDS", "KIND WORDS", "A PIGEON"], ["STOP", "BOARD", "OUTRUN"], ["RUNAWAY TRAIN", "THE LUNCH LINE", "A RUMOR"]],
	"bomb": [["MASKED FLIER", "THE CHOIR", "A PARROT"], ["LIFTS", "ANNOYS", "RENTS"], ["TICKING BOMB", "A BAKERY", "THE FOG"]],
	"jets": [["MASKED FLIER", "LOUD KITE", "THE LIBRARY"], ["GROUNDS", "ADMIRES", "HUSHES"], ["JETPACK GANG", "ALL BALLOONS", "A SNEEZE"]],
	"airliner": [["LONE HERO", "SEAGULL", "SNACK CART"], ["LANDS", "REVIEWS", "CHASES"], ["FALLING JET", "A SANDWICH", "THE SUNSET"]],
	"raid1": [["MASKED FLIER", "TUGBOAT", "SEAWEED"], ["RAIDS", "WALTZES AT", "REPAINTS"], ["DOCK NINETEEN", "THE OPERA", "A BATHTUB"]],
	"raid2": [["RAVEN TOWN", "ONE GOAT", "HAY"], ["DEFENDED", "AUCTIONED", "MISPLACED"], ["BY LONE FLIER", "AT NOON", "FOR FUN"]],
	"raid3": [["WRECKER", "DAYLIGHT", "BAGELS"], ["WRECKED AT", "SOLD AT", "BORED BY"], ["HALDEN TOWER", "HALF PRICE", "THE DENTIST"]],
	"sight": [["CROWDS", "RACCOONS", "UNPAID INTERNS"], ["FLOCK TO", "FORGET", "SWALLOW"], ["%s", "WRONG TURN", "THE CEILING"]],
}


## [three tiles per slot, already shuffled; index of the right one per slot]
static func puzzle(kind: String, place: String) -> Array:
	var tiles := []; var right := []
	for slot: Array in PARTS.get(kind, PARTS.sight):
		var good: String = slot[0]; var a := slot.duplicate(); a.shuffle(); right.append(a.find(good)); tiles.append(a.map(func(s: String) -> String: return s.replace("%s", place.to_upper())))
	return [tiles, right]


static func auto(f: Dictionary) -> String:
	var p: Array = PARTS.get(f.get("kind", "sight"), PARTS.sight); return "%s %s %s" % [p[0][0], p[1][0], p[2][0].replace("%s", f.get("where", "METRO CITY").to_upper())]

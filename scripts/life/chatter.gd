class_name Chatter
## What the city says about you.

const NAMES := ["@bridgetroll_44", "@noodle_nadia", "@gregfromfloor9", "@metro_mags", "@pigeon.fancier", "@latte_larry", "@tamarack_tess", "@brickbybrick", "@nightbus_nat", "@quarry_kid", "@deskplant", "@oldmanwhitlock"]
const LINES := {
	"mugging": ["%h stopped a mugging at %w and gave the guy his sandwich back", "Three crooks folded like lawn chairs at %w. Ten out of ten"],
	"robbery": ["I was in line at the bank. The line got shorter. The robbers got horizontal", "%h just emptied a bank robbery at %w. Of robbers"],
	"getaway": ["Getaway car did not get away. %w", "Saw %h stop a car with one hand. I can't parallel park with two"],
	"fire": ["%h carried my neighbor down nine floors. She asked to go again", "%n people out safe at %w. My plants too, somehow"],
	"bus": ["The 14 bus stopped because %h STOOD IN FRONT OF IT", "Driver of the runaway bus says the brakes were 'mostly decorative'"],
	"scaffold": ["Window washers at %w are fine. Windows still dirty", "%h held up a platform for so long I finished my coffee"],
	"machine": ["Giant robot at %w. Now it's a parking obstacle", "Who keeps building these. Who is the customer"],
	"meteor": ["%h punched a SPACE ROCK. The space rock lost", "There is meteor in my cereal. No complaints"],
	"train": ["%h stopped the 14th Street train with their boots. Still got me to work early", "The conductor asked everyone to remain calm. The conductor did not remain calm"],
	"bomb": ["Somebody left a bomb at %w. %h took it to the sky, where it belongs", "Fireworks over %w! Wait. Those were not fireworks"],
	"jets": ["Four jetpacks went up at %w. No jetpacks came down working", "%h just handed out flying lessons at %w"],
	"airliner": ["%h put a PLANE down in the bay like a bathtub toy", "I was on Flight 88. I would like my peanuts now"],
}
const IDLE := ["Rent is due at midnight and so am I", "Anyone else hear a boom around lunch?", "The Drum is sold out again", "Lost: one street light. Corner of Fulton. No questions", "Ravens won! Tamarack 21, everybody else less", "Fourteenth Street train is on time. Screenshot this"]


static func handle() -> String: return NAMES[randi() % NAMES.size()]


static func about(kind: String, n: int, grade: float, where: String) -> Array:
	var out := []; var l: Array = LINES.get(kind, ["%h was at %w"])
	out.append((l[randi() % l.size()] as String).replace("%h", Game.s.hero_name).replace("%w", where).replace("%n", str(n)))
	if grade >= .95: out.append("Not a scratch on anybody. %s is showing off" % Game.s.hero_name)
	return out

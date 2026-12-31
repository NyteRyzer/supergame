# Highrise: Double Life (design record)

**Pitch.** You live in Metro City. You can fly, lift a bus and outrun a train, and you still
have rent due on Friday. Work at the Daily Star, go to college, or go full-time as a hero
and get paid per rescue. Keep your mask on when people are watching.

**Engine and look.** Godot 4, GDScript, third-person 3D, rendered as a printed comic: ink
outlines, flat cel bands, Ben-Day dots, caption boxes, speech balloons, lettered sound
effects, page-turn transitions.

**Portability.** A Roblox remake may follow. Every number lives in `data/*.json` and every
rule in `scripts/rules/` as plain functions with no engine calls, so they can be ported.

## Original hero

The default hero is **Highrise**. When the experimental Halden Tower came down, you were in
the lobby. It should have crushed you. You held it up until everyone got out, and whatever
was in its foundation has been in you ever since.

- Powers: flight, super strength, super speed, toughness, and *momentum*: hits taken and
  dives made build **Load**, which you spend on shockwaves and slams.
- Look: art-deco skyscraper. Deep teal, ivory and copper-orange, a stepped-tower emblem, a
  cape with a stepped hem, a finned domino mask. All suits are original designs.
- Players name and recolour their own hero.

## What the brief asks for

1. **Superhero power fantasy**: free flight, strength, speed, toughness, secret identity.
2. **Three paths**: reporter at the *Daily Star*, college student, or full-time hero paid
   per crime and emergency. Switchable later from the phone.
3. **Mask rule**: using powers unmasked costs **$20**, only when a pedestrian sees it.
4. **Suits**: three to start, the rest bought.

## Lessons taken from the genre (including HYPHEN)

HYPHEN is a fan-made Spider-Man open-world game on Roblox. Its public listing and video
pages point to what makes that kind of game stick. We use the lessons, not the content.

| What works there | How it shows up here |
| --- | --- |
| School with classes, tests and homework against a secret identity | College path with classes, homework, exams, GPA; Daily Star path with deadlines |
| A deep, varied crime system | Twelve kinds of emergency that spawn in the world, plus three story fights |
| Catching people who are falling | Window-washer rescue, solved with flight |
| Collecting suits | Suit shop and wardrobe |
| Suit damage and repairs | Suit condition; at zero the mask tears off and the fine rule bites |
| Traversal with real momentum | Flight has inertia, banking, dive speed and a sound-barrier burst |

## Approaches considered

| Approach | Trade-off | Decision |
| --- | --- | --- |
| 2.5D side-scroller | Cheapest; loses open-city flight | No |
| 3D from asset packs as they come | Fast; generic look | No |
| 3D with original art plus CC0 base models, rebuilt and drawn through one comic shader | More tooling; one cohesive style | **Yes** |

## The map

- **Metro City**: about 1.9 by 1.4 km of blocks on 88 m centres, split by the Halden River. Downtown,
  University Hill, Brownstone Row, Lantern Row, the Docks, Harborview and the parks each have their own
  buildings. No two of the 82 towers share a shape, crown and colour, and names are never handed out twice.
- **Tamarack**: a small town 5.5 km west along Route 44, home of the Ravens, with Ma and Pa's farm.
- Countryside, forest and coast in between. Sights around the map each give a postcard.

## Emergencies

Mugging, bank robbery, getaway car, tower fire, runaway bus, falling scaffold, airliner going down, rogue
machine, meteor, ticking bomb, runaway train and jetpack gang. Harder ones wait until you have a few rescues. Three story fights (Dock Nineteen, Not My Town, The
Wrecker) come from the Gantry storyline, with scenes filmed in the city between them.

Calls arrive on the police scanner with a street corner, a distance, a timer and a pay estimate. Pay depends on
people saved, time left and how battered you were.

## Money

| | Star | College | Full-time hero |
| --- | --- | --- | --- |
| Share of the bounty | 65% | 65% | 85% |
| Other pay | Shift, up to $250 | Stipend by marks, up to $170 a day | None |
| Extra | Trust with the editor | A fifth off powers | More time for calls |

Rent a day: Ma and Pa's $0 (but 5.5 km out), Fulton Arms $45, Cannery Loft $120, The Larkspur $350. Better homes
mend suits cheaper. Powers cost about $12,900 in all and suits about $13,400. The test suite works out how long
that takes from the same numbers the game uses: 17 to 24 game days, or four to five and a half hours, with
something new affordable on day one. It fails if a change pushes that outside 8 to 28 days, or makes one path pay
more than 1.6 times another.

## Powers

Bought and upgraded on the phone. Flight, Strength, Toughness, Shockfront (clap) and Cornerstone (ground slam) from the
start; Daybreak (heat beams), Cold Front (freezing breath), Blueprint (see through walls) and Party Line (hear
trouble early), Whirlwind and Sunflare to learn. A guard or a dodge at the last moment turns the blow around, and a
long run of hits fills up to Overdrive. Strength decides what you can lift: lamps, trees and cars first, then vans, then buses.

## Phone

Scanner, Map, Work, Powers, Suits, Homes, Chatter (what the city says about you), Texts, Sky runs (ring
races), Records, Camera, Radio, Together (shared city) and Settings.

## Playing together

Up to four on one network. The host owns the clock, the calls and the crooks. Everyone moves their own
hero, reports their own hits and is paid in full. Shared cities get muggings, robberies, rogue machines and the
story fights; the vehicle and fire emergencies are single-player only.

## Devices

One project for desktop and Android. Touch buttons can be moved, resized, faded and mirrored, stay clear of
camera holes, and hide while a controller is in use. Graphics start at Medium on phones. The picture
softens and sharpens by itself to hold the frame rate, and the graphics setting drops only when that does not help.
Shopfronts are drawn on a second processor core while you fly toward them.

## People

- Eight people can become friends, in five steps from stranger to close friend. One good talk or one good text a day counts, so it follows the days and not the clicks.
- Each friendship is worth something small and useful: better pay, more time in class, cheaper repairs, one fine torn up. None of it is needed to finish the game.
- Up to 450 people walk the pavements. They are drawn a block at a time, simpler in the distance, until the hero comes near, when the closest ones become full characters who can look, run, fine and be rescued.

## Names to settle before a public release

"Daily Star" is a real newspaper and appears in early Superman comics, and "Metro City" is used in other games
and films. Both live in a few strings and can be changed at any time.

## Later

More villains and jobs, drivable vehicles, more housing, dating, hero teams, a cosmetic store that never sells
power, online play beyond one network.

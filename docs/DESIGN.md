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
| A deep, varied crime system | Seven incident types that spawn in the world and can be stumbled on |
| Catching people who are falling | Window-washer rescue, solved with flight |
| Collecting suits | Suit shop and wardrobe |
| Suit damage and repairs | Suit condition; at zero the mask tears off and the fine rule bites |
| Traversal with real momentum | Flight has inertia, banking, dive speed and a sound-barrier burst |

## Approaches considered

| Approach | Trade-off | Decision |
| --- | --- | --- |
| 2.5D side-scroller | Cheapest; loses open-city flight | No |
| 3D with bought asset packs | Fast; generic look, licences to track | No |
| 3D with generated original art and a comic shader | More tooling; one cohesive style | **Yes** |

## Incidents

Crimes: mugging, bank robbery, getaway car. Emergencies: tower fire, runaway bus, falling
window washers, rogue machine.

## Later phases

Villain storyline (Archon, Warden, Tempest, Colossus), more jobs, drivable vehicles, more
housing, dating, hero teams, cosmetics store, larger city.

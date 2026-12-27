# Highrise: Double Life

A comic-book superhero life sim in Godot 4.7. You live in Metro City, you can fly and lift a bus, and you
still owe rent. Work at the Daily Star, go to college, or be a full-time hero paid per rescue.

![Flying over Metro City at dusk](docs/shots/flying.jpg)
![Outside the Daily Star](docs/shots/street.jpg)
![The same streets after dark](docs/shots/night.jpg)
![Main Street, Tamarack](docs/shots/tamarack.jpg)
![Lifting a parked car outside the Daily Star](docs/shots/lifting.jpg)

## Play

Builds for Linux, Windows, macOS and Android come out of the **Test and build** workflow (Actions tab, open
the latest run, download `Highrise-builds`).

- **Android**: copy `Highrise-Android.apk` to the phone or handheld, open it, and allow installing from that
  app. Needs a 64-bit device with Android 7 or later. Touch controls appear by themselves and hide when a
  controller is used.
- **macOS**: the app is not notarized. The first time, right-click it and choose Open.
- **Linux**: `chmod +x Highrise.x86_64` if it will not start.

## Controls

| | Keyboard and mouse | Controller | Touch |
| --- | --- | --- | --- |
| Move, look | WASD, mouse | Sticks | Left thumb, drag on the right |
| Jump; twice to fly; climb | Space | A | UP |
| Descend | Ctrl | LT | DOWN |
| Run, fly fast | Shift | RT | FAST |
| Dodge, supersonic boost | Q | LB | BOOST |
| Punch, throw, swing | Left click | X | HIT |
| Heavy hit | Right click | Y | HEAVY |
| Fire the chosen power | Middle click, or 1 to 4 | RB | POWER |
| Change power | Mouse wheel | D-pad left and right | NEXT |
| Guard, catch vehicles | R | LT | GUARD |
| Lift, carry, put down | F | B | GRAB |
| Use, talk, go in | E | B | USE |
| X-ray sight | 5 | R3 | X-RAY |
| Suit on or off | T | D-pad up | SUIT |
| Mask on or off | H | D-pad down | MASK |
| Phone | Tab | View | PHONE |
| Pause | Esc | Menu | MENU |

Touch buttons can be moved, resized, faded and mirrored for left-handed play in the settings.

## How it fits together

- `data/balance.json`, `data/suits.json`: every number and price.
- `scripts/rules/rules.gd`: every rule as a plain function. No engine calls, so it can be ported.
- `scripts/world`: the city, Tamarack and the land between, built in code from a kit of parts.
- `scripts/hero`, `scripts/life`, `scripts/incidents`: the hero, everyday life, and the emergencies.
- `scripts/ui`: the HUD, phone, touch controls and comic pages.
- `docs/DESIGN.md`: what the game is and why.

## Tests

```bash
godot --headless --path . res://tests/test_runner.tscn
```

Rules, saves, prices, the economy, the mask fine and the city. `tests/play` holds bots that play the real
game: `controls` (touch and controller), `shared` (two players), `calls` (every emergency) and `life` (whole
days on each path).

See [CREDITS.txt](CREDITS.txt) for licences.

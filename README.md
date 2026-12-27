<h1 align="center">Highrise: Double Life</h1>

<p align="center"><img src="docs/page/cover.jpg" alt="Highrise: Double Life. You can catch a falling airliner. You still owe rent." width="100%"></p>

<p align="center">
<b>A comic-book superhero life sim.</b> Fly across a huge city, lift a bus, stop a robbery, and still make it to work by eight.
</p>

<p align="center">
<a href="https://github.com/NyteRyzer/supergame/releases/latest/download/Highrise-Android.apk"><img src="docs/page/dl-android.png" alt="Download for Android" height="68"></a>
<a href="https://github.com/NyteRyzer/supergame/releases/latest/download/Highrise-Windows.zip"><img src="docs/page/dl-windows.png" alt="Download for Windows" height="68"></a>
<a href="https://github.com/NyteRyzer/supergame/releases/latest/download/Highrise-macOS.zip"><img src="docs/page/dl-macos.png" alt="Download for macOS" height="68"></a>
<a href="https://github.com/NyteRyzer/supergame/releases/latest/download/Highrise-Linux.zip"><img src="docs/page/dl-linux.png" alt="Download for Linux" height="68"></a>
</p>

<p align="center"><a href="https://github.com/NyteRyzer/supergame/releases">All versions</a> · <a href="#installing">Installing</a> · <a href="#controls">Controls</a> · <a href="docs/DESIGN.md">Design notes</a></p>

<p align="center"><img src="docs/page/reel.webp" alt="Flying, fighting, throwing a car, breaking the sound barrier, slamming the ground and freezing a crook" width="100%"></p>

## You have two lives. Good luck.

<img src="docs/page/page.jpg" alt="A comic page: a fight, lifting a car, a sonic boom, an airliner, the newsroom, the night shift and the walk home in Tamarack" width="100%">

- **Pick a path.** Report for the *Daily Star*, study at Metro University, or go full time and get paid for every rescue.
- **Pay the rent.** Live free with Ma and Pa out in Tamarack, a long flight from the city, or rent a studio, a loft or a penthouse by the day.
- **Keep the mask on.** Use a power where somebody can see your bare face and it costs you $20. If nobody saw, it never happened.
- **Answer the scanner.** Muggings, bank robberies, getaway cars, tower fires, runaway buses, falling scaffolds, rogue machines, and one airliner.
- **Pick things up.** Cars, street lights, mailboxes, crooks. Then put them down, at speed.
- **Explore.** Metro City has 82 towers and 2,861 shops, and no two have the same sign. Far beyond it is the small town of Tamarack, home of the Ravens.
- **Share a city.** Host yours, and a friend can fly in and help.

## Powers

<img src="docs/page/powers.jpg" alt="Six panels of powers: ground slam, thunderclap, heat beam, freezing breath, changing into the suit, and a black and white impact frame" width="100%">

Earn money and train flight, strength and toughness, then learn the ground slam, the thunderclap, heat from your eyes, freezing breath, X-ray sight and long-range hearing.

## Twelve suits

<img src="docs/page/suits.jpg" alt="All twelve suits side by side" width="100%">

Three are yours from the start. The rest have price tags.

## Controls

<img src="docs/page/keys.png" alt="Keyboard map of the default keys" width="100%">

Every key can be changed in the game: press **F1**. Controllers and touch screens work too, and the game switches by itself when you pick one up.

<details>
<summary><b>Full list for keyboard, controller and touch</b></summary>

| | Keyboard and mouse | Controller | Touch |
| --- | --- | --- | --- |
| Move, look | WASD, mouse or arrow keys | Sticks | Left thumb, drag on the right |
| Jump; twice to fly; hold to climb | Space | A | UP |
| Sink | C (or Ctrl) | LT | DOWN |
| Run, fly fast | Shift | RT | FAST |
| Supersonic | Shift twice and hold (or hold Q) | LB | BOOST |
| Dodge | Q | LB | BOOST |
| Keep going without holding a key | Z | | |
| Punch, throw, swing | Left click or J; hold to keep punching | X | HIT |
| Heavy hit | Right click or K | Y | HEAVY |
| Use the chosen power | Middle click or L | RB | POWER |
| Choose a power | 1 to 4 to use it at once, mouse wheel to change | D-pad left and right | NEXT |
| Guard, catch vehicles | R | LT | GUARD |
| Lift, carry, put down | F | B | GRAB |
| Use, talk, go in | E | B | USE |
| X-ray sight | V or 5 | R3 | X-RAY |
| Suit, mask | T, H | D-pad up, D-pad down | SUIT, MASK |
| Phone, map, track a call | Tab, M, G | View | PHONE |
| Keys, pause | F1, Esc | Menu | MENU |

Touch buttons can be moved, resized, faded and mirrored for left-handed play in the settings.

</details>

## Installing

| Your device | What to do |
| --- | --- |
| **Android phones and handhelds** | Download [Highrise-Android.apk](https://github.com/NyteRyzer/supergame/releases/latest/download/Highrise-Android.apk), open it, and allow installing from that app when Android asks. Needs a 64-bit device with Android 7 or later. |
| **Windows** | Unzip [Highrise-Windows.zip](https://github.com/NyteRyzer/supergame/releases/latest/download/Highrise-Windows.zip) and run `Highrise.exe`. The game is not signed, so Windows may warn you: choose *More info*, then *Run anyway*. |
| **macOS** | Unzip [Highrise-macOS.zip](https://github.com/NyteRyzer/supergame/releases/latest/download/Highrise-macOS.zip). The app is not notarized by Apple. If macOS blocks it the first time, open *System Settings → Privacy & Security* and choose *Open Anyway*. |
| **Linux** | Unzip [Highrise-Linux.zip](https://github.com/NyteRyzer/supergame/releases/latest/download/Highrise-Linux.zip) and run `Highrise.x86_64`. If it will not start, run `chmod +x Highrise.x86_64` first. |

## Building it yourself

Open the folder in [Godot 4.7.2](https://godotengine.org/download) and press play. Everything is drawn or generated by the code and the assets in this repository.

<details>
<summary><b>How it fits together</b></summary>

- `data/balance.json`, `data/suits.json`: every number and price.
- `scripts/rules/rules.gd`: every rule as a plain function. No engine calls, so it can be ported.
- `scripts/world`: the city, Tamarack and the land between, built in code from a kit of parts.
- `scripts/hero`, `scripts/life`, `scripts/incidents`: the hero, everyday life, and the emergencies.
- `scripts/hero/fx.gd`, `shaders/pop.gdshaderinc`: every comic effect, all drawn by one small shader.
- `scripts/ui`: the HUD, phone, touch controls and comic pages.
- `docs/DESIGN.md`: what the game is and why.

</details>

<details>
<summary><b>Tests</b></summary>

```bash
godot --headless --path . res://tests/test_runner.tscn
```

Rules, saves, prices, the economy, the mask fine, the city, fights and effects. `tests/play` holds bots that
play the real game: `keys` (keyboard and mouse), `controls` (touch and controller), `shared` (two players),
`calls` (every emergency), `resume` (saving and coming back) and `life` (whole days on each path).

</details>

Licences for the engine, fonts and base models are in [CREDITS.txt](CREDITS.txt).

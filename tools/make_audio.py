"""Makes every sound and song in the game from scratch. Usage: python tools/make_audio.py [sfx|music|name ...]"""
import sys, os, numpy as np
from scipy.signal import butter, sosfilt, lfilter
import soundfile as sf
SR = 32000; OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio"); rng = np.random.default_rng(7)

def t(d): return np.arange(int(d * SR)) / SR
def noise(d): return rng.uniform(-1, 1, int(d * SR))
def filt(x, lo=None, hi=None, o=2):
    if lo and hi: s = butter(o, [lo, min(hi, SR / 2 - 100)], "band", fs=SR, output="sos")
    elif lo: s = butter(o, lo, "high", fs=SR, output="sos")
    else: s = butter(o, min(hi, SR / 2 - 100), "low", fs=SR, output="sos")
    return sosfilt(s, x)
def env(d, a=.005, k=6.0): x = t(d); return np.minimum(x / a, 1) * np.exp(-k * x)
def sweep(f0, f1, d, c=1.0): x = t(d) / d; f = f0 + (f1 - f0) * x ** c; return np.sin(2 * np.pi * np.cumsum(f) / SR)
def tone(f, d, h=(1, .4, .2)): x = t(d); return sum(a * np.sin(2 * np.pi * f * (i + 1) * x) for i, a in enumerate(h))
def saw(f, d, n=14): x = t(d); return sum(np.sin(2 * np.pi * f * k * x) / k for k in range(1, n) if f * k < SR / 2.2) * .6
def mix(*p):
    n = max(int(o * SR) + len(x) for o, x in p); y = np.zeros(n)
    for o, x in p: i = int(o * SR); y[i:i + len(x)] += x
    return y
def fold(x, g=2.0): return np.tanh(x * g)
def verb(x, d=.35, w=.25):
    n = int(d * SR); ir = rng.normal(0, 1, n) * np.exp(-7 * np.arange(n) / n); ir = filt(ir, 300, 5000); y = np.convolve(x, ir)[:len(x) + n]; y /= np.abs(y).max() + 1e-9; z = np.zeros(len(y)); z[:len(x)] = x; return z + y * w * np.abs(x).max()
def save(n, x, v=.85, stereo=False):
    x = np.asarray(x); x = x / (np.abs(x).max() + 1e-9) * v
    if not stereo: f = min(200, len(x) // 4); x[-f:] *= np.linspace(1, 0, f)
    p = os.path.join(OUT, n + ".ogg")
    with sf.SoundFile(p, "w", SR, x.shape[1] if stereo else 1, format="OGG", subtype="VORBIS", compression_level=.72 if stereo else .55) as fh:
        for i in range(0, len(x), 8000): fh.write(x[i:i + 8000])

def boomy(d, f=60, k=5, hi=900): return fold(sweep(f * 2.4, f * .6, d, .4) * env(d, .002, k) * 1.3 + filt(noise(d), None, hi) * env(d, .001, k * 1.3) * 1.6, 1.6)
def chord(fs, d, k=3, h=(1, .5, .3, .15)): return sum(tone(f, d, h) for f in fs) * env(d, .006, k)
def bell(f, d=.5, k=8): x = t(d); return (np.sin(2 * np.pi * f * x) + .5 * np.sin(2 * np.pi * f * 2.76 * x) * np.exp(-12 * x) + .3 * np.sin(2 * np.pi * f * 5.4 * x) * np.exp(-20 * x)) * env(d, .002, k)
def metal(d, fs, k=9): return sum(np.sin(2 * np.pi * f * t(d) + i) * np.exp(-(k + i * 3) * t(d)) for i, f in enumerate(fs)) + filt(noise(d), 2500, 9000) * env(d, .001, 40)

SFX = {
 "fine": lambda: mix((0, bell(520, .4)), (.11, bell(392, .6)), (.0, filt(noise(.05), 1500) * .5)),
 "hop": lambda: sweep(220, 420, .12) * env(.12, .005, 14) + filt(noise(.12), 600, 3000) * env(.12, .01, 22) * .5,
 "takeoff": lambda: filt(noise(.8), 200, 2600) * env(.8, .05, 4) + sweep(90, 340, .8) * env(.8, .03, 4) * .8,
 "sonic": lambda: verb(mix((0, boomy(1.0, 58, 4.5, 1600)), (.03, filt(noise(1.1), 500, 6000) * env(1.1, .02, 4) * .8)), .7, .4),
 "crash": lambda: mix((0, boomy(.7, 70, 7, 1800)), (.02, metal(.7, [410, 733, 1190, 1777, 2311], 7) * .5), (.09, filt(noise(.4), 1800, 9000) * env(.4, .002, 12) * .5)),
 "land": lambda: boomy(.3, 75, 14, 700), "step": lambda: filt(noise(.06), 200, 1600) * env(.06, .002, 60),
 "dash": lambda: filt(noise(.3), 700, 5000) * np.sin(np.linspace(0, np.pi, int(.3 * SR))) ** 2,
 "swing": lambda: filt(noise(.42), 250, 1900) * np.sin(np.linspace(0, np.pi, int(.42 * SR))) ** 3 + sweep(120, 70, .42) * env(.42, .1, 7) * .4,
 "swish": lambda: filt(noise(.17), 1100, 6000) * np.sin(np.linspace(0, np.pi, int(.17 * SR))) ** 2,
 "hit": lambda: fold(mix((0, sweep(230, 60, .16, .5) * env(.16, .001, 20)), (0, filt(noise(.09), 700, 5200) * env(.09, .001, 40))), 2.4),
 "hit_heavy": lambda: verb(fold(mix((0, sweep(190, 38, .38, .4) * env(.38, .001, 9) * 1.4), (0, filt(noise(.16), 300, 4500) * env(.16, .001, 22))), 2.6), .3, .2),
 "clank": lambda: metal(.45, [620, 947, 1530, 2290, 3310], 8), "ping": lambda: metal(.25, [1900, 2870, 4100], 18),
 "clap": lambda: verb(mix((0, boomy(.6, 80, 7, 3500)), (0, filt(noise(.5), 200, 7000) * env(.5, .001, 9))), .5, .4),
 "dive": lambda: sweep(900, 160, .55) * env(.55, .02, 4) * .5 + filt(noise(.55), 500, 4000) * env(.55, .1, 4) * .6,
 "slam": lambda: verb(mix((0, boomy(1.0, 46, 5, 1100) * 1.3), (.05, filt(noise(.8), 200, 2400) * env(.8, .01, 6) * .6)), .5, .3),
 "beam": lambda: fold(saw(110, .7) * .5 + saw(221.5, .7) * .4 + sweep(700, 1300, .7) * .3, 1.6) * env(.7, .03, 2.2) + filt(noise(.7), 3000) * env(.7, .03, 3) * .3,
 "breath": lambda: filt(noise(1.0), 900, 6500) * np.minimum(t(1.0) / .15, 1) * np.exp(-1.8 * t(1.0)) + bell(2100, 1.0, 5) * .08,
 "sight": lambda: mix((0, sweep(300, 1200, .35) * env(.35, .05, 6) * .6), (.12, bell(1244, .5) * .5), (.2, bell(1864, .5) * .3)),
 "lift": lambda: fold(saw(58, .5) * env(.5, .06, 4) + filt(noise(.5), 150, 900) * env(.5, .05, 5), 1.5) + metal(.5, [280, 512, 777], 8) * .25,
 "thud": lambda: boomy(.35, 62, 12, 600), "throw": lambda: mix((0, filt(noise(.4), 300, 2600) * np.sin(np.linspace(0, np.pi, int(.4 * SR))) ** 2), (.02, sweep(260, 90, .35) * env(.35, .03, 7) * .7)),
 "grab": lambda: mix((0, filt(noise(.08), 400, 3000) * env(.08, .001, 40)), (.03, metal(.25, [350, 610, 1010], 14) * .6)),
 "oof": lambda: filt(saw(130, .2) * env(.2, .01, 16), 250, 1500) + boomy(.2, 90, 18, 900) * .7,
 "rip": lambda: mix(*[(i * .045, metal(.25, [300 + i * 60, 900 + i * 90, 1700], 14) * .5 + filt(noise(.25), 500, 5000) * env(.25, .001, 20)) for i in range(4)]),
 "ko": lambda: mix(*[(i * .17, tone(f, .3, (1, .5, .25)) * env(.3, .01, 7)) for i, f in enumerate([392, 349, 311, 233])]),
 "change": lambda: mix((0, filt(noise(.5), 600, 6000) * np.sin(np.linspace(0, np.pi, int(.5 * SR))) ** 2 * .6), *[(.08 + i * .06, bell(f, .5, 7) * .5) for i, f in enumerate([523, 659, 784, 1047])]),
 "mask": lambda: mix((0, filt(noise(.08), 1500, 7000) * env(.08, .002, 40)), (.05, bell(880, .2, 18) * .4)),
 "skid": lambda: (filt(noise(.8), 1500, 3400) + sweep(1900, 1300, .8) * .5) * np.minimum(t(.8) / .04, 1) * np.exp(-2.5 * t(.8)),
 "splash": lambda: verb(filt(noise(.9), 350, 5200) * env(.9, .02, 4.5) + sweep(300, 90, .9) * env(.9, .01, 9), .5, .3),
 "boom": lambda: verb(mix((0, boomy(1.4, 44, 3.6, 1300) * 1.3), (.04, filt(noise(1.2), 100, 3000) * env(1.2, .01, 4))), .8, .4),
 "shatter": lambda: mix(*[(rng.uniform(0, .22), bell(rng.uniform(1800, 5200), .3, 16) * rng.uniform(.2, .6)) for _ in range(16)], (0, filt(noise(.2), 2500) * env(.2, .001, 18))),
 "freeze": lambda: mix(*[(i * .028, bell(1500 + i * 230 + rng.uniform(-80, 80), .3, 14) * .4) for i in range(10)], (0, filt(noise(.4), 3500) * env(.4, .05, 8) * .5)),
 "tell": lambda: mix((0, bell(1318, .16, 18)), (.07, bell(1760, .22, 14))), "zap": lambda: fold(sweep(1900, 180, .22, .6) + saw(190, .22) * .5, 2) * env(.22, .002, 12),
 "shot": lambda: mix((0, fold(noise(.05) * 2) * env(.05, .0005, 50)), (0, boomy(.25, 95, 18, 2600))),
 "hiss": lambda: filt(noise(.9), 2400) * env(.9, .03, 5), "snap": lambda: mix((0, metal(.4, [510, 1330, 2900], 10)), (.02, sweep(900, 200, .3) * env(.3, .002, 12) * .5)),
 "horn": lambda: (saw(311, .7) + saw(392, .7)) * np.minimum(t(.7) / .02, 1) * np.minimum((.7 - t(.7)) / .06, 1) * .5,
 "scanner": lambda: mix((0, filt(noise(.14), 900, 3800) * .5 * np.ones(int(.14 * SR))), (.14, tone(988, .12) * .7), (.3, tone(1319, .12) * .7), (.46, filt(noise(.5), 900, 3200) * .28 * env(.5, .01, 3)), *[(.5 + i * .07, filt(saw(140 + rng.uniform(-25, 45), .06) * env(.06, .005, 14), 500, 2400) * .9) for i in range(6)]),
 "saved": lambda: mix(*[(i * .08, chord([f, f * 1.25], .45, 6) * .4) for i, f in enumerate([523, 659, 784])]),
 "win": lambda: verb(mix(*[(o, sum(filt(saw(f, d), None, 3200) for f in fs) * env(d, .015, k) * .4) for o, fs, d, k in [(0, [392, 494, 587], .22, 9), (.18, [392, 494, 587], .2, 9), (.34, [523, 659, 784], .3, 6), (.62, [587, 740, 880, 1175], 1.1, 2.6)]]), .5, .25),
 "lose": lambda: mix(*[(i * .26, filt(saw(f, .5), None, 1400) * env(.5, .02, 5)) for i, f in enumerate([330, 311, 294, 220])]),
 "cash": lambda: mix((0, metal(.1, [2400, 3900], 30) * .5), (.05, bell(1568, .4, 9)), (.12, bell(2093, .6, 8))), "spend": lambda: mix((0, bell(880, .2, 16)), (.08, bell(659, .3, 13))),
 "buy": lambda: mix((0, bell(784, .2, 14)), (.09, bell(988, .2, 14)), (.18, bell(1319, .5, 8))), "level": lambda: mix(*[(i * .075, chord([f], .5, 5)) for i, f in enumerate([392, 494, 587, 784, 988])]),
 "upgrade": lambda: verb(mix((0, sweep(200, 900, .5, 1.6) * env(.5, .1, 3) * .6), *[(.3 + i * .05, bell(f, .8, 5) * .5) for i, f in enumerate([587, 740, 880, 1175, 1480])]), .5, .3),
 "good": lambda: mix((0, bell(784, .2, 14)), (.09, bell(1175, .4, 9))), "bad": lambda: mix((0, filt(saw(196, .16), None, 1500) * env(.16, .01, 9)), (.15, filt(saw(165, .3), None, 1500) * env(.3, .01, 7))),
 "click": lambda: filt(noise(.03), 1200, 6000) * env(.03, .001, 90) + bell(1200, .03, 60) * .4, "tick": lambda: bell(1500, .05, 70), "use": lambda: bell(660, .12, 26) + 0,
 "page": lambda: filt(noise(.26), 1300, 7500) * (np.sin(np.linspace(0, np.pi, int(.26 * SR))) ** 2) * (1 + .5 * np.sin(2 * np.pi * 38 * t(.26))),
 "card": lambda: mix((0, bell(1047, .3, 10)), (.1, bell(1397, .3, 10)), (.2, bell(1760, .6, 7))), "text": lambda: mix((0, bell(1319, .14, 20)), (.1, bell(1568, .22, 16))),
 "shutter": lambda: mix((0, filt(noise(.03), 1500) * env(.03, .001, 80)), (.07, filt(noise(.05), 900, 6000) * env(.05, .001, 60))), "ring": lambda: mix((0, bell(1175, .5, 8)), (.05, bell(1760, .6, 7))),
 "go": lambda: mix((0, tone(440, .15) * env(.15, .005, 9)), (.22, tone(440, .15) * env(.15, .005, 9)), (.44, tone(880, .5) * env(.5, .005, 5))), "sew": lambda: mix(*[(i * .055, filt(noise(.03), 800, 4500) * env(.03, .001, 70) + metal(.03, [900], 40) * .3) for i in range(11)]),
 "door": lambda: mix((0, metal(.12, [700, 1240], 26) * .4), (.1, boomy(.25, 100, 16, 900))), "sleep": lambda: mix(*[(i * .3, bell(f, 1.0, 3.5) * .5) for i, f in enumerate([659, 587, 494, 392])]),
 "thunder": lambda: verb(mix((0, filt(noise(.35), 500, 5000) * env(.35, .002, 12) * .6), (.06, boomy(2.6, 34, 1.7, 420) * 1.2), (.5, boomy(1.8, 29, 2.2, 300) * .8), (1.1, filt(noise(1.8), 30, 240) * env(1.8, .2, 2) * 1.6)), .9, .35),
 "meow": lambda: (lambda x: filt(sum(np.sin(2 * np.pi * np.cumsum((520 + 330 * np.sin(np.pi * np.minimum(x / .5, 1)) ** 1.3) * k) / SR) / k ** 1.1 for k in range(1, 8)), 500, 4200) * np.sin(np.pi * np.clip(x / .55, 0, 1)) ** .7)(t(.55)) * .6,
 "camera": lambda: mix((0, filt(noise(.03), 1500, 8000) * env(.03, .001, 90)), (.07, filt(noise(.05), 900, 6000) * env(.05, .001, 60)), (.12, sweep(3000, 5200, .3) * env(.3, .05, 9) * .12)),
 "bus": lambda: mix((0, filt(noise(.7), 1800) * env(.7, .02, 6) * .5), (.3, filt(saw(62, 1.2), None, 400) * np.minimum(t(1.2) / .3, 1) * np.exp(-1.4 * t(1.2)))),
}

# ---- loops
def loop(x, f=.5): n = int(f * SR); a = x[:n] * np.linspace(0, 1, n) + x[-n:] * np.linspace(1, 0, n); return np.concatenate([a, x[n:-n]])
LOOPS = {
 "wind": lambda: loop(filt(noise(6), 180, 1500) * (1 + .3 * np.sin(2 * np.pi * .35 * t(6)))),
 "city": lambda: loop(filt(noise(12), 60, 420) * .9 + filt(noise(12), 400, 1500) * .12 + mix((0, np.zeros(12 * SR)), (2.2, filt(saw(330, .35) + saw(415, .35), None, 1200) * .05), (7.6, filt(saw(294, .5) + saw(370, .5), None, 900) * .04), (9.8, filt(saw(294, .2), None, 900) * .04))[:12 * SR]),
 "country": lambda: loop(filt(noise(12), 150, 700) * .35 + mix((0, np.zeros(12 * SR)), *[(rng.uniform(.5, 11), sweep(2600 + rng.uniform(-500, 900), 3300, .11) * env(.11, .01, 18) * .22) for _ in range(26)])[:12 * SR]),
 "rain": lambda: loop(filt(noise(7), 900, 7500) * .5 + filt(noise(7), 200, 900) * .25 + mix((0, np.zeros(7 * SR)), *[(rng.uniform(.1, 6.8), sweep(rng.uniform(1600, 3400), rng.uniform(900, 1500), .035) * env(.035, .001, 80) * rng.uniform(.1, .45)) for _ in range(170)])[:7 * SR]),
 "train": lambda: loop(filt(noise(4), 60, 380) * .8 + mix((0, np.zeros(4 * SR)), *[(i * .5 + d, (boomy(.12, 90, 26, 1200) + metal(.12, [700, 1240], 30) * .4) * .5) for i in range(8) for d in (0, .13)])[:4 * SR]),
 "engine": lambda: loop(fold(saw(70, 3) * .6 + filt(noise(3), 60, 500), 1.2)),
}

# ---- music: a small band
N = {n: i for i, n in enumerate(["C", "Db", "D", "Eb", "E", "F", "Gb", "G", "Ab", "A", "Bb", "B"])}
def hz(m): return 440 * 2 ** ((m - 69) / 12)
Q = {"": (0, 4, 7), "m": (0, 3, 7), "7": (0, 4, 7, 10), "m7": (0, 3, 7, 10), "M7": (0, 4, 7, 11), "9": (0, 4, 7, 10, 14), "m9": (0, 3, 7, 10, 14), "6": (0, 4, 7, 9), "sus": (0, 5, 7)}
def parse(c): r = c[:2] if len(c) > 1 and c[1] == "b" else c[0]; return N[r], Q[c[len(r):]]
def bass(m, d): x = t(d); f = hz(m); y = np.sin(2 * np.pi * f * x) + .5 * np.sin(4 * np.pi * f * x) * np.exp(-6 * x) + .25 * np.sin(6 * np.pi * f * x) * np.exp(-12 * x); return y * np.minimum(x / .004, 1) * np.exp(-2.2 * x) * np.minimum((d - x) / .02, 1)
def ep(m, d): x = t(d); f = hz(m); return np.sin(2 * np.pi * f * x + 1.4 * np.sin(2 * np.pi * f * 2 * x) * np.exp(-5 * x)) * np.exp(-2.4 * x) * np.minimum(x / .004, 1) * np.minimum((d - x) / .03, 1)
def brass(m, d): x = t(d); f = hz(m) * (1 + .004 * np.sin(2 * np.pi * 5.2 * x) * np.minimum(x * 2, 1)); p = 2 * np.pi * np.cumsum(f) / SR; b = np.minimum(x / .05, 1) * (.55 + .45 * np.exp(-3 * x)); y = sum(np.sin(p * k) / k ** (2.1 - b.mean()) for k in range(1, 10)); return y * b * np.minimum((d - x) / .04, 1) * .5
def pad(m, d): x = t(d); return sum(np.sin(2 * np.pi * hz(m) * (1 + q) * x + q * 900) for q in (-.003, 0, .003)) / 3 * np.minimum(x / .5, 1) * np.minimum((d - x) / .5, 1)
def vibe(m, d): return bell(hz(m), max(d, .6), 3.2)
def gtr(m, d): x = t(.16); return filt(saw(hz(m), .16), 300, 3200) * np.exp(-26 * x)
KICK = sweep(150, 45, .22, .4) * env(.22, .001, 14) * 1.2; SNARE = filt(noise(.2), 900, 7000) * env(.2, .001, 20) + tone(190, .2) * env(.2, .001, 26) * .5; HAT = filt(noise(.05), 6500) * env(.05, .001, 70); OPEN = filt(noise(.22), 6000) * env(.22, .001, 14); BRUSH = filt(noise(.16), 1800, 7000) * env(.16, .03, 16); RIDE = metal(.35, [3100, 4650, 5900, 7300], 9) * .5
def song(bpm, chords, lead, style, swing=0.0, reps=1, key=0):
    b = 60 / bpm; bars = len(chords); L = int(bars * 4 * b * reps * SR); Lc = np.zeros(L + SR * 2); R = Lc.copy()
    def put(at, x, v, p=0.0):
        i = int(at * SR)
        if i >= L: return
        e = min(len(x), len(Lc) - i); Lc[i:i + e] += x[:e] * v * (1 - max(p, 0)); R[i:i + e] += x[:e] * v * (1 + min(p, 0))
    def at(bar, beat): f = beat % 1; f = f + swing * (.17 if abs(f - .5) < .01 else 0); return (bar * 4 + int(beat) + f) * b
    for rep in range(reps):
        for i, c in enumerate(chords):
            bar = i + rep * bars; r, q = parse(c); r += key; lo = 36 + (r % 12) - (12 if r % 12 > 7 else 0); mid = [57 + (r + s - 9) % 12 for s in q[:4]]; nx, _ = parse(chords[(i + 1) % bars]); nlo = 36 + ((nx + key) % 12) - (12 if (nx + key) % 12 > 7 else 0); full = rep > 0 or i >= bars // 4
            if style == "funk":
                for bt, m, d in [(0, lo, .6), (.75, lo + 12, .2), (1.5, lo, .4), (2, lo + 7, .4), (2.75, lo + 10, .22), (3.5, nlo - 1, .4)]: put(at(bar, bt), bass(m, d * b), .55)
                for bt in (.5, 1.5, 2.5, 3.5): [put(at(bar, bt), gtr(m + 12, .1), .13, .4) for m in mid]
                for bt in (0, 2.5): put(at(bar, bt), KICK, .7)
                for bt in (1, 3): put(at(bar, bt), SNARE, .4)
                for k in range(8): put(at(bar, k / 2), HAT if k != 7 else OPEN, .16, -.3)
                if full: [put(at(bar, 0), ep(m, 1.6 * b), .11, -.3) for m in mid]
            elif style == "jazz":
                walk = [lo, lo + q[1], lo + q[2], nlo + (1 if i % 2 else -1)]
                for k in range(4): put(at(bar, k), bass(walk[k], .95 * b), .5); put(at(bar, k), RIDE, .1, .3)
                for bt in (1, 3): put(at(bar, bt), BRUSH, .28); put(at(bar, bt + .5), RIDE, .06, .3)
                for bt, d in ((.5, 1.0), (2.5, .5)): [put(at(bar, bt), ep(m, d * b * 1.6), .13, -.35) for m in mid]
            elif style == "action":
                for k in range(8): put(at(bar, k / 2), bass(lo + (12 if k % 4 == 3 else 0), .42 * b), .55)
                for bt in (0, 1.75, 2.5): put(at(bar, bt), KICK, .8)
                for bt in (1, 3): put(at(bar, bt), SNARE, .5)
                for k in range(16): put(at(bar, k / 4), HAT, .13 if k % 2 else .2, .25 * (-1) ** k)
                for bt, d in ((0, .35), (1.5, .3), (3, .6)): [put(at(bar, bt), brass(m, d * b), .11, .2) for m in mid]
                for k in range(8): put(at(bar, k / 2), gtr(mid[k % len(mid)] + 12, .1), .16, -.4)
            elif style == "march":
                for bt in (0, 2): put(at(bar, bt), KICK, .8); put(at(bar, bt), bass(lo, 1.6 * b), .6)
                for bt in (1, 3, 3.5): put(at(bar, bt), SNARE, .34)
                for bt in (1.5, 3.5): put(at(bar, bt), bass(lo + 7, .4 * b), .45)
                for k in range(8): put(at(bar, k / 2), HAT, .12)
                [put(at(bar, 0), pad(m, 4 * b), .13, .3) for m in mid]; [put(at(bar, 2), brass(m, .5 * b), .1, -.3) for m in mid]
            elif style == "calm":
                put(at(bar, 0), bass(lo, 3.6 * b), .4)
                for k in range(6): put(at(bar, k * .5 + (.5 if k > 2 else 0)), ep(mid[k % len(mid)] + (12 if k > 2 else 0), 1.4 * b), .15, -.4 + k * .16)
                [put(at(bar, 0), pad(m, 4 * b), .07, .2) for m in mid]
        for ln in lead:
            voice, vol, pan, notes = ln
            for bar, bt, m, d in notes:
                if bar < bars: put(at(bar + rep * bars, bt), voice(m + key, d * b * .95), vol, pan)
    out = np.stack([Lc, R], 1); out[:SR * 2] += out[L:L + SR * 2]; out = out[:L]; return np.tanh(out * .9)
def tune(s, bar0=0, base=60):
    """'0:0 E5 1 | ...' notes as bar:beat name length"""
    o = []
    for w in s.split("|"):
        p, n, d = w.split(); a, bt = p.split(":"); nm = n[:2] if n[1] == "b" else n[0]; o.append((int(a) + bar0, float(bt), N[nm] + 12 * (int(n[-1]) + 1), float(d)))
    return o
THEME = "0:0 G4 .5|0:.5 C5 1.5|0:2 E5 .5|0:2.5 G5 1.5|1:0 F5 .5|1:.5 E5 .5|1:1 D5 2.5|2:0 C5 .5|2:.5 A4 1.5|2:2 C5 .5|2:2.5 F5 1.5|3:0 E5 .75|3:.75 D5 .75|3:1.5 B4 2|4:0 G4 .5|4:.5 C5 1.5|4:2 E5 .5|4:2.5 A5 1.5|5:0 G5 .5|5:.5 F5 .5|5:1 E5 2.5|6:0 F5 1|6:1 A5 1|6:2 G5 1|6:3 D5 1|7:0 C5 3.5"
SONGS = {
 "m_title": lambda: song(112, ["C", "G", "F", "G", "Am".replace("Am", "Am"), "C", "F", "G", "C", "G", "F", "G", "Am", "C", "F", "C"], [(brass, .2, -.15, tune(THEME) + tune(THEME, 8)), (vibe, .07, .4, tune(THEME.replace("5", "6").replace("4", "5").replace(".6", ".5"), 8) if False else [])], "march", reps=2),
 "m_day": lambda: song(104, ["C9", "C9", "F9", "F9", "Dm7", "G7", "C9", "G7", "Am7", "D9", "Am7", "D9", "Dm7", "Em7", "F9", "G7"], [(vibe, .13, .25, tune("0:0 E5 .5|0:1.5 G5 .5|0:2.5 A5 1|1:1 G5 .5|1:2 E5 1|2:0 F5 .5|2:1.5 A5 .5|2:2.5 C6 1|3:1 A5 .5|3:2 F5 1|4:.5 D5 .5|4:1 F5 .5|4:2 A5 1|5:0 G5 1|5:1.5 F5 .5|5:2.5 D5 1|6:0 E5 2")), (brass, .1, -.25, tune("8:0 E5 .5|8:.5 G5 .5|8:1 A5 1.5|9:0 Gb5 .5|9:.5 A5 .5|9:1 D5 2|10:0 E5 .5|10:.5 G5 .5|10:1 C6 1.5|11:0 A5 1|11:1 Gb5 2|12:0 F5 1|12:2 A5 1|13:0 G5 1|13:2 B5 1|14:0 A5 1|14:1 C6 1|14:2 D6 1.5|15:1 B5 .5|15:2 G5 1.5"))], "funk", reps=2),
 "m_night": lambda: song(86, ["Dm9", "G7", "CM7", "A7", "Dm9", "G7", "CM7", "CM7", "Fm7", "Bb7", "EbM7", "Ab6", "Dm7", "G7", "CM7", "A7"], [(vibe, .14, .3, tune("0:.5 A4 .5|0:1 C5 .5|0:1.5 E5 1.5|1:.5 F5 .5|1:1 D5 .5|1:2 B4 1.5|2:.5 G4 .5|2:1 B4 .5|2:1.5 E5 2|4:.5 A5 .5|4:1.5 F5 .5|4:2 E5 1.5|5:.5 D5 .5|5:1.5 F5 .5|5:2 Ab5 1.5|6:0 G5 3|8:.5 Ab5 .5|8:1 G5 .5|8:1.5 Eb5 1.5|9:.5 D5 .5|9:2 F5 1.5|10:.5 G5 .5|10:1 Bb5 .5|10:1.5 D5 2|12:.5 F5 1|12:2 A5 1|13:0 B4 .5|13:1 D5 .5|13:2 F5 1.5|14:0 E5 3"))], "jazz", swing=1.0, reps=2),
 "m_action": lambda: song(148, ["Em", "Em", "C", "D", "Em", "Em", "C", "B7", "Am", "Am", "Em", "Em", "C", "D", "B7", "B7"], [(brass, .19, 0, tune("0:0 E4 .5|0:.5 G4 .5|0:1 B4 1|0:2 E5 2|1:0 D5 .5|1:.5 B4 .5|1:1 G4 2|2:0 C5 1|2:1 E5 1|2:2 G5 2|3:0 Gb5 1|3:1 D5 2|4:0 E4 .5|4:.5 G4 .5|4:1 B4 1|4:2 E5 2|5:0 G5 .5|5:.5 Gb5 .5|5:1 E5 2|6:0 C5 1|6:1 G5 1|6:2 E5 2|7:0 Eb5 1.5|7:2 B4 1.5|8:0 A4 .5|8:.5 C5 .5|8:1 E5 1|8:2 A5 2|10:0 G5 .5|10:.5 E5 .5|10:1 B4 2.5|12:0 C5 1|12:1 E5 1|12:2 G5 1.5|13:0 Gb5 1|13:1 A5 2|14:0 B5 3"))], "action", reps=2),
 "m_home": lambda: song(76, ["CM7", "Am7", "FM7", "G6", "CM7", "Em7", "FM7", "G7", "Am7", "Em7", "FM7", "CM7", "Dm7", "G7", "CM7", "G6"], [(vibe, .1, .3, tune("0:0 E5 2|1:0 C5 1|1:2 E5 1|2:0 A4 2|3:0 B4 1|3:2 D5 1|4:0 G5 2|5:0 E5 1|5:2 G5 1|6:0 F5 1.5|6:2 E5 1|7:0 D5 2.5|8:0 C5 1|8:2 E5 1|9:0 G5 2|10:0 F5 1|10:2 A5 1|11:0 G5 2.5|12:0 F5 1|12:2 D5 1|13:0 B4 2|14:0 C5 3"))], "calm", reps=1),
}
if __name__ == "__main__":
    a = sys.argv[1:]; os.makedirs(OUT, exist_ok=True)
    for n, f in SFX.items():
        if not a or "sfx" in a or n in a: save(n, f(), .8)
    for n, f in LOOPS.items():
        if not a or "sfx" in a or n in a: save("l_" + n, f(), .6)
    for n, f in SONGS.items():
        if not a or "music" in a or n in a: save(n, f(), .8, True)

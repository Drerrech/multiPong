"""Synthesizes every sound in sounds/ (original, standard library only).

Low, rough and in the background: thuds, crunches and hisses, no melodies on hits.
Run from the project folder:  python3 tools/make_sounds.py
"""
import array, math, pathlib, random, wave

OUT = pathlib.Path(__file__).resolve().parent.parent / "sounds"
RATE = 44100

C4, D4, E4, G4, A4 = 261.63, 293.66, 329.63, 392.0, 440.0
D5 = 587.33
LOWER = 2 / 3  # seven semitones down


def silence(seconds):
    return [0.0] * int(seconds * RATE)


def add(target, sound, at=0.0, gain=1.0):
    start = int(at * RATE)
    if len(target) < start + len(sound):
        target.extend([0.0] * (start + len(sound) - len(target)))
    for i, v in enumerate(sound):
        target[start + i] += v * gain
    return target


# partials: (frequency ratio, loudness, how much faster it fades)
WOOD = [(1, 1.0, 1), (3.93, 0.22, 4), (9.2, 0.05, 9)]
SOFT = [(1, 1.0, 1), (2, 0.18, 2), (3, 0.05, 3)]


def tone(freq, seconds, decay, partials=WOOD, attack=0.004, bend=0.0, bend_time=0.05):
    """A struck tone. bend: starts this many semitones off and glides to freq."""
    out = []
    phase = 0.0
    n = int(seconds * RATE)
    for i in range(n):
        t = i / RATE
        phase += 2 * math.pi * freq * 2 ** (bend * math.exp(-t / bend_time) / 12) / RATE
        v = sum(a * math.sin(phase * r) * math.exp(-t * f / decay) for r, a, f in partials)
        env = min(1.0, t / attack)
        env = env * env * (3 - 2 * env)
        out.append(v * env * min(1.0, (n - i) / (0.02 * RATE)))
    return out


def noise(seconds, decay, cutoff_start, cutoff_end, low_cut=0.0, attack=0.003):
    """Noise through a two-pole low-pass whose cutoff glides down."""
    out = []
    a = b = low = 0.0
    n = int(seconds * RATE)
    for i in range(n):
        t = i / RATE
        cutoff = cutoff_end + (cutoff_start - cutoff_end) * math.exp(-t / decay)
        k = 1 - math.exp(-2 * math.pi * cutoff / RATE)
        a += k * (random.uniform(-1, 1) - a)
        b += k * (a - b)
        low += (1 - math.exp(-2 * math.pi * low_cut / RATE)) * (b - low)
        out.append((b - low) * min(1.0, t / attack) * math.exp(-t / decay)
                   * min(1.0, (n - i) / (0.02 * RATE)))
    return out


def reverb(sound, wet, tail=0.5):
    dry = sound + silence(tail)
    out = [0.0] * len(dry)
    for ms in (29.7, 37.1, 41.1, 43.7):
        d = int(ms * RATE / 1000)
        gain = 10 ** (-3 * (d / RATE) / tail)
        buf = [0.0] * d
        damp = 0.0
        for i, v in enumerate(dry):
            y = buf[i % d]
            damp += 0.35 * (y - damp)
            buf[i % d] = v + damp * gain
            out[i] += y * 0.25
    n = len(dry)
    return [(v + wet * w) * min(1.0, (n - i) / (0.05 * RATE)) for i, (v, w) in enumerate(zip(dry, out))]


def save(name, sound, peak):
    m = max(abs(v) for v in sound)
    data = array.array("h", (int(v / m * peak * 32767) for v in sound))
    with wave.open(str(OUT / f"{name}.wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(data.tobytes())


def shaped(seconds, loudness, cutoff, low_cut):
    """Filtered noise where loudness and cutoff are functions of time."""
    out = []
    a = b = low1 = low2 = 0.0
    n = int(seconds * RATE)
    h = 1 - math.exp(-2 * math.pi * low_cut / RATE)
    for i in range(n):
        t = i / RATE
        k = 1 - math.exp(-2 * math.pi * cutoff(t) / RATE)
        a += k * (random.uniform(-1, 1) - a)
        b += k * (a - b)
        low1 += h * (b - low1)
        low2 += h * (b - low1 - low2)
        out.append((b - low1 - low2) * loudness(t) * min(1.0, (n - i) / (0.02 * RATE)))
    return out


def crunch(seconds, grains, bright, dull):
    """Many tiny cracks, dense at first and then crumbling away."""
    out = silence(seconds)
    for i in range(grains):
        at = seconds * 0.8 * (i / grains) ** 1.8 + random.uniform(0, 0.008)
        size = random.uniform(0.006, 0.022)
        cutoff = random.uniform(dull, bright)
        add(out, noise(size * 4, size, cutoff, cutoff * 0.5, 120, attack=0.001), at,
            random.uniform(0.5, 1.0) * (1 - 0.75 * i / grains) * math.sqrt(2000 / cutoff))
    return out


def hum(freq, seconds, decay):
    """Mains hum: two slightly detuned buzzes that beat against each other, plus faint static."""
    out = []
    n = int(seconds * RATE)
    p1 = p2 = static = 0.0
    for i in range(n):
        t = i / RATE
        f = freq * (1 + 0.5 * math.exp(-t / 0.06))  # charged by the hit, then settles
        p1 += 2 * math.pi * f / RATE
        p2 += 2 * math.pi * f * 1.012 / RATE
        bright = 0.45 + 0.35 * math.exp(-t / 0.15)  # upper harmonics fade first
        v = sum(bright ** (h - 1) * (math.sin(h * p1) + 0.8 * math.sin(h * p2)) for h in range(1, 11))
        static += 0.35 * (random.uniform(-1, 1) - static)
        v += static * 0.9 * max(0.0, math.sin(p1)) ** 6  # crackles in time with the hum
        env = min(1.0, t / 0.02) * math.exp(-t / decay) * (0.85 + 0.15 * math.sin(2 * math.pi * 11 * t))
        out.append(v * env * min(1.0, (n - i) / (0.05 * RATE)))
    return out


def thud(freq, seconds, decay, bend=10):
    return tone(freq, seconds, decay, [(1, 1, 1), (2, 0.25, 2)], attack=0.003, bend=bend, bend_time=0.025)


def rough(sound, amount):
    m = max(abs(v) for v in sound)
    return [math.tanh(v / m * amount) for v in sound]


def melody(notes, step, decay, partials):
    out = []
    for i, freq in enumerate(notes):
        add(out, tone(freq, decay * 4, decay, partials), i * step)
    return out


# --- played constantly, so low and short ---
save("wall", reverb(tone(G4 / 2, 0.2, 0.035), 0.2, 0.15), 0.3)

random.seed(1)
s = thud(140, 0.22, 0.045, bend=6)
add(s, noise(0.06, 0.012, 1500, 400, 100), 0, 0.8)
save("paddle", reverb(s, 0.12, 0.15), 0.45)

random.seed(2)
s = crunch(0.26, 20, 2600, 700)
add(s, thud(105, 0.2, 0.04), 0, 0.35)
save("block", reverb(rough(s, 1.8), 0.12, 0.2), 0.42)

random.seed(3)  # an electric hum that swells up on the hit and fades as the ball flies off
save("white", reverb(hum(100, 1.5, 0.45), 0.15, 0.3), 0.42)

# --- tnt ---
random.seed(7)
for _ in range(7938):  # keeps the exact noise of the version that was picked
    random.random()
s = noise(0.7, 0.3, 7000, 3500, 1800, attack=0.04)
for _ in range(14):  # crackle
    add(s, noise(0.03, 0.006, 6000, 2000, 800), random.uniform(0.02, 0.6), random.uniform(0.4, 1.2))
save("fuse", s, 0.28)

s = noise(1.1, 0.28, 2600, 120, attack=0.004)
add(s, tone(42, 1.1, 0.3, [(1, 1, 1), (2, 0.3, 2)], bend=16, bend_time=0.06), 0, 0.55)
save("explosion", reverb([math.tanh(v * 2.2) for v in s], 0.35, 0.7), 0.68)

# --- falling objects ---
save("heart_bounce", reverb(tone(A4, 0.4, 0.12, SOFT, bend=-7, bend_time=0.05), 0.25, 0.3), 0.5)
s = tone(G4 * LOWER, 0.6, 0.2, SOFT, attack=0.02, bend=-12, bend_time=0.09)
add(s, tone(D5 * LOWER, 0.6, 0.2, SOFT, attack=0.02, bend=-12, bend_time=0.09), 0.09, 0.8)
save("wide", reverb(s, 0.35), 0.55)

random.seed(4)  # one warm swell, like a breath in
s = tone(110, 0.9, 0.3, SOFT, attack=0.09, bend=-5, bend_time=0.1)
add(s, tone(165, 0.9, 0.28, SOFT, attack=0.12, bend=-5, bend_time=0.1), 0, 0.7)
add(s, tone(220, 0.9, 0.22, SOFT, attack=0.15, bend=-5, bend_time=0.1), 0, 0.35)
add(s, shaped(0.7, lambda t: math.sin(math.pi * min(1, t / 0.7)) ** 2, lambda t: 500 + 1600 * t, 250), 0, 0.8)
save("heart_catch", reverb(s, 0.3, 0.5), 0.55)

random.seed(5)  # a blow to the body: a falling grunt with a few heavy chunks, block is all fine crumbs
s = tone(82, 0.45, 0.12, [(1, 1, 1), (2, 0.6, 1.2), (3, 0.45, 1.5), (4.1, 0.25, 2)], attack=0.004, bend=11, bend_time=0.07)
add(s, noise(0.12, 0.03, 1400, 300, 80), 0, 1.6)
for at in (0.07, 0.15, 0.24):
    add(s, noise(0.12, 0.022, 900, 250, 80), at, 1.1 - at * 2)
save("brick_hit", reverb(rough(s, 2.6), 0.12, 0.25), 0.5)

# --- match ---
random.seed(6)  # blocks slide in for 0.8 seconds, then land
s = shaped(0.85, lambda t: math.sin(math.pi * min(1, t / 0.85)) ** 2, lambda t: 250 + 900 * math.sin(math.pi * min(1, t / 0.85)), 90)
add(s, thud(70, 0.4, 0.1, bend=7), 0.68, 0.35)
save("wave", reverb(s, 0.2, 0.4), 0.22)

random.seed(8)  # a heavy crunch and a groan that sinks
s = crunch(0.6, 44, 2200, 450)
add(s, thud(70, 0.4, 0.1, bend=14), 0, 0.3)
add(s, tone(58, 0.95, 0.32, [(1, 1, 1), (2, 0.5, 1.2), (3, 0.35, 1.5), (4.03, 0.2, 2)], attack=0.03, bend=12, bend_time=0.25), 0.05, 0.16)
save("life_lost", reverb(rough(s, 2.0), 0.25, 0.5), 0.33)

save("game_over", reverb(melody([f * LOWER for f in (G4, E4, D4, C4, G4 / 2)], 0.22, 0.45, SOFT), 0.45, 0.9), 0.65)

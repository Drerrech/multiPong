"""Draws every texture in textures/ (original pixel art, standard library only).

Textures are greyscale: the game tints them, see the palettes in config.gd.
Run from the project folder:  python3 tools/make_textures.py
"""
import pathlib, struct, zlib

OUT = pathlib.Path(__file__).resolve().parent.parent / "textures"


def save(name, px):
    h, w = len(px), len(px[0])
    raw = b"".join(b"\0" + b"".join(bytes(p) for p in row) for row in px)
    def chunk(t, d):
        return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
    (OUT / name).write_bytes(
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0))
        + chunk(b"IDAT", zlib.compress(raw))
        + chunk(b"IEND", b""))


def grey(v, a=255):
    return (v, v, v, a)


CLEAR = (0, 0, 0, 0)
TONES = {".": CLEAR, "#": grey(255), "+": grey(215), "-": grey(165), "x": grey(105)}


def art(rows):
    return [[TONES[c] for c in row] for row in rows]


def stamp(px, rows, x, y):
    for j, row in enumerate(rows):
        for i, c in enumerate(row):
            if c != ".":
                px[y + j][x + i] = TONES[c]


# --- blocks, 28x14 ---
def block():
    w, h = 28, 14
    px = [[grey(215)] * w for _ in range(h)]
    for y in range(h):
        for x in range(w):
            dx, dy = min(x, w - 1 - x), min(y, h - 1 - y)
            if dx + dy < 2:
                px[y][x] = CLEAR
            elif dx < 2 or dy < 2 or dx + dy < 5:
                px[y][x] = grey(175 if y < h // 2 else 155)
            elif y == 2:
                px[y][x] = grey(240)
    return px


FONT = {
    "A": ".###. #...# ##### #...# #...#", "B": "####. #...# ####. #...# ####.",
    "C": ".#### #.... #.... #.... .####", "D": "####. #...# #...# #...# ####.",
    "E": "##### #.... ####. #.... #####", "F": "##### #.... ####. #.... #....",
    "G": ".#### #.... #..## #...# .####", "H": "#...# #...# ##### #...# #...#",
    "I": "##### ..#.. ..#.. ..#.. #####", "J": "..### ...#. ...#. #..#. .##..",
    "K": "#...# #..#. ###.. #..#. #...#", "L": "#.... #.... #.... #.... #####",
    "M": "#...# ##.## #.#.# #...# #...#", "N": "#...# ##..# #.#.# #..## #...#",
    "O": ".###. #...# #...# #...# .###.", "P": "####. #...# ####. #.... #....",
    "Q": ".###. #...# #.#.# #..#. .##.#", "R": "####. #...# ####. #..#. #...#",
    "S": ".#### #.... .###. ....# ####.", "T": "##### ..#.. ..#.. ..#.. ..#..",
    "U": "#...# #...# #...# #...# .###.", "V": "#...# #...# #...# .#.#. ..#..",
    "W": "#...# #...# #.#.# ##.## #...#", "X": "#...# .#.#. ..#.. .#.#. #...#",
    "Y": "#...# .#.#. ..#.. ..#.. ..#..", "Z": "##### ...#. ..#.. .#... #####",
    "0": ".###. #..## #.#.# ##..# .###.", "1": "..#.. .##.. ..#.. ..#.. .###.",
    "2": "####. ....# .###. #.... #####", "3": "####. ....# .###. ....# ####.",
    "4": "#...# #...# ##### ....# ....#", "5": "##### #.... ####. ....# ####.",
    "6": ".###. #.... ####. #...# .###.", "7": "##### ....# ...#. ..#.. ..#..",
    "8": ".###. #...# .###. #...# .###.", "9": ".###. #...# .#### ....# .###.",
    ".": "..... ..... ..... ..... ..#..", ":": "..... ..#.. ..... ..#.. .....",
    "-": "..... ..... .###. ..... .....", "/": "....# ...#. ..#.. .#... #....",
    "!": "..#.. ..#.. ..#.. ..... ..#..", "?": ".###. #...# ..##. ..... ..#..",
}


def dark(rows):
    return [r.replace("#", "x") for r in rows]


HEART = [".##.##.", "#######", "#######", ".#####.", "..###..", "...#..."]
WIDE = ["..#.......#..", ".##.......##.", "#############", ".##.......##.", "..#.......#.."]
RING = ["..xxxx..", ".x++++x.", "x+++++-x", "x+++++-x", "x+++++-x", "x++++--x", ".x+---x.", "..xxxx.."]
CRACKS = ["...x.......x........", "...xx.....x....xx...", ".....x...xx...x..x..",
          "..xx..x.x....x......", ".x..x..x...xxx..x...", ".......xx.x....x.xx.",
          "...xx.x..x......x...", "..x..x....x....x...."]

save("block_plain.png", block())
b = block(); stamp(b, RING, 10, 3); save("block_ball.png", b)
b = block(); stamp(b, dark(HEART), 11, 4); save("block_life.png", b)
b = block(); stamp(b, dark(WIDE), 8, 5); save("block_wide.png", b)
b = block(); stamp(b, CRACKS, 4, 3); save("block_brick.png", b)
b = block()
for x in (4, 23):
    for y in range(2, 12):
        b[y][x] = TONES["-"]
for i, c in enumerate("TNT"):
    stamp(b, dark(FONT[c].split()), 5 + i * 6 + (1 if i else 0), 5)
save("block_tnt.png", b)

# --- ball, 10x10 ---
save("ball.png", [[grey(255) if (x - 4.5) ** 2 + (y - 4.5) ** 2 < 25.5 else CLEAR
                   for x in range(10)] for y in range(10)])

# --- paddle, stretched as a nine-patch, 12x5 ---
save("paddle.png", art([".++++++++++.", "############", "############", "############", ".----------."]))

# --- falling objects ---
save("falling_brick.png", art(["..######...", ".####x###+.", "####x####+-", "###xx###++-",
                               "####x##x++-", "#####xx+++-", ".+++++x+--.", "..------..."]))
save("heart.png", art([".##...##.", "####.####", "##+######", "#########", ".#######.",
                       "..#####..", "...###...", "....#...."]))
save("falling_wide.png", art(["..............."] + ["." + r + "." for r in WIDE] + ["..............."]))

# --- font, 16x4 cells of 6x7, characters 32-95 ---
sheet = [[CLEAR] * (16 * 6) for _ in range(4 * 7)]
for ch, g in FONT.items():
    n = ord(ch) - 32
    stamp(sheet, g.split(), n % 16 * 6, n // 16 * 7 + 1)
save("font.png", sheet)

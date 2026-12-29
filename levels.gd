class_name Levels
# One string per row, 11 columns.
#   . empty   # plain   O ball   T tnt   B falling brick   L extra life   W wide paddle

const TYPES = {
	"#": "block_plain",
	"O": "block_ball",
	"T": "block_tnt",
	"B": "block_brick",
	"L": "block_life",
	"W": "block_wide",
}

const WAVES = [
	[
		"##B##O##B##",
		"###########",
		"##T#L#W#T##",
		"#O#######O#",
	],
	[
		"#.#.#B#.#.#",
		".#O#.#.#O#.",
		"#T##BLB##T#",
		".###.W.###.",
		"#.O.#.#.O.#",
	],
	[
		"BBB##O##BBB",
		"#T##...##T#",
		"##O#.L.#O##",
		"#W##...##W#",
		"###T#O#T###",
	],
	[
		".....O.....",
		"....#T#....",
		"..#B#L#B#..",
		"##O#TWT#O##",
		"..#B###B#..",
		"....#O#....",
	],
]

# waves loop once they run out
static func get_wave(wave: int) -> Array:
	return WAVES[(wave - 1) % WAVES.size()]

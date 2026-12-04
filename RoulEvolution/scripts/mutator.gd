class_name Mutator
extends RefCounted

# Every mutation: its wheel label and how often it comes up (bigger = more common).
const MUTATIONS := {
	# Cell stage.
	"cell_hairs": {"label": "Hairs", "weight": 2},
	"cell_spots": {"label": "Spots", "weight": 2},
	# First branch: these decide land or water.
	"land_legs": {"label": "Legs", "weight": 1},
	"land_bug": {"label": "6 Legs", "weight": 1},
	"land_tentacles": {"label": "Tentacles", "weight": 1},
	"land_upright": {"label": "Upright", "weight": 1},
	"land_slither": {"label": "Slither", "weight": 1},
	"water_fins": {"label": "Fins", "weight": 1},
	"water_streamline": {"label": "Sleek", "weight": 1},
	"water_jelly": {"label": "Jellyfish", "weight": 1},
	"water_squid": {"label": "Squid", "weight": 1},
	"water_shell": {"label": "Shell", "weight": 1},
	# Body changes.
	"legs": {"label": "More Legs", "weight": 2},
	"long_legs": {"label": "Long Legs", "weight": 1},
	"stand_upright": {"label": "Upright", "weight": 2},
	"wings_feather": {"label": "Feathers", "weight": 1},
	"wings_bat": {"label": "Bat Wings", "weight": 1},
	"wings_insect": {"label": "Bug Wings", "weight": 1},
	"bigger_wings": {"label": "Big Wings", "weight": 2},
	"streamline": {"label": "Streamline", "weight": 2},
	"more_fins": {"label": "More Fins", "weight": 2},
	"fan_tail": {"label": "Fan Tail", "weight": 2},
	"long_tail": {"label": "Long Tail", "weight": 1},
	"long_neck": {"label": "Long Neck", "weight": 2},
	"more_arms": {"label": "Tentacles", "weight": 2},
	"tentacles": {"label": "Tentacles", "weight": 1},
	"huge": {"label": "Huge", "weight": 1},
	"tiny": {"label": "Tiny", "weight": 1},
	# Features.
	"trunk": {"label": "Trunk", "weight": 2},
	"big_ears": {"label": "Big Ears", "weight": 2},
	"beak": {"label": "Beak", "weight": 2},
	"horns": {"label": "Horns", "weight": 2},
	"antennae": {"label": "Antennae", "weight": 1},
	"whiskers": {"label": "Whiskers", "weight": 1},
	"lure": {"label": "Lure", "weight": 2},
	"glow": {"label": "Glow", "weight": 2},
	"big_eyes": {"label": "Big Eyes", "weight": 1},
	"spikes": {"label": "Spikes", "weight": 2},
	"shell": {"label": "Shell", "weight": 1},
	"fluffy": {"label": "Fur", "weight": 1},
	"more_eyes": {"label": "More Eyes", "weight": 1},
	"eye_stalks": {"label": "Eye Stalks", "weight": 1},
	"two_heads": {"label": "Two Heads", "weight": 1},
	"new_colors": {"label": "New Colors", "weight": 1},
	"fast": {"label": "Speedy", "weight": 1},
	"claws": {"label": "Claws", "weight": 2},
	"antlers": {"label": "Antlers", "weight": 2},
	"back_sail": {"label": "Back Sail", "weight": 2},
	"frill": {"label": "Neck Frill", "weight": 2},
	"inflate": {"label": "Inflate", "weight": 2},
	"hopping": {"label": "Hopping", "weight": 2},
	"babies": {"label": "Babies", "weight": 1},
	"crest": {"label": "Crest", "weight": 2},
	"stripes": {"label": "Stripes", "weight": 2},
	"hump": {"label": "Hump", "weight": 2},
	"tusks": {"label": "Tusks", "weight": 2},
	"mane": {"label": "Mane", "weight": 2},
	"stinger": {"label": "Stinger", "weight": 2},
	"propeller": {"label": "Propeller Tail", "weight": 2},
	"gills": {"label": "Plumes", "weight": 2},
	"fangs": {"label": "Fangs", "weight": 2},
	"tongue": {"label": "Long Tongue", "weight": 2},
	"bubbles": {"label": "Bubbles", "weight": 2},
	"fire_breath": {"label": "Fire Breath", "weight": 2},
	"rainbow": {"label": "Rainbow", "weight": 2},
	"camouflage": {"label": "Camouflage", "weight": 2},
	"backflips": {"label": "Backflips", "weight": 2},
	"sleepy": {"label": "Sleepy", "weight": 2},
	"snail_shell": {"label": "Snail Shell", "weight": 2},
	"extra_arms": {"label": "Extra Arms", "weight": 2},
	"centipede": {"label": "Centipede", "weight": 2},
	"long_body": {"label": "Long Body", "weight": 2},
	"wheels": {"label": "Wheel Legs", "weight": 2},
	"tail_curl": {"label": "Curly Tail", "weight": 2},
	"plates": {"label": "Back Plates", "weight": 2},
	"pouch": {"label": "Pouch", "weight": 2},
	"big_mouth": {"label": "Big Mouth", "weight": 2},
	"hammerhead": {"label": "Hammerhead", "weight": 2},
	"nose_horn": {"label": "Nose Horn", "weight": 2},
	"polka_dots": {"label": "Polka Dots", "weight": 2},
	"zigzags": {"label": "Zigzags", "weight": 2},
	"scales": {"label": "Scales", "weight": 2},
	"moss": {"label": "Moss", "weight": 2},
	"sparkle": {"label": "Sparkle", "weight": 2},
	"dancing": {"label": "Dancing", "weight": 2},
	"spin": {"label": "Spin", "weight": 2},
	"sneeze": {"label": "Sneezing", "weight": 2},
	"dig": {"label": "Digging", "weight": 2},
	"jet": {"label": "Jet", "weight": 2},
	"glide": {"label": "Gliding", "weight": 2},
	"googly": {"label": "Googly Eyes", "weight": 2},
	"tiny_legs": {"label": "Tiny Legs", "weight": 2},
	"metamorphosis": {"label": "Metamorphosis", "weight": 1},
}

# Options shown on the last couple of wheels come up less often.
const SEEN_PENALTY := 0.3

# The branching paths. Key = the path so far, value = the choices on the next branch spin.
const BRANCHES := {
	"": ["land", "water"],
	"land": ["ground", "sky"],
	"water": ["deep", "reef"],
	"land/ground": ["giant", "hunter"],
	"land/sky": ["soarer", "buzzer"],
	"water/deep": ["abyss", "leviathan"],
	"water/reef": ["armored", "dancer"],
}

# Air, land and sea should each end up about a third of lineages. Land splits
# into ground and sky later, so it gets two thirds at the first branch.
const BRANCH_ODDS := {"land": 2.0 / 3.0, "water": 1.0 / 3.0}
# How many slices each choice gets, so the wheel looks like the real odds.
const BRANCH_SLICES := {"land": 4, "water": 2}

# What each choice offers. On a branch spin, picking a slice from one of these
# sets the path. Afterward, regular spins draw from the same list.
const PATH_POOLS := {
	"land": ["land_legs", "land_bug", "land_tentacles", "land_upright", "land_slither"],
	"water": ["water_fins", "water_streamline", "water_jelly", "water_squid", "water_shell"],
	"ground": ["horns", "long_legs", "spikes", "big_ears", "shell", "tentacles", "antlers", "hopping", "claws",
		"hump", "tusks", "mane", "stripes", "fire_breath", "snail_shell", "centipede", "long_body", "wheels", "nose_horn", "moss", "dig", "glide", "tiny_legs", "scales"],
	"sky": ["wings_feather", "wings_bat", "wings_insect"],
	"deep": ["glow", "lure", "big_eyes", "more_arms", "inflate", "gills", "bubbles", "fangs", "camouflage", "big_mouth", "hammerhead", "jet"],
	"reef": ["shell", "spikes", "claws", "inflate", "crest", "frill", "stripes", "gills", "rainbow", "bubbles", "polka_dots", "zigzags", "sparkle", "jet", "snail_shell"],
	"giant": ["long_neck", "trunk", "huge", "big_ears", "antlers", "back_sail", "hump", "tusks", "mane", "stripes", "plates", "pouch", "nose_horn", "moss", "wheels", "tiny_legs"],
	"hunter": ["stand_upright", "long_legs", "horns", "long_tail", "claws", "hopping", "crest",
		"fangs", "stinger", "stripes", "tongue", "mane", "extra_arms", "tail_curl", "big_mouth", "scales", "dig", "glide"],
	"soarer": ["bigger_wings", "beak", "crest", "long_neck", "long_tail", "rainbow", "propeller", "sparkle", "polka_dots", "tail_curl"],
	"buzzer": ["antennae", "legs", "tiny", "eye_stalks", "claws", "stinger", "stripes", "propeller", "extra_arms", "zigzags", "polka_dots", "sparkle"],
	"abyss": ["lure", "eye_stalks", "more_arms", "glow", "big_eyes", "fangs", "camouflage", "tongue", "big_mouth", "hammerhead", "sparkle", "jet"],
	"leviathan": ["huge", "long_neck", "long_tail", "horns", "back_sail", "tusks", "fangs", "bubbles", "stripes", "long_body", "plates", "scales", "big_mouth", "hammerhead"],
	"armored": ["shell", "spikes", "horns", "tiny", "claws", "inflate", "stinger", "fangs", "snail_shell", "plates", "nose_horn", "scales", "moss"],
	"dancer": ["glow", "frill", "back_sail", "crest", "babies", "rainbow", "stripes", "gills", "polka_dots", "zigzags", "sparkle", "dancing", "spin", "jet"],
}

# Extra options for regular spins, on top of the path's own list.
const CELL_POOL := ["glow", "long_tail", "huge", "tiny", "spikes", "more_eyes", "fast", "inflate", "babies",
	"rainbow", "camouflage", "stripes", "backflips", "sleepy", "bubbles", "propeller", "polka_dots", "sparkle", "spin", "dancing", "googly", "zigzags"]
const HABITAT_POOLS := {
	"land": ["legs", "long_legs", "stand_upright", "trunk", "big_ears", "beak", "antennae", "fluffy",
		"tentacles", "long_neck", "horns", "whiskers", "shell", "long_tail", "spikes",
		"claws", "antlers", "back_sail", "frill", "hopping", "crest",
		"stripes", "hump", "tusks", "mane", "stinger", "tongue", "fangs", "fire_breath", "snail_shell", "extra_arms", "centipede", "long_body", "wheels", "tail_curl", "plates", "pouch",
		"big_mouth", "nose_horn", "hammerhead", "polka_dots", "zigzags", "scales", "moss", "sparkle", "dig", "glide", "tiny_legs"],
	"water": ["streamline", "lure", "more_arms", "glow", "long_neck", "horns",
		"whiskers", "shell", "long_tail", "spikes", "big_eyes",
		"claws", "back_sail", "frill", "inflate", "crest",
		"stripes", "gills", "bubbles", "fangs", "stinger", "propeller", "camouflage", "rainbow", "snail_shell", "extra_arms", "long_body", "tail_curl", "plates", "big_mouth", "hammerhead",
		"nose_horn", "polka_dots", "zigzags", "scales", "moss", "sparkle", "jet"],
}
const EXTRA_POOLS := {"sky": ["bigger_wings", "beak", "long_tail", "fluffy", "horns", "crest", "antlers",
	"stinger", "propeller", "stripes", "fire_breath", "tongue", "tail_curl", "polka_dots", "zigzags", "sparkle", "extra_arms", "big_mouth"]}
const SHARED_POOL := ["more_eyes", "eye_stalks", "two_heads", "whiskers", "huge", "tiny", "fluffy", "fast", "babies",
	"backflips", "sleepy", "rainbow", "camouflage", "tongue", "dancing", "spin", "sneeze", "googly", "metamorphosis"]

# What a creature becomes when it takes each path.
const PATH_TEXT := {
	"ground": "Became a ground-dweller", "sky": "Took to the skies",
	"deep": "Sank into the deep sea", "reef": "Settled on a bright reef",
	"giant": "Became a gentle giant", "hunter": "Became a swift hunter",
	"soarer": "Became a high soarer", "buzzer": "Became a buzzing flier",
	"abyss": "Adapted to the dark abyss", "leviathan": "Grew into a leviathan",
	"armored": "Became heavily armored", "dancer": "Became a reef dancer",
}

# Mutations that need a head, so they never apply to jellyfish.
const NEEDS_HEAD := ["long_neck", "horns", "trunk", "big_ears", "beak", "eye_stalks", "two_heads", "antennae",
	"whiskers", "antlers", "frill", "crest", "tusks", "mane", "fangs", "tongue", "fire_breath", "gills",
	"hammerhead", "nose_horn", "big_mouth", "sneeze"]

# Fur only makes sense on land and in the cell stage; water creatures stay smooth.
const LAND_ONLY := ["fluffy", "legs", "long_legs", "stand_upright", "tentacles", "trunk", "big_ears", "beak", "antennae",
	"hopping", "antlers", "mane", "fire_breath", "centipede", "wheels", "dig", "glide", "tiny_legs"]

# Only makes sense underwater (or as a cell, before the first branch).
const WATER_ONLY := ["gills", "bubbles", "jet"]

const WING_NAMES := {"feather": "feathered", "bat": "leathery", "insect": "buzzing insect"}


# Picks up to 8 different options for the wheel. Each spin draws a fresh set.
# On a branch spin, slices look like "sky|wings_bat": the path, then the mutation.
static func wheel_slices(genome: Genome, rng: RandomNumberGenerator, branch_now: bool) -> Array[String]:
	var slices: Array[String] = []
	if branch_now and BRANCHES.has(genome.path):
		var choices: Array = BRANCHES[genome.path]
		for choice in choices:
			var count: int = BRANCH_SLICES.get(choice, int(8.0 / choices.size()))
			var picks := _draw_from(_valid_in(PATH_POOLS[choice], genome, rng), count, genome, rng)
			if picks.is_empty():
				picks = _draw_from(_valid_in(["babies", "huge", "fast"], genome, rng), 1, genome, rng)
			for mutation in picks:
				slices.append(choice + "|" + mutation)
		slices.shuffle()
	else:
		slices = _draw_from(_valid_in(_regular_pool(genome), genome, rng), 8, genome, rng)
	_remember_shown(genome, slices)
	return slices


# Keeps the options from the last two wheels, so the next wheel favors new ones.
static func _remember_shown(genome: Genome, slices: Array[String]) -> void:
	var shown: Array = genome.recent.duplicate()
	for slice in slices:
		shown.append(slice.get_slice("|", 1) if "|" in slice else slice)
	genome.recent = shown.slice(maxi(shown.size() - 16, 0))


# Picks the winning slice. On a branch spin each path gets its fair share of
# the odds, even if it has fewer slices (the sky only has three wing types).
static func pick_winner(slices: Array[String], rng: RandomNumberGenerator) -> int:
	if slices.is_empty() or not ("|" in slices[0]):
		return rng.randi_range(0, slices.size() - 1)
	var counts := {}
	for slice in slices:
		var path := slice.get_slice("|", 0)
		counts[path] = int(counts.get(path, 0)) + 1
	var weights: Array[float] = []
	var total := 0.0
	for slice in slices:
		var path := slice.get_slice("|", 0)
		var share: float = BRANCH_ODDS.get(path, 1.0 / counts.size())
		var weight: float = share / float(counts[path])
		weights.append(weight)
		total += weight
	var roll := rng.randf() * total
	for i in slices.size():
		roll -= weights[i]
		if roll <= 0.0:
			return i
	return slices.size() - 1


# The text shown on a slice. Branch slices get two parts, like "Sky: Bat Wings".
static func get_label(slice: String) -> String:
	if "|" in slice:
		var choice := slice.get_slice("|", 0)
		return choice.capitalize() + ": " + MUTATIONS[slice.get_slice("|", 1)]["label"]
	return MUTATIONS[slice]["label"]


# Applies a wheel slice to the genome and returns a short description.
static func apply(slice: String, genome: Genome, rng: RandomNumberGenerator) -> String:
	var mutation := slice
	if "|" in slice:
		var choice := slice.get_slice("|", 0)
		mutation = slice.get_slice("|", 1)
		genome.path = choice if genome.path == "" else genome.path + "/" + choice
	var text := _apply(mutation, genome, rng)
	genome.history = genome.history + [mutation]
	_limit(genome)
	return text  # Just what it gained.


# Small natural changes that come with millions of years passing.
static func drift(g: Genome, rng: RandomNumberGenerator) -> void:
	_scale(g, rng.randf_range(0.95, 1.12))
	g.torso_length *= rng.randf_range(0.93, 1.07)
	g.torso_height *= rng.randf_range(0.93, 1.07)
	g.move_speed = clampf(g.move_speed + rng.randf_range(-6.0, 6.0), 8.0, 260.0)
	_limit(g)  # Colors never drift; only Metamorphosis changes them.


# The options for a regular (non-branch) spin, based on the path so far.
static func _regular_pool(genome: Genome) -> Array:
	if genome.path == "":
		return CELL_POOL
	var parts := genome.path.split("/")
	var latest := parts[parts.size() - 1]
	if parts.size() == 1:
		return HABITAT_POOLS[latest] + SHARED_POOL
	return PATH_POOLS[latest] + EXTRA_POOLS.get(latest, []) + SHARED_POOL


# The mutations from a list that can actually apply to this creature.
static func _valid_in(pool: Array, genome: Genome, rng: RandomNumberGenerator) -> Array[String]:
	var valid: Array[String] = []
	for mutation in pool:
		if mutation in valid or mutation in genome.history:
			continue  # Each option can only be landed on once per lineage.
		if mutation in LAND_ONLY and genome.habitat == "water":
			continue
		if mutation in WATER_ONLY and genome.habitat == "land":
			continue
		var test := genome.duplicate() as Genome
		if _apply(mutation, test, rng) != "":
			valid.append(mutation)
	return valid


# How likely a mutation is to show up: common ones more, and anything already
# shown on the last couple of wheels much less.
static func _weight(mutation: String, genome: Genome) -> float:
	var weight := float(MUTATIONS[mutation]["weight"])
	if mutation in genome.recent:
		weight *= SEEN_PENALTY
	return weight


# Draws up to "count" different mutations, favoring the common and fresh ones.
static func _draw_from(choices: Array[String], count: int, genome: Genome, rng: RandomNumberGenerator) -> Array[String]:
	var picked: Array[String] = []
	while picked.size() < count and not choices.is_empty():
		var total := 0.0
		for mutation in choices:
			total += _weight(mutation, genome)
		var roll := rng.randf() * total
		for mutation in choices:
			roll -= _weight(mutation, genome)
			if roll <= 0.0 or mutation == choices[choices.size() - 1]:
				picked.append(mutation)
				choices.erase(mutation)
				break
	return picked


# Grows everything by the same amount (or shrinks it, below 1).
static func _scale(g: Genome, amount: float) -> void:
	g.torso_length *= amount
	g.torso_height *= amount
	g.head_size *= amount
	g.neck_length *= amount
	g.tail_length *= amount
	g.tail_thickness *= amount
	g.leg_length *= amount
	g.leg_thickness *= amount
	g.arm_length *= amount
	g.eye_size *= amount
	g.fuzz_length *= amount


# The biggest eyes that still fit the head (or the body, with no head).
static func _eye_limit(g: Genome) -> float:
	return g.head_size * 0.45 if g.head_size > 0.0 else g.torso_height * 0.35


# Keeps the creature a sensible size and its eyes fitting its head.
static func _limit(g: Genome) -> void:
	var size := g.get_size()
	if size > 165.0:
		_scale(g, 165.0 / size)
	elif size < 18.0:
		_scale(g, 18.0 / size)
	g.eye_size = minf(g.eye_size, _eye_limit(g))


# Gives the creature a separate head if it doesn't have one yet.
static func _ensure_head(g: Genome) -> void:
	if g.head_size == 0.0:
		g.head_size = g.get_size() * 0.5
		g.neck_length = g.get_size() * 0.2


# Turns the creature into a four-legged land animal. The cell's hairs fall off.
static func _make_walker(g: Genome, size: float, rng: RandomNumberGenerator) -> void:
	g.habitat = "land"
	g.fuzz_count = 0
	g.torso_length = size * rng.randf_range(0.95, 2.1)
	g.torso_height = size * rng.randf_range(0.5, 1.15)
	g.tilt = 0.0
	g.wobble_amount = 0.02
	_ensure_head(g)
	g.head_size = maxf(g.head_size, size * rng.randf_range(0.3, 0.75))
	g.neck_length = maxf(g.neck_length, size * 0.25)
	g.neck_angle = -0.4
	g.leg_pairs = 2
	g.leg_length = size * rng.randf_range(0.35, 1.5)
	g.leg_thickness = size * rng.randf_range(0.1, 0.3)
	if g.tail_length == 0.0:
		g.tail_length = size * rng.randf_range(0.5, 1.2)
		g.tail_thickness = size * 0.22


# Sets up a water creature. The cell's hairs fall off.
static func _make_swimmer(g: Genome) -> void:
	g.habitat = "water"
	g.fuzz_count = 0
	g.wobble_amount = 0.02


# Gives the creature wings of one type, if it has none yet.
static func _grow_wings(g: Genome, kind: String, rng: RandomNumberGenerator) -> String:
	if g.wing_size > 0.0:
		return ""
	g.wing_size = rng.randf_range(0.5, 1.6)
	g.wing_type = kind
	if kind == "feather" and g.tail_length > 0.0 and rng.randf() < 0.5:
		g.tail_tip = "fan"
	return "Grew %s wings" % WING_NAMES[kind]


# Returns "" when the mutation can't be applied to this creature.
static func _apply(mutation: String, g: Genome, rng: RandomNumberGenerator) -> String:
	if mutation in NEEDS_HEAD and g.body_shape == "bell":
		return ""
	var size := g.get_size()
	match mutation:
		# --- Cell stage ---
		"cell_hairs":
			if g.fuzz_count < 30:
				g.fuzz_count = mini(g.fuzz_count + 12, 30)
				return "Grew wiggly hairs"
		"cell_spots":
			if g.spot_count < 8:
				g.spot_count = mini(g.spot_count + 3, 8)
				return "Grew spots"

		# --- First branch: land ---
		"land_legs":
			_make_walker(g, size, rng)
			return "Grew legs and crawled onto land"
		"land_bug":
			_make_walker(g, size, rng)
			g.leg_pairs = 3
			g.leg_thickness = size * 0.1
			g.leg_length = size * 0.7
			g.antennae = true
			g.tail_length = 0.0
			return "Grew six legs and scuttled onto land"
		"land_tentacles":
			_make_walker(g, size, rng)
			g.tentacles = true
			return "Crawled onto land on wiggly tentacles"
		"land_upright":
			_make_walker(g, size, rng)
			_apply("stand_upright", g, rng)
			return "Crawled onto land and stood up on two legs"
		"land_slither":
			g.habitat = "land"
			g.fuzz_count = 0
			g.torso_length = size * rng.randf_range(1.5, 3.0)
			g.torso_height = size * rng.randf_range(0.25, 0.55)
			g.wobble_amount = 0.02
			g.head_size = size * 0.42
			g.neck_length = 0.0
			g.tail_length = size * rng.randf_range(1.2, 2.0)
			g.tail_thickness = size * 0.3
			return "Slithered onto land"

		# --- First branch: water ---
		"water_fins":
			_make_swimmer(g)
			g.torso_length = size * 1.4
			g.torso_height = size * 0.75
			g.tail_length = size * 0.7
			g.tail_thickness = size * 0.35
			g.tail_tip = "fluke"
			g.dorsal_fin = true
			g.flippers = true
			g.fin_size = rng.randf_range(0.3, 1.4)
			g.torso_height = size * rng.randf_range(0.45, 1.25)
			return "Grew fins and became a fish"
		"water_streamline":
			_make_swimmer(g)
			_apply("streamline", g, rng)
			return "Became sleek like a dolphin"
		"water_jelly":
			_make_swimmer(g)
			g.body_shape = "bell"
			g.torso_length = size * 1.1
			g.torso_height = size * 0.9
			g.wobble_amount = 0.03
			g.arm_count = rng.randi_range(4, 14)
			g.arm_length = size * rng.randf_range(0.7, 3.0)
			g.tail_length = 0.0
			return "Became a drifting jellyfish"
		"water_squid":
			_make_swimmer(g)
			g.torso_length = size * 1.5
			g.torso_height = size * 0.6
			g.arm_count = rng.randi_range(4, 8)
			g.arm_length = size * rng.randf_range(0.8, 1.4)
			g.mantle_fins = true
			g.tail_length = 0.0
			return "Became a squid"
		"water_shell":
			_make_swimmer(g)
			g.torso_length = size * 1.2
			g.torso_height = size * 0.6
			g.shell = true
			g.inflates = false  # The shell takes over from puffing up.
			g.flippers = true
			_ensure_head(g)
			g.neck_angle = -0.2
			g.tail_length = size * 0.35
			g.tail_thickness = size * 0.15
			return "Grew a shell like a sea turtle"

		# --- Body changes ---
		"legs":
			if g.habitat != "land":
				return ""
			if g.leg_pairs == 0:
				g.leg_pairs = 2
				g.leg_length = size * 0.6
				g.leg_thickness = size * 0.15
				return "Grew legs"
			if g.leg_pairs < 3 and not g.biped:
				g.leg_pairs += 1
				return "Grew another pair of legs"
		"long_legs":
			if g.leg_pairs > 0 and g.leg_length < size * 2.2:
				g.leg_length *= rng.randf_range(1.3, 2.4)
				return "Grew long legs"
		"stand_upright":
			if g.leg_pairs > 0 and not g.biped and not g.tentacles:
				g.biped = true
				g.leg_pairs = 1
				g.leg_length = maxf(g.leg_length, size * 1.0)
				g.leg_thickness *= 1.4
				g.tilt = -0.55
				g.neck_angle = -0.1
				g.tail_length = maxf(g.tail_length, size * 1.2)
				g.tail_thickness = maxf(g.tail_thickness, size * 0.3)
				if rng.randf() < 0.5:
					g.tail_tip = "club"
				return "Stood up on two legs"
		"wings_feather":
			return _grow_wings(g, "feather", rng)
		"wings_bat":
			return _grow_wings(g, "bat", rng)
		"wings_insect":
			return _grow_wings(g, "insect", rng)
		"bigger_wings":
			if g.wing_size > 0.0 and g.wing_size < 2.4:
				g.wing_size = minf(g.wing_size + rng.randf_range(0.3, 1.0), 2.8)
				return "Wings grew larger"
		"streamline":
			if g.tail_tip != "fluke" and g.body_shape == "oval":
				g.torso_length = size * 1.5
				g.torso_height = size * 0.62
				g.tilt = 0.0
				g.wobble_amount = 0.02
				g.head_size = size * 0.5
				g.neck_length = 0.0
				if g.snout == "none":
					g.snout = "snout"
				g.tail_length = size * 1.2
				g.tail_thickness = size * 0.3
				g.tail_tip = "fluke"
				g.dorsal_fin = g.sail_height == 0.0  # A sail already covers the back.
				g.flippers = true
				g.fuzz_count = 0
				return "Became sleek and streamlined"
		"more_fins":
			if g.body_shape == "oval" and not (g.dorsal_fin and g.flippers):
				g.dorsal_fin = true
				g.flippers = true
				g.fin_size = rng.randf_range(0.3, 1.4)
				return "Grew more fins"
		"fan_tail":
			if g.body_shape == "bell" or g.tail_tip == "fan":
				return ""
			if g.tail_length == 0.0:
				g.tail_length = size * 0.6
				g.tail_thickness = size * 0.2
			g.tail_tip = "fan"
			return "Grew a fancy fan tail"
		"long_tail":
			if g.body_shape == "bell":
				return ""
			if g.tail_length == 0.0:
				g.tail_length = size * 0.9
				g.tail_thickness = size * 0.22
				return "Grew a tail"
			if g.tail_length < size * 3.0:
				g.tail_length *= rng.randf_range(1.4, 2.8)
				return "Grew a long tail"
		"long_neck":
			_ensure_head(g)
			if g.neck_length < size * 2.4:
				g.neck_length = minf(maxf(g.neck_length, size * 0.35) * rng.randf_range(1.5, 3.4), size * 3.2)
				g.neck_angle = -1.0
				return "Grew a long neck"
		"more_arms":
			if g.arm_count < 12:
				g.arm_count = mini(g.arm_count + rng.randi_range(2, 6), 14)
				g.arm_length = maxf(g.arm_length, size * 1.0)
				return "Grew more tentacles"
		"tentacles":
			if g.leg_pairs > 0 and not g.tentacles:
				g.tentacles = true
				g.biped = false
				g.tilt = 0.0
				g.leg_pairs = maxi(g.leg_pairs, 2)
				return "Legs turned into wiggly tentacles"
		"huge":
			if size < 150.0:
				_scale(g, rng.randf_range(1.4, 2.3))
				return "Grew huge"
		"tiny":
			if size > 25.0:
				_scale(g, rng.randf_range(0.3, 0.65))
				return "Shrank way down"

		# --- Features ---
		"trunk":
			_ensure_head(g)
			if g.snout != "trunk":
				g.snout = "trunk"
				g.trunk_length = rng.randf_range(0.5, 2.8)
				return "Grew a trunk"
		"big_ears":
			_ensure_head(g)
			if g.ear_size < 2.4:
				g.ear_size = minf(g.ear_size + rng.randf_range(0.6, 2.0), 3.0)
				return "Grew big floppy ears"
		"beak":
			_ensure_head(g)
			if g.snout != "beak":
				g.snout = "beak"
				g.beak_style = ["short", "hooked", "long", "duck"][rng.randi_range(0, 3)]
				match g.beak_style:
					"hooked":
						return "Grew a sharp hooked beak"
					"long":
						return "Grew a long pointy beak"
					"duck":
						return "Grew a flat duck bill"
				return "Grew a beak"
		"horns":
			_ensure_head(g)
			if g.horns < 3:
				g.horns = mini(g.horns + rng.randi_range(1, 2), 3)
				g.horn_length = rng.randf_range(1.2, 4.0)
				return "Grew horns"
		"antennae":
			_ensure_head(g)
			if not g.antennae:
				g.antennae = true
				g.antenna_length = rng.randf_range(0.5, 2.8)
				return "Grew antennae"
		"whiskers":
			if not g.whiskers:
				g.whiskers = true
				return "Grew whiskers"
		"lure":
			if not g.lure:
				g.lure = true
				return "Grew a glowing lure"
		"glow":
			if not g.glow:
				g.glow = true
				g.spot_count = maxi(g.spot_count, 4)
				return "Started to glow"
		"big_eyes":
			if g.eye_size < _eye_limit(g) * 0.85:
				g.eye_size = _eye_limit(g)
				return "Eyes grew huge"
		"spikes":
			if g.spikes < 10:
				g.spikes = mini(g.spikes + rng.randi_range(3, 7), 10)
				g.spike_length = rng.randf_range(0.12, 1.1)
				return "Grew spikes"
		"shell":
			if not g.shell and not g.inflates:
				g.shell = true
				return "Grew a tough shell"
		"fluffy":
			if not g.fur:
				g.fur = true
				g.fuzz_count = rng.randi_range(60, 110)
				g.fuzz_length = size * rng.randf_range(0.1, 0.55)
				return "Grew a thick coat of fur"
		"more_eyes":
			if g.eye_count < 6:
				var added := mini(rng.randi_range(1, 3), 6 - g.eye_count)
				g.eye_count += added
				return "Grew an extra eye" if added == 1 else "Grew %d extra eyes" % added
		"eye_stalks":
			_ensure_head(g)
			if not g.eye_stalks:
				g.eye_stalks = true
				return "Eyes grew on stalks"
		"two_heads":
			_ensure_head(g)
			if g.head_count == 1:
				g.head_count = 2
				return "Grew a second head!"
		"fast":
			if g.move_speed < 180.0:
				g.move_speed = minf(g.move_speed * rng.randf_range(2.0, 3.5), 260.0)
				return "Became super speedy"
		"slow":
			if g.move_speed > 15.0:
				g.move_speed = maxf(g.move_speed * rng.randf_range(0.25, 0.6), 8.0)
				return "Slowed way down"
		"claws":
			# Jellyfish are all soft bell and tentacles, with nowhere for a claw to attach.
			if not g.claws and g.body_shape != "bell":
				g.claws = true
				g.claw_size = rng.randf_range(0.4, 1.5)
				return "Grew big pinching claws"
		"antlers":
			_ensure_head(g)
			if g.antler_size == 0.0:
				g.antler_size = rng.randf_range(0.8, 2.8)
				return "Grew antlers"
		"back_sail":
			if g.sail_height == 0.0 and g.plates == 0 and g.body_shape == "oval":
				g.sail_height = rng.randf_range(0.5, 1.9)
				if g.dorsal_fin:
					g.dorsal_fin = false  # The back fin grows into the sail.
					return "Its back fin grew into a tall sail"
				return "Grew a tall sail on its back"
		"frill":
			_ensure_head(g)
			if g.frill_size == 0.0:
				g.frill_size = rng.randf_range(0.8, 2.4)
				return "Grew a neck frill that pops open"
		"crest":
			_ensure_head(g)
			if g.crest_size == 0.0:
				g.crest_type = ["feather", "spiky"][rng.randi_range(0, 1)]
				g.crest_size = rng.randf_range(0.6, 2.0)
				return "Grew a feathery crest" if g.crest_type == "feather" else "Grew a spiky mohawk"
		"inflate":
			# A rigid shell can't puff up, so shelled creatures never inflate.
			if not g.inflates and not g.shell and not g.snail_shell and g.body_shape == "oval":
				g.inflates = true
				return "Learned to puff up like a balloon"
		"hopping":
			if g.habitat == "land" and g.leg_pairs > 0 and not g.hopping:
				g.hopping = true
				return "Started hopping everywhere"
		"babies":
			if g.baby_count < 3:
				var added := mini(rng.randi_range(1, 3), 3 - g.baby_count)
				g.baby_count += added
				return "Had a baby!" if added == 1 else "Had %d babies!" % added
		"stripes":
			if g.stripes == 0 and g.body_shape == "oval":
				g.stripes = rng.randi_range(3, 7)
				return "Grew bold stripes"
		"hump":
			if g.hump_count == 0 and g.body_shape == "oval":
				g.hump_count = rng.randi_range(1, 2)
				g.hump_size = rng.randf_range(0.3, 0.85)
				return "Grew a big hump" if g.hump_count == 1 else "Grew two big humps"
		"tusks":
			_ensure_head(g)
			if g.tusk_size == 0.0:
				g.tusk_size = rng.randf_range(0.6, 1.9)
				return "Grew huge tusks"
		"mane":
			_ensure_head(g)
			if not g.mane:
				g.mane = true
				return "Grew a shaggy mane"
		"stinger", "propeller":
			if g.tail_tip == mutation or g.body_shape == "bell":
				return ""
			if g.tail_length == 0.0:
				g.tail_length = size * rng.randf_range(0.8, 1.5)
				g.tail_thickness = size * 0.16
			g.tail_tip = mutation
			return "Grew a stinging tail" if mutation == "stinger" else "Grew a spinning propeller tail"
		"gills":
			if not g.gills:
				g.gills = true
				return "Grew feathery plumes"
		"mustache":
			if not g.mustache:
				g.mustache = true
				return "Grew a fancy mustache"
		"fangs":
			if not g.fangs:
				g.fangs = true
				return "Grew sharp fangs"
		"tongue":
			if not g.tongue:
				g.tongue = true
				return "Grew a long sticky tongue"
		"bubbles":
			if g.breath == "none":
				g.breath = "bubbles"
				return "Started blowing bubbles"
		"fire_breath":
			if g.breath == "none":
				g.breath = "fire"
				return "Learned to breathe fire!"
		"rainbow":
			if not g.rainbow:
				g.rainbow = true
				return "Turned rainbow-colored"
		"camouflage":
			if not g.camouflage:
				g.camouflage = true
				return "Learned to turn nearly invisible"
		"backflips":
			if not g.backflips:
				g.backflips = true
				return "Started doing backflips"
		"sleepy":
			if not g.sleepy:
				g.sleepy = true
				return "Became very sleepy"
		"singing":
			if not g.singing:
				g.singing = true
				return "Started singing"
		"rolling":
			if not g.rolling and g.habitat == "land" and g.body_shape == "oval":
				g.rolling = true
				return "Learned to curl up and roll"
		"snail_shell":
			if not g.snail_shell and not g.shell and not g.inflates and g.body_shape == "oval":
				g.snail_shell = true
				return "Grew a spiral snail shell"
		"extra_arms":
			if not g.extra_arms and g.body_shape == "oval":
				g.extra_arms = true
				return "Grew an extra pair of arms"
		"centipede":
			if g.habitat == "land" and g.leg_pairs > 0 and g.leg_pairs < 7 and not g.biped and not g.tentacles:
				g.leg_pairs = rng.randi_range(7, 10)
				g.leg_length = size * rng.randf_range(0.25, 0.45)
				g.leg_thickness = size * 0.08
				g.torso_length *= rng.randf_range(1.4, 1.8)
				return "Became a centipede with %d pairs of legs" % g.leg_pairs
		"long_body":
			if g.segments == 0 and g.body_shape == "oval":
				g.torso_length *= rng.randf_range(1.6, 2.3)
				g.torso_height *= 0.8
				g.segments = rng.randi_range(5, 9)
				return "Grew a long, segmented body"
		"wheels":
			if g.habitat == "land" and g.leg_pairs > 0 and not g.tentacles and not g.wheels:
				g.wheels = true
				return "Grew wheels for feet"
		"tail_curl":
			if g.tail_tip != "curl" and g.body_shape == "oval":
				if g.tail_length == 0.0:
					g.tail_length = size * rng.randf_range(0.8, 1.4)
					g.tail_thickness = size * 0.16
				g.tail_tip = "curl"
				return "Grew a curly grabbing tail"
		"plates":
			if g.plates == 0 and g.sail_height == 0.0 and g.body_shape == "oval":
				g.plates = rng.randi_range(4, 7)
				return "Grew plates down its back"
		"pouch":
			if not g.pouch and g.body_shape == "oval":
				g.pouch = true
				return "Grew a pouch with a little one inside"
		"big_mouth":
			if not g.big_mouth:
				g.big_mouth = true
				return "Grew a huge chomping mouth"
		"hammerhead":
			_ensure_head(g)
			if not g.hammerhead:
				g.hammerhead = true
				return "Grew a hammer-shaped head"
		"nose_horn":
			_ensure_head(g)
			if g.nose_horn == 0.0:
				g.nose_horn = rng.randf_range(0.6, 1.6)
				return "Grew a rhino horn"
		"polka_dots":
			if not g.polka_dots and g.body_shape == "oval":
				g.polka_dots = true
				return "Got polka dots"
		"zigzags":
			if not g.zigzags and g.body_shape == "oval":
				g.zigzags = true
				return "Got zigzag patterns"
		"scales":
			if not g.scales and g.body_shape == "oval":
				g.scales = true
				return "Grew shiny scales"
		"moss":
			if not g.moss and g.body_shape == "oval":
				g.moss = true
				return "Moss started growing on its back"
		"sparkle":
			if not g.sparkle:
				g.sparkle = true
				return "Started to sparkle"
		"dancing":
			if not g.dancing:
				g.dancing = true
				return "Started dancing"
		"spin":
			if not g.spinning:
				g.spinning = true
				return "Learned to spin"
		"sneeze":
			if not g.sneezing:
				g.sneezing = true
				return "Caught a case of the sneezes"
		"dig":
			if not g.digging and g.habitat == "land" and g.wing_size == 0.0:
				g.digging = true
				return "Learned to dig"
		"jet":
			if not g.jetting and g.habitat != "land" and g.wing_size == 0.0:
				g.jetting = true
				return "Learned to jet away in a burst"
		"glide":
			if not g.gliding and g.habitat == "land" and g.leg_pairs >= 2 and g.wing_size == 0.0:
				g.gliding = true
				return "Grew gliding skin flaps"
		"yawn":
			if not g.yawning:
				g.yawning = true
				return "Started yawning a lot"
		"googly":
			if not g.googly:
				g.googly = true
				return "Eyes went googly"
		"tiny_legs":
			if g.habitat == "land" and g.leg_pairs > 0 and g.leg_length > size * 0.25:
				g.leg_length *= rng.randf_range(0.2, 0.35)
				g.move_speed = minf(g.move_speed * 1.5, 260.0)
				return "Legs shrank to tiny stubs"
		"metamorphosis":
			var palette := g.palette_index
			while palette == g.palette_index:
				palette = rng.randi_range(0, Genome.PALETTES.size() - 1)
			g.palette_index = palette
			var had_tail := g.tail_length > 0.0
			g.torso_length *= rng.randf_range(0.6, 1.7)
			g.torso_height *= rng.randf_range(0.6, 1.6)
			var new_size := g.get_size()
			if g.head_size > 0.0:
				g.head_size *= rng.randf_range(0.6, 1.6)
				g.neck_length = new_size * rng.randf_range(0.1, 0.9)
			g.tail_length = new_size * rng.randf_range(0.4 if had_tail else 0.0, 2.0)
			g.tail_thickness = new_size * rng.randf_range(0.12, 0.3)
			if g.leg_pairs > 0:
				g.leg_length = new_size * rng.randf_range(0.3, 1.6)
			if g.wing_size > 0.0:
				g.wing_type = ["feather", "bat", "insect"][rng.randi_range(0, 2)]
			if g.snout == "beak":
				g.beak_style = ["short", "hooked", "long", "duck"][rng.randi_range(0, 3)]
			return "Went through a total metamorphosis!"
		"twins":
			if not g.twin:
				g.twin = true
				return "Became twins!"
		"new_colors":
			var palette := g.palette_index
			while palette == g.palette_index:
				palette = rng.randi_range(0, Genome.PALETTES.size() - 1)
			g.palette_index = palette
			return "Changed colors"
	return ""

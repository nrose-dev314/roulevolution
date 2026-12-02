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
	"huge": {"label": "Huge", "weight": 2},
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
	"fast": {"label": "Speedy", "weight": 2},
	"slow": {"label": "Sluggish", "weight": 1},
}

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

# What each choice offers. On a branch spin, picking a slice from one of these
# sets the path. Afterward, regular spins draw from the same list.
const PATH_POOLS := {
	"land": ["land_legs", "land_bug", "land_tentacles", "land_upright", "land_slither"],
	"water": ["water_fins", "water_streamline", "water_jelly", "water_squid", "water_shell"],
	"ground": ["horns", "long_legs", "huge", "spikes", "big_ears", "shell", "tentacles"],
	"sky": ["wings_feather", "wings_bat", "wings_insect"],
	"deep": ["glow", "lure", "big_eyes", "more_arms", "huge"],
	"reef": ["shell", "spikes", "more_fins", "new_colors", "fan_tail"],
	"giant": ["long_neck", "trunk", "huge", "big_ears"],
	"hunter": ["stand_upright", "long_legs", "horns", "long_tail"],
	"soarer": ["bigger_wings", "beak", "fan_tail", "long_neck"],
	"buzzer": ["antennae", "legs", "tiny", "eye_stalks"],
	"abyss": ["lure", "eye_stalks", "more_arms", "glow", "big_eyes"],
	"leviathan": ["huge", "long_neck", "long_tail", "horns"],
	"armored": ["shell", "spikes", "horns", "tiny"],
	"dancer": ["more_fins", "fan_tail", "glow", "new_colors"],
}

# Extra options for regular spins, on top of the path's own list.
const CELL_POOL := ["cell_spots", "glow", "long_tail", "huge", "tiny", "spikes", "more_eyes", "fast", "slow"]
const HABITAT_POOLS := {
	"land": ["legs", "long_legs", "stand_upright", "trunk", "big_ears", "beak", "antennae", "fluffy",
		"tentacles", "long_neck", "horns", "whiskers", "shell", "long_tail", "spikes"],
	"water": ["streamline", "more_fins", "lure", "more_arms", "glow", "long_neck", "horns",
		"whiskers", "shell", "long_tail", "spikes", "big_eyes"],
}
const EXTRA_POOLS := {"sky": ["bigger_wings", "beak", "long_tail", "fluffy", "horns"]}
const SHARED_POOL := ["more_eyes", "eye_stalks", "two_heads", "whiskers", "huge", "tiny", "fluffy", "fast", "slow"]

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
const NEEDS_HEAD := ["long_neck", "horns", "trunk", "big_ears", "beak", "eye_stalks", "two_heads", "antennae", "whiskers"]

# Fur only makes sense on land and in the cell stage; water creatures stay smooth.
const LAND_ONLY := ["fluffy", "legs", "long_legs", "stand_upright", "tentacles", "trunk", "big_ears", "beak", "antennae"]

const WING_NAMES := {"feather": "feathered", "bat": "leathery", "insect": "buzzing insect"}


# Picks up to 8 different options for the wheel. Each spin draws a fresh set.
# On a branch spin, slices look like "sky|wings_bat": the path, then the mutation.
static func wheel_slices(genome: Genome, rng: RandomNumberGenerator, branch_now: bool) -> Array[String]:
	var slices: Array[String] = []
	if branch_now and BRANCHES.has(genome.path):
		var choices: Array = BRANCHES[genome.path]
		for choice in choices:
			var picks := _draw_from(_valid_in(PATH_POOLS[choice], genome, rng), 8 / choices.size(), rng)
			if picks.is_empty():
				picks.append("new_colors")
			for mutation in picks:
				slices.append(choice + "|" + mutation)
		slices.shuffle()
		return slices
	return _draw_from(_valid_in(_regular_pool(genome), genome, rng), 8, rng)


# The text shown on a slice. Branch slices get two parts, like "Sky: Bat Wings".
static func get_label(slice: String) -> String:
	if "|" in slice:
		var choice := slice.get_slice("|", 0)
		return choice.capitalize() + ": " + MUTATIONS[slice.get_slice("|", 1)]["label"]
	return MUTATIONS[slice]["label"]


# Applies a wheel slice to the genome and returns a short description.
static func apply(slice: String, genome: Genome, rng: RandomNumberGenerator) -> String:
	var mutation := slice
	var intro := ""
	if "|" in slice:
		var choice := slice.get_slice("|", 0)
		mutation = slice.get_slice("|", 1)
		genome.path = choice if genome.path == "" else genome.path + "/" + choice
		intro = PATH_TEXT.get(choice, "")
	var text := _apply(mutation, genome, rng)
	_limit(genome)
	if intro == "":
		return text
	return intro + " · " + text


# Small natural changes that come with millions of years passing.
static func drift(g: Genome, rng: RandomNumberGenerator) -> void:
	_scale(g, rng.randf_range(0.95, 1.12))
	g.torso_length *= rng.randf_range(0.93, 1.07)
	g.torso_height *= rng.randf_range(0.93, 1.07)
	g.move_speed = clampf(g.move_speed + rng.randf_range(-6.0, 6.0), 8.0, 170.0)
	if rng.randf() < 0.1:
		g.palette_index = rng.randi_range(0, Genome.PALETTES.size() - 1)
	_limit(g)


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
		if mutation in valid:
			continue
		if mutation in LAND_ONLY and genome.habitat == "water":
			continue
		var test := genome.duplicate() as Genome
		if _apply(mutation, test, rng) != "":
			valid.append(mutation)
	return valid


# Draws up to "count" different mutations, favoring the common ones.
static func _draw_from(choices: Array[String], count: int, rng: RandomNumberGenerator) -> Array[String]:
	var picked: Array[String] = []
	while picked.size() < count and not choices.is_empty():
		var total := 0
		for mutation in choices:
			total += MUTATIONS[mutation]["weight"]
		var roll := rng.randi_range(1, total)
		for mutation in choices:
			roll -= MUTATIONS[mutation]["weight"]
			if roll <= 0:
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
				g.dorsal_fin = true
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
			if not g.shell:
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
			if g.move_speed < 100.0:
				g.move_speed = minf(g.move_speed * rng.randf_range(1.5, 2.8), 170.0)
				return "Became super speedy"
		"slow":
			if g.move_speed > 15.0:
				g.move_speed = maxf(g.move_speed * rng.randf_range(0.25, 0.6), 8.0)
				return "Slowed way down"
		"new_colors":
			var palette := g.palette_index
			while palette == g.palette_index:
				palette = rng.randi_range(0, Genome.PALETTES.size() - 1)
			g.palette_index = palette
			return "Changed colors"
	return ""

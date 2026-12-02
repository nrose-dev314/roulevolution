class_name Genome
extends Resource

# Hand-picked color sets so every creature looks good.
# "extra" is used for beaks, horns and glowing parts.
const PALETTES: Array[Dictionary] = [
	{"name": "Lagoon", "body": Color("7fd8be"), "outline": Color("2a6f5e"), "accent": Color("f7f4ea"), "extra": Color("ffd166")},
	{"name": "Coral", "body": Color("ff8a80"), "outline": Color("8c3b36"), "accent": Color("fff3e0"), "extra": Color("ffd166")},
	{"name": "Lavender", "body": Color("b39ddb"), "outline": Color("4a3a6b"), "accent": Color("f3e5f5"), "extra": Color("ffd166")},
	{"name": "Sunflower", "body": Color("ffd166"), "outline": Color("8a6a1f"), "accent": Color("fffbe6"), "extra": Color("ff8f5a")},
	{"name": "Moss", "body": Color("a5d66f"), "outline": Color("4b6b2a"), "accent": Color("f1f8e9"), "extra": Color("ffcf6b")},
]

# Where this line of creatures lives: "none" until the first branch spin, then "land" or "water".
@export var habitat: String = "none"
# Every branch choice so far, like "land/sky/soarer".
@export var path: String = ""

# Used to place details like spots the same way every time.
@export var shape_seed: int = 0
@export var palette_index: int = 0
@export var breath_speed: float = 2.0
@export var move_speed: float = 40.0

# Body: measured from its center (half its width and height).
@export var body_shape: String = "oval"  # oval, or bell for jellyfish
@export var torso_length: float = 70.0
@export var torso_height: float = 60.0
@export var tilt: float = 0.0  # Negative leans the front up, like a standing dinosaur.
@export var wobble_amount: float = 0.08
@export var wobble_lobes: int = 3
@export var spot_count: int = 3
@export var glow: bool = false  # Spots glow.
@export var fuzz_count: int = 0  # Hairs or fur around the body.
@export var fur: bool = false  # Thick fur instead of a cell's few wiggly hairs.
@export var fuzz_length: float = 15.0
@export var spikes: int = 0
@export var spike_length: float = 0.35  # Compared to body size.
@export var shell: bool = false

# Head. A head_size of 0 means the face sits right on the body.
@export var head_size: float = 0.0
@export var head_count: int = 1
@export var neck_length: float = 0.0
@export var neck_angle: float = -0.5
@export var snout: String = "none"  # none, snout, beak or trunk
@export var horns: int = 0
@export var horn_length: float = 1.9  # Compared to head size.
@export var trunk_length: float = 1.0
@export var antenna_length: float = 1.0
@export var ear_size: float = 0.0
@export var eye_count: int = 2
@export var eye_size: float = 12.0
@export var eye_stalks: bool = false
@export var antennae: bool = false
@export var whiskers: bool = false
@export var lure: bool = false  # A glowing bulb on a stalk, like an anglerfish.

# Tail.
@export var tail_length: float = 0.0
@export var tail_thickness: float = 15.0
@export var tail_tip: String = "none"  # none, fluke, fan, club or tuft

# Limbs, arms and fins.
@export var leg_pairs: int = 0
@export var leg_length: float = 40.0
@export var leg_thickness: float = 10.0
@export var biped: bool = false  # Stands on two legs.
@export var tentacles: bool = false  # Legs are wiggly tentacles.
@export var arm_count: int = 0  # Jellyfish and squid tentacles.
@export var arm_length: float = 60.0
@export var wing_size: float = 0.0
@export var wing_type: String = "feather"  # feather, bat or insect
@export var dorsal_fin: bool = false
@export var fin_size: float = 0.55  # Compared to body size.
@export var flippers: bool = false
@export var mantle_fins: bool = false  # The two small fins at the back of a squid.


# Generation 1: a simple, cute cell living in the water.
static func create_random(rng: RandomNumberGenerator) -> Genome:
	var genome := Genome.new()
	var size := rng.randf_range(45.0, 70.0)
	genome.shape_seed = rng.randi()
	genome.palette_index = rng.randi_range(0, PALETTES.size() - 1)
	genome.breath_speed = rng.randf_range(1.5, 3.0)
	genome.move_speed = rng.randf_range(30.0, 55.0)
	genome.torso_length = size * rng.randf_range(1.0, 1.25)
	genome.torso_height = size * rng.randf_range(0.8, 1.0)
	genome.wobble_amount = rng.randf_range(0.03, 0.12)
	genome.wobble_lobes = rng.randi_range(2, 6)
	genome.eye_count = rng.randi_range(1, 3)
	genome.eye_size = minf(rng.randf_range(9.0, 15.0), size * 0.2)
	genome.fuzz_count = rng.randi_range(0, 24)
	genome.fuzz_length = rng.randf_range(10.0, 22.0)
	genome.spot_count = rng.randi_range(0, 6)
	return genome


# Overall body size, used to scale new parts.
func get_size() -> float:
	return (torso_length + torso_height) / 2.0


# Roughly how far the creature reaches from its center, for keeping it on screen.
func get_extent() -> float:
	return torso_length + tail_length * 0.7 + neck_length * 0.6 + head_size + arm_length * 0.5 * signf(arm_count)


# How the creature gets around, based on where it lives and the parts it has.
func get_mode() -> String:
	if wing_size > 0.0:
		return "flyer"
	if habitat == "land":
		return "walker" if leg_pairs > 0 else "slither"
	if body_shape == "bell":
		return "drifter"
	if tail_length > 0.0 or flippers or dorsal_fin or arm_count > 0:
		return "swimmer"
	return "drifter"


func get_palette() -> Dictionary:
	return PALETTES[palette_index]

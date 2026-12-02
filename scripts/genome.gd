class_name Genome
extends Resource

# Hand-picked color sets so every creature looks good.
const PALETTES: Array[Dictionary] = [
	{"name": "Lagoon", "body": Color("7fd8be"), "outline": Color("2a6f5e"), "accent": Color("f7f4ea"), "background": Color("0f2e2a")},
	{"name": "Coral", "body": Color("ff8a80"), "outline": Color("8c3b36"), "accent": Color("fff3e0"), "background": Color("2b1a2e")},
	{"name": "Lavender", "body": Color("b39ddb"), "outline": Color("4a3a6b"), "accent": Color("f3e5f5"), "background": Color("161427")},
	{"name": "Sunflower", "body": Color("ffd166"), "outline": Color("8a6a1f"), "accent": Color("fffbe6"), "background": Color("1f2a36")},
	{"name": "Moss", "body": Color("a5d66f"), "outline": Color("4b6b2a"), "accent": Color("f1f8e9"), "background": Color("1a2418")},
]

# Used to place details like spots the same way every time.
@export var shape_seed: int = 0

@export var palette_index: int = 0
@export var body_radius: float = 70.0
@export var wobble_amount: float = 0.08
@export var wobble_lobes: int = 3
@export var eye_count: int = 2
@export var eye_size: float = 12.0
@export var cilia_count: int = 12
@export var cilia_length: float = 18.0
@export var spot_count: int = 3
@export var breath_speed: float = 2.0
@export var move_speed: float = 40.0


static func create_random(rng: RandomNumberGenerator) -> Genome:
	var genome := Genome.new()
	genome.shape_seed = rng.randi()
	genome.palette_index = rng.randi_range(0, PALETTES.size() - 1)
	genome.body_radius = rng.randf_range(50.0, 90.0)
	genome.wobble_amount = rng.randf_range(0.03, 0.15)
	genome.wobble_lobes = rng.randi_range(2, 6)
	genome.eye_count = rng.randi_range(1, 3)
	# Keep eyes small enough to fit on the body.
	genome.eye_size = minf(rng.randf_range(9.0, 18.0), genome.body_radius * 0.2)
	genome.cilia_count = rng.randi_range(0, 24)
	genome.cilia_length = rng.randf_range(10.0, 30.0)
	genome.spot_count = rng.randi_range(0, 6)
	genome.breath_speed = rng.randf_range(1.5, 3.0)
	genome.move_speed = rng.randf_range(25.0, 60.0)
	return genome


func get_palette() -> Dictionary:
	return PALETTES[palette_index]

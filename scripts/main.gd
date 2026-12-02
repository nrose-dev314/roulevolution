extends Node2D

var rng := RandomNumberGenerator.new()
var creature: Creature


func _ready() -> void:
	rng.randomize()
	creature = Creature.new()
	add_child(creature)
	creature.position = get_viewport_rect().size / 2.0
	_new_creature()


func _new_creature() -> void:
	var genome := Genome.create_random(rng)
	creature.setup(genome)
	var colors: Dictionary = genome.get_palette()
	RenderingServer.set_default_clear_color(colors["background"])


# Testing controls: Space = new creature, Esc = quit.
func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_SPACE:
		_new_creature()
	elif key.keycode == KEY_ESCAPE:
		get_tree().quit()

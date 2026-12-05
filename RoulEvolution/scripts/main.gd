extends Node2D

const WATCH_TIME := 8.0  # Seconds to watch each creature before the next spin.
const BRANCH_GENERATIONS := [2, 5, 8]  # Spins that choose a new path.
const LIFE_GENERATION := 5  # From this generation on, other life shows up in the background.

const MODE_TEXT := {
	"drifter": "It drifts through the water",
	"swimmer": "It swims now",
	"walker": "It walks on land now",
	"slither": "It slithers across the land",
	"flyer": "It takes to the skies",
}

var rng := RandomNumberGenerator.new()
var backdrop: Backdrop
var creature: Creature
var wheel: Wheel
var info_label: Label
var caption: Label
var overlay: ColorRect

var generation := 1
var lineage_length := 10  # How many generations this lineage will last.


func _ready() -> void:
	rng.randomize()
	Settings.detect()
	if Settings.lite:
		Engine.max_fps = 30
		get_viewport().msaa_2d = Viewport.MSAA_DISABLED
	DisplayServer.screen_set_keep_on(true)  # It's a screensaver: don't let the screen sleep.
	if OS.has_feature("web"):
		_keep_browser_awake()
	backdrop = Backdrop.new()
	add_child(backdrop)
	creature = Creature.new()
	add_child(creature)

	# Everything on this layer draws on top of the world.
	var ui := CanvasLayer.new()
	add_child(ui)
	wheel = Wheel.new()
	ui.add_child(wheel)

	info_label = Label.new()
	info_label.position = Vector2(24, 20)
	_style_label(info_label, 22)
	ui.add_child(info_label)

	overlay = ColorRect.new()
	overlay.color = Color.BLACK
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(overlay)

	caption = Label.new()
	caption.set_anchors_preset(Control.PRESET_FULL_RECT)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_style_label(caption, 40)
	ui.add_child(caption)

	_run()


func _process(_delta: float) -> void:
	wheel.position = get_viewport_rect().size - Vector2(190, 190)


# The whole show, one step after another, forever.
func _run() -> void:
	_start_lineage()
	await _fade_from_dark()
	while true:
		await _wait(WATCH_TIME)

		if generation >= lineage_length:
			await _fade_to_dark("Off to a new world!")
			await _wait(1.0)
			_start_lineage()
			await _fade_from_dark()
			continue

		var branch_now := generation in BRANCH_GENERATIONS
		var slices := Mutator.wheel_slices(creature.genome, rng, branch_now)
		wheel.spin(slices, creature.genome.get_palette(), rng)
		info_label.text = "Gen %d · %s" % [generation, "A turning point..." if branch_now else "Spinning..."]
		var slice: String = await wheel.spin_finished
		info_label.text = "Gen %d · %s!" % [generation, Mutator.get_label(slice)]
		await _wait(1.5)

		await _fade_to_dark("")
		_evolve(slice)
		await _fade_from_dark()


func _start_lineage() -> void:
	generation = 1
	lineage_length = rng.randi_range(10, 12)
	backdrop.setup(rng.randi())
	_show_creature(Genome.create_random(rng))
	caption.text = ""
	info_label.text = "Gen 1 · Life begins"


# Applies the wheel's result plus some natural drift, then shows the new form.
func _evolve(slice: String) -> void:
	var new_genome := creature.genome.duplicate() as Genome
	var text := Mutator.apply(slice, new_genome, rng)
	Mutator.drift(new_genome, rng)
	generation += 1
	_show_creature(new_genome)
	info_label.text = "Gen %d · %s" % [generation, text]


func _show_creature(genome: Genome) -> void:
	backdrop.show_life = generation >= LIFE_GENERATION
	# The world matures over the lineage, from barren to lush.
	backdrop.maturity = float(generation - 1) / maxf(lineage_length - 1, 1.0)
	backdrop.set_scene(_scene_for(genome))
	backdrop.roll_conditions(generation == 1)
	creature.can_land = backdrop.has_ground()
	creature.setup(genome, backdrop.play_area(genome.get_extent()), backdrop.ground_y())


# Which scenery fits the creature's way of life.
func _scene_for(genome: Genome) -> String:
	match genome.get_mode():
		"flyer":
			return "sky"
		"walker", "slither":
			return "land"
	if "deep" in genome.path:
		return "deep"
	if "reef" in genome.path:
		return "reef"
	return "water"


func _fade_to_dark(text: String) -> void:
	caption.text = text
	var tween := create_tween()
	tween.tween_property(overlay, "color:a", 1.0, 1.2)
	tween.tween_property(caption, "modulate:a", 1.0, 0.8)
	await tween.finished


func _fade_from_dark() -> void:
	caption.modulate.a = 1.0
	await _wait(1.5)
	var tween := create_tween()
	tween.tween_property(caption, "modulate:a", 0.0, 0.8)
	tween.tween_property(overlay, "color:a", 0.0, 1.2)
	await tween.finished


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _style_label(label: Label, font_size: int) -> void:
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)


# Esc quits.
func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and key.keycode == KEY_ESCAPE:
		get_tree().quit()
	# B rolls a brand-new planet around the current creature, for previewing backgrounds.
	if key != null and key.pressed and not key.echo and key.keycode == KEY_B:
		backdrop.setup(rng.randi())
		backdrop.set_scene(_scene_for(creature.genome))
		backdrop.roll_conditions(false)
		creature.can_land = backdrop.has_ground()
		info_label.text = "Gen %d · New world" % generation



# Phone browsers ignore the normal keep-awake setting, so ask the browser itself
# for a "wake lock". Browsers drop the lock whenever the page is hidden, so ask
# again when it comes back, and whenever the screen is touched.
func _keep_browser_awake() -> void:
	JavaScriptBridge.eval("""
		(function () {
			function ask() {
				if ('wakeLock' in navigator && document.visibilityState === 'visible') {
					navigator.wakeLock.request('screen').catch(function () {});
				}
			}
			ask();
			document.addEventListener('visibilitychange', ask);
			document.addEventListener('pointerdown', ask);
		})();
	""", true)

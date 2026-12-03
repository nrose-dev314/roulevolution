class_name Wheel
extends Node2D

signal spin_finished(slice: String)

const RADIUS := 145.0
const SPIN_TIME := 3.5  # Seconds from full speed to a stop.
# Slice colors for the different paths on a branch spin.
# Each path always gets the same color: land side is green/earthy, water side is blue.
const PATH_COLORS := {
	"land": Color("8fcf6a"), "water": Color("6aaee6"),
	"ground": Color("8fcf6a"), "sky": Color("f0d36a"),
	"deep": Color("5a86d6"), "reef": Color("6fd0d0"),
	"giant": Color("8fcf6a"), "hunter": Color("e0a45a"),
	"soarer": Color("f0d36a"), "buzzer": Color("c4e06a"),
	"abyss": Color("5a86d6"), "leviathan": Color("8fa8f0"),
	"armored": Color("6fd0d0"), "dancer": Color("b79ae8"),
}

var slices: Array[String] = []
var spin_angle := 0.0
var winner := -1
var landed := false
var light_color := Color.WHITE
var dark_color := Color.GRAY
var text_color := Color.BLACK
var font: Font = ThemeDB.fallback_font
var tween: Tween


func _ready() -> void:
	modulate.a = 0.0


# Fades in, spins, lands on a random slice, then fades back out.
func spin(new_slices: Array[String], colors: Dictionary, rng: RandomNumberGenerator) -> void:
	slices = new_slices
	light_color = colors["accent"]
	dark_color = colors["body"]
	text_color = colors["outline"]
	landed = false
	winner = rng.randi_range(0, slices.size() - 1)

	# Work out the angle that puts the winning slice under the pointer at the top.
	var slice_angle := TAU / slices.size()
	var wiggle := rng.randf_range(-0.35, 0.35) * slice_angle
	var landing := -PI / 2.0 - (winner + 0.5) * slice_angle + wiggle
	spin_angle = fmod(spin_angle, TAU)
	var final_angle := landing
	var turns := rng.randi_range(3, 5)
	while final_angle < spin_angle + TAU * turns:
		final_angle += TAU

	tween = create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.4)
	tween.tween_property(self, "spin_angle", final_angle, SPIN_TIME) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_callback(_on_landed)
	tween.tween_interval(1.2)
	tween.tween_property(self, "modulate:a", 0.0, 0.5)


func _on_landed() -> void:
	landed = true
	spin_finished.emit(slices[winner])


func _process(_delta: float) -> void:
	if modulate.a > 0.0:
		queue_redraw()


# On a branch spin each path gets its own color; otherwise slices alternate.
func _slice_color(index: int) -> Color:
	var slice := slices[index]
	if "|" in slice:
		return PATH_COLORS.get(slice.get_slice("|", 0), light_color)
	return light_color if index % 2 == 0 else dark_color


func _draw() -> void:
	if slices.is_empty():
		return
	var slice_angle := TAU / slices.size()

	for i in slices.size():
		var start := spin_angle + i * slice_angle
		var color := _slice_color(i)
		if landed and i == winner:
			color = color.lerp(Color.WHITE, 0.5)
		draw_colored_polygon(_slice_points(start, slice_angle), color)
		draw_line(Vector2.ZERO, Vector2.from_angle(start) * RADIUS, text_color, 2.0, true)

	# Labels, rotated to run along each slice. "Sky: Bat Wings" becomes two lines.
	for i in slices.size():
		var middle := spin_angle + (i + 0.5) * slice_angle
		draw_set_transform(Vector2.ZERO, middle, Vector2.ONE)
		var label := Mutator.get_label(slices[i])
		if ": " in label:
			draw_string(font, Vector2(RADIUS * 0.22, -3.0), label.get_slice(": ", 0), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, text_color)
			draw_string(font, Vector2(RADIUS * 0.22, 12.0), label.get_slice(": ", 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, text_color)
		else:
			draw_string(font, Vector2(RADIUS * 0.22, 5.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, text_color)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 64, text_color, 4.0, true)
	draw_circle(Vector2.ZERO, 14.0, text_color)

	# Pointer at the top.
	var pointer := PackedVector2Array([
		Vector2(-13, -RADIUS - 20), Vector2(13, -RADIUS - 20), Vector2(0, -RADIUS + 8)])
	draw_colored_polygon(pointer, Color.WHITE)
	pointer.append(pointer[0])
	draw_polyline(pointer, text_color, 3.0, true)


func _slice_points(start: float, size: float) -> PackedVector2Array:
	var points := PackedVector2Array([Vector2.ZERO])
	var steps := 12
	for s in steps + 1:
		points.append(Vector2.from_angle(start + size * s / steps) * RADIUS)
	return points

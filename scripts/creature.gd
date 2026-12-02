class_name Creature
extends Node2D

const BODY_POINTS := 48

var genome: Genome
var time := 0.0
var target := Vector2.ZERO
var blink_timer := 3.0
var blink_amount := 0.0  # 0 = eyes open, 1 = eyes closed
var spot_offsets: Array[Vector2] = []
var spot_sizes: Array[float] = []
var rng := RandomNumberGenerator.new()


func setup(new_genome: Genome) -> void:
	genome = new_genome
	rng.seed = genome.shape_seed
	_make_spots()
	blink_timer = rng.randf_range(2.0, 5.0)
	target = position
	queue_redraw()


func _process(delta: float) -> void:
	if genome == null:
		return
	time += delta
	_wander(delta)
	_update_blink(delta)
	queue_redraw()


# --- Behavior ---

func _wander(delta: float) -> void:
	var screen := get_viewport_rect().size
	if position.distance_to(target) < 10.0:
		var margin := genome.body_radius * 2.0
		target = Vector2(
			rng.randf_range(margin, screen.x - margin),
			rng.randf_range(margin, screen.y - margin))
	position = position.move_toward(target, genome.move_speed * delta)


func _update_blink(delta: float) -> void:
	blink_timer -= delta
	if blink_timer <= 0.0:
		blink_amount = 1.0
		blink_timer = rng.randf_range(2.5, 6.0)
	# Eyes reopen quickly after a blink.
	blink_amount = maxf(blink_amount - delta * 6.0, 0.0)


func _make_spots() -> void:
	spot_offsets.clear()
	spot_sizes.clear()
	for i in genome.spot_count:
		var angle := rng.randf() * TAU
		var distance := rng.randf_range(0.2, 0.6) * genome.body_radius
		spot_offsets.append(Vector2.from_angle(angle) * distance)
		spot_sizes.append(rng.randf_range(0.08, 0.16) * genome.body_radius)


# --- Drawing ---

func _draw() -> void:
	if genome == null:
		return
	var colors: Dictionary = genome.get_palette()
	var breath := 1.0 + 0.04 * sin(time * genome.breath_speed)
	var radius := genome.body_radius * breath

	# Cilia go first so the body covers their roots.
	_draw_cilia(colors, radius)

	var body := _body_points(radius)
	draw_colored_polygon(body, colors["body"])
	var outline := body.duplicate()
	outline.append(body[0])
	draw_polyline(outline, colors["outline"], 4.0, true)

	var outline_color: Color = colors["outline"]
	var spot_color := outline_color.lerp(colors["body"], 0.55)
	for i in spot_offsets.size():
		draw_circle(spot_offsets[i] * breath, spot_sizes[i], spot_color)

	_draw_eyes(colors, radius)


# Distance from the center to the body's edge at a given angle.
func _edge_distance(angle: float, radius: float) -> float:
	var wobble := genome.wobble_amount * sin(genome.wobble_lobes * angle + time * 0.8)
	return radius * (1.0 + wobble)


func _body_points(radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in BODY_POINTS:
		var angle := TAU * i / BODY_POINTS
		points.append(Vector2.from_angle(angle) * _edge_distance(angle, radius))
	return points


func _draw_cilia(colors: Dictionary, radius: float) -> void:
	for i in genome.cilia_count:
		var angle := TAU * i / genome.cilia_count
		var root := Vector2.from_angle(angle) * _edge_distance(angle, radius) * 0.95
		var sway := sin(time * 3.0 + i) * 0.4
		var tip := root + Vector2.from_angle(angle + sway) * genome.cilia_length
		draw_line(root, tip, colors["outline"], 3.0, true)


func _draw_eyes(colors: Dictionary, radius: float) -> void:
	var spacing := genome.eye_size * 2.6
	var eye_y := -radius * 0.25
	var open := 1.0 - blink_amount
	# Pupils look in the direction the creature is moving.
	var look := (target - position).normalized() * genome.eye_size * 0.35

	for i in genome.eye_count:
		var eye_x := (i - (genome.eye_count - 1) / 2.0) * spacing
		var center := Vector2(eye_x, eye_y)
		if open < 0.2:
			# Mostly closed: draw a simple line.
			var half := Vector2(genome.eye_size, 0.0)
			draw_line(center - half, center + half, colors["outline"], 3.0, true)
		else:
			_draw_ellipse(center, genome.eye_size, genome.eye_size * open, colors["accent"])
			draw_circle(center + look, genome.eye_size * 0.45 * open, colors["outline"])


func _draw_ellipse(center: Vector2, width: float, height: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 24:
		var angle := TAU * i / 24.0
		points.append(center + Vector2(cos(angle) * width, sin(angle) * height))
	draw_colored_polygon(points, color)

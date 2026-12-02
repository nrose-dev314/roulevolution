class_name Creature
extends Node2D

# Drawn from the side, facing right. Flipping scale.x makes it face left.
# The body is built from parts (torso, neck, head, tail, legs, wings...)
# so evolution can reshape the whole animal, not just add pieces.

const BODY_POINTS := 48

var genome: Genome
var mode := "drifter"  # drifter, swimmer, walker or flyer
var time := 0.0
var target := Vector2.ZERO
var facing := 1.0  # 1 = facing right, -1 = facing left
var moving := false
var pause_timer := 0.0  # Time left standing still.
var flying := true  # Flyers only: in the air (true) or on the ground (false).
var landing := false  # Flyers only: heading down to land.
var flight_timer := 8.0  # Flyers only: time until landing or taking off.
var blink_timer := 3.0
var blink_amount := 0.0  # 0 = eyes open, 1 = eyes closed
# Turning around: the creature squashes, faces the camera for a moment, then turns.
const TURN_STEP := 0.18  # Seconds for each squash or stretch.
var turning := false
var front_view := false  # True while drawn facing the camera.
var turn_clock := 0.0
var turn_hold := 1.0  # Seconds spent looking at the camera.
var turn_from := 1.0
var turn_to := 1.0
var play_area := Rect2()
var ground_y := 600.0
var rng := RandomNumberGenerator.new()

# Spots are stored as fractions of the body size so they scale with it.
var spot_offsets: Array[Vector2] = []
var spot_sizes: Array[float] = []

# Colors for the current creature.
var body_color := Color.WHITE
var line_color := Color.BLACK
var light_color := Color.WHITE
var extra_color := Color.YELLOW


func setup(new_genome: Genome, area: Rect2, ground: float) -> void:
	genome = new_genome
	mode = genome.get_mode()
	play_area = area
	ground_y = ground
	var colors: Dictionary = genome.get_palette()
	body_color = colors["body"]
	line_color = colors["outline"]
	light_color = colors["accent"]
	extra_color = colors["extra"]
	rng.seed = genome.shape_seed + genome.spot_count
	_make_spots()
	time = 0.0
	pause_timer = 0.0
	turning = false
	front_view = false
	scale.x = facing
	flying = true
	landing = false
	flight_timer = rng.randf_range(6.0, 10.0)
	position = area.get_center()
	if _on_ground():
		position.y = _standing_y()
	_pick_target()
	queue_redraw()


func _process(delta: float) -> void:
	if genome == null:
		return
	time += delta
	_update_blink(delta)
	if mode == "flyer":
		_update_flight(delta)
	if turning:
		_update_turn(delta)
	else:
		_move(delta)
		scale.x = facing
	queue_redraw()


# --- Behavior ---

func _move(delta: float) -> void:
	if pause_timer > 0.0:
		pause_timer -= delta
		moving = false
		return
	var direction := signf(target.x - position.x)
	if absf(target.x - position.x) > 2.0 and direction != facing:
		_start_turn(direction, rng.randf_range(0.5, 1.0))
		return
	position = position.move_toward(target, genome.move_speed * _speed_factor() * delta)
	moving = position.distance_to(target) > 1.0
	if not moving:
		_on_arrived()


# How quickly legs, tails and wings move, compared to an average creature.
func _pace() -> float:
	return clampf(genome.move_speed / 40.0, 0.4, 2.5)


func _speed_factor() -> float:
	match mode:
		"drifter":
			return 0.5
		"slither":
			return 0.8
		"swimmer":
			return 1.3
		"flyer":
			return 1.8 if flying else 0.8
	return 1.0


func _on_arrived() -> void:
	if landing:
		landing = false
		flying = false
		flight_timer = rng.randf_range(5.0, 8.0)
	if _on_ground():
		pause_timer = rng.randf_range(0.5, 2.5)
		if rng.randf() < 0.35:
			_start_turn(facing, rng.randf_range(1.0, 2.0))  # Stop and look at the camera.
	elif rng.randf() < 0.15:
		_start_turn(facing, rng.randf_range(0.8, 1.5))
	_pick_target()


# Flyers with legs take turns flying and landing to walk around.
func _update_flight(delta: float) -> void:
	flight_timer -= delta
	if flight_timer > 0.0 or landing:
		return
	if flying and genome.leg_pairs > 0:
		landing = true
		target = Vector2(_random_x(), _standing_y())
	elif not flying:
		flying = true
		pause_timer = 0.0
		flight_timer = rng.randf_range(8.0, 12.0)
		target = _random_point()
	else:
		flight_timer = rng.randf_range(8.0, 12.0)


func _pick_target() -> void:
	if _on_ground():
		target = Vector2(_random_x(), _standing_y())
	else:
		target = _random_point()


func _on_ground() -> bool:
	return mode == "walker" or mode == "slither" or (mode == "flyer" and not flying and not landing)


func _in_air() -> bool:
	return mode == "flyer" and (flying or landing)


func _random_x() -> float:
	return rng.randf_range(play_area.position.x, play_area.end.x)


func _random_point() -> Vector2:
	return Vector2(_random_x(), rng.randf_range(play_area.position.y, play_area.end.y))


# Body height that puts the feet right on the ground.
func _standing_y() -> float:
	return ground_y - _feet_depth()


# How far below the body's center the feet reach.
func _feet_depth() -> float:
	var deepest := genome.torso_height
	for root in _leg_roots():
		deepest = maxf(deepest, root.y + genome.leg_length)
	return deepest


func _start_turn(new_facing: float, hold: float) -> void:
	turning = true
	moving = false
	turn_clock = 0.0
	turn_hold = hold
	turn_from = facing
	turn_to = new_facing


# Side view squashes thin, front view stretches out, holds, squashes, then the
# side view stretches back out facing the new way.
func _update_turn(delta: float) -> void:
	turn_clock += delta
	var step := TURN_STEP
	var c := turn_clock
	if c < step:
		front_view = false
		scale.x = turn_from * maxf(1.0 - c / step, 0.02)
	elif c < step * 2.0:
		front_view = true
		scale.x = maxf((c - step) / step, 0.02)
	elif c < step * 2.0 + turn_hold:
		front_view = true
		scale.x = 1.0
	elif c < step * 3.0 + turn_hold:
		front_view = true
		scale.x = maxf(1.0 - (c - step * 2.0 - turn_hold) / step, 0.02)
	elif c < step * 4.0 + turn_hold:
		front_view = false
		facing = turn_to
		scale.x = turn_to * maxf((c - step * 3.0 - turn_hold) / step, 0.02)
	else:
		turning = false
		front_view = false
		facing = turn_to
		scale.x = facing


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
		spot_offsets.append(Vector2.from_angle(angle) * rng.randf_range(0.15, 0.6))
		spot_sizes.append(rng.randf_range(0.08, 0.15))


# A gentle up-and-down motion that fits how the creature moves.
func _bob() -> float:
	match mode:
		"drifter":
			return sin(time * 1.5) * 8.0
		"swimmer":
			return sin(time * 2.0) * 4.0
	if _in_air():
		return sin(time * 3.0) * 6.0
	if moving and mode != "slither":
		return -absf(sin(time * 7.0)) * 3.0
	return 0.0


# --- Body layout ---

# Turns a point to match the body's tilt.
func _rot(point: Vector2) -> Vector2:
	return point.rotated(genome.tilt)


func _leg_roots() -> Array[Vector2]:
	var roots: Array[Vector2] = []
	var length := genome.torso_length
	var height := genome.torso_height
	if genome.biped:
		roots.append(_rot(Vector2(-length * 0.15, height * 0.55)))
		return roots
	for pair in genome.leg_pairs:
		var t := 0.5 if genome.leg_pairs == 1 else float(pair) / (genome.leg_pairs - 1)
		roots.append(_rot(Vector2(lerpf(length * 0.55, -length * 0.55, t), height * 0.6)))
	return roots


func _neck_base() -> Vector2:
	return _rot(Vector2(genome.torso_length * 0.8, -genome.torso_height * 0.3))


func _head_centers() -> Array[Vector2]:
	var centers: Array[Vector2] = []
	var angles := [genome.neck_angle, genome.neck_angle - 0.6]
	for i in genome.head_count:
		if genome.neck_length > 0.0:
			var direction := Vector2.from_angle(angles[i] + genome.tilt)
			centers.append(_neck_base() + direction * genome.neck_length)
		else:
			var front := _rot(Vector2(genome.torso_length * 0.85 + genome.head_size * 0.3, -genome.torso_height * 0.3))
			centers.append(front + Vector2(-genome.head_size * 0.9, -genome.head_size * 1.1) * i)
	return centers


# --- Drawing ---

func _draw() -> void:
	if genome == null:
		return
	if front_view:
		_draw_front()
		return
	var breath := 1.0 + 0.03 * sin(time * genome.breath_speed)
	draw_set_transform(Vector2(0.0, _bob()), 0.0, Vector2.ONE)
	var heads: Array[Vector2] = []
	if genome.head_size > 0.0:
		heads = _head_centers()

	# Parts behind the body come first so the body covers their roots.
	_draw_legs()
	if genome.arm_count > 0:
		_draw_arms_or_tentacles()
	if genome.mantle_fins:
		_draw_mantle_fins()
	if genome.wing_size > 0.0:
		_draw_wing(0.15, true)
	_draw_tail()
	if genome.dorsal_fin:
		_draw_dorsal_fin()
	_draw_spikes()
	_draw_fuzz(breath)
	for head in heads:
		if genome.neck_length > 0.0:
			_draw_tube(PackedVector2Array([_neck_base(), head]), genome.head_size * 0.75, genome.head_size * 0.6, body_color)
	if heads.size() > 1:
		_draw_head(heads[1], true)

	_draw_torso(breath)
	if genome.shell:
		_draw_shell()
	if genome.flippers:
		_draw_flipper()
	if genome.biped:
		_draw_small_arms()

	if heads.is_empty():
		_draw_face_on_body()
	else:
		_draw_head(heads[0], false)
	_draw_face_extras(heads)
	if genome.wing_size > 0.0:
		_draw_wing(0.0, false)


func _torso_point(angle: float, scale_amount: float) -> Vector2:
	var wobble := genome.wobble_amount * sin(genome.wobble_lobes * angle + time * 0.8)
	var point := Vector2(cos(angle) * genome.torso_length, sin(angle) * genome.torso_height)
	return _rot(point * (1.0 + wobble) * scale_amount)


func _draw_torso(breath: float) -> void:
	var points := PackedVector2Array()
	if genome.body_shape == "bell":
		points = _bell_points()
	else:
		for i in BODY_POINTS:
			points.append(_torso_point(TAU * i / BODY_POINTS, breath))
	_draw_shape(points, body_color)

	var spot_color := line_color.lerp(body_color, 0.55)
	if genome.glow:
		spot_color = extra_color
	for i in spot_offsets.size():
		var offset := Vector2(spot_offsets[i].x * genome.torso_length * 0.85, spot_offsets[i].y * genome.torso_height * 0.75)
		if genome.body_shape == "bell":
			offset.y = -absf(offset.y)  # Keep spots on the dome.
		var radius := spot_sizes[i] * genome.get_size()
		if genome.glow:
			# Each spot pulses on its own rhythm: swelling, brightening and fading.
			var pulse := 0.5 + 0.5 * sin(time * (1.5 + i * 0.37) + i * 1.7)
			draw_circle(_rot(offset), radius * (2.0 + pulse * 1.2), Color(extra_color, 0.1 + pulse * 0.35))
			draw_circle(_rot(offset), radius * (0.85 + pulse * 0.35), extra_color.lerp(Color.WHITE, pulse * 0.6))
		else:
			draw_circle(_rot(offset), radius, spot_color)


# A jellyfish dome with a wavy bottom edge that pulses as it swims.
func _bell_points() -> PackedVector2Array:
	var points := PackedVector2Array()
	var pulse := 1.0 + 0.08 * sin(time * 2.5)
	var length := genome.torso_length / pulse
	var height := genome.torso_height * pulse
	for i in 25:
		var angle := PI + PI * i / 24.0
		points.append(Vector2(cos(angle) * length, sin(angle) * height))
	for i in 13:
		var x := lerpf(length, -length, i / 12.0)
		points.append(Vector2(x, height * 0.15 + sin(i * 1.6 + time * 3.0) * height * 0.06))
	return points


func _draw_shape(points: PackedVector2Array, fill: Color) -> void:
	draw_colored_polygon(points, fill)
	var closed := points.duplicate()
	closed.append(points[0])
	draw_polyline(closed, line_color, 3.0, true)


# A rounded tube through a list of points, outlined. Used for necks, tails,
# legs, trunks and tentacles.
func _draw_tube(points: PackedVector2Array, start_width: float, end_width: float, fill: Color) -> void:
	var last := maxf(float(points.size() - 1), 1.0)
	for pass_index in 2:
		var color: Color = line_color if pass_index == 0 else fill
		var extra: float = 4.0 if pass_index == 0 else 0.0
		for i in points.size():
			var width := lerpf(start_width, end_width, i / last) + extra
			draw_circle(points[i], width / 2.0, color)
			if i < points.size() - 1:
				draw_line(points[i], points[i + 1], color, width, true)


func _draw_rotated_ellipse(center: Vector2, width: float, height: float, angle: float, fill: Color) -> void:
	var points := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		points.append(center + Vector2(cos(a) * width, sin(a) * height).rotated(angle))
	_draw_shape(points, fill)


func _draw_fuzz(breath: float) -> void:
	if genome.fur:
		_draw_fur(breath)
		return
	for i in genome.fuzz_count:
		var angle := TAU * i / genome.fuzz_count
		var root := _torso_point(angle, breath * 0.95)
		var sway := sin(time * 3.0 + i) * 0.4
		var tip := root + Vector2.from_angle(angle + genome.tilt + sway) * genome.fuzz_length
		draw_line(root, tip, line_color, 3.0, true)


# A thick, shaggy coat: lots of short strands that sway together.
func _draw_fur(breath: float) -> void:
	var dark := body_color.darkened(0.25)
	for layer in 2:
		var color: Color = dark if layer == 0 else body_color
		var length := genome.fuzz_length * (1.0 if layer == 0 else 0.7)
		for i in genome.fuzz_count:
			var angle := TAU * (i + layer * 0.5) / genome.fuzz_count
			var root := _torso_point(angle, breath * 0.9)
			var sway := sin(time * 1.5 + i * 0.3) * 0.25
			var tip := root + Vector2.from_angle(angle + genome.tilt + sway) * length
			draw_line(root, tip, color, 4.0, true)


# Legs stand on the ground and step while walking. In flight they tuck back.
func _draw_legs() -> void:
	if genome.leg_pairs == 0:
		return
	var roots := _leg_roots()
	var far_fill := body_color.darkened(0.25)
	# Far legs (darker) first, then near legs on top.
	for near in [false, true]:
		for i in roots.size():
			var root := roots[i] + (Vector2.ZERO if near else Vector2(genome.leg_thickness * 0.8, 0.0))
			var phase := i * 1.3 + (0.0 if near else PI)
			var fill: Color = body_color if near else far_fill
			if genome.tentacles:
				_draw_tentacle(root, phase, fill)
			else:
				_draw_leg(root, phase, fill)


func _draw_leg(root: Vector2, phase: float, fill: Color) -> void:
	var length := genome.leg_length
	var knee: Vector2
	var foot: Vector2
	if _in_air():
		knee = root + Vector2(-length * 0.2, length * 0.35)
		foot = root + Vector2(-length * 0.7, length * 0.35)
	else:
		var swing := 0.0
		if moving:
			swing = sin(time * 7.0 * _pace() + phase) * length * 0.3
		knee = root + Vector2(swing * 0.5 + length * 0.12, length * 0.5)
		foot = root + Vector2(swing, length)
	_draw_tube(PackedVector2Array([root, knee, foot]), genome.leg_thickness, genome.leg_thickness * 0.8, fill)
	_draw_rotated_ellipse(foot + Vector2(genome.leg_thickness * 0.3, 0.0), genome.leg_thickness * 0.8, genome.leg_thickness * 0.4, 0.0, fill)


func _draw_tentacle(root: Vector2, phase: float, fill: Color) -> void:
	var points := PackedVector2Array()
	for s in 9:
		var t := s / 8.0
		var wiggle := sin(time * 3.0 + phase + t * 4.0) * genome.leg_thickness * 1.2 * t
		points.append(root + Vector2(wiggle, t * genome.leg_length))
	_draw_tube(points, genome.leg_thickness, 3.0, fill)


# Small arms for creatures standing on two legs.
func _draw_small_arms() -> void:
	var size := genome.get_size()
	var shoulder := _rot(Vector2(genome.torso_length * 0.55, genome.torso_height * 0.05))
	var wave := sin(time * 3.0) * size * 0.05
	var elbow := shoulder + Vector2(size * 0.2, size * 0.25 + wave)
	var hand := elbow + Vector2(size * 0.22, -size * 0.05)
	_draw_tube(PackedVector2Array([shoulder, elbow, hand]), genome.leg_thickness * 0.5, genome.leg_thickness * 0.4, body_color)


# A tapering tail out the back. It sways faster when swimming.
func _draw_tail() -> void:
	if genome.tail_length <= 0.0:
		return
	var start := _rot(Vector2(-genome.torso_length * 0.85, 0.0))
	var back := Vector2.from_angle(PI + genome.tilt)
	var side := Vector2.from_angle(PI + genome.tilt + PI / 2.0)
	var wave_speed := (5.0 if mode == "swimmer" or mode == "slither" else 2.0) * _pace()
	var points := PackedVector2Array()
	for i in 13:
		var t := i / 12.0
		var wave := sin(time * wave_speed - t * 5.0) * genome.tail_thickness * 0.8 * t
		points.append(start + back * t * genome.tail_length + side * wave)
	var end_width := genome.tail_thickness * 0.9 if genome.tail_tip == "club" else 4.0
	_draw_tube(points, genome.tail_thickness, end_width, body_color)

	var tip := points[points.size() - 1]
	var size := genome.tail_thickness * 1.6
	match genome.tail_tip:
		"fluke":
			_draw_shape(PackedVector2Array([tip, tip + back * size + side * size, tip + back * size * 0.4, tip + back * size - side * size]), body_color)
		"fan":
			for k in 5:
				var direction := Vector2.from_angle(PI + genome.tilt + (k - 2) * 0.3)
				_draw_rotated_ellipse(tip + direction * size, size, size * 0.3, direction.angle(), light_color.lerp(body_color, 0.4))
		"club":
			draw_circle(tip, genome.tail_thickness * 0.9 + 2.0, line_color)
			draw_circle(tip, genome.tail_thickness * 0.9, body_color.darkened(0.15))
		"tuft":
			for k in 5:
				draw_line(tip, tip + Vector2.from_angle(PI + (k - 2) * 0.35) * size, line_color, 3.0, true)


func _draw_dorsal_fin() -> void:
	var length := genome.torso_length
	var height := genome.torso_height
	var sway := sin(time * 3.0) * length * 0.05
	_draw_shape(PackedVector2Array([
		_rot(Vector2(-length * 0.35, -height * 0.85)),
		_rot(Vector2(-length * 0.3 + sway, -height - genome.get_size() * genome.fin_size)),
		_rot(Vector2(length * 0.2, -height * 0.85))]), body_color.lerp(line_color, 0.3))


func _draw_flipper() -> void:
	var size := genome.get_size()
	var root := _rot(Vector2(genome.torso_length * 0.3, genome.torso_height * 0.35))
	var flap := sin(time * 4.0) * 0.4
	var tip := root + Vector2.from_angle(PI * 0.75 + flap) * size * 0.7
	var edge := root + Vector2.from_angle(PI * 0.75 + flap + 0.5) * size * 0.4
	_draw_shape(PackedVector2Array([root, tip, edge]), body_color.lerp(line_color, 0.3))


func _draw_spikes() -> void:
	var length := genome.torso_length
	var height := genome.torso_height
	for i in genome.spikes:
		var x := lerpf(-length * 0.6, length * 0.5, (i + 0.5) / genome.spikes)
		var top := -height * sqrt(maxf(1.0 - pow(x / length, 2), 0.0)) * 0.92
		var half := length * 0.07
		var tall := genome.get_size() * genome.spike_length
		_draw_shape(PackedVector2Array([
			_rot(Vector2(x - half, top)), _rot(Vector2(x, top - tall)), _rot(Vector2(x + half, top))]), light_color)


# A domed shell over the top half of the body.
func _draw_shell() -> void:
	var length := genome.torso_length
	var height := genome.torso_height
	var points := PackedVector2Array()
	for i in 17:
		var angle := PI + PI * i / 16.0
		points.append(_rot(Vector2(cos(angle) * length * 1.05, sin(angle) * height * 1.2)))
	_draw_shape(points, line_color.lerp(body_color, 0.45))
	for k in [-1, 0, 1]:
		draw_line(_rot(Vector2(k * length * 0.4, -height * 1.0)), _rot(Vector2(k * length * 0.45, -height * 0.1)), line_color, 2.0, true)


# Wings flap in the air and fold along the back on the ground.
func _draw_wing(offset: float, is_far: bool) -> void:
	var shoulder := _rot(Vector2(genome.torso_length * 0.05, -genome.torso_height * 0.75))
	var length := genome.get_size() * 1.6 * genome.wing_size
	var flap_speed := (22.0 if genome.wing_type == "insect" else 9.0) * _pace()
	var angle := PI + 0.25  # Folded.
	if _in_air():
		angle = -PI / 2.0 - 0.4 + sin(time * flap_speed) * 0.6
	angle += offset

	match genome.wing_type:
		"insect":
			var see_through := Color(light_color, 0.45 if is_far else 0.6)
			for k in 2:
				var a := angle - k * 0.35
				var center := shoulder + Vector2.from_angle(a) * length * 0.5 * (1.0 - k * 0.2)
				_draw_rotated_ellipse(center, length * 0.5 * (1.0 - k * 0.2), length * 0.16, a, see_through)
		"bat":
			var fill := line_color.lerp(body_color, 0.4 if is_far else 0.55)
			var tips := [0.0, -0.55, -1.05]
			var points := PackedVector2Array([shoulder])
			for k in tips.size():
				points.append(shoulder + Vector2.from_angle(angle + tips[k]) * length * (1.0 - k * 0.15))
				if k < tips.size() - 1:
					points.append(shoulder + Vector2.from_angle(angle + tips[k] - 0.28) * length * 0.55)
			_draw_shape(points, fill)
			for k in tips.size():
				draw_line(shoulder, shoulder + Vector2.from_angle(angle + tips[k]) * length * (1.0 - k * 0.15), line_color, 2.0, true)
		_:
			var fill := light_color.lerp(body_color, 0.6 if is_far else 0.4)
			var tip := shoulder + Vector2.from_angle(angle) * length
			var middle := shoulder + Vector2.from_angle(angle - 0.45) * length * 0.85
			var inner := shoulder + Vector2.from_angle(angle - 0.8) * length * 0.45
			_draw_shape(PackedVector2Array([shoulder, tip, middle, inner]), fill)
			for k in 3:
				var feather := shoulder + Vector2.from_angle(angle - 0.15 - k * 0.22) * length * (0.9 - k * 0.12)
				draw_line(shoulder.lerp(feather, 0.4), feather, line_color, 2.0, true)


func _draw_head(center: Vector2, is_back: bool) -> void:
	var size := genome.head_size
	var fill := body_color.darkened(0.2) if is_back else body_color

	if genome.ear_size > 0.0:
		var flop := sin(time * 2.0) * 0.15
		_draw_rotated_ellipse(center + Vector2(-size * 0.55, -size * 0.05), size * 0.75 * genome.ear_size, size * 1.05 * genome.ear_size, flop, fill.darkened(0.15))
	for i in genome.horns:
		var a := -PI / 2.0 + (i - (genome.horns - 1) / 2.0) * 0.55 + 0.2
		var base := center + Vector2.from_angle(a) * size * 0.8
		var tip := center + Vector2.from_angle(a - 0.25) * size * genome.horn_length
		var side := Vector2.from_angle(a + PI / 2.0) * size * 0.18
		_draw_shape(PackedVector2Array([base - side, tip, base + side]), light_color.lerp(extra_color, 0.3))
	if genome.snout == "snout":
		_draw_rotated_ellipse(center + Vector2(size * 0.85, size * 0.25), size * 0.65, size * 0.42, 0.0, fill)

	_draw_rotated_ellipse(center, size * 1.1, size, 0.0, fill)

	match genome.snout:
		"beak":
			_draw_shape(PackedVector2Array([
				center + Vector2(size * 0.85, -size * 0.25), center + Vector2(size * 1.9, size * 0.1),
				center + Vector2(size * 0.85, size * 0.45)]), extra_color)
		"trunk":
			var points := PackedVector2Array()
			for s in 10:
				var t := s / 9.0
				var sway := sin(time * 2.0 + t * 3.0) * size * 0.25 * t
				var reach := genome.trunk_length
				points.append(center + Vector2(size * 0.8 + t * size * 0.9 * reach + sway, size * 0.2 + t * t * size * 1.8 * reach))
			_draw_tube(points, size * 0.45, size * 0.2, fill)
		"snout":
			draw_arc(center + Vector2(size * 1.15, size * 0.38), size * 0.2, deg_to_rad(20), deg_to_rad(110), 8, line_color, 3.0, true)
		_:
			draw_arc(center + Vector2(size * 0.7, size * 0.35), size * 0.22, deg_to_rad(20), deg_to_rad(110), 8, line_color, 3.0, true)

	_draw_all_eyes(center, size, center + Vector2(0.0, -size * 0.8))


# Generation-1 cells have no separate head, so the face sits on the body.
func _draw_face_on_body() -> void:
	var length := genome.torso_length
	var height := genome.torso_height
	var face := _rot(Vector2(length * 0.45, 0.0))
	_draw_all_eyes(face, height * 0.8, _rot(Vector2(length * 0.2, -height * 0.9)))
	if genome.body_shape != "bell":  # Jellyfish have no mouth.
		draw_arc(_rot(Vector2(length * 0.78, height * 0.15)), height * 0.15, deg_to_rad(20), deg_to_rad(110), 10, line_color, 3.0, true)


func _draw_eye(center: Vector2, size: float, look := Vector2(0.3, 0.0)) -> void:
	var open := 1.0 - blink_amount
	if open < 0.2:
		# Mostly closed: draw a simple line.
		draw_line(center - Vector2(size, 0.0), center + Vector2(size, 0.0), line_color, 3.0, true)
		return
	var points := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		points.append(center + Vector2(cos(a) * size, sin(a) * size * open))
	draw_colored_polygon(points, light_color)
	# Pupils look forward (or at the camera, in the front view).
	draw_circle(center + look * size, size * 0.45 * open, line_color)


# Jellyfish tentacles hang from the bottom; squid arms reach out the front.
func _draw_arms_or_tentacles() -> void:
	var fill := body_color.lightened(0.15)
	for i in genome.arm_count:
		var points := PackedVector2Array()
		if genome.body_shape == "bell":
			var x := lerpf(-genome.torso_length * 0.8, genome.torso_length * 0.8, (i + 0.5) / genome.arm_count)
			var root := Vector2(x, genome.torso_height * 0.1)
			for s in 10:
				var t := s / 9.0
				var wiggle := sin(time * 2.0 + i * 0.9 + t * 5.0) * genome.torso_length * 0.12 * t
				points.append(root + Vector2(wiggle, t * genome.arm_length))
			_draw_tube(points, 6.0, 2.0, fill)
		else:
			var spread := (i - (genome.arm_count - 1) / 2.0) / float(genome.arm_count)
			var root := _rot(Vector2(genome.torso_length * 0.8, spread * genome.torso_height * 0.8))
			var direction := spread * 0.8 + 0.15
			for s in 10:
				var t := s / 9.0
				var curl := sin(time * 3.0 + i + t * 4.0) * 0.5 * t
				points.append(root + Vector2.from_angle(direction + curl + genome.tilt) * t * genome.arm_length)
			_draw_tube(points, genome.torso_height * 0.18, 3.0, fill)


# The two small fins at the back end of a squid.
func _draw_mantle_fins() -> void:
	var length := genome.torso_length
	var height := genome.torso_height
	var flap := sin(time * 4.0) * height * 0.15
	var fill := body_color.lerp(line_color, 0.25)
	for side in [-1.0, 1.0]:
		_draw_shape(PackedVector2Array([
			_rot(Vector2(-length * 0.95, 0.0)),
			_rot(Vector2(-length * 0.75, side * (height * 1.1 + flap))),
			_rot(Vector2(-length * 0.35, side * height * 0.7))]), fill)


# Antennae, whiskers and lures sit on the head (or the front of the body).
func _draw_face_extras(heads: Array[Vector2]) -> void:
	var center: Vector2
	var size: float
	if heads.is_empty():
		center = _rot(Vector2(genome.torso_length * 0.6, -genome.torso_height * 0.1))
		size = genome.torso_height * 0.6
	else:
		center = heads[0]
		size = genome.head_size

	if genome.antennae:
		for k in 2:
			var base := center + Vector2(size * (0.1 - k * 0.35), -size * 0.85)
			var wave := Vector2(sin(time * 3.0 + k) * size * 0.1, 0.0)
			var tip := base + Vector2(size * (0.5 - k * 0.2), -size * genome.antenna_length) + wave
			draw_line(base, tip, line_color, 3.0, true)
			draw_circle(tip, size * 0.12, extra_color)

	if genome.whiskers:
		var snout_tip := center + Vector2(size * 1.0, size * 0.25)
		for k in 3:
			var droop := sin(time * 2.0 + k) * 0.1
			var end := snout_tip + Vector2.from_angle(-0.25 + k * 0.25 + droop) * size * 1.1
			draw_line(snout_tip, end, line_color, 2.0, true)

	if genome.lure:
		var base := center + Vector2(size * 0.2, -size * 0.9)
		var sway := sin(time * 2.0) * size * 0.15
		var middle := base + Vector2(size * 0.5, -size * 0.8)
		var bulb := base + Vector2(size * 1.3 + sway, -size * 0.3)
		draw_polyline(PackedVector2Array([base, middle, bulb]), line_color, 3.0, true)
		var pulse := 0.3 + 0.2 * sin(time * 3.0)
		draw_circle(bulb, size * 0.35, Color(extra_color, pulse))
		draw_circle(bulb, size * 0.16, extra_color)


# As many eyes as fit sit on the face. Any that don't fit grow on little
# stalks from the top of the head, so they never slide off the face.
# With the Eye Stalks mutation, every eye is on a stalk.
func _draw_all_eyes(face: Vector2, face_size: float, stalk_base: Vector2) -> void:
	var eye := _eye_draw_size(face_size)
	var on_face := _eyes_on_face(face_size)
	# From the side, eyes overlap a little if needed, like seeing them at an angle.
	var spacing := minf(eye * 2.1, face_size * 1.1 / maxf(on_face - 1, 1.0))
	for i in on_face:
		_draw_eye(face + Vector2(face_size * 0.4 - i * spacing, -face_size * 0.3), eye)
	var stalked := genome.eye_count - on_face
	for k in stalked:
		var spread := (k - (stalked - 1) / 2.0) * face_size * 0.45
		var base := stalk_base + Vector2(spread, 0.0)
		var sway := sin(time * 2.0 + k) * face_size * 0.08
		var top := base + Vector2(spread * 0.4 + sway, -face_size * 0.75)
		draw_line(base, top, line_color, 3.0, true)
		_draw_eye(top, eye)


# --- Front view: shown while turning around or looking at the camera ---

func _draw_front() -> void:
	var breath := 1.0 + 0.03 * sin(time * genome.breath_speed)
	draw_set_transform(Vector2(0.0, _bob()), 0.0, Vector2.ONE)
	# From the front, the body is about as wide as it is deep.
	var width := genome.torso_height * 1.05
	var height := genome.torso_height
	var size := genome.get_size()

	# Parts behind the body.
	if genome.wing_size > 0.0:
		_draw_front_wings(width, height)
	if genome.tail_length > 0.0:
		_draw_front_tail(width, height)
	_draw_front_legs(width, height)
	if genome.arm_count > 0:
		_draw_front_hanging_arms(width, height)
	_draw_front_spikes(width, height)
	if genome.dorsal_fin:
		_draw_shape(PackedVector2Array([Vector2(-width * 0.08, -height * 0.9),
			Vector2(0.0, -height - size * genome.fin_size), Vector2(width * 0.08, -height * 0.9)]),
			body_color.lerp(line_color, 0.3))
	_draw_front_fuzz(width, height, breath)

	var head_center := Vector2.ZERO
	var second_head := Vector2.ZERO
	if genome.head_size > 0.0:
		var side_heads := _head_centers()
		head_center = Vector2(0.0, side_heads[0].y)
		if side_heads.size() > 1:
			second_head = Vector2(genome.head_size * 0.9, side_heads[1].y)
	if genome.head_size > 0.0 and genome.neck_length > 0.0:
		_draw_tube(PackedVector2Array([Vector2(0.0, -height * 0.3), head_center]), genome.head_size * 0.75, genome.head_size * 0.6, body_color)

	# The body.
	var points := PackedVector2Array()
	if genome.body_shape == "bell":
		for p in _bell_points():
			points.append(Vector2(p.x * width / genome.torso_length, p.y))
	else:
		for i in BODY_POINTS:
			var a := TAU * i / BODY_POINTS
			points.append(Vector2(cos(a) * width, sin(a) * height) * breath)
	_draw_shape(points, body_color)
	for i in spot_offsets.size():
		var offset := Vector2(spot_offsets[i].x * width * 0.75, spot_offsets[i].y * height * 0.75)
		if genome.body_shape == "bell":
			offset.y = -absf(offset.y)
		_draw_spot(offset, spot_sizes[i] * size, i)

	if genome.shell:
		var dome := PackedVector2Array()
		for i in 17:
			var a := PI + PI * i / 16.0
			dome.append(Vector2(cos(a) * width * 1.08, sin(a) * height * 1.2))
		_draw_shape(dome, line_color.lerp(body_color, 0.45))
		for k in [-1, 0, 1]:
			draw_line(Vector2(k * width * 0.45, -height * 1.0), Vector2(k * width * 0.5, -height * 0.1), line_color, 2.0, true)

	# Parts in front of the body.
	for side in [-1.0, 1.0]:
		if genome.flippers:
			var flap := sin(time * 4.0) * size * 0.15
			var root := Vector2(side * width * 0.75, height * 0.2)
			_draw_shape(PackedVector2Array([root, root + Vector2(side * size * 0.6, size * 0.35 + flap),
				root + Vector2(side * size * 0.2, size * 0.45)]), body_color.lerp(line_color, 0.3))
		if genome.biped:
			var shoulder := Vector2(side * width * 0.6, -height * 0.05)
			var elbow := Vector2(side * width * 0.9, height * 0.25)
			var hand := Vector2(side * width * 0.75, height * 0.45)
			_draw_tube(PackedVector2Array([shoulder, elbow, hand]), genome.leg_thickness * 0.5, genome.leg_thickness * 0.4, body_color)

	if genome.head_size > 0.0:
		if genome.head_count > 1:
			_draw_front_head(second_head, true)
			_draw_front_head(head_center + Vector2(-genome.head_size * 0.5, 0.0), false)
		else:
			_draw_front_head(head_center, false)
	else:
		_draw_front_eyes(Vector2(0.0, -height * 0.24), height * 0.8)
		if genome.body_shape != "bell":  # Jellyfish have no mouth.
			draw_arc(Vector2(0.0, height * 0.15), height * 0.18, deg_to_rad(20), deg_to_rad(160), 12, line_color, 3.0, true)
		_draw_front_extras(Vector2(0.0, -height * 0.1), height * 0.6)


func _draw_spot(offset: Vector2, radius: float, index: int) -> void:
	if genome.glow:
		var pulse := 0.5 + 0.5 * sin(time * (1.5 + index * 0.37) + index * 1.7)
		draw_circle(offset, radius * (2.0 + pulse * 1.2), Color(extra_color, 0.1 + pulse * 0.35))
		draw_circle(offset, radius * (0.85 + pulse * 0.35), extra_color.lerp(Color.WHITE, pulse * 0.6))
	else:
		draw_circle(offset, radius, line_color.lerp(body_color, 0.55))


func _draw_front_head(center: Vector2, is_back: bool) -> void:
	var size := genome.head_size
	var fill := body_color.darkened(0.2) if is_back else body_color
	for side in [-1.0, 1.0]:
		if genome.ear_size > 0.0:
			var flop: float = sin(time * 2.0) * 0.15 * side
			_draw_rotated_ellipse(center + Vector2(side * size * 1.05, 0.0), size * 0.7 * genome.ear_size,
				size * 0.95 * genome.ear_size, side * 0.35 + flop, fill.darkened(0.15))
	for i in genome.horns:
		var x := lerpf(-0.6, 0.6, (i + 0.5) / genome.horns) * size
		var base := center + Vector2(x, -size * 0.75)
		var tip := base + Vector2(x * 0.7, -size * (genome.horn_length - 0.8))
		var half := Vector2(size * 0.16, 0.0)
		_draw_shape(PackedVector2Array([base - half, tip, base + half]), light_color.lerp(extra_color, 0.3))

	_draw_rotated_ellipse(center, size * 1.05, size, 0.0, fill)

	match genome.snout:
		"snout":
			_draw_rotated_ellipse(center + Vector2(0.0, size * 0.35), size * 0.5, size * 0.38, 0.0, fill)
			draw_circle(center + Vector2(-size * 0.15, size * 0.35), size * 0.06, line_color)
			draw_circle(center + Vector2(size * 0.15, size * 0.35), size * 0.06, line_color)
		"beak":
			_draw_shape(PackedVector2Array([center + Vector2(-size * 0.3, size * 0.15),
				center + Vector2(size * 0.3, size * 0.15), center + Vector2(0.0, size * 0.8)]), extra_color)
		"trunk":
			var trunk := PackedVector2Array()
			for s in 10:
				var t := s / 9.0
				var sway := sin(time * 2.0 + t * 3.0) * size * 0.3 * t
				trunk.append(center + Vector2(sway, size * 0.25 + t * size * 1.8 * genome.trunk_length))
			_draw_tube(trunk, size * 0.45, size * 0.2, fill)
		_:
			draw_arc(center + Vector2(0.0, size * 0.3), size * 0.25, deg_to_rad(20), deg_to_rad(160), 10, line_color, 3.0, true)

	_draw_front_eyes(center + Vector2(0.0, -size * 0.3), size)
	_draw_front_extras(center, size)


# Eyes look straight at the camera. Any that don't fit go on stalks above.
func _draw_front_eyes(center: Vector2, face_size: float) -> void:
	var eye := _eye_draw_size(face_size)
	var on_face := _eyes_on_face(face_size)
	for i in on_face:
		var x := 0.0
		if on_face > 1:
			x = lerpf(-1.0, 1.0, float(i) / (on_face - 1)) * eye * 1.05 * (on_face - 1)
		_draw_eye(center + Vector2(x, 0.0), eye, Vector2.ZERO)
	var stalked := genome.eye_count - on_face
	for k in stalked:
		var spread := (k - (stalked - 1) / 2.0) * face_size * 0.55
		var base := center + Vector2(spread * 0.5, -face_size * 0.55)
		var sway := sin(time * 2.0 + k) * face_size * 0.08
		var top := base + Vector2(spread * 0.6 + sway, -face_size * 0.8)
		draw_line(base, top, line_color, 3.0, true)
		_draw_eye(top, eye, Vector2.ZERO)


func _draw_front_extras(center: Vector2, size: float) -> void:
	for side in [-1.0, 1.0]:
		if genome.antennae:
			var base := center + Vector2(side * size * 0.35, -size * 0.85)
			var tip := base + Vector2(side * size * 0.5 + sin(time * 3.0) * size * 0.1, -size * genome.antenna_length)
			draw_line(base, tip, line_color, 3.0, true)
			draw_circle(tip, size * 0.12, extra_color)
		if genome.whiskers:
			var root := center + Vector2(side * size * 0.4, size * 0.35)
			for k in 3:
				var end := root + Vector2(side * size * 1.0, (k - 1) * size * 0.25 + sin(time * 2.0 + k) * size * 0.05)
				draw_line(root, end, line_color, 2.0, true)
	if genome.lure:
		var base := center + Vector2(0.0, -size * 0.9)
		var bulb := base + Vector2(sin(time * 2.0) * size * 0.2, -size * 0.9)
		draw_line(base, bulb, line_color, 3.0, true)
		var pulse := 0.3 + 0.2 * sin(time * 3.0)
		draw_circle(bulb, size * 0.35, Color(extra_color, pulse))
		draw_circle(bulb, size * 0.16, extra_color)


func _draw_front_wings(width: float, height: float) -> void:
	var length := genome.get_size() * 1.6 * genome.wing_size
	var flap_speed := (22.0 if genome.wing_type == "insect" else 9.0) * _pace()
	for side in [-1.0, 1.0]:
		var shoulder := Vector2(side * width * 0.5, -height * 0.4)
		var a := 1.2  # Folded down along the sides.
		if _in_air():
			a = -0.4 + sin(time * flap_speed) * 0.6
		var dir_tip := Vector2(cos(a) * side, sin(a))
		if genome.wing_type == "insect":
			_draw_rotated_ellipse(shoulder + dir_tip * length * 0.5, length * 0.5, length * 0.15, dir_tip.angle(), Color(light_color, 0.6))
			continue
		var fill := light_color.lerp(body_color, 0.4)
		if genome.wing_type == "bat":
			fill = line_color.lerp(body_color, 0.5)
		var middle := shoulder + Vector2(cos(a + 0.45) * side, sin(a + 0.45)) * length * 0.8
		var inner := shoulder + Vector2(cos(a + 0.8) * side, sin(a + 0.8)) * length * 0.4
		_draw_shape(PackedVector2Array([shoulder, shoulder + dir_tip * length, middle, inner]), fill)


# From the front, only the end of the tail peeks out to one side.
func _draw_front_tail(width: float, height: float) -> void:
	var points := PackedVector2Array()
	for i in 9:
		var t := i / 8.0
		var wave := sin(time * 3.0 * _pace() + t * 4.0) * 8.0 * t
		points.append(Vector2(width * 0.3 + t * genome.tail_length * 0.5, height * 0.2 - t * genome.tail_length * 0.25 + wave))
	_draw_tube(points, genome.tail_thickness, 4.0, body_color.darkened(0.1))


func _draw_front_legs(width: float, height: float) -> void:
	if genome.leg_pairs == 0:
		return
	var feet_y := _feet_depth()
	# Back pairs first (darker and closer together), front pair last.
	for pair in range(genome.leg_pairs - 1, -1, -1):
		var spread := width * (0.45 - pair * 0.12)
		var fill := body_color.darkened(0.2 * pair)
		for side in [-1.0, 1.0]:
			var root := Vector2(side * spread, height * 0.5)
			var foot := Vector2(side * spread * 1.1, feet_y)
			if _in_air():
				foot = root + Vector2(side * genome.leg_length * 0.3, genome.leg_length * 0.5)
			if genome.tentacles:
				var points := PackedVector2Array()
				for s in 9:
					var t := s / 8.0
					var wiggle := sin(time * 3.0 + pair + side + t * 4.0) * genome.leg_thickness * t
					points.append(root.lerp(foot, t) + Vector2(wiggle, 0.0))
				_draw_tube(points, genome.leg_thickness, 3.0, fill)
			else:
				var knee := root.lerp(foot, 0.5) + Vector2(side * genome.leg_thickness * 0.4, 0.0)
				_draw_tube(PackedVector2Array([root, knee, foot]), genome.leg_thickness, genome.leg_thickness * 0.8, fill)
				_draw_rotated_ellipse(foot, genome.leg_thickness * 0.7, genome.leg_thickness * 0.4, 0.0, fill)


# Jellyfish and squid tentacles hang down below the body.
func _draw_front_hanging_arms(width: float, height: float) -> void:
	var fill := body_color.lightened(0.15)
	var top := height * 0.1 if genome.body_shape == "bell" else height * 0.5
	for i in genome.arm_count:
		var x := lerpf(-width * 0.7, width * 0.7, (i + 0.5) / genome.arm_count)
		var points := PackedVector2Array()
		for s in 10:
			var t := s / 9.0
			var wiggle := sin(time * 2.0 + i * 0.9 + t * 5.0) * width * 0.12 * t
			points.append(Vector2(x + wiggle, top + t * genome.arm_length * 0.8))
		_draw_tube(points, 6.0, 2.0, fill)


func _draw_front_spikes(width: float, height: float) -> void:
	for i in genome.spikes:
		var x := lerpf(-width * 0.4, width * 0.4, (i + 0.5) / genome.spikes)
		var top := -height * sqrt(maxf(1.0 - pow(x / width, 2), 0.0)) * 0.92
		var tall := genome.get_size() * genome.spike_length * 0.8
		_draw_shape(PackedVector2Array([Vector2(x - width * 0.06, top), Vector2(x, top - tall),
			Vector2(x + width * 0.06, top)]), light_color)


func _draw_front_fuzz(width: float, height: float, breath: float) -> void:
	var layers := 2 if genome.fur else 1
	for layer in layers:
		var color: Color = line_color
		if genome.fur:
			color = body_color.darkened(0.25) if layer == 0 else body_color
		var length := genome.fuzz_length * (0.7 if layer == 1 else 1.0)
		for i in genome.fuzz_count:
			var a := TAU * (i + layer * 0.5) / genome.fuzz_count
			var root := Vector2(cos(a) * width, sin(a) * height) * breath * 0.92
			var tip := root + Vector2.from_angle(a + sin(time * 1.5 + i * 0.3) * 0.25) * length
			draw_line(root, tip, color, 4.0 if genome.fur else 3.0, true)



# --- Shared by both views, so the side and front always match ---

func _eye_draw_size(face_size: float) -> float:
	return minf(genome.eye_size, face_size * 0.45)


# How many eyes fit on the face. Any others grow on stalks.
func _eyes_on_face(face_size: float) -> int:
	if genome.eye_stalks:
		return 0
	var fit := clampi(int(face_size * 1.6 / (_eye_draw_size(face_size) * 2.1)), 1, 4)
	return mini(genome.eye_count, fit)

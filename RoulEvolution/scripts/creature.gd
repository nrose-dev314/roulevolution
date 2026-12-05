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
var can_land := true  # False when there's no ground to land on, like above the clouds.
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
var base_body_color := Color.WHITE  # Before any rainbow shifting.

# Fun extras.
const FLIP_TIME := 0.9
const TONGUE_COLOR := Color("ff7a9c")
const TUSK_COLOR := Color("f5ecd7")
const MUSTACHE_COLOR := Color("4a3426")
var flipping := false
var flip_clock := 0.0
var flip_timer := 5.0
var sleep_timer := 10.0
var sleep_left := 0.0  # Seconds of napping left.
var is_rolling := false
var roll_angle := 0.0
var fur_points: Array[Vector2] = []  # Where fur strands, scales, dots and sparkles sit across the body.
var wheel_angle := 0.0

# Short acts: dance, spin, sneeze, yawn, dig, jet or glide.
const ACTION_TIME := {"dance": 2.4, "spin": 1.2, "sneeze": 1.6, "yawn": 2.0, "dig": 3.0, "jet": 0.9, "glide": 3.0}
const PAUSING_ACTIONS := ["dance", "spin", "sneeze", "yawn", "dig"]
var action := ""
var action_clock := 0.0
var action_timer := 6.0
var dug_across := false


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
	_make_fur()
	base_body_color = body_color
	flipping = false
	flip_timer = rng.randf_range(3.0, 7.0)
	sleep_left = 0.0
	sleep_timer = rng.randf_range(6.0, 12.0)
	is_rolling = false
	action = ""
	action_timer = rng.randf_range(4.0, 9.0)
	modulate.a = 1.0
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
	_update_extras(delta)
	_update_actions(delta)
	if mode == "flyer":
		_update_flight(delta)
	if turning:
		_update_turn(delta)
	elif flipping or sleep_left > 0.0 or action in PAUSING_ACTIONS:
		moving = false
		scale.x = _spin_scale() if action == "spin" else facing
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
	var before := position
	position = position.move_toward(target, genome.move_speed * _speed_factor() * delta)
	if is_rolling:
		roll_angle += position.distance_to(before) / _ball_radius()
	wheel_angle += position.distance_to(before) / _wheel_radius()
	moving = position.distance_to(target) > 1.0
	if not moving:
		_on_arrived()


# How quickly legs, tails and wings move, compared to an average creature.
func _pace() -> float:
	return clampf(genome.move_speed / 40.0, 0.4, 4.0)


func _speed_factor() -> float:
	if is_rolling:
		return 2.2
	if action == "jet":
		return 4.0
	if action == "glide":
		return 1.6
	match mode:
		"drifter":
			return 0.5
		"slither":
			return 0.8
		"swimmer":
			return 1.3
		"flyer":
			return 1.8 if flying else 0.8
	return 1.3 if genome.hopping else 1.0


func _on_arrived() -> void:
	is_rolling = false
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
	if not can_land and (not flying or landing):
		# Nowhere to stand here, so take straight back off.
		flying = true
		landing = false
		target = _random_point()
		return
	flight_timer -= delta
	if flight_timer > 0.0 or landing:
		return
	if flying and genome.leg_pairs > 0 and can_land:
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
	is_rolling = genome.rolling and (mode == "walker" or mode == "slither") and rng.randf() < 0.45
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
	if genome.hopping and moving and _on_ground():
		return -absf(sin(time * 5.0 * _pace())) * genome.get_size() * 0.7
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
	# Babies trail behind as small copies.
	for i in genome.baby_count:
		draw_set_transform(_baby_offset(i), 0.0, Vector2(BABY_SCALE, BABY_SCALE))
		_draw_baby(i, false)
	if genome.twin:
		_draw_twin(false)
	if is_rolling and moving:
		_draw_ball()
		return
	_draw_trail()
	# A backflip spins the body around its own middle while it jumps. Digging
	# squashes the body down into the ground.
	var squash := _dig_squash()
	var lift := _bob() + _flip_lift() + _action_lift() + _feet_depth() * (1.0 - squash)
	draw_set_transform(Vector2(0.0, lift) + _dance_pivot(), _flip_angle() + _action_angle(), Vector2(1.0, maxf(squash, 0.001)))
	if squash > 0.01:
		_draw_side_body()
	draw_set_transform(Vector2(0.0, _bob()), 0.0, Vector2.ONE)
	_draw_action_effects()


const BABY_SCALE := 0.38


func _baby_offset(index: int) -> Vector2:
	var spacing := (genome.torso_length * 2.0 + genome.tail_length * 0.6) * BABY_SCALE + 20.0
	var x := -(genome.torso_length + genome.tail_length * 0.7 + 20.0) - spacing * (index + 0.5)
	var y := genome.get_size() * 0.3 + sin(time * 2.0 + index) * 10.0
	if _on_ground():
		y = _feet_depth() * (1.0 - BABY_SCALE)  # Keeps the babies' feet on the ground too.
	return Vector2(x, y + _bob() * BABY_SCALE)


# Everything in the side view, drawn around the creature's center.
func _draw_side_body() -> void:
	var breath := 1.0 + 0.03 * sin(time * genome.breath_speed)
	var body_scale := breath * _puff_scale()
	var heads: Array[Vector2] = []
	if genome.head_size > 0.0:
		heads = _head_centers()

	# Parts behind the body come first so the body covers their roots.
	_draw_legs()
	if genome.gliding and genome.leg_pairs >= 2:
		_draw_glide_flaps()
	if genome.arm_count > 0:
		_draw_arms_or_tentacles()
	if genome.mantle_fins:
		_draw_mantle_fins()
	if genome.wing_size > 0.0:
		_draw_wing(0.15, true)
	_draw_tail()
	if genome.dorsal_fin:
		_draw_dorsal_fin()
	if genome.sail_height > 0.0:
		_draw_sail()
	_draw_spikes()
	if genome.plates > 0:
		_draw_plates()
	_draw_fuzz(body_scale)
	for head in heads:
		if genome.neck_length > 0.0:
			_draw_tube(PackedVector2Array([_neck_base(), head]), genome.head_size * 0.75, genome.head_size * 0.6, body_color)
	if heads.size() > 1:
		_draw_head(heads[1], true)
		_draw_second_mouth(_side_mouth_at(heads[1]), Vector2.RIGHT, heads[1])

	if genome.hump_count > 0:
		_draw_humps(body_scale)
	if genome.extra_arms:
		_draw_extra_arm(_rot(Vector2(genome.torso_length * 0.15, -genome.torso_height * 0.4)), 1.0, body_color.darkened(0.25))
	_draw_torso(body_scale)
	if genome.shell:
		_draw_shell()
	if genome.snail_shell:
		_draw_conch(Vector2(-genome.torso_length * 0.08, -genome.torso_height * 0.62), genome.torso_height * 1.35,
			genome.torso_height * 1.7, true)
	if genome.moss:
		_draw_moss(Vector2(genome.torso_length, genome.torso_height) * body_scale, true)
	if genome.pouch:
		_draw_pouch(_rot(Vector2(genome.torso_length * 0.15, genome.torso_height * 0.45)), genome.torso_height * 0.6)
	if genome.extra_arms:
		_draw_extra_arm(_rot(Vector2(genome.torso_length * 0.35, -genome.torso_height * 0.25)), 1.0, body_color)
	if genome.flippers:
		_draw_flipper()
	if genome.biped:
		_draw_small_arms()
	if genome.claws:
		_draw_claws()

	if heads.is_empty():
		_draw_face_on_body(body_scale)
	else:
		_draw_head(heads[0], false)
	_draw_face_extras(heads)
	var face_size: float = genome.head_size if not heads.is_empty() else genome.torso_height * 0.6
	var mouth := _side_mouth(heads)
	_draw_mouth_parts(face_size, mouth, Vector2.RIGHT, not heads.is_empty(), heads[0] if not heads.is_empty() else Vector2.INF)
	if genome.wing_size > 0.0:
		_draw_wing(0.0, false)
	_draw_effects(mouth, _side_head_top(heads), face_size, Vector2.RIGHT)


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
	if genome.body_shape == "oval":
		if genome.stripes > 0:
			_draw_stripes(breath)
		_draw_patterns(Vector2(genome.torso_length, genome.torso_height) * breath, true)
		if genome.fur:
			_draw_fur_strands(Vector2.ZERO, genome.torso_length * breath, genome.torso_height * breath, fur_points.size(), Vector2(-0.8, 0.6))
		if genome.sparkle:
			_draw_sparkle(Vector2(genome.torso_length, genome.torso_height) * breath, true)

	var spot_color := line_color.lerp(body_color, 0.55)
	if genome.glow:
		spot_color = extra_color
	for i in spot_offsets.size():
		var offset := Vector2(spot_offsets[i].x * genome.torso_length * 0.85, spot_offsets[i].y * genome.torso_height * 0.75)
		offset *= breath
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
	if genome.wheels:
		var hub := root + Vector2(0.0, length - _wheel_radius())
		_draw_tube(PackedVector2Array([root, hub]), genome.leg_thickness, genome.leg_thickness * 0.8, fill)
		_draw_wheel(hub, _wheel_radius())
		return
	var knee: Vector2
	var foot: Vector2
	if _in_air():
		knee = root + Vector2(-length * 0.2, length * 0.35)
		foot = root + Vector2(-length * 0.7, length * 0.35)
	else:
		var swing := 0.0
		if moving and not genome.hopping:  # Hoppers keep their feet together.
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
	var stinger := _stinger_style()
	if stinger == "scorpion":
		_draw_scorpion_tail(start, -back, -side, wave_speed)
		return
	var points := PackedVector2Array()
	if stinger == "hook":
		# A flyer's stinger tail is stiff, like a wasp's: one slight upward
		# curve that bobs gently as a whole, with no wave running along it.
		var bob := sin(time * 1.5) * 0.06
		for i in 13:
			var t := i / 12.0
			var offset := back * t * genome.tail_length + side * t * t * genome.tail_length * 0.12
			points.append(start + offset.rotated(bob))
	else:
		for i in 13:
			var t := i / 12.0
			var wave := sin(time * wave_speed - t * 5.0) * genome.tail_thickness * 0.8 * t
			points.append(start + back * t * genome.tail_length + side * wave)
	var end_width := genome.tail_thickness * 0.9 if genome.tail_tip == "club" else 4.0
	if stinger == "barb":
		# The tail stops where the barb starts, so none of it can poke out.
		var cut := _barb_cut(points)
		_draw_tube(points.slice(0, cut + 1), genome.tail_thickness, _barb_root_width(points), body_color)
	elif genome.tail_tip == "curl":
		# The curl is part of the same tube, so there's no seam where it starts.
		_draw_tube(_with_curl(points), genome.tail_thickness, 3.0, body_color)
	else:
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
		"stinger":
			if stinger == "barb":
				_draw_barb(points, side)
			else:
				_draw_venom_hook(tip, side, (tip - points[points.size() - 2]).normalized())
		"propeller":
			# Blades spin across the tail, so from the side they stretch and shrink.
			var blade := genome.tail_thickness * 2.0 + 10.0
			var spin := time * 25.0
			for k in 2:
				var reach := cos(spin + k * PI) * blade
				var middle := tip + side * reach * 0.5
				_draw_rotated_ellipse(middle, absf(reach) * 0.5 + 2.0, blade * 0.13, side.angle(), light_color.lerp(extra_color, 0.4))
			draw_circle(tip, blade * 0.16 + 2.0, line_color)
			draw_circle(tip, blade * 0.16, extra_color)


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
	var puff := _puff_scale()
	var length := genome.torso_length * puff
	var height := genome.torso_height * puff
	for i in genome.spikes:
		var x := lerpf(-length * 0.6, length * 0.5, (i + 0.5) / genome.spikes)
		var top := -height * sqrt(maxf(1.0 - pow(x / length, 2), 0.0)) * 0.92
		var half := length * 0.07
		var tall := genome.get_size() * genome.spike_length * (1.0 + (puff - 1.0) * 1.5)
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

	if genome.mane:
		_draw_mane(center + Vector2(-size * 0.2, 0.0), size, 14)
	if genome.gills:
		_draw_gills(center, size, -1.0)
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
	_draw_head_crowns(center, size)

	_draw_rotated_ellipse(center, size * 1.1, size, 0.0, fill)
	if genome.fur:
		_draw_fur_strands(center + Vector2(-size * 0.25, size * 0.1), size * 0.7, size * 0.75, 12, Vector2(-0.8, 0.6))

	match genome.snout:
		"beak":
			_draw_beak(center, size, false)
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

	if genome.nose_horn > 0.0:
		var base := center + Vector2(size * (1.35 if genome.snout == "snout" else 0.95), -size * 0.05)
		_draw_shape(PackedVector2Array([base - Vector2(size * 0.2, 0.0), base + Vector2(size * 0.3, -genome.nose_horn * size),
			base + Vector2(size * 0.18, 0.0)]), light_color.lerp(extra_color, 0.3))
	if genome.hammerhead:
		# The eyes sit out on the end of the hammer.
		_draw_rotated_ellipse(center + Vector2(size * 0.2, -size * 0.5), size * 1.25, size * 0.32, 0.0, fill)
		_draw_all_eyes(center + Vector2(size * 1.0, -size * 0.2), size * 0.7, center + Vector2(size * 0.6, -size * 0.8))
	else:
		_draw_all_eyes(center, size, center + Vector2(0.0, -size * 0.8))


# Generation-1 cells have no separate head, so the face sits on the body.
# The face rides along with the body as it pulses and wobbles, so the smile
# and eyes never slip outside the outline.
func _draw_face_on_body(body_scale: float) -> void:
	var height := genome.torso_height
	var face := _on_body(0.45, 0.0, body_scale)
	# Whether eyes fit on the face or go up on stalks is decided from the body's
	# resting size, so they don't hop back and forth as the body pulses.
	_draw_all_eyes(face, height * 0.8, _rot(Vector2(genome.torso_length * 0.2, -height * 0.9)))
	if genome.body_shape != "bell":  # Jellyfish have no mouth.
		draw_arc(_on_body(0.68, 0.12, body_scale), height * 0.14 * body_scale, deg_to_rad(20), deg_to_rad(110), 10, line_color, 3.0, true)


# A spot on the body, given as a fraction of its length and height, moved by
# the same wobble and pulse as the outline.
func _on_body(x: float, y: float, body_scale: float) -> Vector2:
	var wobble := genome.wobble_amount * sin(genome.wobble_lobes * atan2(y, x) + time * 0.8)
	return _rot(Vector2(x * genome.torso_length, y * genome.torso_height) * (1.0 + wobble) * body_scale)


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
	if genome.googly:
		# Loose pupils rattle around inside the eye.
		var rattle := Vector2(sin(time * 9.0 + center.x * 0.3), cos(time * 7.0 + center.y * 0.3)) * 0.45
		draw_circle(center + rattle * size, size * 0.42 * open, line_color)
		return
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
		_draw_whiskers(center, size, false)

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
	# Babies stand off to the sides, a step behind.
	for i in genome.baby_count:
		draw_set_transform(_front_baby_offset(i), 0.0, Vector2(BABY_SCALE, BABY_SCALE))
		_draw_baby(i, true)
	if genome.twin:
		_draw_twin(true)
	draw_set_transform(Vector2(0.0, _bob()), 0.0, Vector2.ONE)
	_draw_front_body()


func _front_baby_offset(index: int) -> Vector2:
	var side := -1.0 if index % 2 == 0 else 1.0
	var row := float(int(index / 2.0))
	var x := side * (genome.torso_height * 1.05 + genome.get_size() * (0.7 + row * 0.9))
	var y := genome.get_size() * 0.3 + sin(time * 2.0 + index) * 10.0
	if _on_ground():
		y = _feet_depth() * (1.0 - BABY_SCALE)
	return Vector2(x, y - 10.0 + _bob() * BABY_SCALE)


func _draw_front_body() -> void:
	var breath := 1.0 + 0.03 * sin(time * genome.breath_speed)
	# From the front, the body is about as wide as it is deep.
	var width := genome.torso_height * 1.05 * _puff_scale()
	var height := genome.torso_height * _puff_scale()
	var size := genome.get_size()

	# Parts behind the body.
	if genome.wing_size > 0.0:
		_draw_front_wings(width, height)
	if genome.tail_length > 0.0:
		_draw_front_tail(width, height)
	_draw_front_legs(width, height)
	if genome.mantle_fins:
		var flap := sin(time * 4.0) * height * 0.15
		for side in [-1.0, 1.0]:
			_draw_shape(PackedVector2Array([Vector2(side * width * 0.5, -height * 0.55),
				Vector2(side * (width * 1.35), -height * 0.95 + flap), Vector2(side * width * 0.3, -height * 0.9)]),
				body_color.lerp(line_color, 0.25))
	if genome.gliding and genome.leg_pairs >= 2:
		# Skin flaps peek out at the sides between the legs.
		var spread := 1.0 if action == "glide" else 0.0
		for side in [-1.0, 1.0]:
			_draw_shape(PackedVector2Array([Vector2(side * width * 0.85, -height * 0.1),
				Vector2(side * (width * 1.1 + genome.leg_length * 0.3 * spread), height * 0.5),
				Vector2(side * width * 0.5, height * 0.65)]), body_color.darkened(0.1))
	if genome.snail_shell:
		_draw_conch(Vector2(0.0, -height * 0.45), height * 1.1, height * 1.5, false)
	if genome.plates > 0:
		for k in 3:
			var x := (k - 1) * width * 0.12
			var tall := size * (0.55 if k == 1 else 0.38)
			var base := Vector2(x, -height * 0.85)
			var w := width * 0.1
			_draw_shape(PackedVector2Array([base + Vector2(-w, 0.0), base + Vector2(-w * 0.9, -tall * 0.55), base + Vector2(0.0, -tall),
				base + Vector2(w * 0.9, -tall * 0.55), base + Vector2(w, 0.0)]), extra_color.lerp(body_color, 0.5))
	if genome.arm_count > 0:
		_draw_front_hanging_arms(width, height)
	_draw_front_spikes(width, height)
	if genome.sail_height > 0.0:
		_draw_shape(PackedVector2Array([Vector2(-width * 0.05, -height * 0.85),
			Vector2(0.0, -height - size * genome.sail_height), Vector2(width * 0.05, -height * 0.85)]),
			body_color.lerp(extra_color, 0.35))
	if genome.dorsal_fin:
		_draw_shape(PackedVector2Array([Vector2(-width * 0.08, -height * 0.9),
			Vector2(0.0, -height - size * genome.fin_size), Vector2(width * 0.08, -height * 0.9)]),
			body_color.lerp(line_color, 0.3))
	if genome.hump_count > 0:
		_draw_rotated_ellipse(Vector2(0.0, -height * 0.8), width * 0.45, size * genome.hump_size, 0.0, body_color)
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
	if genome.body_shape == "oval":
		if genome.stripes > 0:
			_draw_front_stripes(width * breath, height * breath)
		_draw_patterns(Vector2(width, height) * breath, false)
		if genome.segments > 0:
			# Looking down a long, segmented body, the segments show as rings.
			for ring in [0.45, 0.72]:
				var ring_points := PackedVector2Array()
				for i in 25:
					var angle := TAU * i / 24.0
					ring_points.append(Vector2(cos(angle) * width, sin(angle) * height) * breath * ring)
				draw_polyline(ring_points, Color(line_color, 0.6), 2.5, true)
		if genome.fur:
			_draw_fur_strands(Vector2.ZERO, width * breath, height * breath, fur_points.size(), Vector2(0.0, 1.0))
		if genome.sparkle:
			_draw_sparkle(Vector2(width, height) * breath, false)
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

	if genome.moss:
		_draw_moss(Vector2(width, height), false)
	if genome.pouch:
		_draw_pouch(Vector2(0.0, height * 0.45), height * 0.6)
	if genome.extra_arms:
		for side in [-1.0, 1.0]:
			_draw_extra_arm(Vector2(side * width * 0.7, -height * 0.3), side, body_color)
	if genome.claws:
		_draw_front_claws(width, height)

	if genome.head_size > 0.0:
		if genome.head_count > 1:
			_draw_front_head(second_head, true)
			_draw_second_mouth(second_head + Vector2(0.0, genome.head_size * 0.5), Vector2.ZERO, second_head)
			_draw_front_head(head_center + Vector2(-genome.head_size * 0.5, 0.0), false)
		else:
			_draw_front_head(head_center, false)
	else:
		_draw_front_eyes(Vector2(0.0, -height * 0.24), genome.torso_height * 0.8)  # Resting size, as in the side view.
		if genome.body_shape != "bell":  # Jellyfish have no mouth.
			draw_arc(Vector2(0.0, height * 0.15), height * 0.18, deg_to_rad(20), deg_to_rad(160), 12, line_color, 3.0, true)
		_draw_front_extras(Vector2(0.0, -height * 0.1), height * 0.6)

	var face := Vector2(0.0, -height * 0.1)
	var face_size := height * 0.6
	var mouth := Vector2(0.0, height * 0.3)
	if genome.head_size > 0.0:
		face = head_center + (Vector2(-genome.head_size * 0.5, 0.0) if genome.head_count > 1 else Vector2.ZERO)
		face_size = genome.head_size
		mouth = face + Vector2(0.0, face_size * 0.5)
	_draw_mouth_parts(face_size, mouth, Vector2.ZERO, genome.head_size > 0.0, face)
	_draw_effects(mouth, face + Vector2(face_size * 0.3, -face_size), face_size, Vector2.ZERO)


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
	if genome.mane:
		_draw_mane(center, size, 16)
	if genome.gills:
		_draw_gills(center, size, -1.0)
		_draw_gills(center, size, 1.0)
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

	_draw_front_crowns(center, size)
	_draw_rotated_ellipse(center, size * 1.05, size, 0.0, fill)
	if genome.fur:
		_draw_fur_strands(center + Vector2(0.0, -size * 0.35), size * 0.8, size * 0.4, 10, Vector2(0.0, 1.0))

	match genome.snout:
		"snout":
			_draw_rotated_ellipse(center + Vector2(0.0, size * 0.35), size * 0.5, size * 0.38, 0.0, fill)
			draw_circle(center + Vector2(-size * 0.15, size * 0.35), size * 0.06, line_color)
			draw_circle(center + Vector2(size * 0.15, size * 0.35), size * 0.06, line_color)
		"beak":
			_draw_beak(center, size, true)
		"trunk":
			var trunk := PackedVector2Array()
			for s in 10:
				var t := s / 9.0
				var sway := sin(time * 2.0 + t * 3.0) * size * 0.3 * t
				trunk.append(center + Vector2(sway, size * 0.25 + t * size * 1.8 * genome.trunk_length))
			_draw_tube(trunk, size * 0.45, size * 0.2, fill)
		_:
			draw_arc(center + Vector2(0.0, size * 0.3), size * 0.25, deg_to_rad(20), deg_to_rad(160), 10, line_color, 3.0, true)

	if genome.hammerhead:
		_draw_rotated_ellipse(center + Vector2(0.0, -size * 0.4), size * 2.3, size * 0.32, 0.0, fill)
		var eye := _eye_draw_size(size * 0.7)
		for i in genome.eye_count:
			var side := -1.0 if i % 2 == 0 else 1.0
			var row := float(int(i / 2.0))
			_draw_eye(center + Vector2(side * (size * 2.0 - row * eye * 2.1), -size * 0.4), eye, Vector2.ZERO)
	else:
		_draw_front_eyes(center + Vector2(0.0, -size * 0.3), size)
	if genome.nose_horn > 0.0:
		# The horn sticks out toward the camera, so it's drawn in front of the eyes.
		var base := center + Vector2(0.0, size * 0.22)
		_draw_shape(PackedVector2Array([base + Vector2(-size * 0.17, 0.0), base + Vector2(0.0, -0.5 * genome.nose_horn * size),
			base + Vector2(size * 0.17, 0.0)]), light_color.lerp(extra_color, 0.3))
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
		_draw_whiskers(center, size, true)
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
		var reach := length
		var a := -0.4 + sin(time * flap_speed) * 0.6
		if not _in_air():
			# On the ground, wings fold up beside the back so they never reach the feet.
			a = -1.3 + sin(time * 1.5) * 0.04
			reach = length * 0.75
		var dir_tip := Vector2(cos(a) * side, sin(a))
		if genome.wing_type == "insect":
			_draw_rotated_ellipse(shoulder + dir_tip * reach * 0.5, reach * 0.5, reach * 0.15, dir_tip.angle(), Color(light_color, 0.6))
			continue
		var fill := light_color.lerp(body_color, 0.4)
		if genome.wing_type == "bat":
			fill = line_color.lerp(body_color, 0.5)
		var middle := shoulder + Vector2(cos(a + 0.45) * side, sin(a + 0.45)) * reach * 0.8
		var inner := shoulder + Vector2(cos(a + 0.8) * side, sin(a + 0.8)) * reach * 0.4
		_draw_shape(PackedVector2Array([shoulder, shoulder + dir_tip * reach, middle, inner]), fill)


# From the front, only the end of the tail peeks out to one side.
func _draw_front_tail(width: float, height: float) -> void:
	var stinger := _stinger_style()
	if stinger == "scorpion":
		# From the front, the arched tail rises up behind the body.
		var base := Vector2(width * 0.25, 0.0)
		var top := Vector2(width * 0.05, -height * 1.35 + sin(time * 1.5) * 4.0)
		var thick := maxf(genome.tail_thickness, 7.0)
		for k in 10:
			var t := k / 9.0
			var point := base.lerp(top, t) + Vector2(sin(t * PI) * width * 0.15, 0.0)
			draw_circle(point, thick * (0.75 - 0.25 * t) + 2.5, line_color)
			draw_circle(point, thick * (0.75 - 0.25 * t), body_color.darkened(0.1))
		var bulb := thick * 1.4 + 6.0
		_draw_rotated_ellipse(top, bulb * 0.6, bulb * 0.5, 0.0, STINGER_VENOM)
		_draw_shape(_join([_curve(top + Vector2(-bulb * 0.25, bulb * 0.2), top + Vector2(-bulb * 0.1, bulb * 0.9), top + Vector2(0.0, bulb * 1.2)),
			_curve(top + Vector2(0.0, bulb * 1.2), top + Vector2(bulb * 0.1, bulb * 0.9), top + Vector2(bulb * 0.25, bulb * 0.2))]), STINGER_DARK)
		return
	var points := PackedVector2Array()
	for i in 9:
		var t := i / 8.0
		var wave := sin(time * 3.0 * _pace() + t * 4.0) * 8.0 * t
		if stinger == "hook":
			wave = sin(time * 1.5) * 3.0 * t  # Stiff, like a wasp's tail.
		points.append(Vector2(width * 0.3 + t * genome.tail_length * 0.5, height * 0.2 - t * genome.tail_length * 0.25 + wave))
	var fill := body_color.darkened(0.1)
	var end_width := genome.tail_thickness * 0.9 if genome.tail_tip == "club" else 4.0
	if stinger == "barb":
		var cut := _barb_cut(points)
		_draw_tube(points.slice(0, cut + 1), genome.tail_thickness, _barb_root_width(points), fill)
	elif genome.tail_tip == "curl":
		_draw_tube(_with_curl(points, -1.0), genome.tail_thickness, 3.0, fill)
	else:
		_draw_tube(points, genome.tail_thickness, end_width, fill)

	# The same tail tip as the side view, pointing the way the tail goes.
	var tip := points[points.size() - 1]
	var out := (tip - points[points.size() - 2]).normalized()
	var across := out.rotated(PI / 2.0)
	var size := genome.tail_thickness * 1.6
	match genome.tail_tip:
		"fluke":
			_draw_shape(PackedVector2Array([tip, tip + out * size + across * size, tip + out * size * 0.4, tip + out * size - across * size]), fill)
		"fan":
			for k in 5:
				var direction := out.rotated((k - 2) * 0.3)
				_draw_rotated_ellipse(tip + direction * size, size, size * 0.3, direction.angle(), light_color.lerp(body_color, 0.4))
		"club":
			draw_circle(tip, genome.tail_thickness * 0.9 + 2.0, line_color)
			draw_circle(tip, genome.tail_thickness * 0.9, body_color.darkened(0.15))
		"tuft":
			for k in 5:
				draw_line(tip, tip + out.rotated((k - 2) * 0.35) * size, line_color, 3.0, true)
		"stinger":
			if stinger == "barb":
				_draw_barb(points, Vector2(0.0, -1.0))
			else:
				_draw_venom_hook(tip, Vector2(0.0, -1.0), out)
		"propeller":
			var blade := genome.tail_thickness * 2.0 + 10.0
			for k in 2:
				var reach := cos(time * 25.0 + k * PI) * blade
				_draw_rotated_ellipse(tip + across * reach * 0.5, absf(reach) * 0.5 + 2.0, blade * 0.13, across.angle(), light_color.lerp(extra_color, 0.4))
			draw_circle(tip, blade * 0.16 + 2.0, line_color)
			draw_circle(tip, blade * 0.16, extra_color)


func _draw_front_legs(width: float, height: float) -> void:
	if genome.leg_pairs == 0:
		return
	var feet_y := _feet_depth()
	# Back pairs first (darker and closer together), front pair last.
	for pair in range(mini(genome.leg_pairs, 4) - 1, -1, -1):
		var spread := width * (0.45 - pair * 0.12)
		var fill := body_color.darkened(0.2 * pair)
		for side in [-1.0, 1.0]:
			var root := Vector2(side * spread, height * 0.5)
			var foot := Vector2(side * spread * 1.1, feet_y)
			if genome.wheels and not genome.tentacles:
				var hub := Vector2(foot.x, feet_y - _wheel_radius())
				_draw_tube(PackedVector2Array([root, hub]), genome.leg_thickness, genome.leg_thickness * 0.8, fill)
				_draw_rotated_ellipse(hub, _wheel_radius() * 0.4, _wheel_radius(), 0.0, Color("3d3d46"))
				continue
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
		var tall := genome.get_size() * genome.spike_length * 0.8 * (1.0 + (_puff_scale() - 1.0) * 1.5)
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


# --- Claws, antlers, back sail, neck frill, crest and puffing up ---

# Puffs up like a pufferfish every so often, then slowly deflates.
func _puff_scale() -> float:
	if not genome.inflates:
		return 1.0
	var puff := clampf(sin(time * 0.45) * 2.5 - 1.5, 0.0, 1.0)
	return 1.0 + puff * 0.55


func _claw_color() -> Color:
	return body_color.lerp(extra_color, 0.45)


# A pincer that slowly opens and closes.
func _draw_pincer(hand: Vector2, angle: float, size: float) -> void:
	var open := 0.2 + 0.3 * (0.5 + 0.5 * sin(time * 3.0))
	for side in [-1.0, 1.0]:
		var a: float = angle + open * side
		var tip := hand + Vector2.from_angle(a) * size
		var heel := hand + Vector2.from_angle(a + side * PI / 2.0) * size * 0.22
		var inner := hand + Vector2.from_angle(a) * size * 0.4 - Vector2.from_angle(a + side * PI / 2.0) * size * 0.05
		_draw_shape(PackedVector2Array([heel, tip, inner, hand]), _claw_color())


# A claw arm reaching forward from the front of the body.
func _draw_claws() -> void:
	var size := genome.get_size() * genome.claw_size
	var shoulder := _rot(Vector2(genome.torso_length * 0.6, genome.torso_height * 0.35))
	var reach := sin(time * 1.5) * size * 0.1
	var elbow := shoulder + Vector2(size * 0.45 + reach, size * 0.35)
	var hand := elbow + Vector2(size * 0.45, -size * 0.1)
	_draw_tube(PackedVector2Array([shoulder, elbow, hand]), size * 0.22, size * 0.18, _claw_color())
	_draw_pincer(hand, -0.1, size * 0.75)


func _draw_front_claws(width: float, height: float) -> void:
	var size := genome.get_size() * genome.claw_size
	for side in [-1.0, 1.0]:
		var shoulder := Vector2(side * width * 0.7, height * 0.3)
		var elbow := shoulder + Vector2(side * size * 0.45, size * 0.3)
		var hand := elbow + Vector2(side * size * 0.1, -size * 0.45)
		_draw_tube(PackedVector2Array([shoulder, elbow, hand]), size * 0.22, size * 0.18, _claw_color())
		_draw_pincer(hand, -PI / 2.0, size * 0.7)


# A tall, rippling sail along the back, like a Dimetrodon.
func _draw_sail() -> void:
	var length := genome.torso_length
	var height := genome.torso_height
	var tall := genome.get_size() * genome.sail_height
	var base := PackedVector2Array()
	var tops := PackedVector2Array()
	for i in 11:
		var t := i / 10.0
		var x := lerpf(-length * 0.6, length * 0.45, t)
		var top_y := -height * sqrt(maxf(1.0 - pow(x / length, 2), 0.0)) * 0.85
		var ripple := 1.0 + 0.06 * sin(time * 2.0 + t * 6.0)
		base.append(_rot(Vector2(x, top_y)))
		tops.append(_rot(Vector2(x, top_y - sin(t * PI) * tall * ripple)))
	var points := base.duplicate()
	for i in range(tops.size() - 1, -1, -1):
		points.append(tops[i])
	_draw_shape(points, body_color.lerp(extra_color, 0.35))
	for i in range(1, 10, 2):
		draw_line(base[i], tops[i], line_color, 2.0, true)


# How open the neck frill is: mostly folded, popping open now and then.
func _frill_open() -> float:
	return clampf(sin(time * 0.6 + 1.0) * 3.0 - 1.5, 0.0, 1.0)


# Frill, antlers and crest, drawn behind the head in the side view.
func _draw_head_crowns(center: Vector2, size: float) -> void:
	if genome.frill_size > 0.0:
		var radius := size * (0.7 + genome.frill_size * _frill_open())
		var points := PackedVector2Array([center])
		for i in 13:
			var a := PI * 0.5 + PI * i / 12.0
			points.append(center + Vector2.from_angle(a) * radius * (1.0 + 0.08 * (i % 2)))
		_draw_shape(points, extra_color.lerp(body_color, 0.35))
		for i in range(1, 12, 2):
			draw_line(center, center + Vector2.from_angle(PI * 0.5 + PI * i / 12.0) * radius, line_color, 2.0, true)

	if genome.antler_size > 0.0:
		var reach := size * genome.antler_size
		for is_far in [true, false]:
			var base := center + Vector2(-size * (0.35 if is_far else 0.1), -size * 0.8)
			var color: Color = ANTLER_COLOR.darkened(0.25) if is_far else ANTLER_COLOR
			var middle := base + Vector2(-reach * 0.25, -reach * 0.6)
			var end := base + Vector2(-reach * 0.7, -reach * 1.0)
			_draw_tube(PackedVector2Array([base, middle, end]), size * 0.16, size * 0.1, color)
			_draw_tube(PackedVector2Array([middle, middle + Vector2(reach * 0.15, -reach * 0.4)]), size * 0.12, size * 0.08, color)
			var upper := middle.lerp(end, 0.6)
			_draw_tube(PackedVector2Array([upper, upper + Vector2(reach * 0.05, -reach * 0.35)]), size * 0.1, size * 0.07, color)

	if genome.crest_size > 0.0:
		var tall := size * genome.crest_size
		if genome.crest_type == "feather":
			for k in 4:
				var a := -PI / 2.0 - 0.15 - k * 0.3 + sin(time * 2.0 + k) * 0.05
				var root := center + Vector2(size * 0.1 - k * size * 0.15, -size * 0.85)
				_draw_rotated_ellipse(root + Vector2.from_angle(a) * tall * 0.5, tall * 0.5, tall * 0.13, a, extra_color)
		else:
			for k in 5:
				var x := size * (0.4 - k * 0.3)
				var base_y := -size * sqrt(maxf(1.0 - pow(x / (size * 1.1), 2), 0.0)) * 0.9
				var base := center + Vector2(x, base_y)
				_draw_shape(PackedVector2Array([base + Vector2(-size * 0.12, 0.0),
					base + Vector2(-size * 0.25, -tall * (1.0 - k * 0.12)), base + Vector2(size * 0.12, 0.0)]), extra_color)


const ANTLER_COLOR := Color("d9bf8f")


# Frill, antlers and crest, seen from the front.
func _draw_front_crowns(center: Vector2, size: float) -> void:
	if genome.frill_size > 0.0:
		var radius := size * (0.7 + genome.frill_size * _frill_open())
		var points := PackedVector2Array()
		for i in 24:
			var a := TAU * i / 24.0
			points.append(center + Vector2.from_angle(a) * radius * (1.0 + 0.08 * (i % 2)))
		_draw_shape(points, extra_color.lerp(body_color, 0.35))
		for i in 12:
			draw_line(center, center + Vector2.from_angle(TAU * i / 12.0) * radius, line_color, 2.0, true)

	if genome.antler_size > 0.0:
		var reach := size * genome.antler_size
		for side in [-1.0, 1.0]:
			var base := center + Vector2(side * size * 0.45, -size * 0.75)
			var middle := base + Vector2(side * reach * 0.4, -reach * 0.6)
			var end := base + Vector2(side * reach * 0.9, -reach * 0.9)
			_draw_tube(PackedVector2Array([base, middle, end]), size * 0.16, size * 0.1, ANTLER_COLOR)
			_draw_tube(PackedVector2Array([middle, middle + Vector2(-side * reach * 0.1, -reach * 0.4)]), size * 0.12, size * 0.08, ANTLER_COLOR)

	if genome.crest_size > 0.0:
		var tall := size * genome.crest_size
		if genome.crest_type == "feather":
			for k in 4:
				var a := -PI / 2.0 + (k - 1.5) * 0.3 + sin(time * 2.0 + k) * 0.05
				var root := center + Vector2(0.0, -size * 0.85)
				_draw_rotated_ellipse(root + Vector2.from_angle(a) * tall * 0.5, tall * 0.5, tall * 0.13, a, extra_color)
		else:
			for k in 3:
				var base := center + Vector2((k - 1) * size * 0.12, -size * 0.85)
				_draw_shape(PackedVector2Array([base + Vector2(-size * 0.08, 0.0), base + Vector2(0.0, -tall * (1.0 - absf(k - 1) * 0.2)),
					base + Vector2(size * 0.08, 0.0)]), extra_color)


# --- Fur, stripes, humps, tusks, mane, gills and other fun extras ---

func _update_extras(delta: float) -> void:
	if genome.rainbow:
		var hue := fposmod(base_body_color.h + time * 0.07, 1.0)
		body_color = Color.from_hsv(hue, maxf(base_body_color.s, 0.45), maxf(base_body_color.v, 0.8))
	modulate.a = 1.0
	if genome.camouflage:
		# Fades nearly invisible for a few seconds, then shows itself again.
		modulate.a = 1.0 - 0.88 * clampf(sin(time * 0.35 + 1.0) * 3.0 - 2.0, 0.0, 1.0)
	if genome.backflips and not turning:
		if flipping:
			flip_clock += delta
			if flip_clock >= FLIP_TIME:
				flipping = false
				flip_timer = rng.randf_range(5.0, 10.0)
		elif sleep_left <= 0.0 and action == "" and not (is_rolling and moving):
			flip_timer -= delta
			if flip_timer <= 0.0:
				flipping = true
				flip_clock = 0.0
	if genome.sleepy:
		if sleep_left > 0.0:
			sleep_left -= delta
			blink_amount = 1.0
		elif not turning and not flipping and action == "":
			sleep_timer -= delta
			if sleep_timer <= 0.0:
				sleep_left = rng.randf_range(4.0, 7.0)
				sleep_timer = rng.randf_range(10.0, 16.0)


func _flip_progress() -> float:
	return smoothstep(0.0, 1.0, flip_clock / FLIP_TIME) if flipping else 0.0


func _flip_angle() -> float:
	return -TAU * _flip_progress()


func _flip_lift() -> float:
	return -sin(PI * _flip_progress()) * genome.get_size() * 1.3


# Fur strands spread evenly over the body, not just around the edge.
func _make_fur() -> void:
	fur_points.clear()
	if not (genome.fur or genome.scales or genome.polka_dots or genome.sparkle):
		return
	var count := Settings.amount(70)  # Also used for scales, polka dots and sparkles.
	for i in count:
		# A sunflower pattern spreads points evenly across a circle.
		var r := sqrt((i + 0.5) / count) * 0.88
		var a := i * 2.39996
		fur_points.append(Vector2(cos(a), sin(a)) * r + Vector2(rng.randf_range(-0.04, 0.04), rng.randf_range(-0.04, 0.04)))


# Short strands combed in one direction, drawn over an oval area.
func _draw_fur_strands(center: Vector2, radius_x: float, radius_y: float, count: int, flow: Vector2) -> void:
	var dark := body_color.darkened(0.22)
	var light := body_color.lightened(0.12)
	var length := clampf(genome.fuzz_length * 0.55, 5.0, minf(radius_x, radius_y) * 0.4)
	for i in mini(count, fur_points.size()):
		var spot := fur_points[i]
		var root := center + Vector2(spot.x * radius_x, spot.y * radius_y)
		if center == Vector2.ZERO and flow.x != 0.0:
			root = _rot(root)
		var sway := sin(time * 1.5 + i * 0.7) * 0.2
		var direction := flow.normalized().rotated(sway + genome.tilt * signf(flow.x))
		draw_line(root, root + direction * length, dark, 3.0, true)
		draw_line(root + Vector2(2.0, -1.0), root + Vector2(2.0, -1.0) + direction * length * 0.7, light, 2.0, true)


func _draw_stripes(breath: float) -> void:
	var length := genome.torso_length
	var height := genome.torso_height
	var color := line_color.lerp(body_color, 0.35)
	for i in genome.stripes:
		var x := lerpf(-0.72, 0.55, (i + 0.5) / genome.stripes)
		var half := sqrt(maxf(1.0 - x * x, 0.0)) * 0.86
		var points := PackedVector2Array()
		for k in 7:
			var t := lerpf(-1.0, 1.0, k / 6.0)
			var bend := (1.0 - t * t) * 0.08  # Curves a little, as if wrapping around.
			points.append(_rot(Vector2((x + bend) * length, t * half * height) * breath))
		draw_polyline(points, color, maxf(length * 0.08, 4.0), true)


func _draw_front_stripes(width: float, height: float) -> void:
	var color := line_color.lerp(body_color, 0.35)
	var count := mini(genome.stripes, 4)
	for i in count:
		var x := lerpf(-0.6, 0.6, (i + 0.5) / count)
		var half := sqrt(maxf(1.0 - x * x, 0.0)) * 0.86
		var points := PackedVector2Array()
		for k in 7:
			var t := lerpf(-1.0, 1.0, k / 6.0)
			points.append(Vector2(x * width * (1.0 + (1.0 - t * t) * 0.12), t * half * height))
		draw_polyline(points, color, maxf(width * 0.1, 4.0), true)


func _draw_humps(breath: float) -> void:
	var length := genome.torso_length
	var height := genome.torso_height
	var tall := genome.get_size() * genome.hump_size
	for k in genome.hump_count:
		var x: float = -0.05 if genome.hump_count == 1 else lerpf(-0.35, 0.25, float(k))
		var top_y := -height * sqrt(maxf(1.0 - x * x, 0.0)) * 0.75
		_draw_rotated_ellipse(_rot(Vector2(x * length, top_y) * breath), length * 0.32, tall, genome.tilt, body_color)


func _draw_mane(center: Vector2, size: float, tufts: int) -> void:
	var color := body_color.darkened(0.3).lerp(extra_color, 0.3)
	for i in tufts:
		var a := TAU * i / tufts + sin(time * 1.5 + i) * 0.05
		_draw_rotated_ellipse(center + Vector2.from_angle(a) * size * 1.05, size * 0.5, size * 0.28, a, color)


# Feathery axolotl gills. Side -1 points back (or left, from the front), 1 points right.
func _draw_gills(center: Vector2, size: float, side: float) -> void:
	var color := extra_color.lerp(Color("ff6f91"), 0.5)
	var root := center + Vector2(side * size * 0.75, size * 0.1)
	var base: float = 0.0 if side > 0.0 else PI
	for k in 3:
		var a := base + (k - 1) * 0.55 + sin(time * 2.0 + k) * 0.08
		var tip := root + Vector2.from_angle(a) * size * 0.9
		draw_line(root, tip, line_color, size * 0.16 + 3.0, true)
		draw_line(root, tip, color, size * 0.16, true)
		for f in 3:
			var point := root.lerp(tip, 0.4 + f * 0.22)
			var across := Vector2.from_angle(a + PI / 2.0) * size * 0.18
			draw_line(point - across, point + across, color, 3.0, true)


# Where the mouth is in the side view, for tongues, fire, bubbles and songs.
# Each baby runs a little ahead or behind in time, so its tongue, blinks,
# songs and wiggles don't happen in sync with its parent's.
func _draw_baby(index: int, front: bool) -> void:
	var real_time := time
	time += 1.7 + index * 2.3
	if front:
		_draw_front_body()
	else:
		_draw_side_body()
	time = real_time


# The second head's tongue, fangs and other mouth parts, on their own timing.
func _draw_second_mouth(mouth: Vector2, forward: Vector2, face: Vector2) -> void:
	var real_time := time
	time += 2.1
	_draw_mouth_parts(genome.head_size, mouth, forward, true, face)
	time = real_time


func _side_mouth(heads: Array[Vector2]) -> Vector2:
	if heads.is_empty():
		return _rot(Vector2(genome.torso_length * 0.85, genome.torso_height * 0.28))
	return _side_mouth_at(heads[0])


func _side_mouth_at(head: Vector2) -> Vector2:
	var size := genome.head_size
	match genome.snout:
		"snout":
			return head + Vector2(size * 1.25, size * 0.5)
		"beak":
			match genome.beak_style:
				"hooked":
					return head + Vector2(size * 1.8, size * 0.32)
				"long":
					return head + Vector2(size * 2.9, size * 0.17)
				"duck":
					return head + Vector2(size * 2.1, size * 0.2)
			return head + Vector2(size * 1.8, size * 0.2)
		"trunk":
			return head + Vector2(size * 0.7, size * 0.6)
	return head + Vector2(size * 0.85, size * 0.5)


func _side_head_top(heads: Array[Vector2]) -> Vector2:
	if heads.is_empty():
		return _rot(Vector2(genome.torso_length * 0.5, -genome.torso_height * 0.9))
	return heads[0] + Vector2(genome.head_size * 0.3, -genome.head_size)


func _tongue_out() -> float:
	return clampf(sin(time * 0.9) * 4.0 - 3.0, 0.0, 1.0)


# Tongue, tusks, fangs and mustache. "forward" is RIGHT in the side view, ZERO from the front.
func _draw_mouth_parts(size: float, mouth: Vector2, forward: Vector2, has_head: bool, face: Vector2 = Vector2.INF) -> void:
	var front := forward == Vector2.ZERO
	var inside := Color("3a1a22")
	var yawn := _yawn_amount()
	if yawn > 0.02:
		_draw_rotated_ellipse(mouth + Vector2(0.0, size * 0.1 * yawn), size * (0.25 + 0.15 * yawn), size * 0.45 * yawn + 2.0, 0.0, inside)
	elif genome.big_mouth:
		var chomp := 0.5 + 0.5 * sin(time * 4.0)
		var gap := size * (0.08 + 0.3 * chomp)
		if front:
			_draw_rotated_ellipse(mouth, size * 0.55, gap, 0.0, inside)
			for k in 4:
				var x := mouth.x + lerpf(-0.35, 0.35, k / 3.0) * size
				draw_colored_polygon(PackedVector2Array([Vector2(x - size * 0.06, mouth.y - gap * 0.9),
					Vector2(x, mouth.y - gap * 0.9 + size * 0.12), Vector2(x + size * 0.06, mouth.y - gap * 0.9)]), Color.WHITE)
		else:
			# Fit the mouth inside the head (or body), so it never sticks out past the face.
			var c := face
			var rx := size * 1.1
			var ry := size
			if not has_head or face == Vector2.INF:
				c = _rot(Vector2.ZERO)
				rx = genome.torso_length
				ry = genome.torso_height
			var y_mid := clampf(mouth.y - c.y, -ry * 0.1, ry * 0.5)
			var upper_y := y_mid - gap * 0.6
			var lower_y := minf(y_mid + gap, ry * 0.85)
			var corner := Vector2(_edge_x(c, rx, ry, y_mid) - size * 0.75, c.y + y_mid)
			var upper := Vector2(_edge_x(c, rx, ry, upper_y), c.y + upper_y)
			var lower := Vector2(_edge_x(c, rx, ry, lower_y), c.y + lower_y)
			_draw_shape(PackedVector2Array([corner, upper, lower]), inside)
			for k in 3:
				var point := corner.lerp(upper, 0.35 + k * 0.22)
				draw_colored_polygon(PackedVector2Array([point - Vector2(size * 0.06, 0.0), point + Vector2(0.0, size * 0.12),
					point + Vector2(size * 0.06, 0.0)]), Color.WHITE)
	if genome.tongue:
		var out := _tongue_out()
		if out > 0.02:
			var wiggle := sin(time * 14.0) * size * 0.06 * out
			var tip: Vector2 = mouth + (Vector2(wiggle, size * 1.8 * out) if front else Vector2(size * 2.2 * out, size * 0.25 * out + wiggle))
			var middle: Vector2 = mouth.lerp(tip, 0.5) + (Vector2.ZERO if front else Vector2(0.0, size * 0.15 * out))
			_draw_tube(PackedVector2Array([mouth, middle, tip]), size * 0.16, size * 0.22, TONGUE_COLOR)
	if genome.tusk_size > 0.0 and has_head:
		_draw_tusks(size, mouth, front, face)
	if genome.fangs:
		var xs: Array = [-size * 0.2, size * 0.2] if front else [-size * 0.12, -size * 0.4]
		for x in xs:
			_draw_shape(PackedVector2Array([mouth + Vector2(x - size * 0.08, -size * 0.05),
				mouth + Vector2(x, size * 0.3), mouth + Vector2(x + size * 0.08, -size * 0.05)]), Color.WHITE)
	if genome.mustache:
		var sides: Array = [-1.0, 1.0] if front else [-1.0]
		var middle := mouth + Vector2(0.0 if front else -size * 0.1, -size * 0.15)
		for side in sides:
			var curl := PackedVector2Array()
			for point in [Vector2(-0.15, 0.0), Vector2(0.0, 0.0), Vector2(0.3, 0.12), Vector2(0.55, 0.02),
					Vector2(0.6, -0.18), Vector2(0.45, -0.25)]:
				curl.append(middle + Vector2(point.x * side, point.y) * size)
			_draw_tube(curl, size * 0.22, size * 0.07, MUSTACHE_COLOR)


func _draw_effects(mouth: Vector2, top: Vector2, size: float, forward: Vector2) -> void:
	var awake := sleep_left <= 0.0
	if genome.breath == "bubbles" and genome.habitat != "land":
		_draw_bubbles(mouth, size)  # Only underwater; the trait goes quiet on land.
	elif genome.breath == "fire" and awake:
		_draw_fire(mouth, size, forward)
	if genome.singing and awake:
		_draw_notes(mouth, size)
	if genome.sleepy and not awake:
		_draw_zs(top, size)


func _draw_bubbles(mouth: Vector2, size: float) -> void:
	for k in 6:
		var phase := fposmod(time * 0.5 + k / 6.0, 1.0)
		var born := time - phase / 0.5
		if sin(born * 0.4 + 2.0) < 0.2:
			continue  # Only blows bubbles in bursts.
		var point := mouth + Vector2(phase * size * 0.8 + sin(phase * 8.0 + k) * size * 0.15, -phase * size * 2.5)
		var radius := size * (0.1 + 0.12 * phase)
		var fade := 1.0 - phase
		draw_arc(point, radius, 0.0, TAU, 16, Color(light_color, 0.9 * fade), 2.0, true)
		draw_circle(point + Vector2(-radius * 0.35, -radius * 0.35), radius * 0.2, Color(1.0, 1.0, 1.0, 0.8 * fade))


func _draw_fire(mouth: Vector2, size: float, forward: Vector2) -> void:
	var strength := clampf(sin(time * 0.4 + 2.0) * 3.0 - 1.5, 0.0, 1.0)
	if strength <= 0.0:
		return
	for k in range(9, -1, -1):
		var t := k / 9.0
		var flicker := sin(time * 25.0 + k * 1.3) * size * 0.06 * t
		var point := mouth + forward * t * size * 3.0 * strength + Vector2(flicker, -t * size * 0.25)
		if forward == Vector2.ZERO:
			point = mouth + Vector2(flicker, t * size * 0.3)
		var radius := size * (0.1 + t * 0.45) * strength
		var color := Color("ffe066").lerp(Color("ff5a36"), t)
		draw_circle(point, radius, Color(color, 0.85 - t * 0.35))


func _draw_notes(mouth: Vector2, size: float) -> void:
	for k in 3:
		var phase := fposmod(time * 0.45 + k / 3.0, 1.0)
		var born := time - phase / 0.45
		if sin(born * 0.3) < 0.1:
			continue  # Sings for a while, then rests.
		var point := mouth + Vector2(size * 0.3 + phase * size * 0.9, -size * 0.3 - phase * size * 1.8)
		var radius := size * 0.13
		var color := Color(line_color, 1.0 - phase)
		var stem_top := point + Vector2(radius * 0.9, -radius * 3.2)
		draw_circle(point, radius, color)
		draw_line(point + Vector2(radius * 0.9, 0.0), stem_top, color, 2.5, true)
		draw_line(stem_top, stem_top + Vector2(radius * 1.1, radius * 0.9), color, 2.5, true)


func _draw_zs(top: Vector2, size: float) -> void:
	var flip := 1.0 if scale.x >= 0.0 else -1.0  # Keeps the Zs readable when facing left.
	for k in 3:
		var phase := fposmod(time * 0.5 + k / 3.0, 1.0)
		var point := top + Vector2(phase * size * 0.7, -phase * size * 1.5)
		var w := size * (0.1 + 0.14 * phase)
		var z := PackedVector2Array([point + Vector2(-w * flip, -w), point + Vector2(w * flip, -w),
			point + Vector2(-w * flip, w), point + Vector2(w * flip, w)])
		draw_polyline(z, Color(line_color, 1.0 - phase), 5.0, true)
		draw_polyline(z, Color(1.0, 1.0, 1.0, 1.0 - phase), 2.5, true)


func _ball_radius() -> float:
	return genome.torso_height * 1.15


# Curled up into a ball, rolling along the ground.
func _draw_ball() -> void:
	var radius := _ball_radius()
	draw_set_transform(Vector2(0.0, _feet_depth() - radius), roll_angle, Vector2.ONE)
	draw_circle(Vector2.ZERO, radius + 2.0, line_color)
	draw_circle(Vector2.ZERO, radius, body_color)
	for i in genome.spikes:
		var a := TAU * i / genome.spikes
		var tall := genome.get_size() * genome.spike_length * 0.6
		_draw_shape(PackedVector2Array([Vector2.from_angle(a - 0.12) * radius, Vector2.from_angle(a) * (radius + tall),
			Vector2.from_angle(a + 0.12) * radius]), light_color)
	if genome.stripes > 0:
		for i in 3:
			var across := Vector2.from_angle(i * PI / 3.0) * radius * 0.95
			draw_line(-across, across, line_color.lerp(body_color, 0.35), radius * 0.15, true)
	var curl := PackedVector2Array()
	for k in 30:
		var t := k / 29.0
		curl.append(Vector2.from_angle(t * TAU * 1.6) * radius * (0.15 + 0.75 * t))
	draw_polyline(curl, line_color.lerp(body_color, 0.3), 3.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)



# --- Acts: dance, spin, sneeze, yawn, dig, jet and glide ---

func _action_choices() -> Array[String]:
	var choices: Array[String] = []
	if genome.dancing:
		choices.append("dance")
	if genome.spinning:
		choices.append("spin")
	if genome.sneezing:
		choices.append("sneeze")
	if genome.yawning:
		choices.append("yawn")
	if genome.digging and _on_ground():
		choices.append("dig")
	if genome.jetting and not _on_ground() and mode != "flyer":
		choices.append("jet")
	if genome.gliding and _on_ground() and genome.leg_pairs >= 2:
		choices.append("glide")
	return choices


func _update_actions(delta: float) -> void:
	if action != "":
		action_clock += delta
		match action:
			"sneeze":
				if action_clock > 0.6 and action_clock < 1.2:
					blink_amount = 1.0
				if action_clock > 0.9 and action_clock < 1.4:  # Knocked backward.
					position.x = clampf(position.x - facing * 140.0 * delta, play_area.position.x, play_area.end.x)
			"yawn":
				if _yawn_amount() > 0.5:
					blink_amount = 1.0
			"dig":
				if action_clock >= 1.0 and not dug_across:
					dug_across = true  # Tunnels over and pops up somewhere else.
					position.x = _random_x()
					_pick_target()
		if action_clock >= ACTION_TIME[action]:
			action = ""
			action_timer = rng.randf_range(6.0, 12.0)
		return
	var choices := _action_choices()
	if choices.is_empty() or turning or flipping or sleep_left > 0.0 or (is_rolling and moving):
		return
	action_timer -= delta
	if action_timer > 0.0:
		return
	action = choices[rng.randi_range(0, choices.size() - 1)]
	action_clock = 0.0
	dug_across = false
	if action == "jet" or action == "glide":
		var ahead := clampf(position.x + facing * 400.0, play_area.position.x, play_area.end.x)
		if absf(ahead - position.x) < 80.0:
			action = ""  # Too close to the edge to dart forward.
			action_timer = 2.0
			return
		target = Vector2(ahead, position.y)


func _action_lift() -> float:
	match action:
		"dance":
			return 0.0  # The dance rocks on its feet instead; see _dance_rock.
		"glide":
			# A quick leap up, then a long slow glide down.
			var p: float = action_clock / ACTION_TIME["glide"]
			var height := genome.get_size() * 2.5
			return -height * (p / 0.2 if p < 0.2 else 1.0 - (p - 0.2) / 0.8)
	return 0.0


func _action_angle() -> float:
	match action:
		"dance":
			return _dance_rock().x
		"sneeze":
			# Leans back... back... then ACHOO forward.
			if action_clock < 0.9:
				return -0.3 * action_clock / 0.9
			if action_clock < 1.1:
				return lerpf(-0.3, 0.25, (action_clock - 0.9) / 0.2)
			return 0.25 * clampf(1.0 - (action_clock - 1.1) / 0.5, 0.0, 1.0)
		"glide":
			return 0.08
	return 0.0


# 1 = standing tall, 0 = fully underground.
func _dig_squash() -> float:
	if action != "dig":
		return 1.0
	if action_clock < 1.0:
		return 1.0 - action_clock
	if action_clock < 2.0:
		return 0.0
	return clampf(action_clock - 2.0, 0.0, 1.0)


# Spins like a top: three full turns that end facing the same way.
func _spin_scale() -> float:
	return cos(action_clock / ACTION_TIME["spin"] * TAU * 3.0) * facing


func _yawn_amount() -> float:
	return sin(PI * action_clock / ACTION_TIME["yawn"]) if action == "yawn" else 0.0


# Sneeze spray, dirt from digging and ink from jetting.
func _draw_action_effects() -> void:
	var size := genome.get_size()
	match action:
		"sneeze":
			if action_clock > 0.9:
				var heads: Array[Vector2] = []
				if genome.head_size > 0.0:
					heads = _head_centers()
				var mouth := _side_mouth(heads)
				var burst := clampf((action_clock - 0.9) / 0.7, 0.0, 1.0)
				for k in 6:
					var point := mouth + Vector2.from_angle(-0.35 + k * 0.14) * size * (0.3 + burst * 1.4)
					draw_circle(point, size * (0.06 + 0.08 * burst), Color(light_color, 0.9 * (1.0 - burst)))
		"dig":
			var amount := clampf(sin(PI * action_clock / ACTION_TIME["dig"]) * 1.5, 0.0, 1.0)
			var ground := Vector2(0.0, _feet_depth())
			var dirt := Color("7a5434")
			_draw_rotated_ellipse(ground, genome.torso_length * 0.8 * amount + 4.0, size * 0.3 * amount + 2.0, 0.0, dirt)
			for k in 5:
				var phase := fposmod(action_clock * 1.5 + k / 5.0, 1.0)
				var clod := ground + Vector2((k - 2) * size * 0.35 * phase * 2.0, -sin(phase * PI) * size * 1.2)
				draw_circle(clod, size * 0.06 * amount + 1.0, dirt.darkened(0.2))
		"jet":
			var fade: float = 1.0 - action_clock / ACTION_TIME["jet"]
			for k in 5:
				var point := Vector2(-genome.torso_length - k * size * 0.6, sin(k * 1.7) * size * 0.2)
				draw_circle(point, size * (0.25 + 0.08 * k) * fade, Color(line_color.darkened(0.5), 0.5 * fade))


# Snails leave a shiny trail behind them on land.
func _draw_trail() -> void:
	if not (genome.snail_shell and genome.habitat == "land" and _on_ground()):
		return
	var y := _feet_depth() - 2.0
	var start := -genome.torso_length * 0.7
	for k in 8:
		var x := start - k * 25.0
		draw_line(Vector2(x, y), Vector2(x - 25.0, y), Color(light_color, 0.45 * (1.0 - k / 8.0)), 5.0, true)


# A full-size twin, a little behind, on its own timing.
func _draw_twin(front: bool) -> void:
	var real_time := time
	var real_color := body_color
	time += 3.3
	body_color = body_color.darkened(0.12)
	if front:
		draw_set_transform(Vector2(genome.torso_height * 1.6, -12.0 + _bob()), 0.0, Vector2.ONE)
		_draw_front_body()
	else:
		var offset := Vector2(-genome.torso_length * 0.6, -genome.torso_height * 0.9)
		if _on_ground():
			offset = Vector2(-genome.torso_length * 0.55, -14.0)
		draw_set_transform(offset + Vector2(0.0, _bob()), 0.0, Vector2.ONE)
		_draw_side_body()
	time = real_time
	body_color = real_color


# --- Snail shells, wheels, plates, arms, pouches, moss and patterns ---

func _wheel_radius() -> float:
	return genome.leg_thickness * 1.2 + 5.0


func _draw_wheel(hub: Vector2, radius: float) -> void:
	draw_circle(hub, radius + 2.0, line_color)
	draw_circle(hub, radius, Color("3d3d46"))
	for k in 4:
		draw_line(hub, hub + Vector2.from_angle(wheel_angle + k * PI / 2.0) * radius * 0.9, light_color, 2.0, true)
	draw_circle(hub, radius * 0.3, light_color)


# A twisting conch shell on the back. Drawn as one solid shape with bands, so
# no pieces can float loose. In the side view it leans back; from the front it
# points straight up behind the body.
func _draw_conch(base: Vector2, width: float, tall: float, side: bool) -> void:
	var lean := -tall * 0.45 if side else 0.0
	var tip := base + Vector2(lean, -tall)
	var left := base + Vector2(-width * 0.5, 0.0)
	var right := base + Vector2(width * 0.5, 0.0)
	var light := Color("e9d3a6").lerp(extra_color, 0.25)
	var dark := light.darkened(0.18)
	# Edges from each base corner up to the tip, bulging outward.
	var right_edge: Array[Vector2] = []
	var left_edge: Array[Vector2] = []
	for i in 13:
		var t := i / 12.0
		var swell := sin(t * PI) * width * 0.18 * (1.0 - t * 0.3)
		var r_dir := (tip - right).normalized().rotated(-PI / 2.0)
		var l_dir := (tip - left).normalized().rotated(PI / 2.0)
		right_edge.append(right.lerp(tip, t) - r_dir * swell)
		left_edge.append(left.lerp(tip, t) - l_dir * swell)
	var outline := PackedVector2Array()
	for i in 9:  # The bottom lip sinks a little into the body.
		var t := i / 8.0
		outline.append(left.lerp(right, t) + Vector2(0.0, sin(t * PI) * width * 0.15))
	for i in range(1, 13):
		outline.append(right_edge[i])
	for i in range(11, 0, -1):
		outline.append(left_edge[i])
	_draw_shape(_conch_map(outline, side), light)
	# Darker bands between the spiral seams, which get closer toward the tip.
	var seams: Array[PackedVector2Array] = []
	for k in 5:
		var index := int(round(12.0 * (1.0 - pow(1.0 - (k + 1) / 6.0, 1.4))))
		var a := left_edge[index]
		var b := right_edge[index]
		var sag := (base - tip).normalized() * width * 0.14 * (1.0 - index / 12.0)
		var seam := PackedVector2Array()
		for i in 9:
			var t := i / 8.0
			seam.append(a.lerp(b, t) + sag * sin(t * PI))
		seams.append(seam)
	for k in range(0, seams.size() - 1, 2):
		var band := PackedVector2Array(seams[k])
		var upper := seams[k + 1]
		for i in range(upper.size() - 1, -1, -1):
			band.append(upper[i])
		draw_colored_polygon(_conch_map(band, side), dark)
	for seam in seams:
		draw_polyline(_conch_map(seam, side), line_color, 2.5, true)
	if side:
		# The opening at the front, where the body tucks in.
		var mouth := right + Vector2(-width * 0.14, width * 0.04)
		_draw_rotated_ellipse(_rot(mouth), width * 0.2 + 2.0, width * 0.13 + 2.0, genome.tilt, line_color)
		_draw_rotated_ellipse(_rot(mouth), width * 0.2, width * 0.13, genome.tilt, Color("c98b7a"))


func _conch_map(points: PackedVector2Array, side: bool) -> PackedVector2Array:
	if not side:
		return points
	var mapped := PackedVector2Array()
	for point in points:
		mapped.append(_rot(point))
	return mapped


# Points along a smooth curve from a to b, bending toward the control point.
func _curve(a: Vector2, control: Vector2, b: Vector2, steps: int = 6) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in steps + 1:
		var t := float(i) / steps
		points.append(a.lerp(control, t).lerp(control.lerp(b, t), t))
	return points


func _join(parts: Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for part in parts:
		var piece: PackedVector2Array = part
		for i in piece.size():
			if i == 0 and not points.is_empty():
				continue  # Each part starts where the last one ended.
			points.append(piece[i])
	return points


# Beaks come in four shapes, with upper and lower halves. Every so often the
# lower half drops open in a little chirp.
func _draw_beak(center: Vector2, size: float, front: bool) -> void:
	var open := clampf(sin(time * 0.8 + 1.0) * 5.0 - 4.2, 0.0, 1.0)
	var upper: PackedVector2Array
	var lower: PackedVector2Array
	var nostril := Vector2(1.0, -0.05)
	if front:
		match genome.beak_style:
			"duck":
				upper = _join([_curve(Vector2(-0.5, 0.12), Vector2(0.0, 0.02), Vector2(0.5, 0.12)),
					_curve(Vector2(0.5, 0.12), Vector2(0.58, 0.32), Vector2(0.35, 0.36)),
					_curve(Vector2(0.35, 0.36), Vector2(0.0, 0.4), Vector2(-0.35, 0.36)),
					_curve(Vector2(-0.35, 0.36), Vector2(-0.58, 0.32), Vector2(-0.5, 0.12))])
				lower = _join([_curve(Vector2(-0.4, 0.3), Vector2(0.0, 0.5), Vector2(0.4, 0.3))])
			"long":
				upper = _join([_curve(Vector2(-0.22, 0.12), Vector2(0.0, 0.06), Vector2(0.22, 0.12)),
					_curve(Vector2(0.22, 0.12), Vector2(0.1, 0.34), Vector2(0.0, 0.52)),
					_curve(Vector2(0.0, 0.52), Vector2(-0.1, 0.34), Vector2(-0.22, 0.12))])
				lower = _join([_curve(Vector2(-0.14, 0.32), Vector2(0.0, 0.62), Vector2(0.14, 0.32))])
			"hooked":
				upper = _join([_curve(Vector2(-0.3, 0.08), Vector2(0.0, 0.0), Vector2(0.3, 0.08)),
					_curve(Vector2(0.3, 0.08), Vector2(0.16, 0.4), Vector2(0.0, 0.64)),
					_curve(Vector2(0.0, 0.64), Vector2(-0.16, 0.4), Vector2(-0.3, 0.08))])
				lower = _join([_curve(Vector2(-0.18, 0.34), Vector2(0.0, 0.6), Vector2(0.18, 0.34))])
			_:
				upper = _join([_curve(Vector2(-0.28, 0.1), Vector2(0.0, 0.05), Vector2(0.28, 0.1)),
					_curve(Vector2(0.28, 0.1), Vector2(0.12, 0.35), Vector2(0.0, 0.5)),
					_curve(Vector2(0.0, 0.5), Vector2(-0.12, 0.35), Vector2(-0.28, 0.1))])
				lower = _join([_curve(Vector2(-0.18, 0.32), Vector2(0.0, 0.62), Vector2(0.18, 0.32))])
		_draw_shape(_beak_place(lower, center, size, Vector2(0.0, open * 0.15), Vector2(0.0, 0.1), 1.35), extra_color.darkened(0.15))
		_draw_shape(_beak_place(upper, center, size, Vector2.ZERO, Vector2(0.0, 0.1), 1.35), extra_color)
		var spread := 0.15 if genome.beak_style == "duck" else 0.09
		for side in [-1.0, 1.0]:
			draw_circle(center + Vector2(side * spread * 1.35, 0.21) * size, size * 0.045, line_color)
		return
	var hinge := Vector2(0.86, 0.13)
	match genome.beak_style:
		"hooked":
			upper = _join([_curve(Vector2(0.8, -0.28), Vector2(1.45, -0.35), Vector2(1.62, 0.05)),
				_curve(Vector2(1.62, 0.05), Vector2(1.62, 0.28), Vector2(1.45, 0.3)),
				_curve(Vector2(1.45, 0.3), Vector2(1.42, 0.12), Vector2(0.88, 0.12))])
			lower = _join([_curve(Vector2(0.88, 0.15), Vector2(1.2, 0.16), Vector2(1.36, 0.2)),
				_curve(Vector2(1.36, 0.2), Vector2(1.1, 0.34), Vector2(0.88, 0.34))])
		"long":
			upper = _join([_curve(Vector2(0.84, -0.17), Vector2(1.6, -0.08), Vector2(2.45, 0.1)),
				_curve(Vector2(2.45, 0.1), Vector2(1.6, 0.08), Vector2(0.86, 0.1))])
			lower = _join([_curve(Vector2(0.86, 0.13), Vector2(1.6, 0.14), Vector2(2.35, 0.14)),
				_curve(Vector2(2.35, 0.14), Vector2(1.6, 0.3), Vector2(0.86, 0.32))])
			nostril = Vector2(1.05, -0.02)
		"duck":
			upper = _join([_curve(Vector2(0.82, -0.17), Vector2(1.3, -0.12), Vector2(1.7, -0.04)),
				_curve(Vector2(1.7, -0.02), Vector2(1.86, 0.06), Vector2(1.72, 0.12)),
				_curve(Vector2(1.72, 0.12), Vector2(1.3, 0.1), Vector2(0.86, 0.12))])
			lower = _join([_curve(Vector2(0.86, 0.14), Vector2(1.3, 0.15), Vector2(1.68, 0.16)),
				_curve(Vector2(1.68, 0.16), Vector2(1.76, 0.28), Vector2(1.55, 0.3)),
				_curve(Vector2(1.55, 0.3), Vector2(1.2, 0.32), Vector2(0.86, 0.32))])
			nostril = Vector2(1.05, 0.0)
		_:
			upper = _join([_curve(Vector2(0.82, -0.22), Vector2(1.25, -0.2), Vector2(1.55, 0.1)),
				_curve(Vector2(1.55, 0.1), Vector2(1.2, 0.08), Vector2(0.88, 0.1))])
			lower = _join([_curve(Vector2(0.88, 0.14), Vector2(1.25, 0.16), Vector2(1.42, 0.16)),
				_curve(Vector2(1.42, 0.16), Vector2(1.15, 0.32), Vector2(0.88, 0.34))])
	# The lower half swings down from its hinge when the beak opens.
	var swung := PackedVector2Array()
	for point in lower:
		swung.append(hinge + (point - hinge).rotated(open * 0.35))
	_draw_shape(_beak_place(swung, center, size, Vector2.ZERO, BEAK_ROOT, 1.35), extra_color.darkened(0.15))
	_draw_shape(_beak_place(upper, center, size, Vector2.ZERO, BEAK_ROOT, 1.35), extra_color)
	draw_circle(center + (BEAK_ROOT + (nostril - BEAK_ROOT) * 1.35) * size, size * 0.045, line_color)


# Where the beak meets the face in the side view; beaks grow outward from here.
const BEAK_ROOT := Vector2(0.85, 0.05)


func _beak_place(points: PackedVector2Array, center: Vector2, size: float, offset: Vector2,
		root: Vector2, grow: float) -> PackedVector2Array:
	var placed := PackedVector2Array()
	for point in points:
		placed.append(center + (root + (point + offset - root) * grow) * size)
	return placed

func _draw_plates() -> void:
	var length := genome.torso_length
	var height := genome.torso_height
	for i in genome.plates:
		var t := (i + 0.5) / genome.plates
		var x := lerpf(-length * 0.65, length * 0.45, t)
		var top := -height * sqrt(maxf(1.0 - pow(x / length, 2), 0.0)) * 0.9
		var tall := genome.get_size() * (0.3 + 0.25 * sin(t * PI))
		var w := length * 0.09
		var base := Vector2(x, top)
		_draw_shape(PackedVector2Array([_rot(base + Vector2(-w, 0.0)), _rot(base + Vector2(-w * 0.9, -tall * 0.55)),
			_rot(base + Vector2(0.0, -tall)), _rot(base + Vector2(w * 0.9, -tall * 0.55)), _rot(base + Vector2(w, 0.0))]),
			extra_color.lerp(body_color, 0.5))


# A waving arm. Side is 1 for right (or forward), -1 for left.
func _draw_extra_arm(shoulder: Vector2, side: float, fill: Color) -> void:
	var size := genome.get_size()
	var wave := sin(time * 3.0 + side) * size * 0.15
	var elbow := shoulder + Vector2(side * size * 0.35, -size * 0.25)
	var hand := elbow + Vector2(side * size * 0.1 + wave, -size * 0.4)
	_draw_tube(PackedVector2Array([shoulder, elbow, hand]), size * 0.12, size * 0.1, fill)
	draw_circle(hand, size * 0.11 + 2.0, line_color)
	draw_circle(hand, size * 0.11, fill)


# Skin flaps between the front and back legs, spread wide while gliding.
func _draw_glide_flaps() -> void:
	var roots := _leg_roots()
	var front := roots[0]
	var back := roots[roots.size() - 1]
	var spread := 1.0 if action == "glide" else 0.0
	var drop := genome.leg_length * (0.3 + 0.5 * spread)
	_draw_shape(PackedVector2Array([front, front + Vector2(genome.leg_length * 0.2 * spread, drop),
		(front + back) / 2.0 + Vector2(0.0, drop * 0.8), back + Vector2(-genome.leg_length * 0.2 * spread, drop), back]),
		body_color.darkened(0.1))


func _draw_pouch(center: Vector2, size: float) -> void:
	var baby := center + Vector2(0.0, -size * 0.35 + sin(time * 1.5) * size * 0.06)
	draw_circle(baby, size * 0.42 + 2.0, line_color)
	draw_circle(baby, size * 0.42, body_color.lightened(0.15))
	draw_circle(baby + Vector2(-size * 0.13, -size * 0.05), size * 0.07, line_color)
	draw_circle(baby + Vector2(size * 0.13, -size * 0.05), size * 0.07, line_color)
	var pocket := PackedVector2Array()
	for i in 13:
		var a := PI * i / 12.0
		pocket.append(center + Vector2(cos(a) * size * 0.75, sin(a) * size * 0.6 - size * 0.05))
	_draw_shape(pocket, body_color.darkened(0.12))


# Moss and tiny flowers along the top of the back.
func _draw_moss(radii: Vector2, side: bool) -> void:
	var green := Color("6fae4f")
	for k in 9:
		var t := k / 8.0
		var x := lerpf(-0.65, 0.55, t) if side else lerpf(-0.7, 0.7, t)
		var point := Vector2(x * radii.x, -sqrt(maxf(1.0 - x * x, 0.0)) * 0.95 * radii.y)
		if side:
			point = _rot(point)
		var radius := genome.get_size() * (0.07 + 0.04 * ((k * 7) % 3))
		draw_circle(point, radius, green.darkened(0.1 * (k % 2)))
		if k % 3 == 1:
			var flower := point + Vector2(0.0, -radius)
			for petal in 5:
				draw_circle(flower + Vector2.from_angle(petal * TAU / 5.0) * radius * 0.4, radius * 0.3, Color("ff9fd0"))
			draw_circle(flower, radius * 0.25, Color("ffd166"))


func _pattern_point(spot: Vector2, radii: Vector2, side: bool) -> Vector2:
	var point := Vector2(spot.x * radii.x, spot.y * radii.y)
	return _rot(point) if side else point


# Scales, polka dots, zigzags and body segments, drawn over the body.
func _draw_patterns(radii: Vector2, side: bool) -> void:
	var size := genome.get_size()
	if genome.scales:
		for spot in fur_points:
			draw_arc(_pattern_point(spot, radii, side), size * 0.07, 0.15, PI - 0.15, 6, body_color.darkened(0.2), 2.0, true)
	if genome.polka_dots:
		for i in range(0, fur_points.size(), 5):
			draw_circle(_pattern_point(fur_points[i], radii, side), size * 0.08, light_color.lerp(extra_color, 0.3))
	if genome.zigzags:
		for band in [-0.4, 0.25]:
			var reach := sqrt(maxf(1.0 - pow(band / 0.9, 2), 0.0)) * 0.8
			var points := PackedVector2Array()
			for k in 13:
				var y: float = band + (0.12 if k % 2 == 0 else -0.12)
				points.append(_pattern_point(Vector2(lerpf(-reach, reach, k / 12.0), y), radii, side))
			draw_polyline(points, extra_color.lerp(body_color, 0.3), maxf(radii.y * 0.06, 3.0), true)
	if genome.segments > 0 and side:
		for i in genome.segments:
			var x := lerpf(-0.8, 0.7, (i + 0.5) / genome.segments)
			var half := sqrt(maxf(1.0 - x * x, 0.0)) * 0.95
			var points := PackedVector2Array()
			for k in 7:
				var t := lerpf(-1.0, 1.0, k / 6.0)
				points.append(_pattern_point(Vector2(x + (1.0 - t * t) * 0.05, t * half), radii, true))
			draw_polyline(points, Color(line_color, 0.6), 2.5, true)


# Twinkling little stars across the body.
func _draw_sparkle(radii: Vector2, side: bool) -> void:
	for i in range(0, fur_points.size(), 4):
		var shine := clampf(sin(time * 2.2 + i * 1.7) * 4.0 - 3.0, 0.0, 1.0)
		if shine <= 0.0:
			continue
		var point := _pattern_point(fur_points[i] * 0.9, radii, side)
		var reach := genome.get_size() * 0.12 * shine
		var color := Color(1.0, 1.0, 1.0, shine)
		draw_line(point - Vector2(reach, 0.0), point + Vector2(reach, 0.0), color, 2.5, true)
		draw_line(point - Vector2(0.0, reach), point + Vector2(0.0, reach), color, 2.5, true)



# --- Stingers: a scorpion arch on land, a venom hook in the air, a barb underwater ---

const STINGER_DARK := Color("3b3a4a")
const STINGER_VENOM := Color("b38ad9")


func _stinger_style() -> String:
	if genome.tail_tip != "stinger":
		return ""
	if mode == "flyer":
		return "hook"
	if genome.habitat == "land":
		return "scorpion"
	return "barb"


# The tail arches up and over the back in rounded segments, swaying as it
# walks and jabbing forward now and then.
func _draw_scorpion_tail(start: Vector2, forward: Vector2, down: Vector2, wave_speed: float) -> void:
	var height := genome.torso_height
	var radius := clampf(genome.tail_length * 0.5, height * 0.95, height * 1.5) * (1.0 + 0.03 * sin(time * wave_speed))
	var center := start - down * radius
	var jab := clampf(sin(time * 0.7) * 4.0 - 3.0, 0.0, 1.0)
	var end_angle := deg_to_rad(305.0 + 8.0 * sin(time * 1.5) + 25.0 * jab)
	var thick := maxf(genome.tail_thickness, 9.0)
	var segments := 11
	var spots: Array[Vector2] = []
	for k in segments:
		var a := lerpf(PI / 2.0, end_angle, float(k) / segments)
		spots.append(center + (forward * cos(a) + down * sin(a)) * radius)
	for k in segments:
		draw_circle(spots[k], thick * (1.0 - 0.4 * k / segments) + 2.5, line_color)
	for k in segments:
		draw_circle(spots[k], thick * (1.0 - 0.4 * k / segments), body_color)
	# The venom bulb and the curved needle at the end.
	var bulb := thick * 1.4 + 6.0
	var spot := center + (forward * cos(end_angle) + down * sin(end_angle)) * radius
	_draw_rotated_ellipse(spot, bulb * 0.6, bulb * 0.5, forward.angle(), STINGER_VENOM)
	var base := spot + forward * bulb * 0.4
	_draw_shape(_join([
		_curve(base - down * bulb * 0.3, base + forward * bulb * 1.1 - down * bulb * 0.1, base + forward * bulb * 0.9 + down * bulb * 1.1),
		_curve(base + forward * bulb * 0.9 + down * bulb * 1.1, base + forward * bulb * 0.5 + down * bulb * 0.4, base + down * bulb * 0.3)]),
		STINGER_DARK)


# A shiny venom bulb at the tail tip with a hooked claw on top.
func _draw_venom_hook(tip: Vector2, up: Vector2, outward: Vector2) -> void:
	var bulb := genome.tail_thickness * 1.6 + 9.0
	var center := tip + up * bulb * 0.55
	_draw_rotated_ellipse(center, bulb * 0.6, bulb * 0.48, up.angle(), STINGER_VENOM)
	draw_circle(center + up * bulb * 0.15 - outward * bulb * 0.15, bulb * 0.12, Color(1.0, 1.0, 1.0, 0.7))
	var base := center + up * bulb * 0.5
	var hook_tip := base + up * bulb * 1.2 - outward * bulb * 1.0
	_draw_shape(_join([
		_curve(base + outward * bulb * 0.28, base + up * bulb * 1.3 + outward * bulb * 0.2, hook_tip),
		_curve(hook_tip, base + up * bulb * 0.7 - outward * bulb * 0.1, base - outward * bulb * 0.28)]), STINGER_DARK)
	var drip := 0.5 + 0.5 * sin(time * 2.0)
	draw_circle(hook_tip + up * -3.0, 2.5 + drip, Color(STINGER_VENOM, 0.8))


# Where along the tail the barb takes over.
func _barb_cut(points: PackedVector2Array) -> int:
	return int(round((points.size() - 1) * 0.58))


# How thick the tail is where the barb starts.
func _barb_root_width(points: PackedVector2Array) -> float:
	return lerpf(genome.tail_thickness, 4.0, float(_barb_cut(points)) / (points.size() - 1))


# A jagged spike on the end of the tail. Its base is wider than the tail where
# they meet, so it covers the tail's end, and it follows the tail's wave.
func _draw_barb(points: PackedVector2Array, up: Vector2) -> void:
	var cut := _barb_cut(points)
	var root := points[cut]
	var along := (root - points[cut - 2]).normalized()
	var base := _barb_root_width(points) / 2.0 + 4.0  # Half the tail's width plus its outline.
	var length := root.distance_to(points[points.size() - 1]) * 1.3 + genome.tail_thickness
	var point := root + along * length
	var tall := maxf(base * 1.9, genome.tail_thickness * 1.1 + 6.0)
	var back := root - along * base * 0.8
	var spike := PackedVector2Array([back + up * base])
	for k in 5:  # Saw teeth along the top, shrinking toward the point.
		var t := (k + 0.5) / 5.5
		var at := root.lerp(point, t)
		spike.append(at + up * lerpf(tall, base * 0.3, t))
		spike.append(at + along * length * 0.06 + up * lerpf(base, base * 0.15, t))
	spike.append(point)
	spike.append(root + along * length * 0.3 - up * base)
	spike.append(back - up * base)
	_draw_shape(spike, Color("e8dcc0"))



# --- Whiskers: cat whiskers on land, barbels in shallow water, glowing
# feelers in the deep and curly whiskers for flyers ---

func _whisker_style() -> String:
	if mode == "flyer":
		return "curly"
	if genome.habitat == "land":
		return "cat"
	if "deep" in genome.path:
		return "glow"
	return "barbel"


func _draw_whiskers(center: Vector2, size: float, front: bool) -> void:
	var style := _whisker_style()
	var anchor := center + Vector2(size * 0.95, size * 0.3)
	if not front:
		match genome.snout:
			"snout":
				anchor = center + Vector2(size * 1.35, size * 0.32)
			"beak":
				anchor = center + Vector2(size * 0.85, size * 0.05)
			"trunk":
				anchor = center + Vector2(size * 0.85, size * 0.15)
	var sides: Array = [-1.0, 1.0] if front else [1.0]
	# Every so often the whiskers give a quick twitch.
	var twitch := clampf(sin(time * 1.3) * 5.0 - 4.0, 0.0, 1.0) * sin(time * 30.0) * 0.12
	for side_value in sides:
		var side: float = side_value
		var root: Vector2 = center + Vector2(side * size * 0.3, size * 0.32) if front else anchor
		var out := Vector2(side, 0.0)
		match style:
			"cat":
				for k in 3:
					var direction := out.rotated(((k - 1) * 0.35 + twitch) * side)
					var start := root + Vector2(0.0, (k - 1) * size * 0.07)
					var end := start + direction * size * 1.05
					var bend := start + direction * size * 0.55 + Vector2(0.0, -size * 0.12)
					draw_polyline(_curve(start, bend, end, 8), line_color, 2.2, true)
			"curly":
				for k in 2:
					var direction := out.rotated((k - 0.5) * 0.5 * side)
					var spring := 1.0 + sin(time * 6.0 + k) * 0.08  # Boing.
					var start := root + Vector2(0.0, (k - 0.5) * size * 0.14)
					var end := start + direction * size * 0.75 * spring
					var radius := size * 0.16
					var hub := end + direction.rotated(-PI / 2.0 * side) * radius
					var first := (end - hub).angle()
					var whisker := PackedVector2Array([start, end])
					for i in range(1, 30):
						whisker.append(hub + Vector2.from_angle(first - i * 0.35 * side) * radius * (1.0 - i / 34.0))
					draw_polyline(whisker, line_color, 2.4, true)
			"barbel":
				for k in 2:
					var start := root + Vector2(-side * k * size * 0.15, size * 0.12)
					var sway := sin(time * 1.8 + k + side) * size * 0.12
					var length := size * (1.0 - k * 0.25)
					var end := start + Vector2(side * size * 0.35 + sway, length)
					var bend := start + Vector2(side * size * 0.45, length * 0.2)
					var fill := body_color.darkened(0.08)
					_draw_tube(_curve(start, bend, end, 8), size * 0.13, size * 0.07, fill)
					draw_circle(end, size * 0.07 + 2.0, line_color)
					draw_circle(end, size * 0.07, fill)
			"glow":
				for k in 3:
					var direction := out.rotated(((k - 1) * 0.4 - 0.2) * side)
					var start := root + Vector2(0.0, (k - 1) * size * 0.06)
					var end := start + direction * size * 0.95 + Vector2(0.0, sin(time * 1.5 + k) * size * 0.08)
					var bend := start + direction * size * 0.5 + Vector2(0.0, size * 0.12)
					draw_polyline(_curve(start, bend, end, 8), line_color, 2.0, true)
					var pulse := 0.5 + 0.5 * sin(time * 2.5 + k * 1.7)
					draw_circle(end, size * 0.16 * (1.0 + pulse * 0.5), Color(1.0, 0.82, 0.4, 0.2 * pulse))
					draw_circle(end, size * 0.06 + 1.5, line_color)
					draw_circle(end, size * 0.06, Color("ffd166").lerp(Color.WHITE, pulse * 0.4))
	# Cat whiskers grow from a puffy muzzle pad with a little pink nose.
	if style == "cat" and genome.snout != "beak" and genome.snout != "trunk":
		var pad := body_color.lightened(0.15)
		var nose := Color("e58aa0")
		if front:
			for side in [-1.0, 1.0]:
				var spot := center + Vector2(side * size * 0.13, size * 0.24)
				_draw_rotated_ellipse(spot, size * 0.15, size * 0.11, 0.0, pad)
				draw_circle(spot + Vector2(side * size * 0.04, 0.0), size * 0.022, line_color)
			_draw_rotated_ellipse(center + Vector2(0.0, size * 0.13), size * 0.08, size * 0.06, 0.0, nose)
		else:
			_draw_rotated_ellipse(anchor, size * 0.26, size * 0.2, 0.0, pad)
			for dot in [Vector2(-0.08, -0.05), Vector2(0.02, -0.08), Vector2(-0.04, 0.06), Vector2(0.06, 0.03)]:
				draw_circle(anchor + dot * size, size * 0.022, line_color)
			_draw_rotated_ellipse(anchor + Vector2(size * 0.2, -size * 0.12), size * 0.08, size * 0.06, 0.0, nose)



# How far right the edge of an oval reaches at a given height, pulled in a
# little so things drawn there stay inside the outline.
func _edge_x(center: Vector2, rx: float, ry: float, y: float) -> float:
	return center.x + rx * sqrt(maxf(1.0 - pow(y / ry, 2), 0.0)) * 0.93


func _bezier(a: Vector2, b: Vector2, c: Vector2, d: Vector2, steps: int = 12) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in steps + 1:
		var t := float(i) / steps
		var u := 1.0 - t
		points.append(a * u * u * u + b * 3.0 * u * u * t + c * 3.0 * u * t * t + d * t * t * t)
	return points


# --- Tusks: walrus tusks in shallow water, a narwhal tusk in the deep,
# mammoth tusks on giants, boar tusks on other land creatures and the
# original curve on flyers ---

func _tusk_style() -> String:
	if genome.habitat != "land":
		return "narwhal" if "deep" in genome.path else "walrus"
	if mode == "flyer":
		return "curve"
	if "giant" in genome.path:
		return "mammoth"
	return "boar"


func _draw_tusks(size: float, mouth: Vector2, front: bool, face: Vector2) -> void:
	var reach := size * genome.tusk_size
	var style := _tusk_style()
	if style == "narwhal":
		_draw_narwhal_tusk(size, mouth, front, face, reach)
		return
	var sides: Array = [-1.0, 1.0] if front else [1.0]
	for side_value in sides:
		var side: float = side_value
		var points: PackedVector2Array
		var thick := size * 0.2
		if front:
			var base := mouth + Vector2(side * size * 0.3, 0.0)
			match style:
				"walrus":
					var sway := sin(time * 1.5) * reach * 0.03
					points = _bezier(base, base + Vector2(side * reach * 0.05, reach * 0.5),
						base + Vector2(side * reach * 0.08 + sway, reach * 1.0), base + Vector2(side * reach * 0.04 + sway, reach * 1.4))
				"boar":
					var r := reach * 0.6
					points = _bezier(base, base + Vector2(side * r * 0.35, r * 0.15),
						base + Vector2(side * r * 0.55, -r * 0.1), base + Vector2(side * r * 0.4, -r * 0.6))
					thick = size * 0.18
				"mammoth":
					var r := reach * 0.9
					points = _bezier(base, base + Vector2(side * r * 0.3, r * 1.0),
						base + Vector2(side * r * 1.3, r * 0.9), base + Vector2(side * r * 1.2, -r * 0.2))
					thick = size * 0.24
				_:
					points = _bezier(base, base + Vector2(side * reach * 0.2, reach * 0.5),
						base + Vector2(side * reach * 0.55, reach * 0.55), base + Vector2(side * reach * 0.75, reach * 0.3))
		else:
			match style:
				"walrus":
					var base := mouth + Vector2(-size * 0.25, -size * 0.02)
					var sway := sin(time * 1.5) * reach * 0.03
					points = _bezier(base, base + Vector2(reach * 0.06, reach * 0.5),
						base + Vector2(reach * 0.03 + sway, reach * 1.0), base + Vector2(-reach * 0.06 + sway, reach * 1.4))
				"boar":
					var base := mouth + Vector2(-size * 0.1, size * 0.05)
					var r := reach * 0.6
					points = _bezier(base, base + Vector2(r * 0.35, r * 0.15), base + Vector2(r * 0.55, -r * 0.1), base + Vector2(r * 0.4, -r * 0.6))
					thick = size * 0.18
				"mammoth":
					var base := mouth + Vector2(-size * 0.3, 0.0)
					var r := reach * 0.9
					points = _bezier(base, base + Vector2(r * 0.15, r * 1.1), base + Vector2(r * 1.5, r * 0.95), base + Vector2(r * 1.3, -r * 0.25))
					thick = size * 0.24
				_:
					var base := mouth + Vector2(-size * 0.3, 0.0)
					points = _bezier(base, base + Vector2(reach * 0.35, reach * 0.45),
						base + Vector2(reach * 0.85, reach * 0.25), base + Vector2(reach * 1.05, -reach * 0.05))
		_draw_tube(points, thick, size * 0.05, TUSK_COLOR)


# One long, spiraled tusk pointing forward, like a narwhal's.
func _draw_narwhal_tusk(size: float, mouth: Vector2, front: bool, face: Vector2, reach: float) -> void:
	if front:
		# Pointing at the camera, it shows as a short spiraled cone.
		var base := mouth + Vector2(0.0, -size * 0.3)
		var tip := base + Vector2(0.0, -reach * 0.5)
		var w := size * 0.12
		_draw_shape(PackedVector2Array([base + Vector2(-w, 0.0), tip, base + Vector2(w, 0.0)]), TUSK_COLOR)
		for k in range(1, 4):
			var t := k / 4.0
			var at := base.lerp(tip, t)
			draw_line(at + Vector2(-w * (1.0 - t), 2.0), at + Vector2(w * (1.0 - t), -2.0), line_color, 1.5, true)
		return
	var start := (face + Vector2(size * 0.95, -size * 0.05)) if face != Vector2.INF else mouth + Vector2(0.0, -size * 0.4)
	var tip := start + Vector2(reach * 1.6, -reach * 0.25)
	var along := (tip - start).normalized()
	var across := along.rotated(PI / 2.0) * size * 0.09
	_draw_shape(PackedVector2Array([start - across, tip, start + across]), TUSK_COLOR)
	for k in range(1, 7):  # The spiral grooves.
		var t := k / 7.0
		var at := start.lerp(tip, t)
		draw_line(at - across * (1.0 - t) - along * 3.0, at + across * (1.0 - t) + along * 3.0, line_color, 1.5, true)


# The tail's points with a curl added on the end. The curl carries on in the
# direction the tail is already heading and bends gradually tighter, so it flows
# with the tail's wave instead of being a stiff spiral stuck on the end. It
# loosens and tightens a little as the tail moves. Direction 1 curls up from a
# tail heading left (side view); -1 curls up from one heading right (front view).
func _with_curl(points: PackedVector2Array, direction: float = 1.0) -> PackedVector2Array:
	var position_now := points[points.size() - 1]
	var heading := (position_now - points[points.size() - 2]).normalized()
	var step := genome.tail_thickness * 0.9 + 5.0
	var curled := PackedVector2Array(points)
	var count := 16
	for k in range(1, count + 1):
		var t := float(k) / count
		var flex := 1.0 + 0.15 * sin(time * 2.0 - k * 0.3)
		heading = heading.rotated((0.18 + 0.42 * t) * flex * direction)
		position_now += heading * step * (1.0 - t * 0.6)
		curled.append(position_now)
	return curled



# The dance rocks back and forth: front up, then back up, front, back. Each
# beat tips the body over the feet that stay on the ground. Returns the tilt
# in x and which end lifts in y (1 = front, -1 = back).
const DANCE_BEAT := 0.6


func _dance_rock() -> Vector2:
	if action != "dance":
		return Vector2.ZERO
	var beat := int(action_clock / DANCE_BEAT)
	var phase := fmod(action_clock, DANCE_BEAT) / DANCE_BEAT
	var amount := sin(phase * PI) * 0.22
	if beat % 2 == 0:
		return Vector2(-amount, 1.0)  # Nose up, rocking on the back feet.
	return Vector2(amount, -1.0)  # Tail up, rocking on the front feet.


# Shifts the body so it tips around the feet on the ground, not its middle.
func _dance_pivot() -> Vector2:
	var rock := _dance_rock()
	if rock.x == 0.0:
		return Vector2.ZERO
	var pivot := Vector2(-genome.torso_length * 0.6 * rock.y, _feet_depth())
	return pivot - pivot.rotated(rock.x)

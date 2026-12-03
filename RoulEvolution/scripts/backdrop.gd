class_name Backdrop
extends Node2D

# Each lineage happens on one of these planets.
const PLANETS: Array[Dictionary] = [
	{"name": "Pink Sea World", "water_top": Color("e98fb3"), "water_bottom": Color("4a1f42"),
		"sky_top": Color("ffd1e3"), "sky_bottom": Color("f29bbd"), "ground": Color("6e3554"),
		"hills": Color("a9577f"), "detail": Color("ffe8f2"), "flora": "palm", "sky_thing": "ringed", "night": false},
	{"name": "Twin-Sun Desert", "water_top": Color("4fb0b5"), "water_bottom": Color("16404c"),
		"sky_top": Color("f3a95e"), "sky_bottom": Color("ffe2a8"), "ground": Color("b9783f"),
		"hills": Color("d99757"), "detail": Color("fff3d6"), "flora": "cactus", "sky_thing": "suns", "night": false},
	{"name": "Glowing Fungal Jungle", "water_top": Color("49b89c"), "water_bottom": Color("0f2f30"),
		"sky_top": Color("241d4a"), "sky_bottom": Color("6a4fa3"), "ground": Color("2c5537"),
		"hills": Color("46377a"), "detail": Color("c8ff9e"), "flora": "mushroom", "sky_thing": "moons", "night": true},
	{"name": "Frozen Methane Plains", "water_top": Color("7cc6f2"), "water_bottom": Color("16305a"),
		"sky_top": Color("1b2850"), "sky_bottom": Color("7aa3d6"), "ground": Color("d6e4f2"),
		"hills": Color("93afd4"), "detail": Color("ffffff"), "flora": "crystal", "sky_thing": "aurora", "night": true},
]

var planet: Dictionary = PLANETS[0]
var scene := "water"  # water, deep, reef, land or sky
var time := 0.0
var bubbles: Array[Vector2] = []
var clouds: Array[Vector2] = []
var stars: Array[Vector2] = []
var flora: Array[Vector3] = []  # x, size and a random value for each tree, cactus, mushroom or crystal.
var rocks: Array[Vector3] = []  # x, width and height.
var floor_things: Array[Vector3] = []  # Sea floor rocks and starfish: x, size, kind.
var schools: Array[Vector3] = []  # Background fish: y, speed (negative swims left), count.
var flock_y := 120.0
var flock_speed := 40.0
var vent_x := 300.0
var show_life := false  # Background fish, birds and glowing critters appear only after life has spread.
var rng := RandomNumberGenerator.new()


func setup(planet_index: int, seed_value: int) -> void:
	planet = PLANETS[planet_index]
	rng.seed = seed_value
	var size := get_viewport_rect().size
	bubbles.clear()
	clouds.clear()
	for i in 18:
		bubbles.append(Vector2(rng.randf() * size.x, rng.randf() * size.y))
	for i in 6:
		clouds.append(Vector2(rng.randf() * size.x, rng.randf_range(0.08, 0.4) * size.y))
	stars.clear()
	for i in 60:
		stars.append(Vector2(rng.randf() * size.x, rng.randf() * size.y * 0.55))
	flora.clear()
	for i in rng.randi_range(5, 8):
		flora.append(Vector3(rng.randf() * size.x, rng.randf_range(0.6, 1.3), rng.randf()))
	flora.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.y < b.y)  # Small ones first, so big ones are in front.
	rocks.clear()
	for i in rng.randi_range(3, 6):
		rocks.append(Vector3(rng.randf() * size.x, rng.randf_range(20.0, 55.0), rng.randf_range(12.0, 30.0)))
	floor_things.clear()
	for i in rng.randi_range(6, 10):
		floor_things.append(Vector3(rng.randf() * size.x, rng.randf_range(10.0, 26.0), rng.randi_range(0, 2)))
	schools.clear()
	for i in 2:
		var direction := 1.0 if rng.randf() < 0.5 else -1.0
		schools.append(Vector3(rng.randf_range(0.15, 0.6) * size.y, direction * rng.randf_range(25.0, 55.0), rng.randi_range(4, 8)))
	flock_y = rng.randf_range(0.1, 0.3) * size.y
	flock_speed = rng.randf_range(30.0, 60.0)
	vent_x = rng.randf_range(0.15, 0.85) * size.x


func get_planet_name() -> String:
	return planet["name"]


func set_scene(new_scene: String) -> void:
	scene = new_scene
	queue_redraw()


func ground_y() -> float:
	var height := get_viewport_rect().size.y
	return height * 0.9 if scene == "sky" else height * 0.8


# Where a creature that reaches this far from its center may move.
func play_area(extent: float) -> Rect2:
	var size := get_viewport_rect().size
	var margin_x := minf(extent * 1.1, size.x * 0.35)
	var margin_y := minf(extent * 0.6, size.y * 0.2)
	var width := size.x - margin_x * 2.0
	match scene:
		"water", "deep", "reef":
			return Rect2(margin_x, margin_y + size.y * 0.05, width, maxf(size.y * 0.7 - margin_y * 2.0, 10.0))
		"sky":
			return Rect2(margin_x, margin_y + size.y * 0.02, width, maxf(size.y * 0.55 - margin_y, 10.0))
	return Rect2(margin_x, 0.0, width, ground_y())


func _process(delta: float) -> void:
	time += delta
	var size := get_viewport_rect().size
	for i in bubbles.size():
		var bubble := bubbles[i]
		bubble.y -= 30.0 * delta
		if bubble.y < 0.0:
			bubble = Vector2(rng.randf() * size.x, size.y)
		bubbles[i] = bubble
	for i in clouds.size():
		var cloud := clouds[i]
		cloud.x += 12.0 * delta
		if cloud.x > size.x + 150.0:
			cloud.x = -150.0
		clouds[i] = cloud
	queue_redraw()


func _draw() -> void:
	var size := get_viewport_rect().size
	if scene == "water" or scene == "deep" or scene == "reef":
		_draw_water(size)
	else:
		_draw_land(size)


func _draw_water(size: Vector2) -> void:
	var top: Color = planet["water_top"]
	var bottom: Color = planet["water_bottom"]
	var sand: Color = planet["ground"]
	var plant_color: Color = planet["hills"]
	var detail: Color = planet["detail"]
	# The deep sea is much darker; the reef is brighter.
	if scene == "deep":
		top = top.darkened(0.6)
		bottom = bottom.darkened(0.7)
		sand = sand.darkened(0.6)
		plant_color = plant_color.darkened(0.5)
	elif scene == "reef":
		top = top.lightened(0.2)
		bottom = bottom.lightened(0.15)
	_draw_gradient(Rect2(Vector2.ZERO, size), top, bottom)
	var floor_y := size.y * 0.88
	if scene == "deep":
		if show_life:
			_draw_deep_glows(size, detail)
	else:
		_draw_light_rays(size, detail)
	if show_life:
		_draw_fish_schools(size, bottom.lerp(top, 0.3).darkened(0.25))

	# Swaying plants growing from the sea floor.
	for k in 7:
		var base_x := size.x * (k + 0.5) / 7.0
		# Roots start a little below the sand, so the plant never floats.
		var base_y := _floor_at(base_x, floor_y) + 14.0
		var height := 134.0 + (k % 3) * 40.0
		var points := PackedVector2Array()
		for s in 9:
			var t := s / 8.0
			var sway := sin(time * 1.2 + k + t * 3.0) * 18.0 * t * t
			points.append(Vector2(base_x + sway, base_y - t * height))
		draw_polyline(points, plant_color, 7.0, true)

	var sea_floor := PackedVector2Array()
	for i in 33:
		var x := size.x * i / 32.0
		sea_floor.append(Vector2(x, _floor_at(x, floor_y)))
	sea_floor.append(Vector2(size.x, size.y))
	sea_floor.append(Vector2(0.0, size.y))
	draw_colored_polygon(sea_floor, sand)
	_draw_floor_things(floor_y, sand, detail)
	if scene == "deep":
		_draw_vent(floor_y, sand, detail)
	if scene == "reef":
		_draw_coral(size, floor_y)
		_draw_anemones(size, floor_y)

	var bubble_color := Color(detail, 0.5)
	if scene == "deep":
		bubble_color = Color(detail, 0.25 + 0.15 * sin(time * 2.0))  # Faint glowing specks.
	for i in bubbles.size():
		draw_arc(bubbles[i], 4.0 + i % 4, 0.0, TAU, 12, bubble_color, 2.0, true)


func _draw_land(size: Vector2) -> void:
	var ground := ground_y()
	_draw_gradient(Rect2(0.0, 0.0, size.x, ground), planet["sky_top"], planet["sky_bottom"])
	var detail: Color = planet["detail"]

	if planet["night"]:
		for i in stars.size():
			var twinkle := 0.4 + 0.4 * sin(time * (1.0 + i % 5 * 0.4) + i)
			draw_circle(stars[i], 1.5 + i % 3 * 0.6, Color(detail, twinkle))
	_draw_sky_thing(size, detail)
	draw_circle(Vector2(size.x * 0.8, size.y * 0.18), 50.0, Color(detail, 0.85))
	if planet["sky_thing"] == "suns":
		draw_circle(Vector2(size.x * 0.68, size.y * 0.12), 28.0, Color(detail, 0.85))

	var cloud_color := Color(detail, 0.6)
	for cloud in clouds:
		_draw_ellipse(cloud, 70.0, 22.0, cloud_color)
		_draw_ellipse(cloud + Vector2(35.0, -12.0), 45.0, 20.0, cloud_color)

	if show_life:
		_draw_flock(size, Color(planet["hills"]).darkened(0.3))
	_draw_mountains(size, ground)

	var hills := PackedVector2Array()
	for i in 41:
		var x := size.x * i / 40.0
		hills.append(Vector2(x, ground - 60.0 - sin(x * 0.004 + 1.0) * 40.0 - sin(x * 0.011) * 15.0))
	hills.append(Vector2(size.x, ground))
	hills.append(Vector2(0.0, ground))
	draw_colored_polygon(hills, planet["hills"])
	for plant in flora:
		_draw_flora(Vector2(plant.x, ground + 4.0), plant.y * (0.75 if scene == "sky" else 1.0), plant.z, detail)

	draw_rect(Rect2(0.0, ground, size.x, size.y - ground), planet["ground"])
	var ground_color: Color = planet["ground"]
	var grass_color := ground_color.lerp(detail, 0.35)
	for i in 48:
		var x := size.x * i / 48.0 + 8.0
		draw_line(Vector2(x, ground), Vector2(x + 4.0, ground - 10.0), grass_color, 3.0, true)
	for rock in rocks:
		_draw_rock(Vector2(rock.x, ground + 6.0), rock.y, rock.z, ground_color.darkened(0.25), detail)
	# Little flowers or pebbles dotted along the ground.
	for i in 14:
		var x := fposmod(i * 197.0 + rocks.size() * 61.0, size.x)
		var y := ground + 18.0 + (i % 4) * 14.0
		draw_circle(Vector2(x, y), 4.0, ground_color.lerp(detail, 0.6))
		draw_circle(Vector2(x, y), 1.8, ground_color.lerp(Color(planet["hills"]), 0.5))


func _draw_gradient(rect: Rect2, top: Color, bottom: Color) -> void:
	var bands := 32
	var band_height := rect.size.y / bands
	for i in bands:
		var color := top.lerp(bottom, float(i) / (bands - 1))
		draw_rect(Rect2(rect.position.x, rect.position.y + i * band_height, rect.size.x, band_height + 1.0), color)


func _draw_ellipse(center: Vector2, width: float, height: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 20:
		var angle := TAU * i / 20.0
		points.append(center + Vector2(cos(angle) * width, sin(angle) * height))
	draw_colored_polygon(points, color)


# Colorful coral clumps along the reef floor.
func _draw_coral(size: Vector2, floor_y: float) -> void:
	var colors := [Color("ff8a80"), Color("ffd166"), Color("b39ddb"), Color("7fd8be"), Color("ff9fd0")]
	for k in 9:
		var x := size.x * (k + 0.3) / 9.0
		var base := Vector2(x, _floor_at(x, floor_y) + 6.0)
		var color: Color = colors[k % colors.size()]
		for b in 4:
			var reach := 40.0 + (k + b) % 3 * 20.0
			var tip := base + Vector2.from_angle(-PI / 2.0 + (b - 1.5) * 0.4) * reach
			draw_line(base, tip, color, 8.0, true)
			draw_circle(tip, 7.0, color)



# --- Extra scenery ---

# Soft beams of light shining down through the water.
func _draw_light_rays(size: Vector2, detail: Color) -> void:
	for k in 5:
		var x := size.x * (k + 0.5) / 5.0 + sin(time * 0.3 + k) * 40.0
		var alpha := 0.05 + 0.04 * sin(time * 0.5 + k * 1.7)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 30.0, 0.0), Vector2(x + 30.0, 0.0),
			Vector2(x + 140.0, size.y * 0.85), Vector2(x + 10.0, size.y * 0.85)]), Color(detail, alpha))


# Faint glowing creatures drifting far away in the dark.
func _draw_deep_glows(size: Vector2, detail: Color) -> void:
	for k in 6:
		var x := fposmod(k * 233.0 + time * (6.0 + k), size.x + 100.0) - 50.0
		var y := size.y * (0.15 + 0.12 * k) + sin(time * 0.7 + k) * 20.0
		var pulse := 0.15 + 0.12 * sin(time * 1.3 + k * 2.0)
		draw_circle(Vector2(x, y), 14.0, Color(detail, pulse * 0.5))
		draw_circle(Vector2(x, y), 5.0, Color(detail, pulse + 0.2))
		for t in 3:
			draw_line(Vector2(x - 4.0 + t * 4.0, y + 5.0), Vector2(x - 4.0 + t * 4.0 + sin(time * 2.0 + t) * 4.0, y + 25.0), Color(detail, pulse), 1.5, true)


# Little background fish swimming across in groups.
func _draw_fish_schools(size: Vector2, color: Color) -> void:
	var fish_color := Color(color, 0.45)
	for school in schools:
		var span := size.x + 400.0
		var lead := fposmod(time * school.y, span) - 200.0
		if school.y < 0.0:
			lead = size.x + 200.0 - fposmod(-time * school.y, span)
		var facing := signf(school.y)
		for i in int(school.z):
			var pos := Vector2(lead - facing * (i % 3) * 26.0 - facing * i * 8.0, school.x + (i % 3 - 1) * 18.0 + sin(time * 2.0 + i) * 4.0)
			_draw_ellipse(pos, 11.0, 5.0, fish_color)
			var wag := sin(time * 10.0 + i) * 2.0
			draw_colored_polygon(PackedVector2Array([pos - Vector2(facing * 9.0, 0.0), pos - Vector2(facing * 17.0, 6.0 + wag),
				pos - Vector2(facing * 17.0, -6.0 + wag)]), fish_color)


# Rocks, starfish and shells resting on the sea floor.
func _draw_floor_things(floor_y: float, sand: Color, detail: Color) -> void:
	var star_color := Color("ff9f7a") if scene != "deep" else sand.lightened(0.15)
	for thing in floor_things:
		var base := Vector2(thing.x, _floor_at(thing.x, floor_y) + 6.0)
		match int(thing.z):
			0:
				_draw_rock(base, thing.y * 1.6, thing.y, sand.darkened(0.3), detail)
			1:
				var points := PackedVector2Array()
				for i in 10:
					var r := thing.y * (0.5 if i % 2 == 0 else 0.22)
					points.append(base + Vector2.from_angle(-PI / 2.0 + i * PI / 5.0) * r)
				draw_colored_polygon(points, star_color)
			_:
				var shell := PackedVector2Array([base])
				for i in 9:
					shell.append(base + Vector2.from_angle(PI + i * PI / 8.0) * thing.y * 0.5)
				draw_colored_polygon(shell, sand.lerp(detail, 0.5))
				for i in 4:
					draw_line(base, base + Vector2.from_angle(PI + (i + 0.5) * PI / 4.0) * thing.y * 0.45, sand.darkened(0.2), 1.5, true)


# A bubbling vent on the deep sea floor.
func _draw_vent(floor_y: float, sand: Color, detail: Color) -> void:
	var base := Vector2(vent_x, _floor_at(vent_x, floor_y) + 8.0)
	draw_colored_polygon(PackedVector2Array([base + Vector2(-45.0, 10.0), base + Vector2(-14.0, -70.0),
		base + Vector2(14.0, -70.0), base + Vector2(45.0, 10.0)]), sand.darkened(0.35))
	draw_circle(base + Vector2(0.0, -70.0), 10.0, Color(Color("ff8a4a"), 0.5 + 0.3 * sin(time * 3.0)))
	for k in 8:
		var phase := fposmod(time * 0.25 + k / 8.0, 1.0)
		var pos := base + Vector2(sin(phase * 6.0 + k) * 20.0 * phase, -70.0 - phase * 260.0)
		draw_circle(pos, 10.0 + phase * 30.0, Color(detail, 0.12 * (1.0 - phase)))


# Swaying anemones between the coral.
func _draw_anemones(size: Vector2, floor_y: float) -> void:
	var colors := [Color("ff9fd0"), Color("ffd166"), Color("9fe6ff")]
	for k in 5:
		var x := size.x * (k + 0.75) / 5.5
		var base := Vector2(x, _floor_at(x, floor_y) + 6.0)
		var color: Color = colors[k % colors.size()]
		draw_circle(base, 12.0, color.darkened(0.25))
		for t in 9:
			var a := -PI / 2.0 + (t - 4) * 0.28 + sin(time * 1.5 + t * 0.5 + k) * 0.15
			var tip := base + Vector2.from_angle(a) * 34.0
			draw_line(base, tip, color, 5.0, true)
			draw_circle(tip, 3.5, color.lightened(0.3))


# A far-off mountain range behind the hills.
func _draw_mountains(size: Vector2, ground: float) -> void:
	var color := Color(planet["hills"]).lerp(Color(planet["sky_bottom"]), 0.55)
	var points := PackedVector2Array()
	for i in 17:
		var x := size.x * i / 16.0
		var peak := 90.0 + fposmod(i * 37.0 + flora.size() * 13.0, 70.0)
		points.append(Vector2(x, ground - 60.0 - (peak if i % 2 == 0 else peak * 0.45)))
	points.append(Vector2(size.x, ground))
	points.append(Vector2(0.0, ground))
	draw_colored_polygon(points, color)


func _draw_sky_thing(size: Vector2, detail: Color) -> void:
	match planet["sky_thing"]:
		"ringed":
			var center := Vector2(size.x * 0.2, size.y * 0.16)
			draw_circle(center, 42.0, Color(Color(planet["hills"]), 0.6))
			draw_arc(center, 68.0, -0.3, PI + 0.3, 32, Color(detail, 0.5), 5.0, true)
		"moons":
			draw_circle(Vector2(size.x * 0.25, size.y * 0.14), 26.0, Color(detail, 0.5))
			draw_circle(Vector2(size.x * 0.33, size.y * 0.24), 14.0, Color(Color("ffb3e6"), 0.55))
		"aurora":
			var colors := [Color("7dffb2"), Color("8fd1ff"), Color("d59bff")]
			for band in 3:
				var points := PackedVector2Array()
				for i in 25:
					var x := size.x * i / 24.0
					points.append(Vector2(x, size.y * (0.12 + band * 0.06) + sin(x * 0.008 + time * 0.4 + band) * 30.0))
				var band_color: Color = colors[band]
				draw_polyline(points, Color(band_color, 0.18 + 0.08 * sin(time * 0.6 + band)), 26.0, true)


# A distant flock flapping across the sky.
func _draw_flock(size: Vector2, color: Color) -> void:
	var lead := fposmod(time * flock_speed, size.x + 400.0) - 200.0
	for i in 5:
		var pos := Vector2(lead - (i % 3) * 30.0 - i * 10.0, flock_y + (i % 2) * 18.0 + i * 4.0)
		var flap := sin(time * 6.0 + i) * 5.0
		draw_polyline(PackedVector2Array([pos + Vector2(-9.0, -3.0 - flap), pos, pos + Vector2(9.0, -3.0 - flap)]), color, 2.5, true)


func _draw_rock(base: Vector2, width: float, height: float, color: Color, detail: Color) -> void:
	var points := PackedVector2Array()
	for i in 13:
		var a := PI + PI * i / 12.0
		points.append(base + Vector2(cos(a) * width * 0.5, sin(a) * height * (1.0 + 0.08 * (i % 3))))
	draw_colored_polygon(points, color)
	draw_line(base + Vector2(-width * 0.2, -height * 0.7), base + Vector2(width * 0.05, -height * 0.8), Color(detail, 0.35), 3.0, true)


# Each planet has its own plants: palms, cacti, glowing mushrooms or ice crystals.
func _draw_flora(base: Vector2, scale_amount: float, variety: float, detail: Color) -> void:
	var hills: Color = planet["hills"]
	var s := scale_amount
	match planet["flora"]:
		"palm":
			var top := base + Vector2(30.0 * s * (variety - 0.5), -150.0 * s)
			var trunk := PackedVector2Array()
			for i in 7:
				var t := i / 6.0
				trunk.append(base.lerp(top, t) + Vector2(sin(t * PI) * 18.0 * s, 0.0))
			draw_polyline(trunk, hills.darkened(0.35), 10.0 * s, true)
			for k in 6:
				var a := -PI / 2.0 + (k - 2.5) * 0.55 + sin(time * 1.2 + k) * 0.05
				var middle := top + Vector2.from_angle(a) * 40.0 * s
				var tip := top + Vector2.from_angle(a + 0.5 * signf(cos(a))) * 70.0 * s + Vector2(0.0, 25.0 * s)
				draw_polyline(PackedVector2Array([top, middle, tip]), Color("ff7fb0").lerp(hills, 0.3), 9.0 * s, true)
		"cactus":
			var color := Color("6f9a4a").lerp(hills, 0.25)
			var tall := 120.0 * s
			draw_line(base, base - Vector2(0.0, tall), color, 24.0 * s, true)
			draw_circle(base - Vector2(0.0, tall), 12.0 * s, color)
			for side in [-1.0, 1.0]:
				var elbow := base + Vector2(side * 28.0 * s, -tall * (0.45 + variety * 0.2 * side))
				draw_line(base + Vector2(0.0, -tall * 0.4), elbow, color, 14.0 * s, true)
				draw_line(elbow, elbow - Vector2(0.0, 35.0 * s), color, 14.0 * s, true)
				draw_circle(elbow - Vector2(0.0, 35.0 * s), 7.0 * s, color)
			if variety > 0.6:
				draw_circle(base - Vector2(0.0, tall + 10.0 * s), 7.0 * s, Color("ff7aa8"))
		"mushroom":
			var tall := 110.0 * s
			var cap := base - Vector2(0.0, tall)
			draw_line(base, cap, hills.lightened(0.3), 16.0 * s, true)
			var points := PackedVector2Array()
			for i in 17:
				var a := PI + PI * i / 16.0
				points.append(cap + Vector2(cos(a) * 60.0 * s, sin(a) * 40.0 * s))
			draw_colored_polygon(points, hills.lerp(Color("7a4fd6"), 0.5))
			for k in 4:
				var pulse := 0.5 + 0.5 * sin(time * 1.5 + k + variety * 6.0)
				var spot := cap + Vector2((k - 1.5) * 26.0 * s, -18.0 * s + absf(k - 1.5) * 8.0 * s)
				draw_circle(spot, 9.0 * s * (1.0 + pulse * 0.6), Color(detail, 0.15 * pulse))
				draw_circle(spot, 5.0 * s, Color(detail, 0.5 + 0.5 * pulse))
		"crystal":
			for k in 3:
				var x := (k - 1) * 22.0 * s
				var tall := (70.0 + 60.0 * fposmod(variety * (k + 1) * 3.0, 1.0)) * s
				var tip := base + Vector2(x + (k - 1) * 18.0 * s, -tall)
				var color := Color(Color("bfe6ff").lerp(Color("d6c2ff"), float(k) / 2.0), 0.75)
				draw_colored_polygon(PackedVector2Array([base + Vector2(x - 14.0 * s, 0.0), tip, base + Vector2(x + 14.0 * s, 0.0)]), color)
				draw_line(base + Vector2(x, 0.0), tip, Color(detail, 0.6 + 0.3 * sin(time * 2.0 + k)), 2.0, true)


# The height of the wavy sea floor at any x, matching the drawn floor exactly.
func _floor_at(x: float, floor_y: float) -> float:
	var width := get_viewport_rect().size.x
	var position_along := clampf(x / width * 32.0, 0.0, 32.0)
	var i := floori(position_along)
	var t := position_along - i
	var left := floor_y + sin(i * 0.9) * 10.0
	var right := floor_y + sin((i + 1) * 0.9) * 10.0
	return lerpf(left, right, t)

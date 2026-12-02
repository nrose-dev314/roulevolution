class_name Backdrop
extends Node2D

# Each lineage happens on one of these planets.
const PLANETS: Array[Dictionary] = [
	{"name": "Pink Sea World", "water_top": Color("e98fb3"), "water_bottom": Color("4a1f42"),
		"sky_top": Color("ffd1e3"), "sky_bottom": Color("f29bbd"), "ground": Color("6e3554"),
		"hills": Color("a9577f"), "detail": Color("ffe8f2")},
	{"name": "Twin-Sun Desert", "water_top": Color("4fb0b5"), "water_bottom": Color("16404c"),
		"sky_top": Color("f3a95e"), "sky_bottom": Color("ffe2a8"), "ground": Color("b9783f"),
		"hills": Color("d99757"), "detail": Color("fff3d6")},
	{"name": "Glowing Fungal Jungle", "water_top": Color("49b89c"), "water_bottom": Color("0f2f30"),
		"sky_top": Color("241d4a"), "sky_bottom": Color("6a4fa3"), "ground": Color("2c5537"),
		"hills": Color("46377a"), "detail": Color("c8ff9e")},
	{"name": "Frozen Methane Plains", "water_top": Color("7cc6f2"), "water_bottom": Color("16305a"),
		"sky_top": Color("1b2850"), "sky_bottom": Color("7aa3d6"), "ground": Color("d6e4f2"),
		"hills": Color("93afd4"), "detail": Color("ffffff")},
]

var planet: Dictionary = PLANETS[0]
var scene := "water"  # water, deep, reef, land or sky
var time := 0.0
var bubbles: Array[Vector2] = []
var clouds: Array[Vector2] = []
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

	# Swaying plants growing from the sea floor.
	for k in 7:
		var base_x := size.x * (k + 0.5) / 7.0
		var height := 120.0 + (k % 3) * 40.0
		var points := PackedVector2Array()
		for s in 9:
			var t := s / 8.0
			var sway := sin(time * 1.2 + k + t * 3.0) * 18.0 * t
			points.append(Vector2(base_x + sway, floor_y - t * height))
		draw_polyline(points, plant_color, 7.0, true)

	var sea_floor := PackedVector2Array()
	for i in 33:
		var x := size.x * i / 32.0
		sea_floor.append(Vector2(x, floor_y + sin(i * 0.9) * 10.0))
	sea_floor.append(Vector2(size.x, size.y))
	sea_floor.append(Vector2(0.0, size.y))
	draw_colored_polygon(sea_floor, sand)
	if scene == "reef":
		_draw_coral(size, floor_y)

	var bubble_color := Color(detail, 0.5)
	if scene == "deep":
		bubble_color = Color(detail, 0.25 + 0.15 * sin(time * 2.0))  # Faint glowing specks.
	for i in bubbles.size():
		draw_arc(bubbles[i], 4.0 + i % 4, 0.0, TAU, 12, bubble_color, 2.0, true)


func _draw_land(size: Vector2) -> void:
	var ground := ground_y()
	_draw_gradient(Rect2(0.0, 0.0, size.x, ground), planet["sky_top"], planet["sky_bottom"])
	var detail: Color = planet["detail"]

	draw_circle(Vector2(size.x * 0.8, size.y * 0.18), 50.0, Color(detail, 0.85))
	if planet["name"] == "Twin-Sun Desert":
		draw_circle(Vector2(size.x * 0.68, size.y * 0.12), 28.0, Color(detail, 0.85))

	var cloud_color := Color(detail, 0.6)
	for cloud in clouds:
		_draw_ellipse(cloud, 70.0, 22.0, cloud_color)
		_draw_ellipse(cloud + Vector2(35.0, -12.0), 45.0, 20.0, cloud_color)

	var hills := PackedVector2Array()
	for i in 41:
		var x := size.x * i / 40.0
		hills.append(Vector2(x, ground - 60.0 - sin(x * 0.004 + 1.0) * 40.0 - sin(x * 0.011) * 15.0))
	hills.append(Vector2(size.x, ground))
	hills.append(Vector2(0.0, ground))
	draw_colored_polygon(hills, planet["hills"])

	draw_rect(Rect2(0.0, ground, size.x, size.y - ground), planet["ground"])
	var ground_color: Color = planet["ground"]
	var grass_color := ground_color.lerp(detail, 0.35)
	for i in 48:
		var x := size.x * i / 48.0 + 8.0
		draw_line(Vector2(x, ground), Vector2(x + 4.0, ground - 10.0), grass_color, 3.0, true)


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
		var base := Vector2(size.x * (k + 0.3) / 9.0, floor_y + 4.0)
		var color: Color = colors[k % colors.size()]
		for b in 4:
			var reach := 40.0 + (k + b) % 3 * 20.0
			var tip := base + Vector2.from_angle(-PI / 2.0 + (b - 1.5) * 0.4) * reach
			draw_line(base, tip, color, 8.0, true)
			draw_circle(tip, 7.0, color)

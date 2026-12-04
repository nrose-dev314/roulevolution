class_name Backdrop
extends Node2D

# Every lineage gets its own planet, built from random parts: colors, the shape
# of the land, plants, things in the sky, the air and the climate. Weather and
# time of day change from one generation to the next.

const COLOR_NAMES := [[0.0, "Crimson"], [0.04, "Coral"], [0.08, "Amber"], [0.13, "Golden"], [0.2, "Lime"],
	[0.3, "Emerald"], [0.43, "Teal"], [0.53, "Azure"], [0.63, "Cobalt"], [0.72, "Violet"], [0.82, "Magenta"],
	[0.9, "Rose"], [0.97, "Crimson"]]
const TERRAINS := ["hills", "peaks", "plains", "mesas", "craters", "floating"]
const TERRAIN_NAMES := {"hills": "Hills", "peaks": "Peaks", "plains": "Plains", "mesas": "Mesas",
	"craters": "Craters", "floating": "Skylands"}
const FLORAS := ["palm", "cactus", "mushroom", "crystal", "fern", "bubble", "coral_tree", "spiral"]
const FLORA_NAMES := {"palm": "Palm", "cactus": "Cactus", "mushroom": "Mushroom", "crystal": "Crystal",
	"fern": "Fern", "bubble": "Bubble-Tree", "coral_tree": "Coral-Tree", "spiral": "Spiral"}
const SKY_OBJECTS := ["none", "twin_suns", "ringed", "moons", "comet", "shattered", "gas_giant"]
const ATMOSPHERES := ["clear", "clear", "clear", "toxic", "eclipse"]
const CLIMATES := ["mild", "mild", "cold", "hot"]
const CLIMATE_NAMES := {"mild": "", "cold": "Frozen ", "hot": "Scorching "}
const WATER_HUES := [0.48, 0.55, 0.6, 0.92, 0.38, 0.75]
# Biomes add their own ground, details and effects. "open" is the plain version.
const LAND_BIOMES := {"open": 3.0, "swamp": 1.0, "volcanic": 1.0, "forest": 1.0, "cave": 1.0, "tundra": 1.0,
	"canyon": 1.0, "beach": 1.0}
const BIOME_NAMES := {"swamp": "Swamp", "volcanic": "Volcanoes", "forest": "Forest", "cave": "Caves",
	"tundra": "Tundra", "canyon": "Canyon", "beach": "Shores"}
const WATER_BIOMES := {"open": 2.0, "kelp": 1.0, "iceberg": 1.0, "vents": 1.0}
const SKY_BIOMES := {"open": 2.0, "clouds": 1.0, "gas_giant": 1.0}

# Time of day moves along this loop over a lineage.
const TIMES := ["dawn", "day", "day", "sunset", "night", "night"]
# How likely each kind of weather is.
const LAND_WEATHER := {"clear": 5.0, "rain": 1.0, "storm": 0.6, "snow": 1.0, "fog": 1.0, "wind": 1.0,
	"ash": 0.6, "pollen": 0.7, "meteors": 1.0}
const WATER_WEATHER := {"clear": 3.0, "marine_snow": 2.0, "current": 1.0, "murky": 1.0}

var planet := {}
var scene := "water"  # water, deep, reef, land or sky
var time_of_day := "day"
var time_index := 1
var weather := "clear"
var particles: Array[Vector2] = []  # Raindrops, snowflakes, leaves and so on.
var ambient: Array[Vector2] = []  # Biome extras: falling leaves, embers, fireflies, cave dust.
var maturity := 1.0  # 0 = a young, barren world; 1 = lush and full of life.
var terrain_seed := 0.0
var islands: Array[Vector3] = []  # Floating islands: x, y and size.
var time := 0.0
var bubbles: Array[Vector2] = []
var clouds: Array[Vector2] = []
var stars: Array[Vector2] = []
var flora: Array[Vector3] = []  # x, size and a random value for each plant.
var rocks: Array[Vector3] = []  # x, width and height.
var floor_things: Array[Vector3] = []  # Sea floor rocks and starfish: x, size, kind.
var schools: Array[Vector3] = []  # Background fish: y, speed (negative swims left), count.
var flock_y := 120.0
var flock_speed := 40.0
var vent_x := 300.0
var show_life := false  # Background fish, birds and glowing critters appear only after life has spread.
var rng := RandomNumberGenerator.new()


# Builds a new planet for a new lineage.
func setup(seed_value: int) -> void:
	rng.seed = seed_value
	planet = _make_planet()
	var size := get_viewport_rect().size
	bubbles.clear()
	clouds.clear()
	for i in Settings.amount(18):
		bubbles.append(Vector2(rng.randf() * size.x, rng.randf() * size.y))
	for i in 6:
		clouds.append(Vector2(rng.randf() * size.x, rng.randf_range(0.08, 0.4) * size.y))
	stars.clear()
	for i in Settings.amount(60):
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
	terrain_seed = rng.randf() * 100.0
	islands.clear()
	for i in 3:
		islands.append(Vector3(size.x * (i + 0.2 + rng.randf() * 0.6) / 3.0, size.y * rng.randf_range(0.25, 0.45), rng.randf_range(0.7, 1.3)))
	ambient.clear()
	for i in Settings.amount(40):
		ambient.append(Vector2(rng.randf() * size.x, rng.randf() * size.y))
	time_index = rng.randi_range(0, TIMES.size() - 1)
	time_of_day = TIMES[time_index]
	weather = "clear"


func _make_planet() -> Dictionary:
	var climate: String = CLIMATES[rng.randi_range(0, CLIMATES.size() - 1)]
	var terrain: String = TERRAINS[rng.randi_range(0, TERRAINS.size() - 1)]
	var land_biome := _weighted_pick(LAND_BIOMES)
	var water_biome := _weighted_pick(WATER_BIOMES)
	var sky_biome := _weighted_pick(SKY_BIOMES)
	# Some biomes only make sense in some climates.
	if land_biome == "tundra":
		climate = "cold"
	elif land_biome == "volcanic" and climate == "cold":
		climate = "hot"
	if water_biome == "iceberg" and climate == "hot":
		water_biome = "kelp"
	var flora_kind: String = FLORAS[rng.randi_range(0, FLORAS.size() - 1)]
	var hue := rng.randf()
	if climate == "hot":
		hue = lerpf(hue, 0.07, 0.5)  # Hot worlds lean toward warm colors.
	var land_sat := rng.randf_range(0.3, 0.55)
	var hills := Color.from_hsv(hue, land_sat, 0.6)
	var ground := Color.from_hsv(fposmod(hue + 0.04, 1.0), land_sat + 0.05, 0.42)
	if climate == "cold":
		hills = Color.from_hsv(hue, 0.15, 0.85)  # Snowy and pale.
		ground = Color.from_hsv(hue, 0.1, 0.92)
	var water_hue: float = WATER_HUES[rng.randi_range(0, WATER_HUES.size() - 1)]
	var sky_hue := fposmod(hue + rng.randf_range(-0.2, 0.2), 1.0)
	if rng.randf() < 0.3:
		sky_hue = fposmod(sky_hue + 0.5, 1.0)  # Sometimes a sky in a clashing color.
	return {
		"name": "%s%s %s %s" % [CLIMATE_NAMES[climate], _color_name(hue), FLORA_NAMES[flora_kind],
			BIOME_NAMES.get(land_biome, TERRAIN_NAMES[terrain])],
		"climate": climate,
		"land_biome": land_biome,
		"water_biome": water_biome,
		"sky_biome": sky_biome,
		"terrain": terrain,
		"flora": flora_kind,
		"sky_object": SKY_OBJECTS[rng.randi_range(0, SKY_OBJECTS.size() - 1)],
		"atmosphere": ATMOSPHERES[rng.randi_range(0, ATMOSPHERES.size() - 1)],
		"sky_hue": sky_hue,
		"hills": hills,
		"ground": ground,
		"detail": Color.from_hsv(hue, 0.12, 1.0),
		"plant": Color.from_hsv(fposmod(hue + rng.randf_range(0.25, 0.75), 1.0), 0.55, 0.85),
		"water_top": Color.from_hsv(water_hue, 0.45, 0.8),
		"water_bottom": Color.from_hsv(water_hue, 0.65, 0.28),
	}


func _color_name(hue: float) -> String:
	var result: String = COLOR_NAMES[0][1]
	for entry in COLOR_NAMES:
		if hue >= entry[0]:
			result = entry[1]
	return result


func get_planet_name() -> String:
	return planet["name"]


func set_scene(new_scene: String) -> void:
	scene = new_scene
	queue_redraw()


# Each generation, time moves on a little and the weather changes.
func roll_conditions(first: bool) -> void:
	if not first and rng.randf() < 0.6:
		time_index = (time_index + 1) % TIMES.size()
	time_of_day = TIMES[time_index]
	weather = _weighted_pick(WATER_WEATHER if _underwater() else LAND_WEATHER)
	var climate: String = planet["climate"]
	if weather == "meteors" and time_of_day != "night":
		weather = "clear"
	if (weather == "rain" or weather == "storm") and climate == "cold":
		weather = "snow"
	if weather == "snow" and climate == "hot":
		weather = "ash"
	if _shows_land():
		var biome := _land_biome()
		if biome == "cave":
			weather = "clear"  # No weather underground; drips instead.
		elif biome == "volcanic" and rng.randf() < 0.35:
			weather = "ash"
		elif biome == "swamp" and rng.randf() < 0.3:
			weather = "fog"
	var size := get_viewport_rect().size
	particles.clear()
	for i in Settings.amount(90):
		particles.append(Vector2(rng.randf() * size.x, rng.randf() * size.y))


func _weighted_pick(table: Dictionary) -> String:
	var total := 0.0
	for key in table:
		total += float(table[key])
	var roll := rng.randf() * total
	for key in table:
		roll -= float(table[key])
		if roll <= 0.0:
			return key
	return "clear"


# The land biome for the current scene. Flyers never fly inside a cave.
func _land_biome() -> String:
	var biome: String = planet["land_biome"]
	if scene == "sky" and biome == "cave":
		return "open"
	return biome


# True when the scene shows land (on the ground, or in an open sky above it).
func _shows_land() -> bool:
	return scene == "land" or (scene == "sky" and planet["sky_biome"] == "open")


# Young worlds look bare and dusty; they fill in with color as life spreads.
func _barren(color: Color) -> Color:
	return color.lerp(Color("7a6a5c"), clampf(0.55 - maturity * 0.9, 0.0, 0.55))


func _hills_color() -> Color:
	var color := Color(planet["hills"])
	match _land_biome():
		"volcanic":
			color = color.lerp(Color("3a3030"), 0.55)
		"tundra":
			color = Color("dfe9f5").lerp(color, 0.2)
		"canyon":
			color = color.lerp(Color("b5653a"), 0.45)
		"swamp":
			color = color.lerp(Color("4f5a35"), 0.35)
	return _lit(_barren(color))


func _ground_color() -> Color:
	var color := Color(planet["ground"])
	match _land_biome():
		"swamp":
			color = color.lerp(Color("4a4a2e"), 0.5)
		"volcanic":
			color = color.lerp(Color("2b2626"), 0.65)
		"tundra":
			color = Color("e6eef7").lerp(color, 0.15)
		"beach":
			color = Color("e8d49a").lerp(color, 0.25)
		"canyon":
			color = color.lerp(Color("a0522d"), 0.35)
	return _lit(_barren(color))


func is_night() -> bool:
	return time_of_day == "night"


func _underwater() -> bool:
	return scene == "water" or scene == "deep" or scene == "reef"


# Colors the land and water to match the time of day and the air.
func _lit(color: Color) -> Color:
	var result := color
	match time_of_day:
		"night":
			result = color.darkened(0.45).lerp(Color("1a2250"), 0.2)
		"sunset":
			result = color.lerp(Color("ff8a50"), 0.18)
		"dawn":
			result = color.lerp(Color("ffb3c8"), 0.12)
	if planet["atmosphere"] == "toxic":
		result = result.lerp(Color("9be35a"), 0.12)
	elif planet["atmosphere"] == "eclipse" and not is_night():
		result = result.darkened(0.25)
	return result


# The top and bottom colors of the sky.
func _sky_colors() -> Array[Color]:
	var hue: float = planet["sky_hue"]
	var top := Color.from_hsv(hue, 0.45, 0.92)
	var bottom := Color.from_hsv(hue, 0.2, 1.0)
	match time_of_day:
		"dawn":
			top = Color.from_hsv(hue, 0.35, 0.75)
			bottom = Color.from_hsv(0.95, 0.3, 1.0)
		"sunset":
			top = Color.from_hsv(0.72, 0.45, 0.5)
			bottom = Color.from_hsv(0.07, 0.6, 1.0)
		"night":
			top = Color.from_hsv(hue, 0.6, 0.12)
			bottom = Color.from_hsv(hue, 0.5, 0.32)
	if planet["atmosphere"] == "toxic":
		top = top.lerp(Color("9be35a"), 0.35)
		bottom = bottom.lerp(Color("c8ff7a"), 0.45)
	elif planet["atmosphere"] == "eclipse" and not is_night():
		top = top.darkened(0.45)
		bottom = bottom.darkened(0.3)
	if weather == "storm":
		top = top.lerp(Color("2e3140"), 0.6)
		bottom = bottom.lerp(Color("5a5f70"), 0.6)
	var colors: Array[Color] = [top, bottom]
	return colors


# Whether there's solid ground to land and walk on. Above the clouds or inside
# a gas giant, flyers stay in the air.
func has_ground() -> bool:
	return not (scene == "sky" and planet["sky_biome"] != "open")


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
		cloud.x += (40.0 if weather == "wind" else 12.0) * delta
		if cloud.x > size.x + 150.0:
			cloud.x = -150.0
		clouds[i] = cloud
	_move_particles(delta, size)
	_move_ambient(delta, size)
	queue_redraw()


func _move_particles(delta: float, size: Vector2) -> void:
	for i in particles.size():
		var p := particles[i]
		match weather:
			"rain":
				p += Vector2(140.0, 700.0) * delta
			"storm":
				p += Vector2(260.0, 900.0) * delta
			"snow":
				p += Vector2(sin(time + i) * 20.0, 45.0) * delta
			"ash":
				p += Vector2(10.0, 30.0) * delta
			"pollen":
				p += Vector2(25.0, sin(time * 0.8 + i) * 12.0) * delta
			"wind":
				p += Vector2(240.0, 30.0 + sin(time * 2.0 + i) * 40.0) * delta
			"marine_snow":
				p += Vector2(sin(time * 0.5 + i) * 6.0, 18.0) * delta
			"current":
				p += Vector2(260.0, 0.0) * delta
		p.x = fposmod(p.x + 50.0, size.x + 100.0) - 50.0
		p.y = fposmod(p.y, size.y)
		particles[i] = p


func _draw() -> void:
	var size := get_viewport_rect().size
	if _underwater():
		_draw_water(size)
	elif scene == "sky" and planet["sky_biome"] != "open":
		_draw_sky_biome(size)
	else:
		_draw_land(size)
	_draw_ambient(size)
	_draw_weather(size)


func _draw_water(size: Vector2) -> void:
	var top: Color = _lit(planet["water_top"])
	var bottom: Color = _lit(planet["water_bottom"])
	var sand: Color = _lit(planet["ground"])
	var plant_color: Color = _lit(planet["hills"])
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
	var water_biome: String = planet["water_biome"]
	if water_biome == "iceberg" and scene != "deep":
		top = top.lerp(Color("bfe6ff"), 0.3)
		bottom = bottom.lerp(Color("163a5a"), 0.3)
	_draw_gradient(Rect2(Vector2.ZERO, size), top, bottom)
	var floor_y := size.y * 0.88
	if scene == "deep":
		if show_life:
			_draw_deep_glows(size, detail)
	elif not is_night():
		_draw_light_rays(size, detail)
	if water_biome == "iceberg" and scene != "deep":
		_draw_icebergs(size)
	if show_life:
		_draw_fish_schools(size, bottom.lerp(top, 0.3).darkened(0.25))

	# Swaying plants growing from the sea floor. Fewer on a young world.
	var plant_count := clampi(int(ceil(7.0 * clampf((maturity + 0.1) / 0.6, 0.3, 1.0))), 2, 7)
	if water_biome == "kelp" and scene != "deep":
		_draw_kelp_forest(size, floor_y, plant_color, top)
		plant_count = 0
	for k in plant_count:
		var base_x := size.x * (k + 0.5) / plant_count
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
		if water_biome == "vents":
			_draw_vent_field(size, floor_y, sand, detail)
		else:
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
	var biome := _land_biome()
	if biome == "cave":
		_draw_cave(size, ground)
		return
	var sky := _sky_colors()
	_draw_gradient(Rect2(0.0, 0.0, size.x, ground), sky[0], sky[1])
	var detail: Color = planet["detail"]
	_draw_sky_above(size)

	match biome:
		"canyon":
			_draw_canyon(size, ground)
		"beach":
			_draw_beach_sea(size, ground)
		"volcanic":
			_draw_volcano(size, ground)
			_draw_terrain(size, ground)
		"forest":
			_draw_mountains(size, ground)
			_draw_tree_row(size, ground, true)
			_draw_terrain(size, ground)
			_draw_tree_row(size, ground, false)
			if not is_night():
				_draw_forest_beams(size, ground)
		"swamp":
			_draw_mountains(size, ground)
			_draw_terrain(size, ground)
			_draw_willows(size, ground)
		"tundra":
			_draw_mountains(size, ground)
			_draw_ice_spires(size, ground, true)
			_draw_terrain(size, ground)
		_:
			_draw_mountains(size, ground)
			_draw_terrain(size, ground)
	if maturity < 0.4:
		_draw_steam(size, ground)

	# Plants spread as the world matures: small ones first, big ones later.
	var shown := int(ceil(flora.size() * clampf((maturity - 0.1) / 0.5, 0.2, 1.0)))
	for i in mini(shown, flora.size()):
		var plant := flora[i]
		_draw_flora(Vector2(plant.x, ground + 4.0), plant.y * (0.75 if scene == "sky" else 1.0), plant.z, detail)

	var ground_color := _ground_color()
	draw_rect(Rect2(0.0, ground, size.x, size.y - ground), ground_color)
	match biome:
		"swamp":
			_draw_swamp_ground(size, ground, ground_color)
		"volcanic":
			_draw_lava_cracks(size, ground)
		"tundra":
			_draw_tundra_ground(size, ground)
		"beach":
			_draw_beach_ground(size, ground, ground_color)
		_:
			var grass_color := ground_color.lerp(detail, 0.35)
			for i in 48:
				var x := size.x * i / 48.0 + 8.0
				draw_line(Vector2(x, ground), Vector2(x + 4.0, ground - 10.0), grass_color, 3.0, true)
	for rock in rocks:
		_draw_rock(Vector2(rock.x, ground + 6.0), rock.y, rock.z, ground_color.darkened(0.25), detail)
	if biome == "forest":
		for i in 30:  # Fallen leaves.
			var x := fposmod(i * 131.0 + terrain_seed * 9.0, size.x)
			draw_circle(Vector2(x, ground + 12.0 + (i % 5) * 12.0), 3.0, _lit(Color(planet["plant"])).lerp(Color("b5651d"), 0.5))
	# Little flowers dotted along the ground; many more once the world is lush.
	if biome != "volcanic" and biome != "tundra":
		var flowers := 14 if maturity < 0.7 else 34
		for i in flowers:
			var x := fposmod(i * 197.0 + rocks.size() * 61.0, size.x)
			var y := ground + 18.0 + (i % 4) * 14.0
			draw_circle(Vector2(x, y), 4.0, ground_color.lerp(detail, 0.6))
			draw_circle(Vector2(x, y), 1.8, ground_color.lerp(_lit(planet["plant"]), 0.5))


# Stars, aurora, sky objects, sun or moon, clouds and birds.
func _draw_sky_above(size: Vector2) -> void:
	var detail: Color = planet["detail"]
	if is_night():
		for i in stars.size():
			var twinkle := 0.4 + 0.4 * sin(time * (1.0 + i % 5 * 0.4) + i)
			draw_circle(stars[i], 1.5 + i % 3 * 0.6, Color(1.0, 1.0, 0.95, twinkle))
		if planet["climate"] == "cold":
			_draw_aurora(size)
	_draw_sky_object(size, detail)
	_draw_sun_or_moon(size, detail)
	var cloud_color := Color(detail, 0.6)
	if is_night():
		cloud_color = Color(detail.darkened(0.6), 0.4)
	if weather == "storm":
		cloud_color = Color(0.3, 0.31, 0.37, 0.9)
	for cloud in clouds:
		_draw_ellipse(cloud, 70.0, 22.0, cloud_color)
		_draw_ellipse(cloud + Vector2(35.0, -12.0), 45.0, 20.0, cloud_color)
	if show_life and not is_night():
		_draw_flock(size, _lit(planet["hills"]).darkened(0.3))


# --- Planet parts: land shapes, sky objects and plants ---

func _draw_terrain(size: Vector2, ground: float) -> void:
	var color := _hills_color()
	var points := PackedVector2Array()
	var terrain: String = planet["terrain"]
	for i in 61:
		var x := size.x * i / 60.0
		var y := ground - 60.0 - sin(x * 0.004 + terrain_seed) * 40.0 - sin(x * 0.011) * 15.0
		match terrain:
			"peaks":
				y = ground - 50.0 - (i % 2) * (70.0 + fposmod(i * 37.0 + terrain_seed * 7.0, 110.0))
			"plains", "floating":
				y = ground - 25.0 - sin(x * 0.003 + terrain_seed) * 10.0
			"mesas":
				var block := int(x / 140.0 + terrain_seed) % 3
				y = ground - (130.0 if block == 0 else 30.0 + 10.0 * sin(x * 0.02))
			"craters":
				y = ground - 35.0
				for c in 3:
					var center := size.x * (c + 0.5) / 3.0 + sin(terrain_seed + c) * 80.0
					var d := (x - center) / 90.0
					y -= 45.0 * exp(-pow(absf(d) - 1.0, 2) * 6.0)  # The raised rim around each crater.
		points.append(Vector2(x, y))
	points.append(Vector2(size.x, ground))
	points.append(Vector2(0.0, ground))
	draw_colored_polygon(points, color)
	if terrain == "floating" or (scene == "sky" and terrain == "peaks"):
		_draw_islands(color)


# Chunks of land floating in the sky, with waterfalls pouring off.
func _draw_islands(color: Color) -> void:
	var rock := _lit(planet["ground"]).darkened(0.2)
	var water := Color(_lit(planet["water_top"]), 0.45)
	for k in islands.size():
		var island := islands[k]
		var s := island.z
		var center := Vector2(island.x, island.y + sin(time * 0.5 + k) * 6.0)
		draw_line(center + Vector2(45.0 * s, 4.0), Vector2(center.x + 45.0 * s, ground_y()), water, 6.0 * s, true)
		draw_colored_polygon(PackedVector2Array([center + Vector2(-70.0 * s, 0.0), center + Vector2(70.0 * s, 0.0),
			center + Vector2(20.0 * s, 60.0 * s), center + Vector2(-5.0 * s, 85.0 * s), center + Vector2(-35.0 * s, 50.0 * s)]), rock)
		_draw_ellipse(center, 72.0 * s, 12.0 * s, color.lightened(0.1))


# A far-off mountain range behind the land.
func _draw_mountains(size: Vector2, ground: float) -> void:
	var color := _hills_color().lerp(_sky_colors()[1], 0.55)
	var points := PackedVector2Array()
	for i in 17:
		var x := size.x * i / 16.0
		var peak := 90.0 + fposmod(i * 37.0 + terrain_seed * 13.0, 70.0)
		points.append(Vector2(x, ground - 60.0 - (peak if i % 2 == 0 else peak * 0.45)))
	points.append(Vector2(size.x, ground))
	points.append(Vector2(0.0, ground))
	draw_colored_polygon(points, color)


func _draw_sun_or_moon(size: Vector2, detail: Color) -> void:
	if is_night():
		if planet["sky_object"] != "moons":
			var moon := Vector2(size.x * 0.78, size.y * 0.16)
			draw_circle(moon, 34.0, Color(detail, 0.9))
			draw_circle(moon + Vector2(-10.0, 6.0), 8.0, Color(detail.darkened(0.15), 0.9))
			draw_circle(moon + Vector2(9.0, -9.0), 5.0, Color(detail.darkened(0.15), 0.9))
		return
	# The sun sits low at dawn and sunset.
	var low := time_of_day != "day"
	var center := Vector2(size.x * 0.8, size.y * (0.42 if low else 0.18))
	var sun_color := Color("fff3c4") if not low else Color("ffb070")
	if planet["atmosphere"] == "eclipse":
		draw_circle(center, 66.0, Color(sun_color, 0.3))
		draw_circle(center, 54.0, Color(sun_color, 0.9))
		draw_circle(center, 50.0, Color("15121f"))
	else:
		draw_circle(center, 70.0, Color(sun_color, 0.25))
		draw_circle(center, 50.0, sun_color)
	if planet["sky_object"] == "twin_suns":
		draw_circle(center + Vector2(-130.0, -50.0), 40.0, Color(sun_color, 0.25))
		draw_circle(center + Vector2(-130.0, -50.0), 28.0, sun_color.lerp(Color("ffd6a0"), 0.5))


func _draw_sky_object(size: Vector2, detail: Color) -> void:
	var fade := 1.0 if is_night() else 0.6
	match planet["sky_object"]:
		"ringed":
			var center := Vector2(size.x * 0.2, size.y * 0.16)
			draw_circle(center, 42.0, Color(Color(planet["hills"]), 0.6 * fade + 0.1))
			draw_arc(center, 68.0, -0.3, PI + 0.3, 32, Color(detail, 0.5 * fade + 0.1), 5.0, true)
		"moons":
			draw_circle(Vector2(size.x * 0.25, size.y * 0.14), 26.0, Color(detail, 0.5 * fade + 0.2))
			draw_circle(Vector2(size.x * 0.33, size.y * 0.24), 14.0, Color(Color("ffb3e6"), 0.5 * fade + 0.2))
		"comet":
			var head := Vector2(size.x * 0.3, size.y * 0.15)
			for k in 12:
				var t := k / 11.0
				draw_circle(head + Vector2(-150.0, -45.0) * t, 10.0 * (1.0 - t * 0.6) + 2.0, Color(detail, 0.55 * (1.0 - t) * fade))
			draw_circle(head, 8.0, Color(1.0, 1.0, 1.0, 0.9 * fade))
		"shattered":
			# Pieces of a broken moon, slowly tumbling apart.
			var center := Vector2(size.x * 0.25, size.y * 0.17)
			for k in 6:
				var offset := Vector2.from_angle(k * 1.1 + time * 0.02) * (20.0 + k * 9.0)
				var piece := PackedVector2Array()
				for i in 5:
					piece.append(center + offset + Vector2.from_angle(i * TAU / 5.0 + k + time * 0.05) * (14.0 - k * 1.3) * (0.7 + 0.3 * (i % 2)))
				draw_colored_polygon(piece, Color(detail.darkened(0.15 + k * 0.03), 0.6 * fade + 0.2))
			for k in 10:
				draw_circle(center + Vector2.from_angle(k * 2.3) * (60.0 + k * 4.0), 2.0, Color(detail, 0.5 * fade))
		"gas_giant":
			# A huge striped planet rising behind the horizon.
			var center := Vector2(size.x * 0.18, size.y * 0.55)
			var radius := size.y * 0.42
			var base := Color.from_hsv(fposmod(float(planet["sky_hue"]) + 0.15, 1.0), 0.4, 0.85)
			draw_circle(center, radius, Color(base, 0.55 * fade + 0.15))
			# Stripes follow the planet's round edge, so none of them stick out.
			for k in 9:
				var top := (k - 4) * radius * 0.2 - radius * 0.045
				var bottom := top + radius * 0.09
				var band := base.darkened(0.2) if k % 2 == 0 else base.lightened(0.15)
				var stripe := PackedVector2Array()
				for i in 7:
					var y := lerpf(top, bottom, i / 6.0)
					stripe.append(center + Vector2(sqrt(maxf(radius * radius - y * y, 0.0)) * 0.99, y))
				for i in range(6, -1, -1):
					var y := lerpf(top, bottom, i / 6.0)
					stripe.append(center + Vector2(-sqrt(maxf(radius * radius - y * y, 0.0)) * 0.99, y))
				draw_colored_polygon(stripe, Color(band, 0.5 * fade + 0.1))


func _draw_aurora(size: Vector2) -> void:
	var colors := [Color("7dffb2"), Color("8fd1ff"), Color("d59bff")]
	for band in 3:
		var points := PackedVector2Array()
		for i in 25:
			var x := size.x * i / 24.0
			points.append(Vector2(x, size.y * (0.12 + band * 0.06) + sin(x * 0.008 + time * 0.4 + band) * 30.0))
		var band_color: Color = colors[band]
		draw_polyline(points, Color(band_color, 0.18 + 0.08 * sin(time * 0.6 + band)), 26.0, true)


# Each planet grows one kind of plant.
func _draw_flora(base: Vector2, scale_amount: float, variety: float, detail: Color) -> void:
	var hills := _lit(planet["hills"])
	var plant := _lit(planet["plant"])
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
				draw_polyline(PackedVector2Array([top, middle, tip]), plant, 9.0 * s, true)
		"cactus":
			var color := plant.lerp(_lit(Color("6f9a4a")), 0.5)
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
			draw_colored_polygon(points, plant)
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
				var color := Color(plant.lerp(Color.WHITE, 0.4 + 0.15 * k), 0.75)
				draw_colored_polygon(PackedVector2Array([base + Vector2(x - 14.0 * s, 0.0), tip, base + Vector2(x + 14.0 * s, 0.0)]), color)
				draw_line(base + Vector2(x, 0.0), tip, Color(detail, 0.6 + 0.3 * sin(time * 2.0 + k)), 2.0, true)
		"fern":
			for k in 7:
				var side := float(k - 3) / 3.0
				var frond := PackedVector2Array()
				for i in 8:
					var t := i / 7.0
					var sway := sin(time * 1.3 + k) * 6.0 * s * t
					frond.append(base + Vector2(side * 70.0 * s * t + sway, -110.0 * s * t * (1.0 - absf(side) * 0.4) + t * t * absf(side) * 50.0 * s))
				draw_polyline(frond, plant, 5.0 * s, true)
				for i in range(2, 7):
					var point := frond[i]
					var along := (frond[i] - frond[i - 1]).normalized()
					var across := along.rotated(PI / 2.0) * 12.0 * s * (1.0 - i / 8.0)
					draw_line(point - across, point + across, plant.darkened(0.1), 3.0 * s, true)
		"bubble":
			var top := base + Vector2(sin(time * 0.8 + variety * 5.0) * 4.0, -120.0 * s)
			draw_line(base, top, hills.darkened(0.3), 6.0 * s, true)
			for k in 6:
				var bob := sin(time * 1.5 + k) * 4.0 * s
				var center := top + Vector2.from_angle(k * 1.05 + variety) * 26.0 * s * float(k > 0) + Vector2(0.0, bob)
				var radius := (22.0 - k * 1.5) * s
				draw_circle(center, radius, Color(plant, 0.45))
				draw_arc(center, radius, 0.0, TAU, 20, Color(plant.lightened(0.3), 0.8), 2.0, true)
				draw_circle(center + Vector2(-radius * 0.35, -radius * 0.35), radius * 0.18, Color(1.0, 1.0, 1.0, 0.7))
		"coral_tree":
			var top := base + Vector2(0.0, -80.0 * s)
			draw_line(base, top, plant.darkened(0.15), 14.0 * s, true)
			for side in [-1.0, 1.0]:
				var branch := top + Vector2(side * 35.0 * s, -40.0 * s)
				draw_line(top, branch, plant.darkened(0.1), 10.0 * s, true)
				for twig in [-1.0, 1.0]:
					var tip := branch + Vector2((side * 12.0 + twig * 14.0) * s, -32.0 * s)
					draw_line(branch, tip, plant, 7.0 * s, true)
					draw_circle(tip, 6.0 * s, plant.lightened(0.2))
			draw_line(top, top + Vector2(0.0, -55.0 * s), plant, 9.0 * s, true)
			draw_circle(top + Vector2(0.0, -55.0 * s), 7.0 * s, plant.lightened(0.2))
		"spiral":
			var tall := 160.0 * s
			var sway := sin(time * 0.9 + variety * 4.0) * 10.0 * s
			var top := base + Vector2(sway, -tall)
			draw_polyline(PackedVector2Array([base, base.lerp(top, 0.5) + Vector2(-sway * 0.5, 0.0), top]), hills.darkened(0.25), 6.0 * s, true)
			var curl := PackedVector2Array()
			for k in 30:
				var t := k / 29.0
				curl.append(top + Vector2(0.0, -22.0 * s) + Vector2.from_angle(PI / 2.0 + t * TAU * 1.8) * 22.0 * s * (1.0 - t * 0.85))
			draw_polyline(curl, plant, 5.0 * s, true)


# --- Weather ---

func _draw_weather(size: Vector2) -> void:
	var detail: Color = planet["detail"]
	match weather:
		"rain", "storm":
			for p in particles:
				draw_line(p, p - Vector2(8.0, 28.0), Color(0.85, 0.9, 1.0, 0.45), 2.0, true)
			if weather == "storm":
				var flash := fposmod(time, 7.0)
				if flash < 0.15:
					draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 1.0, 1.0, 0.35 * (1.0 - flash / 0.15)))
		"snow":
			for i in particles.size():
				draw_circle(particles[i], 2.0 + i % 3, Color(1.0, 1.0, 1.0, 0.85))
		"ash":
			for i in particles.size():
				if i % 7 == 0:
					var glow := 0.5 + 0.5 * sin(time * 3.0 + i)
					draw_circle(particles[i], 2.5, Color(1.0, 0.55, 0.2, 0.5 + 0.4 * glow))  # Glowing embers.
				else:
					draw_circle(particles[i], 2.0 + i % 2, Color(0.35, 0.33, 0.33, 0.7))
		"pollen":
			for i in particles.size():
				draw_circle(particles[i], 2.0 + i % 2, Color(1.0, 0.92, 0.45, 0.7))
		"wind":
			var leaf := _lit(planet["plant"])
			for i in particles.size():
				var p := particles[i]
				if i % 2 == 0:
					var spin := Vector2.from_angle(time * 3.0 + i) * 6.0
					draw_line(p - spin, p + spin, leaf, 4.0, true)
				else:
					draw_line(p, p - Vector2(40.0, 4.0), Color(1.0, 1.0, 1.0, 0.15), 1.5, true)
		"fog":
			_draw_fog_bands(size, Color(detail, 0.18))
		"meteors":
			for k in 3:
				var cycle := time * 0.22 + k * 0.37
				var phase := fposmod(cycle, 1.0)
				if phase < 0.18:
					var t := phase / 0.18
					var start := Vector2(fposmod(k * 421.0 + floorf(cycle) * 173.0, size.x * 0.8), size.y * 0.05 + k * 30.0)
					var head := start + Vector2(260.0, 130.0) * t
					draw_line(head, head - Vector2(90.0, 45.0), Color(1.0, 1.0, 0.9, 1.0 - t), 3.0, true)
					draw_circle(head, 3.0, Color(1.0, 1.0, 1.0, 1.0 - t))
		"marine_snow":
			for i in particles.size():
				draw_circle(particles[i], 1.5 + i % 2, Color(detail, 0.5))
		"current":
			for i in range(0, particles.size(), 2):
				var p := particles[i]
				draw_line(p, p - Vector2(30.0, 0.0), Color(detail, 0.15), 2.0, true)
		"murky":
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.3, 0.4, 0.2, 0.28))
			_draw_fog_bands(size, Color(0.45, 0.55, 0.3, 0.15))


func _draw_fog_bands(size: Vector2, color: Color) -> void:
	for k in 4:
		var x := fposmod(time * (10.0 + k * 5.0) + k * 300.0, size.x + 600.0) - 300.0
		_draw_ellipse(Vector2(x, size.y * (0.45 + k * 0.12)), 420.0, 60.0, color)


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


# The height of the wavy sea floor at any x, matching the drawn floor exactly.
func _floor_at(x: float, floor_y: float) -> float:
	var width := get_viewport_rect().size.x
	var position_along := clampf(x / width * 32.0, 0.0, 32.0)
	var i := floori(position_along)
	var t := position_along - i
	var left := floor_y + sin(i * 0.9) * 10.0
	var right := floor_y + sin((i + 1) * 0.9) * 10.0
	return lerpf(left, right, t)


# --- Land biomes ---

# Steam rising from cracks in the ground on a young world.
func _draw_steam(size: Vector2, ground: float) -> void:
	for v in 3:
		var base := Vector2(size.x * (0.2 + 0.3 * v) + sin(terrain_seed + v) * 60.0, ground + 4.0)
		for k in 7:
			var phase := fposmod(time * 0.2 + k / 7.0 + v * 0.3, 1.0)
			var pos := base + Vector2(sin(phase * 5.0 + v) * 18.0 * phase, -phase * 220.0)
			draw_circle(pos, 10.0 + phase * 28.0, Color(1.0, 1.0, 1.0, 0.18 * (1.0 - phase)))


func _draw_cave(size: Vector2, ground: float) -> void:
	var rock := _barren(Color(planet["hills"])).darkened(0.55)
	var glow := Color(planet["plant"]).lightened(0.2)
	_draw_gradient(Rect2(0.0, 0.0, size.x, ground), rock.darkened(0.35), rock)
	# Lumpy back wall.
	for k in 7:
		var x := fposmod(k * 233.0 + terrain_seed * 10.0, size.x)
		_draw_ellipse(Vector2(x, ground - 70.0 - (k % 3) * 80.0), 170.0, 95.0, rock.lightened(0.05 + 0.02 * (k % 2)))
	# Glowing crystals on the walls.
	for k in 5:
		var spot := Vector2(fposmod(k * 287.0 + terrain_seed * 17.0, size.x), ground - 140.0 - (k % 2) * 160.0)
		_draw_glow_crystals(spot, 0.6 + 0.15 * (k % 3), glow, k)
	# Floor, with small stalagmites along its edge.
	draw_rect(Rect2(0.0, ground, size.x, size.y - ground), rock.darkened(0.15))
	for k in 12:
		var x := fposmod(k * 113.0 + terrain_seed * 23.0, size.x)
		var tall := 20.0 + fposmod(k * 41.0, 45.0)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 12.0, ground + 2.0), Vector2(x, ground - tall),
			Vector2(x + 12.0, ground + 2.0)]), rock.lightened(0.08))
	for k in 4:
		_draw_glow_crystals(Vector2(fposmod(k * 331.0 + terrain_seed * 7.0, size.x), ground + 6.0), 0.8, glow, k + 5)
		_draw_glow_mushroom(Vector2(fposmod(k * 257.0 + 90.0 + terrain_seed * 5.0, size.x), ground + 4.0), glow, k)
	# Ceiling with stalactites and dripping water.
	var ceiling := PackedVector2Array([Vector2(0.0, 0.0), Vector2(size.x, 0.0)])
	for i in range(24, -1, -1):
		var x := size.x * i / 24.0
		ceiling.append(Vector2(x, 45.0 + sin(x * 0.02 + terrain_seed) * 15.0 + fposmod(i * 29.0, 20.0)))
	draw_colored_polygon(ceiling, rock.darkened(0.3))
	for k in 14:
		var x := size.x * (k + 0.5) / 14.0 + sin(k * 2.7 + terrain_seed) * 25.0
		var top := 50.0 + sin(x * 0.02 + terrain_seed) * 15.0
		var tip := Vector2(x, top + 40.0 + fposmod(k * 53.0 + terrain_seed, 80.0))
		draw_colored_polygon(PackedVector2Array([Vector2(x - 14.0, top - 5.0), tip, Vector2(x + 14.0, top - 5.0)]), rock.darkened(0.25))
		if k % 2 == 0:
			var phase := fposmod(time * 0.35 + k * 0.37, 1.0)
			var drop := tip + Vector2(0.0, phase * (ground - tip.y))
			draw_circle(drop, 3.0, Color(_lit(planet["water_top"]).lightened(0.3), 0.8 * (1.0 - phase * 0.5)))


func _draw_glow_crystals(base: Vector2, scale_amount: float, color: Color, index: int) -> void:
	var pulse := 0.5 + 0.5 * sin(time * 1.3 + index * 1.7)
	draw_circle(base + Vector2(0.0, -30.0 * scale_amount), 50.0 * scale_amount, Color(color, 0.08 + 0.08 * pulse))
	for k in 3:
		var tip := base + Vector2((k - 1) * 16.0, -(40.0 + 25.0 * ((k + index) % 2)) ) * scale_amount
		draw_colored_polygon(PackedVector2Array([base + Vector2((k - 1) * 14.0 - 9.0, 0.0) * scale_amount, tip,
			base + Vector2((k - 1) * 14.0 + 9.0, 0.0) * scale_amount]), Color(color.lightened(0.1 * k), 0.7 + 0.25 * pulse))


func _draw_glow_mushroom(base: Vector2, color: Color, index: int) -> void:
	var pulse := 0.5 + 0.5 * sin(time * 1.1 + index * 2.3)
	var cap := base + Vector2(0.0, -26.0)
	draw_line(base, cap, Color(0.85, 0.85, 0.8, 0.8), 5.0, true)
	draw_circle(cap, 30.0, Color(color, 0.1 + 0.1 * pulse))
	var points := PackedVector2Array()
	for i in 13:
		var a := PI + PI * i / 12.0
		points.append(cap + Vector2(cos(a) * 18.0, sin(a) * 12.0))
	draw_colored_polygon(points, Color(color, 0.75 + 0.2 * pulse))


# Looking down a canyon: striped walls on both sides, an arch and a river far below.
func _draw_canyon(size: Vector2, ground: float) -> void:
	var wall := _hills_color()
	var far := wall.lerp(_sky_colors()[1], 0.35)
	var water := _lit(planet["water_top"])
	# The far canyon floor and river, seen through the gap.
	draw_colored_polygon(PackedVector2Array([Vector2(_canyon_left(ground, size), ground),
		Vector2(size.x * 0.5, ground - 150.0), Vector2(size.x - _canyon_left(ground, size), ground)]), far.darkened(0.1))
	for k in 10:
		var t := k / 9.0
		var y := ground - 140.0 + t * 140.0
		var x := size.x * 0.5 + sin(t * 5.0 + terrain_seed) * 25.0 * t
		draw_line(Vector2(x - 2.0 - t * 20.0, y), Vector2(x + 2.0 + t * 20.0, y), water, 6.0 + t * 6.0, true)
	# An arch across the gap.
	var arch_y := ground * 0.35
	var half := size.x * 0.5 - _canyon_left(arch_y, size)
	draw_arc(Vector2(size.x * 0.5, arch_y + half * 0.4), half * 1.05, PI + 0.2, TAU - 0.2, 32, far, 34.0, true)
	# The walls, in stripes of rock.
	var bands := 18
	for b in bands:
		var y0 := ground * b / bands
		var y1 := ground * (b + 1) / bands + 1.0
		var color := wall if b % 2 == 0 else wall.lightened(0.1)
		if b % 5 == 2:
			color = wall.darkened(0.15)
		draw_colored_polygon(PackedVector2Array([Vector2(0.0, y0), Vector2(_canyon_left(y0, size), y0),
			Vector2(_canyon_left(y1, size), y1), Vector2(0.0, y1)]), color)
		draw_colored_polygon(PackedVector2Array([Vector2(size.x, y0), Vector2(size.x - _canyon_left(y0, size), y0),
			Vector2(size.x - _canyon_left(y1, size), y1), Vector2(size.x, y1)]), color)


func _canyon_left(y: float, size: Vector2) -> float:
	var t := clampf(y / ground_y(), 0.0, 1.0)
	return size.x * (0.2 + 0.22 * t) + sin(y * 0.03 + terrain_seed) * 8.0


# The ocean on the horizon behind a beach.
func _draw_beach_sea(size: Vector2, ground: float) -> void:
	var horizon := ground - 110.0
	_draw_gradient(Rect2(0.0, horizon, size.x, ground - horizon), _lit(planet["water_top"]).lightened(0.1), _lit(planet["water_top"]))
	for row in 4:
		var y := horizon + 14.0 + row * 24.0
		var points := PackedVector2Array()
		for i in 33:
			var x := size.x * i / 32.0
			points.append(Vector2(x, y + sin(x * 0.03 + time * (1.0 + row * 0.3) + row) * (2.0 + row)))
		draw_polyline(points, Color(1.0, 1.0, 1.0, 0.2 + row * 0.08), 2.0 + row, true)
	# A small island far out.
	_draw_ellipse(Vector2(size.x * (0.2 + fposmod(terrain_seed, 0.5)), horizon + 2.0), 70.0, 14.0, _hills_color().lerp(_sky_colors()[1], 0.5))


func _draw_beach_ground(size: Vector2, ground: float, sand: Color) -> void:
	draw_rect(Rect2(0.0, ground, size.x, 14.0), sand.darkened(0.12))  # Wet sand.
	# Waves washing up and back.
	var reach := sin(time * 0.8) * 6.0
	var foam := PackedVector2Array()
	for i in 41:
		var x := size.x * i / 40.0
		foam.append(Vector2(x, ground + 2.0 + reach + sin(x * 0.05 + time * 1.5) * 3.0))
	draw_polyline(foam, Color(1.0, 1.0, 1.0, 0.75), 5.0, true)
	# Tide pools and shells.
	var water := _lit(planet["water_top"])
	for k in 3:
		var center := Vector2(fposmod(k * 397.0 + terrain_seed * 11.0, size.x), ground + 40.0 + (k % 2) * 30.0)
		_draw_ellipse(center, 46.0, 12.0, sand.darkened(0.2))
		_draw_ellipse(center, 40.0, 9.0, water)
		draw_line(center + Vector2(-20.0, -2.0), center + Vector2(5.0, -2.0), Color(1.0, 1.0, 1.0, 0.4), 2.0, true)
	for k in 8:
		var base := Vector2(fposmod(k * 173.0 + terrain_seed * 19.0, size.x), ground + 24.0 + (k % 4) * 16.0)
		var shell := PackedVector2Array([base])
		for i in 7:
			shell.append(base + Vector2.from_angle(PI + i * PI / 6.0) * 8.0)
		draw_colored_polygon(shell, sand.lerp(Color("ffd6e0"), 0.6))


# A smoking volcano with lava running down its side.
func _draw_volcano(size: Vector2, ground: float) -> void:
	var rock := _hills_color().darkened(0.15)
	var x := size.x * (0.3 + fposmod(terrain_seed, 0.4))
	var base_y := ground - 40.0
	var top_y := ground - 330.0
	draw_colored_polygon(PackedVector2Array([Vector2(x - 300.0, base_y), Vector2(x - 55.0, top_y),
		Vector2(x + 55.0, top_y), Vector2(x + 300.0, base_y)]), rock)
	var glow := 0.6 + 0.4 * sin(time * 2.0)
	_draw_ellipse(Vector2(x, top_y), 52.0, 10.0, Color(1.0, 0.45, 0.15, glow))
	# Lava rivers.
	for side in [-1.0, 1.0]:
		var lava := PackedVector2Array()
		for i in 9:
			var t := i / 8.0
			lava.append(Vector2(x + side * (20.0 + t * 200.0) + sin(t * 6.0 + side) * 15.0, lerpf(top_y + 5.0, base_y, t)))
		draw_polyline(lava, Color(1.0, 0.4, 0.1, 0.35), 16.0, true)
		draw_polyline(lava, Color(1.0, 0.65, 0.2, 0.9), 6.0, true)
	# Smoke.
	for k in 9:
		var phase := fposmod(time * 0.12 + k / 9.0, 1.0)
		var pos := Vector2(x + sin(phase * 4.0 + k) * 30.0 + phase * 80.0, top_y - phase * 260.0)
		draw_circle(pos, 18.0 + phase * 45.0, Color(0.25, 0.23, 0.23, 0.35 * (1.0 - phase)))


func _draw_lava_cracks(size: Vector2, ground: float) -> void:
	for k in 6:
		var start := Vector2(fposmod(k * 211.0 + terrain_seed * 13.0, size.x), ground + 14.0 + (k % 3) * 22.0)
		var crack := PackedVector2Array([start])
		for i in 5:
			crack.append(start + Vector2((i + 1) * 22.0, sin(i * 2.1 + k) * 8.0))
		var pulse := 0.6 + 0.4 * sin(time * 1.5 + k)
		draw_polyline(crack, Color(1.0, 0.4, 0.1, 0.3 * pulse), 9.0, true)
		draw_polyline(crack, Color(1.0, 0.7, 0.25, pulse), 3.0, true)


# A row of trees: the far row is hazy, the near row darker.
func _draw_tree_row(size: Vector2, ground: float, far: bool) -> void:
	var leaf := _lit(_barren(Color(planet["plant"]).lerp(Color("3f7a3a"), 0.4)))
	if far:
		leaf = leaf.lerp(_sky_colors()[1], 0.45)
	else:
		leaf = leaf.darkened(0.15)
	var trunk := leaf.darkened(0.45)
	var count := 14 if far else 8
	var base_y := ground - (45.0 if far else 12.0)
	for k in count:
		var x := size.x * (k + 0.5 + sin(k * 3.1 + terrain_seed) * 0.3) / count
		var tall := (150.0 if far else 210.0) * (0.8 + 0.4 * fposmod(k * 0.37 + terrain_seed, 1.0))
		draw_line(Vector2(x, base_y), Vector2(x, base_y - tall * 0.45), trunk, 8.0 if far else 14.0, true)
		if (k + int(terrain_seed)) % 2 == 0:
			for layer in 3:  # A pointy evergreen.
				var w := tall * (0.32 - layer * 0.07)
				var y := base_y - tall * (0.3 + layer * 0.22)
				draw_colored_polygon(PackedVector2Array([Vector2(x - w, y), Vector2(x, y - tall * 0.35), Vector2(x + w, y)]), leaf)
		else:
			for blob in 3:  # A round, leafy tree.
				draw_circle(Vector2(x + (blob - 1) * tall * 0.14, base_y - tall * (0.7 + 0.12 * (blob % 2))), tall * 0.2, leaf)


func _draw_forest_beams(size: Vector2, ground: float) -> void:
	for k in 4:
		var x := size.x * (k + 0.3) / 4.0 + sin(time * 0.2 + k) * 20.0
		var alpha := 0.06 + 0.03 * sin(time * 0.4 + k * 1.3)
		draw_colored_polygon(PackedVector2Array([Vector2(x, 0.0), Vector2(x + 50.0, 0.0),
			Vector2(x + 170.0, ground), Vector2(x + 90.0, ground)]), Color(1.0, 1.0, 0.85, alpha))


# Droopy swamp trees with hanging strands.
func _draw_willows(size: Vector2, ground: float) -> void:
	var leaf := _lit(_barren(Color(planet["plant"]).lerp(Color("4f6b3a"), 0.5))).darkened(0.1)
	var bark := _hills_color().darkened(0.45)
	for k in 4:
		var x := size.x * (k + 0.5) / 4.0 + sin(k * 2.3 + terrain_seed) * 60.0
		var top := Vector2(x + 15.0, ground - 190.0 - (k % 2) * 30.0)
		draw_polyline(PackedVector2Array([Vector2(x, ground - 20.0), Vector2(x - 12.0, ground - 100.0), top]), bark, 14.0, true)
		_draw_ellipse(top, 95.0, 45.0, leaf)
		for strand in 12:
			var sx := top.x - 85.0 + strand * 15.0
			var sway := sin(time * 1.2 + strand + k) * 6.0
			draw_line(Vector2(sx, top.y + 10.0), Vector2(sx + sway, top.y + 70.0 + (strand % 3) * 25.0), leaf, 4.0, true)


func _draw_swamp_ground(size: Vector2, ground: float, mud: Color) -> void:
	var water := _lit(Color(planet["water_top"])).lerp(mud, 0.55)
	for k in 3:
		var center := Vector2(fposmod(k * 389.0 + terrain_seed * 9.0, size.x), ground + 38.0 + (k % 2) * 28.0)
		_draw_ellipse(center, 90.0, 18.0, water)
		draw_line(center + Vector2(-40.0, -3.0), center + Vector2(10.0, -3.0), Color(1.0, 1.0, 1.0, 0.25), 2.0, true)
		# Bubbles rise and pop in the mud.
		for b in 2:
			var phase := fposmod(time * 0.5 + b * 0.5 + k * 0.3, 1.0)
			draw_arc(center + Vector2((b - 0.5) * 50.0, -2.0), 3.0 + phase * 7.0, PI, TAU, 10, Color(mud.lightened(0.3), 1.0 - phase), 2.0, true)
	# Reeds and cattails.
	var reed := _lit(Color("6b7a3a"))
	for k in 9:
		var x := fposmod(k * 151.0 + terrain_seed * 21.0, size.x)
		for r in 4:
			var tall := 45.0 + ((k + r) % 3) * 15.0
			var tip := Vector2(x + r * 6.0 + sin(time * 1.4 + r + k) * 4.0, ground - tall)
			draw_line(Vector2(x + r * 6.0, ground + 6.0), tip, reed, 2.5, true)
			if r % 2 == 0:
				_draw_ellipse(tip + Vector2(0.0, 8.0), 3.5, 9.0, Color("6b4423"))


# Tall, pale ice spires.
func _draw_ice_spires(size: Vector2, ground: float, far: bool) -> void:
	var ice := _lit(Color("cfeaff"))
	var count := 7 if far else 3
	for k in count:
		var x := fposmod(k * 197.0 + terrain_seed * 31.0 + (0.0 if far else 90.0), size.x)
		var tall := (130.0 + fposmod(k * 61.0, 130.0)) * (1.0 if far else 0.45)
		var base_y := ground - (30.0 if far else -6.0)
		var w := tall * 0.14
		draw_colored_polygon(PackedVector2Array([Vector2(x - w, base_y), Vector2(x - w * 0.2, base_y - tall),
			Vector2(x + w, base_y)]), Color(ice, 0.55 if far else 0.85))
		draw_line(Vector2(x - w * 0.2, base_y - tall), Vector2(x, base_y), Color(1.0, 1.0, 1.0, 0.5), 2.0, true)


func _draw_tundra_ground(size: Vector2, ground: float) -> void:
	var snow := _lit(Color("f4f8ff"))
	for k in 6:
		var x := fposmod(k * 227.0 + terrain_seed * 15.0, size.x)
		_draw_ellipse(Vector2(x, ground + 2.0), 70.0 + (k % 3) * 25.0, 16.0, snow)
	for k in 3:  # Cracked ice.
		var center := Vector2(fposmod(k * 419.0 + terrain_seed * 7.0, size.x), ground + 45.0 + (k % 2) * 25.0)
		_draw_ellipse(center, 60.0, 14.0, _lit(Color("bfe3f7")))
		for c in 3:
			draw_line(center, center + Vector2.from_angle(c * 2.1 + k) * Vector2(50.0, 11.0), Color(1.0, 1.0, 1.0, 0.7), 1.5, true)
	_draw_ice_spires(size, ground, false)


# --- Biome extras that drift around ---

func _move_ambient(delta: float, size: Vector2) -> void:
	for i in ambient.size():
		var p := ambient[i]
		match planet.get("land_biome", "open"):
			"forest":
				p += Vector2(sin(time + i) * 15.0, 25.0) * delta
			"volcanic":
				p += Vector2(sin(time * 0.8 + i) * 10.0, -40.0) * delta
			"swamp":
				p += Vector2(sin(time + i) * 20.0, cos(time * 0.7 + i) * 15.0) * delta
			"cave":
				p += Vector2(sin(time * 0.3 + i) * 5.0, 4.0) * delta
		p.x = fposmod(p.x, size.x)
		p.y = fposmod(p.y, size.y)
		ambient[i] = p


func _draw_ambient(size: Vector2) -> void:
	if not _shows_land():
		return
	match _land_biome():
		"forest":
			var leaf := _lit(Color(planet["plant"])).lerp(Color("c8702a"), 0.5)
			for i in range(0, ambient.size(), 2):
				var spin := Vector2.from_angle(time * 2.0 + i) * 5.0
				draw_line(ambient[i] - spin, ambient[i] + spin, leaf, 4.0, true)
		"volcanic":
			for i in range(0, ambient.size(), 2):
				var glow := 0.5 + 0.5 * sin(time * 4.0 + i)
				draw_circle(ambient[i], 2.0, Color(1.0, 0.55, 0.15, 0.4 + 0.5 * glow))
		"swamp":
			if is_night() or time_of_day == "sunset":
				for i in ambient.size():
					var blink := clampf(sin(time * 2.0 + i * 1.3) * 2.0, 0.0, 1.0)
					if ambient[i].y < ground_y() + 20.0:
						draw_circle(ambient[i], 7.0, Color(0.8, 1.0, 0.4, 0.15 * blink))
						draw_circle(ambient[i], 2.5, Color(0.9, 1.0, 0.5, blink))
		"cave":
			for i in ambient.size():
				draw_circle(ambient[i], 1.5, Color(1.0, 1.0, 0.9, 0.15 + 0.1 * sin(time + i)))


# --- Water biomes ---

# Dense kelp in three layers, swaying together.
func _draw_kelp_forest(size: Vector2, floor_y: float, plant_color: Color, water_top: Color) -> void:
	var growth := clampf((maturity + 0.1) / 0.6, 0.35, 1.0)
	var layers := [[16, 0.55, 3.0], [11, 0.3, 5.0], [7, 0.0, 8.0]]  # Count, haze, thickness.
	for layer_index in layers.size():
		var layer: Array = layers[layer_index]
		var count := int(ceil(float(layer[0]) * growth))
		var color := plant_color.lerp(water_top, float(layer[1]))
		var width: float = layer[2]
		for k in count:
			var base_x := size.x * (k + 0.5 + sin(k * 1.9 + layer_index) * 0.3) / count
			var base_y := _floor_at(base_x, floor_y) + 14.0
			var height := size.y * (0.55 + 0.25 * fposmod(k * 0.37 + layer_index * 0.21, 1.0))
			var points := PackedVector2Array()
			for s in 12:
				var t := s / 11.0
				var sway := sin(time * 0.9 + k * 0.7 + layer_index + t * 2.5) * 30.0 * t * t
				points.append(Vector2(base_x + sway, base_y - t * height))
			draw_polyline(points, color, width, true)
			# Leafy blades along the stalk.
			for s in range(3, 11, 2):
				var side := 1.0 if s % 4 == 1 else -1.0
				var angle := -PI / 2.0 + side * (0.9 + sin(time * 1.3 + s + k) * 0.15)
				var blade := points[s] + Vector2.from_angle(angle) * width * 2.2
				var blade_points := PackedVector2Array()
				for i in 12:
					var a := TAU * i / 12.0
					blade_points.append(blade + Vector2(cos(a) * width * 2.4, sin(a) * width * 0.7).rotated(angle))
				draw_colored_polygon(blade_points, color)


# Icebergs hanging down from the surface, with chunks floating above.
func _draw_icebergs(size: Vector2) -> void:
	var surface := size.y * 0.05
	var ice := _lit(Color("e6f6ff"))
	# The shimmering surface.
	var shine := PackedVector2Array()
	for i in 41:
		var x := size.x * i / 40.0
		shine.append(Vector2(x, surface + sin(x * 0.02 + time) * 3.0))
	draw_polyline(shine, Color(1.0, 1.0, 1.0, 0.45), 3.0, true)
	for k in 2:
		var x := size.x * (0.2 + 0.5 * k) + sin(terrain_seed + k) * 80.0 + sin(time * 0.1 + k) * 15.0
		var w := 130.0 + 40.0 * k
		var deep := 170.0 + 80.0 * fposmod(terrain_seed + k * 0.5, 1.0)
		var berg := PackedVector2Array([Vector2(x - w, surface), Vector2(x + w, surface)])
		for i in range(8, -1, -1):
			var t := i / 8.0
			var jag := fposmod(i * 37.0 + k * 13.0, 30.0)
			berg.append(Vector2(lerpf(x - w * 0.9, x + w * 0.9, t), surface + deep * sin(t * PI) * 0.85 + jag + 10.0))
		draw_colored_polygon(berg, Color(ice, 0.8))
		draw_colored_polygon(PackedVector2Array([Vector2(x - w * 0.6, surface), Vector2(x - w * 0.1, surface - 30.0),
			Vector2(x + w * 0.4, surface)]), ice)  # The tip above the water.
	for k in 5:
		var x := fposmod(k * 263.0 + terrain_seed * 9.0 + time * 4.0, size.x)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 18.0, surface), Vector2(x - 6.0, surface - 9.0),
			Vector2(x + 14.0, surface - 5.0), Vector2(x + 20.0, surface + 8.0), Vector2(x - 10.0, surface + 12.0)]), Color(ice, 0.9))


# The deep sea floor dotted with glowing vents and tube worms.
func _draw_vent_field(size: Vector2, floor_y: float, sand: Color, detail: Color) -> void:
	for v in 5:
		var x := size.x * (v + 0.5) / 5.0 + sin(terrain_seed + v) * 40.0
		var s := 0.6 + 0.4 * fposmod(v * 0.43 + terrain_seed, 1.0)
		var base := Vector2(x, _floor_at(x, floor_y) + 8.0)
		var top := base + Vector2(0.0, -70.0 * s)
		draw_colored_polygon(PackedVector2Array([base + Vector2(-40.0 * s, 10.0), top + Vector2(-12.0 * s, 0.0),
			top + Vector2(12.0 * s, 0.0), base + Vector2(40.0 * s, 10.0)]), sand.darkened(0.35))
		draw_circle(top, 9.0 * s, Color(Color("ff8a4a"), 0.5 + 0.3 * sin(time * 3.0 + v)))
		for k in 6:
			var phase := fposmod(time * 0.25 + k / 6.0 + v * 0.2, 1.0)
			draw_circle(top + Vector2(sin(phase * 6.0 + k) * 20.0 * phase, -phase * 220.0 * s), (10.0 + phase * 26.0) * s,
				Color(detail, 0.1 * (1.0 - phase)))
		# Tube worms with red tips.
		for t in 5:
			var root := base + Vector2((t - 2) * 9.0 * s + 50.0 * s, 4.0)
			var tip := root + Vector2(sin(time * 1.5 + t + v) * 4.0, -(30.0 + (t % 3) * 12.0) * s)
			draw_line(root, tip, Color(0.92, 0.9, 0.85), 4.0 * s, true)
			draw_circle(tip, 4.5 * s, Color("e0453a"))


# --- Sky biomes ---

func _draw_sky_biome(size: Vector2) -> void:
	match planet["sky_biome"]:
		"clouds":
			_draw_cloud_kingdom(size)
		"gas_giant":
			_draw_gas_giant_layers(size)


# High above a sea of clouds, with towering cloud pillars.
func _draw_cloud_kingdom(size: Vector2) -> void:
	var sky := _sky_colors()
	_draw_gradient(Rect2(Vector2.ZERO, size), sky[0], sky[1])
	_draw_sky_above(size)
	var white := _lit(Color("fbfbff"))
	var far := white.lerp(sky[1], 0.35)
	for p in 4:
		var x := size.x * (p + 0.5) / 4.0 + sin(terrain_seed + p) * 70.0
		var top := size.y * (0.25 + 0.2 * fposmod(p * 0.41 + terrain_seed, 1.0))
		var y := size.y * 0.85
		while y > top:
			draw_circle(Vector2(x + sin(y * 0.05 + p) * 12.0, y), 48.0 + sin(y * 0.1 + p) * 8.0, far)
			y -= 34.0
		draw_circle(Vector2(x, top), 40.0, far)
	# Rows of cloud tops, drifting slowly.
	for row in 3:
		var y := size.y * (0.78 + row * 0.08)
		var color := white.darkened(0.12 - row * 0.05)
		var shift := fposmod(time * (6.0 + row * 4.0), 120.0)
		for i in 14:
			var x := i * 120.0 - 120.0 + shift + row * 50.0
			draw_circle(Vector2(x, y + sin(i * 1.7 + row) * 10.0), 75.0 + (i % 3) * 12.0, color)
	draw_rect(Rect2(0.0, size.y * 0.92, size.x, size.y * 0.08), white)


# Inside a gas giant: striped cloud bands drifting past each other, and a great storm.
func _draw_gas_giant_layers(size: Vector2) -> void:
	var hue: float = planet["sky_hue"]
	var offsets := [0.0, 0.06, -0.05, 0.1, 0.03]
	var bands := 14
	for b in bands:
		var shade: float = offsets[b % offsets.size()]
		var color := _lit(Color.from_hsv(fposmod(hue + shade, 1.0), 0.3 + 0.2 * (b % 2), 0.95 - b * 0.03))
		var direction := 1.0 if b % 2 == 0 else -1.0
		var points := PackedVector2Array()
		for i in 33:
			var x := size.x * i / 32.0
			var top := size.y * b / bands + sin(x * 0.006 + time * 0.08 * direction + b) * 14.0
			if b == 0:
				top = -20.0  # The first band reaches past the top edge, so no gap shows.
			points.append(Vector2(x, top))
		for i in range(32, -1, -1):
			var x := size.x * i / 32.0
			points.append(Vector2(x, size.y * (b + 1) / bands + 16.0 + sin(x * 0.006 + time * 0.08 * -direction + b + 1) * 14.0))
		draw_colored_polygon(points, color)
	# The great storm.
	var storm := Vector2(size.x * (0.55 + fposmod(terrain_seed, 0.3)), size.y * 0.4)
	_draw_ellipse(storm, 120.0, 62.0, _lit(Color.from_hsv(fposmod(hue + 0.5, 1.0), 0.45, 0.85)))
	for k in 3:
		draw_arc(storm, 30.0 + k * 25.0, time * (0.3 + k * 0.1), time * (0.3 + k * 0.1) + 4.0, 24,
			Color(1.0, 1.0, 1.0, 0.25), 3.0, true)

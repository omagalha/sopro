extends Node
class_name SoproVegetationSystem

signal vegetation_changed(summary: Dictionary)

var terrain: TerrainSystem
var terrain_view: TerrainView
var resource_manager: SoproResourceManager
var game_state: GameState
var weather_system: SoproWeatherSystem

var tick_accumulator: float = 0.0
var resource_spawn_accumulator: float = 0.0
var tick_interval: float = 1.25


func setup(new_terrain: TerrainSystem, new_terrain_view: TerrainView, new_resource_manager: SoproResourceManager, new_game_state: GameState, new_weather_system: SoproWeatherSystem = null) -> void:
	terrain = new_terrain
	terrain_view = new_terrain_view
	resource_manager = new_resource_manager
	game_state = new_game_state
	weather_system = new_weather_system


func _process(delta: float) -> void:
	if terrain == null:
		return

	tick_accumulator += delta
	resource_spawn_accumulator += delta

	if tick_accumulator >= tick_interval:
		_update_vegetation(tick_accumulator)
		tick_accumulator = 0.0

	if resource_spawn_accumulator >= 5.0:
		resource_spawn_accumulator = 0.0
		_try_natural_resource_growth()


func restore_area(center_coord: Vector2i, radius: int, strength: float) -> int:
	if terrain == null:
		return 0

	var affected := terrain.change_vegetation_area(center_coord, radius, strength, strength * 0.25)

	if resource_manager != null:
		for i in range(3):
			resource_manager.try_spawn_near("wood", center_coord, radius, randi_range(3, 6))
		for i in range(2):
			resource_manager.try_spawn_near("food", center_coord, radius, randi_range(2, 5))

	_emit_summary()
	return affected


func _update_vegetation(delta: float) -> void:
	var changed: Array[Vector2i] = []
	var dryness := 0.0

	if weather_system != null:
		dryness = weather_system.get_dryness_strength()

	for coord in terrain.get_all_coords():
		var cell := terrain.get_cell(coord)
		if cell == null or not cell.is_land:
			continue

		var old_vegetation := cell.vegetation
		var old_biome := cell.biome

		var moisture_bonus := 0.0
		if cell.water >= 0.18 and cell.water <= 1.55:
			moisture_bonus = 0.018 * cell.fertility * cell.soil_health
		elif cell.water <= 0.06:
			moisture_bonus = -0.020 - dryness * 0.08
		elif cell.water >= 2.30:
			moisture_bonus = -0.026

		var height_penalty := 0.0
		if cell.height >= 6:
			height_penalty = 0.006

		cell.vegetation = clampf(cell.vegetation + (moisture_bonus - height_penalty) * delta, 0.0, 1.0)

		if cell.vegetation >= 0.62:
			cell.biome = "forest"
		elif cell.vegetation <= 0.28 and cell.biome == "forest":
			cell.biome = "plain"

		if absf(cell.vegetation - old_vegetation) > 0.015 or cell.biome != old_biome:
			changed.append(coord)

	if not changed.is_empty():
		terrain.cells_changed.emit(changed)

	_emit_summary()


func _try_natural_resource_growth() -> void:
	if terrain == null or resource_manager == null:
		return

	var stats := terrain.get_nature_stats()
	var balance := float(stats.get("balance", 0.0))

	if balance < 28.0:
		return

	var attempts := 4
	if balance >= 68.0:
		attempts = 7

	for i in range(attempts):
		var coord := terrain.get_random_land_coord("")
		var cell := terrain.get_cell(coord)
		if cell == null:
			continue

		if cell.biome == "forest" and cell.vegetation > 0.62 and resource_manager.get_world_resource_count("wood") < 40:
			resource_manager.spawn_resource_if_possible("wood", coord, randi_range(2, 5))
		elif cell.biome == "plain" and cell.fertility > 0.55 and cell.water > 0.20 and resource_manager.get_world_resource_count("food") < 28:
			resource_manager.spawn_resource_if_possible("food", coord, randi_range(2, 4))


func _emit_summary() -> void:
	if terrain == null:
		return

	var stats := terrain.get_nature_stats()

	if game_state != null:
		game_state.set_natural_balance(float(stats.get("balance", 0.0)))

	vegetation_changed.emit(stats)


func to_save_data() -> Dictionary:
	return {
		"tick_accumulator": tick_accumulator,
		"resource_spawn_accumulator": resource_spawn_accumulator,
		"tick_interval": tick_interval
	}


func load_save_data(data: Dictionary) -> void:
	tick_accumulator = float(data.get("tick_accumulator", 0.0))
	resource_spawn_accumulator = float(data.get("resource_spawn_accumulator", 0.0))
	tick_interval = float(data.get("tick_interval", tick_interval))
	_emit_summary()

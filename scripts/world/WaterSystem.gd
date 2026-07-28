extends Node
class_name SoproWaterSystem

signal water_changed(summary: Dictionary)

var terrain: TerrainSystem
var terrain_view: TerrainView
var game_state: GameState

var simulation_accumulator: float = 0.0
var stats_accumulator: float = 0.0
var step_interval: float = 0.35


func setup(new_terrain: TerrainSystem, new_terrain_view: TerrainView, new_game_state: GameState) -> void:
	terrain = new_terrain
	terrain_view = new_terrain_view
	game_state = new_game_state
	_emit_stats()


func _process(delta: float) -> void:
	if terrain == null:
		return

	simulation_accumulator += delta
	stats_accumulator += delta

	if simulation_accumulator >= step_interval:
		_simulate_water(simulation_accumulator)
		simulation_accumulator = 0.0

	if stats_accumulator >= 1.0:
		stats_accumulator = 0.0
		_emit_stats()


func add_water_area(center_coord: Vector2i, radius: int, amount: float) -> int:
	if terrain == null:
		return 0

	return terrain.add_water_area(center_coord, radius, amount)


func add_global_rain(amount: float) -> void:
	if terrain == null or amount <= 0.0:
		return

	var changed: Array[Vector2i] = []

	for coord in terrain.get_all_coords():
		var cell := terrain.get_cell(coord)
		if cell == null or not cell.is_land:
			continue

		cell.water = clampf(cell.water + amount * randf_range(0.60, 1.20), 0.0, 4.0)
		if randf() < 0.06:
			changed.append(coord)

	if not changed.is_empty():
		terrain.cells_changed.emit(changed)


func evaporate_all(amount: float) -> void:
	if terrain == null or amount <= 0.0:
		return

	var changed: Array[Vector2i] = []

	for coord in terrain.get_all_coords():
		var cell := terrain.get_cell(coord)
		if cell == null or not cell.is_land:
			continue

		cell.water = maxf(0.0, cell.water - amount * randf_range(0.80, 1.30))
		if randf() < 0.08:
			changed.append(coord)

	if not changed.is_empty():
		terrain.cells_changed.emit(changed)


func get_summary() -> Dictionary:
	if terrain == null:
		return {}

	return terrain.get_nature_stats()


func _simulate_water(delta: float) -> void:
	var changes: Dictionary = {}
	var changed_cells: Array[Vector2i] = []

	for coord in terrain.get_all_coords():
		var cell := terrain.get_cell(coord)
		if cell == null:
			continue

		if not cell.is_land:
			cell.water = 3.0
			continue

		var old_water := cell.water
		var evaporation := 0.0075 * delta
		if cell.height >= 6:
			evaporation *= 1.35
		if cell.biome == "forest":
			evaporation *= 0.78

		cell.water = maxf(0.0, cell.water - evaporation)
		if absf(cell.water - old_water) > 0.015:
			changed_cells.append(coord)

		if cell.water > 0.0:
			_apply_flow_from_cell(coord, cell, changes)

	for coord in changes.keys():
		var cell := terrain.get_cell(coord)
		if cell == null:
			continue

		var change := float(changes[coord])
		cell.water = clampf(cell.water + change, 0.0, 4.0)
		changed_cells.append(coord)

	for coord in terrain.get_all_coords():
		var cell := terrain.get_cell(coord)
		if cell == null or not cell.is_land:
			continue

		_update_soil_from_water(cell, delta)

	if not changed_cells.is_empty():
		terrain.cells_changed.emit(changed_cells)


func _apply_flow_from_cell(coord: Vector2i, cell: TerrainCell, changes: Dictionary) -> void:
	if cell.water <= 0.18:
		return

	var source_surface := float(cell.height) + cell.water * 0.42
	var neighbors := terrain.get_neighbors(coord, false)
	var total_transfer := 0.0

	for neighbor_coord in neighbors:
		var neighbor := terrain.get_cell(neighbor_coord)
		if neighbor == null:
			continue

		if not neighbor.is_land:
			var drain := minf(cell.water * 0.06, 0.10)
			total_transfer += drain
			continue

		var target_surface := float(neighbor.height) + neighbor.water * 0.42
		var difference := source_surface - target_surface

		if difference <= 0.18:
			continue

		var transfer := minf(cell.water * 0.10, difference * 0.10)
		if transfer <= 0.0:
			continue

		changes[neighbor_coord] = float(changes.get(neighbor_coord, 0.0)) + transfer
		total_transfer += transfer

	if total_transfer > 0.0:
		changes[coord] = float(changes.get(coord, 0.0)) - minf(total_transfer, cell.water)


func _update_soil_from_water(cell: TerrainCell, delta: float) -> void:
	if cell.water >= 0.30 and cell.water <= 1.70:
		cell.fertility = clampf(cell.fertility + 0.006 * delta, 0.0, 1.0)
		cell.soil_health = clampf(cell.soil_health + 0.004 * delta, 0.0, 1.0)
	elif cell.water <= 0.05:
		cell.fertility = clampf(cell.fertility - 0.007 * delta, 0.0, 1.0)
		cell.soil_health = clampf(cell.soil_health - 0.008 * delta, 0.0, 1.0)
	elif cell.water >= 2.40:
		cell.fertility = clampf(cell.fertility - 0.010 * delta, 0.0, 1.0)
		cell.soil_health = clampf(cell.soil_health - 0.014 * delta, 0.0, 1.0)


func _emit_stats() -> void:
	var summary := get_summary()
	if summary.is_empty():
		return

	if game_state != null:
		game_state.set_natural_balance(float(summary.get("balance", 0.0)))

	water_changed.emit(summary)


func to_save_data() -> Dictionary:
	return {
		"simulation_accumulator": simulation_accumulator,
		"stats_accumulator": stats_accumulator,
		"step_interval": step_interval
	}


func load_save_data(data: Dictionary) -> void:
	simulation_accumulator = float(data.get("simulation_accumulator", 0.0))
	stats_accumulator = float(data.get("stats_accumulator", 0.0))
	step_interval = float(data.get("step_interval", step_interval))
	_emit_stats()

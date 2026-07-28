extends RefCounted
class_name TerrainSystem

signal cells_changed(changed_cells: Array)

var size: Vector2i = Vector2i.ZERO
var cells: Dictionary = {}

var min_height: int = 0
var max_height: int = 8


func generate_island(new_size: Vector2i) -> void:
	size = new_size
	cells.clear()

	var noise := FastNoiseLite.new()
	noise.seed = randi()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = 0.075

	var forest_noise := FastNoiseLite.new()
	forest_noise.seed = randi() + 77
	forest_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	forest_noise.frequency = 0.12

	var center: Vector2 = Vector2((size.x - 1) * 0.5, (size.y - 1) * 0.5)
	var radius: float = float(mini(size.x, size.y)) * 0.44

	for y in range(size.y):
		for x in range(size.x):
			var coord := Vector2i(x, y)
			var cell := TerrainCell.new(coord)

			var distance: float = Vector2(x, y).distance_to(center) / radius
			var shape_noise: float = noise.get_noise_2d(float(x), float(y)) * 0.18
			var island_value: float = 1.0 - distance + shape_noise

			if island_value <= 0.0:
				cell.height = 0
				cell.biome = "water"
				cell.is_land = false
				cell.fertility = 0.0
				cell.vegetation = 0.0
				cell.water = 3.0
				cell.soil_health = 1.0
			else:
				cell.height = clampi(int(round(island_value * 5.0 + 1.0)), min_height, max_height)
				cell.is_land = true
				cell.fertility = clampf(0.40 + island_value * 0.50, 0.0, 1.0)
				cell.water = clampf(0.18 + island_value * 0.36, 0.05, 1.15)
				cell.soil_health = clampf(0.72 + island_value * 0.20, 0.0, 1.0)

				var forest_value := forest_noise.get_noise_2d(float(x), float(y))
				var forest_zone := x > int(size.x * 0.52) and y < int(size.y * 0.68)

				if forest_zone and forest_value > -0.18:
					cell.biome = "forest"
					cell.vegetation = clampf(0.65 + forest_value * 0.25, 0.45, 1.0)
				else:
					cell.biome = "plain"
					cell.vegetation = clampf(0.15 + cell.fertility * 0.25, 0.0, 0.55)

			cells[coord] = cell

	cells_changed.emit(cells.keys())


func has_cell(coord: Vector2i) -> bool:
	return cells.has(coord)


func get_cell(coord: Vector2i) -> TerrainCell:
	return cells.get(coord, null)


func get_all_coords() -> Array:
	return cells.keys()


func get_area_coords(center_coord: Vector2i, radius: int, only_land: bool = false) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var radius_sq := radius * radius

	for y in range(center_coord.y - radius, center_coord.y + radius + 1):
		for x in range(center_coord.x - radius, center_coord.x + radius + 1):
			var coord := Vector2i(x, y)
			if not has_cell(coord):
				continue

			if _grid_distance_squared(coord, center_coord) > radius_sq:
				continue

			var cell := get_cell(coord)
			if only_land and (cell == null or not cell.is_land):
				continue

			result.append(coord)

	return result


func get_land_coords(preferred_biome: String = "") -> Array[Vector2i]:
	var result: Array[Vector2i] = []

	for coord in cells.keys():
		var cell := get_cell(coord)
		if cell == null:
			continue

		if not cell.is_land:
			continue

		if preferred_biome != "" and cell.biome != preferred_biome:
			continue

		result.append(coord)

	return result


func is_land_walkable(coord: Vector2i) -> bool:
	var cell := get_cell(coord)
	if cell == null:
		return false

	return cell.is_land and cell.height > 0 and not cell.is_flooded()


func get_random_land_coord(preferred_biome: String = "") -> Vector2i:
	var candidates := get_land_coords(preferred_biome)

	if candidates.is_empty() and preferred_biome != "":
		candidates = get_land_coords("")

	if candidates.is_empty():
		return Vector2i(-1, -1)

	return candidates[randi() % candidates.size()]


func get_random_land_coord_near(center_coord: Vector2i, radius: int, preferred_biome: String = "") -> Vector2i:
	var candidates: Array[Vector2i] = []

	for y in range(center_coord.y - radius, center_coord.y + radius + 1):
		for x in range(center_coord.x - radius, center_coord.x + radius + 1):
			var coord := Vector2i(x, y)
			var cell := get_cell(coord)
			if cell == null:
				continue

			if not cell.is_land:
				continue

			if cell.is_flooded():
				continue

			if preferred_biome != "" and cell.biome != preferred_biome:
				continue

			candidates.append(coord)

	if candidates.is_empty() and preferred_biome != "":
		return get_random_land_coord_near(center_coord, radius, "")

	if candidates.is_empty():
		return get_nearest_land_coord(center_coord)

	return candidates[randi() % candidates.size()]


func get_nearest_land_coord(from_coord: Vector2i) -> Vector2i:
	var best_coord := Vector2i(-1, -1)
	var best_distance := INF

	for coord in cells.keys():
		var cell := get_cell(coord)
		if cell == null or not cell.is_land:
			continue

		if cell.is_flooded():
			continue

		var distance := Vector2(float(coord.x), float(coord.y)).distance_squared_to(Vector2(float(from_coord.x), float(from_coord.y)))
		if distance < best_distance:
			best_distance = distance
			best_coord = coord

	return best_coord


func get_neighbors(coord: Vector2i, include_diagonal: bool = false) -> Array[Vector2i]:
	var offsets: Array[Vector2i] = [
		Vector2i(1, 0),
		Vector2i(-1, 0),
		Vector2i(0, 1),
		Vector2i(0, -1)
	]

	if include_diagonal:
		offsets.append_array([
			Vector2i(1, 1),
			Vector2i(1, -1),
			Vector2i(-1, 1),
			Vector2i(-1, -1)
		])

	var result: Array[Vector2i] = []

	for offset in offsets:
		var neighbor := coord + offset
		if has_cell(neighbor):
			result.append(neighbor)

	return result


func adjust_height(coord: Vector2i, delta: int) -> bool:
	var cell := get_cell(coord)
	if cell == null:
		return false

	var new_height := clampi(cell.height + delta, min_height, max_height)
	if new_height == cell.height:
		return false

	cell.height = new_height
	_refresh_cell_after_height_change(cell)
	cells_changed.emit([coord])
	return true


func smooth_height(center_coord: Vector2i, radius: int = 1) -> bool:
	if not has_cell(center_coord):
		return false

	var area: Array[Vector2i] = []
	var total_height := 0.0

	for y in range(center_coord.y - radius, center_coord.y + radius + 1):
		for x in range(center_coord.x - radius, center_coord.x + radius + 1):
			var coord := Vector2i(x, y)
			var cell := get_cell(coord)
			if cell == null:
				continue

			area.append(coord)
			total_height += float(cell.height)

	if area.is_empty():
		return false

	var average_height := total_height / float(area.size())
	var changed: Array[Vector2i] = []

	for coord in area:
		var cell := get_cell(coord)
		var blended_height := int(round(lerpf(float(cell.height), average_height, 0.55)))
		blended_height = clampi(blended_height, min_height, max_height)

		if blended_height != cell.height:
			cell.height = blended_height
			_refresh_cell_after_height_change(cell)
			changed.append(coord)

	if changed.is_empty():
		return false

	cells_changed.emit(changed)
	return true


func add_water(coord: Vector2i, amount: float) -> bool:
	var cell := get_cell(coord)
	if cell == null:
		return false

	if not cell.is_land:
		return false

	cell.water = clampf(cell.water + amount, 0.0, 4.0)
	cells_changed.emit([coord])
	return true


func add_water_area(center_coord: Vector2i, radius: int, amount: float) -> int:
	var changed: Array[Vector2i] = []

	for coord in get_area_coords(center_coord, radius, true):
		var cell := get_cell(coord)
		if cell == null:
			continue

		var distance := sqrt(float(_grid_distance_squared(coord, center_coord)))
		var falloff := clampf(1.0 - distance / float(maxi(radius, 1)), 0.15, 1.0)
		cell.water = clampf(cell.water + amount * falloff, 0.0, 4.0)
		changed.append(coord)

	if not changed.is_empty():
		cells_changed.emit(changed)

	return changed.size()


func change_water_area(center_coord: Vector2i, radius: int, amount: float) -> int:
	var changed: Array[Vector2i] = []

	for coord in get_area_coords(center_coord, radius, true):
		var cell := get_cell(coord)
		if cell == null:
			continue

		var distance := sqrt(float(_grid_distance_squared(coord, center_coord)))
		var falloff := clampf(1.0 - distance / float(maxi(radius, 1)), 0.15, 1.0)
		cell.water = clampf(cell.water + amount * falloff, 0.0, 4.0)
		changed.append(coord)

	if not changed.is_empty():
		cells_changed.emit(changed)

	return changed.size()


func change_vegetation_area(center_coord: Vector2i, radius: int, amount: float, fertility_bonus: float = 0.0) -> int:
	var changed: Array[Vector2i] = []

	for coord in get_area_coords(center_coord, radius, true):
		var cell := get_cell(coord)
		if cell == null:
			continue

		var distance := sqrt(float(_grid_distance_squared(coord, center_coord)))
		var falloff := clampf(1.0 - distance / float(maxi(radius, 1)), 0.20, 1.0)
		cell.vegetation = clampf(cell.vegetation + amount * falloff, 0.0, 1.0)
		cell.fertility = clampf(cell.fertility + fertility_bonus * falloff, 0.0, 1.0)
		cell.soil_health = clampf(cell.soil_health + fertility_bonus * 0.5 * falloff, 0.0, 1.0)

		if cell.vegetation >= 0.62:
			cell.biome = "forest"
		elif cell.biome == "forest" and cell.vegetation < 0.38:
			cell.biome = "plain"

		changed.append(coord)

	if not changed.is_empty():
		cells_changed.emit(changed)

	return changed.size()


func get_nature_stats() -> Dictionary:
	var land_count := 0
	var average_water := 0.0
	var average_vegetation := 0.0
	var average_fertility := 0.0
	var flooded_count := 0
	var dry_count := 0
	var ecology := 0.0

	for coord in cells.keys():
		var cell := get_cell(coord)
		if cell == null or not cell.is_land:
			continue

		land_count += 1
		average_water += cell.water
		average_vegetation += cell.vegetation
		average_fertility += cell.fertility
		ecology += cell.get_ecology_score()

		if cell.is_flooded():
			flooded_count += 1
		elif cell.water <= 0.08:
			dry_count += 1

	if land_count <= 0:
		return {
			"land_count": 0,
			"average_water": 0.0,
			"average_vegetation": 0.0,
			"average_fertility": 0.0,
			"flooded_count": 0,
			"dry_count": 0,
			"balance": 0.0
		}

	return {
		"land_count": land_count,
		"average_water": average_water / float(land_count),
		"average_vegetation": average_vegetation / float(land_count),
		"average_fertility": average_fertility / float(land_count),
		"flooded_count": flooded_count,
		"dry_count": dry_count,
		"balance": clampf(ecology / float(land_count) * 100.0, 0.0, 100.0)
	}


func get_cell_description(coord: Vector2i) -> String:
	var cell := get_cell(coord)
	if cell == null:
		return "Fora dos limites do mundo."

	var biome_label := "Água"
	if cell.is_land:
		match cell.biome:
			"forest":
				biome_label = "Floresta"
			"plain":
				biome_label = "Planície"
			_:
				biome_label = "Terra"

	return "Bioma: %s\nAltura: %d\nÁgua: %s (%d%%)\nFertilidade: %d%%\nVegetação: %d%%\nSaúde do solo: %d%%" % [
		biome_label,
		cell.height,
		cell.get_water_label(),
		roundi(clampf(cell.water / 3.0, 0.0, 1.0) * 100.0),
		roundi(cell.fertility * 100.0),
		roundi(cell.vegetation * 100.0),
		roundi(cell.soil_health * 100.0)
	]



func _grid_distance_squared(a: Vector2i, b: Vector2i) -> int:
	var dx := a.x - b.x
	var dy := a.y - b.y
	return dx * dx + dy * dy


func _refresh_cell_after_height_change(cell: TerrainCell) -> void:
	if cell.height <= 0:
		cell.is_land = false
		cell.biome = "water"
		cell.fertility = 0.0
		cell.vegetation = 0.0
		cell.soil_health = 1.0
		cell.water = 3.0
		return

	cell.is_land = true

	if cell.biome == "water":
		cell.biome = "plain"
		cell.fertility = 0.35
		cell.vegetation = 0.12
		cell.soil_health = 0.62
		cell.water = 0.32
	else:
		cell.water = clampf(cell.water, 0.0, 2.2)

	if cell.height >= 6 and cell.biome != "forest":
		cell.fertility = minf(cell.fertility, 0.45)

	if cell.height <= 1:
		cell.water = maxf(cell.water, 0.45)


func to_save_data() -> Dictionary:
	var saved_cells: Array[Dictionary] = []
	for coord in cells.keys():
		var cell := get_cell(coord)
		if cell != null:
			saved_cells.append(cell.to_save_data())

	return {
		"size": {"x": size.x, "y": size.y},
		"min_height": min_height,
		"max_height": max_height,
		"cells": saved_cells
	}


func load_save_data(data: Dictionary) -> void:
	var size_data: Dictionary = data.get("size", {"x": size.x, "y": size.y})
	size = Vector2i(int(size_data.get("x", size.x)), int(size_data.get("y", size.y)))
	min_height = int(data.get("min_height", min_height))
	max_height = int(data.get("max_height", max_height))
	cells.clear()

	var saved_cells: Array = data.get("cells", [])
	for cell_data in saved_cells:
		if typeof(cell_data) != TYPE_DICTIONARY:
			continue

		var cell := TerrainCell.new()
		cell.load_save_data(cell_data)
		cells[cell.coord] = cell

	if cells.is_empty():
		generate_island(size if size != Vector2i.ZERO else Vector2i(44, 44))
		return

	cells_changed.emit(cells.keys())

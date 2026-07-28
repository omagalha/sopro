extends Node2D
class_name SoproBuildingManager

signal buildings_changed
signal village_changed(summary: Dictionary)
signal building_placed(building: SoproBuilding)
signal building_finished(building: SoproBuilding)
signal farm_harvested(building: SoproBuilding, amount: int)
signal well_used(building: SoproBuilding, affected_cells: int)
signal ritual_completed(building: SoproBuilding, essence_gained: float, villager_name: String)

var terrain: TerrainSystem
var terrain_view: TerrainView
var resource_manager: SoproResourceManager
var game_state: GameState

var buildings: Array[SoproBuilding] = []
var occupied_coords: Dictionary = {}
var definitions: Dictionary = {}
var next_building_id: int = 1
var storage_coord: Vector2i = Vector2i(-1, -1)


func setup(new_terrain: TerrainSystem, new_terrain_view: TerrainView, new_game_state: GameState = null) -> void:
	terrain = new_terrain
	terrain_view = new_terrain_view
	game_state = new_game_state

	if terrain != null and not terrain.cells_changed.is_connected(_on_terrain_cells_changed):
		terrain.cells_changed.connect(_on_terrain_cells_changed)

	_load_definitions()
	generate_starting_buildings()


func set_resource_manager(new_resource_manager: SoproResourceManager) -> void:
	resource_manager = new_resource_manager


func generate_starting_buildings() -> void:
	for building in buildings:
		if is_instance_valid(building):
			building.queue_free()

	buildings.clear()
	occupied_coords.clear()
	next_building_id = 1

	var center := Vector2i(terrain.size.x / 2, terrain.size.y / 2)
	storage_coord = _find_buildable_near(center, 8, "storage")
	_spawn_building("storage", storage_coord, "operational")

	var house_offsets: Array[Vector2i] = [
		Vector2i(-3, 0),
		Vector2i(3, 0),
		Vector2i(0, -3),
		Vector2i(0, 3)
	]

	for offset in house_offsets:
		var house_coord := _find_buildable_near(storage_coord + offset, 4, "house")
		if house_coord != Vector2i(-1, -1):
			_spawn_building("house", house_coord, "operational")

	var farm_coord := _find_buildable_near(storage_coord + Vector2i(4, -3), 7, "farm")
	if farm_coord != Vector2i(-1, -1):
		_spawn_building("farm", farm_coord, "operational")

	var well_coord := _find_buildable_near(storage_coord + Vector2i(-4, -3), 7, "well")
	if well_coord != Vector2i(-1, -1):
		_spawn_building("well", well_coord, "construction", 4.0)

	var shrine_coord := _find_buildable_near(storage_coord + Vector2i(0, 6), 9, "shrine")
	if shrine_coord != Vector2i(-1, -1):
		_spawn_building("shrine", shrine_coord, "construction", 0.0)

	_emit_village_changed()
	buildings_changed.emit()


func get_storage_coord() -> Vector2i:
	return storage_coord


func get_home_coord(index: int) -> Vector2i:
	var houses := get_operational_buildings("house")

	if houses.is_empty():
		return storage_coord

	return houses[index % houses.size()].coord


func get_population_capacity() -> int:
	var capacity_total := 0

	for building in buildings:
		if not is_instance_valid(building):
			continue

		if building.is_operational() and building.building_type == "house":
			capacity_total += building.capacity

	return max(capacity_total, 8)


func get_building_at_world(world_position: Vector2, radius: float = 28.0) -> SoproBuilding:
	var best: SoproBuilding = null
	var best_distance := radius * radius

	for building in buildings:
		if not is_instance_valid(building):
			continue

		var distance := building.global_position.distance_squared_to(world_position)
		if distance <= best_distance:
			best = building
			best_distance = distance

	return best


func try_place_blueprint(building_type: String, desired_coord: Vector2i) -> Dictionary:
	if not definitions.has(building_type):
		return {
			"success": false,
			"message": "Essa construção ainda não existe nos registros da aldeia."
		}

	var coord := desired_coord
	if resource_manager != null and resource_manager.has_node_at_coord(coord):
		coord = _find_buildable_near(desired_coord, 2, building_type)

	if not can_place_building_at(building_type, coord):
		coord = _find_buildable_near(desired_coord, 2, building_type)

	if coord == Vector2i(-1, -1):
		return {
			"success": false,
			"message": "Escolha uma terra livre, estável e seca para iniciar a obra."
		}

	var definition: Dictionary = definitions.get(building_type, {})
	var cost: Dictionary = definition.get("cost", {})

	if resource_manager == null:
		return {
			"success": false,
			"message": "A aldeia ainda não consegue separar recursos para obras."
		}

	if not resource_manager.can_afford(cost):
		return {
			"success": false,
			"message": "Recursos insuficientes. Custo: %s." % resource_manager.format_cost(cost)
		}

	if resource_manager.has_node_at_coord(coord):
		return {
			"success": false,
			"message": "Há um recurso natural nesse ponto. Colete-o antes de construir."
		}

	resource_manager.consume_many(cost)

	var building := _spawn_building(building_type, coord, "construction", 0.0)
	building_placed.emit(building)
	_emit_village_changed()
	buildings_changed.emit()

	return {
		"success": true,
		"building": building,
		"message": "A aldeia marcou uma nova obra: %s." % building.display_name
	}


func can_place_building_at(building_type: String, coord: Vector2i) -> bool:
	if terrain == null or not terrain.has_cell(coord):
		return false

	if occupied_coords.has(coord):
		return false

	var cell := terrain.get_cell(coord)
	if cell == null or not cell.is_land or cell.is_flooded():
		return false

	if cell.height <= 0:
		return false

	match building_type:
		"farm":
			return cell.fertility >= 0.34 and cell.height <= 6
		"well":
			return cell.height <= 5
		"shrine":
			return cell.height >= 2
		_:
			return true


func has_construction_site() -> bool:
	for building in buildings:
		if is_instance_valid(building) and building.is_under_construction():
			return true

	return false


func get_nearest_construction_site(from_coord: Vector2i) -> SoproBuilding:
	var best: SoproBuilding = null
	var best_score := INF

	for building in buildings:
		if not is_instance_valid(building):
			continue

		if not building.is_under_construction():
			continue

		var distance := _grid_distance_squared(from_coord, building.coord)
		var urgency := 100.0 - float(building.get_construction_percent())
		var score := float(distance) - urgency * 0.15

		if score < best_score:
			best = building
			best_score = score

	return best


func get_operational_buildings(building_type: String = "") -> Array[SoproBuilding]:
	var result: Array[SoproBuilding] = []

	for building in buildings:
		if not is_instance_valid(building):
			continue

		if not building.is_operational():
			continue

		if building_type != "" and building.building_type != building_type:
			continue

		result.append(building)

	return result


func get_building_count(building_type: String = "", operational_only: bool = false) -> int:
	var count := 0

	for building in buildings:
		if not is_instance_valid(building):
			continue

		if operational_only and not building.is_operational():
			continue

		if building_type != "" and building.building_type != building_type:
			continue

		count += 1

	return count


func get_random_building_coord(building_type: String = "", operational_only: bool = false) -> Vector2i:
	var candidates: Array[SoproBuilding] = []

	for building in buildings:
		if not is_instance_valid(building):
			continue

		if operational_only and not building.is_operational():
			continue

		if building_type != "" and building.building_type != building_type:
			continue

		candidates.append(building)

	if candidates.is_empty():
		return Vector2i(-1, -1)

	return candidates[randi() % candidates.size()].coord


func get_nearest_operational_building(from_coord: Vector2i, building_type: String) -> SoproBuilding:
	var best: SoproBuilding = null
	var best_distance := INF

	for building in get_operational_buildings(building_type):
		var distance := _grid_distance_squared(from_coord, building.coord)

		if distance < best_distance:
			best = building
			best_distance = distance

	return best


func get_nearest_workable_farm(from_coord: Vector2i) -> SoproBuilding:
	var best: SoproBuilding = null
	var best_distance := INF

	for farm in get_operational_buildings("farm"):
		var cell := terrain.get_cell(farm.coord)
		if cell == null or cell.is_flooded():
			continue

		var distance := _grid_distance_squared(from_coord, farm.coord)
		if distance < best_distance:
			best = farm
			best_distance = distance

	return best


func get_nearest_usable_well(from_coord: Vector2i) -> SoproBuilding:
	var best: SoproBuilding = null
	var best_distance := INF

	for well in get_operational_buildings("well"):
		if not well.can_use_well():
			continue

		var distance := _grid_distance_squared(from_coord, well.coord)
		if distance < best_distance:
			best = well
			best_distance = distance

	return best


func get_nearest_ready_shrine(from_coord: Vector2i) -> SoproBuilding:
	var best: SoproBuilding = null
	var best_distance := INF

	for shrine in get_operational_buildings("shrine"):
		if not shrine.can_do_ritual():
			continue

		var distance := _grid_distance_squared(from_coord, shrine.coord)
		if distance < best_distance:
			best = shrine
			best_distance = distance

	return best


func perform_build_work(building: SoproBuilding, worker_profession: String, worker_trait: String = "") -> Dictionary:
	if building == null or not is_instance_valid(building):
		return {"success": false, "completed": false, "message": "A obra não existe mais."}

	if not building.is_under_construction():
		return {"success": false, "completed": false, "message": "A construção já está pronta."}

	var amount := randf_range(1.10, 2.10)
	if worker_profession == "Construtor":
		amount *= 1.65
	if worker_trait == "Ambicioso":
		amount *= 1.18
	if worker_trait == "Impulsivo":
		amount *= 1.08

	var completed := building.add_build_progress(amount)

	if completed:
		if game_state != null:
			game_state.adjust_trust(1.6, -0.2, -0.8)
		building_finished.emit(building)
		_emit_village_changed()
		buildings_changed.emit()
		return {
			"success": true,
			"completed": true,
			"message": "%s ficou pronto." % building.display_name
		}

	_emit_village_changed()
	return {
		"success": true,
		"completed": false,
		"message": "A obra de %s avançou para %d%%." % [building.display_name, building.get_construction_percent()]
	}


func perform_farm_work(farm: SoproBuilding, worker_profession: String = "") -> Dictionary:
	if farm == null or not is_instance_valid(farm) or not farm.is_operational() or farm.building_type != "farm":
		return {"success": false, "harvested": false, "amount": 0, "message": "Não há plantação pronta."}

	var cell := terrain.get_cell(farm.coord)
	if cell == null or not cell.is_land:
		return {"success": false, "harvested": false, "amount": 0, "message": "A plantação perdeu contato com a terra."}

	if cell.is_flooded():
		cell.soil_health = maxf(0.0, cell.soil_health - 0.02)
		farm.production_progress = maxf(0.0, farm.production_progress - 4.0)
		farm.queue_redraw()
		return {"success": true, "harvested": false, "amount": 0, "message": "A plantação está alagada e produz pouco."}

	var water_factor := clampf(cell.water / 0.75, 0.18, 1.35)
	var fertility_factor := clampf(cell.fertility * 0.75 + cell.soil_health * 0.45, 0.25, 1.35)
	var work := randf_range(12.0, 20.0) * water_factor * fertility_factor

	if worker_profession == "Agricultor":
		work *= 1.45

	farm.production_progress = clampf(farm.production_progress + work, 0.0, 130.0)
	cell.soil_health = clampf(cell.soil_health - 0.0035, 0.05, 1.0)

	if farm.production_progress >= 100.0:
		var amount := maxi(2, roundi(3.0 + cell.fertility * 5.0 + cell.soil_health * 3.0))
		if resource_manager != null:
			resource_manager.add_stored("food", amount)

		farm.production_progress = maxf(0.0, farm.production_progress - 100.0)
		farm_harvested.emit(farm, amount)
		farm.queue_redraw()
		_emit_village_changed()

		return {
			"success": true,
			"harvested": true,
			"amount": amount,
			"message": "A plantação rendeu %d de alimento." % amount
		}

	farm.queue_redraw()
	return {
		"success": true,
		"harvested": false,
		"amount": 0,
		"message": "A plantação foi cuidada (%d%%)." % roundi(farm.production_progress)
	}


func perform_well_work(well: SoproBuilding) -> Dictionary:
	if well == null or not is_instance_valid(well) or not well.can_use_well():
		return {"success": false, "message": "O poço ainda não pode ser usado."}

	var affected := terrain.add_water_area(well.coord, 4, 0.34)
	well.start_cooldown(7.5)

	if game_state != null:
		game_state.adjust_trust(0.5, -0.1, -0.2)

	well_used.emit(well, affected)
	_emit_village_changed()

	return {
		"success": true,
		"affected": affected,
		"message": "Água do poço correu por %d células próximas." % affected
	}


func perform_ritual(shrine: SoproBuilding, villager: SoproVillager) -> Dictionary:
	if shrine == null or not is_instance_valid(shrine) or not shrine.can_do_ritual():
		return {"success": false, "essence": 0.0, "message": "O santuário aguarda silêncio."}

	var faith_level := 0.5
	var villager_name := "alguém"

	if villager != null and is_instance_valid(villager):
		faith_level = villager.faith.faith_level
		villager_name = villager.villager_name

	var essence_gain := randf_range(2.0, 4.0) + faith_level * 4.0

	if game_state != null:
		game_state.add_essence(essence_gain)
		game_state.adjust_trust(0.8, 0.0, -0.5)

	shrine.start_cooldown(randf_range(8.0, 13.0))
	ritual_completed.emit(shrine, essence_gain, villager_name)
	_emit_village_changed()

	return {
		"success": true,
		"essence": essence_gain,
		"message": "%s conduziu um ritual e gerou %d de Essência." % [villager_name, roundi(essence_gain)]
	}


func get_village_summary() -> Dictionary:
	var operational := 0
	var construction := 0
	var by_type: Dictionary = {}

	for building in buildings:
		if not is_instance_valid(building):
			continue

		by_type[building.building_type] = int(by_type.get(building.building_type, 0)) + 1

		if building.is_operational():
			operational += 1
		else:
			construction += 1

	return {
		"total": buildings.size(),
		"operational": operational,
		"construction": construction,
		"capacity": get_population_capacity(),
		"by_type": by_type
	}


func get_village_summary_text() -> String:
	var summary := get_village_summary()
	return "Construções: %d prontas, %d em obra\nCapacidade populacional: %d\nCasas: %d | Plantações: %d | Poços: %d | Santuários: %d" % [
		int(summary.get("operational", 0)),
		int(summary.get("construction", 0)),
		int(summary.get("capacity", 0)),
		_count_buildings("house"),
		_count_buildings("farm"),
		_count_buildings("well"),
		_count_buildings("shrine")
	]


func _spawn_building(building_type: String, coord: Vector2i, new_status: String = "operational", starting_progress: float = -1.0) -> SoproBuilding:
	var definition: Dictionary = definitions.get(building_type, {})
	var building := SoproBuilding.new()
	building.name = "%s_%03d" % [_safe_name(building_type), next_building_id]
	building.setup(next_building_id, building_type, coord, terrain_view, definition, new_status, starting_progress)
	building.visual_changed.connect(func() -> void:
		_emit_village_changed()
	)

	next_building_id += 1
	add_child(building)
	buildings.append(building)
	occupied_coords[coord] = true

	if resource_manager != null:
		resource_manager.remove_node_at_coord(coord)
		resource_manager.add_blocked_coord(coord)

	if building_type == "storage":
		storage_coord = coord

	return building


func _find_buildable_near(start_coord: Vector2i, radius: int, building_type: String) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_distance := INF

	for coord in terrain.get_area_coords(start_coord, radius, true):
		if not can_place_building_at(building_type, coord):
			continue

		if resource_manager != null and resource_manager.has_node_at_coord(coord):
			continue

		var distance := _grid_distance_squared(coord, start_coord)
		if distance < best_distance:
			best = coord
			best_distance = distance

	return best


func _count_buildings(building_type: String) -> int:
	var count := 0
	for building in buildings:
		if is_instance_valid(building) and building.building_type == building_type:
			count += 1
	return count


func _load_definitions() -> void:
	definitions = DataLoader.load_json_file("res://data/buildings/buildings.json", _fallback_definitions())


func _fallback_definitions() -> Dictionary:
	return {
		"storage": {
			"display_name": "Depósito de Pedra Clara",
			"cost": {},
			"build_required": 1,
			"capacity": 0
		},
		"house": {
			"display_name": "Casa de Palha",
			"cost": {"wood": 10, "stone": 2},
			"build_required": 7,
			"capacity": 6
		},
		"farm": {
			"display_name": "Plantação de Vale",
			"cost": {"wood": 8, "food": 2},
			"build_required": 9,
			"capacity": 0
		},
		"well": {
			"display_name": "Poço de Raiz",
			"cost": {"wood": 6, "stone": 10},
			"build_required": 12,
			"capacity": 0
		},
		"shrine": {
			"display_name": "Santuário do Sopro",
			"cost": {"wood": 14, "stone": 12},
			"build_required": 18,
			"capacity": 0
		}
	}


func _on_terrain_cells_changed(_changed_cells: Array) -> void:
	for building in buildings:
		if is_instance_valid(building):
			building.update_visual_position()


func _emit_village_changed() -> void:
	village_changed.emit(get_village_summary())


func _grid_distance_squared(a: Vector2i, b: Vector2i) -> int:
	var dx := a.x - b.x
	var dy := a.y - b.y
	return dx * dx + dy * dy


func _safe_name(type_id: String) -> String:
	match type_id:
		"storage":
			return "Storage"
		"house":
			return "House"
		"farm":
			return "Farm"
		"well":
			return "Well"
		"shrine":
			return "Shrine"
		_:
			return "Building"


func to_save_data() -> Dictionary:
	var saved_buildings: Array[Dictionary] = []
	for building in buildings:
		if is_instance_valid(building):
			saved_buildings.append(building.to_save_data())

	return {
		"next_building_id": next_building_id,
		"storage_coord": {"x": storage_coord.x, "y": storage_coord.y},
		"buildings": saved_buildings
	}


func load_save_data(data: Dictionary) -> void:
	_clear_buildings()

	next_building_id = 1
	var storage_data: Dictionary = data.get("storage_coord", {"x": storage_coord.x, "y": storage_coord.y})
	storage_coord = Vector2i(int(storage_data.get("x", -1)), int(storage_data.get("y", -1)))

	var saved_buildings: Array = data.get("buildings", [])
	for building_data in saved_buildings:
		if typeof(building_data) != TYPE_DICTIONARY:
			continue

		_spawn_building_from_save(building_data)

	next_building_id = maxi(next_building_id, int(data.get("next_building_id", next_building_id)))

	if buildings.is_empty():
		generate_starting_buildings()
		return

	_emit_village_changed()
	buildings_changed.emit()


func _clear_buildings() -> void:
	for building in buildings:
		if is_instance_valid(building):
			if resource_manager != null:
				resource_manager.remove_blocked_coord(building.coord)
			building.queue_free()

	buildings.clear()
	occupied_coords.clear()
	storage_coord = Vector2i(-1, -1)


func _spawn_building_from_save(data: Dictionary) -> SoproBuilding:
	var building_id := int(data.get("id", next_building_id))
	var building_type := str(data.get("type", "house"))
	var coord_data: Dictionary = data.get("coord", {"x": 0, "y": 0})
	var coord := Vector2i(int(coord_data.get("x", 0)), int(coord_data.get("y", 0)))
	var definition: Dictionary = definitions.get(building_type, {})
	var status := str(data.get("status", "operational"))
	var starting_progress := float(data.get("build_progress", -1.0))

	var building := SoproBuilding.new()
	building.name = "%s_%03d" % [_safe_name(building_type), building_id]
	building.setup(building_id, building_type, coord, terrain_view, definition, status, starting_progress)
	building.apply_saved_runtime_data(data)
	building.visual_changed.connect(func() -> void:
		_emit_village_changed()
	)

	add_child(building)
	buildings.append(building)
	occupied_coords[coord] = true
	next_building_id = maxi(next_building_id, building_id + 1)

	if resource_manager != null:
		resource_manager.remove_node_at_coord(coord)
		resource_manager.add_blocked_coord(coord)

	if building_type == "storage":
		storage_coord = coord

	return building

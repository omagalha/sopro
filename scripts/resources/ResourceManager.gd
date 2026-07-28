extends Node2D
class_name SoproResourceManager

signal stored_resources_changed(wood: int, food: int, stone: int)
signal world_resources_changed

var terrain: TerrainSystem
var terrain_view: TerrainView

var stored: Dictionary = {
	"wood": 32,
	"food": 38,
	"stone": 20
}

var world_nodes: Array[SoproResourceNode] = []
var occupied_coords: Dictionary = {}
var blocked_coords: Dictionary = {}
var next_node_id: int = 1


func setup(new_terrain: TerrainSystem, new_terrain_view: TerrainView) -> void:
	terrain = new_terrain
	terrain_view = new_terrain_view

	if terrain != null and not terrain.cells_changed.is_connected(_on_terrain_cells_changed):
		terrain.cells_changed.connect(_on_terrain_cells_changed)

	generate_starting_resources()
	_emit_stored_resources_changed()


func generate_starting_resources() -> void:
	for node in world_nodes:
		if is_instance_valid(node):
			node.queue_free()

	world_nodes.clear()
	occupied_coords.clear()
	next_node_id = 1

	_spawn_many("wood", 30, "forest", 4, 8)
	_spawn_many("food", 20, "plain", 2, 5)
	_spawn_many("stone", 16, "", 3, 7)

	world_resources_changed.emit()


func get_stored(resource_type: String) -> int:
	return int(stored.get(resource_type, 0))


func add_stored(resource_type: String, amount: int) -> void:
	if amount <= 0:
		return

	stored[resource_type] = get_stored(resource_type) + amount
	_emit_stored_resources_changed()


func adjust_stored(resource_type: String, delta: int) -> int:
	if delta == 0:
		return 0

	var before := get_stored(resource_type)
	var after := maxi(0, before + delta)
	stored[resource_type] = after
	_emit_stored_resources_changed()
	return after - before


func consume(resource_type: String, amount: int) -> bool:
	if amount <= 0:
		return true

	if get_stored(resource_type) < amount:
		return false

	stored[resource_type] = get_stored(resource_type) - amount
	_emit_stored_resources_changed()
	return true


func can_afford(cost: Dictionary) -> bool:
	for key in cost.keys():
		if get_stored(str(key)) < int(cost[key]):
			return false

	return true


func consume_many(cost: Dictionary) -> bool:
	if not can_afford(cost):
		return false

	for key in cost.keys():
		var resource_type := str(key)
		var amount := int(cost[key])
		if amount > 0:
			stored[resource_type] = get_stored(resource_type) - amount

	_emit_stored_resources_changed()
	return true


func harvest_from_node(node: SoproResourceNode, quantity: int) -> int:
	if node == null or not is_instance_valid(node):
		return 0

	var taken := node.harvest(quantity)
	if node.is_depleted():
		occupied_coords.erase(node.coord)
		world_nodes.erase(node)
		node.queue_free()

	if taken > 0:
		world_resources_changed.emit()

	return taken


func has_node_at_coord(coord: Vector2i) -> bool:
	return occupied_coords.has(coord)


func remove_node_at_coord(coord: Vector2i) -> bool:
	for node in world_nodes:
		if not is_instance_valid(node):
			continue

		if node.coord == coord:
			_remove_node(node)
			world_resources_changed.emit()
			return true

	return false


func add_blocked_coord(coord: Vector2i) -> void:
	blocked_coords[coord] = true


func remove_blocked_coord(coord: Vector2i) -> void:
	blocked_coords.erase(coord)


func is_blocked_coord(coord: Vector2i) -> bool:
	return blocked_coords.has(coord)



func spawn_resource_if_possible(resource_type: String, coord: Vector2i, amount: int, allow_food_on_plain: bool = true) -> bool:
	if terrain == null:
		return false

	if occupied_coords.has(coord) or blocked_coords.has(coord):
		return false

	var cell := terrain.get_cell(coord)
	if cell == null or not cell.is_land or cell.is_flooded():
		return false

	match resource_type:
		"wood":
			if cell.vegetation < 0.55:
				return false
		"food":
			if not allow_food_on_plain:
				return false
			if cell.fertility < 0.42 or cell.water < 0.18:
				return false
		"stone":
			if cell.height < 4:
				return false
		_:
			return false

	_spawn_node(resource_type, coord, amount)
	world_resources_changed.emit()
	return true


func try_spawn_near(resource_type: String, center_coord: Vector2i, radius: int, amount: int) -> bool:
	if terrain == null:
		return false

	var candidates := terrain.get_area_coords(center_coord, radius, true)
	candidates.shuffle()

	for coord in candidates:
		if spawn_resource_if_possible(resource_type, coord, amount):
			return true

	return false


func get_lowest_stored_resource() -> String:
	var lowest_type := "food"
	var lowest_amount := get_stored("food")

	for resource_type in ["wood", "stone"]:
		var amount := get_stored(resource_type)
		if amount < lowest_amount:
			lowest_type = resource_type
			lowest_amount = amount

	return lowest_type


func get_nearest_available_node(from_coord: Vector2i, resource_type: String) -> SoproResourceNode:
	var best: SoproResourceNode = null
	var best_distance := INF

	for node in world_nodes:
		if not is_instance_valid(node):
			continue

		if node.is_depleted():
			continue

		if node.resource_type != resource_type:
			continue

		var cell := terrain.get_cell(node.coord)
		if cell == null or not cell.is_land or cell.is_flooded():
			continue

		var distance := Vector2(float(node.coord.x), float(node.coord.y)).distance_squared_to(Vector2(float(from_coord.x), float(from_coord.y)))
		if distance < best_distance:
			best = node
			best_distance = distance

	return best


func get_resource_node_at_world(world_position: Vector2, radius: float = 22.0) -> SoproResourceNode:
	var best: SoproResourceNode = null
	var best_distance := radius * radius

	for node in world_nodes:
		if not is_instance_valid(node):
			continue

		var distance := node.global_position.distance_squared_to(world_position)
		if distance <= best_distance:
			best = node
			best_distance = distance

	return best


func get_world_resource_count(resource_type: String = "") -> int:
	var count := 0

	for node in world_nodes:
		if not is_instance_valid(node):
			continue

		if node.is_depleted():
			continue

		if resource_type != "" and node.resource_type != resource_type:
			continue

		count += 1

	return count


func get_storage_summary() -> String:
	return "Madeira: %d\nAlimento: %d\nPedra: %d" % [
		get_stored("wood"),
		get_stored("food"),
		get_stored("stone")
	]


func format_cost(cost: Dictionary) -> String:
	if cost.is_empty():
		return "nenhum"

	var parts: Array[String] = []

	for key in ["wood", "food", "stone"]:
		var amount := int(cost.get(key, 0))
		if amount <= 0:
			continue

		parts.append("%d %s" % [amount, get_resource_label(str(key)).to_lower()])

	if parts.is_empty():
		return "nenhum"

	return ", ".join(parts)


func get_resource_label(resource_type: String) -> String:
	match resource_type:
		"wood":
			return "Madeira"
		"food":
			return "Alimento"
		"stone":
			return "Pedra"
		_:
			return "Recurso"


func _spawn_many(resource_type: String, count: int, preferred_biome: String, min_amount: int, max_amount: int) -> void:
	var attempts := 0
	var spawned := 0
	var max_attempts := count * 18

	while spawned < count and attempts < max_attempts:
		attempts += 1

		var coord := terrain.get_random_land_coord(preferred_biome)
		if coord == Vector2i(-1, -1):
			return

		if occupied_coords.has(coord) or blocked_coords.has(coord):
			continue

		var cell := terrain.get_cell(coord)
		if cell == null or not cell.is_land:
			continue

		if resource_type == "stone" and cell.height < 4:
			continue

		if resource_type == "food" and cell.water <= 0.12:
			continue

		_spawn_node(resource_type, coord, randi_range(min_amount, max_amount))
		spawned += 1


func _spawn_node(resource_type: String, coord: Vector2i, amount: int) -> SoproResourceNode:
	var node := SoproResourceNode.new()
	node.name = "%s_%03d" % [_resource_label_for_name(resource_type), next_node_id]
	node.setup(next_node_id, resource_type, coord, amount, terrain_view)
	next_node_id += 1

	add_child(node)
	world_nodes.append(node)
	occupied_coords[coord] = true
	return node


func _remove_node(node: SoproResourceNode) -> void:
	if node == null or not is_instance_valid(node):
		return

	occupied_coords.erase(node.coord)
	world_nodes.erase(node)
	node.queue_free()


func _emit_stored_resources_changed() -> void:
	stored_resources_changed.emit(get_stored("wood"), get_stored("food"), get_stored("stone"))


func _on_terrain_cells_changed(_changed_cells: Array) -> void:
	var to_remove: Array[SoproResourceNode] = []

	for node in world_nodes:
		if not is_instance_valid(node):
			continue

		var cell := terrain.get_cell(node.coord)
		if cell == null or not cell.is_land or cell.is_flooded():
			to_remove.append(node)
			continue

		node.update_visual_position()

	for node in to_remove:
		_remove_node(node)

	if not to_remove.is_empty():
		world_resources_changed.emit()


func _resource_label_for_name(resource_type: String) -> String:
	match resource_type:
		"wood":
			return "Madeira"
		"food":
			return "Alimento"
		"stone":
			return "Pedra"
		_:
			return "Recurso"


func to_save_data() -> Dictionary:
	var saved_nodes: Array[Dictionary] = []
	for node in world_nodes:
		if is_instance_valid(node) and not node.is_depleted():
			saved_nodes.append(node.to_save_data())

	return {
		"stored": stored.duplicate(true),
		"next_node_id": next_node_id,
		"world_nodes": saved_nodes
	}


func load_save_data(data: Dictionary) -> void:
	_clear_world_nodes()

	var saved_stored: Dictionary = data.get("stored", stored)
	for resource_type in ["wood", "food", "stone"]:
		stored[resource_type] = maxi(0, int(saved_stored.get(resource_type, stored.get(resource_type, 0))))

	next_node_id = maxi(1, int(data.get("next_node_id", 1)))

	var saved_nodes: Array = data.get("world_nodes", [])
	for node_data in saved_nodes:
		if typeof(node_data) != TYPE_DICTIONARY:
			continue

		_spawn_node_from_save(node_data)

	_emit_stored_resources_changed()
	world_resources_changed.emit()


func _clear_world_nodes() -> void:
	for node in world_nodes:
		if is_instance_valid(node):
			node.queue_free()

	world_nodes.clear()
	occupied_coords.clear()
	blocked_coords.clear()


func _spawn_node_from_save(data: Dictionary) -> void:
	var coord_data: Dictionary = data.get("coord", {"x": 0, "y": 0})
	var coord := Vector2i(int(coord_data.get("x", 0)), int(coord_data.get("y", 0)))
	var node_id := int(data.get("id", next_node_id))
	var resource_type := str(data.get("type", "wood"))
	var amount := maxi(1, int(data.get("amount", 1)))

	var node := SoproResourceNode.new()
	node.name = "%s_%03d" % [_resource_label_for_name(resource_type), node_id]
	node.setup(node_id, resource_type, coord, amount, terrain_view)

	add_child(node)
	world_nodes.append(node)
	occupied_coords[coord] = true
	next_node_id = maxi(next_node_id, node_id + 1)

extends Node2D
class_name SoproVillagerManager

signal population_changed(current: int)
signal villager_arrived(villager: SoproVillager, reason: String)

var terrain: TerrainSystem
var terrain_view: TerrainView
var resource_manager: SoproResourceManager
var building_manager: SoproBuildingManager
var game_state: GameState

var villagers: Array[SoproVillager] = []
var next_villager_id: int = 1
var growth_accumulator: float = 0.0
var growth_interval: float = 42.0
var max_population_for_prototype: int = 40

var names: Array[String] = [
	"Aru", "Lia", "Naru", "Sema", "Tavo", "Iri", "Mako", "Dara",
	"Olin", "Vera", "Nilo", "Asha", "Pavo", "Luma", "Rami", "Suri",
	"Keno", "Mira", "Tuli", "Ena", "Boro", "Yara", "Ivo", "Nami",
	"Zuna", "Eron", "Sila", "Taru", "Mavi", "Noa", "Hara", "Elu"
]

var traits: Array[String] = [
	"Corajoso", "Curioso", "Devoto", "Cético", "Ambicioso",
	"Compassivo", "Impulsivo", "Tradicionalista"
]

var professions: Array[String] = [
	"Agricultor", "Construtor", "Explorador", "Curandeiro", "Guardião", "Líder espiritual"
]


func setup(new_terrain: TerrainSystem, new_terrain_view: TerrainView, new_resource_manager: SoproResourceManager, new_building_manager: SoproBuildingManager, new_game_state: GameState) -> void:
	terrain = new_terrain
	terrain_view = new_terrain_view
	resource_manager = new_resource_manager
	building_manager = new_building_manager
	game_state = new_game_state

	if terrain != null and not terrain.cells_changed.is_connected(_on_terrain_cells_changed):
		terrain.cells_changed.connect(_on_terrain_cells_changed)

	spawn_starting_villagers(22)


func _process(delta: float) -> void:
	growth_accumulator += delta

	if growth_accumulator >= growth_interval:
		growth_accumulator = 0.0
		_try_population_growth()


func spawn_starting_villagers(count: int) -> void:
	for villager in villagers:
		if is_instance_valid(villager):
			villager.queue_free()

	villagers.clear()
	next_villager_id = 1

	var storage_coord := building_manager.get_storage_coord()

	for i in range(count):
		var spawn_coord := terrain.get_random_land_coord_near(storage_coord, 6)
		var home_coord := building_manager.get_home_coord(i)

		var profile := _make_profile(spawn_coord, home_coord, false)
		_spawn_villager(profile)

	_emit_population_changed()


func get_villager_at_world(world_position: Vector2, radius: float = 24.0) -> SoproVillager:
	var best: SoproVillager = null
	var best_distance := radius * radius

	for villager in villagers:
		if not is_instance_valid(villager):
			continue

		var distance: float = villager.global_position.distance_squared_to(world_position)
		if distance <= best_distance:
			best = villager
			best_distance = distance

	return best


func get_villagers_near_coord(center_coord: Vector2i, radius: int) -> Array[SoproVillager]:
	var result: Array[SoproVillager] = []
	var radius_sq := radius * radius

	for villager in villagers:
		if not is_instance_valid(villager):
			continue

		if _grid_distance_squared(villager.coord, center_coord) <= radius_sq:
			result.append(villager)

	return result


func heal_villagers_near(center_coord: Vector2i, radius: int, amount: float) -> int:
	var healed := 0

	for villager in get_villagers_near_coord(center_coord, radius):
		if villager.needs.health >= 99.0:
			continue

		villager.needs.heal(amount)
		villager.faith.adjust(0.08)
		villager.memories.remember("Sentiu uma cura impossível atravessar o corpo.")
		villager.queue_redraw()
		healed += 1

	return healed


func get_population() -> int:
	var count := 0
	for villager in villagers:
		if is_instance_valid(villager):
			count += 1

	return count


func get_living_population() -> int:
	var count := 0
	for villager in villagers:
		if is_instance_valid(villager) and villager.needs.health > 0.0:
			count += 1

	return count


func get_average_faith() -> float:
	var total := 0.0
	var count := 0

	for villager in villagers:
		if not is_instance_valid(villager):
			continue

		total += villager.faith.faith_level
		count += 1

	if count <= 0:
		return 0.0

	return total / float(count)


func get_average_health() -> float:
	var total := 0.0
	var count := 0

	for villager in villagers:
		if not is_instance_valid(villager):
			continue

		total += villager.needs.health
		count += 1

	if count <= 0:
		return 0.0

	return total / float(count)



func apply_culture_profile(profile: Dictionary, major_shift: bool = false) -> Dictionary:
	var groups := {
		"devotees": 0,
		"caretakers": 0,
		"fearful": 0,
		"skeptics": 0,
		"wanderers": 0
	}
	var labels: Dictionary = profile.get("faction_labels", _fallback_faction_labels())
	var sayings: Array = profile.get("sayings", [])
	var revision := int(profile.get("revision", 0))

	for villager in villagers:
		if not is_instance_valid(villager):
			continue

		var group_id := _choose_culture_group(villager, profile)
		groups[group_id] = int(groups.get(group_id, 0)) + 1

		var group_label := str(labels.get(group_id, group_id))
		var role := _choose_culture_role(villager, profile, group_id)
		var saying := _choose_culture_saying(villager, profile, sayings)

		villager.apply_culture_identity(group_id, group_label, role, saying, revision, major_shift)

	return {
		"total": get_population(),
		"groups": groups,
		"labels": labels
	}


func get_culture_distribution() -> Dictionary:
	var groups := {
		"devotees": 0,
		"caretakers": 0,
		"fearful": 0,
		"skeptics": 0,
		"wanderers": 0
	}

	for villager in villagers:
		if not is_instance_valid(villager):
			continue
		groups[villager.belief_group] = int(groups.get(villager.belief_group, 0)) + 1

	return {
		"total": get_population(),
		"groups": groups,
		"labels": _fallback_faction_labels()
	}


func _choose_culture_group(villager: SoproVillager, profile: Dictionary) -> String:
	var tone := str(profile.get("tone", "equilibrio"))
	var aspect := str(profile.get("aspect", "shelter"))
	var dependency := float(profile.get("dependency", 0.0))
	var faith_level: float = villager.faith.faith_level

	if villager.personality_trait == "Cético" or faith_level <= 0.24:
		return "skeptics"

	if tone == "temor" and faith_level >= 0.34:
		return "fearful"

	if game_state != null and game_state.fear > game_state.trust + 12.0 and faith_level >= 0.42:
		return "fearful"

	if faith_level >= 0.72 or villager.personality_trait == "Devoto" or villager.profession == "Líder espiritual":
		return "devotees"

	if aspect in ["water", "green", "healing"] and villager.profession in ["Agricultor", "Curandeiro"]:
		return "caretakers"

	if aspect in ["shelter", "earth"] and villager.profession in ["Construtor", "Guardião"]:
		return "caretakers"

	if villager.personality_trait in ["Compassivo", "Tradicionalista"] and dependency <= 0.76:
		return "caretakers"

	if tone == "duvida" and faith_level < 0.48:
		return "skeptics"

	return "wanderers"


func _choose_culture_role(villager: SoproVillager, profile: Dictionary, group_id: String) -> String:
	var aspect := str(profile.get("aspect", "shelter"))

	match group_id:
		"devotees":
			if villager.profession == "Líder espiritual":
				return "voz do santuário"
			return "guardião de rito"
		"fearful":
			return "vigia de presságio"
		"skeptics":
			if villager.personality_trait == "Curioso" or villager.profession == "Explorador":
				return "perguntador dos sinais"
			return "testemunha cética"
		"caretakers":
			match aspect:
				"water":
					return "zelador das águas"
				"green":
					return "zelador das sementes"
				"healing":
					return "mão de cuidado"
				"earth":
					return "medidor de caminhos"
				"shelter":
					return "guardião das casas"
				"ritual":
					return "guardador de nomes"
				_:
					return "zelador da aldeia"
		_:
			match villager.profession:
				"Agricultor":
					return "mão da colheita"
				"Construtor":
					return "mão de obra"
				"Explorador":
					return "olhar da trilha"
				"Curandeiro":
					return "mão de ervas"
				"Guardião":
					return "vigia da aldeia"
				"Líder espiritual":
					return "contador de memórias"
				_:
					return "morador"


func _choose_culture_saying(villager: SoproVillager, profile: Dictionary, sayings: Array) -> String:
	if sayings.is_empty():
		return str(profile.get("teaching", ""))

	var index: int = abs(villager.villager_id + int(profile.get("revision", 0))) % sayings.size()
	return str(sayings[index])


func _fallback_faction_labels() -> Dictionary:
	return {
		"devotees": "Círculo dos Devotos",
		"caretakers": "Zeladores da Ilha",
		"fearful": "Vozes do Presságio",
		"skeptics": "Círculo dos Céticos",
		"wanderers": "Gente da Rotina"
	}



func apply_health_delta_all(amount: float, chance: float = 1.0, reason: String = "") -> int:
	var affected := 0

	for villager in villagers:
		if not is_instance_valid(villager):
			continue

		if randf() > chance:
			continue

		villager.needs.health = clampf(villager.needs.health + amount, 0.0, 100.0)
		if reason.strip_edges() != "":
			villager.memories.remember(reason)
		villager.queue_redraw()
		affected += 1

	return affected


func apply_health_delta_near(center_coord: Vector2i, radius: int, amount: float, chance: float = 1.0, reason: String = "") -> int:
	var affected := 0

	for villager in get_villagers_near_coord(center_coord, radius):
		if randf() > chance:
			continue

		villager.needs.health = clampf(villager.needs.health + amount, 0.0, 100.0)
		if reason.strip_edges() != "":
			villager.memories.remember(reason)
		villager.queue_redraw()
		affected += 1

	return affected


func apply_faith_delta_all(amount: float, chance: float = 1.0, reason: String = "") -> int:
	var affected := 0

	for villager in villagers:
		if not is_instance_valid(villager):
			continue

		if randf() > chance:
			continue

		villager.faith.adjust(amount)
		if reason.strip_edges() != "":
			villager.memories.remember(reason)
		villager.queue_redraw()
		affected += 1

	return affected


func apply_faith_delta_near(center_coord: Vector2i, radius: int, amount: float, chance: float = 1.0, reason: String = "") -> int:
	var affected := 0

	for villager in get_villagers_near_coord(center_coord, radius):
		if randf() > chance:
			continue

		villager.faith.adjust(amount)
		if reason.strip_edges() != "":
			villager.memories.remember(reason)
		villager.queue_redraw()
		affected += 1

	return affected


func remember_all(text: String, chance: float = 1.0) -> int:
	if text.strip_edges() == "":
		return 0

	var affected := 0

	for villager in villagers:
		if not is_instance_valid(villager):
			continue

		if randf() > chance:
			continue

		villager.memories.remember(text)
		affected += 1

	return affected


func try_spawn_new_villager(reason: String = "migração") -> SoproVillager:
	if get_population() >= max_population_for_prototype:
		return null

	if building_manager.get_population_capacity() <= get_population():
		return null

	if resource_manager.get_stored("food") < 20:
		return null

	resource_manager.consume("food", 4)

	var storage_coord := building_manager.get_storage_coord()
	var spawn_coord := terrain.get_random_land_coord_near(storage_coord, 7)
	var home_coord := building_manager.get_home_coord(next_villager_id)

	var profile := _make_profile(spawn_coord, home_coord, true)
	var villager := _spawn_villager(profile)
	villager.memories.remember("Chegou à aldeia após ouvir histórias sobre o Sopro.")

	_emit_population_changed()
	villager_arrived.emit(villager, reason)
	return villager


func _try_population_growth() -> void:
	if game_state == null or resource_manager == null or building_manager == null:
		return

	if get_population() >= max_population_for_prototype:
		return

	if building_manager.get_population_capacity() <= get_population():
		return

	if resource_manager.get_stored("food") < 36:
		return

	if game_state.trust < 35.0:
		return

	if get_average_health() < 55.0:
		return

	if randf() > 0.55:
		return

	try_spawn_new_villager("a aldeia parece segura o bastante para receber alguém")


func _make_profile(spawn_coord: Vector2i, home_coord: Vector2i, newcomer: bool) -> Dictionary:
	var chosen_profession := professions[(next_villager_id - 1) % professions.size()]
	if newcomer and randf() < 0.22:
		chosen_profession = "Agricultor"

	return {
		"id": next_villager_id,
		"name": names[(next_villager_id - 1) % names.size()],
		"age": randi_range(14, 67),
		"profession": chosen_profession,
		"trait": traits[randi() % traits.size()],
		"coord": spawn_coord,
		"home_coord": home_coord
	}


func _spawn_villager(profile: Dictionary) -> SoproVillager:
	var villager := SoproVillager.new()
	villager.name = "Villager_%03d_%s" % [next_villager_id, profile["name"]]
	villager.setup(profile, terrain, terrain_view, resource_manager, building_manager)
	villager.state_changed.connect(_on_villager_state_changed)

	add_child(villager)
	villagers.append(villager)
	next_villager_id += 1
	return villager


func _emit_population_changed() -> void:
	var population := get_population()
	population_changed.emit(population)

	if game_state != null:
		game_state.set_population(population)


func _on_villager_state_changed(_villager: SoproVillager) -> void:
	pass


func _on_terrain_cells_changed(_changed_cells: Array) -> void:
	for villager in villagers:
		if is_instance_valid(villager):
			villager.refresh_visual_position_for_height()


func _grid_distance_squared(a: Vector2i, b: Vector2i) -> int:
	var dx := a.x - b.x
	var dy := a.y - b.y
	return dx * dx + dy * dy


func to_save_data() -> Dictionary:
	var saved_villagers: Array[Dictionary] = []
	for villager in villagers:
		if is_instance_valid(villager):
			saved_villagers.append(villager.to_save_data())

	return {
		"next_villager_id": next_villager_id,
		"growth_accumulator": growth_accumulator,
		"growth_interval": growth_interval,
		"max_population_for_prototype": max_population_for_prototype,
		"villagers": saved_villagers
	}


func load_save_data(data: Dictionary) -> void:
	_clear_villagers()

	next_villager_id = 1
	growth_accumulator = float(data.get("growth_accumulator", 0.0))
	growth_interval = float(data.get("growth_interval", growth_interval))
	max_population_for_prototype = int(data.get("max_population_for_prototype", max_population_for_prototype))

	var saved_villagers: Array = data.get("villagers", [])
	for villager_data in saved_villagers:
		if typeof(villager_data) != TYPE_DICTIONARY:
			continue

		_spawn_villager_from_save(villager_data)

	if villagers.is_empty():
		spawn_starting_villagers(22)
		return

	next_villager_id = maxi(next_villager_id, int(data.get("next_villager_id", next_villager_id)))
	_emit_population_changed()


func _clear_villagers() -> void:
	for villager in villagers:
		if is_instance_valid(villager):
			villager.queue_free()

	villagers.clear()


func _spawn_villager_from_save(data: Dictionary) -> SoproVillager:
	var coord_data: Dictionary = data.get("coord", {"x": 0, "y": 0})
	var home_data: Dictionary = data.get("home_coord", coord_data)
	var saved_id := int(data.get("id", next_villager_id))

	var profile := {
		"id": saved_id,
		"name": str(data.get("name", "Habitante")),
		"age": int(data.get("age", 18)),
		"profession": str(data.get("profession", "Agricultor")),
		"trait": str(data.get("trait", "Curioso")),
		"coord": Vector2i(int(coord_data.get("x", 0)), int(coord_data.get("y", 0))),
		"home_coord": Vector2i(int(home_data.get("x", 0)), int(home_data.get("y", 0)))
	}

	var villager := SoproVillager.new()
	villager.name = "Villager_%03d_%s" % [saved_id, profile["name"]]
	villager.setup(profile, terrain, terrain_view, resource_manager, building_manager)
	villager.load_save_data(data)
	villager.state_changed.connect(_on_villager_state_changed)

	add_child(villager)
	villagers.append(villager)
	next_villager_id = maxi(next_villager_id, saved_id + 1)
	return villager

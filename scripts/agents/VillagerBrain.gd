extends RefCounted
class_name VillagerBrain


func decide_next_task(villager: SoproVillager, resource_manager: SoproResourceManager, building_manager: SoproBuildingManager, terrain: TerrainSystem) -> Dictionary:
	if villager == null:
		return _idle_task("espera", Vector2i.ZERO)

	if villager.needs.health <= 0.0:
		return _idle_task("desmaiado", villager.coord)

	if villager.carry_amount > 0:
		return {
			"type": "deposit",
			"label": "levando %s ao depósito" % villager.get_carry_label().to_lower(),
			"coord": building_manager.get_storage_coord(),
			"work_time": 0.35
		}

	if villager.needs.hunger <= 45.0:
		if resource_manager.get_stored("food") > 0:
			return {
				"type": "eat",
				"label": "buscando alimento",
				"coord": building_manager.get_storage_coord(),
				"work_time": 0.55
			}
		else:
			return _gather_task(villager, resource_manager, terrain, "food")

	if villager.needs.energy <= 28.0:
		return {
			"type": "rest",
			"label": "voltando para descansar",
			"coord": villager.home_coord,
			"work_time": randf_range(2.0, 3.4)
		}

	if building_manager.has_construction_site():
		var build_bias := _get_build_bias(villager)
		if randf() < build_bias:
			var build_task := _build_task(villager, building_manager)
			if not build_task.is_empty():
				return build_task

	var well_task := _well_task(villager, building_manager, terrain, resource_manager)
	if not well_task.is_empty():
		return well_task

	var farm_task := _farm_task(villager, building_manager, resource_manager)
	if not farm_task.is_empty():
		return farm_task

	var ritual_task := _ritual_task(villager, building_manager)
	if not ritual_task.is_empty():
		return ritual_task

	var desired_resource := _choose_work_resource(villager, resource_manager)
	var work_task := _gather_task(villager, resource_manager, terrain, desired_resource)
	if not work_task.is_empty():
		return work_task

	return _wander_task(villager, terrain)


func _get_build_bias(villager: SoproVillager) -> float:
	var bias := 0.16

	if villager.profession == "Construtor":
		bias = 0.68
	elif villager.personality_trait == "Ambicioso":
		bias = 0.38
	elif villager.personality_trait == "Compassivo":
		bias = 0.28
	elif villager.personality_trait == "Impulsivo":
		bias = 0.30

	if villager.needs.energy < 48.0:
		bias *= 0.55

	return bias


func _choose_work_resource(villager: SoproVillager, resource_manager: SoproResourceManager) -> String:
	if resource_manager.get_stored("food") < 18:
		return "food"

	if resource_manager.get_stored("wood") < 14:
		return "wood"

	if resource_manager.get_stored("stone") < 8:
		return "stone"

	match villager.profession:
		"Agricultor":
			return "food"
		"Construtor":
			if resource_manager.get_stored("wood") <= resource_manager.get_stored("stone"):
				return "wood"
			return "stone"
		"Explorador":
			if randf() < 0.55:
				return "food"
			return "wood"
		"Curandeiro":
			return "food"
		"Guardião":
			return "stone"
		_:
			return resource_manager.get_lowest_stored_resource()


func _gather_task(villager: SoproVillager, resource_manager: SoproResourceManager, terrain: TerrainSystem, resource_type: String) -> Dictionary:
	var node := resource_manager.get_nearest_available_node(villager.coord, resource_type)

	if node == null:
		return _wander_task(villager, terrain)

	return {
		"type": "gather",
		"label": "coletando %s" % _resource_label(resource_type).to_lower(),
		"coord": node.coord,
		"resource_type": resource_type,
		"resource_node": node,
		"work_time": randf_range(1.2, 2.2)
	}


func _build_task(villager: SoproVillager, building_manager: SoproBuildingManager) -> Dictionary:
	var site := building_manager.get_nearest_construction_site(villager.coord)
	if site == null:
		return {}

	return {
		"type": "build",
		"label": "erguendo %s" % site.display_name.to_lower(),
		"coord": site.coord,
		"building": site,
		"work_time": randf_range(1.1, 2.1)
	}


func _farm_task(villager: SoproVillager, building_manager: SoproBuildingManager, resource_manager: SoproResourceManager) -> Dictionary:
	var farm := building_manager.get_nearest_workable_farm(villager.coord)
	if farm == null:
		return {}

	var should_farm := resource_manager.get_stored("food") < 34

	if villager.profession == "Agricultor":
		should_farm = true
	elif villager.personality_trait == "Compassivo" and resource_manager.get_stored("food") < 48:
		should_farm = true
	elif randf() < 0.18:
		should_farm = true

	if not should_farm:
		return {}

	return {
		"type": "farm",
		"label": "cuidando da plantação",
		"coord": farm.coord,
		"building": farm,
		"work_time": randf_range(1.4, 2.4)
	}


func _well_task(villager: SoproVillager, building_manager: SoproBuildingManager, terrain: TerrainSystem, resource_manager: SoproResourceManager) -> Dictionary:
	var nature := terrain.get_nature_stats()
	var land_count := int(nature.get("land_count", 0))
	var dry_count := int(nature.get("dry_count", 0))
	var food_low := resource_manager.get_stored("food") < 26
	var dry_problem := land_count > 0 and dry_count > int(float(land_count) * 0.10)

	if not dry_problem and not food_low:
		return {}

	var well := building_manager.get_nearest_usable_well(villager.coord)
	if well == null:
		return {}

	var should_use: bool = villager.profession == "Agricultor" or villager.personality_trait == "Compassivo" or randf() < 0.22
	if not should_use:
		return {}

	return {
		"type": "well",
		"label": "puxando água do poço",
		"coord": well.coord,
		"building": well,
		"work_time": randf_range(1.0, 1.8)
	}


func _ritual_task(villager: SoproVillager, building_manager: SoproBuildingManager) -> Dictionary:
	var shrine := building_manager.get_nearest_ready_shrine(villager.coord)
	if shrine == null:
		return {}

	var should_pray := false
	if villager.profession == "Líder espiritual":
		should_pray = randf() < 0.62
	elif villager.profession == "Curandeiro":
		should_pray = randf() < 0.38
	elif villager.personality_trait == "Devoto":
		should_pray = randf() < 0.52
	elif villager.personality_trait == "Tradicionalista":
		should_pray = randf() < 0.30
	elif villager.faith.faith_level >= 0.78:
		should_pray = randf() < 0.22
	else:
		should_pray = randf() < 0.07

	if not should_pray:
		return {}

	return {
		"type": "ritual",
		"label": "preparando um ritual",
		"coord": shrine.coord,
		"building": shrine,
		"work_time": randf_range(2.0, 3.8)
	}


func _wander_task(villager: SoproVillager, terrain: TerrainSystem) -> Dictionary:
	var radius := 5
	if villager.personality_trait == "Curioso":
		radius = 9
	elif villager.personality_trait == "Tradicionalista":
		radius = 3

	return {
		"type": "wander",
		"label": "observando a aldeia",
		"coord": terrain.get_random_land_coord_near(villager.coord, radius),
		"work_time": randf_range(0.5, 1.2)
	}


func _idle_task(label: String, coord: Vector2i) -> Dictionary:
	return {
		"type": "idle",
		"label": label,
		"coord": coord,
		"work_time": 1.0
	}


func _resource_label(resource_type: String) -> String:
	match resource_type:
		"wood":
			return "Madeira"
		"food":
			return "Alimento"
		"stone":
			return "Pedra"
		_:
			return "Recurso"

extends RefCounted
class_name MiracleSystem

signal active_power_changed(power_id: String, label: String)
signal message_changed(text: String)
signal power_applied(power_id: String, memory_type: String, coord: Vector2i)

var game_state: GameState
var terrain: TerrainSystem
var terrain_view: TerrainView
var water_system: SoproWaterSystem
var weather_system: SoproWeatherSystem
var vegetation_system: SoproVegetationSystem
var villager_manager: SoproVillagerManager
var building_manager: SoproBuildingManager
var world_memory: SoproWorldMemorySystem

var active_power_id: String = "camera"

var mold_power: TerrainMoldPower = TerrainMoldPower.new()
var rain_power: RainPower = RainPower.new()
var growth_power: GrowthPower = GrowthPower.new()
var heal_power: HealPower = HealPower.new()

var last_cell_applied: Vector2i = Vector2i(-9999, -9999)
var last_apply_msec: int = 0


func setup(
	new_game_state: GameState,
	new_terrain: TerrainSystem,
	new_terrain_view: TerrainView,
	new_water_system: SoproWaterSystem = null,
	new_weather_system: SoproWeatherSystem = null,
	new_vegetation_system: SoproVegetationSystem = null,
	new_villager_manager: SoproVillagerManager = null,
	new_world_memory: SoproWorldMemorySystem = null,
	new_building_manager: SoproBuildingManager = null
) -> void:
	game_state = new_game_state
	terrain = new_terrain
	terrain_view = new_terrain_view
	water_system = new_water_system
	weather_system = new_weather_system
	vegetation_system = new_vegetation_system
	villager_manager = new_villager_manager
	world_memory = new_world_memory
	building_manager = new_building_manager
	_load_power_config()


func _load_power_config() -> void:
	var config := DataLoader.load_json_file("res://data/powers/powers.json", {})

	if config.is_empty():
		return

	mold_power.configure(config)
	if config.has("rain"):
		rain_power.configure(config.get("rain", {}))
	if config.has("growth"):
		growth_power.configure(config.get("growth", {}))
	if config.has("heal"):
		heal_power.configure(config.get("heal", {}))


func set_power(power_id: String) -> void:
	active_power_id = power_id
	end_stroke()

	active_power_changed.emit(active_power_id, get_active_power_label())

	match active_power_id:
		"camera":
			message_changed.emit("Modo câmera: toque para inspecionar; arraste para mover o mundo.")
		"raise":
			message_changed.emit("Elevar terreno. Custa 2 de Essência por célula.")
		"lower":
			message_changed.emit("Abaixar terreno. Cuidado: terras baixas alagam com facilidade.")
		"smooth":
			message_changed.emit("Suavizar terreno. Bom para guiar água e abrir caminhos naturais.")
		"rain":
			message_changed.emit("Chuva: irriga a terra, mas excesso de água causa alagamento.")
		"growth":
			message_changed.emit("Crescimento vegetal: restaura vida, fertilidade e recursos naturais.")
		"heal":
			message_changed.emit("Cura: salva habitantes próximos, mas aumenta a dependência do povo.")
		"build_house":
			message_changed.emit("Sinalizar casa: escolha uma terra livre para aumentar abrigo.")
		"build_farm":
			message_changed.emit("Sinalizar plantação: escolha planície fértil e seca.")
		"build_well":
			message_changed.emit("Sinalizar poço: bom perto de casas e plantações.")
		"build_shrine":
			message_changed.emit("Sinalizar santuário: a cultura começa a se reunir em torno dele.")


func get_active_power_label() -> String:
	match active_power_id:
		"camera":
			return "Câmera"
		"raise":
			return "Elevar terreno"
		"lower":
			return "Abaixar terreno"
		"smooth":
			return "Suavizar terreno"
		"rain":
			return "Chuva"
		"growth":
			return "Crescimento vegetal"
		"heal":
			return "Cura"
		"build_house":
			return "Sinal: Casa"
		"build_farm":
			return "Sinal: Plantação"
		"build_well":
			return "Sinal: Poço"
		"build_shrine":
			return "Sinal: Santuário"
		_:
			return "Desconhecido"


func is_camera_mode() -> bool:
	return active_power_id == "camera"


func is_build_mode() -> bool:
	return active_power_id.begins_with("build_")


func is_single_use_power() -> bool:
	return is_build_mode()


func end_stroke() -> void:
	last_cell_applied = Vector2i(-9999, -9999)
	last_apply_msec = 0


func apply_at_cell(coord: Vector2i) -> bool:
	if is_camera_mode():
		return false

	var now := Time.get_ticks_msec()
	var repeat_delay_msec := _get_repeat_delay_msec()
	var same_cell_too_soon := coord == last_cell_applied and now - last_apply_msec < repeat_delay_msec
	if same_cell_too_soon:
		return false

	var success := false
	var message := ""
	var memory_type := ""

	match active_power_id:
		"raise", "lower", "smooth":
			success = mold_power.apply(terrain, game_state, coord, active_power_id)
			if success:
				message = _get_mold_feedback(coord)
				memory_type = "terrain"
			else:
				message = _get_failure_message(mold_power.get_cost(active_power_id))
		"rain":
			var rain_result := rain_power.apply(game_state, terrain, water_system, weather_system, coord)
			success = bool(rain_result.get("success", false))
			message = str(rain_result.get("message", "A chuva não veio."))
			memory_type = str(rain_result.get("memory_type", "rain"))
		"growth":
			var growth_result := growth_power.apply(game_state, terrain, vegetation_system, coord)
			success = bool(growth_result.get("success", false))
			message = str(growth_result.get("message", "Nada cresceu."))
			memory_type = str(growth_result.get("memory_type", "growth"))
		"heal":
			var heal_result := heal_power.apply(game_state, terrain, villager_manager, coord)
			success = bool(heal_result.get("success", false))
			message = str(heal_result.get("message", "A cura não encontrou destino."))
			memory_type = str(heal_result.get("memory_type", "heal"))
		"build_house", "build_farm", "build_well", "build_shrine":
			var build_result := _apply_build_signal(coord)
			success = bool(build_result.get("success", false))
			message = str(build_result.get("message", "A aldeia não entendeu o sinal."))
			memory_type = str(build_result.get("memory_type", "build"))
		_:
			message = "Este poder ainda não foi despertado."

	if success:
		last_cell_applied = coord
		last_apply_msec = now
		_record_memory(memory_type, coord, message)
		power_applied.emit(active_power_id, memory_type, coord)

	message_changed.emit(message)
	return success


func _apply_build_signal(coord: Vector2i) -> Dictionary:
	if building_manager == null:
		return {
			"success": false,
			"message": "Ainda não existe um sistema de obras para interpretar esse sinal.",
			"memory_type": "build"
		}

	var building_type := active_power_id.replace("build_", "")
	var result := building_manager.try_place_blueprint(building_type, coord)
	result["memory_type"] = "build_%s" % building_type
	return result


func _get_repeat_delay_msec() -> int:
	match active_power_id:
		"rain", "growth", "heal":
			return 650
		"build_house", "build_farm", "build_well", "build_shrine":
			return 900
		_:
			return 180


func _get_mold_feedback(coord: Vector2i) -> String:
	match active_power_id:
		"raise":
			return "A terra se ergue em %s." % str(coord)
		"lower":
			return "A terra cede em %s." % str(coord)
		"smooth":
			return "As formas do mundo ficam mais suaves."
		_:
			return "O mundo muda."


func _get_failure_message(cost: float) -> String:
	if game_state != null and game_state.essence < cost:
		return "Essência insuficiente. Observe o mundo antes de agir novamente."

	return "Nada mudou. Talvez este lugar resista ao Sopro."


func _record_memory(memory_type: String, coord: Vector2i, message: String) -> void:
	if world_memory == null:
		return

	match memory_type:
		"rain":
			world_memory.record_divine_action("rain", coord, "A chuva foi chamada pela presença antiga.")
		"growth":
			world_memory.record_divine_action("growth", coord, "A vegetação respondeu ao Sopro.")
		"heal":
			world_memory.record_divine_action("heal", coord, "Feridos se levantaram após uma cura inexplicável.")
		"terrain":
			world_memory.record_divine_action("terrain", coord, message)
		"build_house":
			world_memory.record_village_event("build", coord, "A aldeia marcou o chão para uma nova casa.")
		"build_farm":
			world_memory.record_village_event("farm", coord, "A aldeia separou terra fértil para uma plantação.")
		"build_well":
			world_memory.record_village_event("well", coord, "Um poço foi prometido à aldeia.")
		"build_shrine":
			world_memory.record_village_event("shrine", coord, "Pedras foram escolhidas para um santuário.")
		_:
			world_memory.record_divine_action(memory_type, coord, message)


func to_save_data() -> Dictionary:
	return {
		"active_power_id": active_power_id
	}


func load_save_data(data: Dictionary) -> void:
	set_power(str(data.get("active_power_id", "camera")))
	end_stroke()

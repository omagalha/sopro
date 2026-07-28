extends Node
class_name SoproTutorialSystem

signal tutorial_message(title: String, body: String, step_index: int, total_steps: int, completed: bool)
signal tutorial_completed

var game_state: GameState
var miracle_system: MiracleSystem
var resource_manager: SoproResourceManager
var building_manager: SoproBuildingManager
var villager_manager: SoproVillagerManager
var world_memory: SoproWorldMemorySystem
var event_system: SoproEventSystem
var save_manager: SoproSaveManager

var steps: Array[Dictionary] = []
var current_step: int = 0
var completed: bool = false
var elapsed: float = 0.0
var step_elapsed: float = 0.0
var loaded: bool = false

var flags: Dictionary = {
	"terrain_used": false,
	"rain_used": false,
	"growth_used": false,
	"heal_used": false,
	"building_placed": false,
	"event_seen": false,
	"save_done": false,
	"journal_opened": false,
	"culture_opened": false
}


func setup(
	new_game_state: GameState,
	new_miracle_system: MiracleSystem,
	new_resource_manager: SoproResourceManager,
	new_building_manager: SoproBuildingManager,
	new_villager_manager: SoproVillagerManager,
	new_world_memory: SoproWorldMemorySystem,
	new_event_system: SoproEventSystem,
	new_save_manager: SoproSaveManager
) -> void:
	game_state = new_game_state
	miracle_system = new_miracle_system
	resource_manager = new_resource_manager
	building_manager = new_building_manager
	villager_manager = new_villager_manager
	world_memory = new_world_memory
	event_system = new_event_system
	save_manager = new_save_manager

	_load_steps()

	if miracle_system != null and not miracle_system.power_applied.is_connected(_on_power_applied):
		miracle_system.power_applied.connect(_on_power_applied)

	if building_manager != null and not building_manager.building_placed.is_connected(_on_building_placed):
		building_manager.building_placed.connect(_on_building_placed)

	if event_system != null and not event_system.event_started.is_connected(_on_event_started):
		event_system.event_started.connect(_on_event_started)

	if save_manager != null and not save_manager.save_completed.is_connected(_on_save_completed):
		save_manager.save_completed.connect(_on_save_completed)

	if not loaded:
		current_step = 0
		completed = false

	_emit_current_step()


func _process(delta: float) -> void:
	if completed or steps.is_empty():
		return

	elapsed += delta
	step_elapsed += delta

	var step := _get_current_step()
	var trigger := str(step.get("trigger", "manual"))

	match trigger:
		"time":
			if step_elapsed >= float(step.get("seconds", 3.0)):
				advance()
		"population":
			if villager_manager != null and villager_manager.get_population() >= int(step.get("min_population", 1)):
				advance()
		"terrain_used":
			if bool(flags.get("terrain_used", false)):
				advance()
		"rain_used":
			if bool(flags.get("rain_used", false)):
				advance()
		"growth_used":
			if bool(flags.get("growth_used", false)):
				advance()
		"heal_used":
			if bool(flags.get("heal_used", false)):
				advance()
		"building_placed":
			if bool(flags.get("building_placed", false)):
				advance()
		"event_seen":
			if bool(flags.get("event_seen", false)):
				advance()
		"save_done":
			if bool(flags.get("save_done", false)):
				advance()
		"journal_opened":
			if bool(flags.get("journal_opened", false)):
				advance()
		"culture_opened":
			if bool(flags.get("culture_opened", false)):
				advance()
		_:
			pass


func advance() -> void:
	if completed:
		return

	current_step += 1
	step_elapsed = 0.0

	if current_step >= steps.size():
		completed = true
		tutorial_completed.emit()
		tutorial_message.emit(
			"Tutorial concluído",
			"A aldeia já consegue respirar sozinha. Continue observando, salvando, lendo o diário e conferindo a cultura para entender como o mundo recorda suas escolhas.",
			steps.size(),
			steps.size(),
			true
		)
		return

	_emit_current_step()


func repeat_current_step() -> void:
	_emit_current_step()


func mark_journal_opened() -> void:
	flags["journal_opened"] = true


func mark_culture_opened() -> void:
	flags["culture_opened"] = true


func to_save_data() -> Dictionary:
	return {
		"current_step": current_step,
		"completed": completed,
		"elapsed": elapsed,
		"step_elapsed": step_elapsed,
		"flags": flags.duplicate(true)
	}


func load_save_data(data: Dictionary) -> void:
	current_step = clampi(int(data.get("current_step", 0)), 0, maxi(steps.size() - 1, 0))
	completed = bool(data.get("completed", false))
	elapsed = float(data.get("elapsed", 0.0))
	step_elapsed = float(data.get("step_elapsed", 0.0))

	var loaded_flags: Dictionary = data.get("flags", {})
	for key in loaded_flags.keys():
		flags[str(key)] = loaded_flags[key]

	loaded = true
	_emit_current_step()


func get_current_text() -> String:
	var step := _get_current_step()
	return "%s\n%s" % [str(step.get("title", "Tutorial")), str(step.get("body", ""))]


func _load_steps() -> void:
	var data := DataLoader.load_json_file("res://data/tutorial/tutorial_steps.json", _fallback_steps())
	steps = _to_step_list(data.get("steps", []))

	if steps.is_empty():
		steps = _to_step_list(_fallback_steps().get("steps", []))


func _to_step_list(source: Variant) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if typeof(source) != TYPE_ARRAY:
		return result

	for item in source:
		if typeof(item) == TYPE_DICTIONARY:
			result.append(item)

	return result


func _fallback_steps() -> Dictionary:
	return {
		"steps": [
			{
				"title": "O mundo acorda",
				"body": "Arraste para observar a ilha. Dê zoom com a roda do mouse ou pinça. Você não controla pessoas diretamente; você altera condições.",
				"trigger": "time",
				"seconds": 4.0
			},
			{
				"title": "Primeiro toque na terra",
				"body": "Use Elevar, Baixar ou Suavizar e toque no terreno. Cada mudança consome Essência e entra na memória do mundo.",
				"trigger": "terrain_used"
			},
			{
				"title": "O povo respira",
				"body": "Observe os habitantes. Eles escolhem tarefas sozinhos: coletar, comer, descansar, construir, plantar ou rezar.",
				"trigger": "population",
				"min_population": 10
			},
			{
				"title": "Chame chuva com cuidado",
				"body": "Use Chuva em uma área seca. Chuva ajuda, mas excesso de água pode virar alagamento.",
				"trigger": "rain_used"
			},
			{
				"title": "Faça a vida voltar",
				"body": "Use Verde para recuperar vegetação. Isso pode gerar madeira e alimento, mas ainda depende de solo e água.",
				"trigger": "growth_used"
			},
			{
				"title": "Marque uma obra",
				"body": "Sinalize uma Casa, Plantação, Poço ou Santuário. A aldeia decide quem trabalhará na construção.",
				"trigger": "building_placed"
			},
			{
				"title": "Eventos viram história",
				"body": "Quando um marcador aparecer, toque nele para ler. No PC, pressione E para forçar um evento de teste.",
				"trigger": "event_seen"
			},
			{
				"title": "A cultura nasce",
				"body": "Abra Cultura no HUD ou pressione C. Veja o título divino, doutrina, símbolo, ritual, tabu e grupos de crença que nasceram das suas ações.",
				"trigger": "culture_opened"
			},
			{
				"title": "Salve a memória",
				"body": "Use Salvar no HUD ou a tecla S. O mundo, os habitantes, as obras e os eventos ativos serão gravados.",
				"trigger": "save_done"
			},
			{
				"title": "Leia o diário",
				"body": "Abra o Diário para ver o que a aldeia recorda. Esse painel será a base da narrativa emergente.",
				"trigger": "journal_opened"
			}
		]
	}


func _get_current_step() -> Dictionary:
	if steps.is_empty():
		return {}

	return steps[clampi(current_step, 0, steps.size() - 1)]


func _emit_current_step() -> void:
	if steps.is_empty():
		return

	if completed:
		tutorial_message.emit(
			"Tutorial concluído",
			"A aldeia já conhece os primeiros sinais do Sopro.",
			steps.size(),
			steps.size(),
			true
		)
		return

	var step := _get_current_step()
	tutorial_message.emit(
		str(step.get("title", "Tutorial")),
		str(step.get("body", "")),
		current_step + 1,
		steps.size(),
		false
	)


func _on_power_applied(power_id: String, memory_type: String, _coord: Vector2i) -> void:
	if memory_type == "terrain" or power_id == "raise" or power_id == "lower" or power_id == "smooth":
		flags["terrain_used"] = true
	elif memory_type == "rain" or power_id == "rain":
		flags["rain_used"] = true
	elif memory_type == "growth" or power_id == "growth":
		flags["growth_used"] = true
	elif memory_type == "heal" or power_id == "heal":
		flags["heal_used"] = true


func _on_building_placed(_building: SoproBuilding) -> void:
	flags["building_placed"] = true


func _on_event_started(_event_id: String, _title: String, _description: String, _severity: int, _coord: Vector2i) -> void:
	flags["event_seen"] = true


func _on_save_completed(_path: String, _summary: String) -> void:
	flags["save_done"] = true

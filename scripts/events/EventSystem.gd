extends Node2D
class_name SoproEventSystem

signal event_started(event_id: String, title: String, description: String, severity: int, coord: Vector2i)
signal event_resolved(event_id: String, title: String, outcome_text: String)
signal event_queue_changed(summary: Dictionary)
signal event_message(text: String)
signal chain_advanced(chain_id: String, chain_label: String, event_id: String)

var game_state: GameState
var terrain: TerrainSystem
var terrain_view: TerrainView
var water_system: SoproWaterSystem
var weather_system: SoproWeatherSystem
var vegetation_system: SoproVegetationSystem
var resource_manager: SoproResourceManager
var building_manager: SoproBuildingManager
var villager_manager: SoproVillagerManager
var world_memory: SoproWorldMemorySystem

var settings: Dictionary = {}
var event_defs: Dictionary = {}

var active_events: Array[Dictionary] = []
var pending_events: Array[Dictionary] = []
var cooldowns: Dictionary = {}
var timeline: Array[Dictionary] = []
var event_markers: Dictionary = {}

var evaluation_timer: float = 8.0
var initial_delay: float = 10.0
var max_active_events: int = 2
var event_tick_interval: float = 2.5
var max_pending_attempts: int = 3
var pending_retry_min: float = 4.0
var pending_retry_max: float = 8.0
var last_queue_signature: String = ""
var started: bool = false


func setup(
	new_game_state: GameState,
	new_terrain: TerrainSystem,
	new_terrain_view: TerrainView,
	new_water_system: SoproWaterSystem,
	new_weather_system: SoproWeatherSystem,
	new_vegetation_system: SoproVegetationSystem,
	new_resource_manager: SoproResourceManager,
	new_building_manager: SoproBuildingManager,
	new_villager_manager: SoproVillagerManager,
	new_world_memory: SoproWorldMemorySystem
) -> void:
	game_state = new_game_state
	terrain = new_terrain
	terrain_view = new_terrain_view
	water_system = new_water_system
	weather_system = new_weather_system
	vegetation_system = new_vegetation_system
	resource_manager = new_resource_manager
	building_manager = new_building_manager
	villager_manager = new_villager_manager
	world_memory = new_world_memory

	_load_event_config()

	initial_delay = float(settings.get("initial_delay", 10.0))
	evaluation_timer = initial_delay
	max_active_events = int(settings.get("max_active_events", 2))
	event_tick_interval = float(settings.get("event_tick_interval", 2.5))
	max_pending_attempts = int(settings.get("max_pending_attempts", 3))
	pending_retry_min = float(settings.get("pending_retry_min", 4.0))
	pending_retry_max = float(settings.get("pending_retry_max", 8.0))
	started = true

	_emit_queue_changed()


func _process(delta: float) -> void:
	if not started:
		return

	_update_cooldowns(delta)
	_update_pending_events(delta)
	_update_active_events(delta)

	evaluation_timer -= delta
	if evaluation_timer <= 0.0:
		evaluation_timer = randf_range(
			float(settings.get("evaluation_interval_min", 7.0)),
			float(settings.get("evaluation_interval_max", 13.0))
		)
		_try_start_random_event()


func debug_force_random_event() -> void:
	if not _try_start_random_event(true):
		event_message.emit("Nenhum evento elegível agora. O mundo ainda está respirando.")


func on_divine_action(power_id: String, memory_type: String, coord: Vector2i) -> void:
	if active_events.is_empty():
		return

	for active in active_events.duplicate():
		var event_id := str(active.get("id", ""))
		var definition := _get_event_def(event_id)
		if definition.is_empty():
			continue

		var responses: Array = definition.get("responses", [])
		var resolved_this_event := false

		for response in responses:
			if typeof(response) != TYPE_DICTIONARY:
				continue

			if not _response_matches(response, power_id, memory_type, coord, active):
				continue

			var response_text := str(response.get("resolve_text", "O Sopro alterou o rumo do acontecimento."))
			_apply_effects(response.get("effects", []), active.get("coord", coord))
			_schedule_chains(response.get("chains", []), event_id)
			_resolve_active_event(event_id, "responded", response_text)
			resolved_this_event = true
			break

		if resolved_this_event:
			continue


func get_event_marker_at_world(world_position: Vector2, radius: float = 28.0) -> SoproEventMarker:
	var best: SoproEventMarker = null
	var best_distance := radius * radius

	for marker in event_markers.values():
		if marker == null or not is_instance_valid(marker):
			continue

		var distance: float = marker.global_position.distance_squared_to(world_position)
		if distance <= best_distance:
			best = marker
			best_distance = distance

	return best


func get_event_summary_text() -> String:
	var summary := get_summary()

	return "Eventos ativos: %d\nPendentes: %d\nÚltimo acontecimento: %s\nHistórico: %d registros" % [
		int(summary.get("active", 0)),
		int(summary.get("pending", 0)),
		str(summary.get("primary", "nenhum")),
		timeline.size()
	]


func get_summary() -> Dictionary:
	var primary := "Nenhum evento ativo."
	var primary_id := ""
	var severity := 0
	var time_left := 0

	if not active_events.is_empty():
		var active := active_events[0]
		primary_id = str(active.get("id", ""))
		var definition := _get_event_def(primary_id)
		primary = str(definition.get("title", primary_id))
		severity = int(definition.get("severity", 1))
		time_left = roundi(float(active.get("time_left", 0.0)))

	return {
		"active": active_events.size(),
		"pending": pending_events.size(),
		"primary": primary,
		"primary_id": primary_id,
		"severity": severity,
		"time_left": time_left,
		"timeline": timeline.size()
	}


func _load_event_config() -> void:
	var data := DataLoader.load_json_file("res://data/events/event_chains.json", _fallback_event_config())
	settings = data.get("settings", {})
	event_defs = data.get("events", {})


func _fallback_event_config() -> Dictionary:
	return {
		"settings": {
			"initial_delay": 8.0,
			"evaluation_interval_min": 7.0,
			"evaluation_interval_max": 12.0,
			"event_tick_interval": 2.5,
			"max_active_events": 2,
			"max_pending_attempts": 3,
			"pending_retry_min": 4.0,
			"pending_retry_max": 8.0
		},
		"events": {}
	}


func _update_cooldowns(delta: float) -> void:
	var expired: Array[String] = []

	for event_id in cooldowns.keys():
		var left := float(cooldowns[event_id]) - delta
		if left <= 0.0:
			expired.append(str(event_id))
		else:
			cooldowns[event_id] = left

	for event_id in expired:
		cooldowns.erase(event_id)


func _update_pending_events(delta: float) -> void:
	if pending_events.is_empty():
		return

	var remaining: Array[Dictionary] = []
	var changed := false

	for item in pending_events:
		var delay := float(item.get("delay", 0.0)) - delta
		var event_id := str(item.get("id", ""))

		if delay <= 0.0:
			var source := str(item.get("source", "chain"))
			var started_now := _try_start_event(event_id, source, true)
			if not started_now:
				var attempts := int(item.get("attempts", 0)) + 1
				var limit := int(item.get("max_attempts", max_pending_attempts))

				if limit <= 0 or attempts < limit:
					item["attempts"] = attempts
					item["delay"] = randf_range(pending_retry_min, pending_retry_max)
					remaining.append(item)
				else:
					_register_dropped_pending_event(event_id, source, attempts)
			changed = true
		else:
			item["delay"] = delay
			remaining.append(item)

	pending_events = remaining

	if changed:
		_emit_queue_changed()


func _update_active_events(delta: float) -> void:
	if active_events.is_empty():
		return

	for i in range(active_events.size() - 1, -1, -1):
		var active := active_events[i]
		var event_id := str(active.get("id", ""))
		var definition := _get_event_def(event_id)

		active["time_left"] = float(active.get("time_left", 0.0)) - delta
		active["tick_timer"] = float(active.get("tick_timer", 0.0)) + delta

		if float(active.get("tick_timer", 0.0)) >= event_tick_interval:
			active["tick_timer"] = 0.0
			_apply_effects(definition.get("ongoing_effects", []), active.get("coord", Vector2i.ZERO))

		active_events[i] = active

		if float(active.get("time_left", 0.0)) <= 0.0:
			var timeout_text := str(definition.get("timeout_text", definition.get("resolve_text", "O acontecimento passou, mas deixou marcas.")))
			_apply_effects(definition.get("timeout_effects", []), active.get("coord", Vector2i.ZERO))
			_schedule_chains(definition.get("timeout_chains", []), event_id)
			_resolve_active_event(event_id, "timeout", timeout_text)

	_emit_queue_changed()


func _try_start_random_event(ignore_limits: bool = false) -> bool:
	if not ignore_limits and active_events.size() >= max_active_events:
		return false

	var candidates: Array[Dictionary] = []

	for event_id in event_defs.keys():
		var definition := _get_event_def(str(event_id))
		if not bool(definition.get("random_entry", false)):
			continue

		if not _can_start_event(str(event_id), definition):
			continue

		var weight := float(definition.get("weight", 1.0))
		weight *= _get_dynamic_weight_multiplier(definition)
		if weight <= 0.0:
			continue

		candidates.append({
			"id": str(event_id),
			"weight": weight
		})

	if candidates.is_empty():
		return false

	var chosen := _weighted_pick(candidates)
	return _try_start_event(chosen, "dynamic", ignore_limits)


func _try_start_event(event_id: String, source: String = "dynamic", ignore_limits: bool = false) -> bool:
	if event_id == "" or not event_defs.has(event_id):
		return false

	if not ignore_limits and active_events.size() >= max_active_events:
		_schedule_event(event_id, randf_range(5.0, 9.0), source)
		return false

	var definition := _get_event_def(event_id)

	if not _can_start_event(event_id, definition, source != "dynamic"):
		return false

	var coord := _choose_event_coord(definition)
	if coord == Vector2i(-1, -1):
		return false

	var duration := float(definition.get("duration", 14.0))
	var title := str(definition.get("title", event_id))
	var description := str(definition.get("description", "Algo mudou no mundo."))
	var severity := int(definition.get("severity", 1))
	var chain_id := str(definition.get("chain", "world"))

	active_events.append({
		"id": event_id,
		"coord": coord,
		"time_left": duration,
		"tick_timer": 0.0,
		"source": source
	})

	_apply_effects(definition.get("effects", []), coord)
	_spawn_marker_for_event(event_id, definition, coord, duration)

	var cooldown := float(definition.get("cooldown", 36.0))
	if cooldown > 0.0:
		cooldowns[event_id] = cooldown

	if world_memory != null:
		world_memory.record_village_event(
			"event_%s" % chain_id,
			coord,
			str(definition.get("memory_text", "%s começou a marcar a aldeia." % title))
		)

	timeline.append(SoproGameEventData.make_timeline_entry(
		event_id,
		title,
		chain_id,
		"started",
		game_state.day if game_state != null else 1,
		coord
	))

	if timeline.size() > 80:
		timeline.pop_front()

	event_started.emit(event_id, title, description, severity, coord)
	event_message.emit("%s: %s" % [title, description])
	chain_advanced.emit(chain_id, SoproGameEventData.format_chain_label(chain_id), event_id)
	_emit_queue_changed()
	return true


func _can_start_event(event_id: String, definition: Dictionary, from_chain: bool = false) -> bool:
	if _is_event_active_or_pending(event_id):
		return false

	if cooldowns.has(event_id):
		return false

	if not _conditions_met(definition.get("triggers", {})):
		return false

	var family := str(definition.get("family", definition.get("chain", "")))
	if family != "" and bool(definition.get("exclusive_family", true)):
		for active in active_events:
			var active_def := _get_event_def(str(active.get("id", "")))
			var active_family := str(active_def.get("family", active_def.get("chain", "")))
			if active_family == family:
				return false

	if not from_chain and bool(definition.get("chain_only", false)):
		return false

	return true


func _conditions_met(conditions: Dictionary) -> bool:
	if conditions.is_empty():
		return true

	var stats := terrain.get_nature_stats() if terrain != null else {}
	var land_count := maxf(float(stats.get("land_count", 1)), 1.0)
	var dry_ratio := float(stats.get("dry_count", 0)) / land_count
	var flooded_ratio := float(stats.get("flooded_count", 0)) / land_count

	if conditions.has("min_day") and game_state != null and game_state.day < int(conditions["min_day"]):
		return false
	if conditions.has("max_day") and game_state != null and game_state.day > int(conditions["max_day"]):
		return false
	if conditions.has("min_nature_balance") and game_state != null and game_state.natural_balance < float(conditions["min_nature_balance"]):
		return false
	if conditions.has("max_nature_balance") and game_state != null and game_state.natural_balance > float(conditions["max_nature_balance"]):
		return false
	if conditions.has("min_trust") and game_state != null and game_state.trust < float(conditions["min_trust"]):
		return false
	if conditions.has("max_trust") and game_state != null and game_state.trust > float(conditions["max_trust"]):
		return false
	if conditions.has("min_fear") and game_state != null and game_state.fear < float(conditions["min_fear"]):
		return false
	if conditions.has("max_fear") and game_state != null and game_state.fear > float(conditions["max_fear"]):
		return false
	if conditions.has("min_doubt") and game_state != null and game_state.doubt < float(conditions["min_doubt"]):
		return false
	if conditions.has("max_doubt") and game_state != null and game_state.doubt > float(conditions["max_doubt"]):
		return false
	if conditions.has("min_dry_ratio") and dry_ratio < float(conditions["min_dry_ratio"]):
		return false
	if conditions.has("max_dry_ratio") and dry_ratio > float(conditions["max_dry_ratio"]):
		return false
	if conditions.has("min_flooded_ratio") and flooded_ratio < float(conditions["min_flooded_ratio"]):
		return false
	if conditions.has("max_flooded_ratio") and flooded_ratio > float(conditions["max_flooded_ratio"]):
		return false
	if conditions.has("min_population") and villager_manager != null and villager_manager.get_living_population() < int(conditions["min_population"]):
		return false
	if conditions.has("max_population") and villager_manager != null and villager_manager.get_living_population() > int(conditions["max_population"]):
		return false

	for resource_type in ["wood", "food", "stone"]:
		if conditions.has("min_%s" % resource_type) and resource_manager != null and resource_manager.get_stored(resource_type) < int(conditions["min_%s" % resource_type]):
			return false
		if conditions.has("max_%s" % resource_type) and resource_manager != null and resource_manager.get_stored(resource_type) > int(conditions["max_%s" % resource_type]):
			return false

	if conditions.has("required_building") and building_manager != null:
		if building_manager.get_building_count(str(conditions["required_building"]), true) <= 0:
			return false

	if conditions.has("min_buildings") and building_manager != null:
		var required: Dictionary = conditions.get("min_buildings", {})
		for building_type in required.keys():
			if building_manager.get_building_count(str(building_type), true) < int(required[building_type]):
				return false

	if conditions.has("min_action_count") and world_memory != null:
		var actions: Dictionary = conditions.get("min_action_count", {})
		for action_type in actions.keys():
			if world_memory.get_action_count(str(action_type)) < int(actions[action_type]):
				return false

	if conditions.has("weather") and weather_system != null:
		if weather_system.weather_id != str(conditions["weather"]):
			return false

	if conditions.has("not_weather") and weather_system != null:
		if weather_system.weather_id == str(conditions["not_weather"]):
			return false

	return true


func _response_matches(response: Dictionary, power_id: String, memory_type: String, coord: Vector2i, active: Dictionary) -> bool:
	var actions: Array = response.get("actions", [])
	if not actions.is_empty() and not actions.has(power_id) and not actions.has(memory_type):
		return false

	var active_coord: Vector2i = active.get("coord", Vector2i.ZERO)
	var radius := int(response.get("radius", 999))
	if _grid_distance_squared(coord, active_coord) > radius * radius:
		return false

	if not _conditions_met(response.get("conditions", {})):
		return false

	return true


func _apply_effects(effects: Array, coord: Vector2i) -> void:
	for effect in effects:
		if typeof(effect) != TYPE_DICTIONARY:
			continue

		var effect_type := str(effect.get("type", ""))

		match effect_type:
			"trust":
				if game_state != null:
					game_state.adjust_trust(
						float(effect.get("trust", 0.0)),
						float(effect.get("fear", 0.0)),
						float(effect.get("doubt", 0.0))
					)
			"essence":
				if game_state != null:
					var amount := float(effect.get("amount", 0.0))
					game_state.set_essence(game_state.essence + amount)
			"weather":
				_apply_weather_effect(effect, coord)
			"water_area":
				if terrain != null:
					terrain.change_water_area(coord, int(effect.get("radius", 4)), float(effect.get("amount", 0.0)))
			"water_global":
				if water_system != null:
					var amount := float(effect.get("amount", 0.0))
					if amount >= 0.0:
						water_system.add_global_rain(amount)
					else:
						water_system.evaporate_all(absf(amount))
			"vegetation_area":
				if terrain != null:
					terrain.change_vegetation_area(
						coord,
						int(effect.get("radius", 4)),
						float(effect.get("amount", 0.0)),
						float(effect.get("fertility", 0.0))
					)
			"resource_delta":
				_apply_resource_delta(effect)
			"spawn_resource":
				_spawn_resources_from_effect(effect, coord)
			"population_health":
				_apply_population_health(effect, coord)
			"population_faith":
				_apply_population_faith(effect, coord)
			"remember_all":
				if villager_manager != null:
					villager_manager.remember_all(str(effect.get("text", "Algo será lembrado.")), float(effect.get("chance", 1.0)))
			"spawn_migrants":
				_spawn_migrants(effect)
			"memory":
				_record_effect_memory(effect, coord)
			"marker":
				_spawn_free_marker(effect, coord)
			_:
				pass


func _apply_weather_effect(effect: Dictionary, coord: Vector2i) -> void:
	if weather_system == null:
		return

	var weather_id := str(effect.get("id", "clear"))
	var duration := float(effect.get("duration", 12.0))

	match weather_id:
		"drought":
			weather_system.force_drought(duration)
		"local_rain", "blessing_rain", "rain":
			weather_system.start_local_rain(
				coord,
				int(effect.get("radius", 5)),
				duration,
				float(effect.get("intensity", 0.18))
			)
		_:
			weather_system.force_weather(weather_id, duration)


func _apply_resource_delta(effect: Dictionary) -> void:
	if resource_manager == null:
		return

	var deltas: Dictionary = effect.get("values", {})
	for resource_type in ["wood", "food", "stone"]:
		if deltas.has(resource_type):
			resource_manager.adjust_stored(resource_type, int(deltas[resource_type]))


func _spawn_resources_from_effect(effect: Dictionary, coord: Vector2i) -> void:
	if resource_manager == null:
		return

	var resource_type := str(effect.get("resource", "food"))
	var count := int(effect.get("count", 1))
	var radius := int(effect.get("radius", 4))
	var min_amount := int(effect.get("amount_min", 2))
	var max_amount := int(effect.get("amount_max", 5))

	for i in range(count):
		resource_manager.try_spawn_near(resource_type, coord, radius, randi_range(min_amount, max_amount))


func _apply_population_health(effect: Dictionary, coord: Vector2i) -> void:
	if villager_manager == null:
		return

	var amount := float(effect.get("amount", 0.0))
	var chance := float(effect.get("chance", 1.0))
	var reason := str(effect.get("reason", "O evento marcou o corpo."))
	var radius := int(effect.get("radius", -1))

	if radius > 0:
		villager_manager.apply_health_delta_near(coord, radius, amount, chance, reason)
	else:
		villager_manager.apply_health_delta_all(amount, chance, reason)


func _apply_population_faith(effect: Dictionary, coord: Vector2i) -> void:
	if villager_manager == null:
		return

	var amount := float(effect.get("amount", 0.0))
	var chance := float(effect.get("chance", 1.0))
	var reason := str(effect.get("reason", "A fé mudou após o acontecimento."))
	var radius := int(effect.get("radius", -1))

	if radius > 0:
		villager_manager.apply_faith_delta_near(coord, radius, amount, chance, reason)
	else:
		villager_manager.apply_faith_delta_all(amount, chance, reason)


func _spawn_migrants(effect: Dictionary) -> void:
	if villager_manager == null:
		return

	var count := int(effect.get("count", 1))
	var reason := str(effect.get("reason", "um acontecimento alterou as rotas da ilha"))

	for i in range(count):
		villager_manager.try_spawn_new_villager(reason)


func _record_effect_memory(effect: Dictionary, coord: Vector2i) -> void:
	if world_memory == null:
		return

	var source := str(effect.get("source", "village"))
	var action := str(effect.get("action", "event"))
	var text := str(effect.get("text", "A aldeia guardou uma memória do acontecimento."))

	if source == "divine":
		world_memory.record_divine_action(action, coord, text)
	else:
		world_memory.record_village_event(action, coord, text)


func _schedule_chains(chains: Array, source_event_id: String) -> void:
	for chain in chains:
		if typeof(chain) != TYPE_DICTIONARY:
			continue

		if randf() > float(chain.get("probability", 1.0)):
			continue

		if not _conditions_met(chain.get("conditions", {})):
			continue

		var next_id := str(chain.get("id", ""))
		if next_id == "" or not event_defs.has(next_id):
			continue

		var delay := randf_range(float(chain.get("delay_min", 4.0)), float(chain.get("delay_max", 10.0)))
		var attempts := int(chain.get("max_attempts", max_pending_attempts))
		_schedule_event(next_id, delay, source_event_id, attempts)


func _schedule_event(event_id: String, delay: float, source: String, max_attempts: int = -1) -> void:
	if event_id == "" or _is_event_active_or_pending(event_id):
		return

	pending_events.append({
		"id": event_id,
		"delay": maxf(delay, 0.5),
		"source": source,
		"attempts": 0,
		"max_attempts": max_pending_attempts if max_attempts < 0 else max_attempts
	})

	_emit_queue_changed()


func _register_dropped_pending_event(event_id: String, source: String, attempts: int) -> void:
	var definition := _get_event_def(event_id)
	var title := str(definition.get("title", event_id))
	var chain_id := str(definition.get("chain", "world"))
	var coord := _choose_event_coord(definition) if not definition.is_empty() else Vector2i.ZERO

	timeline.append(SoproGameEventData.make_timeline_entry(
		event_id,
		title,
		chain_id,
		"dropped",
		game_state.day if game_state != null else 1,
		coord
	))

	if timeline.size() > 80:
		timeline.pop_front()

	event_message.emit("Um encadeamento se dissipou antes de tomar forma: %s (%d tentativa(s), origem: %s)." % [title, attempts, source])


func _resolve_active_event(event_id: String, outcome: String, outcome_text: String) -> void:
	var definition := _get_event_def(event_id)
	var title := str(definition.get("title", event_id))
	var chain_id := str(definition.get("chain", "world"))
	var coord := Vector2i.ZERO

	for i in range(active_events.size() - 1, -1, -1):
		if str(active_events[i].get("id", "")) == event_id:
			coord = active_events[i].get("coord", Vector2i.ZERO)
			active_events.remove_at(i)

	if event_markers.has(event_id):
		var marker = event_markers[event_id]
		if marker != null and is_instance_valid(marker):
			marker.queue_free()
		event_markers.erase(event_id)

	if world_memory != null and outcome_text.strip_edges() != "":
		world_memory.record_village_event("event_%s" % outcome, coord, outcome_text)

	timeline.append(SoproGameEventData.make_timeline_entry(
		event_id,
		title,
		chain_id,
		outcome,
		game_state.day if game_state != null else 1,
		coord
	))

	if timeline.size() > 80:
		timeline.pop_front()

	event_resolved.emit(event_id, title, outcome_text)
	event_message.emit(outcome_text)
	_emit_queue_changed()


func _choose_event_coord(definition: Dictionary) -> Vector2i:
	var rule := str(definition.get("location", "random_land"))

	match rule:
		"driest":
			return _find_extreme_water_coord(false)
		"wettest":
			return _find_extreme_water_coord(true)
		"forest":
			return terrain.get_random_land_coord("forest") if terrain != null else Vector2i(-1, -1)
		"plain":
			return terrain.get_random_land_coord("plain") if terrain != null else Vector2i(-1, -1)
		"farm":
			return building_manager.get_random_building_coord("farm", true) if building_manager != null else Vector2i(-1, -1)
		"well":
			return building_manager.get_random_building_coord("well", true) if building_manager != null else Vector2i(-1, -1)
		"shrine":
			return building_manager.get_random_building_coord("shrine", true) if building_manager != null else Vector2i(-1, -1)
		"storage":
			return building_manager.get_storage_coord() if building_manager != null else Vector2i(-1, -1)
		"village":
			if building_manager != null:
				return building_manager.get_storage_coord()
			return terrain.get_random_land_coord("") if terrain != null else Vector2i(-1, -1)
		_:
			return terrain.get_random_land_coord("") if terrain != null else Vector2i(-1, -1)


func _find_extreme_water_coord(find_wettest: bool) -> Vector2i:
	if terrain == null:
		return Vector2i(-1, -1)

	var best := Vector2i(-1, -1)
	var best_score := -INF if find_wettest else INF

	for coord in terrain.get_all_coords():
		var cell := terrain.get_cell(coord)
		if cell == null or not cell.is_land:
			continue

		var score := cell.water
		if find_wettest:
			if score > best_score:
				best_score = score
				best = coord
		else:
			if score < best_score:
				best_score = score
				best = coord

	if best == Vector2i(-1, -1):
		return terrain.get_random_land_coord("")

	return best


func _spawn_marker_for_event(event_id: String, definition: Dictionary, coord: Vector2i, duration: float) -> void:
	_spawn_or_replace_marker(
		event_id,
		str(definition.get("title", event_id)),
		str(definition.get("marker", definition.get("chain", "generic"))),
		coord,
		int(definition.get("severity", 1)),
		duration
	)


func _spawn_free_marker(effect: Dictionary, coord: Vector2i) -> void:
	_spawn_or_replace_marker(
		"effect_%d" % Time.get_ticks_msec(),
		str(effect.get("title", "Marca do evento")),
		str(effect.get("kind", "generic")),
		coord,
		int(effect.get("severity", 1)),
		float(effect.get("duration", 8.0))
	)


func _spawn_or_replace_marker(event_id: String, title: String, kind: String, coord: Vector2i, severity: int, duration: float) -> void:
	if terrain_view == null:
		return

	if event_markers.has(event_id):
		var old_marker = event_markers[event_id]
		if old_marker != null and is_instance_valid(old_marker):
			old_marker.queue_free()

	var marker := SoproEventMarker.new()
	marker.setup(event_id, title, kind, coord, severity, duration, terrain_view)
	add_child(marker)
	event_markers[event_id] = marker


func _get_dynamic_weight_multiplier(definition: Dictionary) -> float:
	var multiplier := 1.0
	var chain := str(definition.get("chain", ""))

	if game_state != null:
		if chain == "drought" and game_state.natural_balance < 48.0:
			multiplier *= 1.45
		if chain == "faith" and game_state.doubt > 38.0:
			multiplier *= 1.35
		if chain == "sickness" and villager_manager != null and villager_manager.get_average_health() < 64.0:
			multiplier *= 1.55

	if resource_manager != null and resource_manager.get_stored("food") < 18:
		if chain == "drought" or chain == "sickness":
			multiplier *= 1.35

	if world_memory != null:
		if chain == "flood" and world_memory.get_action_count("rain") >= 3:
			multiplier *= 1.45
		if chain == "memory" and world_memory.get_action_count("terrain") >= 6:
			multiplier *= 1.30

	return multiplier


func _weighted_pick(candidates: Array[Dictionary]) -> String:
	var total := 0.0
	for candidate in candidates:
		total += float(candidate.get("weight", 1.0))

	var roll := randf() * maxf(total, 0.001)
	var cursor := 0.0

	for candidate in candidates:
		cursor += float(candidate.get("weight", 1.0))
		if roll <= cursor:
			return str(candidate.get("id", ""))

	return str(candidates[candidates.size() - 1].get("id", ""))


func _is_event_active_or_pending(event_id: String) -> bool:
	for active in active_events:
		if str(active.get("id", "")) == event_id:
			return true

	for pending in pending_events:
		if str(pending.get("id", "")) == event_id:
			return true

	return false


func _get_event_def(event_id: String) -> Dictionary:
	return event_defs.get(event_id, {})


func _grid_distance_squared(a: Vector2i, b: Vector2i) -> int:
	var dx := a.x - b.x
	var dy := a.y - b.y
	return dx * dx + dy * dy


func _emit_queue_changed() -> void:
	var summary := get_summary()
	var signature := "%d|%d|%s|%d|%d|%d" % [
		int(summary.get("active", 0)),
		int(summary.get("pending", 0)),
		str(summary.get("primary_id", "")),
		int(summary.get("severity", 0)),
		int(summary.get("time_left", 0)),
		int(summary.get("timeline", 0))
	]

	if signature == last_queue_signature:
		return

	last_queue_signature = signature
	event_queue_changed.emit(summary)


func get_timeline_text(limit: int = 10) -> String:
	if timeline.is_empty():
		return "- Nenhuma cadeia concluiu um trecho ainda.\n"

	var text := ""
	var start := maxi(0, timeline.size() - limit)
	for i in range(start, timeline.size()):
		var entry: Dictionary = timeline[i]
		var outcome := str(entry.get("outcome", "started"))
		var outcome_label := "começou"
		match outcome:
			"timeout":
				outcome_label = "seguiu sem resposta"
			"responded":
				outcome_label = "foi alterado pelo Sopro"
			"started":
				outcome_label = "começou"
			"dropped":
				outcome_label = "se dissipou antes de começar"
			_:
				outcome_label = outcome

		text += "- Dia %d: %s — %s (%s)\n" % [
			int(entry.get("day", 1)),
			str(entry.get("title", "Acontecimento")),
			outcome_label,
			SoproGameEventData.format_chain_label(str(entry.get("chain", "world")))
		]

	return text


func to_save_data() -> Dictionary:
	return {
		"active_events": _encode_event_runtime_list(active_events),
		"pending_events": _encode_event_runtime_list(pending_events),
		"cooldowns": cooldowns.duplicate(true),
		"timeline": _encode_event_runtime_list(timeline),
		"evaluation_timer": evaluation_timer,
		"initial_delay": initial_delay,
		"max_active_events": max_active_events,
		"event_tick_interval": event_tick_interval,
		"max_pending_attempts": max_pending_attempts,
		"pending_retry_min": pending_retry_min,
		"pending_retry_max": pending_retry_max
	}


func load_save_data(data: Dictionary) -> void:
	_clear_event_markers()

	var saved_active_events: Array = data.get("active_events", [])
	var saved_pending_events: Array = data.get("pending_events", [])
	var saved_timeline: Array = data.get("timeline", [])

	active_events = _decode_event_runtime_list(saved_active_events)
	pending_events = _decode_event_runtime_list(saved_pending_events)
	timeline = _decode_event_runtime_list(saved_timeline)
	cooldowns.clear()

	var saved_cooldowns: Dictionary = data.get("cooldowns", {})
	for key in saved_cooldowns.keys():
		cooldowns[str(key)] = float(saved_cooldowns[key])

	evaluation_timer = float(data.get("evaluation_timer", evaluation_timer))
	initial_delay = float(data.get("initial_delay", initial_delay))
	max_active_events = int(data.get("max_active_events", max_active_events))
	event_tick_interval = float(data.get("event_tick_interval", event_tick_interval))
	max_pending_attempts = int(data.get("max_pending_attempts", max_pending_attempts))
	pending_retry_min = float(data.get("pending_retry_min", pending_retry_min))
	pending_retry_max = float(data.get("pending_retry_max", pending_retry_max))
	last_queue_signature = ""

	for active in active_events:
		var event_id := str(active.get("id", ""))
		var definition := _get_event_def(event_id)
		if definition.is_empty():
			continue

		var active_coord: Vector2i = active.get("coord", Vector2i.ZERO)
		var active_time_left := float(active.get("time_left", definition.get("duration", 12.0)))

		_spawn_marker_for_event(
			event_id,
			definition,
			active_coord,
			active_time_left
		)

	started = true
	_emit_queue_changed()


func _encode_event_runtime_list(source: Array) -> Array[Dictionary]:
	var encoded: Array[Dictionary] = []

	for item in source:
		if typeof(item) != TYPE_DICTIONARY:
			continue

		var copy: Dictionary = item.duplicate(true)
		if copy.has("coord"):
			var coord: Vector2i = copy.get("coord", Vector2i.ZERO)
			copy["coord"] = {"x": coord.x, "y": coord.y}
		encoded.append(copy)

	return encoded


func _decode_event_runtime_list(source: Array) -> Array[Dictionary]:
	var decoded: Array[Dictionary] = []

	for item in source:
		if typeof(item) != TYPE_DICTIONARY:
			continue

		var copy: Dictionary = item.duplicate(true)
		if copy.has("coord") and typeof(copy["coord"]) == TYPE_DICTIONARY:
			var coord_data: Dictionary = copy["coord"]
			copy["coord"] = Vector2i(int(coord_data.get("x", 0)), int(coord_data.get("y", 0)))

		decoded.append(copy)

	return decoded


func _clear_event_markers() -> void:
	for marker in event_markers.values():
		if marker != null and is_instance_valid(marker):
			marker.queue_free()

	event_markers.clear()

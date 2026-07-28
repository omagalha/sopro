extends Node
class_name SoproWeatherSystem

signal weather_changed(weather_id: String, label: String)
signal local_rain_changed(active_count: int)

var game_state: GameState
var terrain: TerrainSystem
var terrain_view: TerrainView
var water_system: SoproWaterSystem

var weather_id: String = "clear"
var weather_label: String = "Céu limpo"
var weather_timer: float = 18.0
var tick_accumulator: float = 0.0
var local_rains: Array[Dictionary] = []


func setup(new_game_state: GameState, new_terrain: TerrainSystem, new_terrain_view: TerrainView, new_water_system: SoproWaterSystem) -> void:
	game_state = new_game_state
	terrain = new_terrain
	terrain_view = new_terrain_view
	water_system = new_water_system
	_set_weather("clear", randf_range(18.0, 28.0))


func _process(delta: float) -> void:
	weather_timer -= delta
	tick_accumulator += delta

	if weather_timer <= 0.0:
		_choose_next_weather()

	if tick_accumulator >= 0.40:
		_tick_weather(tick_accumulator)
		tick_accumulator = 0.0

	_update_weather_tint()


func start_local_rain(center_coord: Vector2i, radius: int = 5, duration: float = 8.0, intensity: float = 0.18) -> void:
	local_rains.append({
		"center": center_coord,
		"radius": radius,
		"duration": duration,
		"intensity": intensity
	})
	_set_weather("blessing_rain", maxf(weather_timer, 7.0))
	local_rain_changed.emit(local_rains.size())


func force_drought(duration: float = 22.0) -> void:
	_set_weather("drought", duration)


func force_weather(new_weather_id: String, duration: float = 12.0) -> void:
	_set_weather(new_weather_id, duration)


func get_rain_strength() -> float:
	match weather_id:
		"drizzle":
			return 0.045
		"rain":
			return 0.115
		"blessing_rain":
			return 0.065
		_:
			return 0.0


func get_dryness_strength() -> float:
	if weather_id == "drought":
		return 0.06

	return 0.0


func get_weather_label() -> String:
	return weather_label


func _tick_weather(delta: float) -> void:
	if water_system == null:
		return

	var rain_strength := get_rain_strength()
	if rain_strength > 0.0:
		water_system.add_global_rain(rain_strength * delta)

	var dryness := get_dryness_strength()
	if dryness > 0.0:
		water_system.evaporate_all(dryness * delta)

	var remaining_rains: Array[Dictionary] = []
	for rain in local_rains:
		var center: Vector2i = rain.get("center", Vector2i.ZERO)
		var radius := int(rain.get("radius", 5))
		var intensity := float(rain.get("intensity", 0.12))
		var duration := float(rain.get("duration", 0.0))

		water_system.add_water_area(center, radius, intensity * delta)
		duration -= delta

		if duration > 0.0:
			rain["duration"] = duration
			remaining_rains.append(rain)

	local_rains = remaining_rains
	local_rain_changed.emit(local_rains.size())


func _choose_next_weather() -> void:
	var roll := randf()

	if roll < 0.50:
		_set_weather("clear", randf_range(16.0, 28.0))
	elif roll < 0.72:
		_set_weather("drizzle", randf_range(12.0, 20.0))
	elif roll < 0.89:
		_set_weather("rain", randf_range(10.0, 16.0))
	else:
		_set_weather("drought", randf_range(18.0, 30.0))


func _set_weather(new_id: String, duration: float) -> void:
	weather_id = new_id
	weather_timer = maxf(duration, 3.0)

	match weather_id:
		"clear":
			weather_label = "Céu limpo"
		"drizzle":
			weather_label = "Garoa leve"
		"rain":
			weather_label = "Chuva natural"
		"blessing_rain":
			weather_label = "Chuva chamada pelo Sopro"
		"drought":
			weather_label = "Seca"
		_:
			weather_label = "Clima instável"

	if game_state != null:
		game_state.set_weather_label(weather_label)

	weather_changed.emit(weather_id, weather_label)


func _update_weather_tint() -> void:
	if terrain_view == null:
		return

	match weather_id:
		"rain", "drizzle", "blessing_rain":
			terrain_view.set_weather_tint(Color(0.82, 0.90, 0.96, 1.0))
		"drought":
			terrain_view.set_weather_tint(Color(1.08, 0.96, 0.80, 1.0))
		_:
			terrain_view.set_weather_tint(Color(1.0, 1.0, 1.0, 1.0))


func to_save_data() -> Dictionary:
	var saved_local_rains: Array[Dictionary] = []
	for rain in local_rains:
		var center: Vector2i = rain.get("center", Vector2i.ZERO)
		saved_local_rains.append({
			"center": {"x": center.x, "y": center.y},
			"radius": int(rain.get("radius", 5)),
			"duration": float(rain.get("duration", 0.0)),
			"intensity": float(rain.get("intensity", 0.12))
		})

	return {
		"weather_id": weather_id,
		"weather_timer": weather_timer,
		"tick_accumulator": tick_accumulator,
		"local_rains": saved_local_rains
	}


func load_save_data(data: Dictionary) -> void:
	local_rains.clear()

	var saved_local_rains: Array = data.get("local_rains", [])
	for rain_data in saved_local_rains:
		if typeof(rain_data) != TYPE_DICTIONARY:
			continue

		var center_data: Dictionary = rain_data.get("center", {"x": 0, "y": 0})
		local_rains.append({
			"center": Vector2i(int(center_data.get("x", 0)), int(center_data.get("y", 0))),
			"radius": int(rain_data.get("radius", 5)),
			"duration": float(rain_data.get("duration", 0.0)),
			"intensity": float(rain_data.get("intensity", 0.12))
		})

	tick_accumulator = float(data.get("tick_accumulator", 0.0))
	_set_weather(str(data.get("weather_id", weather_id)), float(data.get("weather_timer", weather_timer)))
	local_rain_changed.emit(local_rains.size())
	_update_weather_tint()

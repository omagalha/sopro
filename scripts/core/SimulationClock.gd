extends Node
class_name SoproSimulationClock

signal hour_changed(day: int, hour: float)

@export var game_hours_per_real_second: float = 0.09

var game_state: GameState
var day: int = 1
var hour: float = 6.0
var emit_accumulator: float = 0.0


func setup(new_game_state: GameState) -> void:
	game_state = new_game_state
	_emit_clock()


func _process(delta: float) -> void:
	hour += delta * game_hours_per_real_second

	if hour >= 24.0:
		hour -= 24.0
		day += 1

	emit_accumulator += delta
	if emit_accumulator >= 0.35:
		emit_accumulator = 0.0
		_emit_clock()


func get_daylight_factor() -> float:
	var sunrise := 5.2
	var sunset := 19.4

	if hour < sunrise or hour > sunset:
		return 0.0

	var noon_distance := absf(hour - 12.3) / 7.1
	return clampf(1.0 - noon_distance, 0.0, 1.0)


func get_night_factor() -> float:
	return 1.0 - get_daylight_factor()


func get_time_label() -> String:
	var whole_hour := int(floor(hour))
	var minutes := int(floor((hour - float(whole_hour)) * 60.0))
	return "Dia %d — %02d:%02d" % [day, whole_hour, minutes]


func _emit_clock() -> void:
	if game_state != null:
		game_state.set_clock(day, hour)

	hour_changed.emit(day, hour)


func to_save_data() -> Dictionary:
	return {
		"day": day,
		"hour": hour,
		"emit_accumulator": emit_accumulator,
		"game_hours_per_real_second": game_hours_per_real_second
	}


func load_save_data(data: Dictionary) -> void:
	day = maxi(int(data.get("day", day)), 1)
	hour = fmod(maxf(float(data.get("hour", hour)), 0.0), 24.0)
	emit_accumulator = float(data.get("emit_accumulator", 0.0))
	game_hours_per_real_second = float(data.get("game_hours_per_real_second", game_hours_per_real_second))
	_emit_clock()

extends RefCounted
class_name GameState

signal essence_changed(current: float, maximum: float)
signal population_changed(current: int)
signal nature_changed(balance: float)
signal trust_changed(trust: float, fear: float, doubt: float)
signal clock_changed(day: int, hour: float)
signal weather_changed(label: String)

var max_essence: float = 120.0
var essence: float = 100.0
var population: int = 0

var natural_balance: float = 65.0
var trust: float = 44.0
var fear: float = 8.0
var doubt: float = 25.0

var day: int = 1
var hour: float = 6.0
var weather_label: String = "Céu limpo"


func set_essence(value: float) -> void:
	essence = clampf(value, 0.0, max_essence)
	essence_changed.emit(essence, max_essence)


func spend_essence(amount: float) -> bool:
	if amount <= 0.0:
		return true

	if essence < amount:
		return false

	set_essence(essence - amount)
	return true


func add_essence(amount: float) -> void:
	if amount <= 0.0:
		return

	set_essence(essence + amount)


func set_population(value: int) -> void:
	population = max(value, 0)
	population_changed.emit(population)


func set_natural_balance(value: float) -> void:
	natural_balance = clampf(value, 0.0, 100.0)
	nature_changed.emit(natural_balance)


func adjust_trust(delta_trust: float, delta_fear: float = 0.0, delta_doubt: float = 0.0) -> void:
	trust = clampf(trust + delta_trust, 0.0, 100.0)
	fear = clampf(fear + delta_fear, 0.0, 100.0)
	doubt = clampf(doubt + delta_doubt, 0.0, 100.0)
	trust_changed.emit(trust, fear, doubt)


func set_clock(new_day: int, new_hour: float) -> void:
	day = maxi(new_day, 1)
	hour = fmod(maxf(new_hour, 0.0), 24.0)
	clock_changed.emit(day, hour)


func set_weather_label(label: String) -> void:
	weather_label = label
	weather_changed.emit(weather_label)


func get_clock_label() -> String:
	var whole_hour := int(floor(hour))
	var minutes := int(floor((hour - float(whole_hour)) * 60.0))
	return "Dia %d — %02d:%02d" % [day, whole_hour, minutes]


func to_save_data() -> Dictionary:
	return {
		"max_essence": max_essence,
		"essence": essence,
		"population": population,
		"natural_balance": natural_balance,
		"trust": trust,
		"fear": fear,
		"doubt": doubt,
		"day": day,
		"hour": hour,
		"weather_label": weather_label
	}


func load_save_data(data: Dictionary) -> void:
	max_essence = float(data.get("max_essence", max_essence))

	set_essence(float(data.get("essence", essence)))
	set_population(int(data.get("population", population)))
	set_natural_balance(float(data.get("natural_balance", natural_balance)))

	trust = clampf(float(data.get("trust", trust)), 0.0, 100.0)
	fear = clampf(float(data.get("fear", fear)), 0.0, 100.0)
	doubt = clampf(float(data.get("doubt", doubt)), 0.0, 100.0)
	trust_changed.emit(trust, fear, doubt)

	set_clock(int(data.get("day", day)), float(data.get("hour", hour)))
	set_weather_label(str(data.get("weather_label", weather_label)))

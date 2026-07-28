extends RefCounted
class_name NeedsComponent

var hunger: float = 100.0
var energy: float = 100.0
var health: float = 100.0


func setup_randomized() -> void:
	hunger = randf_range(62.0, 100.0)
	energy = randf_range(55.0, 100.0)
	health = randf_range(76.0, 100.0)


func update(delta: float, environment_stress: float = 0.0) -> void:
	hunger = maxf(0.0, hunger - delta * 0.55)
	energy = maxf(0.0, energy - delta * 0.26)

	if hunger <= 0.0:
		health = maxf(0.0, health - delta * 0.42)
	elif hunger > 65.0 and energy > 45.0 and environment_stress <= 0.05:
		health = minf(100.0, health + delta * 0.05)

	if energy <= 0.0:
		health = maxf(0.0, health - delta * 0.10)

	if environment_stress > 0.0:
		health = maxf(0.0, health - delta * environment_stress)
		energy = maxf(0.0, energy - delta * environment_stress * 0.45)


func eat(amount: float) -> void:
	hunger = minf(100.0, hunger + amount)


func rest(amount: float) -> void:
	energy = minf(100.0, energy + amount)


func heal(amount: float) -> void:
	health = minf(100.0, health + amount)


func get_primary_need_label() -> String:
	if health <= 35.0:
		return "saúde frágil"

	if hunger <= 45.0:
		return "fome"

	if energy <= 30.0:
		return "cansaço"

	return "estabilidade"


func to_save_data() -> Dictionary:
	return {
		"hunger": hunger,
		"energy": energy,
		"health": health
	}


func load_save_data(data: Dictionary) -> void:
	hunger = clampf(float(data.get("hunger", hunger)), 0.0, 100.0)
	energy = clampf(float(data.get("energy", energy)), 0.0, 100.0)
	health = clampf(float(data.get("health", health)), 0.0, 100.0)

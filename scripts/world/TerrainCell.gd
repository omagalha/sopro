extends RefCounted
class_name TerrainCell

var coord: Vector2i = Vector2i.ZERO
var height: int = 0
var water: float = 0.0
var fertility: float = 0.0
var vegetation: float = 0.0
var soil_health: float = 1.0
var biome: String = "water"
var is_land: bool = false
var was_burned: bool = false


func _init(initial_coord: Vector2i = Vector2i.ZERO) -> void:
	coord = initial_coord


func get_water_label() -> String:
	if not is_land:
		return "mar"

	if water >= 2.6:
		return "alagado"

	if water >= 1.2:
		return "muito úmido"

	if water >= 0.35:
		return "úmido"

	if water <= 0.08:
		return "seco"

	return "levemente úmido"


func get_ecology_score() -> float:
	if not is_land:
		return 0.0

	var water_score := 1.0 - absf(water - 0.75) / 1.75
	water_score = clampf(water_score, 0.0, 1.0)

	if water >= 2.4:
		water_score *= 0.35

	return clampf(fertility * 0.42 + vegetation * 0.34 + soil_health * 0.14 + water_score * 0.10, 0.0, 1.0)


func is_flooded() -> bool:
	return is_land and water >= 2.4


func to_save_data() -> Dictionary:
	return {
		"coord": {"x": coord.x, "y": coord.y},
		"height": height,
		"water": water,
		"fertility": fertility,
		"vegetation": vegetation,
		"soil_health": soil_health,
		"biome": biome,
		"is_land": is_land,
		"was_burned": was_burned
	}


func load_save_data(data: Dictionary) -> void:
	var coord_data: Dictionary = data.get("coord", {"x": coord.x, "y": coord.y})
	coord = Vector2i(int(coord_data.get("x", coord.x)), int(coord_data.get("y", coord.y)))
	height = int(data.get("height", height))
	water = float(data.get("water", water))
	fertility = float(data.get("fertility", fertility))
	vegetation = float(data.get("vegetation", vegetation))
	soil_health = float(data.get("soil_health", soil_health))
	biome = str(data.get("biome", biome))
	is_land = bool(data.get("is_land", is_land))
	was_burned = bool(data.get("was_burned", was_burned))

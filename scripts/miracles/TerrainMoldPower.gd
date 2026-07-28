extends RefCounted
class_name TerrainMoldPower

const DEFAULT_COST_RAISE: float = 2.0
const DEFAULT_COST_LOWER: float = 2.0
const DEFAULT_COST_SMOOTH: float = 4.0

var cost_raise: float = DEFAULT_COST_RAISE
var cost_lower: float = DEFAULT_COST_LOWER
var cost_smooth: float = DEFAULT_COST_SMOOTH


func configure(config: Dictionary) -> void:
	if config.has("raise"):
		var raise_data := config.get("raise", {}) as Dictionary
		cost_raise = float(raise_data.get("cost", cost_raise))

	if config.has("lower"):
		var lower_data := config.get("lower", {}) as Dictionary
		cost_lower = float(lower_data.get("cost", cost_lower))

	if config.has("smooth"):
		var smooth_data := config.get("smooth", {}) as Dictionary
		cost_smooth = float(smooth_data.get("cost", cost_smooth))


func get_cost(mode: String) -> float:
	match mode:
		"raise":
			return cost_raise
		"lower":
			return cost_lower
		"smooth":
			return cost_smooth
		_:
			return 0.0


func apply(terrain: TerrainSystem, game_state: GameState, coord: Vector2i, mode: String) -> bool:
	if terrain == null or game_state == null:
		return false

	if not terrain.has_cell(coord):
		return false

	var cost := get_cost(mode)
	if game_state.essence < cost:
		return false

	var changed := false

	match mode:
		"raise":
			changed = terrain.adjust_height(coord, 1)
		"lower":
			changed = terrain.adjust_height(coord, -1)
		"smooth":
			changed = terrain.smooth_height(coord, 1)
		_:
			return false

	if not changed:
		return false

	game_state.spend_essence(cost)
	return true

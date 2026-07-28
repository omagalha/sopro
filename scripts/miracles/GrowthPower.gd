extends RefCounted
class_name GrowthPower

const DEFAULT_COST: float = 9.0
const DEFAULT_RADIUS: int = 4
const DEFAULT_STRENGTH: float = 0.34

var cost: float = DEFAULT_COST
var radius: int = DEFAULT_RADIUS
var strength: float = DEFAULT_STRENGTH


func configure(data: Dictionary) -> void:
	cost = float(data.get("cost", cost))
	radius = int(data.get("radius", radius))
	strength = float(data.get("strength", strength))


func apply(game_state: GameState, terrain: TerrainSystem, vegetation_system: SoproVegetationSystem, coord: Vector2i) -> Dictionary:
	if game_state == null or terrain == null or vegetation_system == null:
		return {"success": false, "message": "A vida não encontrou onde crescer."}

	if not terrain.has_cell(coord):
		return {"success": false, "message": "Fora dos limites da ilha."}

	if game_state.essence < cost:
		return {"success": false, "message": "Essência insuficiente para acordar a vegetação."}

	var affected := vegetation_system.restore_area(coord, radius, strength)
	if affected <= 0:
		return {"success": false, "message": "O crescimento precisa de terra viva."}

	game_state.spend_essence(cost)
	game_state.adjust_trust(1.2, 0.0, -0.3)

	return {
		"success": true,
		"message": "Brotos surgem onde a presença antiga toca.",
		"memory_type": "growth",
		"affected": affected
	}

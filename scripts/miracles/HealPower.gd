extends RefCounted
class_name HealPower

const DEFAULT_COST: float = 10.0
const DEFAULT_RADIUS: int = 4
const DEFAULT_HEAL_AMOUNT: float = 42.0

var cost: float = DEFAULT_COST
var radius: int = DEFAULT_RADIUS
var heal_amount: float = DEFAULT_HEAL_AMOUNT


func configure(data: Dictionary) -> void:
	cost = float(data.get("cost", cost))
	radius = int(data.get("radius", radius))
	heal_amount = float(data.get("heal_amount", heal_amount))


func apply(game_state: GameState, terrain: TerrainSystem, villager_manager: SoproVillagerManager, coord: Vector2i) -> Dictionary:
	if game_state == null or terrain == null or villager_manager == null:
		return {"success": false, "message": "Não há ninguém para receber cura."}

	if not terrain.has_cell(coord):
		return {"success": false, "message": "Fora dos limites da ilha."}

	if game_state.essence < cost:
		return {"success": false, "message": "Essência insuficiente para curar."}

	var healed := villager_manager.heal_villagers_near(coord, radius, heal_amount)
	if healed <= 0:
		return {"success": false, "message": "A cura passa pelo vento, mas não encontra feridos."}

	game_state.spend_essence(cost)
	game_state.adjust_trust(2.8, -0.3, -0.8)

	return {
		"success": true,
		"message": "%d habitantes sentem o corpo lembrar da vida." % healed,
		"memory_type": "heal",
		"affected": healed
	}

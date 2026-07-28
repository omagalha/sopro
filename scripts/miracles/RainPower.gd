extends RefCounted
class_name RainPower

const DEFAULT_COST: float = 12.0
const DEFAULT_RADIUS: int = 5
const DEFAULT_WATER_AMOUNT: float = 0.52
const DEFAULT_DURATION: float = 9.0

var cost: float = DEFAULT_COST
var radius: int = DEFAULT_RADIUS
var water_amount: float = DEFAULT_WATER_AMOUNT
var duration: float = DEFAULT_DURATION


func configure(data: Dictionary) -> void:
	cost = float(data.get("cost", cost))
	radius = int(data.get("radius", radius))
	water_amount = float(data.get("water_amount", water_amount))
	duration = float(data.get("duration", duration))


func apply(game_state: GameState, terrain: TerrainSystem, water_system: SoproWaterSystem, weather_system: SoproWeatherSystem, coord: Vector2i) -> Dictionary:
	if game_state == null or terrain == null or water_system == null:
		return {"success": false, "message": "O mundo não conseguiu receber a chuva."}

	if not terrain.has_cell(coord):
		return {"success": false, "message": "Fora dos limites da ilha."}

	if game_state.essence < cost:
		return {"success": false, "message": "Essência insuficiente para chamar chuva."}

	var affected := water_system.add_water_area(coord, radius, water_amount)
	if affected <= 0:
		return {"success": false, "message": "A chuva se perdeu sobre o mar."}

	game_state.spend_essence(cost)
	game_state.adjust_trust(2.0, 0.4, -0.6)

	if weather_system != null:
		weather_system.start_local_rain(coord, radius, duration, 0.25)

	var stats := terrain.get_nature_stats()
	var flooded_count := int(stats.get("flooded_count", 0))
	var message := "Nuvens baixas respondem ao Sopro."

	if flooded_count > 8:
		message = "A chuva chega forte demais; algumas terras começam a alagar."

	return {
		"success": true,
		"message": message,
		"memory_type": "rain",
		"affected": affected
	}

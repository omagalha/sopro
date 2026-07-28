extends Node
class_name SoproWorldMemorySystem

signal memory_changed(divine_title: String, latest_memory: String)

var game_state: GameState
var records: Array[Dictionary] = []
var action_counts: Dictionary = {
	"rain": 0,
	"growth": 0,
	"heal": 0,
	"terrain": 0,
	"build": 0,
	"farm": 0,
	"well": 0,
	"shrine": 0,
	"ritual": 0,
	"culture": 0,
	"silence": 0
}
var divine_title: String = "O Sopro Silencioso"


func setup(new_game_state: GameState) -> void:
	game_state = new_game_state
	_emit_memory()


func record_divine_action(action_type: String, coord: Vector2i, description: String) -> void:
	_add_record(action_type, coord, description, "divine")


func record_village_event(event_type: String, coord: Vector2i, description: String) -> void:
	_add_record(event_type, coord, description, "village")


func register_silence() -> void:
	action_counts["silence"] = int(action_counts.get("silence", 0)) + 1
	_update_divine_title()
	_emit_memory()


func get_divine_title() -> String:
	return divine_title


func get_latest_memory() -> String:
	if records.is_empty():
		return "A aldeia ainda não sabe nomear a presença que observa."

	var latest := records[records.size() - 1]
	return "Dia %d: %s" % [
		int(latest.get("day", 1)),
		str(latest.get("description", "Algo mudou no mundo."))
	]


func get_action_count(action_type: String) -> int:
	return int(action_counts.get(action_type, 0))


func get_action_counts() -> Dictionary:
	return action_counts.duplicate(true)


func get_record_count() -> int:
	return records.size()


func get_memory_summary() -> String:
	return "Título atual: %s\n%s\nChuva: %d | Vida: %d | Cura: %d | Terra: %d\nObras: %d | Plantações: %d | Poços: %d | Rituais: %d" % [
		divine_title,
		get_latest_memory(),
		int(action_counts.get("rain", 0)),
		int(action_counts.get("growth", 0)),
		int(action_counts.get("heal", 0)),
		int(action_counts.get("terrain", 0)),
		int(action_counts.get("build", 0)),
		int(action_counts.get("farm", 0)),
		int(action_counts.get("well", 0)),
		int(action_counts.get("ritual", 0))
	]


func _add_record(action_type: String, coord: Vector2i, description: String, source: String) -> void:
	action_counts[action_type] = int(action_counts.get(action_type, 0)) + 1

	records.append({
		"action": action_type,
		"source": source,
		"coord": coord,
		"description": description,
		"day": game_state.day if game_state != null else 1,
		"hour": game_state.hour if game_state != null else 0.0
	})

	if records.size() > 60:
		records.pop_front()

	_update_divine_title()
	_emit_memory()


func _update_divine_title() -> void:
	var rain_count := int(action_counts.get("rain", 0))
	var growth_count := int(action_counts.get("growth", 0))
	var heal_count := int(action_counts.get("heal", 0))
	var terrain_count := int(action_counts.get("terrain", 0))
	var build_count := int(action_counts.get("build", 0))
	var farm_count := int(action_counts.get("farm", 0))
	var well_count := int(action_counts.get("well", 0))
	var shrine_count := int(action_counts.get("shrine", 0))
	var ritual_count := int(action_counts.get("ritual", 0))
	var silence_count := int(action_counts.get("silence", 0))

	var highest_divine := maxi(maxi(rain_count, growth_count), maxi(heal_count, terrain_count))
	var highest_cultural := maxi(maxi(build_count, farm_count), maxi(well_count, maxi(shrine_count, ritual_count)))
	var highest := maxi(highest_divine, highest_cultural)

	if highest <= 0:
		divine_title = "O Sopro Silencioso"
	elif silence_count > highest + 4:
		divine_title = "A Ausência que Observa"
	elif ritual_count >= highest and ritual_count >= 3:
		divine_title = "O Sopro dos Círculos"
	elif well_count >= highest and well_count >= 2:
		divine_title = "Guardião da Água Oculta"
	elif farm_count >= highest and farm_count >= 2:
		divine_title = "A Colheita que Escuta"
	elif build_count >= highest and build_count >= 3:
		divine_title = "Fundação de Pedra e Palha"
	elif shrine_count >= highest and shrine_count >= 1 and ritual_count >= 1:
		divine_title = "A Luz do Primeiro Santuário"
	elif rain_count == highest:
		divine_title = "A Voz das Águas"
	elif growth_count == highest:
		divine_title = "Raiz do Primeiro Verde"
	elif heal_count == highest:
		divine_title = "Luz que Fecha Feridas"
	elif terrain_count == highest:
		divine_title = "Aquele que Move a Terra"
	else:
		divine_title = "O Sopro Silencioso"


func _emit_memory() -> void:
	memory_changed.emit(divine_title, get_latest_memory())


func get_recent_records(limit: int = 12) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var start := maxi(0, records.size() - limit)

	for i in range(start, records.size()):
		result.append(records[i])

	return result


func get_journal_text(event_timeline_text: String = "") -> String:
	var text := "DIÁRIO DO MUNDO\n"
	text += "%s\n\n" % divine_title
	text += "Última memória: %s\n\n" % get_latest_memory()
	text += "Padrões reconhecidos pela aldeia:\n"
	text += "- Chuva: %d\n- Vida/vegetação: %d\n- Cura: %d\n- Terra moldada: %d\n- Obras: %d\n- Plantações: %d\n- Poços: %d\n- Santuários: %d\n- Rituais: %d\n- Tradições culturais: %d\n\n" % [
		int(action_counts.get("rain", 0)),
		int(action_counts.get("growth", 0)),
		int(action_counts.get("heal", 0)),
		int(action_counts.get("terrain", 0)),
		int(action_counts.get("build", 0)),
		int(action_counts.get("farm", 0)),
		int(action_counts.get("well", 0)),
		int(action_counts.get("shrine", 0)),
		int(action_counts.get("ritual", 0)),
		int(action_counts.get("culture", 0))
	]

	text += "Memórias recentes:\n"
	var recent := get_recent_records(12)
	if recent.is_empty():
		text += "- Ainda não há registros marcantes.\n"
	else:
		for record in recent:
			text += "- Dia %d, %02dh: %s\n" % [
				int(record.get("day", 1)),
				int(floor(float(record.get("hour", 0.0)))),
				str(record.get("description", "Algo mudou no mundo."))
			]

	if event_timeline_text.strip_edges() != "":
		text += "\nCadeias de eventos:\n%s" % event_timeline_text

	return text


func to_save_data() -> Dictionary:
	var saved_records: Array[Dictionary] = []
	for record in records:
		var coord: Vector2i = record.get("coord", Vector2i.ZERO)
		saved_records.append({
			"action": str(record.get("action", "")),
			"source": str(record.get("source", "")),
			"coord": {"x": coord.x, "y": coord.y},
			"description": str(record.get("description", "")),
			"day": int(record.get("day", 1)),
			"hour": float(record.get("hour", 0.0))
		})

	return {
		"records": saved_records,
		"action_counts": action_counts.duplicate(true),
		"divine_title": divine_title
	}


func load_save_data(data: Dictionary) -> void:
	records.clear()

	var saved_records: Array = data.get("records", [])
	for record_data in saved_records:
		if typeof(record_data) != TYPE_DICTIONARY:
			continue

		var coord_data: Dictionary = record_data.get("coord", {"x": 0, "y": 0})
		records.append({
			"action": str(record_data.get("action", "")),
			"source": str(record_data.get("source", "")),
			"coord": Vector2i(int(coord_data.get("x", 0)), int(coord_data.get("y", 0))),
			"description": str(record_data.get("description", "")),
			"day": int(record_data.get("day", 1)),
			"hour": float(record_data.get("hour", 0.0))
		})

	action_counts.clear()
	for default_key in ["rain", "growth", "heal", "terrain", "build", "farm", "well", "shrine", "ritual", "culture", "silence"]:
		action_counts[default_key] = 0

	var saved_counts: Dictionary = data.get("action_counts", {})
	for key in saved_counts.keys():
		action_counts[str(key)] = int(saved_counts[key])

	divine_title = str(data.get("divine_title", divine_title))
	_update_divine_title()
	_emit_memory()

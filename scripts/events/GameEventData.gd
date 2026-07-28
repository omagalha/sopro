extends RefCounted
class_name SoproGameEventData


static func make_timeline_entry(event_id: String, title: String, chain_id: String, outcome: String, day: int, coord: Vector2i) -> Dictionary:
	return {
		"id": event_id,
		"title": title,
		"chain": chain_id,
		"outcome": outcome,
		"day": day,
		"coord": coord
	}


static func format_chain_label(chain_id: String) -> String:
	match chain_id:
		"drought":
			return "Cadeia da Seca"
		"flood":
			return "Cadeia da Água Alta"
		"fire":
			return "Cadeia do Fogo"
		"sickness":
			return "Cadeia da Febre"
		"memory":
			return "Cadeia das Ruínas"
		"faith":
			return "Cadeia da Fé"
		_:
			return "Cadeia do Mundo"

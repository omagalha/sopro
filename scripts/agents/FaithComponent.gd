extends RefCounted
class_name FaithComponent

var faith_level: float = 0.5


func setup_from_trait(personality_trait: String) -> void:
	match personality_trait:
		"Devoto":
			faith_level = randf_range(0.72, 0.94)
		"Cético":
			faith_level = randf_range(0.10, 0.34)
		"Tradicionalista":
			faith_level = randf_range(0.55, 0.78)
		"Curioso":
			faith_level = randf_range(0.32, 0.62)
		_:
			faith_level = randf_range(0.38, 0.72)


func adjust(amount: float) -> void:
	faith_level = clampf(faith_level + amount, 0.0, 1.0)


func get_belief_label() -> String:
	if faith_level >= 0.78:
		return "fé intensa"

	if faith_level >= 0.55:
		return "confiante"

	if faith_level >= 0.30:
		return "em dúvida"

	return "cético"


func to_save_data() -> Dictionary:
	return {
		"faith_level": faith_level
	}


func load_save_data(data: Dictionary) -> void:
	faith_level = clampf(float(data.get("faith_level", faith_level)), 0.0, 1.0)

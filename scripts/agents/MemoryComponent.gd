extends RefCounted
class_name MemoryComponent

var memories: Array[String] = []


func remember(text: String) -> void:
	if text.strip_edges() == "":
		return

	memories.append(text)

	if memories.size() > 5:
		memories.pop_front()


func get_latest_memory() -> String:
	if memories.is_empty():
		return "Ainda não presenciou nada marcante."

	return memories[memories.size() - 1]


func to_save_data() -> Dictionary:
	return {
		"memories": memories.duplicate(true)
	}


func load_save_data(data: Dictionary) -> void:
	memories.clear()
	var saved_memories: Array = data.get("memories", [])
	for memory in saved_memories:
		memories.append(str(memory))

	while memories.size() > 5:
		memories.pop_front()

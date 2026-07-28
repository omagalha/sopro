extends RefCounted
class_name SoproSaveMigrator


static func migrate(data: Dictionary, current_version: int) -> Dictionary:
	var result := data.duplicate(true)
	var version := int(result.get("save_version", 0))

	if version > current_version:
		result["__migration_error"] = "Save de versão futura (%d) não pode ser carregado por esta build (%d)." % [version, current_version]
		return result

	if version <= 0:
		result = _migrate_from_unversioned(result)
		version = int(result.get("save_version", 1))

	while version < current_version:
		match version:
			1:
				result = _migrate_v1_to_v2(result)
				version = 2
			2:
				result = _migrate_v2_to_v3(result)
				version = 3
			3:
				result = _migrate_v3_to_v4(result)
				version = 4
			_:
				version = current_version
				result["save_version"] = current_version

	return result



static func _migrate_v1_to_v2(data: Dictionary) -> Dictionary:
	var result := data.duplicate(true)
	result["save_version"] = 2

	if not result.has("culture"):
		result["culture"] = {}

	if result.has("villagers") and typeof(result["villagers"]) == TYPE_DICTIONARY:
		var villagers_data: Dictionary = result["villagers"]
		var saved_villagers: Array = villagers_data.get("villagers", [])
		for item in saved_villagers:
			if typeof(item) != TYPE_DICTIONARY:
				continue

			if not item.has("belief_group"):
				item["belief_group"] = "wanderers"
			if not item.has("belief_group_label"):
				item["belief_group_label"] = "Gente da Rotina"
			if not item.has("cultural_role"):
				item["cultural_role"] = "morador"
			if not item.has("cultural_saying"):
				item["cultural_saying"] = ""
			if not item.has("culture_revision_applied"):
				item["culture_revision_applied"] = 0

	return result


static func _migrate_v2_to_v3(data: Dictionary) -> Dictionary:
	var result := data.duplicate(true)
	result["save_version"] = 3

	if not result.has("ui_state"):
		result["ui_state"] = {
			"journal_format": "bbcode_v1",
			"destructive_confirmation": true
		}

	return result


static func _migrate_v3_to_v4(data: Dictionary) -> Dictionary:
	var result := data.duplicate(true)
	result["save_version"] = 4

	if not result.has("asset_state"):
		result["asset_state"] = {
			"lote6_integrated": true,
			"terrain_sprites": true,
			"building_sprites": true,
			"villager_sprites": true,
			"ui_icons": true
		}

	if result.has("events") and typeof(result["events"]) == TYPE_DICTIONARY:
		var events_data: Dictionary = result["events"]
		if not events_data.has("max_pending_attempts"):
			events_data["max_pending_attempts"] = 3
		if not events_data.has("pending_retry_min"):
			events_data["pending_retry_min"] = 4.0
		if not events_data.has("pending_retry_max"):
			events_data["pending_retry_max"] = 8.0

	return result


static func _migrate_from_unversioned(data: Dictionary) -> Dictionary:
	var result := data.duplicate(true)
	result["save_version"] = 1

	if not result.has("game_state"):
		result["game_state"] = {}

	if not result.has("terrain"):
		result["terrain"] = {}

	if not result.has("resources"):
		result["resources"] = {}

	if not result.has("buildings"):
		result["buildings"] = {}

	if not result.has("villagers"):
		result["villagers"] = {}

	if not result.has("world_memory"):
		result["world_memory"] = {}

	if not result.has("events"):
		result["events"] = {}

	if not result.has("weather"):
		result["weather"] = {}

	if not result.has("clock"):
		result["clock"] = {}

	if not result.has("tutorial"):
		result["tutorial"] = {}

	if not result.has("culture"):
		result["culture"] = {}

	return result

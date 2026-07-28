extends Node
class_name SoproCultureSystem

signal culture_changed(profile: Dictionary)
signal culture_message(text: String)

var game_state: GameState
var world_memory: SoproWorldMemorySystem
var villager_manager: SoproVillagerManager
var building_manager: SoproBuildingManager
var resource_manager: SoproResourceManager
var event_system: SoproEventSystem

var rules: Dictionary = {}
var current_profile: Dictionary = {}
var culture_history: Array[Dictionary] = []

var revision: int = 0
var evaluation_timer: float = 1.0
var evaluation_interval: float = 6.0
var last_culture_key: String = ""
var loaded: bool = false
var rebuilding: bool = false
var last_chain_label: String = ""


func setup(
	new_game_state: GameState,
	new_world_memory: SoproWorldMemorySystem,
	new_villager_manager: SoproVillagerManager,
	new_building_manager: SoproBuildingManager,
	new_resource_manager: SoproResourceManager = null,
	new_event_system: SoproEventSystem = null
) -> void:
	game_state = new_game_state
	world_memory = new_world_memory
	villager_manager = new_villager_manager
	building_manager = new_building_manager
	resource_manager = new_resource_manager
	event_system = new_event_system

	_load_rules()
	evaluation_interval = float(rules.get("settings", {}).get("evaluation_interval", 6.0))
	evaluation_timer = minf(evaluation_timer, 1.0)

	if world_memory != null and not world_memory.memory_changed.is_connected(_on_world_memory_changed):
		world_memory.memory_changed.connect(_on_world_memory_changed)

	if event_system != null and not event_system.chain_advanced.is_connected(_on_chain_advanced):
		event_system.chain_advanced.connect(_on_chain_advanced)

	if villager_manager != null and not villager_manager.population_changed.is_connected(_on_population_changed):
		villager_manager.population_changed.connect(_on_population_changed)

	if current_profile.is_empty() or not loaded:
		_rebuild_culture("despertar", true)
	else:
		_apply_profile_to_villagers(false)
		_emit_culture()


func _process(delta: float) -> void:
	if world_memory == null:
		return

	evaluation_timer -= delta
	if evaluation_timer <= 0.0:
		evaluation_timer = evaluation_interval
		_rebuild_culture("rotina", false)


func force_refresh(reason: String = "manual") -> void:
	_rebuild_culture(reason, true)


func get_profile() -> Dictionary:
	return current_profile.duplicate(true)


func get_summary_line() -> String:
	if current_profile.is_empty():
		return "Cultura: a aldeia ainda não nomeou seus costumes."

	return "Cultura: %s | %s | %s" % [
		str(current_profile.get("symbol", "Símbolo incerto")),
		str(current_profile.get("aspect_label", "memória indefinida")),
		str(current_profile.get("tone_label", "tom indefinido"))
	]


func get_culture_text() -> String:
	if current_profile.is_empty():
		return "A aldeia ainda não possui tradição organizada."

	var text := "CULTURA VIVA\n"
	text += "%s\n\n" % str(current_profile.get("divine_title", "O Sopro Silencioso"))
	text += "Aspecto dominante: %s\n" % str(current_profile.get("aspect_label", "indefinido"))
	text += "Tom cultural: %s\n" % str(current_profile.get("tone_label", "indefinido"))
	text += "Símbolo: %s %s\n" % [
		str(current_profile.get("symbol_glyph", "◌")),
		str(current_profile.get("symbol", "Símbolo sem nome"))
	]
	text += "Doutrina: %s\n" % str(current_profile.get("doctrine", "Ainda não há doutrina."))
	text += "Ritual principal: %s\n" % str(current_profile.get("ritual_name", "Rito sem nome"))
	text += "Dia lembrado: %s\n" % str(current_profile.get("holiday_name", "Nenhum feriado formado"))
	text += "Tabu: %s\n" % str(current_profile.get("taboo", "Nenhum tabu forte."))
	text += "Dependência do milagre: %d%%\n\n" % roundi(float(current_profile.get("dependency", 0.0)) * 100.0)

	text += "Grupos de crença:\n"
	text += _format_factions_text(current_profile.get("factions", {}))

	var teaching := str(current_profile.get("teaching", ""))
	if teaching.strip_edges() != "":
		text += "\nEnsinamento repetido:\n“%s”\n" % teaching

	if last_chain_label.strip_edges() != "":
		text += "\nÚltima cadeia que influenciou a cultura: %s\n" % last_chain_label

	text += "\nHistórico cultural recente:\n"
	if culture_history.is_empty():
		text += "- Nenhuma virada cultural registrada.\n"
	else:
		var start := maxi(0, culture_history.size() - 8)
		for i in range(start, culture_history.size()):
			var entry: Dictionary = culture_history[i]
			text += "- Dia %d: %s\n" % [
				int(entry.get("day", 1)),
				str(entry.get("text", "A cultura mudou."))
			]

	return text


func get_journal_text() -> String:
	return get_culture_text()


func _rebuild_culture(reason: String, force: bool = false) -> void:
	if rebuilding or world_memory == null:
		return

	rebuilding = true

	var counts := _get_action_counts()
	var aspect := _choose_dominant_aspect(counts)
	var tone := _choose_tone()
	var dependency := _calculate_dependency(counts)
	var aspect_data := _get_aspect_data(aspect)
	var tone_label := _get_tone_label(tone)
	var aspect_label := str(aspect_data.get("label", "Memória sem forma"))

	var new_key := "%s|%s|%s" % [
		aspect,
		tone,
		str(world_memory.get_divine_title())
	]

	var changed := force or current_profile.is_empty() or new_key != last_culture_key
	if changed:
		revision += 1

	var day := game_state.day if game_state != null else 1
	var profile := {
		"revision": revision,
		"day": day,
		"reason": reason,
		"culture_key": new_key,
		"divine_title": world_memory.get_divine_title(),
		"aspect": aspect,
		"aspect_label": aspect_label,
		"tone": tone,
		"tone_label": tone_label,
		"symbol": _pick_named_value(aspect_data, "symbols", "Marca do Sopro"),
		"symbol_glyph": str(aspect_data.get("glyph", "◌")),
		"doctrine": _pick_doctrine(aspect_data, tone),
		"ritual_name": _pick_named_value(aspect_data, "rituals", "Rito do Silêncio"),
		"holiday_name": _pick_named_value(aspect_data, "holidays", "Dia da Primeira Lembrança"),
		"taboo": _pick_taboo(aspect_data, tone),
		"teaching": _pick_teaching(aspect_data, tone),
		"dependency": dependency,
		"trust": game_state.trust if game_state != null else 0.0,
		"fear": game_state.fear if game_state != null else 0.0,
		"doubt": game_state.doubt if game_state != null else 0.0,
		"natural_balance": game_state.natural_balance if game_state != null else 0.0,
		"action_counts": counts.duplicate(true),
		"faction_labels": rules.get("faction_labels", _fallback_faction_labels()),
		"sayings": _get_sayings(aspect_data, tone)
	}

	current_profile = profile
	var distribution := _apply_profile_to_villagers(changed)
	current_profile["factions"] = distribution
	last_culture_key = new_key

	if changed:
		_add_history_entry("A aldeia passou a ensinar: %s" % str(current_profile.get("doctrine", "o mundo recorda.")))
		_record_cultural_memory_if_allowed()

	_emit_culture()
	rebuilding = false


func _apply_profile_to_villagers(major_shift: bool) -> Dictionary:
	if villager_manager == null:
		return {}

	return villager_manager.apply_culture_profile(current_profile, major_shift)


func _record_cultural_memory_if_allowed() -> void:
	if world_memory == null:
		return

	var min_records := int(rules.get("settings", {}).get("min_records_for_culture_record", 4))
	if world_memory.get_record_count() < min_records:
		return

	var coord := Vector2i.ZERO
	if building_manager != null:
		coord = building_manager.get_storage_coord()

	world_memory.record_village_event(
		"culture",
		coord,
		"A tradição mudou: %s" % str(current_profile.get("doctrine", "o mundo recorda."))
	)


func _add_history_entry(text: String) -> void:
	culture_history.append({
		"day": game_state.day if game_state != null else 1,
		"hour": game_state.hour if game_state != null else 0.0,
		"text": text,
		"revision": revision,
		"aspect": str(current_profile.get("aspect", "")),
		"tone": str(current_profile.get("tone", ""))
	})

	if culture_history.size() > 40:
		culture_history.pop_front()


func _get_action_counts() -> Dictionary:
	var result: Dictionary = {}

	if world_memory == null:
		return result

	for key in world_memory.action_counts.keys():
		result[str(key)] = int(world_memory.action_counts[key])

	return result


func _choose_dominant_aspect(counts: Dictionary) -> String:
	var scores := {
		"water": float(counts.get("rain", 0)) * 2.0 + float(counts.get("well", 0)) * 2.4,
		"green": float(counts.get("growth", 0)) * 2.0 + float(counts.get("farm", 0)) * 2.2,
		"healing": float(counts.get("heal", 0)) * 2.5,
		"earth": float(counts.get("terrain", 0)) * 1.8,
		"shelter": float(counts.get("build", 0)) * 1.4 + float(counts.get("shrine", 0)) * 1.3,
		"ritual": float(counts.get("ritual", 0)) * 2.6 + float(counts.get("shrine", 0)) * 2.0,
		"silence": float(counts.get("silence", 0)) * 2.1
	}

	for raw_key in counts.keys():
		var key := str(raw_key)
		var value := float(counts.get(key, 0))
		if key.find("drought") >= 0:
			scores["water"] = float(scores["water"]) + value * 1.1
		if key.find("flood") >= 0:
			scores["water"] = float(scores["water"]) + value * 1.2
		if key.find("fire") >= 0:
			scores["green"] = float(scores["green"]) + value * 0.9
		if key.find("sickness") >= 0 or key.find("heal") >= 0:
			scores["healing"] = float(scores["healing"]) + value * 1.1
		if key.find("memory") >= 0 or key.find("ruin") >= 0:
			scores["ritual"] = float(scores["ritual"]) + value * 0.9
		if key.find("fear") >= 0 or key.find("revolt") >= 0:
			scores["silence"] = float(scores["silence"]) + value * 0.7

	var best_aspect := "shelter"
	var best_score := -1.0
	for aspect in scores.keys():
		var score := float(scores[aspect])
		if score > best_score:
			best_score = score
			best_aspect = str(aspect)

	if best_score <= 0.0:
		return "shelter"

	var silence_score := float(scores.get("silence", 0.0))
	if silence_score >= best_score and world_memory.get_record_count() >= 6:
		return "silence"

	return best_aspect


func _choose_tone() -> String:
	if game_state == null:
		return "equilibrio"

	if game_state.natural_balance <= 32.0:
		return "sobrevivencia"

	if game_state.fear >= game_state.trust and game_state.fear >= 30.0:
		return "temor"

	if game_state.doubt >= game_state.trust and game_state.doubt >= 30.0:
		return "duvida"

	if game_state.trust >= 62.0 and game_state.fear <= 24.0:
		if game_state.natural_balance >= 70.0:
			return "harmonia"
		return "gratidao"

	return "equilibrio"


func _calculate_dependency(counts: Dictionary) -> float:
	var miracle_total := float(counts.get("rain", 0) + counts.get("growth", 0) + counts.get("heal", 0) + counts.get("terrain", 0))
	var village_total := float(counts.get("build", 0) + counts.get("farm", 0) + counts.get("well", 0) + counts.get("shrine", 0) + counts.get("ritual", 0))
	var total := maxf(miracle_total + village_total, 1.0)

	var dependency := miracle_total / total
	if game_state != null and game_state.doubt > game_state.trust:
		dependency *= 0.78
	if game_state != null and game_state.fear > 45.0:
		dependency = minf(1.0, dependency + 0.12)

	return clampf(dependency, 0.0, 1.0)


func _get_aspect_data(aspect: String) -> Dictionary:
	var aspects: Dictionary = rules.get("aspects", {})
	if aspects.has(aspect):
		return aspects.get(aspect, {})

	return _fallback_aspects().get(aspect, _fallback_aspects().get("shelter", {}))


func _get_tone_label(tone: String) -> String:
	var tone_labels: Dictionary = rules.get("tone_labels", _fallback_tone_labels())
	return str(tone_labels.get(tone, "tom incerto"))


func _pick_doctrine(aspect_data: Dictionary, tone: String) -> String:
	var doctrines: Dictionary = aspect_data.get("doctrines", {})
	if doctrines.has(tone):
		return str(doctrines.get(tone, ""))
	if doctrines.has("equilibrio"):
		return str(doctrines.get("equilibrio", ""))
	return str(aspect_data.get("default_doctrine", "O mundo recorda aquilo que fazemos."))


func _pick_taboo(aspect_data: Dictionary, tone: String) -> String:
	var taboos: Dictionary = aspect_data.get("taboos", {})
	if taboos.has(tone):
		return str(taboos.get(tone, ""))
	if taboos.has("equilibrio"):
		return str(taboos.get("equilibrio", ""))
	return "Esquecer uma mudança do mundo é ofender a própria memória."


func _pick_teaching(aspect_data: Dictionary, tone: String) -> String:
	var teachings: Dictionary = aspect_data.get("teachings", {})
	if teachings.has(tone):
		return str(teachings.get(tone, ""))
	if teachings.has("equilibrio"):
		return str(teachings.get("equilibrio", ""))
	return _pick_doctrine(aspect_data, tone)


func _get_sayings(aspect_data: Dictionary, tone: String) -> Array:
	var result: Array = []

	var general: Array = aspect_data.get("sayings", [])
	for item in general:
		result.append(str(item))

	var tone_sayings: Dictionary = aspect_data.get("tone_sayings", {})
	var extra: Array = tone_sayings.get(tone, [])
	for item in extra:
		result.append(str(item))

	if result.is_empty():
		result.append(_pick_teaching(aspect_data, tone))

	return result


func _pick_named_value(aspect_data: Dictionary, key: String, fallback: String) -> String:
	var values: Array = aspect_data.get(key, [])
	if values.is_empty():
		return fallback

	var salt := revision
	if game_state != null:
		salt += game_state.day

	var index: int = abs(salt) % values.size()
	return str(values[index])


func _format_factions_text(factions: Dictionary) -> String:
	if factions.is_empty():
		return "- A aldeia ainda não se dividiu em grupos de crença.\n"

	var groups: Dictionary = factions.get("groups", {})
	var labels: Dictionary = factions.get("labels", {})
	var total := maxi(1, int(factions.get("total", 0)))

	var order: Array[String] = ["devotees", "caretakers", "fearful", "skeptics", "wanderers"]
	var text := ""

	for group_id in order:
		var count := int(groups.get(group_id, 0))
		if count <= 0:
			continue

		var percent := roundi(float(count) / float(total) * 100.0)
		text += "- %s: %d habitante(s), %d%%\n" % [
			str(labels.get(group_id, group_id)),
			count,
			percent
		]

	if text.strip_edges() == "":
		text = "- Nenhum grupo ganhou força ainda.\n"

	return text


func _emit_culture() -> void:
	culture_changed.emit(current_profile.duplicate(true))


func _on_world_memory_changed(_divine_title: String, _latest_memory: String) -> void:
	if rebuilding:
		return

	_rebuild_culture("memória", false)


func _on_chain_advanced(_chain_id: String, chain_label: String, _event_id: String) -> void:
	last_chain_label = chain_label
	_rebuild_culture("cadeia", false)


func _on_population_changed(_current: int) -> void:
	if current_profile.is_empty():
		return

	var distribution := _apply_profile_to_villagers(false)
	current_profile["factions"] = distribution
	_emit_culture()


func to_save_data() -> Dictionary:
	return {
		"revision": revision,
		"evaluation_timer": evaluation_timer,
		"evaluation_interval": evaluation_interval,
		"last_culture_key": last_culture_key,
		"last_chain_label": last_chain_label,
		"current_profile": current_profile.duplicate(true),
		"culture_history": culture_history.duplicate(true)
	}


func load_save_data(data: Dictionary) -> void:
	revision = int(data.get("revision", revision))
	evaluation_timer = float(data.get("evaluation_timer", evaluation_timer))
	evaluation_interval = float(data.get("evaluation_interval", evaluation_interval))
	last_culture_key = str(data.get("last_culture_key", last_culture_key))
	last_chain_label = str(data.get("last_chain_label", last_chain_label))

	current_profile.clear()
	var saved_profile: Dictionary = data.get("current_profile", {})
	for key in saved_profile.keys():
		current_profile[str(key)] = saved_profile[key]

	culture_history.clear()
	var saved_history: Array = data.get("culture_history", [])
	for entry in saved_history:
		if typeof(entry) == TYPE_DICTIONARY:
			culture_history.append(entry.duplicate(true))

	loaded = true

	if current_profile.is_empty():
		_rebuild_culture("carregamento", true)
	else:
		_apply_profile_to_villagers(false)
		_emit_culture()


func _load_rules() -> void:
	rules = DataLoader.load_json_file("res://data/culture/culture_rules.json", _fallback_rules())


func _fallback_rules() -> Dictionary:
	return {
		"settings": {
			"evaluation_interval": 6.0,
			"min_records_for_culture_record": 4
		},
		"tone_labels": _fallback_tone_labels(),
		"faction_labels": _fallback_faction_labels(),
		"aspects": _fallback_aspects()
	}


func _fallback_tone_labels() -> Dictionary:
	return {
		"gratidao": "gratidão",
		"temor": "temor",
		"duvida": "dúvida",
		"harmonia": "harmonia",
		"sobrevivencia": "sobrevivência",
		"equilibrio": "equilíbrio"
	}


func _fallback_faction_labels() -> Dictionary:
	return {
		"devotees": "Círculo dos Devotos",
		"caretakers": "Zeladores da Ilha",
		"fearful": "Vozes do Presságio",
		"skeptics": "Círculo dos Céticos",
		"wanderers": "Gente da Rotina"
	}


func _fallback_aspects() -> Dictionary:
	return {
		"shelter": {
			"label": "abrigo e fundação",
			"glyph": "⌂",
			"symbols": ["Nó de Palha", "Pedra de Porta", "Três Vigas"],
			"rituals": ["Rito da Primeira Viga", "Círculo do Telhado"],
			"holidays": ["Dia das Primeiras Casas"],
			"default_doctrine": "Uma casa erguida em paz é também uma oração.",
			"doctrines": {
				"equilibrio": "A aldeia permanece quando cada abrigo respeita a terra.",
				"gratidao": "Toda parede deve lembrar quem trouxe segurança.",
				"temor": "Portas fechadas seguram a noite, mas não calam o céu."
			},
			"teachings": {
				"equilibrio": "Erga pouco, repare sempre, lembre de todos.",
				"temor": "Uma aldeia sem abrigo teme até o vento."
			},
			"taboos": {
				"equilibrio": "Construir sobre terra encharcada é desprezar aviso antigo."
			},
			"sayings": ["Casa que esquece o chão vira ruína.", "Toda viga escuta o vento."]
		}
	}

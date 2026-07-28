extends Node
class_name SoproSaveManager

signal save_completed(path: String, summary: String)
signal save_failed(reason: String)
signal load_completed(path: String, summary: String)
signal load_failed(reason: String)

const CURRENT_SAVE_VERSION: int = 4
const DEFAULT_SLOT: String = "autosave"

var main: SoproMain
var last_error: String = ""


func setup(new_main: SoproMain) -> void:
	main = new_main


func get_save_path(slot_name: String = DEFAULT_SLOT) -> String:
	var safe_slot := slot_name.strip_edges().to_lower().replace(" ", "_")
	if safe_slot == "":
		safe_slot = DEFAULT_SLOT

	return "user://sopro_%s.save.json" % safe_slot


func has_save(slot_name: String = DEFAULT_SLOT) -> bool:
	return FileAccess.file_exists(get_save_path(slot_name))


func save_game(slot_name: String = DEFAULT_SLOT) -> bool:
	if main == null:
		_fail_save("SaveManager não recebeu referência para a cena principal.")
		return false

	var path := get_save_path(slot_name)
	var temp_path := "%s.tmp" % path
	var save_data := main.collect_save_data()
	save_data["save_version"] = CURRENT_SAVE_VERSION
	save_data["saved_at_unix"] = Time.get_unix_time_from_system()
	save_data["slot"] = slot_name

	var text := JSON.stringify(save_data, "\t")

	if FileAccess.file_exists(temp_path):
		var remove_temp_error := DirAccess.remove_absolute(temp_path)
		if remove_temp_error != OK:
			_fail_save("Não foi possível limpar o save temporário antigo: %s." % temp_path)
			return false

	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		_fail_save("Não foi possível abrir o arquivo temporário de save: %s." % temp_path)
		return false

	file.store_string(text)
	file.flush()
	file.close()

	var rename_error := DirAccess.rename_absolute(temp_path, path)
	if rename_error != OK:
		DirAccess.remove_absolute(temp_path)
		_fail_save("Não foi possível finalizar o save sem risco de corrupção. O save anterior foi preservado.")
		return false

	var summary := _make_save_summary(save_data)
	save_completed.emit(path, summary)
	return true


func load_game(slot_name: String = DEFAULT_SLOT) -> bool:
	if main == null:
		_fail_load("SaveManager não recebeu referência para a cena principal.")
		return false

	var path := get_save_path(slot_name)
	if not FileAccess.file_exists(path):
		_fail_load("Nenhum save encontrado em %s." % path)
		return false

	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		_fail_load("Não foi possível ler o arquivo de save: %s." % path)
		return false

	var text := file.get_as_text()
	file.close()

	var json := JSON.new()
	var parse_result := json.parse(text)
	if parse_result != OK:
		_fail_load("Erro ao interpretar JSON do save na linha %d: %s." % [json.get_error_line(), json.get_error_message()])
		return false

	if typeof(json.data) != TYPE_DICTIONARY:
		_fail_load("O arquivo de save não contém um dicionário válido.")
		return false

	var raw_data: Dictionary = json.data
	var raw_version := int(raw_data.get("save_version", 0))
	if raw_version > CURRENT_SAVE_VERSION:
		_fail_load("Este save é da versão %d, mas esta build lê até a versão %d. Atualize o jogo ou escolha outro slot." % [raw_version, CURRENT_SAVE_VERSION])
		return false

	var migrated := SoproSaveMigrator.migrate(raw_data, CURRENT_SAVE_VERSION)
	if migrated.has("__migration_error"):
		_fail_load(str(migrated.get("__migration_error", "Falha de migração do save.")))
		return false

	var result := main.load_save_data(migrated)

	if not bool(result.get("success", false)):
		_fail_load(str(result.get("message", "Falha desconhecida ao restaurar o mundo.")))
		return false

	load_completed.emit(path, str(result.get("message", "Save carregado.")))
	return true


func delete_save(slot_name: String = DEFAULT_SLOT) -> bool:
	var path := get_save_path(slot_name)
	if not FileAccess.file_exists(path):
		return true

	var dir := DirAccess.open("user://")
	if dir == null:
		last_error = "Não foi possível abrir a pasta de dados do usuário."
		return false

	var file_name := path.replace("user://", "")
	var err := dir.remove(file_name)
	if err != OK:
		last_error = "Não foi possível apagar o save."
		return false

	return true


func _make_save_summary(data: Dictionary) -> String:
	var state: Dictionary = data.get("game_state", {})
	var memory: Dictionary = data.get("world_memory", {})
	var events: Dictionary = data.get("events", {})
	var records: Array = memory.get("records", [])
	var active_events: Array = events.get("active_events", [])

	return "Dia %d, %s, %d memória(s), %d evento(s) ativo(s)." % [
		int(state.get("day", 1)),
		str(memory.get("divine_title", "O Sopro Silencioso")),
		records.size(),
		active_events.size()
	]


func _fail_save(reason: String) -> void:
	last_error = reason
	save_failed.emit(reason)


func _fail_load(reason: String) -> void:
	last_error = reason
	load_failed.emit(reason)

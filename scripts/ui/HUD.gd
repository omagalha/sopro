extends CanvasLayer
class_name SoproHUD

const ICON_CAMERA = preload("res://art/sopro_assets/assets/ui/cursores/tile_0026.png")
const ICON_RAISE = preload("res://art/sopro_assets/assets/ui/cursores/tile_0002.png")
const ICON_LOWER = preload("res://art/sopro_assets/assets/ui/cursores/tile_0003.png")
const ICON_SMOOTH = preload("res://art/sopro_assets/assets/ui/cursores/tile_0004.png")
const ICON_RAIN = preload("res://art/sopro_assets/assets/ui/cursores/tile_0189.png")
const ICON_GROWTH = preload("res://art/sopro_assets/assets/ui/cursores/tile_0135.png")
const ICON_HEAL = preload("res://art/sopro_assets/assets/ui/cursores/tile_0122.png")
const ICON_BUILD_HOUSE = preload("res://art/sopro_assets/assets/ui/cursores/tile_0035.png")
const ICON_BUILD_FARM = preload("res://art/sopro_assets/assets/ui/cursores/tile_0148.png")
const ICON_BUILD_WELL = preload("res://art/sopro_assets/assets/ui/cursores/tile_0152.png")
const ICON_BUILD_SHRINE = preload("res://art/sopro_assets/assets/ui/cursores/tile_0190.png")
const ICON_SAVE = preload("res://art/sopro_assets/assets/ui/cursores/tile_0054.png")
const ICON_LOAD = preload("res://art/sopro_assets/assets/ui/cursores/tile_0065.png")
const ICON_JOURNAL = preload("res://art/sopro_assets/assets/ui/cursores/tile_0160.png")
const ICON_CULTURE = preload("res://art/sopro_assets/assets/ui/cursores/tile_0182.png")
const ICON_HELP = preload("res://art/sopro_assets/assets/ui/cursores/tile_0180.png")
const ICON_EVENT = preload("res://art/sopro_assets/assets/ui/cursores/tile_0127.png")

const PANEL_MARGIN: float = 12.0
const STATUS_PANEL_HEIGHT: float = 50.0


signal save_requested
signal load_requested
signal journal_requested
signal culture_requested
signal tutorial_requested
signal debug_event_requested

var game_state: GameState
var miracle_system: MiracleSystem
var resource_manager: SoproResourceManager
var villager_manager: SoproVillagerManager
var world_memory: SoproWorldMemorySystem
var building_manager: SoproBuildingManager
var event_system: SoproEventSystem
var culture_system: SoproCultureSystem

var root: Control
var top_panel: PanelContainer
var bottom_panel: PanelContainer
var inspector_panel: PanelContainer
var status_panel: PanelContainer
var debug_panel: PanelContainer

var essence_label: Label
var population_label: Label
var village_label: Label
var resources_label: Label
var balance_label: Label
var trust_label: Label
var clock_weather_label: Label
var event_label: Label
var memory_label: Label
var culture_label: Label
var power_label: Label
var message_label: Label
var tutorial_label: Label
var debug_label: Label
var inspector_title_label: Label
var inspector_body_label: Label
var inspector_close_button: Button
var details_box: VBoxContainer
var button_grid: GridContainer
var utility_grid: GridContainer
var save_button: Button
var load_button: Button
var journal_button: Button
var culture_button: Button
var tutorial_button: Button
var debug_event_button: Button

var journal_overlay: ColorRect
var journal_panel: PanelContainer
var journal_title_label: Label
var journal_body: RichTextLabel
var journal_close_button: Button

var banner_panel: PanelContainer
var banner_title_label: Label
var banner_body_label: Label
var banner_timer: float = 0.0

var confirmation_panel: PanelContainer
var confirmation_label: Label
var confirmation_timer: float = 0.0

var power_buttons: Dictionary = {}

var debug_mode: bool = false


func _ready() -> void:
	_build_ui()

	if get_viewport() != null:
		get_viewport().size_changed.connect(_on_viewport_size_changed)

	_on_viewport_size_changed()


func _process(delta: float) -> void:
	if banner_timer > 0.0:
		banner_timer -= delta
		if banner_timer <= 0.0 and banner_panel != null:
			banner_panel.visible = false

	if confirmation_timer > 0.0:
		confirmation_timer -= delta
		if confirmation_timer <= 0.0 and confirmation_panel != null:
			confirmation_panel.visible = false


func setup(
	new_game_state: GameState,
	new_miracle_system: MiracleSystem,
	new_resource_manager: SoproResourceManager = null,
	new_villager_manager: SoproVillagerManager = null,
	new_world_memory: SoproWorldMemorySystem = null,
	new_building_manager: SoproBuildingManager = null,
	new_event_system: SoproEventSystem = null,
	new_culture_system: SoproCultureSystem = null
) -> void:
	game_state = new_game_state
	miracle_system = new_miracle_system
	resource_manager = new_resource_manager
	villager_manager = new_villager_manager
	world_memory = new_world_memory
	building_manager = new_building_manager
	event_system = new_event_system
	culture_system = new_culture_system

	if game_state != null:
		game_state.essence_changed.connect(_on_essence_changed)
		game_state.population_changed.connect(_on_population_changed)
		game_state.nature_changed.connect(_on_nature_changed)
		game_state.trust_changed.connect(_on_trust_changed)
		game_state.clock_changed.connect(_on_clock_changed)
		game_state.weather_changed.connect(_on_weather_changed)

	if miracle_system != null:
		miracle_system.active_power_changed.connect(_on_active_power_changed)
		miracle_system.message_changed.connect(show_message)

	if resource_manager != null:
		resource_manager.stored_resources_changed.connect(_on_stored_resources_changed)

	if villager_manager != null:
		villager_manager.population_changed.connect(_on_population_changed)

	if world_memory != null:
		world_memory.memory_changed.connect(_on_memory_changed)

	if building_manager != null:
		building_manager.village_changed.connect(_on_village_changed)

	if event_system != null:
		event_system.event_started.connect(_on_event_started)
		event_system.event_resolved.connect(_on_event_resolved)
		event_system.event_queue_changed.connect(_on_event_queue_changed)
		event_system.event_message.connect(show_message)

	if culture_system != null:
		culture_system.culture_changed.connect(_on_culture_changed)
		culture_system.culture_message.connect(show_message)

	for power_id in power_buttons.keys():
		_connect_power_button(str(power_id))

	if game_state != null:
		_on_essence_changed(game_state.essence, game_state.max_essence)
		_on_population_changed(game_state.population)
		_on_nature_changed(game_state.natural_balance)
		_on_trust_changed(game_state.trust, game_state.fear, game_state.doubt)
		_on_clock_changed(game_state.day, game_state.hour)
		_on_weather_changed(game_state.weather_label)

	if miracle_system != null:
		_on_active_power_changed(miracle_system.active_power_id, miracle_system.get_active_power_label())

	if resource_manager != null:
		_on_stored_resources_changed(resource_manager.get_stored("wood"), resource_manager.get_stored("food"), resource_manager.get_stored("stone"))

	if building_manager != null:
		_on_village_changed(building_manager.get_village_summary())

	if world_memory != null:
		_on_memory_changed(world_memory.get_divine_title(), world_memory.get_latest_memory())

	if culture_system != null:
		_on_culture_changed(culture_system.get_profile())

	if event_system != null:
		_on_event_queue_changed(event_system.get_summary())


func show_message(text: String) -> void:
	message_label.text = text


func show_tutorial(title: String, body: String, step_index: int, total_steps: int, completed: bool) -> void:
	if tutorial_label == null:
		return

	if completed:
		tutorial_label.text = "Tutorial concluído — %s" % body
	else:
		tutorial_label.text = "Tutorial %d/%d — %s: %s" % [step_index, total_steps, title, body]


func show_inspection(title: String, body: String) -> void:
	inspector_title_label.text = title
	inspector_body_label.text = body
	inspector_panel.visible = true


func hide_inspection() -> void:
	inspector_panel.visible = false


## Liga/desliga as linhas técnicas do HUD. Fora do debug o painel esquerdo mostra
## só o essencial e o painel inferior de números fica escondido.
func set_debug_mode(value: bool) -> void:
	debug_mode = value

	if details_box != null:
		details_box.visible = value

	if debug_panel != null:
		debug_panel.visible = value

	if debug_label != null and not value:
		debug_label.text = ""

	# A linha de confiança ganha/perde a dúvida conforme o modo; sem isso ela só
	# mudaria no próximo sinal de trust_changed.
	if game_state != null:
		_on_trust_changed(game_state.trust, game_state.fear, game_state.doubt)

	_on_viewport_size_changed()


func set_debug_info(text: String) -> void:
	if debug_label == null or not debug_mode:
		return

	debug_label.text = text


func show_journal_text(title: String, bbcode_text: String) -> void:
	if journal_overlay == null:
		return

	journal_title_label.text = title
	journal_body.text = bbcode_text
	journal_overlay.visible = true
	journal_body.scroll_to_line(0)
	_on_viewport_size_changed()


func close_journal() -> void:
	if journal_overlay != null:
		journal_overlay.visible = false


func show_culture_banner(title: String, body: String, kind: String = "culture") -> void:
	if banner_panel == null:
		return

	banner_title_label.text = title
	banner_body_label.text = body
	banner_panel.add_theme_stylebox_override("panel", _make_banner_style(kind))
	banner_panel.visible = true
	banner_timer = 5.2
	_on_viewport_size_changed()


func show_confirmation_hint(text: String) -> void:
	if confirmation_panel == null:
		return

	confirmation_label.text = text
	confirmation_panel.visible = true
	confirmation_timer = 2.0
	_on_viewport_size_changed()


func hide_confirmation_hint() -> void:
	if confirmation_panel != null:
		confirmation_panel.visible = false
	confirmation_timer = 0.0


func _build_ui() -> void:
	root = Control.new()
	root.name = "ResponsiveRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_build_status_panel()
	_build_top_panel()
	_build_inspector_panel()
	_build_power_panel()
	_build_debug_panel()
	_build_banner()
	_build_confirmation_hint()
	_build_journal_overlay()


func _build_top_panel() -> void:
	top_panel = PanelContainer.new()
	top_panel.name = "TopPanel"
	top_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.055, 0.075, 0.105, 0.62)))
	root.add_child(top_panel)

	var top_margin := MarginContainer.new()
	top_margin.add_theme_constant_override("margin_left", 10)
	top_margin.add_theme_constant_override("margin_top", 7)
	top_margin.add_theme_constant_override("margin_right", 10)
	top_margin.add_theme_constant_override("margin_bottom", 7)
	top_panel.add_child(top_margin)

	var top_box := VBoxContainer.new()
	top_box.add_theme_constant_override("separation", 2)
	top_margin.add_child(top_box)

	essence_label = _make_label("Essência: 100/120", 16, Color(0.94, 0.88, 0.66, 1.0))
	population_label = _make_label("População: 0", 12, Color(0.82, 0.92, 0.82, 1.0))
	resources_label = _make_label("M 0   A 0   P 0", 12, Color(0.92, 0.84, 0.70, 1.0))
	balance_label = _make_label("Equilíbrio: 0%", 12, Color(0.76, 0.94, 0.76, 1.0))
	trust_label = _make_label("Fé 0%  Temor 0%", 12, Color(0.82, 0.88, 1.0, 1.0))
	clock_weather_label = _make_label("Dia 1 — 06:00 | Céu limpo", 12, Color(0.82, 0.90, 0.96, 1.0))
	event_label = _make_label("Sem evento ativo", 12, Color(1.0, 0.82, 0.56, 1.0))
	power_label = _make_label("Poder: Câmera", 12, Color(0.74, 0.92, 0.94, 1.0))

	top_box.add_child(essence_label)
	top_box.add_child(population_label)
	top_box.add_child(resources_label)
	top_box.add_child(balance_label)
	top_box.add_child(trust_label)
	top_box.add_child(clock_weather_label)
	top_box.add_child(event_label)
	top_box.add_child(power_label)

	# Linhas de leitura longa (aldeia, memória, cultura). Ficam guardadas fora do
	# debug: o texto completo vive no Diário e na tela de Cultura.
	details_box = VBoxContainer.new()
	details_box.add_theme_constant_override("separation", 2)
	details_box.visible = false
	top_box.add_child(details_box)

	village_label = _make_label("Aldeia: 0 prontas | 0 obras | Cap. 0", 11, Color(0.86, 0.86, 0.76, 1.0))
	memory_label = _make_label("O Sopro Silencioso", 11, Color(0.82, 0.76, 0.94, 1.0))
	culture_label = _make_label("Cultura: sem tradição organizada", 11, Color(0.90, 0.80, 0.64, 1.0))

	details_box.add_child(village_label)
	details_box.add_child(memory_label)
	details_box.add_child(culture_label)


func _build_inspector_panel() -> void:
	inspector_panel = PanelContainer.new()
	inspector_panel.name = "InspectorPanel"
	inspector_panel.visible = false
	inspector_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.045, 0.052, 0.074, 0.80)))
	root.add_child(inspector_panel)

	var inspector_margin := MarginContainer.new()
	inspector_margin.add_theme_constant_override("margin_left", 10)
	inspector_margin.add_theme_constant_override("margin_top", 8)
	inspector_margin.add_theme_constant_override("margin_right", 10)
	inspector_margin.add_theme_constant_override("margin_bottom", 8)
	inspector_panel.add_child(inspector_margin)

	var inspector_box := VBoxContainer.new()
	inspector_box.add_theme_constant_override("separation", 5)
	inspector_margin.add_child(inspector_box)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 6)
	inspector_box.add_child(header)

	inspector_title_label = _make_label("Selecionado", 14, Color(0.94, 0.88, 0.68, 1.0))
	inspector_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(inspector_title_label)

	inspector_close_button = Button.new()
	inspector_close_button.text = "×"
	inspector_close_button.custom_minimum_size = Vector2(30.0, 26.0)
	inspector_close_button.add_theme_font_size_override("font_size", 15)
	inspector_close_button.pressed.connect(hide_inspection)
	header.add_child(inspector_close_button)

	inspector_body_label = _make_label("", 12, Color(0.86, 0.90, 0.86, 0.96))
	inspector_body_label.clip_text = false
	inspector_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inspector_body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inspector_box.add_child(inspector_body_label)


## Faixa única com a mensagem atual e a dica de tutorial. Substitui as duas
## linhas longas que antes moravam no painel esquerdo.
func _build_status_panel() -> void:
	status_panel = PanelContainer.new()
	status_panel.name = "StatusPanel"
	status_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.04, 0.05, 0.07, 0.58)))
	root.add_child(status_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 6)
	status_panel.add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	margin.add_child(box)

	message_label = _make_label("O mundo ainda está em silêncio.", 12, Color(0.88, 0.92, 0.88, 0.98))
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tutorial_label = _make_label("Tutorial: observe a ilha e mova a câmera.", 11, Color(0.94, 0.86, 0.62, 0.86))
	tutorial_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	box.add_child(message_label)
	box.add_child(tutorial_label)


func _build_debug_panel() -> void:
	debug_panel = PanelContainer.new()
	debug_panel.name = "DebugPanel"
	debug_panel.visible = false
	debug_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.02, 0.05, 0.04, 0.72)))
	root.add_child(debug_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 9)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_right", 9)
	margin.add_theme_constant_override("margin_bottom", 6)
	debug_panel.add_child(margin)

	debug_label = _make_label("", 11, Color(0.62, 1.0, 0.76, 0.95))
	margin.add_child(debug_label)


func _build_power_panel() -> void:
	bottom_panel = PanelContainer.new()
	bottom_panel.name = "PowerPanel"
	bottom_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.045, 0.055, 0.075, 0.70)))
	root.add_child(bottom_panel)

	var bottom_margin := MarginContainer.new()
	bottom_margin.add_theme_constant_override("margin_left", 8)
	bottom_margin.add_theme_constant_override("margin_top", 6)
	bottom_margin.add_theme_constant_override("margin_right", 8)
	bottom_margin.add_theme_constant_override("margin_bottom", 6)
	bottom_panel.add_child(bottom_margin)

	var bottom_box := VBoxContainer.new()
	bottom_box.add_theme_constant_override("separation", 6)
	bottom_margin.add_child(bottom_box)

	button_grid = GridContainer.new()
	button_grid.columns = 6
	button_grid.add_theme_constant_override("h_separation", 6)
	button_grid.add_theme_constant_override("v_separation", 6)
	bottom_box.add_child(button_grid)

	utility_grid = GridContainer.new()
	utility_grid.columns = 6
	utility_grid.add_theme_constant_override("h_separation", 6)
	utility_grid.add_theme_constant_override("v_separation", 6)
	bottom_box.add_child(utility_grid)

	_add_power_button(button_grid, "camera", "Câmera")
	_add_power_button(button_grid, "raise", "Elevar")
	_add_power_button(button_grid, "lower", "Baixar")
	_add_power_button(button_grid, "smooth", "Suavizar")
	_add_power_button(button_grid, "rain", "Chuva")
	_add_power_button(button_grid, "growth", "Verde")
	_add_power_button(button_grid, "heal", "Cura")
	_add_power_button(button_grid, "build_house", "Casa")
	_add_power_button(button_grid, "build_farm", "Plant.")
	_add_power_button(button_grid, "build_well", "Poço")
	_add_power_button(button_grid, "build_shrine", "Santuário")

	save_button = _make_button("Salvar", true)
	load_button = _make_button("Carregar", true)
	journal_button = _make_button("Diário", true)
	culture_button = _make_button("Cultura", true)
	tutorial_button = _make_button("Ajuda", true)
	debug_event_button = _make_button("Evento", true)

	save_button.icon = ICON_SAVE
	load_button.icon = ICON_LOAD
	journal_button.icon = ICON_JOURNAL
	culture_button.icon = ICON_CULTURE
	tutorial_button.icon = ICON_HELP
	debug_event_button.icon = ICON_EVENT

	for utility_button in [save_button, load_button, journal_button, culture_button, tutorial_button, debug_event_button]:
		utility_button.toggle_mode = false

	utility_grid.add_child(save_button)
	utility_grid.add_child(load_button)
	utility_grid.add_child(journal_button)
	utility_grid.add_child(culture_button)
	utility_grid.add_child(tutorial_button)
	utility_grid.add_child(debug_event_button)

	save_button.pressed.connect(func() -> void: save_requested.emit())
	load_button.pressed.connect(func() -> void: load_requested.emit())
	journal_button.pressed.connect(func() -> void: journal_requested.emit())
	culture_button.pressed.connect(func() -> void: culture_requested.emit())
	tutorial_button.pressed.connect(func() -> void: tutorial_requested.emit())
	debug_event_button.pressed.connect(func() -> void: debug_event_requested.emit())


func _build_banner() -> void:
	banner_panel = PanelContainer.new()
	banner_panel.name = "CultureBanner"
	banner_panel.visible = false
	banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner_panel.add_theme_stylebox_override("panel", _make_banner_style("culture"))
	root.add_child(banner_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_bottom", 10)
	banner_panel.add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	margin.add_child(box)

	banner_title_label = _make_label("Nova tradição", 16, Color(0.96, 0.86, 0.62, 1.0))
	banner_body_label = _make_label("", 12, Color(0.90, 0.92, 0.86, 0.96))
	banner_body_label.clip_text = false
	banner_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Texto quebrado em linhas não informa altura mínima ao painel auto-dimensionado,
	# então o espaço de duas linhas é reservado na mão (uma linha ocupa ~20px).
	banner_body_label.custom_minimum_size = Vector2(0.0, 44.0)

	box.add_child(banner_title_label)
	box.add_child(banner_body_label)


func _build_confirmation_hint() -> void:
	confirmation_panel = PanelContainer.new()
	confirmation_panel.name = "ConfirmationHint"
	confirmation_panel.visible = false
	confirmation_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	confirmation_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.20, 0.065, 0.045, 0.88)))
	root.add_child(confirmation_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 7)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 7)
	confirmation_panel.add_child(margin)

	confirmation_label = _make_label("Toque de novo para confirmar.", 12, Color(1.0, 0.82, 0.62, 1.0))
	confirmation_label.clip_text = false
	confirmation_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	confirmation_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	margin.add_child(confirmation_label)


func _build_journal_overlay() -> void:
	journal_overlay = ColorRect.new()
	journal_overlay.name = "JournalOverlay"
	journal_overlay.visible = false
	journal_overlay.color = Color(0.02, 0.025, 0.035, 0.70)
	journal_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	journal_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(journal_overlay)

	journal_panel = PanelContainer.new()
	journal_panel.name = "JournalPanel"
	journal_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.045, 0.052, 0.074, 0.96)))
	journal_overlay.add_child(journal_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_bottom", 16)
	journal_panel.add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	margin.add_child(box)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	box.add_child(header)

	journal_title_label = _make_label("Diário do Mundo", 20, Color(0.96, 0.86, 0.62, 1.0))
	journal_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(journal_title_label)

	journal_close_button = _make_button("Fechar", true)
	journal_close_button.toggle_mode = false
	journal_close_button.custom_minimum_size = Vector2(92.0, 38.0)
	journal_close_button.pressed.connect(close_journal)
	header.add_child(journal_close_button)

	journal_body = RichTextLabel.new()
	journal_body.name = "JournalText"
	journal_body.bbcode_enabled = true
	journal_body.fit_content = false
	journal_body.scroll_active = true
	journal_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	journal_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	journal_body.add_theme_font_size_override("normal_font_size", 14)
	journal_body.add_theme_font_size_override("bold_font_size", 15)
	journal_body.add_theme_color_override("default_color", Color(0.86, 0.88, 0.82, 1.0))
	box.add_child(journal_body)


func _add_power_button(parent: Control, power_id: String, label: String) -> void:
	var button := _make_button(label)
	button.icon = _get_power_icon(power_id)
	power_buttons[power_id] = button
	parent.add_child(button)


func _get_power_icon(power_id: String):
	match power_id:
		"camera":
			return ICON_CAMERA
		"raise":
			return ICON_RAISE
		"lower":
			return ICON_LOWER
		"smooth":
			return ICON_SMOOTH
		"rain":
			return ICON_RAIN
		"growth":
			return ICON_GROWTH
		"heal":
			return ICON_HEAL
		"build_house":
			return ICON_BUILD_HOUSE
		"build_farm":
			return ICON_BUILD_FARM
		"build_well":
			return ICON_BUILD_WELL
		"build_shrine":
			return ICON_BUILD_SHRINE
		_:
			return null


func _connect_power_button(power_id: String) -> void:
	if miracle_system == null:
		return

	var button := power_buttons.get(power_id, null) as Button
	if button == null:
		return

	if not button.pressed.is_connected(_on_power_button_pressed.bind(power_id)):
		button.pressed.connect(_on_power_button_pressed.bind(power_id))


func _on_power_button_pressed(power_id: String) -> void:
	if miracle_system != null:
		miracle_system.set_power(power_id)


## Rótulos do HUD são de linha única e cortam com reticências. Isso mantém a
## altura dos painéis previsível em qualquer resolução.
func _make_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _make_button(text: String, compact: bool = false) -> Button:
	var button := Button.new()
	button.text = text
	button.toggle_mode = true
	button.custom_minimum_size = Vector2(74.0, 40.0) if not compact else Vector2(70.0, 34.0)
	button.add_theme_font_size_override("font_size", 12)
	button.add_theme_constant_override("icon_max_width", 15)
	return button


func _make_panel_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	style.border_color = Color(0.55, 0.65, 0.62, 0.16)
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	return style


func _make_banner_style(kind: String) -> StyleBoxFlat:
	var color := Color(0.07, 0.075, 0.11, 0.92)
	match kind:
		"warning":
			color = Color(0.18, 0.07, 0.045, 0.94)
		"event":
			color = Color(0.16, 0.095, 0.055, 0.94)
		"memory":
			color = Color(0.075, 0.065, 0.13, 0.94)
		"culture":
			color = Color(0.075, 0.07, 0.12, 0.94)

	var style := _make_panel_style(color)
	style.border_color = Color(0.95, 0.78, 0.46, 0.32)
	return style


func _on_essence_changed(current: float, maximum: float) -> void:
	essence_label.text = "Essência: %d/%d" % [roundi(current), roundi(maximum)]


func _on_population_changed(current: int) -> void:
	var capacity := 0
	if building_manager != null:
		capacity = building_manager.get_population_capacity()

	if capacity > 0:
		population_label.text = "População: %d/%d" % [current, capacity]
	else:
		population_label.text = "População: %d" % current


func _on_village_changed(summary: Dictionary) -> void:
	village_label.text = "Aldeia: %d prontas | %d obras | Cap. %d" % [
		int(summary.get("operational", 0)),
		int(summary.get("construction", 0)),
		int(summary.get("capacity", 0))
	]

	if game_state != null:
		_on_population_changed(game_state.population)


func _on_stored_resources_changed(wood: int, food: int, stone: int) -> void:
	resources_label.text = "Madeira %d   Alimento %d   Pedra %d" % [wood, food, stone]


func _on_nature_changed(balance: float) -> void:
	balance_label.text = "Equilíbrio: %d%%" % roundi(balance)


func _on_trust_changed(trust: float, fear: float, doubt: float) -> void:
	if debug_mode:
		trust_label.text = "Fé %d%%  Temor %d%%  Dúvida %d%%" % [roundi(trust), roundi(fear), roundi(doubt)]
	else:
		trust_label.text = "Fé %d%%  Temor %d%%" % [roundi(trust), roundi(fear)]


func _on_clock_changed(_day: int, _hour: float) -> void:
	if game_state == null:
		return

	clock_weather_label.text = "%s | %s" % [game_state.get_clock_label(), game_state.weather_label]


func _on_weather_changed(_label: String) -> void:
	if game_state == null:
		return

	clock_weather_label.text = "%s | %s" % [game_state.get_clock_label(), game_state.weather_label]


func _on_memory_changed(divine_title: String, latest_memory: String) -> void:
	memory_label.text = "%s — %s" % [divine_title, latest_memory]


func _on_culture_changed(profile: Dictionary) -> void:
	if culture_label == null:
		return

	if profile.is_empty():
		culture_label.text = "Cultura: ainda sem tradição organizada"
		return

	culture_label.text = "Cultura: %s | %s | %s" % [
		str(profile.get("symbol", "Símbolo incerto")),
		str(profile.get("aspect_label", "memória indefinida")),
		str(profile.get("tone_label", "tom indefinido"))
	]


## A descrição completa do evento aparece no banner e no Diário; o HUD guarda
## apenas o título.
func _on_event_started(_event_id: String, title: String, _description: String, severity: int, _coord: Vector2i) -> void:
	if event_label == null:
		return

	event_label.text = "Evento: %s (grav. %d)" % [title, severity]


func _on_event_resolved(_event_id: String, title: String, outcome_text: String) -> void:
	if event_label == null:
		return

	event_label.text = "Evento concluído: %s" % title
	if outcome_text.strip_edges() != "":
		show_message(outcome_text)


func _on_event_queue_changed(summary: Dictionary) -> void:
	if event_label == null:
		return

	var active := int(summary.get("active", 0))
	var pending := int(summary.get("pending", 0))
	var primary := str(summary.get("primary", "Nenhum evento ativo."))
	var time_left := int(summary.get("time_left", 0))

	if active > 0:
		event_label.text = "Evento: %s (%ds)" % [primary, time_left]
	elif pending > 0:
		event_label.text = "Evento: %d encadeado(s) se aproximando" % pending
	else:
		event_label.text = "Sem evento ativo"


func _on_active_power_changed(power_id: String, label: String) -> void:
	power_label.text = "Poder: %s" % label

	for key in power_buttons.keys():
		var button := power_buttons[key] as Button
		if button != null:
			button.button_pressed = key == power_id


func _on_viewport_size_changed() -> void:
	if root == null:
		return

	var viewport_size := get_viewport().get_visible_rect().size
	var margin := PANEL_MARGIN
	var top_width := minf(268.0, viewport_size.x * 0.30)
	var inspector_width := minf(292.0, viewport_size.x * 0.32)

	var button_columns := _get_button_columns(viewport_size.x)
	if button_grid != null:
		button_grid.columns = button_columns

	var utility_columns := _get_utility_columns(viewport_size.x)
	if utility_grid != null:
		utility_grid.columns = utility_columns

	var button_count: int = maxi(power_buttons.size(), 1)
	var utility_count: int = 6
	var rows := int(ceil(float(button_count) / float(button_columns)))
	var utility_rows := int(ceil(float(utility_count) / float(utility_columns)))
	var bottom_height := 18.0 + float(rows) * 46.0 + float(utility_rows) * 40.0
	var bottom_width := minf(float(maxi(button_columns, utility_columns)) * 80.0 + 20.0, viewport_size.x - margin * 2.0)

	# offset_bottom == offset_top faz o Control encolher até a altura mínima do
	# conteúdo: o painel cresce só o necessário e nunca reserva espaço vazio.
	_place_panel(top_panel, margin, margin, top_width, 0.0)

	if inspector_panel != null:
		var inspector_height := minf(256.0, viewport_size.y * 0.46)
		inspector_panel.anchor_left = 1.0
		inspector_panel.anchor_top = 0.0
		inspector_panel.anchor_right = 1.0
		inspector_panel.anchor_bottom = 0.0
		inspector_panel.offset_left = -inspector_width - margin
		inspector_panel.offset_top = margin
		inspector_panel.offset_right = -margin
		inspector_panel.offset_bottom = margin + inspector_height

	bottom_panel.anchor_left = 0.5
	bottom_panel.anchor_top = 1.0
	bottom_panel.anchor_right = 0.5
	bottom_panel.anchor_bottom = 1.0
	bottom_panel.offset_left = -bottom_width * 0.5
	bottom_panel.offset_top = -bottom_height - margin
	bottom_panel.offset_right = bottom_width * 0.5
	bottom_panel.offset_bottom = -margin

	if status_panel != null:
		var status_width := minf(620.0, viewport_size.x - margin * 2.0)
		status_panel.anchor_left = 0.5
		status_panel.anchor_top = 1.0
		status_panel.anchor_right = 0.5
		status_panel.anchor_bottom = 1.0
		status_panel.offset_left = -status_width * 0.5
		status_panel.offset_top = -bottom_height - margin - STATUS_PANEL_HEIGHT - 6.0
		status_panel.offset_right = status_width * 0.5
		status_panel.offset_bottom = -bottom_height - margin - 6.0

	if confirmation_panel != null:
		var confirm_width := minf(520.0, viewport_size.x - margin * 2.0)
		var confirm_bottom := -bottom_height - margin - STATUS_PANEL_HEIGHT - 14.0
		confirmation_panel.anchor_left = 0.5
		confirmation_panel.anchor_top = 1.0
		confirmation_panel.anchor_right = 0.5
		confirmation_panel.anchor_bottom = 1.0
		confirmation_panel.offset_left = -confirm_width * 0.5
		confirmation_panel.offset_top = confirm_bottom - 54.0
		confirmation_panel.offset_right = confirm_width * 0.5
		confirmation_panel.offset_bottom = confirm_bottom

	if debug_panel != null:
		# Fica acima da faixa de status, à esquerda: não cobre a barra de poderes
		# nem o centro do mapa.
		var debug_bottom := -bottom_height - margin - STATUS_PANEL_HEIGHT - 14.0
		debug_panel.anchor_left = 0.0
		debug_panel.anchor_top = 1.0
		debug_panel.anchor_right = 0.0
		debug_panel.anchor_bottom = 1.0
		debug_panel.offset_left = margin
		debug_panel.offset_right = margin + minf(320.0, viewport_size.x * 0.34)
		debug_panel.offset_top = debug_bottom - 108.0
		debug_panel.offset_bottom = debug_bottom

	if banner_panel != null:
		var banner_width := minf(560.0, viewport_size.x - margin * 2.0)
		banner_panel.anchor_left = 0.5
		banner_panel.anchor_top = 0.0
		banner_panel.anchor_right = 0.5
		banner_panel.anchor_bottom = 0.0
		banner_panel.offset_left = -banner_width * 0.5
		banner_panel.offset_top = margin
		banner_panel.offset_right = banner_width * 0.5
		banner_panel.offset_bottom = margin

	if journal_overlay != null:
		journal_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
		journal_overlay.offset_left = 0.0
		journal_overlay.offset_top = 0.0
		journal_overlay.offset_right = 0.0
		journal_overlay.offset_bottom = 0.0

	if journal_panel != null:
		var journal_width := minf(860.0, viewport_size.x - margin * 2.0)
		var journal_height := minf(620.0, viewport_size.y - margin * 2.0)
		journal_panel.anchor_left = 0.5
		journal_panel.anchor_top = 0.5
		journal_panel.anchor_right = 0.5
		journal_panel.anchor_bottom = 0.5
		journal_panel.offset_left = -journal_width * 0.5
		journal_panel.offset_top = -journal_height * 0.5
		journal_panel.offset_right = journal_width * 0.5
		journal_panel.offset_bottom = journal_height * 0.5


func _place_panel(panel: Control, left: float, top: float, width: float, height: float) -> void:
	if panel == null:
		return

	panel.anchor_left = 0.0
	panel.anchor_top = 0.0
	panel.anchor_right = 0.0
	panel.anchor_bottom = 0.0
	panel.offset_left = left
	panel.offset_top = top
	panel.offset_right = left + width
	panel.offset_bottom = top + height


func _get_button_columns(width: float) -> int:
	if width < 760.0:
		return 4

	if width < 980.0:
		return 6

	return 11


func _get_utility_columns(width: float) -> int:
	if width < 760.0:
		return 3

	return 6

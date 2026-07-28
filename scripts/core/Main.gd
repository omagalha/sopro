extends Node2D
class_name SoproMain

@onready var world: SoproWorld = $World
@onready var terrain_view: TerrainView = $World/TerrainView
@onready var water_system: SoproWaterSystem = $World/WaterSystem
@onready var weather_system: SoproWeatherSystem = $World/WeatherSystem
@onready var vegetation_system: SoproVegetationSystem = $World/VegetationSystem
@onready var building_manager: SoproBuildingManager = $World/BuildingManager
@onready var resource_manager: SoproResourceManager = $World/ResourceManager
@onready var villager_manager: SoproVillagerManager = $World/VillagerManager
@onready var world_memory: SoproWorldMemorySystem = $World/WorldMemorySystem
@onready var culture_system: SoproCultureSystem = $World/CultureSystem
@onready var event_system: SoproEventSystem = $World/EventSystem
@onready var visual_feedback: SoproVisualFeedbackSystem = $World/VisualFeedbackSystem
@onready var save_manager: SoproSaveManager = $SaveManager
@onready var tutorial_system: SoproTutorialSystem = $TutorialSystem
@onready var simulation_clock: SoproSimulationClock = $SimulationClock
@onready var day_night_system: SoproDayNightSystem = $DayNightSystem
@onready var camera_controller: SoproCameraController = $Camera2D
@onready var hud: SoproHUD = $HUD

var game_state: GameState = GameState.new()
var terrain_system: TerrainSystem = TerrainSystem.new()
var miracle_system: MiracleSystem = MiracleSystem.new()

var is_mouse_painting: bool = false
var is_mouse_panning: bool = false
var mouse_pan_start: Vector2 = Vector2.ZERO
var mouse_pan_distance: float = 0.0
var click_drag_threshold: float = 12.0

var active_touches: Dictionary = {}
var touch_painting_index: int = -1
var touch_start_positions: Dictionary = {}
var touch_drag_distances: Dictionary = {}
var pinch_last_distance: float = 0.0

var pending_destructive_power_id: String = ""
var pending_destructive_coord: Vector2i = Vector2i(-9999, -9999)
var pending_destructive_until_msec: int = 0
const DESTRUCTIVE_CONFIRMATION_MSEC: int = 1800

## F3 liga o modo debug (grid, coordenada do tile, valores detalhados, estado interno).
var debug_mode: bool = false
## G liga o grid sozinho, sem o resto do debug. O modo debug força o grid ligado,
## mas ao sair dele o grid volta para a escolha feita pelo jogador.
var grid_enabled_by_player: bool = false
var hover_cell: Vector2i = Vector2i(-9999, -9999)
var _debug_refresh_timer: float = 0.0


func _ready() -> void:
	randomize()

	terrain_system.generate_island(Vector2i(44, 44))

	terrain_view.setup(terrain_system)

	if not terrain_view.light_changed.is_connected(_on_world_light_changed):
		terrain_view.light_changed.connect(_on_world_light_changed)
	_on_world_light_changed(terrain_view.get_light_color())

	water_system.setup(terrain_system, terrain_view, game_state)
	weather_system.setup(game_state, terrain_system, terrain_view, water_system)

	resource_manager.setup(terrain_system, terrain_view)
	building_manager.set_resource_manager(resource_manager)
	building_manager.setup(terrain_system, terrain_view, game_state)

	vegetation_system.setup(terrain_system, terrain_view, resource_manager, game_state, weather_system)
	villager_manager.setup(terrain_system, terrain_view, resource_manager, building_manager, game_state)

	world_memory.setup(game_state)
	simulation_clock.setup(game_state)
	day_night_system.setup(simulation_clock, terrain_view)

	event_system.setup(
		game_state,
		terrain_system,
		terrain_view,
		water_system,
		weather_system,
		vegetation_system,
		resource_manager,
		building_manager,
		villager_manager,
		world_memory
	)

	culture_system.setup(
		game_state,
		world_memory,
		villager_manager,
		building_manager,
		resource_manager,
		event_system
	)

	visual_feedback.setup(
		terrain_system,
		terrain_view,
		building_manager,
		culture_system,
		event_system,
		world_memory
	)

	save_manager.setup(self)
	_connect_world_signals()

	miracle_system.setup(
		game_state,
		terrain_system,
		terrain_view,
		water_system,
		weather_system,
		vegetation_system,
		villager_manager,
		world_memory,
		building_manager
	)

	if not miracle_system.power_applied.is_connected(event_system.on_divine_action):
		miracle_system.power_applied.connect(event_system.on_divine_action)

	if not miracle_system.power_applied.is_connected(visual_feedback.on_divine_action):
		miracle_system.power_applied.connect(visual_feedback.on_divine_action)

	hud.setup(game_state, miracle_system, resource_manager, villager_manager, world_memory, building_manager, event_system, culture_system)
	_connect_meta_signals()

	tutorial_system.setup(
		game_state,
		miracle_system,
		resource_manager,
		building_manager,
		villager_manager,
		world_memory,
		event_system,
		save_manager
	)

	camera_controller.make_current()
	camera_controller.position = terrain_view.get_map_center_world()
	camera_controller.zoom = Vector2(0.95, 0.95)

	game_state.set_essence(105.0)
	game_state.adjust_trust(0.0, 0.0, 0.0)
	miracle_system.set_power("camera")

	_apply_view_flags()
	hud.show_message("Etapa 6D: HUD compacto. G alterna o grid, F3 alterna o modo debug.")


func _process(delta: float) -> void:
	hover_cell = _screen_to_cell(get_viewport().get_mouse_position())
	terrain_view.set_hover_cell(hover_cell)

	if not debug_mode:
		return

	_debug_refresh_timer += delta
	if _debug_refresh_timer < 0.25:
		return

	_debug_refresh_timer = 0.0
	hud.set_debug_info(_build_debug_text())


## Clima e noite escurecem o mundo inteiro (chão, habitantes, construções) de uma
## vez só, em vez de tingir apenas o terreno e deixar o resto aceso.
func _on_world_light_changed(color: Color) -> void:
	world.modulate = color


func _apply_view_flags() -> void:
	terrain_view.set_grid_visible(grid_enabled_by_player or debug_mode)
	hud.set_debug_mode(debug_mode)


func _toggle_grid() -> void:
	grid_enabled_by_player = not grid_enabled_by_player
	_apply_view_flags()
	hud.show_message("Grid do terreno: %s." % ("ligado" if terrain_view.debug_show_grid else "desligado"))


func _toggle_render_style() -> void:
	terrain_view.toggle_render_style()
	hud.show_message("Estilo do terreno: %s (T)." % terrain_view.get_render_style_label())


func _toggle_debug_mode() -> void:
	debug_mode = not debug_mode
	_apply_view_flags()

	if debug_mode:
		hud.set_debug_info(_build_debug_text())
		hud.show_message("Modo debug ligado (F3). Grid, coordenadas e valores internos visíveis.")
	else:
		hud.show_message("Modo debug desligado (F3).")


func _build_debug_text() -> String:
	var lines: Array[String] = []
	lines.append("DEBUG F3 | %d FPS | grid %s | estilo %s | %d tiles" % [
		Engine.get_frames_per_second(),
		"on" if terrain_view.debug_show_grid else "off",
		terrain_view.get_render_style_label(),
		terrain_view.last_drawn_tiles
	])

	var cell := terrain_system.get_cell(hover_cell)
	if cell == null:
		lines.append("Tile: fora do mapa")
	else:
		lines.append("Tile %d,%d | %s | alt %d | %s" % [
			hover_cell.x,
			hover_cell.y,
			cell.biome,
			cell.height,
			"terra" if cell.is_land else "água"
		])
		lines.append("água %.2f | fert %.2f | veg %.2f | solo %.2f" % [
			cell.water,
			cell.fertility,
			cell.vegetation,
			cell.soil_health
		])

	lines.append("Ess %.1f | pop %d | equil %.1f | conf %.1f/temor %.1f/dúv %.1f" % [
		game_state.essence,
		villager_manager.get_population(),
		game_state.natural_balance,
		game_state.trust,
		game_state.fear,
		game_state.doubt
	])
	lines.append("Eventos: %d ativos, %d pendentes | poder %s" % [
		event_system.active_events.size(),
		event_system.pending_events.size(),
		miracle_system.active_power_id
	])
	lines.append("Cultura rev %d | memórias %d | clima %s" % [
		int(culture_system.get_profile().get("revision", 0)),
		world_memory.get_record_count(),
		weather_system.weather_id
	])

	return "\n".join(lines)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		_handle_key(event)
	elif event is InputEventMouseButton:
		_handle_mouse_button(event)
	elif event is InputEventMouseMotion:
		_handle_mouse_motion(event)
	elif event is InputEventScreenTouch:
		_handle_screen_touch(event)
	elif event is InputEventScreenDrag:
		_handle_screen_drag(event)
	elif event is InputEventMagnifyGesture:
		camera_controller.zoom_by_factor(event.factor, event.position)
		get_viewport().set_input_as_handled()


func _handle_key(event: InputEventKey) -> void:
	if not event.pressed or event.echo:
		return

	match event.keycode:
		KEY_1:
			miracle_system.set_power("camera")
		KEY_2:
			miracle_system.set_power("raise")
		KEY_3:
			miracle_system.set_power("lower")
		KEY_4:
			miracle_system.set_power("smooth")
		KEY_5:
			miracle_system.set_power("rain")
		KEY_6:
			miracle_system.set_power("growth")
		KEY_7:
			miracle_system.set_power("heal")
		KEY_8:
			miracle_system.set_power("build_house")
		KEY_9:
			miracle_system.set_power("build_farm")
		KEY_0:
			miracle_system.set_power("build_well")
		KEY_Q:
			miracle_system.set_power("build_shrine")
		KEY_C:
			_on_culture_requested()
		KEY_E:
			event_system.debug_force_random_event()
		KEY_S:
			_on_save_requested()
		KEY_L:
			_on_load_requested()
		KEY_J:
			_on_journal_requested()
		KEY_H:
			_on_tutorial_requested()
		KEY_G:
			_toggle_grid()
		KEY_F3:
			_toggle_debug_mode()
		KEY_T:
			_toggle_render_style()
		_:
			return

	get_viewport().set_input_as_handled()


func _handle_mouse_button(event: InputEventMouseButton) -> void:
	if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
		camera_controller.zoom_by_factor(1.10, event.position)
		get_viewport().set_input_as_handled()
		return

	if event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
		camera_controller.zoom_by_factor(0.90, event.position)
		get_viewport().set_input_as_handled()
		return

	if event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if miracle_system.is_camera_mode():
				is_mouse_panning = true
				mouse_pan_start = event.position
				mouse_pan_distance = 0.0
			else:
				_apply_active_power_at_screen(event.position)
				is_mouse_painting = not miracle_system.is_single_use_power()

			get_viewport().set_input_as_handled()
		else:
			if miracle_system.is_camera_mode() and mouse_pan_distance <= click_drag_threshold:
				_select_at_screen(event.position)

			is_mouse_painting = false
			is_mouse_panning = false
			miracle_system.end_stroke()
		return

	if event.button_index == MOUSE_BUTTON_MIDDLE or event.button_index == MOUSE_BUTTON_RIGHT:
		is_mouse_panning = event.pressed
		mouse_pan_distance = click_drag_threshold + 1.0
		get_viewport().set_input_as_handled()


func _handle_mouse_motion(event: InputEventMouseMotion) -> void:
	if is_mouse_painting:
		_apply_active_power_at_screen(event.position)
		get_viewport().set_input_as_handled()
	elif is_mouse_panning:
		mouse_pan_distance += event.relative.length()
		camera_controller.pan_by_screen_delta(event.relative)
		get_viewport().set_input_as_handled()


func _handle_screen_touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		active_touches[event.index] = event.position
		touch_start_positions[event.index] = event.position
		touch_drag_distances[event.index] = 0.0

		if active_touches.size() == 1:
			if miracle_system.is_camera_mode():
				touch_painting_index = -1
			else:
				_apply_active_power_at_screen(event.position)
				if miracle_system.is_single_use_power():
					touch_painting_index = -1
				else:
					touch_painting_index = event.index

		if active_touches.size() >= 2:
			pinch_last_distance = _get_touch_distance()
			touch_painting_index = -1
	else:
		var drag_distance := float(touch_drag_distances.get(event.index, 999.0))

		if miracle_system.is_camera_mode() and active_touches.size() == 1 and drag_distance <= click_drag_threshold:
			_select_at_screen(event.position)

		active_touches.erase(event.index)
		touch_start_positions.erase(event.index)
		touch_drag_distances.erase(event.index)

		if event.index == touch_painting_index:
			touch_painting_index = -1
			miracle_system.end_stroke()

		if active_touches.size() < 2:
			pinch_last_distance = 0.0

	get_viewport().set_input_as_handled()


func _handle_screen_drag(event: InputEventScreenDrag) -> void:
	active_touches[event.index] = event.position
	touch_drag_distances[event.index] = float(touch_drag_distances.get(event.index, 0.0)) + event.relative.length()

	if active_touches.size() >= 2:
		var distance := _get_touch_distance()
		if pinch_last_distance > 0.0 and distance > 0.0:
			camera_controller.zoom_by_factor(distance / pinch_last_distance, _get_touch_center())
		pinch_last_distance = distance
		get_viewport().set_input_as_handled()
		return

	if event.index == touch_painting_index:
		_apply_active_power_at_screen(event.position)
	else:
		camera_controller.pan_by_screen_delta(event.relative)

	get_viewport().set_input_as_handled()


func _apply_active_power_at_screen(screen_position: Vector2) -> void:
	var cell := _screen_to_cell(screen_position)
	terrain_view.set_hover_cell(cell)

	if _requires_destructive_confirmation(cell):
		if not _has_pending_destructive_confirmation(cell):
			_set_destructive_confirmation(cell)
			return
		_clear_destructive_confirmation()

	# O pulso visual vem do sinal power_applied -> VisualFeedbackSystem.on_divine_action,
	# que já dispara exatamente nos mesmos casos de sucesso.
	var applied := miracle_system.apply_at_cell(cell)
	if applied and hud != null:
		hud.hide_confirmation_hint()


func _requires_destructive_confirmation(coord: Vector2i) -> bool:
	if miracle_system == null or terrain_system == null:
		return false

	var power_id := miracle_system.active_power_id
	if power_id != "lower" and power_id != "smooth":
		return false

	if not terrain_system.has_cell(coord):
		return false

	var cell := terrain_system.get_cell(coord)
	if cell == null:
		return false

	if building_manager != null and building_manager.occupied_coords.has(coord):
		return true

	if resource_manager != null and resource_manager.has_node_at_coord(coord):
		return true

	if power_id == "lower":
		if cell.height <= 1:
			return true
		if cell.water >= 1.0:
			return true

	if power_id == "smooth":
		for nearby in terrain_system.get_area_coords(coord, 1, false):
			if building_manager != null and building_manager.occupied_coords.has(nearby):
				return true
			if resource_manager != null and resource_manager.has_node_at_coord(nearby):
				return true

	return false


func _has_pending_destructive_confirmation(coord: Vector2i) -> bool:
	var now := Time.get_ticks_msec()
	return pending_destructive_power_id == miracle_system.active_power_id and pending_destructive_coord == coord and now <= pending_destructive_until_msec


func _set_destructive_confirmation(coord: Vector2i) -> void:
	pending_destructive_power_id = miracle_system.active_power_id
	pending_destructive_coord = coord
	pending_destructive_until_msec = Time.get_ticks_msec() + DESTRUCTIVE_CONFIRMATION_MSEC

	var label := miracle_system.get_active_power_label()
	var warning := "%s pode destruir recursos, destabilizar construções ou causar alagamento. Toque de novo na mesma célula para confirmar." % label

	if hud != null:
		hud.show_confirmation_hint(warning)
		hud.show_message(warning)

	if visual_feedback != null:
		visual_feedback.show_confirmation(coord, warning)


func _clear_destructive_confirmation() -> void:
	pending_destructive_power_id = ""
	pending_destructive_coord = Vector2i(-9999, -9999)
	pending_destructive_until_msec = 0

	if visual_feedback != null:
		visual_feedback.clear_confirmation()

	if hud != null:
		hud.hide_confirmation_hint()


func _select_at_screen(screen_position: Vector2) -> void:
	var world_position := _screen_to_world(screen_position)

	var villager := villager_manager.get_villager_at_world(world_position)
	if villager != null:
		hud.show_inspection(villager.get_inspection_title(), villager.get_inspection_text())
		hud.show_message("Você observa %s por um instante." % villager.villager_name)
		return

	var building := building_manager.get_building_at_world(world_position)
	if building != null:
		hud.show_inspection(building.get_inspection_title(), building.get_inspection_text())
		hud.show_message("A aldeia se organiza ao redor de %s." % building.display_name.to_lower())
		return

	var resource_node := resource_manager.get_resource_node_at_world(world_position)
	if resource_node != null:
		hud.show_inspection(resource_node.get_inspection_title(), resource_node.get_inspection_text())
		hud.show_message("Este recurso pode sustentar a aldeia por mais algum tempo.")
		return

	var event_marker := event_system.get_event_marker_at_world(world_position)
	if event_marker != null:
		hud.show_inspection(event_marker.get_inspection_title(), event_marker.get_inspection_text())
		hud.show_message("Este acontecimento pode mudar a história da aldeia.")
		return

	var cell := terrain_view.world_to_cell(world_position)
	if terrain_system.has_cell(cell):
		hud.show_inspection("Terreno %s" % str(cell), terrain_system.get_cell_description(cell))
		hud.show_message("A terra guarda água, fertilidade e memória de cada intervenção.")
	else:
		hud.hide_inspection()


func _connect_world_signals() -> void:
	if not building_manager.building_finished.is_connected(_on_building_finished):
		building_manager.building_finished.connect(_on_building_finished)

	if not building_manager.farm_harvested.is_connected(_on_farm_harvested):
		building_manager.farm_harvested.connect(_on_farm_harvested)

	if not building_manager.well_used.is_connected(_on_well_used):
		building_manager.well_used.connect(_on_well_used)

	if not building_manager.ritual_completed.is_connected(_on_ritual_completed):
		building_manager.ritual_completed.connect(_on_ritual_completed)

	if not villager_manager.villager_arrived.is_connected(_on_villager_arrived):
		villager_manager.villager_arrived.connect(_on_villager_arrived)


func _on_building_finished(building: SoproBuilding) -> void:
	var memory_type := "build"
	match building.building_type:
		"farm":
			memory_type = "farm"
		"well":
			memory_type = "well"
		"shrine":
			memory_type = "shrine"

	world_memory.record_village_event(memory_type, building.coord, "%s ficou pronto e mudou a rotina da aldeia." % building.display_name)
	hud.show_message("%s ficou pronto. A aldeia se lembra desse dia." % building.display_name)


func _on_farm_harvested(building: SoproBuilding, amount: int) -> void:
	world_memory.record_village_event("farm", building.coord, "Uma colheita rendeu %d de alimento." % amount)
	hud.show_message("Colheita: +%d alimento em %s." % [amount, building.display_name])


func _on_well_used(building: SoproBuilding, affected_cells: int) -> void:
	world_memory.record_village_event("well", building.coord, "O poço levou água a %d pedaços de terra." % affected_cells)
	hud.show_message("O poço refrescou a terra ao redor.")


func _on_ritual_completed(building: SoproBuilding, essence_gained: float, villager_name: String) -> void:
	world_memory.record_village_event("ritual", building.coord, "%s conduziu um ritual no santuário." % villager_name)
	hud.show_message("Ritual concluído: +%d Essência." % roundi(essence_gained))


func _on_villager_arrived(villager: SoproVillager, reason: String) -> void:
	world_memory.record_village_event("build", villager.coord, "%s chegou à aldeia: %s." % [villager.villager_name, reason])
	hud.show_message("%s chegou à aldeia." % villager.villager_name)



func collect_save_data() -> Dictionary:
	return {
		"project": "SOPRO: O Mundo Recorda",
		"stage": "Etapa 6C",
		"game_state": game_state.to_save_data(),
		"clock": simulation_clock.to_save_data(),
		"terrain": terrain_system.to_save_data(),
		"water": water_system.to_save_data(),
		"weather": weather_system.to_save_data(),
		"vegetation": vegetation_system.to_save_data(),
		"resources": resource_manager.to_save_data(),
		"buildings": building_manager.to_save_data(),
		"villagers": villager_manager.to_save_data(),
		"world_memory": world_memory.to_save_data(),
		"culture": culture_system.to_save_data(),
		"events": event_system.to_save_data(),
		"miracles": miracle_system.to_save_data(),
		"tutorial": tutorial_system.to_save_data(),
		"camera": {
			"position": {"x": camera_controller.position.x, "y": camera_controller.position.y},
			"zoom": camera_controller.zoom.x
		},
		"ui_state": {
			"journal_format": "bbcode_v1",
			"destructive_confirmation": true,
			"debug_mode": debug_mode,
			"grid_enabled": grid_enabled_by_player,
			"render_style": int(terrain_view.render_style)
		},
		"asset_state": {
			"lote6_integrated": true,
			"terrain_sprites": true,
			"building_sprites": true,
			"resource_sprites": true,
			"villager_sprites": true,
			"ui_icons": true,
			"audio_copied_not_wired": true
		}
	}


func load_save_data(data: Dictionary) -> Dictionary:
	if data.is_empty():
		return {
			"success": false,
			"message": "O arquivo de save está vazio."
		}

	var game_state_data: Dictionary = data.get("game_state", {})
	var clock_data: Dictionary = data.get("clock", {})
	var terrain_data: Dictionary = data.get("terrain", {})
	var weather_data: Dictionary = data.get("weather", {})
	var water_data: Dictionary = data.get("water", {})
	var vegetation_data: Dictionary = data.get("vegetation", {})
	var resources_data: Dictionary = data.get("resources", {})
	var buildings_data: Dictionary = data.get("buildings", {})
	var villagers_data: Dictionary = data.get("villagers", {})
	var world_memory_data: Dictionary = data.get("world_memory", {})
	var culture_data: Dictionary = data.get("culture", {})
	var events_data: Dictionary = data.get("events", {})
	var miracles_data: Dictionary = data.get("miracles", {})
	var tutorial_data: Dictionary = data.get("tutorial", {})

	game_state.load_save_data(game_state_data)
	simulation_clock.load_save_data(clock_data)

	terrain_system.load_save_data(terrain_data)
	weather_system.load_save_data(weather_data)
	water_system.load_save_data(water_data)
	vegetation_system.load_save_data(vegetation_data)

	resource_manager.load_save_data(resources_data)
	building_manager.load_save_data(buildings_data)
	villager_manager.load_save_data(villagers_data)

	world_memory.load_save_data(world_memory_data)
	event_system.load_save_data(events_data)
	culture_system.load_save_data(culture_data)
	miracle_system.load_save_data(miracles_data)
	tutorial_system.load_save_data(tutorial_data)

	var camera_data: Dictionary = data.get("camera", {})
	var position_data: Dictionary = camera_data.get("position", {"x": camera_controller.position.x, "y": camera_controller.position.y})
	camera_controller.position = Vector2(float(position_data.get("x", camera_controller.position.x)), float(position_data.get("y", camera_controller.position.y)))
	var zoom_value := clampf(float(camera_data.get("zoom", camera_controller.zoom.x)), camera_controller.min_zoom, camera_controller.max_zoom)
	camera_controller.zoom = Vector2(zoom_value, zoom_value)

	# Saves antigos não têm ui_state.debug_mode/grid_enabled: mantêm os valores atuais.
	var ui_state: Dictionary = data.get("ui_state", {})
	debug_mode = bool(ui_state.get("debug_mode", debug_mode))
	grid_enabled_by_player = bool(ui_state.get("grid_enabled", grid_enabled_by_player))
	terrain_view.set_render_style(int(ui_state.get("render_style", int(terrain_view.render_style))) as TerrainView.RenderStyle)
	_apply_view_flags()

	terrain_view.queue_redraw()

	return {
		"success": true,
		"message": "Mundo carregado: Dia %d, %d habitantes, %d memórias." % [
			game_state.day,
			villager_manager.get_population(),
			world_memory.get_record_count()
		]
	}


func _connect_meta_signals() -> void:
	if not hud.save_requested.is_connected(_on_save_requested):
		hud.save_requested.connect(_on_save_requested)

	if not hud.load_requested.is_connected(_on_load_requested):
		hud.load_requested.connect(_on_load_requested)

	if not hud.journal_requested.is_connected(_on_journal_requested):
		hud.journal_requested.connect(_on_journal_requested)

	if not hud.culture_requested.is_connected(_on_culture_requested):
		hud.culture_requested.connect(_on_culture_requested)

	if not hud.tutorial_requested.is_connected(_on_tutorial_requested):
		hud.tutorial_requested.connect(_on_tutorial_requested)

	if not hud.debug_event_requested.is_connected(_on_debug_event_requested):
		hud.debug_event_requested.connect(_on_debug_event_requested)

	if not save_manager.save_completed.is_connected(_on_save_completed):
		save_manager.save_completed.connect(_on_save_completed)

	if not save_manager.save_failed.is_connected(_on_save_failed):
		save_manager.save_failed.connect(_on_save_failed)

	if not save_manager.load_completed.is_connected(_on_load_completed):
		save_manager.load_completed.connect(_on_load_completed)

	if not save_manager.load_failed.is_connected(_on_load_failed):
		save_manager.load_failed.connect(_on_load_failed)

	if not tutorial_system.tutorial_message.is_connected(hud.show_tutorial):
		tutorial_system.tutorial_message.connect(hud.show_tutorial)

	if visual_feedback != null and not visual_feedback.banner_requested.is_connected(hud.show_culture_banner):
		visual_feedback.banner_requested.connect(hud.show_culture_banner)


func _on_save_requested() -> void:
	save_manager.save_game()


func _on_load_requested() -> void:
	save_manager.load_game()


func _on_journal_requested() -> void:
	hud.show_journal_text("Diário do Mundo", _build_world_journal_bbcode())
	tutorial_system.mark_journal_opened()


func _on_culture_requested() -> void:
	if culture_system == null:
		hud.show_message("A cultura ainda não despertou.")
		return

	hud.show_journal_text("Cultura Viva", _build_culture_bbcode())
	hud.show_message("Você observa como a aldeia interpreta o Sopro.")
	if tutorial_system != null:
		tutorial_system.mark_culture_opened()



func _build_world_journal_bbcode() -> String:
	var text := "[center][font_size=22][b]DIÁRIO DO MUNDO[/b][/font_size][/center]\n"
	text += "[center]%s[/center]\n\n" % _bb(world_memory.get_divine_title())

	text += "[b]Estado atual[/b]\n"
	text += "• %s\n" % _bb(game_state.get_clock_label())
	text += "• Clima: %s\n" % _bb(game_state.weather_label)
	text += "• População: %d/%d\n" % [villager_manager.get_population(), building_manager.get_population_capacity()]
	text += "• Recursos: madeira %d, alimento %d, pedra %d\n" % [
		resource_manager.get_stored("wood"),
		resource_manager.get_stored("food"),
		resource_manager.get_stored("stone")
	]
	text += "• Eventos: %d ativo(s), %d pendente(s)\n\n" % [
		event_system.active_events.size(),
		event_system.pending_events.size()
	]

	text += "[b]Última memória[/b]\n%s\n\n" % _bb(world_memory.get_latest_memory())

	text += "[b]Memórias recentes[/b]\n"
	var records := world_memory.get_recent_records(10)
	if records.is_empty():
		text += "• O mundo ainda guarda poucas lembranças.\n"
	else:
		for record in records:
			var coord: Vector2i = record.get("coord", Vector2i.ZERO)
			text += "• Dia %d, %02d:00 — %s [cell %d,%d]\n" % [
				int(record.get("day", 1)),
				int(record.get("hour", 0.0)),
				_bb(str(record.get("description", "Uma memória sem nome."))),
				coord.x,
				coord.y
			]

	text += "\n[b]Cadeias de eventos[/b]\n"
	if event_system != null:
		text += _bb(event_system.get_timeline_text(14)).replace("\n", "\n")
	else:
		text += "Nenhum sistema de eventos ativo.\n"

	if culture_system != null:
		var profile := culture_system.get_profile()
		text += "\n[b]Leitura cultural[/b]\n"
		text += "• Símbolo: %s %s\n" % [_bb(str(profile.get("symbol_glyph", "◌"))), _bb(str(profile.get("symbol", "indefinido")))]
		text += "• Aspecto: %s\n" % _bb(str(profile.get("aspect_label", "indefinido")))
		text += "• Tom: %s\n" % _bb(str(profile.get("tone_label", "indefinido")))
		text += "• Ensinamento: %s\n" % _bb(str(profile.get("teaching", "A aldeia ainda procura palavras.")))

	text += "\n[i]O jogo continua mesmo após tragédias. O diário não é placar de vitória; é a prova de que o mundo recorda.[/i]"
	return text


func _build_culture_bbcode() -> String:
	if culture_system == null:
		return "[b]Cultura Viva[/b]\nA aldeia ainda não possui tradição organizada."

	var profile := culture_system.get_profile()
	if profile.is_empty():
		return "[b]Cultura Viva[/b]\nA aldeia ainda não possui tradição organizada."

	var text := "[center][font_size=22][b]CULTURA VIVA[/b][/font_size][/center]\n"
	text += "[center]%s[/center]\n\n" % _bb(str(profile.get("divine_title", "O Sopro Silencioso")))

	text += "[b]Identidade[/b]\n"
	text += "• Aspecto dominante: %s\n" % _bb(str(profile.get("aspect_label", "indefinido")))
	text += "• Tom cultural: %s\n" % _bb(str(profile.get("tone_label", "indefinido")))
	text += "• Símbolo: %s %s\n" % [
		_bb(str(profile.get("symbol_glyph", "◌"))),
		_bb(str(profile.get("symbol", "Símbolo sem nome")))
	]
	text += "• Ritual principal: %s\n" % _bb(str(profile.get("ritual_name", "Rito sem nome")))
	text += "• Dia lembrado: %s\n\n" % _bb(str(profile.get("holiday_name", "Nenhum feriado formado")))

	text += "[b]Doutrina[/b]\n%s\n\n" % _bb(str(profile.get("doctrine", "Ainda não há doutrina.")))
	text += "[b]Ensinamento repetido[/b]\n“%s”\n\n" % _bb(str(profile.get("teaching", "O mundo recorda aquilo que fazemos.")))
	text += "[b]Tabu[/b]\n%s\n\n" % _bb(str(profile.get("taboo", "Nenhum tabu forte.")))
	text += "[b]Dependência do milagre[/b]\n%d%%\n\n" % roundi(float(profile.get("dependency", 0.0)) * 100.0)

	text += "[b]Grupos de crença[/b]\n"
	text += _bb(_format_culture_factions_for_bbcode(profile.get("factions", {}))).replace("\n", "\n")

	text += "\n[b]Histórico cultural[/b]\n"
	var culture_history: Array = culture_system.culture_history
	if culture_history.is_empty():
		text += "• Nenhuma virada cultural registrada.\n"
	else:
		var start := maxi(0, culture_history.size() - 10)
		for i in range(start, culture_history.size()):
			var entry: Dictionary = culture_history[i]
			text += "• Dia %d — %s\n" % [
				int(entry.get("day", 1)),
				_bb(str(entry.get("text", "A cultura mudou.")))
			]

	text += "\n[i]Os símbolos visíveis sobre poços, plantações, depósito e santuário mudam conforme esta cultura.[/i]"
	return text


func _format_culture_factions_for_bbcode(factions: Dictionary) -> String:
	if factions.is_empty():
		return "• A aldeia ainda não se dividiu em grupos de crença.\n"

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
		text += "• %s: %d habitante(s), %d%%\n" % [
			str(labels.get(group_id, group_id)),
			count,
			percent
		]

	if text.strip_edges() == "":
		text = "• Nenhum grupo ganhou força ainda.\n"

	return text


func _bb(value: String) -> String:
	return value.replace("[", "［").replace("]", "］")

func _on_tutorial_requested() -> void:
	tutorial_system.repeat_current_step()


func _on_debug_event_requested() -> void:
	event_system.debug_force_random_event()


func _on_save_completed(_path: String, summary: String) -> void:
	hud.show_message("Mundo salvo. %s" % summary)


func _on_save_failed(reason: String) -> void:
	hud.show_message("Falha ao salvar: %s" % reason)


func _on_load_completed(_path: String, summary: String) -> void:
	hud.show_message(summary)


func _on_load_failed(reason: String) -> void:
	hud.show_message("Falha ao carregar: %s" % reason)


func _screen_to_cell(screen_position: Vector2) -> Vector2i:
	return terrain_view.world_to_cell(_screen_to_world(screen_position))


func _screen_to_world(screen_position: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform().affine_inverse() * screen_position


func _get_touch_distance() -> float:
	var keys := active_touches.keys()
	if keys.size() < 2:
		return 0.0

	var first_position: Vector2 = active_touches[keys[0]]
	var second_position: Vector2 = active_touches[keys[1]]
	return first_position.distance_to(second_position)


func _get_touch_center() -> Vector2:
	var keys := active_touches.keys()
	if keys.size() < 2:
		return get_viewport().get_visible_rect().size * 0.5

	var first_position: Vector2 = active_touches[keys[0]]
	var second_position: Vector2 = active_touches[keys[1]]
	return (first_position + second_position) * 0.5

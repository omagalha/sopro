extends Node2D
class_name SoproVisualFeedbackSystem

signal banner_requested(title: String, body: String, kind: String)

var terrain: TerrainSystem
var terrain_view: TerrainView
var building_manager: SoproBuildingManager
var culture_system: SoproCultureSystem
var event_system: SoproEventSystem
var world_memory: SoproWorldMemorySystem

var pulses: Array[Dictionary] = []
var confirmation_coord: Vector2i = Vector2i(-9999, -9999)
var confirmation_timer: float = 0.0
var confirmation_text: String = ""

var culture_profile: Dictionary = {}
var visual_rules: Dictionary = {}
var last_culture_revision_seen: int = -1
var idle_timer: float = 0.0


func setup(
	new_terrain: TerrainSystem,
	new_terrain_view: TerrainView,
	new_building_manager: SoproBuildingManager = null,
	new_culture_system: SoproCultureSystem = null,
	new_event_system: SoproEventSystem = null,
	new_world_memory: SoproWorldMemorySystem = null
) -> void:
	terrain = new_terrain
	terrain_view = new_terrain_view
	building_manager = new_building_manager
	culture_system = new_culture_system
	event_system = new_event_system
	world_memory = new_world_memory

	z_as_relative = false
	z_index = 55
	visual_rules = DataLoader.load_json_file("res://data/culture/visual_traditions.json", _fallback_visual_rules())

	if culture_system != null:
		if not culture_system.culture_changed.is_connected(_on_culture_changed):
			culture_system.culture_changed.connect(_on_culture_changed)
		culture_profile = culture_system.get_profile()
		last_culture_revision_seen = int(culture_profile.get("revision", 0))

	if event_system != null:
		if not event_system.event_started.is_connected(_on_event_started):
			event_system.event_started.connect(_on_event_started)
		if not event_system.event_resolved.is_connected(_on_event_resolved):
			event_system.event_resolved.connect(_on_event_resolved)

	if world_memory != null and not world_memory.memory_changed.is_connected(_on_memory_changed):
		world_memory.memory_changed.connect(_on_memory_changed)

	queue_redraw()


func _process(delta: float) -> void:
	var needs_redraw := false

	for i in range(pulses.size() - 1, -1, -1):
		var pulse: Dictionary = pulses[i]
		pulse["life"] = float(pulse.get("life", 0.0)) - delta
		if float(pulse.get("life", 0.0)) <= 0.0:
			pulses.remove_at(i)
		else:
			pulses[i] = pulse
		needs_redraw = true

	if confirmation_timer > 0.0:
		confirmation_timer -= delta
		if confirmation_timer <= 0.0:
			confirmation_coord = Vector2i(-9999, -9999)
			confirmation_text = ""
		needs_redraw = true

	idle_timer += delta
	if idle_timer >= 0.75:
		idle_timer = 0.0
		needs_redraw = true

	if needs_redraw:
		queue_redraw()


func _draw() -> void:
	if terrain_view == null:
		return

	_draw_cultural_marks()
	_draw_confirmation()
	_draw_pulses()


func pulse_cell(coord: Vector2i, kind: String = "neutral", intensity: float = 1.0, compact: bool = false) -> void:
	if terrain == null or not terrain.has_cell(coord):
		return

	var duration := _get_pulse_duration(kind)

	pulses.append({
		"coord": coord,
		"kind": kind,
		"life": duration,
		"duration": duration,
		"intensity": clampf(intensity, 0.4, 2.0),
		"seed": randi() % 4096,
		"compact": compact
	})

	if pulses.size() > 48:
		pulses.pop_front()

	queue_redraw()


func pulse_area(center_coord: Vector2i, radius: int, kind: String = "neutral") -> void:
	if terrain == null:
		return

	# Pulsos de área são ambientais (cultura, memória). Vão em modo compacto para
	# não empilhar dezenas de efeitos completos sobre a aldeia.
	for coord in terrain.get_area_coords(center_coord, radius, true):
		if randi() % 3 == 0:
			pulse_cell(coord, kind, 0.65, true)


func show_confirmation(coord: Vector2i, text: String) -> void:
	confirmation_coord = coord
	confirmation_text = text
	confirmation_timer = 1.8
	pulse_cell(coord, "warning", 1.3)
	banner_requested.emit("Confirme a mudança", text, "warning")
	queue_redraw()


func clear_confirmation() -> void:
	confirmation_timer = 0.0
	confirmation_coord = Vector2i(-9999, -9999)
	confirmation_text = ""
	queue_redraw()


func on_divine_action(power_id: String, memory_type: String, coord: Vector2i) -> void:
	var kind := "neutral"
	match memory_type:
		"rain":
			kind = "water"
		"growth":
			kind = "green"
		"heal":
			kind = "healing"
		"terrain":
			kind = "earth"
		_:
			kind = power_id

	pulse_cell(coord, kind, 1.1)


func _on_culture_changed(profile: Dictionary) -> void:
	culture_profile = profile.duplicate(true)

	var revision := int(culture_profile.get("revision", 0))
	if revision > 0 and revision != last_culture_revision_seen:
		last_culture_revision_seen = revision
		var title := "%s %s" % [
			str(culture_profile.get("symbol_glyph", "◌")),
			str(culture_profile.get("symbol", "Nova tradição"))
		]
		var body := "%s\n%s" % [
			str(culture_profile.get("tone_label", "tom incerto")).capitalize(),
			str(culture_profile.get("doctrine", "A aldeia encontrou um novo ensinamento."))
		]
		banner_requested.emit(title, body, "culture")

		var center := Vector2i.ZERO
		if building_manager != null:
			center = building_manager.get_storage_coord()
		pulse_area(center, 4, str(culture_profile.get("aspect", "ritual")))

	queue_redraw()


func _on_event_started(_event_id: String, title: String, description: String, severity: int, coord: Vector2i) -> void:
	pulse_cell(coord, "event", clampf(float(severity) / 2.0, 0.8, 2.0))
	banner_requested.emit(title, description, "event")


func _on_event_resolved(_event_id: String, title: String, outcome_text: String) -> void:
	if outcome_text.strip_edges() != "":
		banner_requested.emit("Evento concluído: %s" % title, outcome_text, "memory")


func _on_memory_changed(_divine_title: String, latest_memory: String) -> void:
	if latest_memory.strip_edges() == "":
		return

	var center := Vector2i.ZERO
	if building_manager != null:
		center = building_manager.get_storage_coord()
	if center != Vector2i.ZERO and randi() % 4 == 0:
		pulse_cell(center, "memory", 0.75)


func _get_pulse_duration(kind: String) -> float:
	match kind:
		"rain", "water":
			return 1.45
		"heal", "healing":
			return 1.25
		"growth", "green":
			return 1.30
		"earth", "terrain", "raise", "lower", "smooth":
			return 1.05
		_:
			return 1.15


func _draw_pulses() -> void:
	for pulse in pulses:
		var coord: Vector2i = pulse.get("coord", Vector2i.ZERO)
		if terrain == null or not terrain.has_cell(coord):
			continue

		var duration := maxf(float(pulse.get("duration", 1.0)), 0.01)
		var life := clampf(float(pulse.get("life", 0.0)), 0.0, duration)
		var progress := 1.0 - life / duration
		var intensity := float(pulse.get("intensity", 1.0))
		var kind := str(pulse.get("kind", "neutral"))
		var pulse_seed := int(pulse.get("seed", 0))
		var color := _kind_color(kind)
		color.a = clampf((1.0 - progress) * 0.82, 0.0, 0.82)

		var center: Vector2 = terrain_view.cell_to_world(coord, true)

		if bool(pulse.get("compact", false)):
			_draw_generic_effect(center, color, progress, intensity * 0.5)
			continue

		match kind:
			"rain", "water":
				_draw_rain_effect(center, color, progress, intensity, pulse_seed)
			"heal", "healing":
				_draw_heal_effect(center, color, progress, intensity)
			"growth", "green":
				_draw_growth_effect(center, color, progress, intensity, pulse_seed)
			"earth", "terrain", "raise", "lower", "smooth":
				_draw_earth_effect(center, color, progress, intensity, pulse_seed)
			_:
				_draw_generic_effect(center, color, progress, intensity)


func _draw_generic_effect(center: Vector2, color: Color, progress: float, intensity: float) -> void:
	var radius := lerpf(18.0, 54.0 + 12.0 * intensity, progress)
	draw_arc(center, radius, 0.0, TAU, 42, color, 2.4, true)
	draw_circle(center, 3.5 + 4.5 * (1.0 - progress), Color(color.r, color.g, color.b, color.a * 0.55))


## Chuva: fios verticais claros caindo sobre o tile e uma ondulação rasa no chão.
func _draw_rain_effect(center: Vector2, color: Color, progress: float, intensity: float, pulse_seed: int) -> void:
	var drop_count := 7 + int(intensity * 3.0)

	for i in range(drop_count):
		var spread := _pseudo_random(pulse_seed, i) * 2.0 - 1.0
		var stagger := _pseudo_random(pulse_seed, i + 64)
		var fall := fmod(progress * 1.7 + stagger, 1.0)

		var drop_x := center.x + spread * 34.0
		var drop_y := center.y - 58.0 + fall * 62.0
		var drop_alpha := color.a * (1.0 - fall) * 0.95

		draw_line(
			Vector2(drop_x, drop_y),
			Vector2(drop_x + 1.4, drop_y + 11.0),
			Color(0.62, 0.86, 1.0, drop_alpha),
			1.8,
			true
		)

	var ripple := lerpf(6.0, 40.0 + 10.0 * intensity, progress)
	draw_arc(center, ripple, 0.0, TAU, 28, Color(0.55, 0.82, 1.0, color.a * 0.55), 2.0, true)
	draw_arc(center + Vector2(0.0, 2.0), ripple * 0.55, 0.0, TAU, 22, Color(0.72, 0.92, 1.0, color.a * 0.35), 1.6, true)


## Cura: pulso claro e suave, sem partículas, para diferenciar dos outros poderes.
func _draw_heal_effect(center: Vector2, color: Color, progress: float, intensity: float) -> void:
	var glow_radius := lerpf(4.0, 34.0 + 8.0 * intensity, progress)
	draw_circle(center, glow_radius, Color(color.r, color.g, color.b, color.a * 0.22))
	draw_circle(center, glow_radius * 0.45, Color(1.0, 0.98, 1.0, color.a * 0.30))

	for ring in range(3):
		var offset := float(ring) * 0.22
		var ring_progress := clampf(progress + offset, 0.0, 1.0)
		var radius := lerpf(8.0, 58.0 + 12.0 * intensity, ring_progress)
		var alpha := color.a * (1.0 - ring_progress) * 0.8
		draw_arc(center, radius, 0.0, TAU, 36, Color(color.r, color.g, color.b, alpha), 2.0, true)


## Crescimento: brotos subindo e um brilho verde discreto rente ao chão.
func _draw_growth_effect(center: Vector2, color: Color, progress: float, intensity: float, pulse_seed: int) -> void:
	draw_arc(center, lerpf(10.0, 40.0 + 8.0 * intensity, progress), 0.0, TAU, 30, Color(color.r, color.g, color.b, color.a * 0.45), 2.0, true)

	var sprout_count := 7 + int(intensity * 2.0)

	for i in range(sprout_count):
		var angle := _pseudo_random(pulse_seed, i) * TAU
		var distance := 8.0 + _pseudo_random(pulse_seed, i + 32) * 24.0
		var rise := progress * (16.0 + _pseudo_random(pulse_seed, i + 96) * 16.0)
		var origin := center + Vector2(cos(angle) * distance, sin(angle) * distance * 0.5)
		var alpha := color.a * (1.0 - progress) * 0.9

		draw_line(
			origin,
			origin - Vector2(0.0, rise),
			Color(color.r, color.g, color.b, alpha),
			1.6,
			true
		)
		draw_circle(origin - Vector2(0.0, rise), 1.6, Color(0.72, 1.0, 0.70, alpha))


## Terreno: anel de impacto no tile e poeira sendo jogada para os lados.
func _draw_earth_effect(center: Vector2, color: Color, progress: float, intensity: float, pulse_seed: int) -> void:
	var ring := lerpf(8.0, 44.0 + 12.0 * intensity, progress)
	draw_arc(center, ring, 0.0, TAU, 30, Color(color.r, color.g, color.b, color.a), 2.8, true)
	draw_arc(center + Vector2(0.0, 3.0), ring * 0.6, 0.0, TAU, 24, Color(color.r, color.g, color.b, color.a * 0.4), 1.8, true)

	var dust_count := 9 + int(intensity * 3.0)

	for i in range(dust_count):
		var angle := _pseudo_random(pulse_seed, i) * TAU
		var reach := (12.0 + _pseudo_random(pulse_seed, i + 48) * 30.0) * progress
		var lift := sin(progress * PI) * (8.0 + _pseudo_random(pulse_seed, i + 128) * 10.0)
		var dust := center + Vector2(cos(angle) * reach, sin(angle) * reach * 0.5 - lift)

		draw_circle(dust, 1.4 + (1.0 - progress) * 1.6, Color(color.r, color.g, color.b, color.a * (1.0 - progress) * 0.8))


## Ruído determinístico barato: a mesma semente sempre gera a mesma partícula,
## então o efeito não treme entre um quadro e outro.
func _pseudo_random(pulse_seed: int, index: int) -> float:
	var value := sin(float(pulse_seed) * 0.731 + float(index) * 12.9898) * 43758.5453
	return value - floor(value)


func _draw_confirmation() -> void:
	if confirmation_timer <= 0.0:
		return

	if terrain == null or not terrain.has_cell(confirmation_coord):
		return

	var center := terrain_view.cell_to_world(confirmation_coord, true)
	var alpha := clampf(confirmation_timer / 1.8, 0.0, 1.0)
	var color := Color(1.0, 0.42, 0.22, 0.70 * alpha)
	var points := PackedVector2Array([
		center + Vector2(0.0, -24.0),
		center + Vector2(30.0, 0.0),
		center + Vector2(0.0, 24.0),
		center + Vector2(-30.0, 0.0),
		center + Vector2(0.0, -24.0)
	])

	draw_polyline(points, color, 3.0, true)
	draw_line(center + Vector2(-12.0, -12.0), center + Vector2(12.0, 12.0), color, 2.2, true)
	draw_line(center + Vector2(12.0, -12.0), center + Vector2(-12.0, 12.0), color, 2.2, true)


func _draw_cultural_marks() -> void:
	if culture_profile.is_empty() or building_manager == null:
		return

	var aspect := str(culture_profile.get("aspect", "shelter"))
	var tone := str(culture_profile.get("tone", "equilibrio"))
	var color := _kind_color(aspect)
	var pulse := 0.78 + sin(Time.get_ticks_msec() / 1000.0 * 2.0) * 0.10

	var max_marks := int(visual_rules.get("settings", {}).get("max_tradition_marks", 10))
	var drawn := 0
	for building in building_manager.buildings:
		if not is_instance_valid(building):
			continue

		if not building.is_operational():
			continue

		if building.building_type == "storage" or building.building_type == "shrine" or building.building_type == "well" or building.building_type == "farm":
			var center := terrain_view.cell_to_world(building.coord, true) + Vector2(0.0, -28.0)
			var local_color := color
			local_color.a = 0.35 * pulse
			_draw_aspect_glyph(center, aspect, local_color, tone)
			drawn += 1

		if drawn >= max_marks:
			break


func _draw_aspect_glyph(center: Vector2, aspect: String, color: Color, tone: String) -> void:
	match aspect:
		"water":
			draw_arc(center + Vector2(-7.0, 0.0), 8.0, 0.0, PI, 16, color, 1.8, true)
			draw_arc(center + Vector2(7.0, 0.0), 8.0, PI, TAU, 16, color, 1.8, true)
		"green":
			draw_line(center + Vector2(0.0, 9.0), center + Vector2(0.0, -9.0), color, 1.8, true)
			draw_arc(center + Vector2(-4.0, -2.0), 8.0, -PI * 0.55, PI * 0.15, 12, color, 1.8, true)
			draw_arc(center + Vector2(4.0, -4.0), 8.0, PI * 0.85, PI * 1.55, 12, color, 1.8, true)
		"healing":
			draw_line(center + Vector2(-9.0, 0.0), center + Vector2(9.0, 0.0), color, 2.2, true)
			draw_line(center + Vector2(0.0, -9.0), center + Vector2(0.0, 9.0), color, 2.2, true)
		"earth":
			var tri := PackedVector2Array([
				center + Vector2(0.0, -10.0),
				center + Vector2(11.0, 8.0),
				center + Vector2(-11.0, 8.0),
				center + Vector2(0.0, -10.0)
			])
			draw_polyline(tri, color, 2.0, true)
		"ritual":
			draw_arc(center, 10.0, 0.0, TAU, 32, color, 2.0, true)
			draw_circle(center, 2.2, color)
		"silence":
			draw_circle(center + Vector2(-6.0, 0.0), 2.0, color)
			draw_circle(center, 2.0, color)
			draw_circle(center + Vector2(6.0, 0.0), 2.0, color)
		_:
			draw_line(center + Vector2(-9.0, 5.0), center + Vector2(0.0, -7.0), color, 2.0, true)
			draw_line(center + Vector2(0.0, -7.0), center + Vector2(9.0, 5.0), color, 2.0, true)
			draw_line(center + Vector2(-7.0, 6.0), center + Vector2(7.0, 6.0), color, 2.0, true)

	if tone == "temor":
		draw_arc(center, 14.0, -PI * 0.25, PI * 1.25, 20, Color(1.0, 0.42, 0.24, 0.26), 1.5, true)
	elif tone == "duvida":
		draw_arc(center, 14.0, PI * 0.15, PI * 1.65, 18, Color(0.82, 0.82, 0.90, 0.22), 1.5, true)



func _fallback_visual_rules() -> Dictionary:
	return {
		"settings": {
			"max_tradition_marks": 10
		},
		"colors": {
			"water": "#5CB8FFFF",
			"green": "#76F27AFF",
			"healing": "#E6B3FFFF",
			"earth": "#EFB366FF",
			"ritual": "#D1C2FFFF",
			"silence": "#B8B8CCDD",
			"event": "#FF8547FF",
			"warning": "#FF5533FF",
			"memory": "#D1C2FFFF",
			"culture": "#D1C2FFFF"
		}
	}

func _color_from_html(raw_color: String, fallback: Color) -> Color:
	var cleaned := raw_color.strip_edges().replace("#", "")
	if cleaned.length() == 6 or cleaned.length() == 8:
		return Color.html(cleaned)

	return fallback


func _kind_color(kind: String) -> Color:
	var colors: Dictionary = visual_rules.get("colors", {})
	if colors.has(kind):
		var html := str(colors.get(kind, ""))
		if html.strip_edges() != "":
			return _color_from_html(html, Color(0.86, 0.90, 0.82, 0.68))

	match kind:
		"rain", "water":
			return Color(0.36, 0.72, 1.0, 0.75)
		"growth", "green":
			return Color(0.46, 0.95, 0.48, 0.75)
		"heal", "healing":
			return Color(0.90, 0.70, 1.0, 0.76)
		"earth", "terrain", "raise", "lower", "smooth":
			return Color(0.94, 0.70, 0.40, 0.72)
		"event":
			return Color(1.0, 0.52, 0.28, 0.80)
		"warning":
			return Color(1.0, 0.33, 0.20, 0.80)
		"memory", "culture", "ritual":
			return Color(0.82, 0.76, 1.0, 0.72)
		"silence":
			return Color(0.72, 0.72, 0.80, 0.56)
		_:
			return Color(0.86, 0.90, 0.82, 0.68)

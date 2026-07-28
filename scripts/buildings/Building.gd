extends Node2D
class_name SoproBuilding

const TEX_BUILDING_STORAGE = preload("res://art/sopro_assets/assets/buildings/iso_kit/kit_r3_c8.png")
const TEX_BUILDING_HOUSE = preload("res://art/sopro_assets/assets/buildings/iso_kit/kit_r2_c4.png")
const TEX_BUILDING_FARM_FIELD = preload("res://art/sopro_assets/assets/buildings/iso_kit/kit_r5_c0.png")
const TEX_BUILDING_WELL = preload("res://art/sopro_assets/assets/buildings/iso_kit/kit_r5_c9.png")
const TEX_BUILDING_SHRINE = preload("res://art/sopro_assets/assets/buildings/iso_kit/kit_r5_c7.png")
const TEX_BUILDING_CONSTRUCTION = preload("res://art/sopro_assets/assets/buildings/iso_kit/kit_r5_c0.png")
const TEX_CROPS = preload("res://art/sopro_assets/assets/vegetation/crops/lpc_crops_v2.png")


signal visual_changed

var building_id: int = 0
var building_type: String = "storage"
var display_name: String = "Depósito"
var coord: Vector2i = Vector2i.ZERO
var terrain_view: TerrainView
var capacity: int = 0

var definition: Dictionary = {}
var status: String = "operational"
var build_progress: float = 1.0
var build_required: float = 1.0
var production_progress: float = 0.0
var cooldown_left: float = 0.0


func setup(
	new_id: int,
	new_type: String,
	new_coord: Vector2i,
	new_terrain_view: TerrainView,
	new_definition: Dictionary = {},
	new_status: String = "operational",
	starting_progress: float = -1.0
) -> void:
	building_id = new_id
	building_type = new_type
	coord = new_coord
	terrain_view = new_terrain_view
	definition = new_definition.duplicate(true)
	status = new_status

	display_name = str(definition.get("display_name", _default_display_name(building_type)))
	capacity = int(definition.get("capacity", 0))
	build_required = maxf(1.0, float(definition.get("build_required", 1.0)))

	if status == "operational":
		build_progress = build_required
	else:
		if starting_progress >= 0.0:
			build_progress = clampf(starting_progress, 0.0, build_required)
		else:
			build_progress = 0.0

	update_visual_position()
	queue_redraw()


func _process(delta: float) -> void:
	if cooldown_left > 0.0:
		cooldown_left = maxf(0.0, cooldown_left - delta)
		if cooldown_left <= 0.0:
			queue_redraw()


func update_visual_position() -> void:
	if terrain_view == null:
		return

	position = terrain_view.cell_to_world(coord, true)
	z_as_relative = false
	z_index = clampi(int(position.y) + 10, -4096, 4096)


func is_operational() -> bool:
	return status == "operational"


func is_under_construction() -> bool:
	return status != "operational"


func get_cost() -> Dictionary:
	return definition.get("cost", {})


func get_effect_text() -> String:
	match building_type:
		"storage":
			return "Guarda madeira, alimento e pedra. Serve como centro inicial da aldeia."
		"house":
			return "Aumenta a capacidade populacional e oferece descanso."
		"farm":
			return "Transforma trabalho, água e fertilidade em alimento."
		"well":
			return "Ajuda a aldeia em períodos secos e irriga células próximas."
		"shrine":
			return "Permite rituais, gera Essência e fortalece a memória cultural."
		_:
			return "Construção simples."


func add_build_progress(amount: float) -> bool:
	if is_operational():
		return false

	if amount <= 0.0:
		return false

	build_progress = clampf(build_progress + amount, 0.0, build_required)

	if build_progress >= build_required:
		status = "operational"
		build_progress = build_required
		cooldown_left = 0.0
		queue_redraw()
		visual_changed.emit()
		return true

	queue_redraw()
	visual_changed.emit()
	return false


func get_construction_percent() -> int:
	if build_required <= 0.0:
		return 100

	return roundi(clampf(build_progress / build_required, 0.0, 1.0) * 100.0)


func can_do_ritual() -> bool:
	return building_type == "shrine" and is_operational() and cooldown_left <= 0.0


func can_use_well() -> bool:
	return building_type == "well" and is_operational() and cooldown_left <= 0.0


func start_cooldown(seconds: float) -> void:
	cooldown_left = maxf(cooldown_left, seconds)
	queue_redraw()


func get_inspection_title() -> String:
	return display_name


func get_inspection_text() -> String:
	var base := "Tipo: %s\nLocal: %s\n" % [_type_label(), str(coord)]

	if is_under_construction():
		return base + "Estado: obra em andamento (%d%%)\nCusto já pago: %s\nEfeito futuro: %s\nObservação: construtores priorizam obras quando há energia." % [
			get_construction_percent(),
			_format_cost(get_cost()),
			get_effect_text()
		]

	match building_type:
		"storage":
			return base + "Estado: operacional.\n%s\nObservação: habitantes entregam recursos aqui." % get_effect_text()
		"house":
			return base + "Estado: operacional.\nCapacidade: %d habitantes.\n%s" % [capacity, get_effect_text()]
		"farm":
			return base + "Estado: operacional.\nProgresso da próxima colheita: %d%%\n%s" % [
				roundi(production_progress),
				get_effect_text()
			]
		"well":
			return base + "Estado: operacional.\nRecarga: %s\n%s" % [
				"pronto" if cooldown_left <= 0.0 else "%ds" % roundi(cooldown_left),
				get_effect_text()
			]
		"shrine":
			return base + "Estado: operacional.\nRitual: %s\n%s" % [
				"pronto" if cooldown_left <= 0.0 else "%ds" % roundi(cooldown_left),
				get_effect_text()
			]
		_:
			return base + "Estado: operacional.\n%s" % get_effect_text()


func _draw() -> void:
	if is_under_construction():
		_draw_construction_site()
		return

	match building_type:
		"storage":
			_draw_storage()
		"house":
			_draw_house()
		"farm":
			_draw_farm()
		"well":
			_draw_well()
		"shrine":
			_draw_shrine()
		_:
			_draw_house()


func _draw_sprite_asset(texture: Texture2D, size: Vector2 = Vector2(64.0, 64.0), anchor: Vector2 = Vector2(0.5, 0.92), modulate: Color = Color(1.0, 1.0, 1.0, 1.0)) -> bool:
	if texture == null:
		return false

	var rect := Rect2(Vector2(-size.x * anchor.x, -size.y * anchor.y), size)
	draw_texture_rect(texture, rect, false, modulate)
	return true


func _draw_crop_asset(local_position: Vector2, source_cell: Vector2i, scale: float = 0.68) -> void:
	var size := Vector2(32.0, 32.0) * scale
	var src := Rect2(Vector2(float(source_cell.x * 32), float(source_cell.y * 32)), Vector2(32.0, 32.0))
	var dst := Rect2(local_position - Vector2(size.x * 0.5, size.y), size)
	draw_texture_rect_region(TEX_CROPS, dst, src)


func _draw_shadow(radius: float = 15.0) -> void:
	draw_circle(Vector2(0.0, 0.0), radius, Color(0.0, 0.0, 0.0, 0.18))


func _draw_construction_site() -> void:
	_draw_shadow(18.0)

	_draw_sprite_asset(TEX_BUILDING_CONSTRUCTION, Vector2(64.0, 64.0), Vector2(0.5, 0.68), Color(0.72, 0.60, 0.44, 0.60))

	var foundation := PackedVector2Array([
		Vector2(-20.0, -7.0),
		Vector2(2.0, -16.0),
		Vector2(24.0, -6.0),
		Vector2(2.0, 5.0)
	])
	_draw_polygon_color(foundation, Color(0.42, 0.35, 0.26, 0.88))

	draw_line(Vector2(-17.0, -14.0), Vector2(18.0, -1.0), Color(0.58, 0.45, 0.25, 1.0), 2.5)
	draw_line(Vector2(18.0, -14.0), Vector2(-15.0, -1.0), Color(0.58, 0.45, 0.25, 1.0), 2.5)
	draw_line(Vector2(-19.0, -7.0), Vector2(2.0, 5.0), Color(0.25, 0.18, 0.11, 1.0), 1.5)
	draw_line(Vector2(23.0, -6.0), Vector2(2.0, 5.0), Color(0.25, 0.18, 0.11, 1.0), 1.5)

	var bar_width := 34.0
	var progress := clampf(build_progress / build_required, 0.0, 1.0)
	draw_rect(Rect2(Vector2(-17.0, -29.0), Vector2(bar_width, 4.0)), Color(0.05, 0.04, 0.03, 0.75))
	draw_rect(Rect2(Vector2(-17.0, -29.0), Vector2(bar_width * progress, 4.0)), Color(0.78, 0.62, 0.35, 1.0))

	if building_type == "shrine":
		draw_circle(Vector2(0.0, -36.0), 3.0, Color(0.70, 0.84, 1.0, 0.70))


func _draw_storage() -> void:
	_draw_shadow()

	if _draw_sprite_asset(TEX_BUILDING_STORAGE, Vector2(64.0, 64.0), Vector2(0.5, 0.94)):
		return

	var body := PackedVector2Array([
		Vector2(-17.0, -15.0),
		Vector2(12.0, -20.0),
		Vector2(20.0, -1.0),
		Vector2(-8.0, 5.0)
	])
	_draw_polygon_color(body, Color(0.45, 0.39, 0.30, 1.0))

	var roof := PackedVector2Array([
		Vector2(-20.0, -15.0),
		Vector2(4.0, -32.0),
		Vector2(24.0, -16.0),
		Vector2(12.0, -20.0),
		Vector2(-17.0, -15.0)
	])
	_draw_polygon_color(roof, Color(0.56, 0.40, 0.24, 1.0))
	draw_line(Vector2(-5.0, -3.0), Vector2(7.0, -6.0), Color(0.25, 0.18, 0.13, 1.0), 2.0)


func _draw_house() -> void:
	_draw_shadow()

	if _draw_sprite_asset(TEX_BUILDING_HOUSE, Vector2(64.0, 64.0), Vector2(0.5, 0.94)):
		return

	var body := PackedVector2Array([
		Vector2(-12.0, -10.0),
		Vector2(8.0, -13.0),
		Vector2(15.0, 0.0),
		Vector2(-5.0, 4.0)
	])
	_draw_polygon_color(body, Color(0.62, 0.51, 0.36, 1.0))

	var roof := PackedVector2Array([
		Vector2(-15.0, -11.0),
		Vector2(2.0, -25.0),
		Vector2(18.0, -12.0),
		Vector2(8.0, -13.0),
		Vector2(-12.0, -10.0)
	])
	_draw_polygon_color(roof, Color(0.35, 0.23, 0.15, 1.0))
	draw_rect(Rect2(Vector2(-2.5, -5.5), Vector2(5.0, 8.0)), Color(0.18, 0.13, 0.09, 1.0))


func _draw_farm() -> void:
	_draw_shadow(17.0)

	if _draw_sprite_asset(TEX_BUILDING_FARM_FIELD, Vector2(64.0, 64.0), Vector2(0.5, 0.68), Color(0.88, 0.78, 0.62, 0.96)):
		_draw_crop_asset(Vector2(-11.0, -8.0), Vector2i(30, 2), 0.62)
		_draw_crop_asset(Vector2(0.0, -12.0), Vector2i(31, 2), 0.62)
		_draw_crop_asset(Vector2(12.0, -7.0), Vector2i(30, 7), 0.62)
		if production_progress >= 70.0:
			draw_circle(Vector2(16.0, -18.0), 3.0, Color(0.86, 0.70, 0.22, 1.0))
		return

	var field := PackedVector2Array([
		Vector2(-24.0, -7.0),
		Vector2(0.0, -18.0),
		Vector2(25.0, -7.0),
		Vector2(0.0, 6.0)
	])
	_draw_polygon_color(field, Color(0.34, 0.25, 0.13, 1.0))

	for i in range(4):
		var offset := float(i) * 6.0 - 9.0
		draw_line(Vector2(-14.0 + offset, -7.0), Vector2(0.0 + offset, 0.0), Color(0.48, 0.34, 0.16, 1.0), 1.5)

	for i in range(5):
		var x := -12.0 + float(i) * 6.0
		draw_line(Vector2(x, -12.0), Vector2(x + 2.0, -18.0), Color(0.18, 0.50, 0.20, 1.0), 2.0)

	if production_progress >= 70.0:
		draw_circle(Vector2(11.0, -11.0), 3.0, Color(0.86, 0.70, 0.22, 1.0))


func _draw_well() -> void:
	_draw_shadow(15.0)
	if _draw_sprite_asset(TEX_BUILDING_WELL, Vector2(64.0, 64.0), Vector2(0.5, 0.88)):
		if cooldown_left <= 0.0:
			draw_circle(Vector2(0.0, -17.0), 3.0, Color(0.55, 0.82, 0.95, 0.65))
		return

	draw_circle(Vector2(0.0, -6.0), 10.5, Color(0.39, 0.40, 0.38, 1.0))
	draw_circle(Vector2(0.0, -6.0), 6.5, Color(0.12, 0.28, 0.36, 1.0))
	draw_line(Vector2(-10.0, -17.0), Vector2(-10.0, -4.0), Color(0.33, 0.20, 0.11, 1.0), 2.5)
	draw_line(Vector2(10.0, -17.0), Vector2(10.0, -4.0), Color(0.33, 0.20, 0.11, 1.0), 2.5)
	draw_line(Vector2(-13.0, -17.0), Vector2(13.0, -17.0), Color(0.42, 0.26, 0.14, 1.0), 2.5)

	if cooldown_left <= 0.0:
		draw_circle(Vector2(0.0, -6.0), 3.0, Color(0.55, 0.82, 0.95, 0.65))


func _draw_shrine() -> void:
	_draw_shadow(18.0)

	if _draw_sprite_asset(TEX_BUILDING_SHRINE, Vector2(64.0, 64.0), Vector2(0.5, 0.96)):
		var pulse_alpha := 0.28
		if cooldown_left <= 0.0:
			pulse_alpha = 0.55
		draw_circle(Vector2(0.0, -51.0), 4.0, Color(0.66, 0.82, 1.0, pulse_alpha))
		return

	var base := PackedVector2Array([
		Vector2(-18.0, -4.0),
		Vector2(0.0, -13.0),
		Vector2(19.0, -4.0),
		Vector2(0.0, 5.0)
	])
	_draw_polygon_color(base, Color(0.42, 0.42, 0.47, 1.0))

	var pillar := PackedVector2Array([
		Vector2(-5.0, -13.0),
		Vector2(0.0, -35.0),
		Vector2(6.0, -13.0),
		Vector2(0.0, -8.0)
	])
	_draw_polygon_color(pillar, Color(0.62, 0.62, 0.70, 1.0))

	var pulse_alpha := 0.28
	if cooldown_left <= 0.0:
		pulse_alpha = 0.55

	draw_circle(Vector2(0.0, -37.0), 4.0, Color(0.66, 0.82, 1.0, pulse_alpha))
	draw_line(Vector2(-10.0, -5.0), Vector2(10.0, -5.0), Color(0.72, 0.82, 0.92, 0.35), 1.0)


func _draw_polygon_color(points: PackedVector2Array, color: Color) -> void:
	var colors := PackedColorArray()
	for _i in range(points.size()):
		colors.append(color)
	draw_polygon(points, colors)


func _default_display_name(type_id: String) -> String:
	match type_id:
		"storage":
			return "Depósito de Pedra Clara"
		"house":
			return "Casa de Palha"
		"farm":
			return "Plantação de Vale"
		"well":
			return "Poço de Raiz"
		"shrine":
			return "Santuário do Sopro"
		_:
			return "Construção"


func _type_label() -> String:
	match building_type:
		"storage":
			return "Depósito"
		"house":
			return "Casa"
		"farm":
			return "Plantação"
		"well":
			return "Poço"
		"shrine":
			return "Santuário"
		_:
			return "Construção"


func _format_cost(cost: Dictionary) -> String:
	if cost.is_empty():
		return "nenhum"

	var parts: Array[String] = []
	for key in ["wood", "food", "stone"]:
		var amount := int(cost.get(key, 0))
		if amount <= 0:
			continue

		var label := ""
		match key:
			"wood":
				label = "madeira"
			"food":
				label = "alimento"
			"stone":
				label = "pedra"

		parts.append("%d %s" % [amount, label])

	if parts.is_empty():
		return "nenhum"

	return ", ".join(parts)


func to_save_data() -> Dictionary:
	return {
		"id": building_id,
		"type": building_type,
		"display_name": display_name,
		"coord": {"x": coord.x, "y": coord.y},
		"capacity": capacity,
		"status": status,
		"build_progress": build_progress,
		"build_required": build_required,
		"production_progress": production_progress,
		"cooldown_left": cooldown_left
	}


func apply_saved_runtime_data(data: Dictionary) -> void:
	display_name = str(data.get("display_name", display_name))
	capacity = int(data.get("capacity", capacity))
	status = str(data.get("status", status))
	build_required = maxf(1.0, float(data.get("build_required", build_required)))
	build_progress = clampf(float(data.get("build_progress", build_progress)), 0.0, build_required)
	production_progress = clampf(float(data.get("production_progress", production_progress)), 0.0, 130.0)
	cooldown_left = maxf(0.0, float(data.get("cooldown_left", cooldown_left)))
	update_visual_position()
	queue_redraw()

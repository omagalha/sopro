extends Node2D
class_name SoproResourceNode

const TEX_TREE = preload("res://art/sopro_assets/assets/terrain/iso_terrain/t_r12_c1.png")
const TEX_TREE_SMALL = preload("res://art/sopro_assets/assets/terrain/iso_terrain/t_r12_c0.png")
const TEX_STONE = preload("res://art/sopro_assets/assets/terrain/iso_terrain/t_r05_c2.png")
const TEX_CROPS = preload("res://art/sopro_assets/assets/vegetation/crops/lpc_crops_v2.png")


var node_id: int = 0
var resource_type: String = "wood"
var coord: Vector2i = Vector2i.ZERO
var amount: int = 1
var terrain_view: TerrainView


func setup(new_id: int, new_type: String, new_coord: Vector2i, new_amount: int, new_terrain_view: TerrainView) -> void:
	node_id = new_id
	resource_type = new_type
	coord = new_coord
	amount = new_amount
	terrain_view = new_terrain_view
	update_visual_position()
	queue_redraw()


func update_visual_position() -> void:
	if terrain_view == null:
		return

	position = terrain_view.cell_to_world(coord, true)
	z_as_relative = false
	z_index = clampi(int(position.y) + 4, -4096, 4096)


func harvest(quantity: int) -> int:
	if quantity <= 0 or amount <= 0:
		return 0

	var taken := mini(quantity, amount)
	amount -= taken

	if amount <= 0:
		visible = false
		set_process(false)

	queue_redraw()
	return taken


func is_depleted() -> bool:
	return amount <= 0


func get_label() -> String:
	match resource_type:
		"wood":
			return "Madeira"
		"food":
			return "Alimento"
		"stone":
			return "Pedra"
		_:
			return "Recurso"


func get_inspection_title() -> String:
	return get_label()


func get_inspection_text() -> String:
	return "Tipo: %s\nQuantidade restante: %d\nUso: habitantes coletam e levam ao depósito." % [
		get_label(),
		amount
	]


func _draw() -> void:
	match resource_type:
		"wood":
			_draw_wood()
		"food":
			_draw_food()
		"stone":
			_draw_stone()
		_:
			_draw_food()


func _draw_texture_asset(texture: Texture2D, size: Vector2 = Vector2(64.0, 64.0), anchor: Vector2 = Vector2(0.5, 0.88), tint: Color = Color(1.0, 1.0, 1.0, 1.0)) -> bool:
	if texture == null:
		return false

	var rect := Rect2(Vector2(-size.x * anchor.x, -size.y * anchor.y), size)
	draw_texture_rect(texture, rect, false, tint)
	return true


func _draw_crop_asset() -> bool:
	var source_cell := Vector2i(30, 7)
	if amount <= 2:
		source_cell = Vector2i(8, 1)
	elif amount >= 7:
		source_cell = Vector2i(31, 7)

	var src := Rect2(Vector2(float(source_cell.x * 32), float(source_cell.y * 32)), Vector2(32.0, 32.0))
	var dst := Rect2(Vector2(-12.0, -28.0), Vector2(24.0, 24.0))
	draw_texture_rect_region(TEX_CROPS, dst, src)
	return true


func _draw_ground_shadow() -> void:
	draw_circle(Vector2(0.0, 1.0), 9.0, Color(0.0, 0.0, 0.0, 0.20))


func _draw_wood() -> void:
	_draw_ground_shadow()
	var tree_texture: Texture2D = TEX_TREE if amount >= 4 else TEX_TREE_SMALL
	if _draw_texture_asset(tree_texture, Vector2(64.0, 64.0), Vector2(0.5, 0.92)):
		return

	draw_rect(Rect2(Vector2(-2.5, -15.0), Vector2(5.0, 16.0)), Color(0.31, 0.19, 0.10, 1.0))
	draw_circle(Vector2(0.0, -19.0), 8.0, Color(0.15, 0.36, 0.18, 1.0))
	draw_circle(Vector2(-6.0, -14.0), 6.0, Color(0.18, 0.42, 0.22, 1.0))
	draw_circle(Vector2(6.0, -14.0), 6.0, Color(0.17, 0.39, 0.20, 1.0))


func _draw_food() -> void:
	_draw_ground_shadow()
	if _draw_crop_asset():
		return

	draw_circle(Vector2(-4.0, -8.0), 4.0, Color(0.78, 0.24, 0.18, 1.0))
	draw_circle(Vector2(2.0, -9.0), 4.0, Color(0.86, 0.36, 0.18, 1.0))
	draw_circle(Vector2(6.0, -5.0), 3.5, Color(0.72, 0.20, 0.16, 1.0))
	draw_line(Vector2(0.0, -10.0), Vector2(2.0, -16.0), Color(0.24, 0.48, 0.19, 1.0), 2.0)


func _draw_stone() -> void:
	_draw_ground_shadow()
	if _draw_texture_asset(TEX_STONE, Vector2(64.0, 64.0), Vector2(0.5, 0.86)):
		return

	var first := PackedVector2Array([
		Vector2(-9.0, -5.0),
		Vector2(-2.0, -12.0),
		Vector2(5.0, -6.0),
		Vector2(3.0, 1.0),
		Vector2(-7.0, 2.0)
	])
	var first_colors := PackedColorArray()
	for _i in range(first.size()):
		first_colors.append(Color(0.48, 0.50, 0.50, 1.0))
	draw_polygon(first, first_colors)

	var second := PackedVector2Array([
		Vector2(3.0, -4.0),
		Vector2(9.0, -9.0),
		Vector2(14.0, -3.0),
		Vector2(10.0, 3.0),
		Vector2(4.0, 2.0)
	])
	var second_colors := PackedColorArray()
	for _i in range(second.size()):
		second_colors.append(Color(0.38, 0.40, 0.42, 1.0))
	draw_polygon(second, second_colors)


func to_save_data() -> Dictionary:
	return {
		"id": node_id,
		"type": resource_type,
		"coord": {"x": coord.x, "y": coord.y},
		"amount": amount
	}

extends Node2D
class_name SoproEventMarker

var terrain_view: TerrainView
var coord: Vector2i = Vector2i.ZERO
var event_id: String = ""
var title: String = "Evento"
var kind: String = "generic"
var severity: int = 1
var time_left: float = 12.0
var pulse: float = 0.0


func setup(new_event_id: String, new_title: String, new_kind: String, new_coord: Vector2i, new_severity: int, new_duration: float, new_terrain_view: TerrainView) -> void:
	event_id = new_event_id
	title = new_title
	kind = new_kind
	coord = new_coord
	severity = maxi(new_severity, 1)
	time_left = maxf(new_duration, 1.0)
	terrain_view = new_terrain_view
	update_visual_position()
	z_as_relative = false
	queue_redraw()


func _process(delta: float) -> void:
	time_left -= delta
	pulse += delta * 3.2
	update_visual_position()

	if time_left <= 0.0:
		queue_free()
		return

	queue_redraw()


func update_visual_position() -> void:
	if terrain_view == null:
		return

	position = terrain_view.cell_to_world(coord, true) + Vector2(0.0, -38.0)
	z_index = clampi(int(position.y) + 80, -4096, 4096)


func get_inspection_title() -> String:
	return title


func get_inspection_text() -> String:
	return "Tipo: %s\nGravidade: %d\nTempo restante: %ds\nLocal: %s" % [
		_get_kind_label(),
		severity,
		roundi(maxf(time_left, 0.0)),
		str(coord)
	]


func _draw() -> void:
	var color := _get_color()
	var radius := 8.0 + float(severity) * 1.8
	var glow_alpha := 0.18 + sin(pulse) * 0.08

	draw_circle(Vector2.ZERO, radius + 7.0, Color(color.r, color.g, color.b, clampf(glow_alpha, 0.08, 0.32)))
	draw_circle(Vector2.ZERO, radius, color)
	draw_arc(Vector2.ZERO, radius + 3.0, 0.0, TAU, 24, Color(1.0, 1.0, 1.0, 0.50), 1.4)

	match kind:
		"drought":
			draw_line(Vector2(-5.0, -4.0), Vector2(5.0, 4.0), Color(0.20, 0.10, 0.03, 0.85), 2.0)
			draw_line(Vector2(2.0, -5.0), Vector2(-2.0, 5.0), Color(0.20, 0.10, 0.03, 0.85), 2.0)
		"flood":
			draw_arc(Vector2(0.0, -1.0), 5.0, 0.1, PI - 0.1, 18, Color(0.05, 0.18, 0.35, 0.90), 2.0)
			draw_arc(Vector2(0.0, 3.0), 5.0, 0.1, PI - 0.1, 18, Color(0.05, 0.18, 0.35, 0.80), 2.0)
		"fire":
			draw_polygon([Vector2(0.0, -8.0), Vector2(5.0, 5.0), Vector2(-5.0, 5.0)], [Color(1.0, 0.75, 0.20, 0.95)])
		"sickness":
			draw_line(Vector2(-5.0, 0.0), Vector2(5.0, 0.0), Color(0.10, 0.20, 0.10, 0.95), 2.0)
			draw_line(Vector2(0.0, -5.0), Vector2(0.0, 5.0), Color(0.10, 0.20, 0.10, 0.95), 2.0)
		"spirit":
			draw_circle(Vector2.ZERO, 3.0 + sin(pulse) * 1.0, Color(0.85, 0.90, 1.0, 0.9))
		_:
			draw_circle(Vector2.ZERO, 3.5, Color(0.98, 0.92, 0.65, 0.90))


func _get_color() -> Color:
	match kind:
		"drought":
			return Color(0.95, 0.58, 0.22, 0.88)
		"flood":
			return Color(0.34, 0.58, 0.95, 0.88)
		"fire":
			return Color(0.96, 0.24, 0.12, 0.88)
		"sickness":
			return Color(0.52, 0.78, 0.38, 0.88)
		"ruin":
			return Color(0.70, 0.65, 0.86, 0.88)
		"prayer":
			return Color(0.74, 0.86, 1.0, 0.88)
		"spirit":
			return Color(0.62, 0.72, 1.0, 0.88)
		_:
			return Color(0.92, 0.82, 0.42, 0.88)


func _get_kind_label() -> String:
	match kind:
		"drought":
			return "seca"
		"flood":
			return "enchente"
		"fire":
			return "incêndio"
		"sickness":
			return "doença"
		"ruin":
			return "ruína"
		"prayer":
			return "pedido coletivo"
		"spirit":
			return "fenômeno espiritual"
		_:
			return "evento"

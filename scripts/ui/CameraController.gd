extends Camera2D
class_name SoproCameraController

@export var min_zoom: float = 0.55
@export var max_zoom: float = 2.25
@export var pan_limit: float = 2200.0


func _ready() -> void:
	make_current()


func pan_by_screen_delta(delta: Vector2) -> void:
	if delta == Vector2.ZERO:
		return

	position -= delta / zoom.x
	position.x = clampf(position.x, -pan_limit, pan_limit)
	position.y = clampf(position.y, -pan_limit, pan_limit)


func zoom_by_factor(factor: float, _screen_focus: Vector2 = Vector2.ZERO) -> void:
	if factor <= 0.0:
		return

	var next_zoom := clampf(zoom.x * factor, min_zoom, max_zoom)
	zoom = Vector2(next_zoom, next_zoom)

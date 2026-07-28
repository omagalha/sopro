extends CanvasLayer
class_name SoproDayNightSystem

var clock: SoproSimulationClock
var terrain_view: TerrainView
var overlay: ColorRect
var spirit_glow: ColorRect


func _ready() -> void:
	layer = -5
	_build_overlay()


func setup(new_clock: SoproSimulationClock, new_terrain_view: TerrainView = null) -> void:
	clock = new_clock
	terrain_view = new_terrain_view


func _process(_delta: float) -> void:
	if clock == null or overlay == null or spirit_glow == null:
		return

	var night := clock.get_night_factor()
	var dusk := clampf(1.0 - absf(clock.hour - 18.5) / 3.0, 0.0, 1.0)
	var dawn := clampf(1.0 - absf(clock.hour - 5.3) / 2.5, 0.0, 1.0)

	overlay.color = Color(0.03, 0.06, 0.12, clampf(night * 0.30, 0.0, 0.30))
	spirit_glow.color = Color(0.45, 0.62, 0.84, clampf(night * 0.10 + maxf(dusk, dawn) * 0.04, 0.0, 0.14))

	# A noite entra como mudança de temperatura de cor no terreno, e não como um
	# véu preto por cima de tudo: o mapa esfria e escurece pouco, mas continua legível.
	if terrain_view != null:
		var warmth := maxf(dusk, dawn)
		terrain_view.set_ambient_tint(Color(
			1.0 - night * 0.22 + warmth * 0.06,
			1.0 - night * 0.16 + warmth * 0.02,
			1.0 - night * 0.02,
			1.0
		))


func _build_overlay() -> void:
	overlay = ColorRect.new()
	overlay.name = "NightOverlay"
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.color = Color(0.03, 0.06, 0.12, 0.0)
	add_child(overlay)

	spirit_glow = ColorRect.new()
	spirit_glow.name = "SpiritGlow"
	spirit_glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	spirit_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spirit_glow.color = Color(0.45, 0.62, 0.84, 0.0)
	add_child(spirit_glow)

extends Control

## Stylized death splat, shown alone on a dark screen.
var _drops: Array = []


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	for i in 70:
		var spread := randf()
		_drops.append([Vector2.from_angle(randf() * TAU) * spread * 0.42, lerpf(0.09, 0.006, spread)])


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.0, 0.0))
	var unit := minf(size.x, size.y)
	draw_circle(size / 2.0, unit * 0.14, Color(0.6, 0.0, 0.02))
	for drop in _drops:
		draw_circle(size / 2.0 + drop[0] * unit, drop[1] * unit, Color(0.6, 0.0, 0.02))

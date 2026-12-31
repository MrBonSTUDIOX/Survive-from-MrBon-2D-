extends Control

## Round multitouch button, so it works while the other thumb holds the joystick.
signal pressed

@export var label := ""
@export var corner := Vector2(1, 1)  # 1,1 bottom right; 1,0 top right
@export var radius_factor := 0.1
@export var slot := Vector2.ZERO  # shift from the corner, in radii

var held := false
var _finger := -1


func _ready() -> void:
	resized.connect(queue_redraw)


func _radius() -> float:
	return minf(size.x, size.y) * radius_factor


func _center() -> Vector2:
	var margin := _radius() * 1.5
	return Vector2(
		size.x - margin if corner.x > 0.5 else margin,
		size.y - margin if corner.y > 0.5 else margin) + Vector2(
			-slot.x if corner.x > 0.5 else slot.x, slot.y) * _radius()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_handle(event.index, event.position, event.pressed)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT \
			and event.device != InputEvent.DEVICE_ID_EMULATION:
		_handle(100, event.position, event.pressed)


func _handle(finger: int, point: Vector2, down: bool) -> void:
	if down and _finger == -1 and point.distance_to(_center()) <= _radius() * 1.2:
		_finger = finger
		held = true
		queue_redraw()
		pressed.emit()
	elif not down and finger == _finger:
		release()


func release() -> void:
	_finger = -1
	held = false
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		release()


func _draw() -> void:
	var r := _radius()
	draw_circle(_center(), r, Color(1, 0.75, 0.1, 0.85 if held else 0.55))
	draw_arc(_center(), r, 0.0, TAU, 64, Color.WHITE, 3.0)
	var font := ThemeDB.fallback_font
	var font_size := int(r * 0.5)
	draw_string(font, _center() + Vector2(-r, font_size * 0.35), label,
		HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, font_size, Color.WHITE)

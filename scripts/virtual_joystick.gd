extends Control

## Current stick value, length 0..1.
var value := Vector2.ZERO
@export_range(0.0, 0.5) var deadzone := 0.1

var _finger := -1
var _knob := Vector2.ZERO


func _ready() -> void:
	visible = DisplayServer.is_touchscreen_available()
	resized.connect(_reset)


func _radius() -> float:
	return minf(size.x, size.y) * 0.13


func _center() -> Vector2:
	var margin := _radius() * 1.6
	return Vector2(margin, size.y - margin)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _finger == -1 and event.position.distance_to(_center()) <= _radius() * 1.6:
			visible = true
			_finger = event.index
			_move(event.position)
		elif not event.pressed and event.index == _finger:
			_reset()
	elif event is InputEventScreenDrag and event.index == _finger:
		_move(event.position)


func _move(point: Vector2) -> void:
	_knob = (point - _center()).limit_length(_radius())
	var raw := _knob / _radius()
	value = raw if raw.length() > deadzone else Vector2.ZERO
	queue_redraw()


func _reset() -> void:
	_finger = -1
	_knob = Vector2.ZERO
	value = Vector2.ZERO
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_reset()


func _draw() -> void:
	draw_circle(_center(), _radius(), Color(1, 1, 1, 0.15))
	draw_arc(_center(), _radius(), 0.0, TAU, 64, Color(1, 1, 1, 0.5), 3.0)
	draw_circle(_center() + _knob, _radius() * 0.45, Color(1, 1, 1, 0.55))

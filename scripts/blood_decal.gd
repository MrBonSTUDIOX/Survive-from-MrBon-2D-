extends Node2D

## Blood on the floor: stays 20 seconds, fades during the last 2, then is removed.
const LIFETIME := 20.0
var age := 0.0
var _drops: Array = []


func _ready() -> void:
	for i in 14:
		_drops.append([Vector2(randf_range(-55, 55), randf_range(-22, 22)), randf_range(4, 17)])


func _process(delta: float) -> void:
	age += delta
	modulate.a = clampf((LIFETIME - age) / 2.0, 0.0, 1.0)
	if age >= LIFETIME:
		queue_free()


func _draw() -> void:
	for drop in _drops:
		draw_circle(drop[0], drop[1], Color(0.6, 0.0, 0.02))

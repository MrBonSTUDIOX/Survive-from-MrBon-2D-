extends Node2D

## Half size of the map is MAP_SIZE / 2. The center is (0, 0).
const MAP_SIZE := Vector2(40000, 40000)

## Faint floor grid so movement is visible. Turn off for a fully blank map.
@export var show_grid := true
@export var grid_step := 256

@onready var player: Node2D = $MrBon
@onready var joystick: Control = $UI/Joystick


func _ready() -> void:
	var half := MAP_SIZE / 2.0
	player.map_rect = Rect2(-half, MAP_SIZE)
	player.joystick = joystick
	var camera: Camera2D = player.get_node("Camera")
	camera.limit_left = int(-half.x)
	camera.limit_top = int(-half.y)
	camera.limit_right = int(half.x)
	camera.limit_bottom = int(half.y)


func _draw() -> void:
	var half := MAP_SIZE / 2.0
	draw_rect(Rect2(-half, MAP_SIZE), Color(0.24, 0.27, 0.24))
	if show_grid:
		var color := Color(1, 1, 1, 0.07)
		for x in range(int(-half.x), int(half.x) + 1, grid_step):
			draw_line(Vector2(x, -half.y), Vector2(x, half.y), color, 2.0)
		for y in range(int(-half.y), int(half.y) + 1, grid_step):
			draw_line(Vector2(-half.x, y), Vector2(half.x, y), color, 2.0)
	draw_rect(Rect2(-half, MAP_SIZE), Color(0.6, 0.1, 0.1), false, 16.0)

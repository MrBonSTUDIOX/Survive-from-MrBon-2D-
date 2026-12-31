extends Node2D

const SQUARES := 5
const SQUARE_SIZE := 512
const MAP_SIZE := Vector2(SQUARES * SQUARE_SIZE, SQUARES * SQUARE_SIZE)
const CAMERA_MARGIN := 320

@onready var characters: Array = [$World/Player, $World/MrBon]
@onready var joystick: Control = $UI/Joystick
@onready var sprint: Control = $UI/Sprint
@onready var picker: Control = $UI/Picker

var selected := 0


func _ready() -> void:
	var half := MAP_SIZE / 2.0
	for character in characters:
		character.map_rect = Rect2(-half, MAP_SIZE)
		character.joystick = joystick
		character.sprint_button = sprint
		var camera: Camera2D = character.camera
		camera.limit_left = int(-half.x) - CAMERA_MARGIN
		camera.limit_top = int(-half.y) - CAMERA_MARGIN
		camera.limit_right = int(half.x) + CAMERA_MARGIN
		camera.limit_bottom = int(half.y) + CAMERA_MARGIN
	$UI/CharacterButton.pressed.connect(_open_picker)
	picker.chosen.connect(select)
	select(0)


func select(index: int) -> void:
	selected = index
	for i in characters.size():
		characters[i].controlled = i == index
	var camera: Camera2D = characters[index].camera
	camera.make_current()
	camera.reset_smoothing()


func _open_picker() -> void:
	joystick._reset()
	sprint.release()
	picker.open(characters, selected)


func _draw() -> void:
	var half := MAP_SIZE / 2.0
	for x in SQUARES:
		for y in SQUARES:
			var rect := Rect2(-half + Vector2(x, y) * SQUARE_SIZE, Vector2(SQUARE_SIZE, SQUARE_SIZE))
			var color := Color(0.30, 0.55, 0.32) if (x + y) % 2 == 0 else Color(0.26, 0.48, 0.28)
			draw_rect(rect, color)
			draw_rect(rect, Color(0.85, 0.9, 0.85, 0.8), false, 6.0)

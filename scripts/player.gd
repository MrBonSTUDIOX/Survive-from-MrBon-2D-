extends Node2D

const IDLE := preload("res://assets/sprites/mrbon_idle.png")
const WALK: Array[Texture2D] = [
	preload("res://assets/sprites/mrbon_walk_1.png"),
	preload("res://assets/sprites/mrbon_walk_2.png"),
]
const FOOTSTEPS := preload("res://audio/footsteps.ogg")

@export var speed := 320.0  # pixels per second
@export_range(0.0, 0.9) var gamepad_deadzone := 0.2
@export_range(-40.0, 12.0) var footsteps_volume_db := 0.0
@export var frame_time := 0.5  # seconds per walking image
## The art faces right. Enable to mirror it when walking left.
@export var flip_when_moving_left := false

var map_rect := Rect2(-20000, -20000, 40000, 40000)
var joystick: Control
## Extra analog input (future OpenXR thumbstick). Vector2 with length 0..1.
var external_input := Vector2.ZERO

var _walking := false
var _frame := 0
var _timer := 0.0

@onready var sprite: Sprite2D = $Sprite
@onready var steps: AudioStreamPlayer = $Footsteps


func _ready() -> void:
	var stream: AudioStreamOggVorbis = FOOTSTEPS
	stream.loop = true
	steps.stream = stream
	steps.volume_db = footsteps_volume_db
	sprite.texture = IDLE


func _physics_process(delta: float) -> void:
	var direction := _read_input()
	var before := position
	position = (position + direction * speed * delta).clamp(map_rect.position, map_rect.end)
	var moving := position.distance_squared_to(before) > 0.0001
	_update_walk(moving, delta)
	if flip_when_moving_left and absf(direction.x) > 0.1:
		sprite.flip_h = direction.x < 0.0


func _read_input() -> Vector2:
	var keys := Vector2(
		_axis(KEY_A, KEY_LEFT, KEY_D, KEY_RIGHT),
		_axis(KEY_W, KEY_UP, KEY_S, KEY_DOWN)
	)
	var total := keys.normalized() + external_input
	if joystick:
		total += joystick.value
	for device in Input.get_connected_joypads():
		var stick := Vector2(
			Input.get_joy_axis(device, JOY_AXIS_LEFT_X),
			Input.get_joy_axis(device, JOY_AXIS_LEFT_Y)
		)
		var length := stick.length()
		if length > gamepad_deadzone:
			total += stick / length * minf((length - gamepad_deadzone) / (1.0 - gamepad_deadzone), 1.0)
	# Diagonal is never faster than straight movement.
	return total.limit_length(1.0)


func _axis(neg_a: Key, neg_b: Key, pos_a: Key, pos_b: Key) -> float:
	var value := 0.0
	if Input.is_physical_key_pressed(neg_a) or Input.is_physical_key_pressed(neg_b):
		value -= 1.0
	if Input.is_physical_key_pressed(pos_a) or Input.is_physical_key_pressed(pos_b):
		value += 1.0
	return value


func _update_walk(moving: bool, delta: float) -> void:
	if moving != _walking:
		_walking = moving
		_frame = 0
		_timer = 0.0
		if moving:
			sprite.texture = WALK[0]
			steps.play()
		else:
			sprite.texture = IDLE
			steps.stop()
		return
	if not moving:
		return
	_timer += delta
	if _timer >= frame_time:
		_timer -= frame_time
		_frame = 1 - _frame
		sprite.texture = WALK[_frame]

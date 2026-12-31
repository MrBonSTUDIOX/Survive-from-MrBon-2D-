extends Node2D

## Shared movement and animation for MrBon and the player.

@export var display_name := "Character"
@export var idle_texture: Texture2D
@export var walk_1_texture: Texture2D
@export var walk_2_texture: Texture2D
@export var footsteps: AudioStream
@export var walk_speed := 320.0  # pixels per second
@export var run_speed := 520.0
@export var walk_frame_time := 0.5
@export var run_frame_time := 0.3
@export_range(-40.0, 12.0) var footsteps_volume_db := 0.0
@export_range(0.0, 0.9) var gamepad_deadzone := 0.2

## Body box relative to the node, used as hurtbox (and MrBon's attack hitbox).
@export var body_box := Rect2(-24, -20, 48, 108)

var speed_scale := 1.0
## Full visible body: blocks walls and receives damage.
var health := 100.0
var max_health := 100.0
var dead := false
var map_rect := Rect2(-1280, -1280, 2560, 2560)
## True for the character the user is playing now.
var controlled := false
var joystick: Control
var sprint_button: Control
## Extra analog input (future OpenXR thumbstick).
var external_input := Vector2.ZERO
## Movement for a character that is not controlled (future monster behaviour).
var ai_input := Vector2.ZERO
var ai_running := false

var _walking := false
var _running := false
var _frame := 0
var _timer := 0.0

@onready var sprite: Sprite2D = $Sprite
@onready var steps: AudioStreamPlayer = $Footsteps
@onready var camera: Camera2D = $Camera


func _ready() -> void:
	if footsteps is AudioStreamOggVorbis:
		(footsteps as AudioStreamOggVorbis).loop = true
	steps.stream = footsteps
	steps.volume_db = footsteps_volume_db
	sprite.texture = idle_texture


func _physics_process(delta: float) -> void:
	var direction := _read_input() if controlled else ai_input.limit_length(1.0)
	var running := _wants_run() if controlled else ai_running
	var before := position
	var speed := (run_speed if running else walk_speed) * speed_scale
	position = confine(position + direction * speed * delta)
	var moving := position.distance_squared_to(before) > 0.0001
	# The art faces right. Vertical movement and standing keep the last facing.
	if direction.x > 0.1:
		sprite.flip_h = false
	elif direction.x < -0.1:
		sprite.flip_h = true
	_update_animation(moving, moving and running, delta)


## Keeps the whole body inside the walls.
func confine(point: Vector2) -> Vector2:
	return point.clamp(map_rect.position - body_box.position, map_rect.end - body_box.end)


func knockback(offset: Vector2) -> void:
	position = confine(position + offset)


func facing() -> float:
	return -1.0 if sprite.flip_h else 1.0


func attack_box() -> Rect2:
	var x := body_box.end.x if facing() > 0.0 else body_box.position.x - 70.0
	return Rect2(position + Vector2(x, body_box.position.y), Vector2(70, body_box.size.y))


func swing() -> void:
	var tween := create_tween()
	tween.tween_property(sprite, "rotation", 0.3 * facing(), 0.08)
	tween.tween_property(sprite, "rotation", 0.0, 0.15)


func set_dead(value: bool) -> void:
	dead = value
	visible = not value
	set_physics_process(not value)
	if value:
		_walking = false
		steps.stop()
	else:
		health = max_health
		sprite.texture = idle_texture


func hurtbox() -> Rect2:
	return Rect2(position + body_box.position, body_box.size)


func _wants_run() -> bool:
	if Input.is_physical_key_pressed(KEY_SHIFT):
		return true
	if sprint_button and sprint_button.held:
		return true
	for device in Input.get_connected_joypads():
		if Input.is_joy_button_pressed(device, JOY_BUTTON_A):
			return true
	return false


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


func _update_animation(moving: bool, running: bool, delta: float) -> void:
	if moving != _walking:
		_walking = moving
		_running = running
		_frame = 0
		_timer = 0.0
		if moving:
			sprite.texture = walk_1_texture
			steps.play()
		else:
			sprite.texture = idle_texture
			steps.stop()
		return
	if not moving:
		return
	if running != _running:
		_running = running
		_timer = 0.0
	_timer += delta
	var interval := run_frame_time if running else walk_frame_time
	if _timer >= interval:
		_timer -= interval
		_frame = 1 - _frame
		sprite.texture = walk_2_texture if _frame == 1 else walk_1_texture

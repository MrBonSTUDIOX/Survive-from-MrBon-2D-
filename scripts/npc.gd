extends Area2D

## Standing NPC with health. Same combat interface as a character.
var body_box := Rect2(-70, -108, 140, 197)
var health := 100.0
var max_health := 100.0
var dead := false
var map_rect := Rect2(-1280, -1280, 2560, 2560)


func setup(texture: Texture2D) -> void:
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = body_box.size
	shape.shape = rectangle
	shape.position = body_box.get_center()
	add_child(shape)
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.scale = Vector2(0.5, 0.5)
	sprite.modulate = Color(0.6, 0.6, 0.6)
	add_child(sprite)


func hurtbox() -> Rect2:
	return Rect2(position + body_box.position, body_box.size)


func knockback(offset: Vector2) -> void:
	position = (position + offset).clamp(map_rect.position - body_box.position, map_rect.end - body_box.end)


func set_dead(value: bool) -> void:
	dead = value
	visible = not value
	if not value:
		health = max_health

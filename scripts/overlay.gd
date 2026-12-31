extends Node2D

## Draws hitboxes and ESP in world space.
var main: Node2D


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if main == null or main.dead:
		return
	var targets := [
		[main.player, main.player.hurtbox(), Color(0.2, 0.5, 1), "PLAYER"],
		[main.mrbon, main.mrbon.hurtbox(), Color(1, 0.15, 0.15), "MrBon"],
		[main.npc, main.npc_box(), Color(0.65, 0.65, 0.65), "NPC"],
	]
	var font := ThemeDB.fallback_font
	for t in targets:
		var box: Rect2 = t[1]
		if main.show_hitboxes:
			draw_rect(box, Color(0.2, 1, 0.3), false, 3.0)
			if t[0] == main.mrbon:
				draw_rect(box.grow(4.0), Color(1, 0.9, 0.1), false, 3.0)
		if main.show_esp:
			var color: Color = t[2]
			if t[0] != main.player:
				draw_line(main.player.position, t[0].position, color, 3.0)
			draw_rect(box.grow(12.0), color, false, 2.0)
			draw_string(font, t[0].position + Vector2(-80, -150), t[3],
				HORIZONTAL_ALIGNMENT_CENTER, 160, 28, color)

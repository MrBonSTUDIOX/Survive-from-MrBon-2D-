extends Node2D

## Health bars, hitboxes and ESP in world space.
var main: Node2D


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if main == null or main.game_over:
		return
	var targets := [
		[main.player, Color(0.2, 0.5, 1), "PLAYER"],
		[main.mrbon, Color(1, 0.15, 0.15), "MrBon"],
		[main.npc, Color(0.65, 0.65, 0.65), "NPC"],
	]
	var font := ThemeDB.fallback_font
	for t in targets:
		var who: Node2D = t[0]
		if who.dead:
			continue
		var box: Rect2 = who.hurtbox()
		if who != main.mrbon or not main.mrbon_invulnerable:
			var back := Rect2(who.position.x - 50, box.position.y - 20, 100, 10)
			draw_rect(back, Color.BLACK)
			draw_rect(Rect2(back.position, Vector2(who.health, 10)), Color(0.9, 0.15, 0.15))
		if main.show_hitboxes:
			draw_rect(box, Color(0.2, 1, 0.3), false, 3.0)
			if who != main.npc:
				draw_rect(who.attack_box(), Color(1, 0.9, 0.1), false, 3.0)
		if main.show_esp:
			if who != main.player and not main.player.dead:
				draw_line(main.player.position, who.position, t[1], 3.0)
			draw_rect(box.grow(10), t[1], false, 2.0)
			draw_string(font, Vector2(who.position.x - 80, box.position.y - 30), t[2],
				HORIZONTAL_ALIGNMENT_CENTER, 160, 28, t[1])

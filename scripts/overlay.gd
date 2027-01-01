extends Node2D

## Health bars, hitboxes and ESP in world space.
var main: Node2D


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if main == null or main.game_over:
		return
	var font := ThemeDB.fallback_font
	for who in main.actors:
		var color := Color(0.65, 0.65, 0.65)
		var title := "NPC"
		if who == main.mrbon:
			color = Color(1, 0.15, 0.15)
			title = "MrBon"
		elif who in main.players:
			color = Color(0.2, 0.5, 1)
			title = "PLAYER"
		elif who == main.fearful:
			title = "FEARFUL"
		if who.dead:
			continue
		var box: Rect2 = who.hurtbox()
		if who != main.mrbon or (main.mode == "sandbox" and not main.mrbon_invulnerable):
			var back := Rect2(who.position.x - 50, box.position.y - 20, 100, 10)
			draw_rect(back, Color.BLACK)
			draw_rect(Rect2(back.position, Vector2(who.health, 10)), Color(0.9, 0.15, 0.15))
		if main.show_hitboxes:
			draw_rect(box, Color(0.2, 1, 0.3), false, 3.0)
			if who == main.mrbon or who in main.players:
				draw_rect(who.attack_box(), Color(1, 0.9, 0.1), false, 3.0)
		if main.show_esp:
			if who != main.player and not main.player.dead:
				draw_line(main.player.position, who.position, color, 3.0)
			draw_rect(box.grow(10), color, false, 2.0)
			draw_string(font, Vector2(who.position.x - 80, box.position.y - 30), title,
				HORIZONTAL_ALIGNMENT_CENTER, 160, 28, color)
		if who == main.fearful:
			for brain in main.brains:
				if brain.actor == who and brain.state == "frightened":
					draw_string(font, Vector2(who.position.x - 20, box.position.y - 50), "!",
						HORIZONTAL_ALIGNMENT_CENTER, 40, 56, Color.YELLOW)

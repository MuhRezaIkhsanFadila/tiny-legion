class_name RobotToken
extends Control

var card := {}
var team := "player"
var active := false
var hp := 1
var max_hp := 1
var bob_time := 0.0


func configure(p_card: Dictionary, p_owner: String, p_active: bool, p_hp: int, p_max_hp: int) -> void:
	card = p_card
	team = p_owner
	active = p_active
	hp = p_hp
	max_hp = maxi(1, p_max_hp)
	custom_minimum_size = Vector2(48, 52)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func _process(delta: float) -> void:
	bob_time += delta
	queue_redraw()


func _draw() -> void:
	var team_color := Color("4ee8e8") if team == "player" else Color("ff5c96")
	var dark := team_color.darkened(0.55)
	var light := team_color.lightened(0.35)
	var bob := sin(bob_time * 2.5) * 1.5
	var center := Vector2(size.x * 0.5, 24 + bob)
	# Ground shadow and active chevron make state readable without color alone.
	_draw_oval(Vector2(center.x, 43), Vector2(16, 4), Color(0, 0, 0, 0.45))
	if active:
		var pulse := 1.0 + sin(bob_time * 5.0) * 0.08
		draw_arc(center, 22 * pulse, 0, TAU, 28, Color("ffd65a"), 2)
		draw_colored_polygon(PackedVector2Array([Vector2(center.x, 0), Vector2(center.x - 6, 8), Vector2(center.x + 6, 8)]), Color("ffd65a"))
	# Legs, arms, torso, and head use offset layers for a compact pseudo-3D look.
	draw_rect(Rect2(center + Vector2(-11, 10), Vector2(8, 14)), dark, true)
	draw_rect(Rect2(center + Vector2(3, 10), Vector2(8, 14)), dark, true)
	draw_rect(Rect2(center + Vector2(-19, -5), Vector2(7, 20)), dark, true)
	draw_rect(Rect2(center + Vector2(12, -5), Vector2(7, 20)), dark, true)
	draw_colored_polygon(PackedVector2Array([center + Vector2(-15,-9), center + Vector2(13,-9), center + Vector2(16,13), center + Vector2(-12,13)]), dark)
	draw_colored_polygon(PackedVector2Array([center + Vector2(-12,-11), center + Vector2(15,-11), center + Vector2(13,10), center + Vector2(-15,10)]), team_color)
	draw_rect(Rect2(center + Vector2(-11, -24), Vector2(24, 14)), dark, true)
	draw_rect(Rect2(center + Vector2(-13, -26), Vector2(24, 14)), light, true)
	draw_rect(Rect2(center + Vector2(-8, -22), Vector2(16, 5)), Color("bffcff"), true)
	var glyph := str(card.get("shape", "R"))
	draw_string(ThemeDB.fallback_font, center + Vector2(-4, 7), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("140d21"))
	var owner_text := "P" if team == "player" else "E"
	draw_rect(Rect2(size.x - 17, 3, 14, 14), Color("140d21"), true)
	draw_string(ThemeDB.fallback_font, Vector2(size.x - 14, 14), owner_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, team_color)
	# HP bar.
	draw_rect(Rect2(4, size.y - 6, size.x - 8, 4), Color("140d21"), true)
	draw_rect(Rect2(4, size.y - 6, (size.x - 8) * clampf(float(hp) / max_hp, 0, 1), 4), Color("5be37d"), true)


func _draw_oval(center: Vector2, radius: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in range(24):
		var angle := TAU * i / 24.0
		points.append(center + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	draw_colored_polygon(points, color)

class_name ArcadeBackdrop
extends Control

var mode: StringName = &"menu"


func configure(value: StringName) -> void:
	mode = value
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("090610"))
	var grid_color := Color(0.34, 0.22, 0.46, 0.13)
	for y in range(0, int(size.y), 32):
		draw_line(Vector2(0, y), Vector2(size.x, y), grid_color, 1)
	for x in range(0, int(size.x), 32):
		draw_line(Vector2(x, 0), Vector2(x, size.y), grid_color, 1)
	var accent := Color("4ee8e8") if mode in [&"placement", &"battle"] else Color("72449a")
	draw_line(Vector2(0, 4), Vector2(size.x, 4), accent, 3)
	draw_line(Vector2(0, size.y - 5), Vector2(size.x, size.y - 5), accent.darkened(0.35), 2)
	var corner := 42.0
	for origin in [Vector2(18, 18), Vector2(size.x - 18, 18), Vector2(18, size.y - 18), Vector2(size.x - 18, size.y - 18)]:
		var sx := 1.0 if origin.x < size.x * 0.5 else -1.0
		var sy := 1.0 if origin.y < size.y * 0.5 else -1.0
		draw_line(origin, origin + Vector2(corner * sx, 0), accent.darkened(0.15), 2)
		draw_line(origin, origin + Vector2(0, corner * sy), accent.darkened(0.15), 2)

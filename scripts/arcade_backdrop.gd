class_name ArcadeBackdrop
extends Control

var mode: StringName = &"menu"


func configure(value: StringName) -> void:
	mode = value
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("080a0d"))
	var grid_color := Color(0.3, 0.55, 0.6, 0.055)
	for y in range(0, int(size.y), 40):
		draw_line(Vector2(0, y), Vector2(size.x, y), grid_color, 1)
	for x in range(0, int(size.x), 40):
		draw_line(Vector2(x, 0), Vector2(x, size.y), grid_color, 1)
	var accent := Color("55dbe6") if mode in [&"placement", &"battle"] else Color("34444b")
	draw_line(Vector2(0, 1), Vector2(size.x, 1), Color(accent, 0.5), 1)
	var corner := 32.0
	for origin in [Vector2(18, 18), Vector2(size.x - 18, 18), Vector2(18, size.y - 18), Vector2(size.x - 18, size.y - 18)]:
		var sx := 1.0 if origin.x < size.x * 0.5 else -1.0
		var sy := 1.0 if origin.y < size.y * 0.5 else -1.0
		draw_line(origin, origin + Vector2(corner * sx, 0), Color(accent, 0.35), 1)
		draw_line(origin, origin + Vector2(0, corner * sy), Color(accent, 0.35), 1)

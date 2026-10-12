class_name CampusBuilding
extends Control

var building_name := "CAMPUS"
var direction := "north"


func configure(p_name: String, p_direction: String) -> void:
	building_name = p_name
	direction = p_direction
	set_meta("campus_building", true)
	set_meta("direction", direction)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(260, 58) if direction in ["north", "south"] else Vector2(68, 250)
	queue_redraw()


func _draw() -> void:
	var bounds := Rect2(Vector2.ZERO, size)
	var facade := bounds.grow(-4)
	draw_rect(Rect2(facade.position + Vector2(6, 8), facade.size), Color(0, 0, 0, 0.4), true)
	draw_rect(facade, Color("10171a"), true)
	draw_rect(facade, Color("ffffff16"), false, 1)
	var horizontal := direction in ["north", "south"]
	if horizontal:
		var roof_y: float = facade.position.y + (4.0 if direction == "north" else facade.size.y - 9.0)
		draw_rect(Rect2(facade.position.x - 3, roof_y, facade.size.x + 6, 6), Color("263238"), true)
		var window_y := facade.position.y + 19
		for i in range(8):
			var x := facade.position.x + 13 + i * ((facade.size.x - 26) / 8.0)
			draw_rect(Rect2(x, window_y, 16, 13), Color("345961"), true)
			draw_rect(Rect2(x, window_y, 16, 13), Color("65cbd329"), false, 1)
	else:
		var roof_x: float = facade.position.x + (4.0 if direction == "west" else facade.size.x - 9.0)
		draw_rect(Rect2(roof_x, facade.position.y - 3, 6, facade.size.y + 6), Color("263238"), true)
		for i in range(8):
			var y := facade.position.y + 13 + i * ((facade.size.y - 26) / 8.0)
			draw_rect(Rect2(facade.position.x + 19, y, 13, 16), Color("345961"), true)
			draw_rect(Rect2(facade.position.x + 19, y, 13, 16), Color("65cbd329"), false, 1)
	var font := ThemeDB.fallback_font
	var text_size := font.get_string_size(building_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 11)
	var text_pos := Vector2((size.x - text_size.x) * 0.5, size.y * 0.5 + 4)
	if not horizontal:
		text_pos = Vector2((size.x - text_size.x) * 0.5, size.y - 10)
	draw_rect(Rect2(text_pos - Vector2(7, 13), text_size + Vector2(14, 18)), Color("080a0ddd"), true)
	draw_string(font, text_pos, building_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("a9b6ba"))

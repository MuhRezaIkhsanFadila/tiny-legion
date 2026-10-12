class_name ArenaFrame
extends Control

# Bingkai arena kampus. Menggambar lantai, garis grid, dan empat massa gedung
# dalam SATU control sehingga arena selalu menyatu dan tidak pernah terhimpit
# oleh widget gedung terpisah.
#
# Hanya visual: tidak menyimpan atau mengubah state gameplay.

const BUILDINGS := {
	"north": "HUKUM",
	"south": "FTI",
	"west": "FISIP",
	"east": "STUDI ISLAM",
}

var cell_size := 68.0
var columns := 8
var rows := 4
var frame_thickness := 74.0


func configure(p_columns: int, p_rows: int, p_cell_size: float) -> void:
	columns = p_columns
	rows = p_rows
	cell_size = p_cell_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func court_size() -> Vector2:
	return Vector2(columns * cell_size, rows * cell_size)


func total_size() -> Vector2:
	return court_size() + Vector2(frame_thickness * 2.0, frame_thickness * 2.0)


func court_rect() -> Rect2:
	return Rect2(Vector2(frame_thickness, frame_thickness), court_size())


func _draw() -> void:
	var court := court_rect()
	# Ground plate behind the whole campus.
	draw_rect(Rect2(Vector2.ZERO, size), Color("0a0f12"), true)
	# Court floor with subtle depth gradient bands.
	draw_rect(court.grow(10.0), Color("0c1518"), true)
	draw_rect(court, Color("122126"), true)
	var band := court.size.y / float(rows)
	for i in range(rows):
		var band_color := Color("16282d") if i % 2 == 0 else Color("132227")
		draw_rect(Rect2(court.position + Vector2(0, i * band), Vector2(court.size.x, band)), band_color, true)
	# Court border.
	draw_rect(court, Color("6fd3dd40"), false, 1.0)
	# Interior lines.
	for c in range(1, columns):
		var x := court.position.x + c * cell_size
		draw_line(Vector2(x, court.position.y), Vector2(x, court.end.y), Color("6fd3dd22"), 1.0)
	for r in range(1, rows):
		var y := court.position.y + r * cell_size
		draw_line(Vector2(court.position.x, y), Vector2(court.end.x, y), Color("6fd3dd22"), 1.0)
	# Center line marks team halves.
	var mid_x := court.position.x + 4 * cell_size
	draw_line(Vector2(mid_x, court.position.y), Vector2(mid_x, court.end.y), Color("edb95b3a"), 1.0)
	_draw_building("north", Rect2(court.position.x, 6.0, court.size.x, frame_thickness - 16.0))
	_draw_building("south", Rect2(court.position.x, court.end.y + 10.0, court.size.x, frame_thickness - 16.0))
	_draw_building("west", Rect2(6.0, court.position.y, frame_thickness - 16.0, court.size.y))
	_draw_building("east", Rect2(court.end.x + 10.0, court.position.y, frame_thickness - 16.0, court.size.y))


func _draw_building(direction: String, rect: Rect2) -> void:
	var horizontal := direction in ["north", "south"]
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	# Mass with depth shadow and roofline.
	draw_rect(Rect2(rect.position + Vector2(4, 5), rect.size), Color(0, 0, 0, 0.45), true)
	draw_rect(rect, Color("141d21"), true)
	draw_rect(rect, Color("ffffff14"), false, 1.0)
	if horizontal:
		var roof_y := rect.position.y + (2.0 if direction == "north" else rect.size.y - 7.0)
		draw_rect(Rect2(rect.position.x - 2.0, roof_y, rect.size.x + 4.0, 5.0), Color("29363c"), true)
		var count := maxi(4, int(rect.size.x / 42.0))
		var step := rect.size.x / float(count)
		for i in range(count):
			var wx := rect.position.x + step * i + step * 0.5 - 7.0
			var wy := rect.position.y + 20.0
			draw_rect(Rect2(wx, wy, 14.0, minf(14.0, rect.size.y - 26.0)), Color("35606a"), true)
			draw_rect(Rect2(wx, wy, 14.0, minf(14.0, rect.size.y - 26.0)), Color("7fe3ed26"), false, 1.0)
	else:
		var roof_x := rect.position.x + (2.0 if direction == "west" else rect.size.x - 7.0)
		draw_rect(Rect2(roof_x, rect.position.y - 2.0, 5.0, rect.size.y + 4.0), Color("29363c"), true)
		var count := maxi(3, int(rect.size.y / 46.0))
		var step := rect.size.y / float(count)
		for i in range(count):
			var wy := rect.position.y + step * i + step * 0.5 - 8.0
			var wx := rect.position.x + 22.0
			draw_rect(Rect2(wx, wy, minf(14.0, rect.size.x - 28.0), 16.0), Color("35606a"), true)
			draw_rect(Rect2(wx, wy, minf(14.0, rect.size.x - 28.0), 16.0), Color("7fe3ed26"), false, 1.0)
	_draw_plate(BUILDINGS.get(direction, "CAMPUS"), rect, horizontal)


func _draw_plate(text: String, rect: Rect2, horizontal: bool) -> void:
	var font := ThemeDB.fallback_font
	var font_size := 12
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var plate := Rect2(Vector2.ZERO, text_size + Vector2(18, 16))
	if horizontal:
		plate.position = Vector2(rect.position.x + (rect.size.x - plate.size.x) * 0.5, rect.position.y + (rect.size.y - plate.size.y) * 0.5)
	else:
		plate.position = Vector2(rect.position.x + (rect.size.x - plate.size.x) * 0.5, rect.end.y - plate.size.y - 8.0)
	draw_rect(plate, Color("070a0ce8"), true)
	draw_rect(plate, Color("edb95b40"), false, 1.0)
	draw_string(font, plate.position + Vector2(9, plate.size.y - 5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("c8d6da"))

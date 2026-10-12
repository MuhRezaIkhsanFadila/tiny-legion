class_name HeroArt
extends Control

# Portrait robot prosedural per hero. Hanya visual: tidak menyimpan atau
# mengubah state gameplay apa pun.

const LOOKS := {
	"drone":     {"primary":"38d6c0", "secondary":"1b6f78", "accent":"c9fff6", "weapon":"ring",   "build":"light",  "eye":"single"},
	"bot":       {"primary":"9fb4c4", "secondary":"4d6373", "accent":"dff0ff", "weapon":"none",   "build":"standard","eye":"visor"},
	"sniper":    {"primary":"8fbf5a", "secondary":"435c2c", "accent":"e6ffb8", "weapon":"rifle",  "build":"slim",   "eye":"scope"},
	"blade":     {"primary":"ff6d5c", "secondary":"7a2b25", "accent":"ffd8a8", "weapon":"sword",  "build":"slim",   "eye":"visor"},
	"guard":     {"primary":"6aa8e8", "secondary":"2c4a73", "accent":"cfe6ff", "weapon":"shield", "build":"heavy",  "eye":"visor"},
	"artillery": {"primary":"e8b45a", "secondary":"7a5520", "accent":"ffe9b8", "weapon":"cannon", "build":"heavy",  "eye":"visor"},
	"titan":     {"primary":"b06ae8", "secondary":"5a2c7a", "accent":"efd8ff", "weapon":"fist",   "build":"colossus","eye":"single"},
	"bomber":    {"primary":"e8895a", "secondary":"7a3f20", "accent":"ffdcc0", "weapon":"bomb",   "build":"round",  "eye":"visor"},
}

var card := {}
var level := 1
var team := "player"
var idle_time := 0.0


func configure(p_card: Dictionary, p_level: int, p_team: String) -> void:
	card = p_card
	level = maxi(1, p_level)
	team = p_team
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(96, 96)
	queue_redraw()


func _process(delta: float) -> void:
	idle_time += delta
	queue_redraw()


func look() -> Dictionary:
	return LOOKS.get(str(card.get("id", "")), LOOKS.bot)


func draw_round_rect(rect: Rect2, color: Color, radius := 3.0) -> void:
	draw_rect(rect, color, true)
	draw_rect(Rect2(rect.position.x, rect.position.y - 1, rect.size.x, radius * 2), color, true)
	draw_rect(Rect2(rect.position.x, rect.end.y - radius * 2 + 1, rect.size.x, radius * 2), color, true)


func _draw() -> void:
	var look := look()
	var primary := Color(team_color(look))
	var secondary := Color(look.secondary)
	var accent := Color(look.accent)
	var bob := sin(idle_time * 2.2) * 1.6
	var unit_scale := minf(size.x, size.y) / 110.0
	var origin := Vector2(size.x * 0.5, size.y * 0.62 + bob)

	# Backdrop pedestal so portraits read on any panel.
	draw_circle(Vector2(size.x * 0.5, size.y * 0.5), minf(size.x, size.y) * 0.46, Color(secondary, 0.18))
	draw_circle(Vector2(size.x * 0.5, size.y * 0.5), minf(size.x, size.y) * 0.46, Color(accent, 0.16), false, 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(unit_scale, unit_scale))
	var o := origin / unit_scale
	var build := str(look.build)
	var torso_w := 34.0
	var torso_h := 34.0
	var head_r := 15.0
	var leg_len := 26.0
	if build == "light":
		torso_w = 26.0
		torso_h = 28.0
		head_r = 12.0
		leg_len = 22.0
	elif build == "slim":
		torso_w = 28.0
		torso_h = 32.0
		head_r = 13.0
	elif build == "heavy":
		torso_w = 44.0
		torso_h = 36.0
		head_r = 15.0
		leg_len = 22.0
	elif build == "colossus":
		torso_w = 54.0
		torso_h = 44.0
		head_r = 15.0
		leg_len = 26.0
	elif build == "round":
		torso_w = 42.0
		torso_h = 38.0
		head_r = 16.0

	# Shadow.
	draw_colored_polygon(_oval(Vector2(o.x, o.y + leg_len + 6), Vector2(torso_w * 0.62, 7)), Color(0, 0, 0, 0.45))

	# Legs.
	var leg_offset := torso_w * 0.26
	draw_rect(Rect2(o + Vector2(-leg_offset - 7, torso_h * 0.4), Vector2(13, leg_len)), secondary, true)
	draw_rect(Rect2(o + Vector2(leg_offset - 6, torso_h * 0.4), Vector2(13, leg_len)), secondary.darkened(0.12), true)
	draw_rect(Rect2(o + Vector2(-leg_offset - 9, torso_h * 0.4 + leg_len), Vector2(17, 7)), Color("1a1f24"), true)
	draw_rect(Rect2(o + Vector2(leg_offset - 8, torso_h * 0.4 + leg_len), Vector2(17, 7)), Color("1a1f24"), true)

	# Arms.
	draw_rect(Rect2(o + Vector2(-torso_w * 0.5 - 11, -6), Vector2(11, torso_h * 0.85)), secondary, true)
	draw_rect(Rect2(o + Vector2(torso_w * 0.5, -6), Vector2(11, torso_h * 0.85)), secondary.darkened(0.12), true)

	# Torso plates.
	draw_colored_polygon(PackedVector2Array([
		o + Vector2(-torso_w * 0.5, -torso_h * 0.5),
		o + Vector2(torso_w * 0.5, -torso_h * 0.5),
		o + Vector2(torso_w * 0.42, torso_h * 0.42),
		o + Vector2(-torso_w * 0.42, torso_h * 0.42),
	]), secondary)
	draw_colored_polygon(PackedVector2Array([
		o + Vector2(-torso_w * 0.40, -torso_h * 0.46),
		o + Vector2(torso_w * 0.40, -torso_h * 0.46),
		o + Vector2(torso_w * 0.32, torso_h * 0.30),
		o + Vector2(-torso_w * 0.32, torso_h * 0.30),
	]), primary)
	# Chest core.
	draw_circle(o + Vector2(0, -2), torso_w * 0.16, accent)
	draw_circle(o + Vector2(0, -2), torso_w * 0.16, Color(0, 0, 0, 0.35), false, 1.0)

	# Shoulder pads.
	draw_rect(Rect2(o + Vector2(-torso_w * 0.5 - 14, -10), Vector2(16, 12)), primary.darkened(0.15), true)
	draw_rect(Rect2(o + Vector2(torso_w * 0.5 - 2, -10), Vector2(16, 12)), primary.darkened(0.15), true)

	# Head.
	var head_y := -torso_h * 0.5 - head_r - 2
	draw_circle(o + Vector2(0, head_y), head_r + 2, secondary)
	draw_circle(o + Vector2(0, head_y), head_r, primary)
	var eye := str(look.eye)
	if eye == "single":
		draw_circle(o + Vector2(0, head_y), 4.6, accent)
		draw_circle(o + Vector2(0, head_y), 6.4, Color(accent, 0.35), false, 1.0)
	elif eye == "scope":
		draw_rect(Rect2(o + Vector2(-8, head_y - 3), Vector2(16, 6)), Color("10151a"), true)
		draw_circle(o + Vector2(0, head_y), 3.0, accent)
	elif eye == "visor":
		draw_rect(Rect2(o + Vector2(-10, head_y - 3), Vector2(20, 6)), accent, true)
		draw_rect(Rect2(o + Vector2(-10, head_y - 3), Vector2(20, 6)), Color(0, 0, 0, 0.25), false, 1.0)

	# Weapon.
	match str(look.weapon):
		"sword":
			draw_colored_polygon(PackedVector2Array([
				o + Vector2(torso_w * 0.5 + 14, -14),
				o + Vector2(torso_w * 0.5 + 22, -22),
				o + Vector2(torso_w * 0.5 + 40, 22),
				o + Vector2(torso_w * 0.5 + 32, 30),
			]), accent)
			draw_rect(Rect2(o + Vector2(torso_w * 0.5 + 10, -2), Vector2(14, 6)), Color("2a2f34"), true)
		"rifle":
			draw_rect(Rect2(o + Vector2(torso_w * 0.5 + 6, -4), Vector2(44, 8)), Color("22282e"), true)
			draw_rect(Rect2(o + Vector2(torso_w * 0.5 + 14, -8), Vector2(14, 5)), accent, true)
		"shield":
			draw_colored_polygon(PackedVector2Array([
				o + Vector2(-torso_w * 0.5 - 26, -18),
				o + Vector2(-torso_w * 0.5 - 6, -22),
				o + Vector2(-torso_w * 0.5 - 6, 22),
				o + Vector2(-torso_w * 0.5 - 26, 14),
			]), accent.darkened(0.15))
			draw_circle(o + Vector2(-torso_w * 0.5 - 16, 0), 7.0, primary)
		"cannon":
			draw_rect(Rect2(o + Vector2(-torso_w * 0.5 - 4, -22), Vector2(18, 14)), Color("2a2f34"), true)
			draw_rect(Rect2(o + Vector2(torso_w * 0.5 - 14, -22), Vector2(18, 14)), Color("2a2f34"), true)
			draw_rect(Rect2(o + Vector2(-torso_w * 0.5 - 2, -26), Vector2(14, 5)), accent, true)
			draw_rect(Rect2(o + Vector2(torso_w * 0.5 - 12, -26), Vector2(14, 5)), accent, true)
		"bomb":
			draw_circle(o + Vector2(torso_w * 0.5 + 16, 6), 10.0, Color("22282e"))
			draw_circle(o + Vector2(torso_w * 0.5 + 13, 3), 3.0, accent)
		"fist":
			draw_rect(Rect2(o + Vector2(-torso_w * 0.5 - 20, -4), Vector2(16, 18)), accent.darkened(0.2), true)
			draw_rect(Rect2(o + Vector2(torso_w * 0.5 + 4, -4), Vector2(16, 18)), accent.darkened(0.2), true)
		"ring":
			draw_arc(o + Vector2(0, 2), torso_w * 0.9, 0.0, TAU, 28, Color(accent, 0.5), 2.0)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Level pips.
	for i in range(level):
		draw_circle(Vector2(9 + i * 9, size.y - 9), 3.2, Color("edb95b"))


func team_color(look: Dictionary) -> String:
	if team == "enemy":
		return Color(look.primary).lerp(Color("ff6d78"), 0.55).to_html(false)
	return look.primary


func _oval(center: Vector2, radius: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(26):
		var angle := TAU * i / 26.0
		points.append(center + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	return points

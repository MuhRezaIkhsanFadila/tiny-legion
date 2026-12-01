class_name CardDuelView
extends PanelContainer

const L = preload("res://scripts/locale.gd")

signal chosen(uid: String)
signal hovered(uid: String, active: bool)

const COLORS := {
	"panel": Color("1b2547"), "border": Color("2c3a6b"), "text": Color("f4f7ff"),
	"muted": Color("b4c0e0"), "cyan": Color("2ee6ff"), "amber": Color("ffd23f"),
	"coral": Color("ff5c9d"), "green": Color("3ee58f"), "sky": Color("6c8cff"),
}
const TYPE_COLORS := {"power": Color("ff7a3d"), "speed": Color("2ee6ff"), "technique": Color("9b8cff")}
const CARD_SIZE := Vector2(166, 250)
const ART_SIZE := Vector2(148, 84)
# Mode kompak untuk layar yang memuat dua baris kartu (arena + tray) di 720p.
const COMPACT_SIZE := Vector2(138, 182)
const COMPACT_ART := Vector2(120, 50)
# Mode mini untuk daftar deck di layar briefing (10 kartu sekaligus).
const MINI_SIZE := Vector2(104, 150)
const MINI_ART := Vector2(86, 40)

var uid := ""
var prediction_value: StringName = &""


func configure(instance: Dictionary, card: Dictionary, mode: StringName, prediction: StringName = &"") -> void:
	uid = str(instance.get("uid", ""))
	set_meta("uid", uid)
	set_meta("skill", card.get("skill", ""))
	set_meta("prediction", prediction)
	set_meta("selected", bool(instance.get("selected", false)))
	prediction_value = prediction
	for child in get_children():
		child.queue_free()
	var selected := bool(instance.get("selected", false))
	var used := bool(instance.get("used", false))
	var level := int(instance.get("level", 1))
	var compact := bool(instance.get("compact", false))
	var mini := bool(instance.get("mini", false))
	custom_minimum_size = MINI_SIZE if mini else (COMPACT_SIZE if compact else CARD_SIZE)
	add_theme_stylebox_override("panel", _card_style(mode, selected, used))
	modulate = Color(1, 1, 1, 0.72) if used else Color(1, 1, 1, 1)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 3 if compact else 5)
	add_child(column)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 6)
	column.add_child(header)
	var title := Label.new()
	title.name = "CardName"
	title.text = str(card.get("name", "UNKNOWN"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	title.add_theme_color_override("font_color", COLORS.text)
	title.add_theme_font_size_override("font_size", 11 if mini else (13 if compact else 15))
	header.add_child(title)
	var level_badge := Label.new()
	level_badge.name = "LevelBadge"
	level_badge.text = L.t("CARD_LEVEL") % level
	level_badge.add_theme_color_override("font_color", Color("2a1d05"))
	level_badge.add_theme_font_size_override("font_size", 11)
	level_badge.add_theme_stylebox_override("normal", _pill_style(COLORS.amber))
	header.add_child(level_badge)
	var art := HeroArt.new()
	art.name = "HeroArt"
	art.custom_minimum_size = MINI_ART if mini else (COMPACT_ART if compact else ART_SIZE)
	art.configure(card, level, "enemy" if mode == &"enemy" else "player")
	column.add_child(art)
	var type_color: Color = TYPE_COLORS.get(str(card.get("type", "")), COLORS.muted)
	var type_label := Label.new()
	type_label.name = "TypeBadge"
	type_label.text = str(card.get("type", "")).to_upper()
	type_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	type_label.add_theme_color_override("font_color", type_color)
	type_label.add_theme_font_size_override("font_size", 11)
	type_label.add_theme_stylebox_override("normal", _pill_style(Color(type_color, 0.22)))
	column.add_child(type_label)
	var stats := GridContainer.new()
	stats.name = "StatGrid"
	stats.columns = 2
	stats.add_theme_constant_override("h_separation", 10)
	stats.add_theme_constant_override("v_separation", 2)
	stats.visible = not mini
	column.add_child(stats)
	for entry in [["HP", card.get("hp", 0)], ["ATK", card.get("atk", 0)], ["INIT", card.get("init", 0)], ["RANGE", card.get("range", 0)]]:
		stats.add_child(_stat_row(str(entry[0]), str(entry[1])))
	var skill := Label.new()
	skill.name = "SkillLabel"
	skill.text = "i  %s" % str(card.get("skill", "none")).capitalize()
	skill.add_theme_font_size_override("font_size", 11)
	skill.tooltip_text = _skill_tooltip(str(card.get("skill", "")))
	skill.add_theme_color_override("font_color", COLORS.amber)
	skill.visible = not mini
	column.add_child(skill)
	if prediction != &"" and bool(instance.get("show_prediction", false)):
		var prediction_row := HBoxContainer.new()
		prediction_row.name = "Prediction"
		prediction_row.alignment = BoxContainer.ALIGNMENT_CENTER
		prediction_row.add_theme_constant_override("separation", 4)
		column.add_child(prediction_row)
		var prediction_color: Color = {&"advantageous": COLORS.green, &"balanced": COLORS.amber, &"risky": COLORS.coral}.get(prediction, COLORS.text)
		var prediction_icon := Label.new()
		prediction_icon.name = "PredictionIcon"
		prediction_icon.text = {&"advantageous": "↑", &"balanced": "—", &"risky": "!"}.get(prediction, "")
		prediction_icon.add_theme_color_override("font_color", prediction_color)
		prediction_icon.add_theme_font_size_override("font_size", 11)
		prediction_row.add_child(prediction_icon)
		var prediction_text := Label.new()
		prediction_text.name = "PredictionText"
		prediction_text.text = L.t("CARD_PREDICTION_ADVANTAGE") if prediction == &"advantageous" else (L.t("CARD_PREDICTION_BALANCED") if prediction == &"balanced" else L.t("CARD_PREDICTION_RISKY"))
		prediction_text.add_theme_color_override("font_color", prediction_color)
		prediction_text.add_theme_font_size_override("font_size", 11)
		prediction_row.add_child(prediction_text)
	if used:
		var used_tag := Label.new()
		used_tag.name = "UsedOverlay"
		used_tag.text = L.t("CARD_USED")
		used_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		used_tag.add_theme_color_override("font_color", COLORS.coral)
		used_tag.add_theme_font_size_override("font_size", 13)
		column.add_child(used_tag)
	if not gui_input.is_connected(_on_gui_input):
		gui_input.connect(_on_gui_input)
	if not mouse_entered.is_connected(_on_mouse_entered):
		mouse_entered.connect(_on_mouse_entered)
	if not mouse_exited.is_connected(_on_mouse_exited):
		mouse_exited.connect(_on_mouse_exited)


func _stat_row(label_text: String, value_text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var name_label := Label.new()
	name_label.text = label_text
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.add_theme_color_override("font_color", COLORS.muted)
	name_label.add_theme_font_size_override("font_size", 11)
	row.add_child(name_label)
	var value_label := Label.new()
	value_label.text = value_text
	value_label.add_theme_color_override("font_color", COLORS.text)
	value_label.add_theme_font_size_override("font_size", 11)
	row.add_child(value_label)
	return row


func _card_style(mode: StringName, selected: bool, used: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("1b2547") if not used else Color("141a33")
	style.border_color = COLORS.cyan if selected else (COLORS.coral if mode == &"enemy" else COLORS.border)
	style.set_border_width_all(3 if selected else 1)
	style.set_corner_radius_all(8)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	if selected:
		style.shadow_color = Color(0.18, 0.9, 1.0, 0.35)
		style.shadow_size = 8
	return style


func _pill_style(fill: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(4)
	style.content_margin_left = 5
	style.content_margin_right = 5
	style.content_margin_top = 1
	style.content_margin_bottom = 1
	return style


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		chosen.emit(uid)


func _on_mouse_entered() -> void:
	hovered.emit(uid, true)


func _on_mouse_exited() -> void:
	hovered.emit(uid, false)


func _skill_tooltip(skill: String) -> String:
	var key: String = {"overclock": "CARD_SKILL_OVERCLOCK", "bulwark": "CARD_SKILL_BULWARK", "marksman": "CARD_SKILL_MARKSMAN", "cleave": "CARD_SKILL_CLEAVE", "fortress": "CARD_SKILL_FORTRESS", "barrage": "CARD_SKILL_BARRAGE", "unbreakable": "CARD_SKILL_UNBREAKABLE", "demolition": "CARD_SKILL_DEMOLITION"}.get(skill, "")
	return L.t(key) if not key.is_empty() else ""

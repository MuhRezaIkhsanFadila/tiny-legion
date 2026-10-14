class_name CardDuelView
extends PanelContainer

signal chosen(uid: String)
signal hovered(uid: String, active: bool)

const COLORS := {"panel": Color("182832"), "border": Color("36505b"), "text": Color("edf4f5"), "muted": Color("93a5aa"), "cyan": Color("4fd1c5"), "amber": Color("f2be5c"), "coral": Color("e77c78"), "green": Color("70d69b")}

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
	custom_minimum_size = Vector2(166, 250)
	var selected := bool(instance.get("selected", false))
	var style := StyleBoxFlat.new()
	style.bg_color = COLORS.panel
	style.border_color = COLORS.cyan if selected else (COLORS.coral if mode == &"enemy" else COLORS.border)
	style.set_border_width_all(3 if selected else 1)
	style.set_corner_radius_all(8)
	add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	add_child(column)
	var title := Label.new()
	title.text = "%s  LV.%d" % [card.get("name", "UNKNOWN"), int(instance.get("level", 1))]
	title.add_theme_color_override("font_color", COLORS.text)
	column.add_child(title)
	var art := HeroArt.new()
	art.name = "HeroArt"
	art.configure(card, int(instance.get("level", 1)), "enemy" if mode == &"enemy" else "player")
	column.add_child(art)
	var type_label := Label.new()
	type_label.text = str(card.get("type", "")).to_upper()
	type_label.add_theme_color_override("font_color", COLORS.cyan)
	column.add_child(type_label)
	var stats := Label.new()
	stats.text = "HP %d   ATK %d\nINIT %d   RANGE %d" % [card.hp, card.atk, card.init, card.range]
	stats.add_theme_color_override("font_color", COLORS.muted)
	column.add_child(stats)
	var skill := Label.new()
	skill.text = str(card.get("skill", "none")).capitalize()
	skill.tooltip_text = _skill_tooltip(str(card.get("skill", "")))
	skill.add_theme_color_override("font_color", COLORS.amber)
	column.add_child(skill)
	if prediction != &"" and bool(instance.get("show_prediction", false)):
		var prediction_row := HBoxContainer.new()
		prediction_row.name = "Prediction"
		column.add_child(prediction_row)
		var prediction_color: Color = {&"advantageous": COLORS.green, &"balanced": COLORS.amber, &"risky": COLORS.coral}.get(prediction, COLORS.text)
		var prediction_icon := Label.new()
		prediction_icon.name = "PredictionIcon"
		prediction_icon.text = {&"advantageous": "↑", &"balanced": "—", &"risky": "!"}.get(prediction, "")
		prediction_icon.add_theme_color_override("font_color", prediction_color)
		prediction_row.add_child(prediction_icon)
		var prediction_text := Label.new()
		prediction_text.name = "PredictionText"
		prediction_text.text = {&"advantageous": "UNGGUL", &"balanced": "SEIMBANG", &"risky": "BERISIKO"}.get(prediction, "")
		prediction_text.add_theme_color_override("font_color", prediction_color)
		prediction_row.add_child(prediction_text)
	if bool(instance.get("used", false)):
		var used := Label.new()
		used.name = "UsedOverlay"
		used.text = "USED"
		used.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		used.add_theme_color_override("font_color", COLORS.coral)
		column.add_child(used)
	if not gui_input.is_connected(_on_gui_input):
		gui_input.connect(_on_gui_input)
	if not mouse_entered.is_connected(_on_mouse_entered):
		mouse_entered.connect(_on_mouse_entered)
	if not mouse_exited.is_connected(_on_mouse_exited):
		mouse_exited.connect(_on_mouse_exited)


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		chosen.emit(uid)


func _on_mouse_entered() -> void:
	hovered.emit(uid, true)


func _on_mouse_exited() -> void:
	hovered.emit(uid, false)


func _skill_tooltip(skill: String) -> String:
	return {"overclock": "Initiative counts twice", "bulwark": "HP contribution +30%", "marksman": "ATK +35% vs Power", "cleave": "Final power +20%", "fortress": "Caps enemy type advantage", "barrage": "Adds Range x3", "unbreakable": "Ignores disadvantage", "demolition": "Power +30%, HP -10%"}.get(skill, "")

extends Node

const ROWS := 4
const COLS := 8
const MAX_DEPLOYED := 4
const MAX_WAVES := 10
const MAX_ROUNDS := 50
const MAX_ROSTER := 8
const SAVE_PATH := "user://tiny_legion_run.json"
const SETTINGS_PATH := "user://tiny_legion_settings.json"
const COLORS := {
	"bg": Color("080a0d"),
	"panel": Color("10161b"),
	"panel_alt": Color("182126"),
	"border": Color("34444b"),
	"cyan": Color("55dbe6"),
	"pink": Color("ff6d78"),
	"gold": Color("edb95b"),
	"green": Color("69dfa0"),
	"text": Color("edf2f5"),
	"muted": Color("849298"),
}

const CARDS := [
	{"id":"drone", "name":"DRONE", "cost":1, "hp":3, "atk":1, "init":7, "range":1, "move":3, "ability":"FREEZE", "shape":"D", "skill":"overclock", "cooldown":2},
	{"id":"bot", "name":"BOT", "cost":2, "hp":8, "atk":2, "init":3, "range":1, "move":1, "ability":"-", "shape":"B", "skill":"bulwark", "cooldown":3},
	{"id":"sniper", "name":"SNIPER", "cost":2, "hp":4, "atk":3, "init":5, "range":3, "move":2, "ability":"POISON", "shape":"S", "skill":"marksman", "cooldown":3},
	{"id":"blade", "name":"BLADE", "cost":3, "hp":6, "atk":5, "init":6, "range":1, "move":3, "ability":"-", "shape":"X", "skill":"cleave", "cooldown":2},
	{"id":"guard", "name":"GUARD", "cost":4, "hp":14, "atk":3, "init":2, "range":1, "move":1, "ability":"TAUNT", "shape":"G", "skill":"bulwark", "cooldown":3},
	{"id":"artillery", "name":"ARTILLERY", "cost":4, "hp":5, "atk":4, "init":4, "range":3, "move":2, "ability":"SPLASH", "shape":"A", "skill":"barrage", "cooldown":3},
	{"id":"titan", "name":"TITAN", "cost":6, "hp":25, "atk":4, "init":1, "range":1, "move":1, "ability":"TAUNT", "shape":"T", "skill":"quake", "cooldown":4},
	{"id":"bomber", "name":"BOMBER", "cost":6, "hp":10, "atk":6, "init":3, "range":3, "move":2, "ability":"SPLASH", "shape":"O", "skill":"demolition", "cooldown":3},
]

const SKILLS := {
	"overclock": {"name":"OVERCLOCK", "desc":"Damage + freeze target, lalu bergerak gratis.", "name_en":"OVERCLOCK"},
	"bulwark": {"name":"BULWARK", "desc":"Pulihkan 40% HP maksimum unit ini.", "name_en":"BULWARK"},
	"marksman": {"name":"MARKSMAN", "desc":"Serangan 2x damage dan mengabaikan taunt.", "name_en":"MARKSMAN"},
	"cleave": {"name":"CLEAVE", "desc":"Damage target dan semua musuh di sekitarnya.", "name_en":"CLEAVE"},
	"barrage": {"name":"BARRAGE", "desc":"Damage semua musuh dalam jarak 2 dari target.", "name_en":"BARRAGE"},
	"quake": {"name":"QUAKE", "desc":"Damage semua musuh dalam jarak 1 dari unit ini.", "name_en":"QUAKE"},
	"demolition": {"name":"DEMOLITION", "desc":"Damage besar pada target dan kotak sekitarnya.", "name_en":"DEMOLITION"},
}

const TEXT := {
	"id": {
		"menu_new":"MAIN BARU", "menu_continue":"LANJUTKAN", "menu_quit":"KELUAR",
		"menu_sub":"TACTICAL CAMPUS ARENA", "language":"BAHASA: INDONESIA",
		"shop":"TOKO UNIT", "placement":"LAPANGAN KAMPUS // PENEMPATAN",
		"battle":"BATTLE", "move":"GERAK", "attack":"SERANG", "cancel":"BATAL",
		"end_turn":"AKHIRI GILIRAN", "continue":"LANJUT", "main_again":"MAIN LAGI",
		"back_menu":"KEMBALI KE MENU",
	},
	"en": {
		"menu_new":"NEW GAME", "menu_continue":"CONTINUE", "menu_quit":"QUIT",
		"menu_sub":"TACTICAL CAMPUS ARENA", "language":"LANGUAGE: ENGLISH",
		"shop":"UNIT SHOP", "placement":"CAMPUS FIELD // PLACEMENT",
		"battle":"BATTLE", "move":"MOVE", "attack":"ATTACK", "cancel":"CANCEL",
		"end_turn":"END TURN", "continue":"CONTINUE", "main_again":"PLAY AGAIN",
		"back_menu":"BACK TO MENU",
	},
}

var phase := "MENU"
var player_hp := 100
var coins := 5
var wave := 1
var roster: Array = []
var placement := {}
var shop: Array = []
var battle_units: Array = []
var turn_order: Array = []
var turn_index := 0
var round_number := 1
var active_unit = null
var selected_roster_id := -1
var action_mode := ""
var message := ""
var next_unit_id := 1
var language := "id"
var last_battle_outcome := ""

var root_ui: Control
var header: HBoxContainer
var content: Control
var footer_label: Label
var hp_label: Label
var coin_label: Label
var wave_label: Label
var phase_label: Label


func _ready() -> void:
	_configure_responsive_window()
	_load_settings()
	_build_shell()
	show_menu()
	get_viewport().size_changed.connect(_on_viewport_resized)
	set_process_unhandled_input(true)


func _unhandled_input(event: InputEvent) -> void:
	if phase != "BATTLE" or active_unit == null or active_unit.owner != "player":
		return
	if event.is_action_pressed("ui_cancel"):
		action_mode = ""
		message = "Pilihan dibatalkan."
		_render_battle()
		get_viewport().set_input_as_handled()


func _configure_responsive_window() -> void:
	var window := get_window()
	window.min_size = Vector2i(960, 540)
	window.content_scale_size = Vector2i(1280, 720)
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND


func _on_viewport_resized() -> void:
	var backdrop := get_node_or_null("ArcadeBackdrop")
	if backdrop != null:
		backdrop.queue_redraw()


func validate_layout_size(viewport_size: Vector2i) -> Dictionary:
	var supported := viewport_size.x >= 960 and viewport_size.y >= 540
	var design_ratio := 1280.0 / 720.0
	var current_ratio := float(viewport_size.x) / maxf(1.0, viewport_size.y)
	return {
		"ok": supported,
		"minimum_button_height": 44.0,
		"content_overflow": not supported or current_ratio < design_ratio * 0.72,
	}


func tr_key(key: String) -> String:
	return TEXT.get(language, TEXT.id).get(key, key)


func set_language(locale: String) -> void:
	if locale not in ["id", "en"]:
		return
	language = locale
	_save_settings()
	if root_ui != null:
		_render_current_phase()


func _save_settings() -> void:
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"language":language}))


func _load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS_PATH))
	if data is Dictionary and data.get("language", "id") in ["id", "en"]:
		language = data.language


func _build_shell() -> void:
	var bg := create_backdrop(&"menu")
	bg.name = "ArcadeBackdrop"
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	root_ui = VBoxContainer.new()
	root_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_ui.add_theme_constant_override("separation", 0)
	add_child(root_ui)

	header = HBoxContainer.new()
	header.custom_minimum_size.y = 72
	header.add_theme_constant_override("separation", 24)
	header.add_theme_stylebox_override("panel", _box(Color("0a0e12d9"), Color("ffffff18"), 1, 0))
	root_ui.add_child(header)
	_build_header()

	content = MarginContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("margin_left", 26)
	content.add_theme_constant_override("margin_right", 26)
	content.add_theme_constant_override("margin_top", 14)
	content.add_theme_constant_override("margin_bottom", 14)
	root_ui.add_child(content)

	var footer := PanelContainer.new()
	footer.custom_minimum_size.y = 48
	footer.add_theme_stylebox_override("panel", _box(Color("080b0ee8"), Color("ffffff17"), 1, 0))
	root_ui.add_child(footer)
	footer_label = Label.new()
	footer_label.text = "TINY LEGION // CAMPUS TACTICAL COMMAND"
	footer_label.add_theme_color_override("font_color", COLORS.muted)
	footer_label.add_theme_font_size_override("font_size", 14)
	footer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	footer.add_child(footer_label)


func _build_header() -> void:
	var brand := Label.new()
	brand.text = "  TINY  LEGION"
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brand.add_theme_color_override("font_color", COLORS.text)
	brand.add_theme_font_size_override("font_size", 25)
	brand.add_theme_constant_override("outline_size", 6)
	brand.add_theme_color_override("font_outline_color", COLORS.bg)
	header.add_child(brand)
	phase_label = _stat("PHASE", "MENU", COLORS.pink)
	hp_label = _stat("MARKAS", "HP 100", COLORS.green)
	coin_label = _stat("KOIN", "5", COLORS.gold)
	wave_label = _stat("WAVE", "1/10", COLORS.cyan)
	header.add_child(phase_label.get_parent().get_parent())
	header.add_child(hp_label.get_parent().get_parent())
	header.add_child(coin_label.get_parent().get_parent())
	header.add_child(wave_label.get_parent().get_parent())


func _stat(title: String, value: String, color: Color) -> Label:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(90, 54)
	panel.add_theme_stylebox_override("panel", _box(Color("0a0e12a8"), Color("ffffff16"), 1, 1))
	var box := VBoxContainer.new()
	panel.add_child(box)
	var small := Label.new()
	small.text = title
	small.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	small.add_theme_color_override("font_color", COLORS.muted)
	small.add_theme_font_size_override("font_size", 10)
	box.add_child(small)
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", 18)
	box.add_child(label)
	return label


func _box(fill: Color, border: Color, width: int, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 7
	style.content_margin_bottom = 7
	return style


func create_backdrop(mode: StringName) -> Control:
	var backdrop := ArcadeBackdrop.new()
	backdrop.configure(mode)
	return backdrop


func create_hd_panel(accent: Color, minimum := Vector2.ZERO) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = minimum
	var style := _box(Color("0b1015e6"), Color(accent, 0.42), 1, 2)
	style.shadow_color = Color(0, 0, 0, 0.4)
	style.shadow_size = 12
	style.shadow_offset = Vector2(0, 8)
	panel.add_theme_stylebox_override("panel", style)
	panel.set_meta("hd_component", true)
	return panel


func create_badge(text: String, color: Color) -> Label:
	var badge := Label.new()
	badge.text = "  %s  " % text.to_upper()
	badge.add_theme_font_size_override("font_size", 11)
	badge.add_theme_color_override("font_color", color)
	badge.add_theme_stylebox_override("normal", _box(Color(color, 0.08), Color(color, 0.55), 1, 1))
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return badge


func create_section_header(title: String, kicker := "") -> VBoxContainer:
	var block := VBoxContainer.new()
	block.add_theme_constant_override("separation", 1)
	if not kicker.is_empty():
		var small := Label.new()
		small.text = kicker.to_upper()
		small.add_theme_font_size_override("font_size", 10)
		small.add_theme_color_override("font_color", COLORS.cyan)
		block.add_child(small)
	var heading := Label.new()
	heading.text = title
	heading.add_theme_font_size_override("font_size", 23)
	heading.add_theme_color_override("font_color", COLORS.text)
	heading.add_theme_constant_override("outline_size", 5)
	heading.add_theme_color_override("font_outline_color", Color("090610"))
	block.add_child(heading)
	return block


func _clear_content() -> void:
	# Headless test kadang memanggil render sebelum _ready(), jadi shell
	# dibangun tepat waktu di sini.
	_build_test_shell_if_needed()
	if content == null:
		return
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()


func _mount_phase(root: Control) -> Control:
	root.set_meta("hd_layout", true)
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if content == null:
		return root
	content.add_child(root)
	var backdrop := get_node_or_null("ArcadeBackdrop") as ArcadeBackdrop
	if backdrop != null:
		backdrop.configure(StringName(phase.to_lower().replace(" ", "_")))
	return root


func render_phase_for_test(target_phase: String) -> Control:
	_build_test_shell_if_needed()
	phase = target_phase
	if roster.is_empty():
		roster.append({"uid":1, "card":CARDS[1], "level":1})
		next_unit_id = 2
	if placement.is_empty():
		placement[1] = Vector2i(0, 0)
	if shop.is_empty():
		shop = [CARDS[0], CARDS[1], CARDS[2], CARDS[3], CARDS[4]]
	match target_phase:
		"MENU": show_menu()
		"DRAFT": _render_shop()
		"PLACEMENT": _render_placement()
		"BATTLE":
			if battle_units.is_empty():
				battle_units = [_make_battle_unit(CARDS[1], "player", 1, Vector2i(0,0), 1), _make_battle_unit(CARDS[0], "enemy", 1, Vector2i(7,0), 1000)]
				_build_turn_order()
				active_unit = battle_units[0]
			_render_battle()
		"REWARD": _render_reward(true)
		"WIN": _show_run_end(true)
		"GAME OVER": _show_run_end(false)
	return content.get_child(content.get_child_count() - 1) as Control


func _build_test_shell_if_needed() -> void:
	if content != null:
		return
	_build_shell()


func _sync_header() -> void:
	if phase_label == null or hp_label == null or coin_label == null or wave_label == null or footer_label == null:
		return
	phase_label.text = phase
	hp_label.text = "HP %d" % player_hp
	coin_label.text = str(coins)
	wave_label.text = "%d/10" % wave
	footer_label.text = message


func _render_current_phase() -> void:
	match phase:
		"MENU": show_menu()
		"DRAFT": _render_shop()
		"PLACEMENT": _render_placement()
		"BATTLE":
			_render_battle()
		"REWARD": _render_reward(last_battle_outcome == "player")
		"WIN": _show_run_end(true)
		"GAME OVER": _show_run_end(false)


func serialize_run() -> Dictionary:
	var roster_data := []
	for item in roster:
		roster_data.append({"uid":item.uid, "card_id":item.card.id, "level":item.level})
	var placement_data := {}
	for uid in placement:
		var pos: Vector2i = placement[uid]
		placement_data[str(uid)] = [pos.x, pos.y]
	return {"version":1, "phase":"PLACEMENT" if phase == "BATTLE" else phase,
		"player_hp":player_hp, "coins":coins, "wave":wave, "next_unit_id":next_unit_id,
		"roster":roster_data, "placement":placement_data, "last_battle_outcome":last_battle_outcome}


func restore_run_data(data: Dictionary) -> bool:
	if int(data.get("version", 0)) != 1:
		return false
	var saved_wave := int(data.get("wave", 0))
	var saved_hp := int(data.get("player_hp", -1))
	var saved_coins := int(data.get("coins", -1))
	if saved_wave < 1 or saved_wave > MAX_WAVES or saved_hp < 0 or saved_hp > 100 or saved_coins < 0 or saved_coins > 20:
		return false
	var restored_roster := []
	for item in data.get("roster", []):
		var card := _card_by_id(str(item.get("card_id", "")))
		var level := int(item.get("level", 0))
		if card.is_empty() or level < 1 or level > 3:
			return false
		restored_roster.append({"uid":int(item.uid), "card":card, "level":level})
	var restored_placement := {}
	for uid_text in data.get("placement", {}):
		var coords = data.placement[uid_text]
		if not coords is Array or coords.size() != 2:
			return false
		var pos := Vector2i(int(coords[0]), int(coords[1]))
		if pos.x < 0 or pos.x >= 4 or pos.y < 0 or pos.y >= ROWS:
			return false
		restored_placement[int(uid_text)] = pos
	player_hp = saved_hp
	coins = saved_coins
	wave = saved_wave
	next_unit_id = int(data.get("next_unit_id", 1))
	roster = restored_roster
	placement = restored_placement
	last_battle_outcome = str(data.get("last_battle_outcome", ""))
	phase = str(data.get("phase", "DRAFT"))
	if phase not in ["DRAFT", "PLACEMENT", "REWARD"]:
		phase = "DRAFT"
	return true


func _card_by_id(card_id: String) -> Dictionary:
	for card in CARDS:
		if card.id == card_id:
			return card
	return {}


func save_run() -> void:
	var file := FileAccess.open(SAVE_PATH + ".tmp", FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(serialize_run()))
	file.close()
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH + ".tmp"))
	if not parsed is Dictionary:
		DirAccess.remove_absolute(SAVE_PATH + ".tmp")
		return
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(SAVE_PATH)
	DirAccess.rename_absolute(SAVE_PATH + ".tmp", SAVE_PATH)


func continue_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not data is Dictionary or not restore_run_data(data):
		message = "Save rusak. Mulai permainan baru."
		show_menu()
		return
	message = "Run wave %d dilanjutkan." % wave
	_render_current_phase()


func _has_save() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	return data is Dictionary and int(data.get("version", 0)) == 1


func _button(text: String, color := Color()) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 44
	button.add_theme_font_size_override("font_size", 14)
	var accent: Color = color if color != Color() else COLORS.border
	button.add_theme_stylebox_override("normal", _box(Color("0b1015cc"), Color(accent, 0.55), 1, 1))
	button.add_theme_stylebox_override("hover", _box(Color("121b20ee"), accent, 1, 1))
	button.add_theme_stylebox_override("pressed", _box(Color("070a0d"), accent.lightened(0.1), 2, 1))
	button.add_theme_stylebox_override("disabled", _box(Color("090d10aa"), Color("2a3438"), 1, 1))
	button.add_theme_color_override("font_color", accent if color != Color() else COLORS.text)
	button.add_theme_color_override("font_hover_color", COLORS.text)
	button.add_theme_color_override("font_disabled_color", Color("4e5a5f"))
	return button


func _title(text: String, color := Color()) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 28)
	label.add_theme_color_override("font_color", color if color != Color() else COLORS.gold)
	return label


func create_robot_token(card: Dictionary, owner: String, is_active: bool, hp: int, max_hp: int) -> Control:
	var token := RobotToken.new()
	token.configure(card, owner, is_active, hp, max_hp)
	return token


func create_campus_building(building_name: String, direction: String) -> Control:
	var building := CampusBuilding.new()
	building.configure(building_name, direction)
	return building


func create_arena_frame(cell_size := 68.0) -> ArenaFrame:
	var frame := ArenaFrame.new()
	frame.configure(COLS, ROWS, cell_size)
	return frame


func build_arena(on_cell_click: Callable, legal_moves: Array, legal_targets: Array, active, show_units: bool) -> Control:
	# Satu control berisi arena tergambar + tombol sel yang menempel tepat di
	# atas garis grid. Ini menjaga arena selalu menyatu pada ukuran apa pun.
	var viewport_width := get_viewport().get_visible_rect().size.x if get_viewport() != null else 1280.0
	var viewport_height := get_viewport().get_visible_rect().size.y if get_viewport() != null else 720.0
	var cell_size := clampf(minf((viewport_width - 520.0) / 8.0, (viewport_height - 360.0) / 4.0), 52.0, 72.0)
	var frame := create_arena_frame(cell_size)
	var total := frame.total_size()
	frame.custom_minimum_size = total
	var holder := CenterContainer.new()
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var stack := Control.new()
	stack.custom_minimum_size = total
	stack.set_meta("hd_layout", true)
	stack.mouse_filter = Control.MOUSE_FILTER_PASS
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stack.add_child(frame)
	var court := frame.court_rect()
	for y in range(ROWS):
		for x in range(COLS):
			var pos := Vector2i(x, y)
			var cell := Button.new()
			cell.flat = true
			cell.text = ""
			cell.focus_mode = Control.FOCUS_NONE
			cell.disabled = not show_units and x >= 4
			cell.size = Vector2(cell_size - 2.0, cell_size - 2.0)
			cell.position = court.position + Vector2(x * cell_size + 1.0, y * cell_size + 1.0)
			cell.add_theme_stylebox_override("normal", _box(Color("00000000"), Color("00000000"), 0, 2))
			cell.add_theme_stylebox_override("hover", _box(Color("55dbe61f"), Color("55dbe680"), 1, 2))
			cell.add_theme_stylebox_override("pressed", _box(Color("55dbe63d"), COLORS.cyan, 2, 2))
			var unit = _battle_at(pos) if show_units else null
			if show_units and unit != null:
				var token := create_robot_token(unit.card, unit.owner, unit == active, unit.hp, unit.max_hp)
				token.set_anchors_preset(Control.PRESET_CENTER)
				token.position = -token.custom_minimum_size * 0.5 + Vector2(0, -6)
				cell.add_child(token)
				if unit.frozen_turns > 0:
					var frz := Label.new()
					frz.text = "❄"
					frz.add_theme_font_size_override("font_size", 13)
					frz.set_anchors_preset(Control.PRESET_CENTER)
					frz.position = Vector2(-20, -24)
					cell.add_child(frz)
				if unit.poison > 0:
					var psn := Label.new()
					psn.text = "☣"
					psn.add_theme_font_size_override("font_size", 13)
					psn.set_anchors_preset(Control.PRESET_CENTER)
					psn.position = Vector2(8, -24)
					cell.add_child(psn)
			if not show_units:
				var placed_uid := _placement_at(pos)
				if placed_uid != -1:
					var item = _roster_item(placed_uid)
					if item != null:
						var token := create_robot_token(item.card, "player", false, _scaled(item.card.hp, item.level), _scaled(item.card.hp, item.level))
						token.set_anchors_preset(Control.PRESET_CENTER)
						token.position = -token.custom_minimum_size * 0.5 + Vector2(0, -6)
						cell.add_child(token)
				if x < 4:
					cell.add_theme_stylebox_override("normal", _box(Color("55dbe60a"), Color("55dbe61f"), 1, 2))
			if show_units:
				if pos in legal_moves:
					var mark := _cell_marker("⌁", COLORS.cyan)
					cell.add_child(mark)
					cell.add_theme_stylebox_override("normal", _box(Color("1a5560aa"), COLORS.cyan, 2, 2))
				if unit in legal_targets:
					var mark := _cell_marker("⌖", COLORS.pink)
					cell.add_child(mark)
					cell.add_theme_stylebox_override("normal", _box(Color("6b2948aa"), COLORS.pink, 2, 2))
			if unit != null and unit == active:
				cell.add_theme_stylebox_override("normal", _box(Color("00000000"), COLORS.gold, 2, 2))
			cell.pressed.connect(on_cell_click.bind(pos))
			stack.add_child(cell)
	holder.add_child(stack)
	return holder


func _cell_marker(glyph: String, color: Color) -> Label:
	var mark := Label.new()
	mark.text = glyph
	mark.add_theme_font_size_override("font_size", 22)
	mark.add_theme_color_override("font_color", color)
	mark.set_anchors_preset(Control.PRESET_CENTER)
	mark.position = Vector2(-9, 6)
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return mark


func show_menu() -> void:
	phase = "MENU"
	message = "Bangun pasukan robot dan pertahankan lapangan kampus."
	_clear_content()
	var root := HBoxContainer.new()
	root.add_theme_constant_override("separation", 44)
	_mount_phase(root)
	var hero := VBoxContainer.new()
	hero.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero.alignment = BoxContainer.ALIGNMENT_CENTER
	hero.add_theme_constant_override("separation", 10)
	root.add_child(hero)
	var kicker := Label.new()
	kicker.text = "TACTICAL CAMPUS COMMAND // 01"
	kicker.add_theme_color_override("font_color", COLORS.cyan)
	kicker.add_theme_font_size_override("font_size", 11)
	hero.add_child(kicker)
	var logo := _title("TINY\nLEGION", COLORS.text)
	logo.add_theme_font_size_override("font_size", 64)
	logo.add_theme_constant_override("line_spacing", -8)
	hero.add_child(logo)
	var sub := Label.new()
	sub.text = tr_key("menu_sub")
	sub.add_theme_color_override("font_color", COLORS.muted)
	sub.add_theme_font_size_override("font_size", 16)
	hero.add_child(sub)
	var feature_line := HBoxContainer.new()
	feature_line.add_theme_constant_override("separation", 8)
	for feature in ["GRID 8×4", "4 UNIT", "10 WAVE", "TURN-BASED"]:
		feature_line.add_child(create_badge(feature, COLORS.cyan))
	hero.add_child(feature_line)
	var showcase := HBoxContainer.new()
	showcase.add_theme_constant_override("separation", 4)
	for i in range(mini(CARDS.size(), 4)):
		var art := create_hero_art(CARDS[i], 1, "player")
		art.custom_minimum_size = Vector2(64, 64)
		showcase.add_child(art)
	hero.add_child(showcase)
	var command_panel := create_hd_panel(COLORS.cyan, Vector2(360, 0))
	root.add_child(command_panel)
	var center := VBoxContainer.new()
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_theme_constant_override("separation", 10)
	command_panel.add_child(center)
	center.add_child(create_section_header("COMMAND", "SELECT OPERATION"))
	var new_game := _button(tr_key("menu_new"), COLORS.gold)
	new_game.custom_minimum_size.x = 320
	new_game.pressed.connect(start_new_game)
	center.add_child(new_game)
	var continue_button := _button(tr_key("menu_continue"), COLORS.cyan)
	continue_button.disabled = not _has_save()
	continue_button.pressed.connect(continue_game)
	center.add_child(continue_button)
	var lang := _button(tr_key("language"))
	lang.pressed.connect(func(): set_language("en" if language == "id" else "id"))
	center.add_child(lang)
	var quit := _button(tr_key("menu_quit"))
	quit.pressed.connect(func(): get_tree().quit())
	center.add_child(quit)
	_sync_header()


func start_new_game() -> void:
	player_hp = 100
	coins = 5
	wave = 1
	roster.clear()
	placement.clear()
	next_unit_id = 1
	open_shop()


func open_shop() -> void:
	phase = "DRAFT"
	action_mode = ""
	_roll_shop()
	message = "Beli unit, lalu lanjutkan ke penempatan. Reroll berharga 1 koin."
	save_run()
	_render_shop()


func _roll_shop() -> void:
	shop.clear()
	for i in range(5):
		var max_index: int = mini(CARDS.size() - 1, 2 + int(wave / 3))
		shop.append(CARDS[randi_range(0, max_index)])


func _render_shop() -> void:
	_clear_content()
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 12)
	_mount_phase(page)
	page.add_child(create_section_header(tr_key("shop"), "WAVE %02d // RECRUITMENT" % wave))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(row)
	for i in range(shop.size()):
		var card = shop[i]
		var panel := create_hd_panel(COLORS.cyan if card.cost <= 2 else COLORS.gold)
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(panel)
		var card_box := VBoxContainer.new()
		card_box.add_theme_constant_override("separation", 6)
		panel.add_child(card_box)
		var art := create_hero_art(card, 1, "player")
		art.custom_minimum_size = Vector2(0, 88)
		card_box.add_child(art)
		var name := Label.new()
		name.text = card.name
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name.add_theme_font_size_override("font_size", 18)
		card_box.add_child(name)
		card_box.add_child(create_badge(card.ability if card.ability != "-" else "STANDARD", COLORS.pink if card.ability != "-" else COLORS.muted))
		var skill_badge := create_badge(skill_name(card), COLORS.cyan)
		skill_badge.tooltip_text = skill_desc(card)
		card_box.add_child(skill_badge)
		var stats := Label.new()
		stats.text = "HP %02d  ATK %02d\nINIT %02d  RNG %02d  MOV %02d" % [card.hp, card.atk, card.init, card.range, card.move]
		stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stats.add_theme_color_override("font_color", COLORS.muted)
		card_box.add_child(stats)
		var buy := _button("BELI - %d KOIN" % card.cost, COLORS.gold)
		buy.disabled = coins < card.cost
		buy.pressed.connect(_buy_shop_slot.bind(i))
		card_box.add_child(buy)
	var roster_panel := create_hd_panel(COLORS.green)
	page.add_child(roster_panel)
	var bench := Label.new()
	bench.text = "  ROSTER %02d  //  %s" % [roster.size(), _roster_names()]
	bench.add_theme_color_override("font_color", COLORS.green)
	roster_panel.add_child(bench)
	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation", 10)
	page.add_child(controls)
	var reroll := _button("REROLL (1 KOIN)")
	reroll.disabled = coins < 1
	reroll.pressed.connect(_reroll_shop)
	controls.add_child(reroll)
	var place := _button("LANJUT PENEMPATAN", COLORS.cyan)
	place.disabled = roster.is_empty()
	place.pressed.connect(_open_placement)
	place.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls.add_child(place)
	_sync_header()


func _buy_shop_slot(index: int) -> void:
	if index < 0 or index >= shop.size():
		return
	var card = shop[index]
	if roster.size() >= MAX_ROSTER:
		message = "Roster penuh. Maksimal %d unit." % MAX_ROSTER
		_sync_header()
		return
	if coins < card.cost:
		message = "Koin tidak cukup."
		_sync_header()
		return
	coins -= card.cost
	roster.append({"uid":next_unit_id, "card":card, "level":1})
	next_unit_id += 1
	shop.remove_at(index)
	_try_merge()
	message = "%s masuk roster." % card.name
	save_run()
	_render_shop()


func _try_merge() -> void:
	for card in CARDS:
		for level in [1, 2]:
			var matches := roster.filter(func(item): return item.card.id == card.id and item.level == level)
			if matches.size() >= 3:
				var keep = matches[0]
				var remove_ids := [matches[1].uid, matches[2].uid]
				roster = roster.filter(func(item): return item.uid not in remove_ids)
				keep.level += 1
				message = "%s naik ke level %d!" % [card.name, keep.level]
				_try_merge()
				return


func _reroll_shop() -> void:
	if coins < 1:
		return
	coins -= 1
	_roll_shop()
	message = "Penawaran toko diacak ulang."
	save_run()
	_render_shop()


func _roster_names() -> String:
	var names: Array[String] = []
	for item in roster:
		names.append("%s L%d" % [item.card.name, item.level])
	return ", ".join(names) if not names.is_empty() else "Kosong"


func _open_placement() -> void:
	phase = "PLACEMENT"
	selected_roster_id = -1
	placement.clear()
	message = "Pilih unit di roster, lalu pilih kotak pada empat kolom kiri."
	save_run()
	_render_placement()


func _render_placement() -> void:
	_clear_content()
	var layout := HBoxContainer.new()
	layout.add_theme_constant_override("separation", 20)
	_mount_phase(layout)
	var board_box := VBoxContainer.new()
	board_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_child(board_box)
	board_box.add_child(create_section_header(tr_key("placement"), "DEPLOYMENT ZONE // 4 UNIT MAX"))
	board_box.add_child(build_arena(_placement_cell_clicked, [], [], null, false))

	var side_panel := create_hd_panel(COLORS.cyan, Vector2(285, 0))
	layout.add_child(side_panel)
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 8)
	side_panel.add_child(side)
	side.add_child(create_section_header("ROSTER %d / %d" % [placement.size(), MAX_DEPLOYED], "AVAILABLE UNITS"))
	for item in roster:
		var button := _button("%s  L%d  HP %d  ATK %d" % [item.card.name, item.level, _scaled(item.card.hp, item.level), _scaled(item.card.atk, item.level)])
		button.disabled = placement.has(item.uid)
		if item.uid == selected_roster_id:
			button.add_theme_stylebox_override("normal", _box(COLORS.panel_alt, COLORS.gold, 3, 3))
		button.pressed.connect(_select_roster.bind(item.uid))
		side.add_child(button)
	var auto := _button("SUSUN OTOMATIS")
	auto.pressed.connect(_auto_place)
	side.add_child(auto)
	var start := _button("MULAI BATTLE", COLORS.pink)
	start.disabled = placement.is_empty()
	start.pressed.connect(start_battle)
	side.add_child(start)
	_sync_header()


func _building_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", COLORS.muted)
	label.add_theme_font_size_override("font_size", 10)
	return label


func _side_building(text: String) -> Label:
	var label := _building_label(text)
	label.custom_minimum_size.x = 58
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label


func _select_roster(uid: int) -> void:
	selected_roster_id = uid
	message = "Pilih kotak kosong di zona kiri."
	_render_placement()


func _placement_cell_clicked(pos: Vector2i) -> void:
	if pos.x < 0 or pos.x >= 4 or pos.y < 0 or pos.y >= ROWS:
		message = "Unit hanya boleh ditempatkan di empat kolom kiri."
		if content != null:
			_render_placement()
		return
	var existing := _placement_at(pos)
	if existing != -1:
		placement.erase(existing)
		message = "Unit dikembalikan ke roster."
	elif selected_roster_id != -1 and placement.size() < MAX_DEPLOYED:
		placement[selected_roster_id] = pos
		selected_roster_id = -1
		message = "Unit ditempatkan."
	elif selected_roster_id != -1 and placement.size() >= MAX_DEPLOYED:
		message = "Maksimal 4 unit dapat diturunkan."
	_render_placement()


func _placement_at(pos: Vector2i) -> int:
	for uid in placement:
		if placement[uid] == pos:
			return uid
	return -1


func _roster_item(uid: int):
	for item in roster:
		if item.uid == uid:
			return item
	return null


func _auto_place() -> void:
	placement.clear()
	var index := 0
	for item in roster:
		if index >= MAX_DEPLOYED:
			break
		placement[item.uid] = Vector2i(index % 2, int(index / 2))
		index += 1
	message = "%d unit disusun otomatis." % placement.size()
	_render_placement()


func start_battle() -> void:
	if placement.is_empty():
		return
	phase = "BATTLE"
	save_run()
	battle_units.clear()
	for uid in placement:
		var item = _roster_item(uid)
		battle_units.append(_make_battle_unit(item.card, "player", item.level, placement[uid], item.uid))
	var enemy_count: int = mini(2 + int((wave - 1) / 2), 6)
	for i in range(enemy_count):
		var pool_max: int = mini(CARDS.size() - 1, 1 + int(wave / 2))
		var card = CARDS[(i + wave - 1) % (pool_max + 1)]
		var level := 2 if wave >= 8 else 1
		var enemy := _make_battle_unit(card, "enemy", level, Vector2i(7 - int(i / ROWS), i % ROWS), 1000 + i)
		if wave == 10:
			enemy.hp = roundi(enemy.hp * 1.5)
			enemy.max_hp = enemy.hp
		battle_units.append(enemy)
	round_number = 1
	_build_turn_order()
	turn_index = 0
	action_mode = ""
	message = "Battle dimulai. Initiative tertinggi bergerak lebih dulu."
	_begin_activation()


func _make_battle_unit(card: Dictionary, owner: String, level: int, pos: Vector2i, uid: int) -> Dictionary:
	return {"uid":uid, "card":card, "owner":owner, "level":level, "hp":_scaled(card.hp, level), "max_hp":_scaled(card.hp, level), "atk":_scaled(card.atk, level), "pos":pos, "alive":true, "moved":false, "attacked":false, "poison":0, "frozen_turns":0, "skill_cd":0, "can_move_after_attack":false}


func skill_name(card: Dictionary) -> String:
	var skill: Dictionary = SKILLS.get(str(card.get("skill", "")), {})
	if skill.is_empty():
		return "SKILL"
	return str(skill.get("name_en" if language == "en" else "name", skill.name))


func skill_desc(card: Dictionary) -> String:
	var skill: Dictionary = SKILLS.get(str(card.get("skill", "")), {})
	return str(skill.get("desc", ""))


func create_hero_art(card: Dictionary, level: int, team: String) -> Control:
	var art := HeroArt.new()
	art.configure(card, level, team)
	return art


func _scaled(value: int, level: int) -> int:
	return roundi(value * (1.0 if level == 1 else 1.5 if level == 2 else 2.0))


func _build_turn_order() -> void:
	turn_order = battle_units.filter(func(unit): return unit.alive)
	turn_order.sort_custom(func(a, b): return a.card.init > b.card.init if a.card.init != b.card.init else a.uid < b.uid)


func _begin_activation() -> void:
	if _check_battle_end():
		return
	if round_number > MAX_ROUNDS:
		_finish_battle_result("draw")
		return
	if turn_index >= turn_order.size():
		round_number += 1
		_build_turn_order()
		turn_index = 0
	active_unit = turn_order[turn_index]
	if not active_unit.alive:
		turn_index += 1
		_begin_activation()
		return
	active_unit.moved = false
	active_unit.attacked = false
	active_unit.can_move_after_attack = false
	_tick_cooldowns(active_unit)
	if active_unit.poison > 0:
		active_unit.hp -= active_unit.poison
		active_unit.poison -= 1
		message = "%s terkena poison." % active_unit.card.name
		if active_unit.hp <= 0:
			_kill(active_unit)
			turn_index += 1
			_begin_activation()
			return
	if active_unit.frozen_turns > 0:
		active_unit.frozen_turns -= 1
		message = "%s kehilangan giliran karena freeze." % active_unit.card.name
		turn_index += 1
		_begin_activation()
		return
	if active_unit.owner == "enemy":
		_enemy_action(active_unit)
		turn_index += 1
		_begin_activation()
	else:
		message = "Giliran %s. Pilih GERAK atau SERANG." % active_unit.card.name
		_render_battle()


func _render_battle() -> void:
	_clear_content()
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	_mount_phase(root)
	var layout := HBoxContainer.new()
	layout.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_theme_constant_override("separation", 18)
	root.add_child(layout)
	var left_panel := create_hd_panel(COLORS.cyan, Vector2(210, 0))
	layout.add_child(left_panel)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	left_panel.add_child(left)
	left.add_child(create_section_header("UNIT AKTIF", "PLAYER COMMAND"))
	if active_unit != null:
		var card: Dictionary = active_unit.card
		var art := create_hero_art(card, active_unit.level, active_unit.owner)
		art.custom_minimum_size = Vector2(0, 80)
		left.add_child(art)
		var portrait := Label.new()
		portrait.text = "%s · LV.%d\nHP %d/%d  ATK %d\nMOVE %d  RANGE %d" % [card.name, active_unit.level, maxi(0, active_unit.hp), active_unit.max_hp, active_unit.atk, card.move, card.range]
		portrait.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		portrait.add_theme_font_size_override("font_size", 13)
		portrait.add_theme_color_override("font_color", COLORS.cyan if active_unit.owner == "player" else COLORS.pink)
		left.add_child(portrait)
		if active_unit.owner == "player":
			left.add_child(create_badge("%s (CD:%d)" % [skill_name(card), active_unit.skill_cd], COLORS.cyan if active_unit.skill_cd == 0 else COLORS.muted))
	left.add_child(create_badge("ROUND %02d" % round_number, COLORS.gold))
	for unit in turn_order:
		if unit.alive:
			var turn := Label.new()
			turn.text = "%s  %s  INIT %d" % [">" if unit == active_unit else " ", unit.card.name, unit.card.init]
			turn.add_theme_color_override("font_color", COLORS.cyan if unit.owner == "player" else COLORS.pink)
			left.add_child(turn)

	var center := VBoxContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_child(center)
	var legal_moves := _legal_moves(active_unit) if action_mode == "move" else []
	var legal_targets := _legal_targets(active_unit) if action_mode == "attack" else []
	center.add_child(build_arena(_battle_cell_clicked, legal_moves, legal_targets, active_unit, true))
	var command_panel := create_hd_panel(COLORS.gold)
	root.add_child(command_panel)
	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation", 10)
	command_panel.add_child(controls)
	var command_label := Label.new()
	command_label.text = "COMMAND //"
	command_label.add_theme_color_override("font_color", COLORS.muted)
	command_label.custom_minimum_size.x = 110
	command_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	controls.add_child(command_label)
	var move := _button(tr_key("move"), COLORS.cyan)
	move.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	move.disabled = active_unit == null or active_unit.owner != "player" or active_unit.moved or (active_unit.attacked and not active_unit.can_move_after_attack)
	move.pressed.connect(func(): action_mode = "move"; message = "Pilih kotak MOVE."; _render_battle())
	controls.add_child(move)
	var attack := _button(tr_key("attack"), COLORS.pink)
	attack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	attack.disabled = active_unit == null or active_unit.owner != "player" or active_unit.attacked
	attack.pressed.connect(func(): action_mode = "attack"; message = "Pilih TARGET."; _render_battle())
	controls.add_child(attack)
	var skill_btn := _button("SKILL", Color("9b59e8"))
	skill_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skill_btn.disabled = not can_use_skill(active_unit)
	skill_btn.tooltip_text = skill_desc(active_unit.card) if active_unit != null else ""
	skill_btn.pressed.connect(player_use_skill)
	controls.add_child(skill_btn)
	var cancel := _button(tr_key("cancel"))
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel.pressed.connect(func(): action_mode = ""; message = "Pilih perintah."; _render_battle())
	controls.add_child(cancel)
	var end := _button(tr_key("end_turn"), COLORS.gold)
	end.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	end.pressed.connect(end_player_turn)
	controls.add_child(end)
	_sync_header()


func _battle_cell_clicked(pos: Vector2i) -> void:
	if active_unit == null or active_unit.owner != "player":
		return
	# Klik langsung: kalau mode belum dipilih, tentukan sendiri. Musuh legal
	# diserang lebih dulu supaya hero benar-benar bisa dimainkan tanpa tombol.
	if action_mode == "":
		var clicked = _battle_at(pos)
		if clicked != null and clicked in _legal_targets(active_unit):
			action_mode = "attack"
		elif pos in _legal_moves(active_unit):
			action_mode = "move"
		else:
			message = "Tidak ada aksi legal di kotak itu. Klik musuh atau kotak cyan."
			_render_battle()
			return
	if action_mode == "move" and pos in _legal_moves(active_unit):
		active_unit.pos = pos
		active_unit.moved = true
		action_mode = ""
		message = "%s bergerak." % active_unit.card.name
		_render_battle()
	elif action_mode == "attack":
		var target = _battle_at(pos)
		if target in _legal_targets(active_unit):
			_attack(active_unit, target)
			active_unit.attacked = true
			action_mode = ""
			if not _check_battle_end():
				_render_battle()


func _legal_moves(unit) -> Array:
	if unit == null or unit.moved or (unit.attacked and not unit.can_move_after_attack):
		return []
	var result := []
	for y in range(ROWS):
		for x in range(COLS):
			var pos := Vector2i(x, y)
			if _battle_at(pos) == null and _distance(unit.pos, pos) <= unit.card.move:
				result.append(pos)
	return result


func _legal_targets(unit) -> Array:
	if unit == null or unit.attacked:
		return []
	var targets := battle_units.filter(func(other): return other.alive and other.owner != unit.owner and _distance(unit.pos, other.pos) <= unit.card.range)
	var taunts := targets.filter(func(other): return other.card.ability == "TAUNT")
	return taunts if not taunts.is_empty() else targets


func can_use_skill(unit) -> bool:
	if unit == null or not unit.alive or unit.owner != "player":
		return false
	if unit.attacked or unit.skill_cd > 0:
		return false
	if str(unit.card.get("skill", "")) in ["bulwark"]:
		return true
	return not _legal_targets(unit).is_empty()


func player_use_skill() -> void:
	if not can_use_skill(active_unit):
		return
	var target = _nearest(active_unit, _legal_targets(active_unit)) if not _legal_targets(active_unit).is_empty() else null
	var skill := str(active_unit.card.get("skill", ""))
	match skill:
		"overclock":
			if target != null:
				_attack(active_unit, target)
			target.frozen_turns += 1
			active_unit.moved = false
			active_unit.can_move_after_attack = true
			message = "OVERCLOCK! %s membekukan %s." % [active_unit.card.name, target.card.name if target != null else "-"]
		"bulwark":
			var heal := roundi(active_unit.max_hp * 0.4)
			active_unit.hp = mini(active_unit.max_hp, active_unit.hp + heal)
			message = "BULWARK! %s memulihkan %d HP." % [active_unit.card.name, heal]
		"marksman":
			if target != null:
				var dmg: int = roundi(active_unit.atk * 2.0)
				target.hp -= dmg
				if target.hp <= 0:
					_kill(target)
				message = "MARKSMAN! %d damage ke %s." % [dmg, target.card.name]
		"cleave":
			if target != null:
				_attack(active_unit, target)
				for other in battle_units:
					if other.alive and other.owner != active_unit.owner and other != target and _distance(other.pos, target.pos) <= 1:
						other.hp -= active_unit.atk
						if other.hp <= 0:
							_kill(other)
				message = "CLEAVE! %s menebas sekitar target." % active_unit.card.name
		"barrage":
			if target != null:
				_attack(active_unit, target)
				for other in battle_units:
					if other.alive and other.owner != active_unit.owner and other != target and _distance(other.pos, target.pos) <= 2:
						other.hp -= roundi(active_unit.atk * 0.6)
						if other.hp <= 0:
							_kill(other)
				message = "BARRAGE! Serangan area pada %s." % target.card.name
		"quake":
			for other in battle_units:
				if other.alive and other.owner != active_unit.owner and _distance(other.pos, active_unit.pos) <= 1:
					other.hp -= roundi(active_unit.atk * 0.8)
					if other.hp <= 0:
						_kill(other)
			message = "QUAKE! %s mengguncang sekitar." % active_unit.card.name
		"demolition":
			if target != null:
				var dmg: int = roundi(active_unit.atk * 1.4)
				target.hp -= dmg
				if target.hp <= 0:
					_kill(target)
				for other in battle_units:
					if other.alive and other.owner != active_unit.owner and other != target and _distance(other.pos, target.pos) <= 1:
						other.hp -= roundi(active_unit.atk * 0.7)
						if other.hp <= 0:
							_kill(other)
				message = "DEMOLITION! Ledakan mengenai %s." % target.card.name
	active_unit.attacked = true
	active_unit.skill_cd = int(active_unit.card.get("cooldown", 3))
	action_mode = ""
	if not _check_battle_end():
		_render_battle()


func _tick_cooldowns(unit) -> void:
	if unit.skill_cd > 0:
		unit.skill_cd -= 1


func _distance(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)


func _battle_at(pos: Vector2i):
	for unit in battle_units:
		if unit.alive and unit.pos == pos:
			return unit
	return null


func _attack(attacker, target) -> void:
	var damage: int = attacker.atk
	target.hp -= damage
	message = "%s menyerang %s: %d damage." % [attacker.card.name, target.card.name, damage]
	match attacker.card.ability:
		"FREEZE":
			target.frozen_turns += 1
		"POISON":
			target.poison += 2
		"SPLASH":
			for other in battle_units:
				if other.alive and other.owner == target.owner and other != target and _distance(other.pos, target.pos) <= 1:
					other.hp -= roundi(attacker.atk * 0.5)
					if other.hp <= 0:
						_kill(other)
	if target.hp <= 0:
		_kill(target)


func _kill(unit) -> void:
	unit.alive = false
	unit.hp = 0


func end_player_turn() -> void:
	if phase != "BATTLE" or active_unit == null or active_unit.owner != "player":
		return
	action_mode = ""
	turn_index += 1
	_begin_activation()


func _enemy_action(unit) -> void:
	var targets := _legal_targets(unit)
	if not targets.is_empty():
		_attack(unit, _nearest(unit, targets))
		return
	var enemies := battle_units.filter(func(other): return other.alive and other.owner == "player")
	if enemies.is_empty():
		return
	var target = _nearest(unit, enemies)
	for step in range(unit.card.move):
		if _distance(unit.pos, target.pos) <= unit.card.range:
			break
		var candidates := [unit.pos + Vector2i(1,0), unit.pos + Vector2i(-1,0), unit.pos + Vector2i(0,1), unit.pos + Vector2i(0,-1)]
		candidates = candidates.filter(func(pos): return pos.x >= 0 and pos.x < COLS and pos.y >= 0 and pos.y < ROWS and _battle_at(pos) == null)
		if candidates.is_empty():
			break
		candidates.sort_custom(func(a, b): return _distance(a, target.pos) < _distance(b, target.pos))
		if _distance(candidates[0], target.pos) >= _distance(unit.pos, target.pos):
			break
		unit.pos = candidates[0]
	targets = _legal_targets(unit)
	if not targets.is_empty():
		_attack(unit, _nearest(unit, targets))


func _nearest(from, units: Array):
	var best = units[0]
	for unit in units:
		if _distance(from.pos, unit.pos) < _distance(from.pos, best.pos):
			best = unit
	return best


func _check_battle_end() -> bool:
	var players := battle_units.filter(func(unit): return unit.alive and unit.owner == "player")
	var enemies := battle_units.filter(func(unit): return unit.alive and unit.owner == "enemy")
	if enemies.is_empty():
		_finish_battle(true)
		return true
	if players.is_empty():
		_finish_battle(false)
		return true
	return false


func _finish_battle(won: bool) -> void:
	_finish_battle_result("player" if won else "enemy")


func _finish_battle_result(outcome: String) -> void:
	phase = "REWARD"
	active_unit = null
	last_battle_outcome = outcome
	var won := outcome == "player"
	if won:
		coins = mini(20, coins + 8)
		message = "MENANG! +8 koin."
	else:
		player_hp = maxi(0, player_hp - 10)
		coins = mini(20, coins + 4)
		message = ("SERI" if outcome == "draw" else "KALAH") + ". -10 HP, +4 koin."
	save_run()
	_render_reward(won)


func _render_reward(won: bool) -> void:
	_clear_content()
	var holder := CenterContainer.new()
	_mount_phase(holder)
	var panel := create_hd_panel(COLORS.green if won else COLORS.pink, Vector2(520, 0))
	holder.add_child(panel)
	var center := VBoxContainer.new()
	center.add_theme_constant_override("separation", 14)
	panel.add_child(center)
	var is_draw := last_battle_outcome == "draw"
	var outcome_color: Color = COLORS.green if won else COLORS.gold if is_draw else COLORS.pink
	center.add_child(create_badge("MISSION REPORT // WAVE %02d" % wave, outcome_color))
	var outcome_text := "SELESAI" if won else "SERI" if is_draw else "GAGAL"
	var result := _title("WAVE %d %s" % [wave, outcome_text], outcome_color)
	result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result.add_theme_font_size_override("font_size", 40)
	center.add_child(result)
	var summary := Label.new()
	summary.text = ("Pasukan musuh dikalahkan.\nReward: +8 koin" if won else "Battle berakhir seri.\n-10 HP, +4 koin" if is_draw else "Markas menerima 10 damage.\nBantuan: +4 koin") + "\n\nHP MARKAS: %d\nKOIN: %d\n%s" % [player_hp, coins, "Wave berikutnya: %d" % (wave + 1) if won and wave < MAX_WAVES else "Ulangi wave %d" % wave if not won and wave == MAX_WAVES else ""]
	summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	summary.add_theme_font_size_override("font_size", 20)
	center.add_child(summary)
	var next := _button(tr_key("continue"), COLORS.gold)
	next.pressed.connect(_continue_after_reward.bind(won))
	center.add_child(next)
	_sync_header()


func _continue_after_reward(won: bool) -> void:
	if player_hp <= 0:
		_show_run_end(false)
		return
	if won and wave >= MAX_WAVES:
		_show_run_end(true)
		return
	if wave < MAX_WAVES:
		wave += 1
	open_shop()


func _show_run_end(victory: bool) -> void:
	phase = "WIN" if victory else "GAME OVER"
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(SAVE_PATH)
	message = "Run selesai."
	_clear_content()
	var holder := CenterContainer.new()
	_mount_phase(holder)
	var panel := create_hd_panel(COLORS.gold if victory else COLORS.pink, Vector2(540, 0))
	holder.add_child(panel)
	var center := VBoxContainer.new()
	center.add_theme_constant_override("separation", 14)
	panel.add_child(center)
	center.add_child(create_badge("OPERATION COMPLETE" if victory else "OPERATION FAILED", COLORS.gold if victory else COLORS.pink))
	var title := _title("KAMPUS AMAN!" if victory else "GAME OVER", COLORS.gold if victory else COLORS.pink)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 44)
	center.add_child(title)
	var info := Label.new()
	info.text = "Wave tercapai: %d/10\nHP akhir: %d\nKoin akhir: %d" % [wave, player_hp, coins]
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_font_size_override("font_size", 20)
	center.add_child(info)
	var again := _button(tr_key("main_again"), COLORS.cyan)
	again.pressed.connect(start_new_game)
	center.add_child(again)
	var menu := _button(tr_key("back_menu"))
	menu.pressed.connect(show_menu)
	center.add_child(menu)
	_sync_header()

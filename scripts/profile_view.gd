extends Control

# Layar PROFIL (PRD 4.4): pangkat besar, bar XP, XP di dalam pangkat, jumlah
# run selesai, dan tabel tujuh hadiah pangkat dengan status TERBUKA/TERKUNCI.
#
# Dibangun lewat configure(meta, rewards); semua teks lewat scripts/locale.gd
# supaya mode EN tidak memuat sisa kata Indonesia. Node dibangun di configure()
# (bukan _ready) agar tes headless bisa meng-instans tanpa menempel ke tree.
# Hadiah hanya kosmetik: status dibaca dari meta.rank, bukan dari koleksi kartu.

const L = preload("res://scripts/locale.gd")
const MetaProgressScript = preload("res://scripts/meta_progress.gd")

# Pangkat yang punya hadiah kosmetik (lihat MetaProgressScript.rewards_for_rank).
const REWARD_RANKS := [2, 3, 4, 5, 6, 8, 10]

const BG := Color("0e1630")
const PANEL := Color("1b2547")
const BORDER := Color("2c3a6b")
const TEXT := Color("f4f7ff")
const MUTED := Color("b4c0e0")
const TEAL := Color("2ee6ff")
const AMBER := Color("ffd23f")
const GREEN := Color("3ee58f")

signal closed

var meta = null
var rewards: Array = []


func _init() -> void:
	name = "ProfileView"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func configure(meta_progress, reward_list: Array = []) -> void:
	# reward_list kosong = pakai tabel bawaan 7 pangkat dari MetaProgress.
	meta = meta_progress
	rewards = reward_list.duplicate() if not reward_list.is_empty() else default_rewards()
	_build()


static func default_rewards() -> Array:
	var out: Array = []
	for rank_value in REWARD_RANKS:
		out.append({
			"rank": int(rank_value),
			"unlocks": MetaProgressScript.rewards_for_rank(int(rank_value)),
		})
	return out


func progress() -> Dictionary:
	if meta == null:
		return {"rank": MetaProgressScript.RANK_MIN, "xp_in_rank": 0, "xp_needed": MetaProgressScript.xp_to_next(MetaProgressScript.RANK_MIN), "ratio": 0.0}
	return meta.rank_progress()


func current_rank() -> int:
	return int(progress().get("rank", MetaProgressScript.RANK_MIN))


func is_unlocked(required_rank: int) -> bool:
	return current_rank() >= required_rank


func runs_completed() -> int:
	return 0 if meta == null else int(meta.runs_completed)


func _t(key: String) -> String:
	return L.t(key)


func _reward_name(unlock_id: String) -> String:
	var key := "PROFILE_REWARD_" + unlock_id.to_upper()
	return L.t(key) if L.has_key(key) else unlock_id


func _build() -> void:
	for child in get_children():
		remove_child(child)
		child.free()

	var backdrop := ColorRect.new()
	backdrop.name = "ProfileBackdrop"
	backdrop.color = BG
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)

	var margin := MarginContainer.new()
	margin.name = "ProfileMargin"
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 40)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_right", 40)
	margin.add_theme_constant_override("margin_bottom", 20)
	backdrop.add_child(margin)

	var center := CenterContainer.new()
	center.name = "ProfileCenter"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_child(center)

	var panel := PanelContainer.new()
	panel.name = "ProfilePanel"
	panel.custom_minimum_size = Vector2(1040, 0)
	panel.add_theme_stylebox_override("panel", _frame(PANEL, BORDER, 14, 20))
	center.add_child(panel)

	var column := VBoxContainer.new()
	column.name = "ProfileColumn"
	column.add_theme_constant_override("separation", 8)
	panel.add_child(column)

	var prog := progress()
	var rank_now := int(prog.get("rank", MetaProgressScript.RANK_MIN))
	var in_rank := int(prog.get("xp_in_rank", 0))
	var needed := int(prog.get("xp_needed", 0))

	# --- Kepala: judul + pangkat besar ---
	var header := HBoxContainer.new()
	header.name = "ProfileHeader"
	header.add_theme_constant_override("separation", 16)
	column.add_child(header)
	var header_text := VBoxContainer.new()
	header_text.add_theme_constant_override("separation", 4)
	header_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(header_text)
	var title := _label(header_text, _t("PROFILE_TITLE"), Color("f4f7ff"), 26)
	title.name = "ProfileTitle"
	var subtitle := _label(header_text, _t("PROFILE_SUBTITLE"), MUTED, 11)
	subtitle.name = "ProfileSubtitle"
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.custom_minimum_size = Vector2(640, 0)

	var badge := PanelContainer.new()
	badge.name = "ProfileRankBadge"
	badge.add_theme_stylebox_override("panel", _frame(Color("10303a"), TEAL, 12, 10))
	header.add_child(badge)
	var badge_column := VBoxContainer.new()
	badge_column.add_theme_constant_override("separation", 0)
	badge.add_child(badge_column)
	var rank_value := _label(badge_column, str(rank_now), TEAL, 48)
	rank_value.name = "ProfileRankValue"
	rank_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rank_value.custom_minimum_size = Vector2(96, 0)
	var rank_caption := _label(badge_column, _t("HUD_RANK") % rank_now, MUTED, 11)
	rank_caption.name = "ProfileRankCaption"
	rank_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	# --- Bar XP ---
	var xp_header := HBoxContainer.new()
	xp_header.name = "ProfileXpHeader"
	xp_header.add_theme_constant_override("separation", 8)
	column.add_child(xp_header)
	var xp_label := _label(xp_header, _t("PROFILE_XP_LABEL"), MUTED, 11)
	xp_label.name = "ProfileXpLabel"
	var xp_spacer := Control.new()
	xp_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	xp_header.add_child(xp_spacer)
	var xp_value := _label(xp_header, _t("PROFILE_XP_VALUE") % [in_rank, needed], AMBER, 13)
	xp_value.name = "ProfileXpValue"
	xp_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	var bar := ProgressBar.new()
	bar.name = "ProfileXpBar"
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 14)
	if needed <= 0:
		bar.max_value = 1
		bar.value = 1
	else:
		bar.max_value = needed
		bar.value = clampf(float(in_rank), 0.0, float(needed))
	bar.add_theme_stylebox_override("background", _bar(Color("0b1228"), BORDER))
	bar.add_theme_stylebox_override("fill", _bar(TEAL, Color(0, 0, 0, 0)))
	column.add_child(bar)

	# --- Run selesai ---
	var runs_row := HBoxContainer.new()
	runs_row.name = "ProfileRunsRow"
	runs_row.add_theme_constant_override("separation", 8)
	column.add_child(runs_row)
	var runs_label := _label(runs_row, _t("PROFILE_RUNS_LABEL"), MUTED, 11)
	runs_label.name = "ProfileRunsLabel"
	var runs_spacer := Control.new()
	runs_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	runs_row.add_child(runs_spacer)
	var runs_value := _label(runs_row, _t("PROFILE_RUNS_VALUE") % runs_completed(), TEXT, 15)
	runs_value.name = "ProfileRunsValue"
	runs_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	# --- Tabel hadiah pangkat ---
	var rewards_label := _label(column, _t("PROFILE_REWARDS_LABEL"), TEAL, 14)
	rewards_label.name = "ProfileRewardsLabel"
	var rewards_hint := _label(column, _t("PROFILE_REWARDS_HINT"), MUTED, 10)
	rewards_hint.name = "ProfileRewardsHint"
	rewards_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var table := VBoxContainer.new()
	table.name = "ProfileRewardsTable"
	table.add_theme_constant_override("separation", 4)
	column.add_child(table)
	for entry in rewards:
		_add_reward_row(table, entry)

	# --- Footer ---
	var footer := HBoxContainer.new()
	footer.name = "ProfileFooter"
	footer.add_theme_constant_override("separation", 10)
	column.add_child(footer)
	var footer_spacer := Control.new()
	footer_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(footer_spacer)
	var back := Button.new()
	back.name = "ProfileBack"
	back.text = _t("PROFILE_BACK")
	back.custom_minimum_size = Vector2(190, 44)
	back.theme = _button_theme()
	back.pressed.connect(_on_back, CONNECT_DEFERRED if is_inside_tree() else 0)
	footer.add_child(back)
	if is_inside_tree():
		back.call_deferred("grab_focus")


func _add_reward_row(parent: Control, entry: Dictionary) -> void:
	var required := int(entry.get("rank", 0))
	var unlocked := is_unlocked(required)
	var unlock_ids: Array = entry.get("unlocks", [])
	var names: Array[String] = []
	for unlock_id in unlock_ids:
		names.append(_reward_name(str(unlock_id)))
	if names.is_empty():
		names.append("-")

	var row := PanelContainer.new()
	row.name = "RewardRow%d" % required
	row.set_meta("rank", required)
	row.set_meta("unlocked", unlocked)
	var fill := Color("123528") if unlocked else Color("1a2140")
	var border := GREEN if unlocked else BORDER
	row.add_theme_stylebox_override("panel", _frame(fill, border, 8, 6))
	parent.add_child(row)

	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	row.add_child(line)
	var requirement := _label(line, _t("PROFILE_REQUIREMENT") % required, AMBER if unlocked else MUTED, 11)
	requirement.name = "RewardRank%d" % required
	requirement.custom_minimum_size = Vector2(150, 0)
	var reward_name := _label(line, " · ".join(names), TEXT if unlocked else MUTED, 13)
	reward_name.name = "RewardName%d" % required
	reward_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reward_name.clip_text = true
	var state := _label(
		line,
		_t("PROFILE_STATE_UNLOCKED") if unlocked else _t("PROFILE_STATE_LOCKED"),
		GREEN if unlocked else MUTED,
		11
	)
	state.name = "RewardState%d" % required
	state.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	state.custom_minimum_size = Vector2(120, 0)


func _on_back() -> void:
	closed.emit()


func _label(parent: Control, text: String, color: Color, size := 14) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", size)
	parent.add_child(label)
	return label


func _frame(fill: Color, border: Color, radius := 10, pad := 12) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = pad
	style.content_margin_right = pad
	style.content_margin_top = pad
	style.content_margin_bottom = pad
	return style


func _bar(fill: Color, border: Color, radius := 7) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	return style


func _button_theme() -> Theme:
	var built := Theme.new()
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(8)
		style.content_margin_left = 14
		style.content_margin_right = 14
		style.content_margin_top = 8
		style.content_margin_bottom = 8
		match state:
			"hover":
				style.bg_color = Color("24305a")
				style.border_color = TEAL
				style.set_border_width_all(2)
			"pressed":
				style.bg_color = Color("2c3a6b")
				style.border_color = TEAL
				style.set_border_width_all(2)
			"focus":
				style.bg_color = Color(0, 0, 0, 0)
				style.border_color = AMBER
				style.set_border_width_all(2)
			"disabled":
				style.bg_color = Color("1a2140")
				style.border_color = Color("2c3a6b")
				style.set_border_width_all(1)
			_:
				style.bg_color = PANEL
				style.border_color = BORDER
				style.set_border_width_all(2)
		built.set_stylebox(state, "Button", style)
	built.set_color("font_color", "Button", TEXT)
	built.set_color("font_hover_color", "Button", TEAL)
	built.set_color("font_pressed_color", "Button", TEXT)
	built.set_color("font_focus_color", "Button", TEXT)
	built.set_font_size("font_size", "Button", 14)
	return built

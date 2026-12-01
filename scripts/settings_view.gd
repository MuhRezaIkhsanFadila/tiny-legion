extends Control

# Panel pengaturan: volume Musik/SFX, toggle "kurangi animasi", tombol tutup.
# Teks dwibahasa disimpan di file ini (bukan di scripts/locale.gd) supaya paket
# ini tidak menyentuh kamus yang dipegang agen lain. Pilih teks lewat L.get_lang().
#
# Persistensi: ConfigFile di user://settings.cfg (run otomatis memakai path
# scratch di user://tests/ supaya save pemain tidak pernah tersentuh).
# Volume diterapkan ke bus AudioServer "Music"/"SFX" (linear_to_db, mute saat 0).

const L = preload("res://scripts/locale.gd")

const FILE_PATH := "user://settings.cfg"
const SCRATCH_DIR := "user://tests"
const SECTION_AUDIO := "audio"
const SECTION_ACCESS := "accessibility"
const KEY_MUSIC := "music"
const KEY_SFX := "sfx"
const KEY_REDUCED := "reduced_motion"

const DEFAULT_MUSIC := 0.7
const DEFAULT_SFX := 0.8
const BUSES := {"music": "Music", "sfx": "SFX"}

const BG := Color("0e1630")
const PANEL := Color("1b2547")
const BORDER := Color("2c3a6b")
const TEXT := Color("f4f7ff")
const MUTED := Color("b4c0e0")
const CYAN := Color("2ee6ff")
const AMBER := Color("ffd23f")
const GREEN := Color("3ee58f")

const TEXTS := {
	"title": {"id": "PENGATURAN", "en": "SETTINGS"},
	"subtitle": {"id": "AUDIO & AKSESIBILITAS", "en": "AUDIO & ACCESSIBILITY"},
	"music": {"id": "MUSIK", "en": "MUSIC"},
	"sfx": {"id": "SFX", "en": "SFX"},
	"reduced": {"id": "KURANGI ANIMASI", "en": "REDUCE ANIMATION"},
	"reduced_hint": {
		"id": "Latar berhenti bergerak, transisi dan entrance menu dilewati.",
		"en": "Backdrop motion stops; screen transitions and the menu entrance are skipped.",
	},
	"volume_note": {"id": "0% = senyap (bus di-mute)", "en": "0% = silent (bus muted)"},
	"close": {"id": "TUTUP", "en": "CLOSE"},
	"percent": {"id": "%d%%", "en": "%d%%"},
}

signal closed
signal values_changed(music: float, sfx: float, reduced: bool)

# Satu path per proses untuk run otomatis: save lalu load di tes menunjuk file
# yang sama tanpa menimpa setelan pemain.
static var _scratch_path := ""

var _values: Dictionary = {}


func _init() -> void:
	name = "SettingsPanelHost"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_values = load_values()
	# Dibangun di _init(): tes meng-instans tanpa menempel ke scene tree dan
	# tetap harus bisa memeriksa isi panel.
	_build()


func _t(key: String) -> String:
	var entry: Dictionary = TEXTS.get(key, {})
	return str(entry.get(_lang(), entry.get("id", key)))


func _lang() -> String:
	return L.get_lang()


func _bi(id_text: String, en_text: String) -> String:
	return en_text if _lang() == "en" else id_text


func values() -> Dictionary:
	return _values.duplicate()


func set_volume(key: String, value: float) -> void:
	# Jalur tunggal untuk slider (drag pengguna) dan pemanggil programatik:
	# Godot 4 tidak memancarkan value_changed saat nilai di-set dari kode,
	# jadi penyimpanan tidak boleh bergantung pada sinyal itu saja.
	var linear: float = clampf(value, 0.0, 1.0)
	var slider: HSlider = find_child(("Music" if key == KEY_MUSIC else "Sfx") + "Slider", true, false)
	if slider != null:
		slider.value = linear
	_on_volume_changed(linear, key)


func _build() -> void:
	var dim := ColorRect.new()
	dim.name = "SettingsDim"
	dim.color = Color(BG, 0.94)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var center := CenterContainer.new()
	center.name = "SettingsCenter"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.name = "SettingsPanel"
	panel.custom_minimum_size = Vector2(660, 0)
	panel.add_theme_stylebox_override("panel", _frame(PANEL, BORDER, 14, 24))
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.name = "SettingsColumn"
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)
	var title := _label(column, _t("title"), CYAN, 26)
	title.name = "SettingsTitle"
	var subtitle := _label(column, _t("subtitle"), MUTED, 11)
	subtitle.name = "SettingsSubtitle"
	var note := _label(column, _t("volume_note"), MUTED, 11)
	note.name = "VolumeNote"
	_add_volume_row(column, "Music", _t("music"), KEY_MUSIC)
	_add_volume_row(column, "Sfx", _t("sfx"), KEY_SFX)
	var toggle := CheckButton.new()
	toggle.name = "ReducedMotionToggle"
	toggle.text = _t("reduced")
	toggle.button_pressed = bool(_values.get(KEY_REDUCED, false))
	toggle.add_theme_color_override("font_color", TEXT)
	toggle.add_theme_color_override("font_hover_color", CYAN)
	toggle.add_theme_color_override("font_pressed_color", CYAN)
	toggle.add_theme_font_size_override("font_size", 15)
	toggle.toggled.connect(_on_reduced_toggled)
	column.add_child(toggle)
	var hint := _label(column, _t("reduced_hint"), MUTED, 11)
	hint.name = "ReducedMotionHint"
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(600, 0)
	var footer := HBoxContainer.new()
	footer.name = "SettingsFooter"
	footer.add_theme_constant_override("separation", 10)
	column.add_child(footer)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer)
	var close := Button.new()
	close.name = "SettingsClose"
	close.text = _t("close")
	close.custom_minimum_size = Vector2(190, 44)
	close.theme = _button_theme()
	# Sama seperti tombol main.gd: di dalam pohon sinyal ditunda supaya layar
	# tidak dibangun ulang di tengah callback input.
	close.pressed.connect(_on_close, CONNECT_DEFERRED if is_inside_tree() else 0)
	footer.add_child(close)


func _add_volume_row(parent: Control, prefix: String, caption_text: String, key: String) -> void:
	var row := HBoxContainer.new()
	row.name = prefix + "Row"
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	var caption := _label(row, caption_text, TEXT, 15)
	caption.name = prefix + "Label"
	caption.custom_minimum_size = Vector2(110, 0)
	var slider := HSlider.new()
	slider.name = prefix + "Slider"
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = clampf(float(_values.get(key, 0.5)), 0.0, 1.0)
	slider.custom_minimum_size = Vector2(360, 26)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.add_theme_stylebox_override("slider", _bar(BORDER, 6))
	slider.add_theme_stylebox_override("grabber_area", _bar(CYAN, 6))
	slider.add_theme_stylebox_override("grabber_area_highlight", _bar(GREEN, 6))
	slider.value_changed.connect(_on_volume_changed.bind(key))
	row.add_child(slider)
	var value_label := _label(row, _t("percent") % roundi(slider.value * 100.0), CYAN, 15)
	value_label.name = prefix + "Value"
	value_label.custom_minimum_size = Vector2(56, 0)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _on_volume_changed(value: float, key: String) -> void:
	var linear: float = clampf(value, 0.0, 1.0)
	_values[key] = linear
	var prefix := "Music" if key == KEY_MUSIC else "Sfx"
	var caption: Label = find_child(prefix + "Value", true, false)
	if caption != null:
		caption.text = _t("percent") % roundi(linear * 100.0)
	_persist()
	values_changed.emit(float(_values.get(KEY_MUSIC, 0.0)), float(_values.get(KEY_SFX, 0.0)), bool(_values.get(KEY_REDUCED, false)))


func _on_reduced_toggled(pressed: bool) -> void:
	_values[KEY_REDUCED] = pressed
	_persist()
	values_changed.emit(float(_values.get(KEY_MUSIC, 0.0)), float(_values.get(KEY_SFX, 0.0)), pressed)


func _on_close() -> void:
	closed.emit()


func _persist() -> void:
	save_values(_values)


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


func _bar(fill: Color, radius := 4) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(radius)
	style.content_margin_top = 3
	style.content_margin_bottom = 3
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
				style.border_color = CYAN
			"pressed":
				style.bg_color = Color("2c3a6b")
				style.border_color = CYAN
			"focus":
				style.bg_color = Color(0, 0, 0, 0)
				style.border_color = AMBER
				style.set_border_width_all(2)
			"disabled":
				style.bg_color = Color("1a2140")
				style.border_color = Color("2c3a6b")
			_:
				style.bg_color = PANEL
				style.border_color = BORDER
				style.set_border_width_all(2)
		built.set_stylebox(state, "Button", style)
	built.set_color("font_color", "Button", TEXT)
	built.set_color("font_hover_color", "Button", CYAN)
	built.set_color("font_pressed_color", "Button", TEXT)
	built.set_font_size("font_size", "Button", 14)
	return built


# --- Persistensi + audio --------------------------------------------------


static func settings_path() -> String:
	if DisplayServer.get_name() == "headless" or OS.get_cmdline_args().has("--script"):
		if _scratch_path == "":
			_scratch_path = "%s/settings-cfg-%d.cfg" % [SCRATCH_DIR, Time.get_ticks_usec()]
		return _scratch_path
	return FILE_PATH


static func default_values() -> Dictionary:
	return {KEY_MUSIC: DEFAULT_MUSIC, KEY_SFX: DEFAULT_SFX, KEY_REDUCED: false}


static func load_values() -> Dictionary:
	var values: Dictionary = default_values()
	var path := settings_path()
	if not FileAccess.file_exists(path):
		return values
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return values
	values[KEY_MUSIC] = clampf(float(config.get_value(SECTION_AUDIO, KEY_MUSIC, values[KEY_MUSIC])), 0.0, 1.0)
	values[KEY_SFX] = clampf(float(config.get_value(SECTION_AUDIO, KEY_SFX, values[KEY_SFX])), 0.0, 1.0)
	values[KEY_REDUCED] = bool(config.get_value(SECTION_ACCESS, KEY_REDUCED, values[KEY_REDUCED]))
	return values


static func save_values(values: Dictionary) -> bool:
	var path := settings_path()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var config := ConfigFile.new()
	config.set_value(SECTION_AUDIO, KEY_MUSIC, clampf(float(values.get(KEY_MUSIC, DEFAULT_MUSIC)), 0.0, 1.0))
	config.set_value(SECTION_AUDIO, KEY_SFX, clampf(float(values.get(KEY_SFX, DEFAULT_SFX)), 0.0, 1.0))
	config.set_value(SECTION_ACCESS, KEY_REDUCED, bool(values.get(KEY_REDUCED, false)))
	var result := config.save(path)
	if result != OK:
		return false
	apply_audio(values)
	return true


# Volume linear 0..1 -> bus AudioServer. 0 berarti mute, bukan -inf dB.
static func apply_audio(values: Dictionary) -> void:
	for key in BUSES:
		var index := _ensure_bus(str(BUSES[key]))
		if index < 0:
			continue
		var linear: float = clampf(float(values.get(key, 0.5)), 0.0, 1.0)
		AudioServer.set_bus_mute(index, linear <= 0.0001)
		AudioServer.set_bus_volume_db(index, linear_to_db(clampf(linear, 0.0001, 1.0)))


static func bus_index(bus_name: String) -> int:
	return AudioServer.get_bus_index(bus_name)


static func _ensure_bus(bus_name: String) -> int:
	var index := AudioServer.get_bus_index(bus_name)
	if index >= 0:
		return index
	AudioServer.add_bus()
	index = AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, bus_name)
	AudioServer.set_bus_send(index, "Master")
	return index

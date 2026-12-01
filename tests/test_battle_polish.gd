extends "res://tests/test_base.gd"

# Kontrak poles layar pertempuran (PRD 4.5): target klik, keterbacaan, kontras,
# dan sisa teks campur bahasa. Angka acuan diambil dari scripts/ui_tokens.gd,
# bukan angka lepas, supaya tes dan view tidak bisa menyimpang.

const TeamBattleView = preload("res://scripts/team_battle_view.gd")
const LocaleScript = preload("res://scripts/locale.gd")
const Tokens = preload("res://scripts/ui_tokens.gd")
const BATTLE_SOURCE := "res://scripts/team_battle_view.gd"

# Tombol transport yang wajib jadi target klik 40x40 (target 44) dan bisa
# difokus keyboard.
const TRANSPORT_BUTTONS := ["PlayButton", "SkipButton", "Speed1X", "Speed2X", "Speed4X"]

# Label yang teksnya penting: judul, hitungan aksi, hasil, roster, log, lane,
# nama unit, dan badge KO. Semua wajib >= 12 px.
const IMPORTANT_LABELS := [
	"BattleTitle", "BattleEyebrow", "BattleCounter", "BattleVerdict",
	"RosterName", "AlivePlayer", "AliveEnemy", "FormationPlayer", "FormationEnemy",
	"LogHead", "BattleLog", "SpeedCaption", "TransportHint",
	"LanePlayer", "LaneEnemy",
]

# Frasa Inggris yang tidak boleh muncul sebagai teks label di mode ID.
const FORBIDDEN_ENGLISH_IN_ID := [
	"COMBAT LOG", "ACTIONS", "ALIVE", "DONE", "SPEED", "PLAY",
	"PAUSE", "CONTINUE", "SKIP", "FRONT LINE", "YOUR LEGION",
	"ENGINEERING ACADEMY", "RESULT LOCKED", "BATTLE FINISHED",
]


func _ready() -> void:
	LocaleScript.set_lang("id")


func _card(id: String, name: String, hp: int, skill: String, element: String) -> Dictionary:
	return {"id": id, "name": name, "hp": hp, "type": "technique", "skill": skill, "element": element}


func _entries() -> Array:
	# "Artillery" adalah nama terpanjang di card_data, jadi tes memakai kasus
	# terburuk untuk lebar label nama unit.
	var player: Array = []
	var enemy: Array = []
	for i in range(5):
		player.append({"uid": "p%d" % i, "level": 1, "stars": 1, "row": "front" if i < 2 else "back",
			"card": _card("artillery", "Artillery", 7, "barrage", "air")})
		enemy.append({"uid": "e%d" % i, "level": 2, "stars": 2, "row": "front" if i < 2 else "back",
			"card": _card("artillery", "Artillery", 7, "barrage", "air")})
	return [player, enemy]


func _battle(w: float = 1280.0, h: float = 720.0) -> Control:
	var view: Control = TeamBattleView.new()
	view.size = Vector2(w, h)
	var entries := _entries()
	view.configure(entries[0], entries[1], {"events": []})
	# Footer memakai posisi absolut (bukan HBox/VBox) sehingga rect tombol sudah
	# final tanpa menunggu frame; tes headless tetap mengukur geometri nyata.
	return view


func _rect_in_view(node: Control, view: Control) -> Rect2:
	var global: Rect2 = node.get_global_rect()
	return Rect2(global.position - view.get_global_rect().position, global.size)


func _luminance(color: Color) -> float:
	var lin := color.srgb_to_linear()
	return 0.2126 * lin.r + 0.7152 * lin.g + 0.0722 * lin.b


func _contrast(a: Color, b: Color) -> float:
	var la := _luminance(a)
	var lb := _luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


func _has_phrase(text: String, phrase: String) -> bool:
	var re := RegEx.new()
	if re.compile("\\b" + phrase) != OK:
		return false
	return re.search(text.to_upper()) != null


func _texts(node: Node, out: Array) -> Array:
	if node is Label or node is Button:
		out.append(str(node.text))
	for child in node.get_children():
		_texts(child, out)
	return out


func test_transport_buttons_are_touch_targets_at_720p_and_1080p() -> void:
	for resolution in [Vector2(1280, 720), Vector2(1920, 1080)]:
		var view := _battle(resolution.x, resolution.y)
		for button_name in TRANSPORT_BUTTONS:
			var button: Button = view.find_child(button_name, true, false)
			if not check(button != null, "%s ada di layar %s" % [button_name, resolution]):
				continue
			check(button.size.y >= Tokens.MIN_TOUCH, "%s tinggi %.1f px >= %d (PRD 4.5 target klik)" % [button_name, button.size.y, Tokens.MIN_TOUCH])
			check(button.size.y >= Tokens.MIN_BUTTON_HEIGHT - 0.5, "%s memakai token MIN_BUTTON_HEIGHT %d (sekarang %.1f)" % [button_name, Tokens.MIN_BUTTON_HEIGHT, button.size.y])
			check(button.size.x >= Tokens.MIN_TOUCH, "%s lebar %.1f px >= %d" % [button_name, button.size.x, Tokens.MIN_TOUCH])
			check(int(button.get_theme_font_size("font_size")) >= Tokens.MIN_TEXT, "%s memakai teks >= %d px" % [button_name, Tokens.MIN_TEXT])
		view.free()


func test_transport_buttons_never_overlap_and_stay_inside_the_footer() -> void:
	for resolution in [Vector2(1280, 720), Vector2(1920, 1080)]:
		var view := _battle(resolution.x, resolution.y)
		var transport: Control = view.get_node("Transport")
		var transport_rect := _rect_in_view(transport, view)
		var rects: Array = []
		for button_name in TRANSPORT_BUTTONS:
			var button: Button = view.find_child(button_name, true, false)
			if button == null:
				continue
			rects.append([button_name, _rect_in_view(button, view)])
		for i in range(rects.size()):
			for j in range(i + 1, rects.size()):
				check(not rects[i][1].intersects(rects[j][1]),
					"%s dan %s tidak bertumpuk di %s" % [rects[i][0], rects[j][0], resolution])
		for entry in rects:
			check(transport_rect.grow(0.5).encloses(entry[1]),
				"%s tetap di dalam panel transport di %s" % [entry[0], resolution])
		check(Rect2(Vector2.ZERO, view.size).grow(0.5).encloses(transport_rect),
			"panel transport tidak melewati footer di %s" % resolution)
		var log_panel := _rect_in_view(view.get_node("LogPanel"), view)
		check(not log_panel.intersects(transport_rect), "log dan transport tidak bertumpuk di %s" % resolution)
		var arena := _rect_in_view(view.get_node("Arena"), view)
		check(arena.end.y <= log_panel.position.y + 0.5, "arena tidak menabrak footer di %s" % resolution)
		view.free()


func test_important_labels_are_at_least_twelve_pixels() -> void:
	for resolution in [Vector2(1280, 720), Vector2(1920, 1080)]:
		var view := _battle(resolution.x, resolution.y)
		for label_name in IMPORTANT_LABELS:
			var label: Label = view.find_child(label_name, true, false)
			if not check(label != null, "label %s ada" % label_name):
				continue
			check(int(label.get_theme_font_size("font_size")) >= Tokens.MIN_TEXT,
				"%s >= %d px di %s (sekarang %d)" % [label_name, Tokens.MIN_TEXT, resolution, int(label.get_theme_font_size("font_size"))])
		for uid in view.states.keys():
			var name_label: Label = view.find_child("UnitName" + str(uid), true, false)
			var ko_label: Label = view.find_child("KO" + str(uid), true, false)
			check(int(name_label.get_theme_font_size("font_size")) >= Tokens.MIN_TEXT,
				"nama unit %s >= %d px" % [uid, Tokens.MIN_TEXT])
			check(int(ko_label.get_theme_font_size("font_size")) >= Tokens.MIN_TEXT,
				"badge KO %s >= %d px" % [uid, Tokens.MIN_TEXT])
		view.free()


func test_card_meta_and_status_stay_ten_pixels_and_are_not_clipped() -> void:
	var view := _battle()
	var font: Font = ThemeDB.fallback_font
	# shield memberi badge "SH 8" di e0, status memberi badge "BURN" di p0,
	# jadi kedua label benar-benar berisi teks saat diukur.
	view.apply_event({"kind": "shield", "target": "e0", "amount": 8, "shield": 8, "hp": 198, "max_hp": 198, "energy": 40})
	view.apply_event({"kind": "status", "target": "p0", "applied": "BURN", "turns": 2})
	for uid in ["p0", "e0"]:
		var unit: Control = view.find_child("TeamUnit" + str(uid), true, false)
		for label_name in ["UnitMeta", "Status"]:
			var label: Label = view.find_child(label_name + str(uid), true, false)
			if not check(label != null and str(label.text) != "", "%s %s terisi" % [label_name, uid]):
				continue
			var font_size: int = int(label.get_theme_font_size("font_size"))
			check(font_size >= 10 and font_size < Tokens.MIN_TEXT,
				"%s %s memakai 10-11 px karena kartu 104 px (sekarang %d)" % [label_name, uid, font_size])
			var rect := Rect2(label.position, label.size)
			check(Rect2(Vector2.ZERO, unit.size).grow(0.5).encloses(rect), "%s %s muat di kartu" % [label_name, uid])
			var width: float = font.get_string_size(str(label.text), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
			check(width <= rect.size.x, "%s %s '%s' %.1f px <= kotak %.1f px" % [label_name, uid, label.text, width, rect.size.x])
	view.free()


func test_indonesian_mode_has_no_english_battle_labels() -> void:
	LocaleScript.set_lang("id")
	var view := _battle()
	# Log, meta, dan badge diisi dulu supaya semua teks dinamis ikut discan
	# (placeholder log kosong berasal dari key Locale, bukan teks keras view).
	view.apply_event({"kind": "skill", "actor": "p0", "target": "e0", "skill": "barrage", "damage": 5, "hp": 120, "max_hp": 198, "energy": 40, "shield": 4})
	view.apply_event({"kind": "ko", "target": "e1", "hp": 0})
	var texts: Array = _texts(view, [])
	var joined: String = "\n".join(texts)
	for phrase in FORBIDDEN_ENGLISH_IN_ID:
		check(not _has_phrase(joined, phrase), "frasa Inggris '%s' muncul di mode ID" % phrase)
	check(joined.contains("AKSI 0 / 0"), "hitungan aksi tampil Indonesia: %s" % joined)
	check(joined.contains(LocaleScript.t("TEAM_BATTLE_LOG", "id")), "judul log memakai key id")
	check(joined.contains(LocaleScript.t("TEAM_BATTLE_SPEED", "id")), "caption kecepatan memakai key id")
	view.free()
	LocaleScript.set_lang("id")


func test_battle_source_has_no_hardcoded_english_battle_copy() -> void:
	var source := FileAccess.get_file_as_string(BATTLE_SOURCE)
	if not check(source.length() > 1000, "sumber team_battle_view.gd terbaca"):
		return
	# Hanya literal string yang diperiksa: nama key Locale (TEAM_BATTLE_ACTIONS,
	# COMMON_SKIP, ...) dan nama konstanta (MAX_SPEED) bukan teks tampil.
	var literals := RegEx.new()
	literals.compile("\"([^\"\n]*)\"")
	var key_name := RegEx.new()
	key_name.compile("^(TEAM_BATTLE|TEAM_RESULT|COMMON|CARD_SKILL|ELEMENT)_[A-Z0-9_]+$")
	var copy: Array = []
	for found in literals.search_all(source):
		var literal: String = found.get_string(1)
		if key_name.search(literal) == null:
			copy.append(literal)
	var joined: String = "\n".join(copy)
	for phrase in ["COMBAT LOG", "ACTIONS", "ALIVE", "DONE", "SPEED", "PAUSE", "SKIP", "REPLAY"]:
		check(not joined.contains(phrase), "tidak ada teks keras '%s' di team_battle_view.gd" % phrase)


func test_transport_buttons_stay_keyboard_focusable_with_visible_focus_text() -> void:
	var view := _battle()
	var panel_bg: Color = TeamBattleView.COLORS.panel_hi
	for button_name in TRANSPORT_BUTTONS:
		var button: Button = view.find_child(button_name, true, false)
		if not check(button != null, "%s ada" % button_name):
			continue
		eq(button.focus_mode, Control.FOCUS_ALL, "%s bisa difokus Tab" % button_name)
		check(button.has_theme_stylebox_override("focus"), "%s punya stylebox fokus" % button_name)
		var focus_color: Color = button.get_theme_color("font_focus_color")
		check(_contrast(focus_color, panel_bg) >= Tokens.MIN_CONTRAST,
			"%s font_focus_color kontras %.2f:1 (bukan putih di atas putih)" % [button_name, _contrast(focus_color, panel_bg)])
	view.free()


func test_lane_and_element_text_contrast_meets_aa() -> void:
	var view := _battle()
	# Lantai arena paling terang (tema Arena Neon).
	var floor: Color = TeamBattleView.FLOOR_LIGHTEST
	for label_name in ["LanePlayer", "LaneEnemy"]:
		var label: Label = view.find_child(label_name, true, false)
		var color: Color = label.get_theme_color("font_color")
		check(_contrast(color, floor) >= Tokens.MIN_CONTRAST,
			"%s kontras %.2f:1 di atas lantai (alpha %.2f)" % [label_name, _contrast(color, floor), color.a])
	for uid in view.states.keys():
		var tag = view.find_child("ElementTag" + str(uid), true, false)
		if not check(tag != null, "tag elemen %s ada" % uid):
			continue
		check(_contrast(tag.ink, TeamBattleView.CARD_BG) >= Tokens.MIN_CONTRAST,
			"teks elemen %s kontras %.2f:1 di kartu" % [uid, _contrast(tag.ink, TeamBattleView.CARD_BG)])
	# Status unit memakai pink di atas badan kartu gelap.
	var status: Label = view.find_child("Statusp0", true, false)
	check(_contrast(status.get_theme_color("font_color"), TeamBattleView.CARD_BG) >= Tokens.MIN_CONTRAST,
		"status unit kontras %.2f:1" % _contrast(status.get_theme_color("font_color"), TeamBattleView.CARD_BG))
	view.free()


func test_footer_height_keeps_arena_at_minimum_and_log_lines_visible() -> void:
	for resolution in [Vector2(1280, 720), Vector2(1920, 1080), Vector2(1280, 620)]:
		var view := _battle(resolution.x, resolution.y)
		var arena: Control = view.get_node("Arena")
		check(arena.size.y >= 300.0, "arena %.1f px >= 300 di %s" % [arena.size.y, resolution])
		var log_label: Label = view.find_child("BattleLog", true, false)
		var font_size: int = int(log_label.get_theme_font_size("font_size"))
		check(log_label.size.y >= 5.0 * float(font_size),
			"log memuat 5 baris di %s (kotak %.1f px, baris %d px)" % [resolution, log_label.size.y, font_size])
		view.free()


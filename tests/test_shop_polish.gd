extends "res://tests/test_base.gd"

# Poles layar toko (F5): target klik, keterbacaan, kontras, konsistensi.
# Angka acuan diambil dari scripts/ui_tokens.gd (MIN_BUTTON_HEIGHT, MIN_TEXT,
# MIN_CONTRAST) supaya tes tidak memaku angka baru.

const Tokens = preload("res://scripts/ui_tokens.gd")
const DeckView = preload("res://scripts/command_deck_view.gd")
const Locale = preload("res://scripts/locale.gd")


## Lebar baris terlebar pada font efektif label.
func _widest_line(node: Control) -> float:
	# Label dan Button sama-sama punya `text`; baca lewat get() biar tipe aman.
	var font: Font = node.get_theme_font("font")
	var size: int = node.get_theme_font_size("font_size")
	var widest := 0.0
	for line in str(node.get("text")).split("\n"):
		widest = maxf(widest, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
	return widest


func _game(filled := false, deck_size := 5):
	var g = load("res://main.tscn").instantiate()
	g.save_path = "user://tests/shop-polish-%d.json" % Time.get_ticks_usec()
	g.test_seed = 3301
	g.test_shop_offer_ids.assign(["guard", "blade", "artillery", "titan", "bomber"])
	g.start_new_game(deck_size)
	g.run_state.coins = 40
	if filled:
		g.add_test_cards_and_fill_deck()
	g.show_shop()
	return g


func _collect_buttons(node: Node, out: Array) -> Array:
	if node is Button:
		out.append(node)
	for child in node.get_children():
		_collect_buttons(child, out)
	return out


func _buttons(root: Node) -> Array:
	return _collect_buttons(root, [])


func _collect_labels(node: Node, out: Array) -> Array:
	if node is Label:
		out.append(node)
	for child in node.get_children():
		_collect_labels(child, out)
	return out


func _labels(root: Node) -> Array:
	return _collect_labels(root, [])


func _panel_of(node: Node) -> PanelContainer:
	var parent := node.get_parent()
	while parent != null:
		if parent is PanelContainer:
			return parent
		parent = parent.get_parent()
	return null


func _font_width(label: Label) -> float:
	var font: Font = label.get_theme_font("font")
	var size: int = label.get_theme_font_size("font_size")
	return font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


func _font_height(label: Label) -> float:
	var font: Font = label.get_theme_font("font")
	var size: int = label.get_theme_font_size("font_size")
	return font.get_height(size) * float(label.text.split("\n").size())


func _luminance(color: Color) -> float:
	var channels := [color.r, color.g, color.b]
	var linear: Array = []
	for value in channels:
		var c: float = value
		linear.append(c / 12.92 if c <= 0.03928 else pow((c + 0.055) / 1.055, 2.4))
	return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2]


func _contrast(a: Color, b: Color) -> float:
	var high: float = maxf(_luminance(a), _luminance(b))
	var low: float = minf(_luminance(a), _luminance(b))
	return (high + 0.05) / (low + 0.05)


func test_every_shop_button_reaches_minimum_touch_height() -> void:
	# Slot kosong: tombol TEMPATKAN ikut diukur.
	var empty = _game(false)
	var empty_buttons := _buttons(empty.screen)
	check(empty_buttons.size() >= 7, "toko kosong punya banyak tombol (dapat %d)" % empty_buttons.size())
	for button in empty_buttons:
		check(button.size.y >= Tokens.MIN_BUTTON_HEIGHT, "%s tinggi %.1f < %d px" % [button.name, button.size.y, Tokens.MIN_BUTTON_HEIGHT])
	empty.free()
	# Formasi terisi: overlay slot, kartu cadangan, BELI, REROLL.
	var filled = _game(true)
	var filled_buttons := _buttons(filled.screen)
	for button in filled_buttons:
		check(button.size.y >= Tokens.MIN_BUTTON_HEIGHT, "%s tinggi %.1f < %d px (formasi penuh)" % [button.name, button.size.y, Tokens.MIN_BUTTON_HEIGHT])
	filled.free()


func test_named_shop_controls_use_target_height() -> void:
	var g = _game(false)
	for id in ["PlaceSlot0", "PlaceSlot1", "SellButton", "DeselectButton", "BenchButton", "StartMission", "RerollButton", "BuyButton0", "BuyButton4"]:
		var control = g.screen.find_child(id, true, false)
		if not check(control != null, "%s dirender" % id):
			continue
		check(control.size.y >= Tokens.MIN_BUTTON_HEIGHT, "%s setinggi target klik (%.1f px)" % [id, control.size.y])
	g.free()


func test_shop_buttons_never_overlap_each_other() -> void:
	var g = _game(true)
	var buttons := _buttons(g.screen)
	var rects: Array = []
	for button in buttons:
		rects.append(Rect2(button.get_global_rect().position, button.get_global_rect().size))
	for a in rects.size():
		for b in range(a + 1, rects.size()):
			check(not rects[a].intersects(rects[b]), "%s dan %s tidak bertumpuk" % [buttons[a].name, buttons[b].name])
	g.free()


func test_buy_button_sits_inside_its_offer_card() -> void:
	var g = _game(false)
	for i in range(5):
		var card = g.screen.find_child("OfferCard%d" % i, true, false)
		var buy = g.screen.find_child("BuyButton%d" % i, true, false)
		if not check(card != null and buy != null, "kartu %d dan tombol BELI dirender" % i):
			continue
		check(_panel_of(buy) == card, "BELI %d adalah anak langsung kartu tawaran" % i)
		var card_box := Rect2(Vector2.ZERO, card.size)
		check(card_box.encloses(Rect2(buy.position, buy.size)), "BELI %d muat di kartu 203x104" % i)
		check(card.size.x >= 203.0 and card.size.y >= Tokens.MIN_BUTTON_HEIGHT * 2.0, "kartu %d cukup tinggi untuk teks + tombol (%.0fx%.0f)" % [i, card.size.x, card.size.y])
	g.free()


func test_buttons_stay_inside_their_parent_panels() -> void:
	var g = _game(true)
	for panel_id in ["Formation", "CommandRail", "Bench", "Offers"]:
		var panel = g.screen.find_child(panel_id, true, false)
		if not check(panel != null, "panel %s ada" % panel_id):
			continue
		var panel_box := Rect2(Vector2.ZERO, panel.size)
		for button in _buttons(panel):
			# Tombol diukur relatif terhadap host absolut panel.
			check(panel_box.encloses(Rect2(button.position, button.size)), "%s tidak keluar dari panel %s" % [button.name, panel_id])
	g.free()


func test_offer_card_text_fits_without_clipping() -> void:
	var g = _game(false)
	for i in range(5):
		var card = g.screen.find_child("OfferCard%d" % i, true, false)
		if not check(card != null, "kartu %d ada" % i):
			continue
		var texts := _labels(card)
		check(texts.size() == 3, "kartu %d memuat nama, stat, skill (dapat %d)" % [i, texts.size()])
		for label in texts:
			check(label.get_theme_font_size("font_size") >= Tokens.MIN_TEXT, "%s font >= %d px (dapat %d)" % [label.text, Tokens.MIN_TEXT, label.get_theme_font_size("font_size")])
			check(_font_width(label) <= label.size.x + 0.5, "%s tidak terpotong horizontal (%.0f <= %.0f)" % [label.text, _font_width(label), label.size.x])
			check(_font_height(label) <= label.size.y + 0.5, "%s tidak terpotong vertikal (%.0f <= %.0f)" % [label.text, _font_height(label), label.size.y])
			check(label.position.y + label.size.y <= card.size.y - 2.0, "%s tidak menabrak dasar kartu" % label.text)
	g.free()


func test_offer_card_text_rows_do_not_collide() -> void:
	var g = _game(false)
	for i in range(5):
		var card = g.screen.find_child("OfferCard%d" % i, true, false)
		if card == null:
			continue
		var rects: Array = []
		for label in _labels(card):
			rects.append(Rect2(label.position, label.size))
		var buy = card.find_child("BuyButton%d" % i, true, false)
		for a in rects.size():
			for b in range(a + 1, rects.size()):
				check(not rects[a].intersects(rects[b]), "baris teks kartu %d tidak bertumpuk" % i)
			if buy != null:
				check(not rects[a].intersects(Rect2(buy.position, buy.size)), "teks kartu %d tidak menutup tombol BELI" % i)
	g.free()


func test_every_shop_text_meets_minimum_font_size() -> void:
	var g = _game(true)
	for label in _labels(g.screen):
		check(label.get_theme_font_size("font_size") >= Tokens.MIN_TEXT, "teks '%s' font %d px < %d px" % [label.text.left(28), label.get_theme_font_size("font_size"), Tokens.MIN_TEXT])
	for button in _buttons(g.screen):
		check(button.get_theme_font_size("font_size") >= Tokens.MIN_TEXT, "label tombol '%s' font %d px < %d px" % [button.name, button.get_theme_font_size("font_size"), Tokens.MIN_TEXT])
	g.free()


func test_shop_text_contrast_on_white_panel() -> void:
	# Rasio dihitung dari warna konstanta view, bukan dari nilai yang ditebak.
	var ink: Color = DeckView.INK
	var dim: Color = DeckView.DIM
	var teal: Color = DeckView.TEAL
	var gold: Color = DeckView.GOLD
	var coral: Color = DeckView.CORAL
	# Tema Arena Neon: teks terang di atas panel toko gelap.
	var panel: Color = DeckView.PANEL_BG
	check(_contrast(ink, panel) >= Tokens.MIN_CONTRAST, "INK di panel %.2f:1" % _contrast(ink, panel))
	check(_contrast(dim, panel) >= Tokens.MIN_CONTRAST, "DIM di panel %.2f:1" % _contrast(dim, panel))
	check(_contrast(teal, panel) >= Tokens.MIN_CONTRAST, "TEAL di panel %.2f:1" % _contrast(teal, panel))
	check(_contrast(gold, panel) >= Tokens.MIN_CONTRAST, "GOLD di panel %.2f:1" % _contrast(gold, panel))
	check(_contrast(coral, panel) >= Tokens.MIN_CONTRAST, "CORAL di panel %.2f:1" % _contrast(coral, panel))
	check(_contrast(dim, DeckView.DISABLED_BG) >= Tokens.MIN_CONTRAST, "teks nonaktif %.2f:1 di bg nonaktif" % _contrast(dim, DeckView.DISABLED_BG))
	check(_contrast(ink, DeckView.HOVER_BG) >= Tokens.MIN_CONTRAST, "teks hover %.2f:1 di bg hover" % _contrast(ink, DeckView.HOVER_BG))
	check(_contrast(ink, DeckView.PRESS_BG) >= Tokens.MIN_CONTRAST, "teks pressed %.2f:1 di bg pressed" % _contrast(ink, DeckView.PRESS_BG))


func test_focus_and_hover_colors_are_set_on_shop_buttons() -> void:
	var g = _game(false)
	for button in _buttons(g.screen):
		check(button.has_theme_color_override("font_focus_color"), "%s punya font_focus_color" % button.name)
		check(button.has_theme_color_override("font_hover_color"), "%s punya font_hover_color" % button.name)
		check(button.has_theme_stylebox_override("focus"), "%s punya style fokus emas" % button.name)
		check(button.has_theme_stylebox_override("hover"), "%s punya style hover" % button.name)
	g.free()


func test_launch_controls_and_reason_stay_inside_rail() -> void:
	var g = _game(true)
	var rail = g.screen.find_child("CommandRail", true, false)
	var start = rail.find_child("StartMission", true, false)
	var reason = rail.find_child("LaunchReason", true, false)
	if check(start != null and reason != null, "MULAI MISI + alasan peluncuran ada di rail"):
		var rail_box := Rect2(Vector2.ZERO, rail.size)
		check(rail_box.encloses(Rect2(start.position, start.size)), "MULAI MISI di dalam rail 336x354")
		check(rail_box.encloses(Rect2(reason.position, reason.size)), "alasan peluncuran di dalam rail")
		check(reason.position.y >= start.position.y + start.size.y, "alasan duduk di bawah tombol tanpa tumpang tindih")
		check(not reason.text.is_empty(), "alasan peluncuran tertulis")
	g.free()


func test_shop_panels_are_disjoint_and_inside_viewport() -> void:
	var g = _game(true)
	var names := ["Formation", "CommandRail", "Bench", "Offers"]
	var boxes: Array = []
	for id in names:
		var panel = g.screen.find_child(id, true, false)
		if not check(panel != null, "panel %s ada" % id):
			continue
		var box := Rect2(panel.position, panel.size)
		boxes.append([id, box])
		check(box.position.x >= 0.0 and box.position.y >= 0.0, "%s mulai di dalam layar" % id)
		check(box.position.y + box.size.y <= 720.0, "%s tidak melewati dasar 720p (%.0f)" % [id, box.position.y + box.size.y])
	for a in boxes.size():
		for b in range(a + 1, boxes.size()):
			check(not boxes[a][1].intersects(boxes[b][1]), "%s dan %s tidak bertumpuk" % [boxes[a][0], boxes[b][0]])
	g.free()


func test_bench_pick_button_is_a_touch_target() -> void:
	# Formasi kosong: seluruh koleksi duduk di cadangan sehingga tombol pilih ada.
	var g = _game(false)
	var bench = g.screen.find_child("Bench", true, false)
	var picks := _buttons(bench)
	check(picks.size() > 0, "panel cadangan punya tombol pilih")
	for button in picks:
		check(button.size.y >= Tokens.MIN_BUTTON_HEIGHT, "tombol cadangan %s setinggi %.1f px" % [button.name, button.size.y])
		check(button.size.x >= 40.0, "tombol cadangan %s cukup lebar (%.1f px)" % [button.name, button.size.x])
	g.free()


func test_language_button_follows_shop_touch_rules() -> void:
	var g = _game(false)
	var button = g.screen.find_child("ShopLanguageButton", true, false)
	if check(button != null, "tombol bahasa dirender di toko"):
		check(button.size.y >= Tokens.MIN_BUTTON_HEIGHT, "tombol bahasa setinggi target klik (%.1f px)" % button.size.y)
		check(button.position.y + button.size.y <= 140.0, "tombol bahasa tidak menabrak panel formasi")
	g.free()


func test_no_shop_text_is_clipped_in_either_language() -> void:
	# Tangkapan terakhir: clip_text menyembunyikan luapan, jadi lebar tiap baris
	# diukur pada font efektifnya dan dibandingkan dengan kotak label.
	for lang in ["id", "en"]:
		Locale.set_lang(lang)
		var g = _game(true)
		for label in _labels(g.screen):
			if label.text.strip_edges().is_empty():
				continue
			check(_widest_line(label) <= label.size.x + 0.5, "[%s] teks '%s' terpotong (%.0f > %.0f)" % [lang, label.text.left(26), _widest_line(label), label.size.x])
		for button in _buttons(g.screen):
			if button.text.strip_edges().is_empty():
				continue
			check(_widest_line(button) <= button.size.x - 4.0, "[%s] label tombol %s terpotong (%.0f > %.0f)" % [lang, button.name, _widest_line(button), button.size.x - 4.0])
		g.free()
	Locale.set_lang("id")

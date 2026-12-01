extends Control

const L = preload("res://scripts/locale.gd")
const Tokens = preload("res://scripts/ui_tokens.gd")

signal buy_requested(index: int)
signal reroll_requested
signal launch_requested
signal select_requested(uid: String)
signal slot_requested(index: int)
signal sell_requested
signal bench_requested

const Art = preload("res://scripts/hero_art.gd")
const Backdrop = preload("res://scripts/command_backdrop.gd")
const Rules = preload("res://scripts/combat_engine.gd")
const Syn = preload("res://scripts/synergy.gd")
# Semua teks toko duduk di atas panel putih (#ffffff). Rasio kontras WCAG
# dihitung manual, ambang teks normal 4,5:1:
# INK 12303f = 13,81:1 · DIM 3d5b6d = 7,20:1 · TEAL 00625e = 7,22:1
# GOLD 94420a = 6,90:1 · CORAL a8380a = 6,49:1.
const INK := Color("f4f7ff")
## Latar panel/kartu toko (tema Arena Neon); acuan tes kontras.
const PANEL_BG := Color("1b2547")
const DIM := Color("b4c0e0")
const TEAL := Color("2ee6ff")
const GOLD := Color("ffd23f")
const CORAL := Color("ff5c9d")
# State tombol. Hover lama memakai bg TEAL dengan font TEAL (1,00:1) sehingga
# label hilang saat kursor masuk; biru muda menjaga teks tetap gelap:
# INK di HOVER_BG = 11,35:1 · INK di PRESS_BG = 9,82:1.
# Teks nonaktif: DIM di DISABLED_BG = 6,14:1 (sebelumnya 5b7183 = 4,33:1, gagal).
const HOVER_BG := Color("24305a")
const PRESS_BG := Color("2c3a6b")
const DISABLED_BG := Color("1a2140")
const DISABLED_BORDER := Color("2c3a6b")
# CTA utama: putih di atas TEAL = 7,22:1; hover/pressed memakai teal lebih
# gelap 004d49 sehingga putih tetap 9,73:1 dan label tidak jatuh ke putih-putih.
const TEAL_DEEP := Color("1bb8cc")
# Tinggi satu baris teks: Label di tema ini punya lantai 23 px (2 baris = 49 px),
# jadi semua baris memakai angka ini agar tidak saling menimpa.
const LINE := 23
const LINE2 := 49
var state
var selected := ""
var bonus := {}

func configure(run, offers: Array, uid: String, notice: String) -> void:
	state = run
	selected = uid
	name = "CommandDeck"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(Backdrop.new())
	var entries: Array = []
	for item in state.lineup():
		item.card = CardData.get_card(item.card_id)
		entries.append(item)
	bonus = Syn.compute(entries)
	# Sinergi elemen (PRD 4.6A): 2 hero sama = +8% efek, 3+ = +15% dan +1 ronde.
	var element_line: String = Syn.element_summary(entries)
	var sm: int = Tokens.MIN_TEXT
	label_at(self, L.t("SHOP_BRAND"), Vector2(26, 20), Vector2(750, 30), TEAL, 19)
	var hud := label_at(self, L.t("SHOP_HUD_COUNT") % [state.mission, state.hp, state.deck.size(), state.deck_size, state.coins], Vector2(795, 24), Vector2(460, 25), DIM, 13)
	hud.name = "HudLine"
	var mission: Dictionary = MissionData.get_mission(state.mission)
	label_at(self, L.t("SHOP_HEADLINE"), Vector2(26, 58), Vector2(650, 40), INK, 28)
	label_at(self, L.t("SHOP_LOCATION") % [mission.location, mission.name], Vector2(26, 102), Vector2(900, 24), Color("f4f7ff"), sm)
	var board := panel(self, "Formation", Rect2(26, 140, 878, 354))
	# Kepala blok sinergi pindah ke panel formasi (bersama chip tipe) supaya rail
	# 354 px punya ruang untuk tiga tombol 44 px. Kunci bahasanya tetap SHOP_SYNERGY.
	label_at(board, L.t("SHOP_SYNERGY"), Vector2(15, 7), Vector2(130, LINE), TEAL, sm)
	label_at(board, L.t("SHOP_FORMATION_COUNT") % [state.front_count(), state.back_count()], Vector2(155, 7), Vector2(600, LINE), GOLD, sm)
	var chips := Control.new()
	chips.name = "SynergyChips"
	chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host_of(board).add_child(chips)
	for type in ["power", "technique", "speed"]:
		var tier: int = int(bonus.tiers[type])
		if tier > 0:
			# Kartu belakang mengisi bagian bawah board. Letakkan chip vertikal pada
			# gutter kiri agar tidak tertutup kartu atau memotong label sinergi.
			var chip := label_at(chips, "%s %d" % [str(type).to_upper(), tier], Vector2(14, 44 + chips.get_child_count() * 24), Vector2(108, LINE), TEAL, sm)
			chip.name = "SynergyChip_%s" % type
	# Jumlah slot mengikuti preset: deck 3 = 1 depan + 2 belakang, deck 5 =
	# 2 depan + 3 belakang. Geometri deck 5 tidak diubah; baris deck 3
	# dipusatkan supaya tidak ada slot kosong menggantung di kanan.
	var front := int(state.front_count())
	var back := int(state.back_count())
	var place_h: int = Tokens.MIN_BUTTON_HEIGHT
	for i in range(state.deck_size):
		var p := Vector2.ZERO
		if i < front:
			p = Vector2(342, 40) if front == 1 else Vector2(234 + i * 206, 40)
		else:
			var j := i - front
			p = Vector2(239 + j * 206, 196) if back <= 2 else Vector2(131 + j * 206, 196)
		var slot := panel(board, "LineupSlot%d" % i, Rect2(p, Vector2(194, 146)))
		if i < front:
			# Baris depan diserang lebih dulu oleh combat_engine; unit power di
			# depan jadi prioritas. Penanda dibuat ikon kecil di sudut kanan atas
			# supaya nama kartu tetap terbaca; teks lengkap ada di tooltip.
			var is_power := false
			if i < state.deck.size():
				is_power = str(CardData.get_card(str(find_item(state.deck[i]).card_id)).get("type", "")) == "power"
			var mark := label_at(slot, "⛨" if is_power else "▲", Vector2(164, 0), Vector2(24, LINE), CORAL if is_power else GOLD, sm)
			mark.name = "SlotTarget%d" % i
			mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			mark.tooltip_text = L.t("SHOP_TARGET_TAUNT") if is_power else L.t("SHOP_TARGET_FRONT")
		if i < state.deck.size():
			var item: Dictionary = find_item(state.deck[i])
			unit_content(slot, item, Vector2(194, 146), true)
			var click := button_at(slot, "", "DeckToggle%s" % item.uid, Rect2(0, 0, 194, 146), func(): slot_requested.emit(i))
			click.modulate.a = 0.01
			click.tooltip_text = L.t("SHOP_SLOT_TOOLTIP")
		else:
			label_at(slot, L.t("SHOP_SLOT") % [i + 1, L.t("TEAM_BATTLE_FRONT_LABEL") if i < front else L.t("TEAM_BATTLE_BACK_LABEL")], Vector2(12, 8), Vector2(170, LINE), DIM, sm)
			# Slot kosong tetap target klik penuh: tombol duduk di dasar slot agar
			# tinggi MIN_BUTTON_HEIGHT tidak menabrak nomor slot.
			button_at(slot, L.t("SHOP_PLACE"), "PlaceSlot%d" % i, Rect2(16, 146 - place_h - 16, 162, place_h), func(): slot_requested.emit(i))
	var rail := panel(self, "CommandRail", Rect2(918, 140, 336, 354))
	var bh: int = Tokens.MIN_BUTTON_HEIGHT
	# Kursor vertikal y: tiap baris teks memakai LINE (23 px) dan tiap tombol
	# memakai MIN_BUTTON_HEIGHT, sehingga baris tidak bertumpuk dan blok aksi
	# tetap di dalam rail 354 px.
	# Dana dan nilainya berbagi satu baris supaya tiga tombol 44 px muat.
	label_at(rail, L.t("SHOP_RECRUIT_FUNDS"), Vector2(16, 2), Vector2(120, LINE), DIM, sm)
	var coins := label_at(rail, L.t("SHOP_COINS_VALUE") % state.coins, Vector2(140, 0), Vector2(180, 32), GOLD, 24)
	coins.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var y := 34
	var types := ["power", "technique", "speed"]
	for i in range(3):
		var type: String = types[i]
		var bonus_text: String = [L.t("SHOP_BONUS_HP") % roundi(bonus.hp_bonus * 100), L.t("SHOP_BONUS_ATK") % roundi(bonus.atk_bonus * 100), L.t("SHOP_BONUS_GAUGE") % bonus.gauge_bonus][i]
		var text: String = L.t("SHOP_TYPE_PROGRESS") % [type.to_upper(), bonus.counts[type], bonus_text]
		label_at(rail, text, Vector2(16, y + i * LINE), Vector2(306, LINE), TEAL if bonus.tiers[type] > 0 else DIM, sm)
	y += LINE * 3
	var element_label := label_at(rail, element_line, Vector2(16, y), Vector2(306, LINE), GOLD if not element_line.is_empty() else DIM, sm)
	element_label.name = "SynergyElementLine"
	y += LINE + 2
	var stars := label_at(rail, L.t("SHOP_STARS"), Vector2(16, y), Vector2(303, LINE2), DIM, sm)
	stars.name = "StarsNote"
	y += LINE2 + 4
	var sell := button_at(rail, L.t("SHOP_SELL"), "SellButton", Rect2(16, y, 148, bh), func(): sell_requested.emit())
	sell.disabled = selected.is_empty()
	var deselect := button_at(rail, L.t("SHOP_DESELECT"), "DeselectButton", Rect2(172, y, 148, bh), func(): select_requested.emit(selected))
	deselect.disabled = selected.is_empty()
	y += bh + 6
	# Unit yang dipilih dari formasi bisa dikeluarkan ke cadangan; sebelumnya
	# sinyal bench_requested tidak pernah dipancarkan. Lebar penuh rail 304 px
	# supaya "KE CADANGAN" muat pada font 12 tanpa mengecilkan font ke 10.
	var bench := button_at(rail, L.t("SHOP_UNBENCH"), "BenchButton", Rect2(16, y, 304, bh), func(): bench_requested.emit())
	bench.disabled = selected.is_empty() or selected not in state.deck
	y += bh + 6
	var start := button_at(rail, L.t("SHOP_LAUNCH_COUNT") % [state.deck_size, state.deck_size], "StartMission", Rect2(16, y, 304, bh), func(): launch_requested.emit())
	start.disabled = state.deck.size() != state.deck_size
	# Satu aksi utama: MULAI MISI diisi warna aksen. Putih di atas TEAL 7,22:1;
	# hover/pressed memakai TEAL_DEEP 004d49 (putih 9,73:1) supaya label tidak
	# hilang seperti pada style outline biasa (putih di atas putih).
	var primary := style(TEAL, TEAL)
	primary.set_corner_radius_all(6)
	start.add_theme_stylebox_override("normal", primary)
	var primary_hover := style(TEAL_DEEP, TEAL_DEEP)
	primary_hover.set_corner_radius_all(6)
	start.add_theme_stylebox_override("hover", primary_hover)
	start.add_theme_stylebox_override("pressed", primary_hover)
	start.add_theme_stylebox_override("focus", style(GOLD, Color("24305a"), 2))
	# Tombol mulai cyan terang: teks navy gelap.
	start.add_theme_color_override("font_color", Color("0e1630"))
	start.add_theme_color_override("font_hover_color", Color("0e1630"))
	start.add_theme_color_override("font_pressed_color", Color("0e1630"))
	start.add_theme_color_override("font_focus_color", INK)
	start.add_theme_color_override("font_disabled_color", DIM)
	start.add_theme_font_size_override("font_size", 13)
	y += bh + 2
	var launch_reason := label_at(rail, L.t("SHOP_READY") if not start.disabled else L.t("SHOP_NEED_UNITS_COUNT") % [state.deck.size(), state.deck_size], Vector2(16, y), Vector2(304, LINE), TEAL if not start.disabled else CORAL, sm)
	launch_reason.name = "LaunchReason"
	var bench_panel := panel(self, "Bench", Rect2(26, 496, 1228, 53))
	label_at(bench_panel, L.t("SHOP_BENCH"), Vector2(12, 1), Vector2(135, LINE2), DIM, sm)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(155, 0)
	scroll.size = Vector2(1063, bh + 7)
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# Masuk ke host absolut panel: kalau ditambahkan langsung ke PanelContainer,
	# container akan meregangkannya menutupi label CADANGAN di kiri.
	host_of(bench_panel).add_child(scroll)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	scroll.add_child(row)
	for item in state.collection:
		if item.uid in state.deck:
			continue
		var b := PanelContainer.new()
		b.custom_minimum_size = Vector2(153, bh + 7)
		b.add_theme_stylebox_override("panel", style(GOLD if item.uid == selected else Color("2c3a6b")))
		row.add_child(b)
		var inner := Control.new()
		inner.custom_minimum_size = Vector2(143, bh + 5)
		b.add_child(inner)
		portrait(inner, CardData.get_card(item.card_id), Vector2(0, 0), Vector2(38, 40), item.level)
		label_at(inner, L.t("SHOP_BENCH_CARD") % [CardData.get_card(item.card_id).name, "★".repeat(int(item.get("stars", 11))), item.level], Vector2(42, 0), Vector2(99, LINE2), INK, sm)
		var pick := button_at(inner, "", "DeckToggle%s" % item.uid, Rect2(0, 0, 143, bh + 5), func(): select_requested.emit(item.uid))
		pick.modulate.a = 0.01
	var dock := panel(self, "Offers", Rect2(26, 551, 1228, 143))
	# Tabel 143 px ini = tajuk 23 px + kartu 118 px. Kartu 203x118 memuat 3 baris
	# teks 23 px dan tombol BELI 44 px (116 px isi), jadi tajuk rekrutmen tetap
	# tampil tanpa mengorbankan target klik.
	label_at(dock, L.t("SHOP_OFFERS"), Vector2(12, 0), Vector2(700, LINE), DIM, sm)
	var card_h: int = 118
	for i in offers.size():
		var offer: Dictionary = offers[i]
		var card: Dictionary = CardData.get_card(offer.card_id)
		var p := panel(dock, "OfferCard%d" % i, Rect2(12 + i * 211, LINE, 203, card_h))
		p.set_meta("card_id", card.id)
		portrait(p, card, Vector2(5, 2), Vector2(40, 34), 1)
		label_at(p, card.name, Vector2(50, 0), Vector2(147, LINE), INK, sm)
		# Stat dan skill tampil sebelum membeli supaya lima tawaran bisa dibandingkan.
		label_at(p, L.t("SHOP_OFFER_STATS") % [str(card.type).to_upper(), int(card.hp), int(card.atk)], Vector2(50, LINE + 1), Vector2(147, LINE), DIM, sm)
		# Baris skill memakai lebar kartu penuh: "Unbreakable · INIT 1 · RNG 1"
		# butuh 174 px pada font 12, sedangkan kolom kanan portrait hanya 147 px.
		label_at(p, L.t("SHOP_OFFER_SKILL") % [str(card.skill).capitalize(), int(card.init), int(card.range)], Vector2(5, (LINE + 1) * 2), Vector2(193, LINE), TEAL, sm)
		var buy := button_at(p, L.t("SHOP_BUY") % card.cost if state.coins >= card.cost else L.t("SHOP_NO_COINS"), "BuyButton%d" % i, Rect2(5, card_h - bh - 2, 193, bh), func(): buy_requested.emit(i))
		buy.disabled = state.coins < card.cost
	var reroll := button_at(dock, L.t("SHOP_REROLL"), "RerollButton", Rect2(1073, LINE, 143, card_h), func(): reroll_requested.emit())
	reroll.disabled = state.coins < 1
	label_at(self, L.t("SHOP_HINT_COUNT") % state.deck_size if notice.is_empty() else L.render(notice), Vector2(26, 691), Vector2(1228, 22), GOLD, 12)
	# Fokus keyboard: tombol mati tidak boleh dilewati Tab, dan toko butuh satu
	# titik masuk yang jelas (MULAI MISI, atau tombol aktif pertama).
	var first_enabled: Button = null
	for node in find_children("*", "Button", true, false):
		var b := node as Button
		b.focus_mode = Control.FOCUS_NONE if b.disabled else Control.FOCUS_ALL
		if b.focus_mode == Control.FOCUS_ALL and first_enabled == null:
			first_enabled = b
	var entry := find_child("StartMission", true, false) as Button
	if entry == null or entry.disabled:
		entry = first_enabled
	if entry != null:
		call_deferred("_focus_entry", entry)

func _notification(what: int) -> void:
	# main.gd menambahkan tombol bahasa ke layar ini setelah configure() selesai,
	# dan layar toko bisa dibangun di luar SceneTree (tes headless). Karena itu
	# aturan tombol tambahan dipasang lewat notifikasi urutan anak, bukan _ready.
	if what == NOTIFICATION_CHILD_ORDER_CHANGED:
		for child in get_children():
			if child is Button and String(child.name) == "ShopLanguageButton":
				_style_extra_button(child as Button)

func _style_extra_button(b: Button) -> void:
	# Tombol dari main.gd ikut aturan toko: target klik MIN_BUTTON_HEIGHT, font
	# MIN_TEXT, gaya fokus emas, dan hover terang dengan teks INK.
	b.add_theme_font_size_override("font_size", Tokens.MIN_TEXT)
	b.position = Vector2(1104, 52)
	b.size = Vector2(150, Tokens.MIN_BUTTON_HEIGHT)
	b.add_theme_stylebox_override("normal", style(Color("2c3a6b")))
	b.add_theme_stylebox_override("hover", style(TEAL, HOVER_BG))
	b.add_theme_stylebox_override("pressed", style(TEAL, PRESS_BG))
	b.add_theme_stylebox_override("focus", style(GOLD, Color("24305a"), 2))
	b.add_theme_color_override("font_color", INK)
	b.add_theme_color_override("font_hover_color", INK)
	b.add_theme_color_override("font_pressed_color", INK)
	b.add_theme_color_override("font_focus_color", INK)
	b.add_theme_color_override("font_disabled_color", DIM)

func find_item(uid: String) -> Dictionary:
	for item in state.collection:
		if item.uid == uid:
			return item
	return {}

func unit_content(parent: Control, item: Dictionary, extent: Vector2, with_stats: bool) -> void:
	var sm: int = Tokens.MIN_TEXT
	var card: Dictionary = CardData.get_card(item.card_id)
	label_at(parent, L.t("SHOP_UNIT_TITLE") % [card.name, "★".repeat(int(item.get("stars", 11)))], Vector2(10, 0), Vector2(extent.x - 44, LINE), GOLD if item.uid == selected else INK, 15)
	label_at(parent, L.t("SHOP_UNIT_META") % [str(card.type).to_upper(), item.level], Vector2(10, LINE), Vector2(extent.x - 20, LINE), TEAL, sm)
	portrait(parent, card, Vector2(45, 46), Vector2(104, 48), item.level)
	if with_stats:
		var entry: Dictionary = item.duplicate(true)
		entry.card = card
		entry.bonus = bonus
		var stats: Dictionary = Rules.unit_state(entry, {})
		label_at(parent, L.t("SHOP_STATS") % [stats.max_hp, stats.atk, stats.init], Vector2(10, 97), Vector2(extent.x - 20, LINE), INK, sm)
		# Nama skill dulu font 9. Dinaikkan ke MIN_TEXT dan tetap muat di slot
		# 194x146 karena baris stat bergeser ke y=97.
		label_at(parent, str(card.skill).to_upper(), Vector2(10, 120), Vector2(extent.x - 20, LINE), GOLD, sm)

func portrait(parent: Control, card: Dictionary, pos: Vector2, extent: Vector2, level: int) -> void:
	var art := Art.new()
	art.name = "HeroArt"
	art.custom_minimum_size = extent
	art.position = pos
	art.size = extent
	art.configure(card, level, "player")
	host_of(parent).add_child(art)

func style(border: Color, bg: Color = Color("1b2547"), border_px: int = 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_px)
	s.set_corner_radius_all(5)
	return s

func panel(parent: Control, id: String, rect: Rect2) -> PanelContainer:
	var p := PanelContainer.new()
	p.name = id
	p.position = rect.position
	p.size = rect.size
	p.add_theme_stylebox_override("panel", style(Color("2c3a6b")))
	# Absolute children keep the compact card geometry independent of containers.
	var host := Control.new()
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(host)
	host_of(parent).add_child(p)
	return p

func host_of(parent: Control) -> Control:
	# PanelContainer owns child layout; all absolute deck geometry goes into the
	# panel's single inner Control so positions are not overridden by the container.
	if parent is PanelContainer and parent.get_child_count() > 0:
		return parent.get_child(0)
	return parent


func label_at(parent: Control, text: String, pos: Vector2, extent: Vector2, color: Color, font_size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# clip_text: lepas clamp lebar minimum Label (yang dihitung dari font tema
	# 16 px), jadi kotak teks bisa persis selebar kartu tanpa menggelembung.
	l.clip_text = true
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_size_override("font_size", font_size)
	l.position = pos
	l.size = extent
	host_of(parent).add_child(l)
	return l


func _focus_entry(button: Button) -> void:
	# grab_focus() melempar error bila node belum masuk pohon (headless/tes).
	if button != null and button.is_inside_tree() and not button.disabled:
		button.grab_focus()


func button_at(parent: Control, text: String, id: String, rect: Rect2, action: Callable) -> Button:
	var b := Button.new()
	b.name = id
	b.text = text
	# Ukuran minimum Button ikut font tema, jadi override dipasang sebelum size.
	b.add_theme_font_size_override("font_size", Tokens.MIN_TEXT)
	# Normal: bg putih, border a8d5f2, teks INK 13,81:1.
	b.add_theme_stylebox_override("normal", style(Color("2c3a6b")))
	# Hover: bg d7ecf9, border teal, teks INK 11,35:1 (hover lama: teks TEAL di
	# atas bg TEAL = 1,00:1).
	b.add_theme_stylebox_override("hover", style(TEAL, HOVER_BG))
	# Pressed: bg c3ddf1, teks INK 9,82:1.
	b.add_theme_stylebox_override("pressed", style(TEAL, PRESS_BG))
	# Fokus keyboard: garis emas 94420a 2 px di atas putih, teks INK 13,81:1.
	b.add_theme_stylebox_override("focus", style(GOLD, Color("24305a"), 2))
	# Tanpa style "disabled" eksplisit, tombol nonaktif jatuh ke style bawaan
	# Godot (abu gelap 1a1a1a). Kombinasi ini: teks DIM 6,14:1 di bg e6eef4.
	b.add_theme_stylebox_override("disabled", style(DISABLED_BORDER, DISABLED_BG))
	b.add_theme_color_override("font_color", INK)
	b.add_theme_color_override("font_hover_color", INK)
	b.add_theme_color_override("font_pressed_color", INK)
	b.add_theme_color_override("font_focus_color", INK)
	b.add_theme_color_override("font_disabled_color", DIM)
	b.position = rect.position
	b.size = rect.size
	b.pressed.connect(action)
	host_of(parent).add_child(b)
	return b

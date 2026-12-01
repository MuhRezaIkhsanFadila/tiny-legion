class_name TeamBattleView
extends Control

const L = preload("res://scripts/locale.gd")
const A = preload("res://scripts/audio.gd")
const Tokens = preload("res://scripts/ui_tokens.gd")

# Replay 5v5 untuk Tiny Legion. View murni: membaca event yang sudah dihitung
# engine dan memutarnya satu per satu. Tidak memanggil engine, tidak menulis
# save, dan tidak pernah menampilkan pemenang sebelum event terakhir.

signal replay_finished

const Backdrop = preload("res://scripts/command_backdrop.gd")
const HeroArt = preload("res://scripts/hero_art.gd")
const Hero3DPortrait = preload("res://scripts/hero3d_portrait.gd")
const SkillCutIn = preload("res://scripts/skill_cutin.gd")
const SkillProjectiles = preload("res://scripts/skill_projectiles.gd")
const ArenaCampuses = preload("res://scripts/arena_campuses.gd")
const ElementFx = preload("res://scripts/element_fx.gd")

const LEVEL := [1.0, 1.25, 1.5]
const STARS := [1.0, 1.4, 1.8]

# Tema Arena Neon: navy gelap, tim kamu cyan, lawan pink, sorotan kuning.
# Teks terang di atas panel gelap; efek skill dan proyektil paling menyala.
const COLORS := {
	"void": Color("0e1630"), "panel": Color("1b2547"), "panel_hi": Color("24305a"),
	"line": Color("2c3a6b"), "line_hot": Color("2ee6ff"),
	"ink": Color("f4f7ff"), "muted": Color("b4c0e0"), "dim": Color("8a9ac6"),
	"teal": Color("2ee6ff"), "gold": Color("ffd23f"), "coral": Color("ff3d8b"),
	"blue": Color("6c8cff"), "green": Color("3ee58f"),
}
## Badan kartu unit dan lantai arena (dipakai juga oleh tes kontras).
const CARD_BG := Color("141d3a")
const FLOOR_BG := Color("101a38")
## Titik lantai paling terang (gradien + pendar tim): acuan kontras label lane.
const FLOOR_LIGHTEST := Color("1f3a66")

const TYPE_COLORS := {
	"power": Color("ff7a3d"), "speed": Color("2ee6ff"), "technique": Color("9b8cff"),
}

# Identitas warna per skill: dipakai banner, pulse, dan projectile.
const SKILL_COLORS := {
	"overclock": Color("ffe08a"), "bulwark": Color("8ec9ff"), "marksman": Color("b9ffcf"),
	"cleave": Color("ff9a7d"), "fortress": Color("7fb8ff"), "barrage": Color("ffc46b"),
	"unbreakable": Color("d8a7ff"), "demolition": Color("ff7a5c"),
}

const SKILL_LABELS := {
	"overclock": "OVERCLOCK", "bulwark": "BULWARK", "marksman": "MARKSMAN",
	"cleave": "CLEAVE", "fortress": "FORTRESS", "barrage": "BARRAGE",
	"unbreakable": "UNBREAKABLE", "demolition": "DEMOLITION",
}

# Skill -> SFX id dari manifest audio. Determinan, tanpa state.
const SKILL_SFX := {
	"overclock": "attack_ranged", "bulwark": "ability_taunt", "marksman": "attack_ranged",
	"cleave": "attack_melee", "fortress": "ability_taunt", "barrage": "ability_splash",
	"unbreakable": "ability_freeze", "demolition": "ability_poison",
}

const HEADER_H := 50.0
const ROSTER_W := 176.0
const GAP := 10.0
# Footer dinaikkan dari 128 ke 140 px supaya dua baris tombol 44 px plus hint
# 12 px muat tanpa menabrak tepi panel (PRD 4.5: target klik 44 px). Di layar
# pendek (< 620 px) hint disembunyikan dan footer menyusut ke 116 px; tombol
# tetap 44 px karena tinggi minimum berasal dari token ui_tokens.
const FOOTER_H := 140.0
const FOOTER_COMPACT := 116.0
const TRANSPORT_W := 320.0
const ARENA_MIN_H := 300.0
const UNIT_SIZE := Vector2(112, 104)
## Area potret hero 3D: lebih tinggi dari kartu 2D dan naik 14 px di atas kartu.
const ART_3D_POS := Vector2(2, -14)
const ART_3D_SIZE := Vector2(108, 66)
const STEP_INTERVAL := 0.70
const LOG_LINES := 5
const MAX_SPEED := 8.0
const MIN_SPEED := 0.25

# Ukuran teks. PRD 4.5 minta teks penting >= 12 px; label yang ruangnya tidak
# cukup (kartu unit 104 px, kolom roster 156 px) memakai 10 px dengan alasan
# tertulis di call site. Angka 12 px dibaca dari token resmi, bukan angka lepas.
const TEXT_SMALL := 10
## Hitung mundur sebelum replay bergerak (PRD 4.2C). Nol saat headless.
const COUNTDOWN_SECONDS := 3.0

# State publik untuk parent dan test.
## Hero 3D animasi (PRD 4.7) di layar sungguhan; headless tetap HeroArt 2D
## supaya tes deterministik. Tes jalur 3D menyetel force_3d sebelum configure().
var force_3d := false
var reduced_motion := false
## Cut-in skill aktif (satu sekaligus). Dilewati pada kecepatan >= CUTIN_MAX_SPEED.
var _cutin: Control
const CUTIN_MAX_SPEED := 3.0
## Proyektil elemen 3D (bola api, serpihan es, petir...) antar slot.
var _projectiles: Control
var _projectile_strike := false
## Skill yang menembak proyektil; serangan biasa senjata tembak juga menembak.
const PROJECTILE_SKILLS := {
	"marksman": {"power": 1.25},
	"barrage": {"power": 0.7, "count": 3},
	"demolition": {"power": 1.6, "arc": 1.1},
}
const RANGED_SHOT := {"power": 1.0}
var states: Dictionary = {}
var event_index: int = 0
var finished: bool = false
var speed: float = 1.0
var paused: bool = false
var autoplay: bool = true
var countdown: float = 0.0

var _replay: Dictionary = {}
var _events: Array = []
var _order: Array = []
var _ui: Dictionary = {}
var _roster: Dictionary = {}
var _log_lines: Array = []
var _elapsed: float = 0.0
var _last_actor: String = ""
var _countdown_label: Label = null
var _last_target: String = ""
var _last_banner: String = ""

var _header: Control
var _title: Label
var _eyebrow: Label
var _counter: Label
var _verdict: Label
var _arena: Control
var _arena_floor: Control
var _lane_player: Label
var _lane_enemy: Label
var _log_panel: Control
var _log_head: Label
var _log_label: Label
var _transport: Control
var _play_button: Button
var _skip_button: Button
var _speed_caption: Label
var _speed_buttons: Dictionary = {}
var _hint: Label
var _fx: Control
var _element_fx: Control
var _campuses: Control
var _shadows: Control


# ------------------------------------------------------------------ lifecycle

func _ready() -> void:
	if not resized.is_connected(_on_resized):
		resized.connect(_on_resized)
	if _ui.is_empty():
		configure([], [], {})
	_layout()


func _process(delta: float) -> void:
	# Hitung mundur 3-2-1 sebelum replay bergerak. Nol di headless supaya tes
	# deterministik, dan tombol LEWATI tetap memotong hitung mundur.
	if countdown > 0.0:
		countdown = maxf(0.0, countdown - delta)
		_update_countdown()
		return
	# Aman di luar tree: semua guard lewat data, bukan is_inside_tree().
	if not autoplay or paused or finished:
		return
	if _events.is_empty():
		_finish()
		return
	_elapsed += delta * speed
	if _elapsed >= STEP_INTERVAL:
		# One visible event per frame, even after a suspended/slow window.
		_elapsed = 0.0
		advance_one()


func _update_countdown() -> void:
	if _countdown_label == null:
		return
	if countdown <= 0.0:
		_countdown_label.visible = false
		return
	_countdown_label.visible = true
	_countdown_label.text = str(int(ceil(countdown)))


func _start_countdown() -> void:
	# Hanya di layar sungguhan: tes menjalankan replay tanpa menunggu.
	if DisplayServer.get_name() == "headless":
		countdown = 0.0
		return
	countdown = COUNTDOWN_SECONDS
	if _countdown_label != null:
		_countdown_label.visible = true
		_update_countdown()


func _on_resized() -> void:
	_layout()


# ------------------------------------------------------------------- configure

func configure(player_entries: Array, enemy_entries: Array, replay: Dictionary) -> void:
	clear()
	_replay = replay if replay is Dictionary else {}
	_events = _replay.get("events", []) if _replay.get("events", []) is Array else []
	states.clear()
	_order.clear()
	event_index = 0
	finished = false
	paused = false
	_log_lines.clear()
	_last_actor = ""
	_last_target = ""
	_last_banner = ""
	_elapsed = 0.0

	_build_states(player_entries, "player")
	_build_states(enemy_entries, "enemy")
	_build_shell()
	_build_units()
	_apply_time_scale()
	_refresh_all()
	_layout()
	_set_verdict_locked()
	_refresh_log()
	_refresh_transport()
	_assign_owner(self)
	_start_countdown()


func _assign_owner(node: Node) -> void:
	# Node dibuat dari kode, jadi owner default null. Set owner ke view supaya
	# find_child()/scene inspection parent menemukan TeamUnit<uid> tanpa flag.
	for child in node.get_children():
		if child.owner == null:
			child.owner = self
		_assign_owner(child)


func clear() -> void:
	for child in get_children():
		remove_child(child)
		child.free()
	_ui.clear()
	_cutin = null
	_projectiles = null
	_roster.clear()
	_speed_buttons.clear()
	_log_lines.clear()
	# Referensi ke node yang sudah di-free harus dikosongkan supaya _layout()
	# tidak menyentuh objek mati sebelum configure() membangun ulang footer.
	_log_head = null
	_speed_caption = null
	_hint = null


func _build_states(entries: Array, team: String) -> void:
	var snapshot_list: Array = _replay.get(team, []) if _replay.get(team, []) is Array else []
	var front_seen := 0
	var back_seen := 0
	for entry in entries:
		if not (entry is Dictionary):
			continue
		var e: Dictionary = entry
		var uid := str(e.get("uid", ""))
		if uid.is_empty() or states.has(uid):
			continue
		var state := _initial_state(e, team, _snapshot_for(snapshot_list, uid))
		if str(state.row) == "back":
			state.slot = back_seen
			back_seen += 1
		else:
			state.slot = front_seen
			front_seen += 1
		states[uid] = state
		_order.append(uid)


func _snapshot_for(snapshot_list: Array, uid: String) -> Dictionary:
	for snap in snapshot_list:
		if snap is Dictionary and str(snap.get("uid", "")) == uid:
			return snap
	return {}


func _initial_state(entry: Dictionary, team: String, snapshot: Dictionary) -> Dictionary:
	var card: Dictionary = entry.get("card", {}) if entry.get("card", {}) is Dictionary else {}
	if card.is_empty():
		card = {
			"id": str(entry.get("card_id", entry.get("id", ""))),
			"name": str(entry.get("name", entry.get("card_id", entry.get("id", "UNIT")))),
			"hp": int(entry.get("hp", 0)), "type": str(entry.get("type", "power")),
			"skill": str(entry.get("skill", "")),
		}
	var level: int = clampi(int(entry.get("level", 1)), 1, 3)
	var stars: int = clampi(int(entry.get("stars", 1)), 1, 3)
	var bonus: Dictionary = entry.get("bonus", {}) if entry.get("bonus", {}) is Dictionary else {}
	var hp_bonus: float = float(entry.get("hp_bonus", bonus.get("hp_bonus", 0.0)))
	var max_hp: int = maxi(1, roundi((30.0 + float(card.get("hp", 0)) * 6.0) * float(LEVEL[level - 1]) * float(STARS[stars - 1]) * (1.0 + hp_bonus)))
	var snap_max: int = int(snapshot.get("max_hp", snapshot.get("hp", 0)))
	if snap_max > 0:
		max_hp = snap_max
	return {
		"uid": str(entry.get("uid", "")), "name": str(card.get("name", card.get("id", "UNIT"))),
		"card": card, "type": str(card.get("type", "power")).to_lower(),
		"skill": str(card.get("skill", "")), "team": team,
		"element": str(card.get("element", ElementFx.HERO_ELEMENTS.get(str(card.get("id", "")), ""))).to_lower(),
		"row": str(entry.get("row", "front")), "level": level, "stars": stars,
		"max_hp": max_hp, "hp": max_hp, "energy": 0, "shield": 0,
		"alive": true, "statuses": [],
	}


# ----------------------------------------------------------------------- build

func _build_shell() -> void:
	var backdrop: Control = Backdrop.new()
	backdrop.name = "Backdrop"
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_header = Control.new()
	_header.name = "Header"
	_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_header)

	# Kontras teal #00625e di atas backdrop terang #bfe7ff = 5,53:1 (>= 4,5:1).
	_eyebrow = _label(L.t("TEAM_BATTLE_EYEBROW"), Color(COLORS.teal), Tokens.MIN_TEXT)
	_eyebrow.name = "BattleEyebrow"
	add_child(_eyebrow)

	_title = _label(L.t("TEAM_BATTLE_HEADLINE"), COLORS.ink, 20)
	_title.name = "BattleTitle"
	add_child(_title)

	# muted #3d5b6d di atas #bfe7ff = 5,52:1; ink #12303f = 10,58:1.
	_counter = _label(L.t("TEAM_BATTLE_ACTIONS") % [0, 0], COLORS.muted, Tokens.MIN_TEXT)
	_counter.name = "BattleCounter"
	_counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_counter)

	# gold #94420a di atas #bfe7ff = 5,29:1 (>= 4,5:1).
	_verdict = _label(L.t("TEAM_BATTLE_LOCKED"), COLORS.gold, 13)
	_verdict.name = "BattleVerdict"
	_verdict.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_verdict)

	_build_roster("player", L.t("TEAM_BATTLE_ROSTER_PLAYER"))
	_build_roster("enemy", L.t("TEAM_BATTLE_ROSTER_ENEMY"))

	_arena = Control.new()
	_arena.name = "Arena"
	_arena.clip_contents = true
	_arena.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arena.custom_minimum_size = Vector2(0, ARENA_MIN_H)
	add_child(_arena)

	# Latar kampus selalu di bawah lantai, bayangan, unit, dan efek.
	_campuses = ArenaCampuses.new()
	_campuses.name = "ArenaCampuses"
	_campuses.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_arena.add_child(_campuses)

	_arena_floor = ArenaFloor.new()
	_arena_floor.name = "ArenaFloor"
	_arena_floor.z_index = 0
	_arena.add_child(_arena_floor)
	_arena_floor.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_shadows = DepthShadows.new()
	_shadows.name = "DepthShadows"
	_arena.add_child(_shadows)
	_shadows.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Label lane dulu alpha 0,55: teal 0,55 di atas lantai #eff9ff hanya 2,57:1.
	# Sekarang alpha penuh: teal #00625e = 6,76:1, coral #a8380a = 6,08:1.
	_lane_player = _label(L.t("TEAM_BATTLE_FRONT"), Color(COLORS.teal), Tokens.MIN_TEXT)
	_lane_player.name = "LanePlayer"
	_arena.add_child(_lane_player)
	_lane_enemy = _label(L.t("TEAM_BATTLE_FRONT_INBOUND"), Color(COLORS.coral).lightened(0.35), Tokens.MIN_TEXT)
	_lane_enemy.name = "LaneEnemy"
	_lane_enemy.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_arena.add_child(_lane_enemy)

	_build_footer()

	_fx = FxLayer.new()
	_fx.name = "FxLayer"
	_fx.host = self
	add_child(_fx)
	_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_element_fx = ElementFx.new()
	_element_fx.name = "ElementFx"
	_element_fx.host = self
	add_child(_element_fx)

	if use_3d():
		_projectiles = SkillProjectiles.new()
		_projectiles.reduced_motion = reduced_motion
		add_child(_projectiles)
		_projectiles.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _build_roster(team: String, caption: String) -> void:
	var panel := PanelContainer.new()
	panel.name = "Roster" + team.capitalize()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _panel_style(COLORS.line, 0.94))
	add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	panel.add_child(column)

	var accent: Color = COLORS.teal if team == "player" else COLORS.coral
	# teal #00625e di atas panel putih = 7,22:1; coral #a8380a = 6,49:1.
	var name_label := _label(caption, accent, Tokens.MIN_TEXT)
	name_label.name = "RosterName"
	column.add_child(name_label)

	var total := _label("0 / 0", COLORS.ink, 18)
	total.name = "TotalHP" + team.capitalize()
	total.clip_text = true
	column.add_child(total)

	var bar := _bar(accent, 5)
	bar.name = "Aggregate" + team.capitalize()
	bar.max_value = 100.0
	bar.value = 100.0
	column.add_child(bar)

	# muted #3d5b6d di atas putih = 7,20:1.
	var alive := _label(L.t("TEAM_BATTLE_ALIVE"), COLORS.muted, Tokens.MIN_TEXT)
	alive.name = "Alive" + team.capitalize()
	column.add_child(alive)

	# dim #476775 di atas putih = 6,06:1.
	var formation := _label(L.t("TEAM_BATTLE_FORMATION"), COLORS.dim, Tokens.MIN_TEXT)
	formation.name = "Formation" + team.capitalize()
	column.add_child(formation)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(spacer)

	# 10 px, bukan 12 px: "HP dihitung dari formula unit" butuh 170 px pada 12 px
	# sedangkan kolom roster hanya 156 px (176 - margin 2x10). 12 px akan
	# memotong teks, dan PRD 4.5 melarang teks terpotong.
	var hint := _label(L.t("TEAM_BATTLE_HP_NOTE"), Color(COLORS.muted, 1.0), TEXT_SMALL)
	hint.name = "RosterHint"
	column.add_child(hint)

	_roster[team] = {"panel": panel, "total": total, "bar": bar, "alive": alive}


func _build_footer() -> void:
	# Panel biasa + posisi absolut, bukan VBox/HBox: geometri footer jadi
	# deterministik di 720p maupun 1080p (dan bisa diuji tanpa menjalankan
	# frame), sehingga tombol 44 px tidak pernah bergeser menabrak tepi panel.
	_log_panel = Panel.new()
	_log_panel.name = "LogPanel"
	_log_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_log_panel.add_theme_stylebox_override("panel", _panel_style(COLORS.line, 0.94))
	add_child(_log_panel)
	var log_head := _label(L.t("TEAM_BATTLE_LOG"), COLORS.gold, Tokens.MIN_TEXT)
	log_head.name = "LogHead"
	_log_head = log_head
	_log_panel.add_child(log_head)
	_log_label = _label(L.t("TEAM_BATTLE_WAITING"), COLORS.muted, Tokens.MIN_TEXT)
	_log_label.name = "BattleLog"
	_log_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_log_label.clip_text = true
	_log_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_log_panel.add_child(_log_label)

	_transport = Panel.new()
	_transport.name = "Transport"
	_transport.add_theme_stylebox_override("panel", _panel_style(COLORS.line_hot, 0.96))
	add_child(_transport)

	_play_button = _button(L.t("TEAM_BATTLE_PAUSE"), "PlayButton")
	_play_button.pressed.connect(_on_play_pressed)
	_transport.add_child(_play_button)
	_skip_button = _button(L.t("COMMON_SKIP"), "SkipButton")
	_skip_button.pressed.connect(_on_skip_pressed)
	_transport.add_child(_skip_button)

	# dim #476775 di atas panel #f2f9ff = 5,71:1.
	_speed_caption = _label(L.t("TEAM_BATTLE_SPEED"), COLORS.dim, Tokens.MIN_TEXT)
	_speed_caption.name = "SpeedCaption"
	_transport.add_child(_speed_caption)
	for multiplier in [1.0, 2.0, 4.0]:
		var text := "%d×" % int(multiplier)
		var button := _button(text, "Speed%dX" % int(multiplier))
		button.pressed.connect(func() -> void: set_speed(multiplier))
		_transport.add_child(button)
		_speed_buttons[multiplier] = button

	# dim #476775 di atas panel #f2f9ff = 5,71:1 (alpha penuh; sebelumnya 0,95).
	_hint = _label(L.t("TEAM_BATTLE_REVEAL_HINT"), Color(COLORS.dim), Tokens.MIN_TEXT)
	_hint.name = "TransportHint"
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_transport.add_child(_hint)


func _build_units() -> void:
	for uid in _order:
		var state: Dictionary = states[uid]
		var unit := Control.new()
		unit.name = "TeamUnit" + uid
		unit.mouse_filter = Control.MOUSE_FILTER_IGNORE
		unit.size = UNIT_SIZE
		_arena.add_child(unit)

		var frame := Panel.new()
		frame.name = "Frame"
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_theme_stylebox_override("panel", _unit_style(state, false, false))
		unit.add_child(frame)
		frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

		var type_color: Color = TYPE_COLORS.get(str(state.type), COLORS.blue)
		var accent := ColorRect.new()
		accent.name = "Accent"
		accent.color = type_color
		accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
		accent.position = Vector2(1, 1)
		accent.size = Vector2(UNIT_SIZE.x - 2, 2)
		unit.add_child(accent)

		var art: Control
		if use_3d():
			art = Hero3DPortrait.new()
			art.name = "Art"
			art.configure(state.card, str(state.team), reduced_motion)
		else:
			art = HeroArt.new()
			art.name = "Art"
			art.configure(state.card, int(state.level), str(state.team))
			art.show_backdrop = false
		if art.has_method("play_state"):
			# Hero 3D lebih besar: area gambar lebih tinggi dan menyembul
			# di atas kartu (gaya kartu gacha). Kaki tetap tertutup footer.
			art.position = ART_3D_POS
			art.custom_minimum_size = Vector2(1, 1)
			art.size = ART_3D_SIZE
		else:
			art.position = Vector2(6, 3)
			art.custom_minimum_size = Vector2(1, 1)
			art.size = Vector2(UNIT_SIZE.x - 12, 50)
		unit.add_child(art)

		# Footer gelap memisahkan nama/stat dari ilustrasi sehingga terbaca di 720p.
		var footer := ColorRect.new()
		footer.name = "UnitFooter" + uid
		footer.color = CARD_BG
		footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		footer.position = Vector2(3, 51)
		footer.size = Vector2(UNIT_SIZE.x - 6, 51)
		unit.add_child(footer)

		# 12 px muat: nama terpanjang "ARTILLERY" hanya 61 px pada 12 px,
		# sedangkan kotak nama 82 px. ink #12303f di atas footer putih = 13,81:1.
		var name_label := _label(str(state.name).to_upper(), COLORS.ink, Tokens.MIN_TEXT)
		name_label.name = "UnitName" + uid
		name_label.position = Vector2(6, 51)
		name_label.size = Vector2(UNIT_SIZE.x - 30, 17)
		name_label.clip_text = true
		name_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
		name_label.add_theme_constant_override("outline_size", 3)
		unit.add_child(name_label)

		var stars := _label("★".repeat(int(state.stars)), COLORS.gold, TEXT_SMALL)
		stars.name = "Stars" + uid
		stars.position = Vector2(UNIT_SIZE.x - 26, 51)
		stars.size = Vector2(20, 16)
		stars.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		stars.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
		stars.add_theme_constant_override("outline_size", 3)
		unit.add_child(stars)

		var element_tag := ElementTag.new()
		element_tag.name = "ElementTag" + uid
		element_tag.configure(str(state.element), ElementFx.PALETTE.get(str(state.element), COLORS.teal))
		element_tag.position = Vector2(6, 68)
		element_tag.size = Vector2(UNIT_SIZE.x - 12, 12)
		unit.add_child(element_tag)

		var hp_bar := _bar(TYPE_COLORS.get(str(state.type), COLORS.teal), 5)
		hp_bar.name = "HP" + uid
		hp_bar.position = Vector2(6, 80)
		hp_bar.size = Vector2(UNIT_SIZE.x - 12, 5)
		hp_bar.max_value = float(state.max_hp)
		hp_bar.value = float(state.hp)
		unit.add_child(hp_bar)

		var energy_bar := _bar(COLORS.gold, 4)
		energy_bar.name = "Energy" + uid
		energy_bar.position = Vector2(6, 85)
		energy_bar.size = Vector2(UNIT_SIZE.x - 12, 3)
		energy_bar.max_value = 100.0
		energy_bar.value = 0.0
		unit.add_child(energy_bar)

		# 10 px, bukan 12 px: "198/198 · EN100" butuh 93 px pada 12 px dan kotak
		# meta 100 px, tetapi tinggi 17 px tidak muat di sisa kartu 104 px
		# (y=89 + 17 > 104). muted #3d5b6d di atas putih = 7,20:1.
		var hp_text := _label("", COLORS.muted, TEXT_SMALL)
		hp_text.name = "UnitMeta" + uid
		hp_text.position = Vector2(6, 89)
		hp_text.size = Vector2(UNIT_SIZE.x - 12, 14)
		hp_text.clip_text = true
		unit.add_child(hp_text)

		# Badge status 10 px: "PRS 8 BLEED" 60 px (12 px = 72 px > kotak 70 px),
		# jadi 12 px akan terpotong. coral #a8380a di atas putih = 6,49:1.
		var status := _label("", COLORS.coral, TEXT_SMALL)
		status.name = "Status" + uid
		status.position = Vector2(UNIT_SIZE.x - 74, 5)
		status.size = Vector2(70, 16)
		status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		status.clip_text = false
		status.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
		status.add_theme_constant_override("outline_size", 3)
		unit.add_child(status)

		var ko_bg := ColorRect.new()
		ko_bg.name = "KOBg" + uid
		ko_bg.color = Color("5d211b")
		ko_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ko_bg.position = Vector2(UNIT_SIZE.x * 0.5 - 24, 26)
		ko_bg.size = Vector2(48, 18)
		ko_bg.visible = false
		unit.add_child(ko_bg)

		# #ffd9d1 di atas #5d211b = 9,48:1. "KO" tetap dipakai di kedua bahasa
		# karena sudah lazim di Indonesia; tidak ada key Locale untuk badge ini.
		var ko := _label("KO", Color("ffd9d1"), Tokens.MIN_TEXT)
		ko.name = "KO" + uid
		ko.position = Vector2(UNIT_SIZE.x * 0.5 - 24, 26)
		ko.size = Vector2(48, 18)
		ko.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ko.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		ko.visible = false
		unit.add_child(ko)

		_ui[uid] = {
			"unit": unit, "frame": frame, "art": art, "name": name_label, "stars": stars,
			"hp": hp_bar, "energy": energy_bar, "meta": hp_text, "status": status,
			"ko": ko, "ko_bg": ko_bg, "accent": accent, "element_tag": element_tag,
		}


# ---------------------------------------------------------------------- layout

func _ensure_countdown_label() -> void:
	if _countdown_label != null:
		return
	_countdown_label = Label.new()
	_countdown_label.name = "BattleCountdown"
	_countdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_countdown_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_countdown_label.add_theme_font_size_override("font_size", 96)
	_countdown_label.add_theme_color_override("font_color", COLORS.gold)
	_countdown_label.modulate = Color(1, 1, 1, 0.92)
	_countdown_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_countdown_label.visible = false
	add_child(_countdown_label)


func _layout() -> void:
	if _arena == null:
		return
	var w: float = size.x
	var h: float = size.y
	if w < 2.0 or h < 2.0:
		return
	var compact := h < 620.0
	var foot_h: float = FOOTER_COMPACT if compact else FOOTER_H
	var body_y: float = HEADER_H
	var body_h: float = h - body_y - foot_h - GAP * 2.0
	if h >= 600.0:
		body_h = maxf(ARENA_MIN_H, body_h)
	else:
		body_h = maxf(140.0, body_h)

	_ensure_countdown_label()
	if _countdown_label != null:
		_countdown_label.position = Vector2(w * 0.5 - 120, h * 0.33)
		_countdown_label.size = Vector2(240, 120)

	# Header: eyebrow 12 px (17 px tinggi), judul 20 px (28 px), counter 12 px.
	_eyebrow.position = Vector2(44, 2)
	_eyebrow.size = Vector2(w * 0.55, 17)
	_title.position = Vector2(16, 20)
	_title.size = Vector2(w * 0.55, 28)
	_counter.position = Vector2(w - 356, 5)
	_counter.size = Vector2(340, 17)
	_verdict.position = Vector2(w - 356, 25)
	_verdict.size = Vector2(340, 20)

	var left: Rect2 = Rect2(12, body_y, ROSTER_W, body_h)
	var right: Rect2 = Rect2(w - ROSTER_W - 12, body_y, ROSTER_W, body_h)
	_roster["player"].panel.position = left.position
	_roster["player"].panel.size = left.size
	_roster["enemy"].panel.position = right.position
	_roster["enemy"].panel.size = right.size

	var arena_x: float = ROSTER_W + 18.0
	var arena_w: float = maxf(240.0, w - arena_x * 2.0)
	_arena.position = Vector2(arena_x, body_y)
	_arena.size = Vector2(arena_w, body_h)
	if _element_fx != null:
		_element_fx.position = _arena.position
		_element_fx.size = _arena.size

	_lane_player.position = Vector2(12, 6)
	_lane_player.size = Vector2(180, 17)
	_lane_enemy.position = Vector2(arena_w - 192, 6)
	_lane_enemy.size = Vector2(180, 17)

	_log_panel.position = Vector2(12, h - foot_h - GAP)
	_log_panel.size = Vector2(maxf(200.0, w - TRANSPORT_W - 48.0), foot_h)
	_transport.position = Vector2(w - TRANSPORT_W - 12.0, h - foot_h - GAP)
	_transport.size = Vector2(TRANSPORT_W, foot_h)
	_layout_footer(foot_h, compact)

	_layout_units()
	_layout_cutin()


func _layout_footer(foot_h: float, compact: bool) -> void:
	if _play_button == null or _log_label == null:
		return
	var pad_x := 10.0
	var pad_y := 8.0
	var gap := 6.0
	var btn_h: float = float(Tokens.MIN_BUTTON_HEIGHT)

	# Log: judul 12 px + lima baris. Saat compact font turun ke 11 px karena
	# 5 x 17 px + judul tidak muat di footer 116 px.
	if _log_head != null:
		_log_head.position = Vector2(pad_x, pad_y)
		_log_head.size = Vector2(maxf(80.0, _log_panel.size.x - pad_x * 2.0), 17)
	var log_size: int = Tokens.MIN_TEXT if not compact else 11
	_log_label.add_theme_font_size_override("font_size", log_size)
	_log_label.position = Vector2(pad_x, pad_y + 17.0 + 3.0)
	_log_label.size = Vector2(maxf(80.0, _log_panel.size.x - pad_x * 2.0), maxf(17.0, foot_h - 20.0 - pad_y * 2.0))

	var inner_w: float = maxf(120.0, _transport.size.x - pad_x * 2.0)
	var half_w: float = (inner_w - gap) * 0.5
	_play_button.position = Vector2(pad_x, pad_y)
	_play_button.size = Vector2(half_w, btn_h)
	_skip_button.position = Vector2(pad_x + half_w + gap, pad_y)
	_skip_button.size = Vector2(half_w, btn_h)

	var row_y: float = pad_y + btn_h + gap
	var caption_w := 72.0
	var speed_w: float = (inner_w - caption_w - gap * 3.0) / 3.0
	_speed_caption.position = Vector2(pad_x, row_y)
	_speed_caption.size = Vector2(caption_w, btn_h)
	var index := 0
	for multiplier in _speed_buttons.keys():
		var button: Button = _speed_buttons[multiplier]
		button.position = Vector2(pad_x + caption_w + gap + (speed_w + gap) * index, row_y)
		button.size = Vector2(speed_w, btn_h)
		index += 1

	# Di layar pendek hint disembunyikan supaya dua baris tombol 44 px tetap
	# muat di footer 116 px; mulai 620 px hint tampil penuh (12 px, 1 baris).
	_hint.visible = not compact
	# Hint menempel ke padding bawah panel supaya jarak atas/bawah seimbang.
	_hint.position = Vector2(pad_x, foot_h - pad_y - 17.0)
	_hint.size = Vector2(inner_w, 17)


func _layout_units() -> void:
	var aw: float = _arena.size.x
	var ah: float = _arena.size.y
	var scale_factor: float = clampf(minf(aw / 880.0, ah / 480.0), 0.72, 1.08)
	var unit_size: Vector2 = UNIT_SIZE * scale_factor
	var card_rects: Array = []
	for uid in _order:
		if not _ui.has(uid):
			continue
		var slot: Vector2 = _slot_point(states[uid], aw, ah, scale_factor)
		var unit: Control = _ui[uid].unit
		unit.size = UNIT_SIZE
		unit.scale = Vector2.ONE * scale_factor
		unit.position = slot - unit_size * 0.5
		# Posisi y menentukan kedalaman: unit depan menutup unit jauh.
		unit.z_index = 5 + roundi(slot.y)
		card_rects.append(Rect2(unit.position, unit_size))
	# Gedung kampus menjauh dari kartu hero supaya ada jarak yang rapi.
	if _campuses != null and _campuses.has_method("set_obstacles"):
		_campuses.set_obstacles(card_rects)
	if _shadows != null:
		_shadows.set_units(_order, states, self) 


func _slot_point(state: Dictionary, aw: float, ah: float, scale_factor: float) -> Vector2:
	var row_index: int = int(state.get("slot", 0))
	var coords: Array = _slot_coords(str(state.team), str(state.row), row_index, scale_factor)
	return Vector2(aw * float(coords[0]), ah * float(coords[1]))


func _slot_coords(team: String, row: String, index: int, _scale_factor: float) -> Array:
	var back_x: float = 0.20 if team == "player" else 0.80
	var front_x: float = 0.35 if team == "player" else 0.65
	var front_y: Array = [0.36, 0.70]
	var back_y: Array = [0.19, 0.50, 0.81]
	if row == "back":
		return [back_x, back_y[clampi(index, 0, 2)]]
	return [front_x, front_y[clampi(index, 0, 1)]]


# ----------------------------------------------------------------------- state

func apply_event(event: Dictionary) -> void:
	if event.is_empty():
		return
	var actor := str(event.get("actor", ""))
	var target := str(event.get("target", ""))
	var kind := str(event.get("kind", ""))
	var damage := int(event.get("damage", 0))

	# Energi aktor: hanya jika event membawa nilai aman.
	if states.has(actor):
		if event.has("energy"):
			states[actor].energy = clampi(int(event.get("energy", 0)), 0, 100)
	if states.has(target):
		if event.has("target_energy"):
			states[target].energy = clampi(int(event.get("target_energy", 0)), 0, 100)
		if event.has("max_hp") and int(event.get("max_hp", 0)) > 0:
			states[target].max_hp = int(event.get("max_hp", 0))
		if event.has("hp"):
			states[target].hp = clampi(int(event.get("hp", 0)), 0, int(states[target].max_hp))
		if event.has("shield"):
			states[target].shield = maxi(0, int(event.get("shield", 0)))
		if kind == "ko":
			states[target].hp = 0
		states[target].alive = int(states[target].hp) > 0

	_apply_statuses(event, kind)

	var skill := str(event.get("skill", ""))
	if skill.is_empty() and states.has(actor):
		skill = str(states[actor].skill)
	_last_actor = actor
	_last_target = target
	_animate_event(actor, target, kind, damage, skill)
	_refresh_unit(actor)
	_refresh_unit(target)
	_refresh_highlight()
	_refresh_rosters()
	_refresh_counter()

	var line := _log_line(event)
	_push_log(line)

	if damage > 0 and not actor.is_empty() and not target.is_empty() and _fx != null:
		var color: Color = SKILL_COLORS.get(skill, COLORS.coral) if kind == "skill" else Color(COLORS.gold, 1.0)
		_fx.add_strike(actor, target, color, damage, "number" if _projectile_strike else "hit")
	_projectile_strike = false
	_play_event_sfx(kind, skill, damage)
	if kind == "skill" or kind == "heal" or kind == "shield":
		if states.has(actor):
			if _fx != null:
				var element := str(states[actor].element)
				_fx.add_banner(_banner_text(states[actor], skill, kind), ElementFx.PALETTE.get(element, COLORS.teal), element)
			if kind == "skill" and _element_fx != null:
				_element_fx.add_cast(event, str(states[actor].element))
			if _campuses != null:
				if kind == "skill":
					_campuses.pulse_dolly()
			_last_banner = skill
	_refresh_transport()


func _show_cutin(actor: String, skill_name: String) -> void:
	if not use_3d() or reduced_motion or speed >= CUTIN_MAX_SPEED or not states.has(actor):
		return
	var chosen: String = skill_name if skill_name != "" else str(states[actor].skill)
	if not SkillCutIn.UnitScript.SKILL_TIMING.has(chosen):
		return
	if _cutin != null and is_instance_valid(_cutin):
		remove_child(_cutin)
		_cutin.free()
	_cutin = SkillCutIn.new()
	_cutin.configure(states[actor].card, str(states[actor].team), chosen, speed)
	add_child(_cutin)
	_layout_cutin()


func active_cutin() -> Control:
	return _cutin if _cutin != null and is_instance_valid(_cutin) else null


## Di atas arena, sisi tim caster, di bawah banner skill.
func _layout_cutin() -> void:
	if active_cutin() == null or _arena == null:
		return
	var origin := _arena.position
	var node: Node = _arena.get_parent()
	while node != null and node != self and node is Control:
		origin += (node as Control).position
		node = node.get_parent()
	var arena := Rect2(origin, _arena.size)
	var w := clampf(arena.size.x * 0.36, 280.0, 460.0)
	var h := w * 0.56
	var x := arena.position.x + 12.0 if str(_cutin.team) == "player" else arena.end.x - w - 12.0
	_cutin.position = Vector2(x, arena.position.y + arena.size.y * 0.5 - h * 0.5)
	_cutin.size = Vector2(w, h)


func _apply_time_scale() -> void:
	for uid in _ui:
		var art: Control = _ui[uid].art
		if art.has_method("set_time_scale"):
			art.set_time_scale(speed)
	if _projectiles != null:
		_projectiles.time_scale = speed


func projectile_for(kind: String, skill_name: String, unit: Node3D) -> Dictionary:
	if kind == "skill":
		return PROJECTILE_SKILLS.get(skill_name, {})
	if kind == "attack" and unit != null and unit.is_ranged():
		return RANGED_SHOT
	return {}


## Titik tembak/kena: bagian gambar robot di kartu (atas), bukan tengah kartu.
func _art_center(uid: String) -> Vector2:
	var center := unit_center(uid)
	if _ui.has(uid):
		center.y -= 18.0 * (_ui[uid].unit as Control).scale.y
	return center


func use_3d() -> bool:
	return force_3d or DisplayServer.get_name() != "headless"


## Animasi hero 3D per event: aktor menyerang, target terkena tepat pada
## hit_frame aktor (PRD 4.7-E). KO ditahan sampai pukulan mendarat.
func _animate_event(actor: String, target: String, kind: String, damage: int, skill_name := "") -> void:
	var actor_art: Control = _ui[actor].art if _ui.has(actor) else null
	var target_art: Control = _ui[target].art if _ui.has(target) else null
	if actor_art == null or not actor_art.has_method("play_state") or actor_art.unit == null:
		return
	var unit: Node3D = actor_art.unit
	var striking: bool = (kind == "attack" or kind == "skill") and damage > 0 and actor != target
	# Skill multi-target (cleave/barrage) memakai satu animasi cast: pukulan
	# berikutnya menumpang hit_frame yang sama, bukan memulai ulang skill.
	var reuse: bool = kind == "skill" and unit.state == "skill"
	if striking and target_art != null and target_art.has_method("expect_hit"):
		var lethal: bool = states.has(target) and not bool(states[target].alive)
		target_art.expect_hit(lethal, unit.glow_color())
		var shot := projectile_for(kind, skill_name, unit)
		if not shot.is_empty() and _projectiles != null:
			# Tembak saat hit_frame aktor; target terkena saat proyektil mendarat.
			_projectile_strike = true
			var from := _art_center(actor)
			var to := _art_center(target)
			var element := str(unit.element)
			var layer: Control = _projectiles
			var deliver := func() -> void:
				if is_instance_valid(layer) and is_instance_valid(target_art):
					layer.launch(from, to, element, shot, target_art.receive_hit)
			if reuse and unit.hit_already_emitted():
				deliver.call()
			else:
				unit.hit_frame.connect(deliver, CONNECT_ONE_SHOT)
		elif reuse and unit.hit_already_emitted():
			target_art.receive_hit()
		elif not unit.hit_frame.is_connected(target_art.receive_hit):
			unit.hit_frame.connect(target_art.receive_hit, CONNECT_ONE_SHOT)
	if reuse:
		return
	if kind == "skill":
		actor_art.play_skill(skill_name)
		_show_cutin(actor, skill_name)
	elif striking:
		actor_art.play_state("attack")


func _play_event_sfx(kind: String, skill: String, damage: int) -> void:
	if damage > 0:
		A.sfx("unit_hit")
	if kind == "ko":
		A.sfx("unit_death")
	elif kind == "skill":
		var id := _skill_sfx(skill)
		if not id.is_empty():
			A.sfx(id)


func _skill_sfx(skill: String) -> String:
	return str(SKILL_SFX.get(skill, ""))


func _apply_statuses(event: Dictionary, kind: String) -> void:
	var target := str(event.get("target", ""))
	if not states.has(target):
		return
	var statuses: Array = states[target].statuses
	# Snapshot statuses dari engine (list {kind, turns}) bersifat otoritatif,
	# termasuk list kosong yang berarti semua status sudah kedaluwarsa.
	if event.get("statuses", null) is Array:
		statuses.clear()
		for entry in event.get("statuses", []):
			if entry is Dictionary:
				var label := str(entry.get("kind", entry.get("label", ""))).to_upper()
				if not label.is_empty():
					statuses.append({"label": label, "turns": int(entry.get("turns", 1))})
		return
	match kind:
		"dot":
			var label := str(event.get("status", "dot")).to_upper()
			if label.is_empty():
				label = "DOT"
			_set_status(states[target], label, 3)
		"ko":
			statuses.clear()
		"shield":
			_set_status(states[target], "SHIELD", 3)
		"heal":
			statuses.clear()
		"skill":
			var skill := str(event.get("skill", states[target].skill))
			if skill == "fortress":
				_set_status(states[target], "GUARD", 3)
		"status":
			# Event elemental dari engine hanya menambah badge; tidak menyentuh efek.
			var label := str(event.get("applied", event.get("status", ""))).to_upper()
			if not label.is_empty():
				_set_status(states[target], label, int(event.get("turns", 2)))


func _set_status(state: Dictionary, label: String, turns: int) -> void:
	for entry in state.statuses:
		if str(entry.get("label", "")) == label:
			entry.turns = maxi(int(entry.get("turns", 0)), turns)
			return
	state.statuses.append({"label": label, "turns": turns})


func element_label(element: String) -> String:
	var key := "ELEMENT_" + element.to_upper()
	return L.t(key) if L.has_key(key) else element.to_upper()


func _banner_text(state: Dictionary, skill: String, kind: String) -> String:
	if kind == "heal":
		return L.t("TEAM_BATTLE_BANNER_HEAL") % str(state.name).to_upper()
	if kind == "shield":
		return L.t("TEAM_BATTLE_BANNER_SHIELD") % str(state.name).to_upper()
	var label: String = SKILL_LABELS.get(skill, skill.to_upper())
	var element: String = element_label(str(state.get("element", "")))
	return "%s · %s · %s" % [str(state.name).to_upper(), label, element]


func _log_line(event: Dictionary) -> String:
	# Baris disusun dari key aman engine; ev.text hanya dipakai untuk kind yang
	# tidak dikenal supaya log tidak pernah kosong.
	var kind := str(event.get("kind", ""))
	var actor := str(event.get("actor_name", _name_of(str(event.get("actor", "")))))
	var target := str(event.get("target_name", _name_of(str(event.get("target", "")))))
	var damage := int(event.get("hp_damage", event.get("damage", 0)))
	var amount := int(event.get("amount", 0))
	var skill := str(event.get("skill", ""))
	var element := ""
	var actor_uid := str(event.get("actor", ""))
	if states.has(actor_uid):
		element = element_label(str(states[actor_uid].element))
	var text := ""
	match kind:
		"attack":
			text = "%s → %s −%d" % [actor, target, damage]
		"skill":
			var label: String = SKILL_LABELS.get(skill, skill.to_upper())
			var badge: String = " [%s]" % element if not element.is_empty() else ""
			text = "%s · %s%s → %s −%d" % [actor, label, badge, target, damage] if damage > 0 else "%s · %s%s" % [actor, label, badge]
		"dot":
			text = "%s · %s −%d" % [target, str(event.get("status", "DOT")).to_upper(), damage]
		"ko":
			text = "%s KO" % target
		"status":
			# Event elemen dari engine membawa teks tampilan berbahasa Indonesia
			# yang di-hardcode; log dibangun ulang dari kunci locale, bukan ev.text.
			var applied := str(event.get("applied", event.get("status", ""))).to_upper()
			if applied.is_empty():
				text = L.t("TEAM_BATTLE_LOG_STATUS_END") % target
			else:
				text = L.t("TEAM_BATTLE_LOG_STATUS") % [target, applied]
		"heal":
			text = L.t("TEAM_BATTLE_LOG_HEAL") % [actor, amount]
		"shield":
			text = L.t("TEAM_BATTLE_LOG_SHIELD") % [actor, maxi(amount, int(event.get("shield", 0)))]
		"end":
			text = L.t("TEAM_BATTLE_LOG_END")
		_:
			text = str(event.get("text", ""))
			if text.is_empty():
				text = "%s → %s" % [actor, target]
	var stamp := int(event.get("t", 0))
	return "%02d  %s" % [stamp, text]


func _name_of(uid: String) -> String:
	if states.has(uid):
		return str(states[uid].name)
	return uid


func _push_log(line: String) -> void:
	_log_lines.append(line)
	while _log_lines.size() > LOG_LINES:
		_log_lines.pop_front()
	_refresh_log()


func _refresh_log() -> void:
	if _log_label == null:
		return
	if _log_lines.is_empty():
		_log_label.text = L.t("TEAM_BATTLE_WAITING")
	else:
		_log_label.text = "\n".join(_log_lines)


func _refresh_unit(uid: String) -> void:
	if uid.is_empty() or not _ui.has(uid) or not states.has(uid):
		return
	var state: Dictionary = states[uid]
	var ui: Dictionary = _ui[uid]
	var hp_bar: ProgressBar = ui.hp
	hp_bar.max_value = float(state.max_hp)
	hp_bar.value = float(state.hp)
	var energy_bar: ProgressBar = ui.energy
	energy_bar.value = float(state.energy)
	var alive: bool = bool(state.alive) and int(state.hp) > 0
	ui.hp.modulate = Color(1, 1, 1, 1.0 if alive else 0.45)
	ui.energy.modulate = Color(1, 1, 1, 1.0 if alive else 0.35)
	if ui.art.has_method("sync_alive"):
		# Potret 3D: robot rebah sendiri, jadi tanpa abu-abu tebal.
		ui.art.sync_alive(alive)
		ui.art.modulate = Color(1, 1, 1, 0.8) if not alive else Color(1, 1, 1, 1)
	else:
		ui.art.modulate = Color(0.62, 0.66, 0.66, 0.55) if not alive else Color(1, 1, 1, 1)
	ui.name.modulate = Color(1, 1, 1, 0.55) if not alive else Color(1, 1, 1, 1)
	ui.stars.modulate = Color(1, 1, 1, 0.4) if not alive else Color(1, 1, 1, 1)
	ui.ko.visible = not alive
	ui.ko_bg.visible = not alive
	ui.meta.text = "%d/%d · EN%d" % [int(state.hp), int(state.max_hp), int(state.energy)]
	ui.status.text = _status_text(state)
	ui.frame.add_theme_stylebox_override("panel", _unit_style(state, uid == _last_actor, uid == _last_target))


func _status_text(state: Dictionary) -> String:
	var parts: Array = []
	if int(state.shield) > 0:
		parts.append("SH %d" % int(state.shield))
	for entry in state.statuses:
		var label := str(entry.get("label", "")).to_upper()
		# Token panjang diringkas: kartu unit hanya 70 px untuk badge.
		label = label.replace("METAL_SHIELD", "SHIELD").replace("LIGHT_ATTACK", "LIGHT").replace("FIRE_BURN", "BURN")
		parts.append(label)
	return " ".join(parts)


func _refresh_all() -> void:
	for uid in _order:
		_refresh_unit(uid)
	_refresh_rosters()
	_refresh_counter()


func _refresh_highlight() -> void:
	for uid in _ui.keys():
		var state: Dictionary = states.get(uid, {})
		_ui[uid].frame.add_theme_stylebox_override("panel", _unit_style(state, uid == _last_actor, uid == _last_target))


func _refresh_rosters() -> void:
	for team in ["player", "enemy"]:
		var totals := _team_totals(team)
		var entry: Dictionary = _roster.get(team, {})
		if entry.is_empty():
			continue
		entry.total.text = L.t("TEAM_BATTLE_HP_TOTAL") % [int(totals.hp), int(totals.max_hp)]
		entry.alive.text = L.t("TEAM_BATTLE_ALIVE_COUNT") % [int(totals.alive), int(totals.count)]
		entry.bar.value = 100.0 * float(totals.hp) / float(maxi(1, totals.max_hp))


func _team_totals(team: String) -> Dictionary:
	var result := {"hp": 0, "max_hp": 0, "alive": 0, "count": 0}
	for uid in _order:
		var state: Dictionary = states[uid]
		if str(state.team) != team:
			continue
		result.count += 1
		result.max_hp += int(state.max_hp)
		result.hp += maxi(0, int(state.hp))
		if bool(state.alive) and int(state.hp) > 0:
			result.alive += 1
	return result


func _refresh_counter() -> void:
	if _counter == null:
		return
	_counter.text = L.t("TEAM_BATTLE_ACTIONS") % [event_index, _events.size()]


func _refresh_transport() -> void:
	if _play_button == null:
		return
	# Label harus jujur pada state: autoplay berjalan berarti tombol menjeda,
	# paused berarti melanjutkan, selesai berarti tidak ada aksi tersisa.
	_play_button.text = L.t("TEAM_BATTLE_DONE") if finished else (L.t("TEAM_RESULT_ADVANCE") if paused else L.t("TEAM_BATTLE_PAUSE"))
	_play_button.disabled = finished
	_skip_button.disabled = finished
	for multiplier in _speed_buttons.keys():
		var button: Button = _speed_buttons[multiplier]
		var active: bool = is_equal_approx(float(multiplier), speed)
		button.add_theme_stylebox_override("normal", _button_style(Color(COLORS.teal, 0.18) if active else Color(COLORS.panel_hi), COLORS.teal if active else COLORS.line_hot))
		# Aktif: teal #00625e di atas teal 0,18 (#c6dee2) = 5,14:1; pasif: muted
		# #3d5b6d di atas #f2f9ff = 6,78:1.
		button.add_theme_color_override("font_color", COLORS.teal if active else COLORS.muted)


func _set_verdict_locked() -> void:
	if _verdict == null:
		return
	_verdict.text = L.t("TEAM_BATTLE_LOCKED")
	_verdict.add_theme_color_override("font_color", COLORS.gold)
	_refresh_counter()
	_refresh_transport()


func _finish() -> void:
	if finished:
		return
	finished = true
	paused = false
	var winner := str(_replay.get("winner", ""))
	var text := L.t("TEAM_BATTLE_DRAW")
	var color: Color = COLORS.blue
	if winner == "player":
		text = L.t("TEAM_BATTLE_VICTORY")
		color = COLORS.gold
	elif winner == "enemy":
		text = L.t("TEAM_BATTLE_DEFEAT")
		color = COLORS.coral
	if _verdict != null:
		_verdict.text = text
		_verdict.add_theme_color_override("font_color", color)
	if _fx != null and _fx.has_method("clear_fx"):
		_fx.clear_fx()
	if _element_fx != null:
		_element_fx.clear_fx()
	if _campuses != null:
		_campuses.set_dolly(0.0)
	_refresh_counter()
	_refresh_rosters()
	_refresh_transport()
	replay_finished.emit()


# ------------------------------------------------------------------- transport

func advance_one() -> bool:
	if finished:
		return false
	if event_index >= _events.size():
		_finish()
		return false
	var event: Dictionary = _events[event_index] if _events[event_index] is Dictionary else {}
	event_index += 1
	apply_event(event)
	# Pemenang hanya dibuka saat event terakhir habis; event "end" dari engine
	# ikut diputar supaya urutan replay tidak dilompati.
	if event_index >= _events.size():
		_finish()
	_refresh_counter()
	return true


func toggle_pause() -> void:
	# Dipakai tombol transport dan pintasan keyboard (Space).
	if finished:
		return
	paused = not paused
	_refresh_transport()


func skip() -> void:
	# LEWATI memotong hitung mundur juga, bukan hanya replay yang sudah jalan.
	countdown = 0.0
	_update_countdown()
	paused = false
	var guard := 0
	while not finished and guard < 1000:
		guard += 1
		if not advance_one():
			break
	if not finished:
		_finish()
	_refresh_transport()


func set_speed(multiplier: float) -> void:
	speed = clampf(multiplier, MIN_SPEED, MAX_SPEED)
	_apply_time_scale()
	_refresh_transport()


func _on_play_pressed() -> void:
	if finished:
		return
	paused = not paused
	autoplay = true
	_refresh_transport()


func _on_skip_pressed() -> void:
	skip()


# ------------------------------------------------------------------------ view

func unit_center(uid: String) -> Vector2:
	if not _ui.has(uid):
		return size * 0.5
	var unit: Control = _ui[uid].unit
	var global_center: Vector2 = unit.get_global_rect().get_center()
	return global_center - get_global_rect().position


# ---------------------------------------------------------------------- helpers

func _label(text: String, color: Color, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", font_size)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.notification(Control.NOTIFICATION_THEME_CHANGED)
	return label


func _bar(color: Color, height: int) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.custom_minimum_size = Vector2(0, height)
	bar.max_value = 100.0
	bar.value = 100.0
	# _flat() memberi content margin 6 px; untuk bar itu menaikkan tinggi minimum
	# jadi ~12 px sehingga bar menimpa teks HP/EN. Bar butuh margin nol.
	var bg_style := _flat(Color("0b1228"), Color(COLORS.line, 0.9), 0)
	var fill_style := _flat(color, color.darkened(0.15), 0)
	for style in [bg_style, fill_style]:
		style.content_margin_left = 0
		style.content_margin_right = 0
		style.content_margin_top = 0
		style.content_margin_bottom = 0
	bar.add_theme_stylebox_override("background", bg_style)
	bar.add_theme_stylebox_override("fill", fill_style)
	return bar


func _flat(bg: Color, border: Color, radius: int, border_width: int = 1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 6
	style.content_margin_right = 6
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style


func _panel_style(border: Color, bg_strength: float) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(COLORS.panel, bg_strength)
	style.border_color = Color(border, 0.9)
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	style.shadow_color = Color(0, 0, 0, 0.45)
	style.shadow_size = 6
	return style


func _unit_style(state: Dictionary, acting: bool, targeted: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	var type_color: Color = TYPE_COLORS.get(str(state.get("type", "")), COLORS.blue)
	style.bg_color = Color(CARD_BG, 0.97)
	style.border_color = Color(COLORS.line, 0.95)
	style.set_border_width_all(1)
	# Pendar neon warna tipe di sekitar kartu; aktor/target pendar lebih kuat.
	style.shadow_color = Color(type_color, 0.35)
	style.shadow_size = 6
	if acting:
		style.border_color = COLORS.gold
		style.set_border_width_all(2)
		style.shadow_color = Color(COLORS.gold, 0.55)
		style.shadow_size = 10
	elif targeted:
		style.border_color = COLORS.coral
		style.set_border_width_all(2)
		style.shadow_color = Color(COLORS.coral, 0.55)
		style.shadow_size = 10
	style.set_corner_radius_all(6)
	# Aksen tipis warna tipe di tepi bawah supaya identitas unit tetap terbaca.
	style.border_width_bottom = 2
	style.border_color = style.border_color if acting or targeted else Color(type_color, 0.8)
	return style


func _button(text: String, node_name: String) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = text
	# PRD 4.5: target klik minimum 40x40, target 44. Angka diambil dari token
	# ui_tokens supaya tombol battle, deck, dan menu memakai ukuran yang sama.
	button.custom_minimum_size = Vector2(Tokens.MIN_TOUCH_TARGET, Tokens.MIN_BUTTON_HEIGHT)
	# Fokus keyboard harus terlihat di battle (temuan UI-05 PRD); sebelumnya
	# FOCUS_NONE membuat Tab tidak pernah sampai ke tombol transport.
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_font_size_override("font_size", Tokens.MIN_TEXT)
	# muted #3d5b6d di atas #f2f9ff = 6,78:1. Hover memakai ink #12303f di atas
	# teal 0,16 = 10,15:1 dan pressed di atas teal 0,26 = 8,60:1, jadi label
	# tidak pernah jatuh ke putih di atas putih.
	button.add_theme_color_override("font_color", COLORS.muted)
	button.add_theme_color_override("font_hover_color", COLORS.ink)
	button.add_theme_color_override("font_pressed_color", COLORS.ink)
	# Teks fokus emas #94420a di atas panel putih = 6,50:1. Tanpa override ini
	# Button memakai warna tema default yang bisa jatuh ke putih di atas putih.
	button.add_theme_color_override("font_focus_color", COLORS.gold)
	button.add_theme_color_override("font_disabled_color", Color("7d8bb5"))
	button.add_theme_stylebox_override("normal", _button_style(Color(COLORS.panel_hi), COLORS.line_hot))
	button.add_theme_stylebox_override("hover", _button_style(Color(COLORS.teal, 0.16), COLORS.teal))
	button.add_theme_stylebox_override("pressed", _button_style(Color(COLORS.teal, 0.26), COLORS.teal))
	button.add_theme_stylebox_override("disabled", _button_style(Color(COLORS.panel, 0.6), COLORS.line))
	var focus_style := _button_style(Color(COLORS.panel, 0.0), COLORS.gold)
	focus_style.set_border_width_all(Tokens.FOCUS_BORDER_PX)
	button.add_theme_stylebox_override("focus", focus_style)
	return button


func _button_style(bg: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style


# ------------------------------------------------------------------ inner views

class ElementTag extends Control:
	var text := ""
	var accent := Color.WHITE
	# Warna tinta terpisah: dot tetap memakai warna elemen (identitas visual),
	# teks memakai versi gelap yang lolos kontras 4,5:1 di atas kartu putih.
	var ink := Color.WHITE

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	## Luminans relatif WCAG: (0,2126 R + 0,7152 G + 0,0722 B) pada kanal linear.
	static func luminance(color: Color) -> float:
		var lin := color.srgb_to_linear()
		return 0.2126 * lin.r + 0.7152 * lin.g + 0.0722 * lin.b

	## Rasio kontras (L_terang + 0,05) / (L_gelap + 0,05).
	static func contrast(a: Color, b: Color) -> float:
		var la := luminance(a)
		var lb := luminance(b)
		return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)

	## Palet elemen terlalu terang untuk teks (#ffe066 hanya 1,30:1, #b6bac6
	## 1,94:1 di atas putih). Digelapkan bertahap 8% per langkah sampai
	## >= 4,5:1, mis. petir 8 langkah -> #847334 (4,68:1), es -> #3f798f
	## (4,84:1), logam -> #6f6f79 (4,97:1), api -> #c74c38 (4,65:1).
	static func readable(color: Color, bg := Color("141d3a")) -> Color:
		var result := color
		var dark_bg := luminance(bg) < 0.2
		for _i in range(24):
			if contrast(result, bg) >= Tokens.MIN_CONTRAST:
				break
			result = result.lightened(0.08) if dark_bg else result.darkened(0.08)
		return result

	func configure(element: String, color: Color) -> void:
		text = L.t("ELEMENT_" + element.to_upper()) if L.has_key("ELEMENT_" + element.to_upper()) else element.to_upper()
		accent = color
		ink = readable(color)
		queue_redraw()

	func _draw() -> void:
		var font: Font = get_theme_default_font()
		if font == null:
			return
		var center := Vector2(5.0, size.y * 0.5)
		draw_circle(center, 3.6, Color(accent, 0.22))
		draw_circle(center, 1.6, accent)
		draw_string(font, Vector2(11, size.y * 0.5 + 3.5), text, HORIZONTAL_ALIGNMENT_LEFT, size.x - 12, 10, ink)


class DepthShadows extends Control:
	var entries: Dictionary = {}
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		z_index = 2
	func set_units(order: Array, states: Dictionary, host) -> void:
		entries.clear()
		for uid in order:
			var unit: Control = host._ui[uid].unit
			var depth: float = unit.position.y / maxf(1.0, host._arena.size.y)
			entries[uid] = {"center":unit.position + Vector2(unit.size.x*0.5,unit.size.y)*unit.scale, "width":24.0+depth*18.0}
		queue_redraw()
	func shadow_count() -> int:
		return entries.size()
	func shadow_for(uid: String) -> Dictionary:
		return entries.get(uid,{})
	func _draw() -> void:
		for entry in entries.values():
			var points := PackedVector2Array()
			for i in range(33):
				var a := TAU*i/32.0
				points.append(entry.center+Vector2(cos(a)*entry.width,sin(a)*6.0))
			draw_colored_polygon(points,Color(0,0,0,0.48))


class ArenaFloor extends Control:
	# Lantai arena berlapis: gradien, glow horizon, grid perspektif, panggung.
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func _ready() -> void:
		if not resized.is_connected(queue_redraw):
			resized.connect(queue_redraw)

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w < 4.0 or h < 4.0:
			return
		# Dasar: gelap di tepi, hangat di tengah.
		draw_rect(Rect2(0, 0, w, h), FLOOR_BG, true)
		for i in range(12):
			var t := float(i) / 12.0
			draw_rect(Rect2(0, h * t, w, h / 12.0 + 1.0), Color("0b1330").lerp(Color("16224a"), t), true)
		draw_circle(Vector2(w * 0.5, h * 0.44), maxf(120.0, w * 0.46), Color(0.18, 0.9, 1.0, 0.05))
		draw_circle(Vector2(w * 0.5, h * 0.44), maxf(80.0, w * 0.30), Color(0.42, 0.55, 1.0, 0.07))
		# Sisi tim: pendar cyan (kamu) dan pink (lawan).
		draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w * 0.24, 0), Vector2(0, h * 0.76)]), PackedColorArray([Color(0.18, 0.9, 1.0, 0.16), Color(0.18, 0.9, 1.0, 0.0), Color(0.18, 0.9, 1.0, 0.0)]))
		draw_polygon(PackedVector2Array([Vector2(w, 0), Vector2(w * 0.76, 0), Vector2(w, h * 0.76)]), PackedColorArray([Color(1.0, 0.24, 0.55, 0.15), Color(1.0, 0.24, 0.55, 0.0), Color(1.0, 0.24, 0.55, 0.0)]))
		_draw_floor(w, h)
		_draw_horizon(w, h)
		_draw_center(w, h)
		_draw_frame(w, h)

	func _draw_floor(w: float, h: float) -> void:
		var horizon: float = h * 0.46
		var vanish: Vector2 = Vector2(w * 0.5, horizon)
		var line_color := Color(0.18, 0.9, 1.0, 0.13)
		for i in range(-7, 8):
			var bottom := Vector2(w * 0.5 + i * w * 0.085, h * 1.02)
			var top := vanish + (bottom - vanish) * 0.06
			draw_line(top, bottom, line_color, 1.0)
		# Garis horizontal dengan spasi membesar ke depan.
		for i in range(9):
			var t := float(i) / 9.0
			var y: float = lerpf(horizon + 2.0, h, pow(t, 1.7))
			draw_line(Vector2(0, y), Vector2(w, y), Color(0.18, 0.9, 1.0, 0.06 + 0.07 * t), 1.0)
		# Panggung elips di bawah tiap baris, memperkuat depth.
		for side in [-1.0, 1.0]:
			for row in [0.40, 0.62, 0.84]:
				var center := Vector2(w * 0.5 + side * w * 0.26, h * float(row))
				var radius := Vector2(w * 0.17, h * 0.035)
				draw_polyline(_ellipse(center, radius), Color(1.0, 0.24, 0.55, 0.22) if side > 0.0 else Color(0.18, 0.9, 1.0, 0.22), 1.0, true)
		draw_circle(vanish, 3.0, Color(0.62, 0.95, 0.86, 0.22))

	func _draw_center(w: float, h: float) -> void:
		# Watermark VS + penanda objektif samar supaya pusat arena tidak kosong.
		var font: Font = get_theme_default_font()
		if font != null:
			draw_string(font, Vector2(w * 0.5 - 120.0, h * 0.455), "VS", HORIZONTAL_ALIGNMENT_CENTER, 240.0, 54, Color(1.0, 0.82, 0.25, 0.10))
		var center := Vector2(w * 0.5, h * 0.62)
		var points := PackedVector2Array()
		for i in range(4):
			var angle := TAU * float(i) / 4.0 + PI * 0.25
			points.append(center + Vector2(cos(angle), sin(angle) * 0.55) * 26.0)
		points.append(points[0])
		draw_polyline(points, Color(0.62, 0.95, 0.86, 0.16), 1.0, true)
		draw_circle(center, 3.0, Color(0.62, 0.95, 0.86, 0.28))

	func _draw_horizon(w: float, h: float) -> void:
		var y: float = h * 0.46
		draw_line(Vector2(0, y), Vector2(w, y), Color(0.18, 0.9, 1.0, 0.30), 1.0)
		draw_rect(Rect2(0, y - 26.0, w, 52.0), Color(0.18, 0.9, 1.0, 0.05), true)
		draw_line(Vector2(w * 0.18, y), Vector2(w * 0.82, y), Color(0.18, 0.9, 1.0, 0.45), 2.0)

	func _draw_frame(w: float, h: float) -> void:
		draw_rect(Rect2(0, 0, w, h), Color(0.18, 0.9, 1.0, 0.35), false, 1.0)
		var inset := 8.0
		var length := 18.0
		var color := Color(1.0, 0.82, 0.25, 0.85)
		draw_line(Vector2(inset, inset), Vector2(inset + length, inset), color, 1.0)
		draw_line(Vector2(inset, inset), Vector2(inset, inset + length), color, 1.0)
		draw_line(Vector2(w - inset, h - inset), Vector2(w - inset - length, h - inset), color, 1.0)
		draw_line(Vector2(w - inset, h - inset), Vector2(w - inset, h - inset - length), color, 1.0)

	func _ellipse(center: Vector2, radius: Vector2) -> PackedVector2Array:
		var points := PackedVector2Array()
		for i in range(24):
			var angle := TAU * float(i) / 24.0
			points.append(center + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
		return points


class FxLayer extends Control:
	# Efek kecil per event: pulse aktor, projectile ke target, angka damage,
	# dan banner skill. Selalu di atas unit (z_index), mouse tetap tembus.
	var host
	var pulses: Array = []
	var banner: Dictionary = {}
	var _clock := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		z_index = 30

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func add_strike(from_uid: String, to_uid: String, color: Color, damage: int, kind: String = "hit") -> void:
		if host == null:
			return
		pulses.append({
			"from": host.unit_center(from_uid), "to": host.unit_center(to_uid),
			"color": color, "damage": damage, "kind": kind, "age": 0.0, "life": 0.85 if kind == "number" else 0.55,
		})
		queue_redraw()

	func add_banner(text: String, color: Color, element: String = "") -> void:
		banner = {"text": text, "color": color, "element": element, "age": 0.0, "life": 1.1}
		queue_redraw()

	func clear_fx() -> void:
		pulses.clear()
		banner = {}
		queue_redraw()

	func _process(delta: float) -> void:
		if pulses.is_empty() and banner.is_empty():
			return
		_clock += delta
		var kept: Array = []
		for pulse in pulses:
			pulse.age = float(pulse.age) + delta
			if float(pulse.age) < float(pulse.life):
				kept.append(pulse)
		pulses = kept
		if not banner.is_empty():
			banner.age = float(banner.age) + delta
			if float(banner.age) >= float(banner.life):
				banner = {}
		queue_redraw()

	func _draw() -> void:
		var font: Font = get_theme_default_font()
		for pulse in pulses:
			var t: float = clampf(float(pulse.age) / float(pulse.life), 0.0, 1.0)
			var from: Vector2 = pulse.from
			var to: Vector2 = pulse.to
			var color: Color = pulse.color
			# Proyektil 3D sudah terbang di layer sendiri: cukup ring + angka.
			if str(pulse.get("kind", "hit")) != "number":
				# Pulse aktor.
				draw_circle(from, 8.0 + 22.0 * t, Color(color, 0.22 * (1.0 - t)), false, 2.0)
				# Projectile bergerak dengan sedikit busur.
				var point: Vector2 = from.lerp(to, t) + Vector2(0, -sin(t * PI) * 14.0)
				draw_line(from.lerp(point, 0.55), point, Color(color, 0.55 * (1.0 - t * 0.4)), 2.0)
				draw_circle(point, 3.5, Color(color, 0.95))
				draw_circle(point, 8.0, Color(color, 0.22))
			# Impact ring + angka damage.
			if t > 0.65:
				var impact: float = (t - 0.65) / 0.35
				draw_circle(to, 6.0 + 18.0 * impact, Color(color, 0.35 * (1.0 - impact)), false, 2.0)
				if font != null and int(pulse.damage) > 0:
					var text := "-%d" % int(pulse.damage)
					draw_string(font, to + Vector2(-20, -30 - 16 * impact), text, HORIZONTAL_ALIGNMENT_CENTER, 40, 12, Color(color, 1.0 - impact * 0.5))
		if not banner.is_empty() and font != null:
			var life: float = float(banner.life)
			var age: float = float(banner.age)
			var alpha: float = clampf(minf(age / 0.12, (life - age) / 0.35), 0.0, 1.0)
			var color: Color = banner.color
			var text: String = banner.text
			var width: float = size.x
			var plate := Rect2(width * 0.5 - 190.0, 30.0, 380.0, 32.0)
			draw_rect(plate, Color(0.02, 0.05, 0.06, 0.66 * alpha), true)
			draw_line(plate.position, plate.position + Vector2(plate.size.x, 0), Color(color, 0.6 * alpha), 1.0)
			# Ikon elemen: siluet mini per elemen, warna elemen aktif.
			_draw_element_icon(Vector2(plate.position.x + 20.0, plate.position.y + plate.size.y * 0.5), str(banner.get("element", "")), color, alpha)
			draw_string(font, Vector2(plate.position.x + 34.0, plate.position.y + plate.size.y * 0.5 + 6.0), text, HORIZONTAL_ALIGNMENT_CENTER, plate.size.x - 44.0, 16, Color(color, alpha))

	func _draw_element_icon(center: Vector2, element: String, color: Color, alpha: float) -> void:
		var c := Color(color, 0.95 * alpha)
		match element:
			"petir":
				draw_polyline(PackedVector2Array([center + Vector2(-4, -8), center + Vector2(2, -1), center + Vector2(-2, 0), center + Vector2(4, 8)]), c, 2.0, true)
			"api":
				draw_colored_polygon(PackedVector2Array([center + Vector2(-6, 7), center + Vector2(-3, -3), center + Vector2(1, -8), center + Vector2(4, -1), center + Vector2(6, 7)]), c)
			"es":
				draw_colored_polygon(PackedVector2Array([center + Vector2(0, -8), center + Vector2(6, 0), center + Vector2(0, 8), center + Vector2(-6, 0)]), Color(c, 0.85))
			"air":
				draw_polyline(PackedVector2Array([center + Vector2(-7, 2), center + Vector2(-2, -4), center + Vector2(2, 4), center + Vector2(7, -2)]), c, 2.0, true)
			"udara":
				draw_arc(center, 6.0, 0.4, 4.6, 12, c, 2.0, true)
			"tanah":
				draw_colored_polygon(PackedVector2Array([center + Vector2(0, -6), center + Vector2(7, 7), center + Vector2(-7, 7)]), c)
			"logam":
				var hex := PackedVector2Array()
				for i in range(7):
					hex.append(center + Vector2.from_angle(TAU * i / 6.0) * 7.0)
				draw_polyline(hex, c, 2.0, true)
			"cahaya":
				draw_line(center + Vector2(-7, 0), center + Vector2(7, 0), c, 2.0)
				draw_line(center + Vector2(0, -7), center + Vector2(0, 7), c, 2.0)
			_:
				draw_colored_polygon(PackedVector2Array([center + Vector2(0, -6), center + Vector2(6, 0), center + Vector2(0, 6), center + Vector2(-6, 0)]), c)

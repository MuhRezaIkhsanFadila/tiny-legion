# Tiny Legion — Core Tactical Systems Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Mengubah inti game menjadi tactical turn-based dengan kontrol penuh per unit, plus sistem fase/ekonomi/board/shop yang teruji.

**Architecture:** Empat autoload (`GameState`, `BattleEngine`, `BoardManager`, `ShopManager`) berkomunikasi lewat signal. `BattleEngine` menjalankan satu aktivasi unit per `tick()`; giliran unit pemain menunggu input, giliran musuh dijalankan AI. Logika murni dapat diuji headless tanpa membuka editor.

**Tech Stack:** Godot 4.7.2, GDScript. Test runner headless buatan sendiri (tanpa dependensi eksternal).

## Global Constraints

- Engine: Godot 4.7.2 (`config/features=PackedStringArray("4.7")`).
- Binary test: `C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe`.
- Perintah test (jalankan dari mana saja):
  ```powershell
  & "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd
  ```
  Output sukses berakhir dengan `N/N passed` dan exit code `0`.
- Indentasi GDScript memakai **tab**, bukan spasi.
- Nama autoload TIDAK boleh sama dengan `class_name` global. Maka `game_state.gd`, `battle_engine.gd`, `board.gd`, `shop.gd` **tidak** memakai `class_name`.
- `card_data.gd` dan `unit.gd` frozen kecuali penambahan field runtime yang tercantum di plan.
- Semua perubahan state lintas sistem lewat signal; dilarang baca variabel sistem lain langsung.
- Kode bersih, tidak diobfuscate. Komentar minimal, bahasa Indonesia bila perlu.
- Nilai inti (verbatim dari spec): HP awal 100, koin awal 5, koin maks 20, menang +8, kalah −10 HP +4 koin, reroll 1 koin, total 10 wave. Papan tempur 8×4, sisi pemain kolom 0–3. Batas gerak: speed 3, technique 2, power 1.

---

### Task 1: Test harness headless

**Files:**
- Create: `tests/test_runner.gd`
- Create: `tests/test_base.gd`
- Create: `tests/test_smoke.gd`

**Interfaces:**
- Consumes: tidak ada.
- Produces: `check(condition: bool, msg: String) -> void`, `eq(actual, expected, msg) -> bool`, `ok(condition, msg) -> bool`; runner membaca semua file `res://tests/test_*.gd` yang terdaftar di `SUITES`, menjalankan method berawalan `test_`.

- [ ] **Step 1: Tulis test yang gagal (smoke)**

`tests/test_base.gd`:
```gdscript
extends RefCounted

var runner


func check(condition: bool, msg := "") -> bool:
	runner.check(condition, msg)
	return condition


func eq(actual, expected, msg := "") -> bool:
	return check(actual == expected, "%s (got %s, want %s)" % [msg, actual, expected])


func ok(condition: bool, msg := "") -> bool:
	return check(condition, msg)
```

`tests/test_smoke.gd`:
```gdscript
extends "res://tests/test_base.gd"


func test_harness_runs() -> void:
	eq(1 + 1, 2, "penjumlahan")
```

- [ ] **Step 2: Jalankan test, pastikan gagal**

Run:
```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd
```
Expected: FAIL/error karena `res://tests/test_runner.gd` belum ada.

- [ ] **Step 3: Implementasi runner minimal**

`tests/test_runner.gd`:
```gdscript
extends SceneTree

const SUITES := [
	"res://tests/test_smoke.gd",
]

var total := 0
var failed := 0
var current := ""


func _init() -> void:
	for suite_path in SUITES:
		var suite = load(suite_path).new()
		suite.runner = self
		for m in suite.get_method_list():
			var mname: String = m["name"]
			if not mname.begins_with("test_"):
				continue
			current = "%s::%s" % [suite_path.get_file(), mname]
			var before := failed
			suite.call(mname)
			total += 1
			print(("PASS " if failed == before else "FAIL ") + current)
	print("\n%d/%d passed" % [total - failed, total])
	quit(1 if failed > 0 else 0)


func check(condition: bool, msg := "") -> void:
	if not condition:
		failed += 1
		printerr("  assert: " + msg)
```

- [ ] **Step 4: Jalankan test, pastikan lulus**

Run:
```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd
```
Expected: `1/1 passed`, exit code 0.

- [ ] **Step 5: Commit**

```bash
git add tests/test_runner.gd tests/test_base.gd tests/test_smoke.gd
git commit -m "test: headless gdscript test harness"
```

---

### Task 2: GameState — default, konstanta, signal

**Files:**
- Create: `scripts/game_state.gd`
- Create: `tests/test_game_state.gd`
- Modify: `tests/test_runner.gd` (tambah suite)

**Interfaces:**
- Produces: `enum Phase { MENU, DRAFT, PLACEMENT, BATTLE, REWARD, GAME_OVER, WIN }`; konstanta `HP_START=100`, `COIN_START=5`, `COIN_MAX=20`, `COIN_WIN=8`, `COIN_LOSE=4`, `HP_LOSS=10`, `WAVES_TOTAL=10`, `REROLL_COST=1`; field `phase, player_hp, coins, wave, winner, hand`; signal `phase_changed(phase)`, `coin_changed(coins)`, `hp_changed(hp)`, `wave_changed(wave)`, `game_over(winner)`; method `reset_run()`.

- [ ] **Step 1: Tulis test yang gagal**

`tests/test_game_state.gd`:
```gdscript
extends "res://tests/test_base.gd"

const GameStateScript := preload("res://scripts/game_state.gd")


func _new_gs():
	return GameStateScript.new()


func test_defaults() -> void:
	var gs = _new_gs()
	eq(gs.player_hp, 100, "hp awal")
	eq(gs.coins, 5, "koin awal")
	eq(gs.wave, 1, "wave awal")
	eq(gs.winner, "", "winner awal")
	eq(gs.phase, 0, "fase awal MENU")


func test_reset_run() -> void:
	var gs = _new_gs()
	gs.player_hp = 10
	gs.coins = 19
	gs.wave = 5
	gs.reset_run()
	eq(gs.player_hp, 100, "hp reset")
	eq(gs.coins, 5, "koin reset")
	eq(gs.wave, 1, "wave reset")
	eq(gs.phase, 0, "fase reset")
```

- [ ] **Step 2: Jalankan test, pastikan gagal**

Run:
```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd
```
Expected: FAIL — `preload` gagal karena `scripts/game_state.gd` belum ada.

- [ ] **Step 3: Implementasi**

`scripts/game_state.gd`:
```gdscript
extends Node

signal phase_changed(phase: int)
signal coin_changed(coins: int)
signal hp_changed(hp: int)
signal wave_changed(wave: int)
signal game_over(winner: String)

enum Phase { MENU, DRAFT, PLACEMENT, BATTLE, REWARD, GAME_OVER, WIN }

const HP_START := 100
const COIN_START := 5
const COIN_MAX := 20
const COIN_WIN := 8
const COIN_LOSE := 4
const HP_LOSS := 10
const WAVES_TOTAL := 10
const REROLL_COST := 1

var phase: int = Phase.MENU
var player_hp: int = HP_START
var coins: int = COIN_START
var wave: int = 1
var winner: String = ""
var hand: Array = []


func reset_run() -> void:
	phase = Phase.MENU
	player_hp = HP_START
	coins = COIN_START
	wave = 1
	winner = ""
	hand.clear()
	phase_changed.emit(phase)
	coin_changed.emit(coins)
	hp_changed.emit(player_hp)
	wave_changed.emit(wave)
```

Tambah suite di `tests/test_runner.gd`:
```gdscript
const SUITES := [
	"res://tests/test_smoke.gd",
	"res://tests/test_game_state.gd",
]
```

- [ ] **Step 4: Jalankan test, pastikan lulus**

Run:
```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd
```
Expected: `3/3 passed`.

- [ ] **Step 5: Commit**

```bash
git add scripts/game_state.gd tests/test_game_state.gd tests/test_runner.gd
git commit -m "feat: GameState defaults, constants, signals"
```

---

### Task 3: GameState — ekonomi & reward

**Files:**
- Modify: `scripts/game_state.gd`
- Modify: `tests/test_game_state.gd`

**Interfaces:**
- Consumes: `GameState` dari Task 2.
- Produces: `add_coin(n: int) -> void` (clamp ke `COIN_MAX`), `spend_coin(n: int) -> bool` (false bila kurang), `set_phase(p: int) -> void`, `apply_reward(winner: String) -> void`, `next_wave() -> void`, `is_game_over() -> bool`.

- [ ] **Step 1: Tulis test yang gagal**

Tambah di `tests/test_game_state.gd`:
```gdscript
func test_add_coin_clamps() -> void:
	var gs = _new_gs()
	gs.add_coin(10)
	eq(gs.coins, 15, "tambah koin")
	gs.add_coin(100)
	eq(gs.coins, 20, "clamp maks 20")


func test_spend_coin() -> void:
	var gs = _new_gs()
	ok(gs.spend_coin(3), "bisa belanja")
	eq(gs.coins, 2, "sisa koin")
	ok(not gs.spend_coin(5), "gagal bila kurang")
	eq(gs.coins, 2, "koin tetap")


func test_apply_reward_win() -> void:
	var gs = _new_gs()
	gs.apply_reward("player")
	eq(gs.coins, 13, "menang +8")
	eq(gs.player_hp, 100, "nyawa tetap")


func test_apply_reward_lose() -> void:
	var gs = _new_gs()
	gs.apply_reward("enemy")
	eq(gs.coins, 9, "kalah +4")
	eq(gs.player_hp, 90, "kalah -10")


func test_game_over_at_zero_hp() -> void:
	var gs = _new_gs()
	gs.player_hp = 5
	gs.apply_reward("enemy")
	ok(gs.is_game_over(), "hp <= 0 game over")
	eq(gs.phase, gs.Phase.GAME_OVER, "fase game over")
```

- [ ] **Step 2: Jalankan test, pastikan gagal**

Run:
```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd
```
Expected: FAIL — method belum ada.

- [ ] **Step 3: Implementasi**

Tambah di `scripts/game_state.gd`:
```gdscript
func set_phase(p: int) -> void:
	if phase == p:
		return
	phase = p
	phase_changed.emit(phase)


func add_coin(n: int) -> void:
	coins = clampi(coins + n, 0, COIN_MAX)
	coin_changed.emit(coins)


func spend_coin(n: int) -> bool:
	if n < 0 or coins < n:
		return false
	coins -= n
	coin_changed.emit(coins)
	return true


func apply_reward(winner_id: String) -> void:
	if winner_id == "player":
		add_coin(COIN_WIN)
		if wave >= WAVES_TOTAL:
			winner = "player"
			set_phase(Phase.WIN)
			game_over.emit("player")
			return
	else:
		add_coin(COIN_LOSE)
		player_hp = maxi(0, player_hp - HP_LOSS)
		hp_changed.emit(player_hp)
		if player_hp <= 0:
			winner = "enemy"
			set_phase(Phase.GAME_OVER)
			game_over.emit("enemy")
			return
	next_wave()


func next_wave() -> void:
	wave += 1
	wave_changed.emit(wave)


func is_game_over() -> bool:
	return phase == Phase.GAME_OVER or phase == Phase.WIN
```

- [ ] **Step 4: Jalankan test, pastikan lulus**

Run:
```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd
```
Expected: `8/8 passed`.

- [ ] **Step 5: Commit**

```bash
git add scripts/game_state.gd tests/test_game_state.gd
git commit -m "feat: GameState economy and reward"
```

---

### Task 4: Unit — field runtime gerak/aksi

**Files:**
- Modify: `scripts/unit.gd`

**Interfaces:**
- Consumes: `Unit.new(card, owner, level)` (sudah ada).
- Produces: field `has_moved: bool`, `has_acted: bool` default `false`.

- [ ] **Step 1: Tulis test yang gagal**

Tambah di `tests/test_game_state.gd` (pakai Unit global):
```gdscript
func test_unit_runtime_flags() -> void:
	var u := Unit.new(CardData.get_card("bot"), "player", 1)
	ok(not u.has_moved, "belum gerak")
	ok(not u.has_acted, "belum aksi")
```

- [ ] **Step 2: Jalankan test, pastikan gagal**

Run:
```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd
```
Expected: FAIL — `has_moved` belum ada.

- [ ] **Step 3: Implementasi**

Tambah di `scripts/unit.gd` setelah `var poison: int = 0`:
```gdscript
var has_moved: bool = false
var has_acted: bool = false
```

- [ ] **Step 4: Jalankan test, pastikan lulus**

Run:
```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd
```
Expected: `9/9 passed`.

- [ ] **Step 5: Commit**

```bash
git add scripts/unit.gd tests/test_game_state.gd
git commit -m "feat: Unit runtime flags has_moved/has_acted"
```

---

### Task 5: BattleEngine — urutan aktivasi taktis

Mengganti simulasi ronde-otomatis dengan mesin aktivasi. Pertahankan signal lama dan helper (`_dist`, `_nearest`, `_type_bonus`, `_apply_ability`, `_ability_splash`, `player_pos`, `enemy_pos`).

**Files:**
- Modify: `scripts/battle_engine.gd`
- Create: `tests/test_battle_engine.gd`
- Modify: `tests/test_runner.gd`

**Interfaces:**
- Produces: `start_battle(player_units: Array, enemy_units: Array) -> void`, `tick() -> void` (satu aktivasi), `get_active_unit() -> Unit`, `activation_changed(unit)` signal, `await_player_input(unit)` signal, field `order, order_index, round_count, awaiting_input, running, cells`.

- [ ] **Step 1: Tulis test yang gagal**

`tests/test_battle_engine.gd`:
```gdscript
extends "res://tests/test_base.gd"

const BattleEngineScript := preload("res://scripts/battle_engine.gd")


func _unit(id: String, owner: String, pos: Vector2i) -> Unit:
	var u := Unit.new(CardData.get_card(id), owner, 1)
	u.pos = pos
	return u


func _engine():
	return BattleEngineScript.new()


func test_start_builds_order_by_init() -> void:
	var e = _engine()
	var slow := _unit("titan", "player", Vector2i(0, 0))   # init 1
	var fast := _unit("drone", "player", Vector2i(0, 1))    # init 7
	e.start_battle([slow, fast], [])
	eq(e.order[0], fast, "unit init tertinggi dulu")
	eq(e.order[1], slow, "unit init rendah terakhir")
	eq(e.order_index, 0, "mulai dari indeks 0")


func test_tick_pauses_on_player_unit() -> void:
	var e = _engine()
	var p := _unit("bot", "player", Vector2i(0, 0))
	e.start_battle([p], [_unit("sniper", "enemy", Vector2i(4, 0))])
	e.tick()
	ok(e.awaiting_input, "menunggu input pemain")
	eq(e.get_active_unit(), p, "unit aktif = pemain")
```

- [ ] **Step 2: Jalankan test, pastikan gagal**

Run:
```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd
```
Expected: FAIL — `start_battle`/`get_active_unit` belum sesuai.

- [ ] **Step 3: Implementasi**

Ganti bagian atas `scripts/battle_engine.gd` (signal + konstanta + var) menjadi:
```gdscript
extends Node

signal action_performed(text: String)
signal battle_finished(result: Dictionary)
signal unit_attacked(attacker: Unit, target: Unit, damage: int, ability: String)
signal unit_moved(unit: Unit, from: Vector2i, to: Vector2i)
signal unit_died(unit: Unit)
signal await_player_input(unit: Unit)
signal activation_changed(unit: Unit)

const ROWS := 4
const COLS := 8
const PLAYER_COLS := 4
const MAX_ROUNDS := 50
const MOVE_BY_TYPE := {"speed": 3, "technique": 2, "power": 1}
const TYPE_MATCHUP := {
	"power": "speed",
	"speed": "technique",
	"technique": "power",
}

var cells: Dictionary = {}
var order: Array = []
var order_index: int = -1
var round_count: int = 0
var running: bool = false
var awaiting_input: bool = false
```

Ganti `start_battle`, `reset`, `stop` dan tambah helper aktivasi:
```gdscript
func start_battle(player_units: Array, enemy_units: Array) -> void:
	reset()
	for u in player_units:
		_prepare(u)
		cells[u.pos] = u
	for e in enemy_units:
		_prepare(e)
		cells[e.pos] = e
	running = true
	round_count = 1
	_build_order()


func reset() -> void:
	cells.clear()
	order.clear()
	order_index = -1
	round_count = 0
	running = false
	awaiting_input = false


func stop() -> void:
	running = false
	awaiting_input = false


func _prepare(u: Unit) -> void:
	u.has_moved = false
	u.has_acted = false


func _build_order() -> void:
	order = all_units()
	order.sort_custom(func(a, b): return a.init > b.init)
	order_index = 0


func get_active_unit() -> Unit:
	if order_index >= 0 and order_index < order.size():
		return order[order_index]
	return null


func tick() -> void:
	if not running or awaiting_input:
		return
	if _check_end():
		return
	if order_index >= order.size():
		_new_round()
		return
	var u: Unit = order[order_index]
	if u == null or not u.alive or u.hp <= 0:
		order_index += 1
		tick()
		return
	if not _upkeep(u):
		_finish_unit()
		return
	activation_changed.emit(u)
	if u.owner == "player":
		awaiting_input = true
		await_player_input.emit(u)
	else:
		_ai_action(u)
		_finish_unit()


func _new_round() -> void:
	round_count += 1
	if round_count > MAX_ROUNDS:
		_finish("draw")
		return
	_build_order()


func _finish_unit() -> void:
	_cleanup_dead()
	order_index += 1


func _upkeep(u: Unit) -> bool:
	if u.poison > 0:
		u.hp -= u.poison
		action_performed.emit("%s kena racun (%d dmg)" % [u.card.name, u.poison])
		u.poison -= 1
		if u.hp <= 0:
			return false
	if u.stunned:
		u.stunned = false
		action_performed.emit("%s terpaku" % u.card.name)
		return false
	return true


func _check_end() -> bool:
	if units_of("player").is_empty():
		_finish("enemy")
		return true
	if units_of("enemy").is_empty():
		_finish("player")
		return true
	return false


func _cleanup_dead() -> void:
	for pos in cells.keys():
		var u: Unit = cells[pos]
		if u.hp <= 0:
			u.alive = false
			cells.erase(pos)
			unit_died.emit(u)


func _finish(winner: String) -> void:
	running = false
	awaiting_input = false
	var result := {
		"winner": winner,
		"rounds": round_count,
		"player_survivors": units_of("player").size(),
		"enemy_survivors": units_of("enemy").size(),
	}
	battle_finished.emit(result)
```

Ganti `_ai_action` menjadi:
```gdscript
func _ai_action(u: Unit) -> void:
	var foes := enemies_of(u)
	if foes.is_empty():
		return
	var pool := _priority_targets(u, foes)
	var steps := move_points(u)
	for i in range(steps):
		if _nearest_in_range(u, pool) != null:
			break
		_move_toward(u, _nearest(pool, u))
	var tgt := _nearest_in_range(u, pool)
	if tgt != null:
		_attack(u, tgt)


func _nearest_in_range(u: Unit, pool: Array) -> Unit:
	var in_range := pool.filter(func(f): return f.hp > 0 and _dist(u.pos, f.pos) <= u.range)
	if in_range.is_empty():
		return null
	return _nearest(in_range, u)
```

Tambahkan suite di `tests/test_runner.gd`:
```gdscript
const SUITES := [
	"res://tests/test_smoke.gd",
	"res://tests/test_game_state.gd",
	"res://tests/test_battle_engine.gd",
]
```

Hapus fungsi lama `tick()` lama yang memproses semua unit sekaligus (sudah diganti).

- [ ] **Step 4: Jalankan test, pastikan lulus**

Run:
```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd
```
Expected: semua lulus (`11/11 passed` atau lebih).

- [ ] **Step 5: Commit**

```bash
git add scripts/battle_engine.gd tests/test_battle_engine.gd tests/test_runner.gd
git commit -m "feat: tactical activation engine in BattleEngine"
```

---

### Task 6: BattleEngine — gerak per unit

**Files:**
- Modify: `scripts/battle_engine.gd`
- Modify: `tests/test_battle_engine.gd`

**Interfaces:**
- Produces: `move_points(u: Unit) -> int`, `reachable(u: Unit) -> Array` (berisi `Vector2i`, termasuk posisi awal), `player_move(unit: Unit, to_pos: Vector2i) -> bool`.

- [ ] **Step 1: Tulis test yang gagal**

Tambah di `tests/test_battle_engine.gd`:
```gdscript
func test_move_points_by_type() -> void:
	var e = _engine()
	eq(e.move_points(_unit("blade", "player", Vector2i(0, 0))), 3, "speed=3")
	eq(e.move_points(_unit("sniper", "player", Vector2i(0, 0))), 2, "technique=2")
	eq(e.move_points(_unit("bot", "player", Vector2i(0, 0))), 1, "power=1")


func test_reachable_blocked_by_unit() -> void:
	var e = _engine()
	var u := _unit("bot", "player", Vector2i(0, 0))
	var block := _unit("bot", "player", Vector2i(1, 0))
	e.start_battle([u, block], [_unit("sniper", "enemy", Vector2i(4, 0))])
	var cells: Array = e.reachable(u)
	ok(cells.has(Vector2i(0, 1)), "bisa ke bawah")
	ok(not cells.has(Vector2i(1, 0)), "tidak bisa ke kotak terisi")


func test_player_move() -> void:
	var e = _engine()
	var u := _unit("bot", "player", Vector2i(0, 0))
	e.start_battle([u], [_unit("sniper", "enemy", Vector2i(4, 0))])
	e.tick()
	ok(e.player_move(u, Vector2i(0, 1)), "gerak berhasil")
	eq(u.pos, Vector2i(0, 1), "posisi berubah")
	ok(u.has_moved, "flag gerak")
	ok(not e.player_move(u, Vector2i(0, 2)), "tidak boleh gerak dua kali")
```

- [ ] **Step 2: Jalankan test, pastikan gagal**

Run:
```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd
```
Expected: FAIL — `move_points`/`reachable`/`player_move` belum ada.

- [ ] **Step 3: Implementasi**

Tambah di `scripts/battle_engine.gd`:
```gdscript
func move_points(u: Unit) -> int:
	var t: String = u.card.get("type", "")
	return MOVE_BY_TYPE.get(t, 1)


func reachable(u: Unit) -> Array:
	var max_steps := move_points(u)
	var result := [u.pos]
	var frontier := [u.pos]
	var dist := {u.pos: 0}
	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	while not frontier.is_empty():
		var cur: Vector2i = frontier.pop_front()
		var d: int = dist[cur]
		if d >= max_steps:
			continue
		for dir in dirs:
			var nxt: Vector2i = cur + dir
			if nxt.x < 0 or nxt.x >= COLS or nxt.y < 0 or nxt.y >= ROWS:
				continue
			if cells.has(nxt) and cells[nxt] != u:
				continue
			if dist.has(nxt):
				continue
			dist[nxt] = d + 1
			result.append(nxt)
			frontier.append(nxt)
	return result


func player_move(unit: Unit, to_pos: Vector2i) -> bool:
	if not awaiting_input or unit != get_active_unit():
		return false
	if unit.has_moved or unit.has_acted:
		return false
	if not reachable(unit).has(to_pos):
		return false
	var from := unit.pos
	cells.erase(unit.pos)
	unit.pos = to_pos
	cells[to_pos] = unit
	unit.has_moved = true
	action_performed.emit("%s maju ke (%d,%d)" % [unit.card.name, to_pos.x, to_pos.y])
	unit_moved.emit(unit, from, to_pos)
	return true
```

- [ ] **Step 4: Jalankan test, pastikan lulus**

Run:
```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd
```
Expected: semua lulus.

- [ ] **Step 5: Commit**

```bash
git add scripts/battle_engine.gd tests/test_battle_engine.gd
git commit -m "feat: per-unit movement with type-based range"
```

---

### Task 7: BattleEngine — serang per unit

**Files:**
- Modify: `scripts/battle_engine.gd`
- Modify: `tests/test_battle_engine.gd`

**Interfaces:**
- Produces: `player_attack(unit: Unit, target: Unit) -> bool`; aturan taunt memaksa target; reuse `_attack`, `_type_bonus`, `_apply_ability`, `_taunt_allows`.

- [ ] **Step 1: Tulis test yang gagal**

Tambah di `tests/test_battle_engine.gd`:
```gdscript
func test_player_attack_in_range() -> void:
	var e = _engine()
	var u := _unit("bot", "player", Vector2i(0, 0))       # atk 2, range 1
	var t := _unit("sniper", "enemy", Vector2i(1, 0))     # hp 4
	e.start_battle([u], [t])
	e.tick()
	ok(e.player_attack(u, t), "serang berhasil")
	eq(t.hp, 2, "damage 2")
	ok(u.has_acted, "flag aksi")


func test_attack_out_of_range_fails() -> void:
	var e = _engine()
	var u := _unit("bot", "player", Vector2i(0, 0))
	var t := _unit("sniper", "enemy", Vector2i(4, 0))
	e.start_battle([u], [t])
	e.tick()
	ok(not e.player_attack(u, t), "di luar range gagal")


func test_taunt_forces_target() -> void:
	var e = _engine()
	var u := _unit("sniper", "player", Vector2i(0, 0))    # range 3
	var guard := _unit("guard", "enemy", Vector2i(1, 0))  # taunt
	var other := _unit("bot", "enemy", Vector2i(2, 0))
	e.start_battle([u], [guard, other])
	e.tick()
	ok(not e.player_attack(u, other), "wajib serang taunt")
	ok(e.player_attack(u, guard), "serang taunt boleh")
```

- [ ] **Step 2: Jalankan test, pastikan gagal**

Run:
```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd
```
Expected: FAIL — `player_attack` belum ada.

- [ ] **Step 3: Implementasi**

Tambah di `scripts/battle_engine.gd`:
```gdscript
func player_attack(unit: Unit, target: Unit) -> bool:
	if not awaiting_input or unit != get_active_unit():
		return false
	if unit.has_acted:
		return false
	if target == null or not target.alive or target.hp <= 0 or target.owner == unit.owner:
		return false
	if _dist(unit.pos, target.pos) > unit.range:
		return false
	if not _taunt_allows(unit, target):
		return false
	_attack(unit, target)
	unit.has_acted = true
	return true


func _taunt_allows(u: Unit, target: Unit) -> bool:
	var taunts := enemies_of(u).filter(func(f): return f.ability == "taunt" and _dist(u.pos, f.pos) <= u.range)
	if taunts.is_empty():
		return true
	return target in taunts
```

- [ ] **Step 4: Jalankan test, pastikan lulus**

Run:
```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd
```
Expected: semua lulus.

- [ ] **Step 5: Commit**

```bash
git add scripts/battle_engine.gd tests/test_battle_engine.gd
git commit -m "feat: per-unit attack with taunt enforcement"
```

---

### Task 8: BattleEngine — alur input & akhiri giliran

**Files:**
- Modify: `scripts/battle_engine.gd`
- Modify: `tests/test_battle_engine.gd`

**Interfaces:**
- Produces: `player_end_turn() -> void`; `tick()` melanjutkan ke aktivasi berikutnya setelah input selesai; AI menyerang/bergerak otomatis lalu lanjut.

- [ ] **Step 1: Tulis test yang gagal**

Tambah di `tests/test_battle_engine.gd`:
```gdscript
func test_end_turn_advances() -> void:
	var e = _engine()
	var p1 := _unit("drone", "player", Vector2i(0, 0))   # init 7
	var p2 := _unit("bot", "player", Vector2i(0, 1))     # init 3
	e.start_battle([p1, p2], [_unit("titan", "enemy", Vector2i(4, 0))])
	e.tick()
	eq(e.get_active_unit(), p1, "giliran drone")
	e.player_end_turn()
	ok(not e.awaiting_input, "input selesai")
	ok(not e.get_active_unit() == p1 or e.get_active_unit() == null, "pindah atau null")


func test_ai_takes_action() -> void:
	var e = _engine()
	var p := _unit("bot", "player", Vector2i(0, 0))
	var enemy := _unit("sniper", "enemy", Vector2i(1, 0))  # init 5, akan serang
	e.start_battle([p], [enemy])
	# enemy init 5 > bot init 3, jadi tick pertama = enemy
	e.tick()
	ok(p.hp < p.max_hp or enemy.has_moved or enemy.has_acted, "AI beraksi")
```

- [ ] **Step 2: Jalankan test, pastikan gagal**

Run:
```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd
```
Expected: FAIL — `player_end_turn` belum ada.

- [ ] **Step 3: Implementasi**

Tambah di `scripts/battle_engine.gd`:
```gdscript
func player_end_turn() -> void:
	if not awaiting_input:
		return
	awaiting_input = false
	_finish_unit()
```

- [ ] **Step 4: Jalankan test, pastikan lulus**

Run:
```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd
```
Expected: semua lulus.

- [ ] **Step 5: Commit**

```bash
git add scripts/battle_engine.gd tests/test_battle_engine.gd
git commit -m "feat: player end-turn and AI activation flow"
```

---

### Task 9: BattleEngine — akhir battle & batas ronde

**Files:**
- Modify: `tests/test_battle_engine.gd`

**Interfaces:**
- Consumes: `battle_finished(result)` signal dari Task 5.
- Produces: verifikasi perilaku selesai; tidak ada kode baru bila Task 5 sudah benar.

- [ ] **Step 1: Tulis test yang gagal**

Tambah di `tests/test_battle_engine.gd`:
```gdscript
func test_battle_finishes_when_enemy_dead() -> void:
	var e = _engine()
	var u := _unit("bot", "player", Vector2i(0, 0))
	var t := _unit("drone", "enemy", Vector2i(1, 0))    # hp 3
	var got: Array = []
	e.battle_finished.connect(func(r): got.append(r))
	e.start_battle([u], [t])
	e.tick()
	e.player_attack(u, t)
	e.player_end_turn()
	e.tick()
	eq(got.size(), 1, "battle_finished sekali")
	eq(got[0]["winner"], "player", "pemain menang")


func test_draw_at_max_rounds() -> void:
	var e = _engine()
	var u := _unit("titan", "player", Vector2i(0, 0))
	var t := _unit("titan", "enemy", Vector2i(4, 0))
	var got: Array = []
	e.battle_finished.connect(func(r): got.append(r))
	e.start_battle([u], [t])
	e.round_count = e.MAX_ROUNDS
	e.tick()
	# berjalan sampai ronde habis (kedua unit gerak, tidak saling serang cepat)
	for i in range(200):
		if not e.running:
			break
		if e.awaiting_input:
			e.player_end_turn()
		e.tick()
	eq(got.size(), 1, "battle_finished dipanggil")
	eq(got[0]["winner"], "draw", "seri karena batas ronde")
```

- [ ] **Step 2: Jalankan test, pastikan gagal**

Run:
```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd
```
Expected: FAIL atau error bila logika selesai belum benar.

- [ ] **Step 3: Perbaiki bila perlu**

Bila test gagal, periksa `_check_end()` dan `_new_round()` di Task 5. Pastikan `MAX_ROUNDS` dicek di `_new_round()` dan `_check_end()` dipanggil di awal `tick()`.

- [ ] **Step 4: Jalankan test, pastikan lulus**

Run:
```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd
```
Expected: semua lulus.

- [ ] **Step 5: Commit**

```bash
git add tests/test_battle_engine.gd scripts/battle_engine.gd
git commit -m "test: battle finish and round limit"
```

---

### Task 10: BoardManager — grid penempatan 4×4

**Files:**
- Create: `scripts/board.gd`
- Create: `tests/test_board.gd`
- Modify: `tests/test_runner.gd`

**Interfaces:**
- Produces: `signal board_updated(units: Array)`; `place_unit(card_id: String, pos: Vector2i) -> bool`, `move_unit(from_pos: Vector2i, to_pos: Vector2i) -> bool`, `remove_unit(pos: Vector2i) -> bool`, `get_units() -> Array`, `clear() -> void`; field `grid: Dictionary`; `const GRID := 4`.

- [ ] **Step 1: Tulis test yang gagal**

`tests/test_board.gd`:
```gdscript
extends "res://tests/test_base.gd"

const BoardScript := preload("res://scripts/board.gd")


func _board():
	return BoardScript.new()


func test_place_and_get() -> void:
	var b = _board()
	ok(b.place_unit("bot", Vector2i(0, 0)), "taruh berhasil")
	eq(b.get_units().size(), 1, "satu unit")


func test_place_out_of_bounds() -> void:
	var b = _board()
	ok(not b.place_unit("bot", Vector2i(4, 0)), "x di luar 4x4")
	ok(not b.place_unit("bot", Vector2i(0, 4)), "y di luar 4x4")


func test_no_double_place() -> void:
	var b = _board()
	b.place_unit("bot", Vector2i(0, 0))
	ok(not b.place_unit("drone", Vector2i(0, 0)), "kotak terisi")


func test_move_and_remove() -> void:
	var b = _board()
	b.place_unit("bot", Vector2i(0, 0))
	ok(b.move_unit(Vector2i(0, 0), Vector2i(1, 1)), "pindah berhasil")
	ok(b.grid.has(Vector2i(1, 1)), "ada di posisi baru")
	ok(not b.grid.has(Vector2i(0, 0)), "kosong di posisi lama")
	ok(b.remove_unit(Vector2i(1, 1)), "buang berhasil")
	eq(b.get_units().size(), 0, "papan kosong")
```

- [ ] **Step 2: Jalankan test, pastikan gagal**

Run:
```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd
```
Expected: FAIL — `scripts/board.gd` belum ada.

- [ ] **Step 3: Implementasi**

`scripts/board.gd`:
```gdscript
extends Node

signal board_updated(units: Array)

const GRID := 4

var grid: Dictionary = {}


func place_unit(card_id: String, pos: Vector2i) -> bool:
	if not _inside(pos) or grid.has(pos):
		return false
	var u := Unit.new(CardData.get_card(card_id), "player", 1)
	u.pos = Vector2i(pos.x, pos.y)
	grid[pos] = u
	board_updated.emit(get_units())
	return true


func move_unit(from_pos: Vector2i, to_pos: Vector2i) -> bool:
	if not grid.has(from_pos) or not _inside(to_pos):
		return false
	if from_pos == to_pos or grid.has(to_pos):
		return false
	var u: Unit = grid[from_pos]
	grid.erase(from_pos)
	u.pos = Vector2i(to_pos.x, to_pos.y)
	grid[to_pos] = u
	board_updated.emit(get_units())
	return true


func remove_unit(pos: Vector2i) -> bool:
	if not grid.has(pos):
		return false
	grid.erase(pos)
	board_updated.emit(get_units())
	return true


func get_units() -> Array:
	return grid.values()


func clear() -> void:
	grid.clear()
	board_updated.emit(get_units())


func _inside(pos: Vector2i) -> bool:
	return pos.x >= 0 and pos.x < GRID and pos.y >= 0 and pos.y < GRID
```

Catatan: `BattleEngine.player_pos(x, y)` = `Vector2i(x, y)` (identitas), jadi BoardManager memakai koordinat langsung agar tidak bergantung pada autoload saat test headless.

Catatan: test memakai `b.grid.has(...)` langsung; itu field publik, tidak masalah untuk test unit.

Tambah suite:
```gdscript
const SUITES := [
	"res://tests/test_smoke.gd",
	"res://tests/test_game_state.gd",
	"res://tests/test_battle_engine.gd",
	"res://tests/test_board.gd",
]
```

- [ ] **Step 4: Jalankan test, pastikan lulus**

Run:
```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd
```
Expected: semua lulus.

- [ ] **Step 5: Commit**

```bash
git add scripts/board.gd tests/test_board.gd tests/test_runner.gd
git commit -m "feat: BoardManager 4x4 placement"
```

---

### Task 11: ShopManager — draft, beli, reroll, upgrade

**Files:**
- Create: `scripts/shop.gd`
- Create: `tests/test_shop.gd`
- Modify: `tests/test_runner.gd`

**Interfaces:**
- Consumes: `GameState.spend_coin(n)`, `GameState.add_coin(n)`, `GameState.hand`, `GameState.REROLL_COST`; `CardData`.
- Produces: `signal shop_updated(offers: Array)`, `signal purchase_failed(reason: String)`; field `offers: Array`, `game_state`; `roll_shop() -> void`, `buy_card(card_id: String) -> bool`, `reroll() -> bool`; `const SLOT_COUNT := 5`.

- [ ] **Step 1: Tulis test yang gagal**

`tests/test_shop.gd`:
```gdscript
extends "res://tests/test_base.gd"

const ShopScript := preload("res://scripts/shop.gd")
const GameStateScript := preload("res://scripts/game_state.gd")


func _shop():
	var s = ShopScript.new()
	s.game_state = GameStateScript.new()
	return s


func test_roll_gives_five() -> void:
	var s = _shop()
	s.roll_shop()
	eq(s.offers.size(), 5, "5 slot")


func test_buy_spends_coin() -> void:
	var s = _shop()
	s.roll_shop()
	var card: Dictionary = s.offers[0]
	var before: int = s.game_state.coins
	ok(s.buy_card(card.id), "beli berhasil")
	eq(s.game_state.coins, before - card.cost, "koin berkurang")
	eq(s.game_state.hand.size(), 1, "masuk hand")


func test_buy_without_coin_fails() -> void:
	var s = _shop()
	s.game_state.coins = 0
	s.roll_shop()
	var card: Dictionary = s.offers[0]
	ok(not s.buy_card(card.id), "beli gagal")
	eq(s.game_state.hand.size(), 0, "hand kosong")


func test_reroll_costs_one() -> void:
	var s = _shop()
	s.roll_shop()
	var before: int = s.game_state.coins
	ok(s.reroll(), "reroll berhasil")
	eq(s.game_state.coins, before - 1, "biaya 1 koin")


func test_upgrade_three_same() -> void:
	var s = _shop()
	s.game_state.coins = 100
	s.game_state.hand = [
		Unit.new(CardData.get_card("bot"), "player", 1),
		Unit.new(CardData.get_card("bot"), "player", 1),
	]
	s.offers = [CardData.get_card("bot")]
	ok(s.buy_card("bot"), "beli kartu ketiga")
	eq(s.game_state.hand.size(), 1, "tiga jadi satu")
	eq(s.game_state.hand[0].level, 2, "naik level 2")
```

- [ ] **Step 2: Jalankan test, pastikan gagal**

Run:
```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd
```
Expected: FAIL — `scripts/shop.gd` belum ada.

- [ ] **Step 3: Implementasi**

`scripts/shop.gd`:
```gdscript
extends Node

signal shop_updated(offers: Array)
signal purchase_failed(reason: String)

const SLOT_COUNT := 5

var offers: Array = []
var game_state


func _ready() -> void:
	if game_state == null:
		game_state = GameState


func roll_shop() -> void:
	offers.clear()
	var pool := CardData.pool_by_tier([1, 2, 3])
	for i in range(SLOT_COUNT):
		offers.append(CardData.random_card(pool))
	shop_updated.emit(offers)


func buy_card(card_id: String) -> bool:
	var card := _take_offer(card_id)
	if card.is_empty():
		purchase_failed.emit("kartu tidak ada")
		return false
	if not game_state.spend_coin(card.cost):
		purchase_failed.emit("koin kurang")
		return false
	game_state.hand.append(Unit.new(card, "player", 1))
	_try_upgrade(card.id)
	shop_updated.emit(offers)
	return true


func reroll() -> bool:
	if not game_state.spend_coin(game_state.REROLL_COST):
		purchase_failed.emit("koin kurang")
		return false
	roll_shop()
	return true


func _take_offer(card_id: String) -> Dictionary:
	for i in range(offers.size()):
		if offers[i].id == card_id:
			return offers.pop_at(i)
	return {}


func _try_upgrade(id: String) -> void:
	var same := game_state.hand.filter(func(u): return u.card.id == id)
	if same.size() < 3:
		return
	var level: int = same[0].level
	if level >= 3:
		return
	var merged := Unit.new(CardData.get_card(id), "player", level + 1)
	game_state.hand = game_state.hand.filter(func(u): return u.card.id != id)
	game_state.hand.append(merged)
```

Catatan: `_try_upgrade` menggabungkan seluruh grup `id` yang sama; cukup untuk aturan 3→lv2, 3 lv2→lv3.

Tambah suite:
```gdscript
const SUITES := [
	"res://tests/test_smoke.gd",
	"res://tests/test_game_state.gd",
	"res://tests/test_battle_engine.gd",
	"res://tests/test_board.gd",
	"res://tests/test_shop.gd",
]
```

- [ ] **Step 4: Jalankan test, pastikan lulus**

Run:
```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd
```
Expected: semua lulus.

- [ ] **Step 5: Commit**

```bash
git add scripts/shop.gd tests/test_shop.gd tests/test_runner.gd
git commit -m "feat: ShopManager draft, buy, reroll, upgrade"
```

---

### Task 12: Daftarkan autoload di project.godot

**Files:**
- Modify: `project.godot`

**Interfaces:**
- Consumes: keempat script dari task sebelumnya.
- Produces: autoload `GameState`, `BattleEngine`, `BoardManager`, `ShopManager` tersedia global.

- [ ] **Step 1: Tulis test yang gagal (verifikasi script ada & vald) **

Tidak ada test unit; verifikasi lewat editor headless.

- [ ] **Step 2: Jalankan verifikasi, pastikan gagal**

Run:
```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" --quit
```
Expected: berjalan tanpa error parse (belum ada autoload).

- [ ] **Step 3: Implementasi**

Ganti blok `[autoload]` di `project.godot` menjadi:
```
[autoload]

GameState="*res://scripts/game_state.gd"
BattleEngine="*res://scripts/battle_engine.gd"
BoardManager="*res://scripts/board.gd"
ShopManager="*res://scripts/shop.gd"
```

- [ ] **Step 4: Verifikasi**

Run:
```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" --quit
```
Expected: tanpa error, tidak ada peringatan "class name conflicts".

- [ ] **Step 5: Commit**

```bash
git add project.godot
git commit -m "chore: register GameState/BoardManager/ShopManager autoloads"
```

---

## Self-Review

**Spec coverage:**
- §3.1 alur fase → GameState (Task 2–3) + Plan B UI.
- §3.2 giliran interleaved → Task 5.
- §3.3 aksi gerak-lalu-serang, move dari type → Task 6.
- §3.4 serangan + ability + taunt → Task 7 (ability reuse `_apply_ability`).
- §3.5 selesai/draw → Task 9.
- §4.1 autoload → Task 12.
- §4.2 BattleEngine tactis → Task 5–9.
- §4.3 GameState → Task 2–3.
- §4.4 BoardManager → Task 10.
- §4.5 ShopManager → Task 11.
- §4.6 signals → dibuat di masing-masing task.
- §5 alur input UI → Plan B.
- §6 Unit field runtime → Task 4.
- §8 urutan implementasi → urutan task.
- §9 acceptance → sebagian di Plan A (logika), sisanya Plan B.

**Placeholder scan:** tidak ada TBD/TODO. Semua step berisi kode/perintah konkret.

**Type consistency:** `player_move`/`player_attack`/`player_end_turn`/`get_active_unit`/`move_points`/`reachable` konsisten. `_finish_unit()` tanpa argumen setelah Task 5. `apply_reward(winner)` di GameState vs `_finish(winner)` di engine — berbeda kelas, tidak bentrok. BoardManager memakai posisi (bukan `unit_id`) — penyimpangan sadar dari spec §4.4; spec perlu diperbarui.

## Catatan deviasi spec

- Spec §4.4 menulis `move_unit(unit_id, pos)`; plan memakai `move_unit(from_pos, to_pos)` karena `Unit` tidak punya field `id` dan posisi adalah kunci alami grid. Spec akan diperbarui saat Plan B.
- Plan B (UI + integrasi) menyusul sebagai dokumen terpisah.

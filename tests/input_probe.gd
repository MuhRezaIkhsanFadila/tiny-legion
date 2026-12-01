extends SceneTree

# Windowed regression harness. This owns the async Input.parse_input_event path
# because tests/test_runner.gd invokes RefCounted suites synchronously.
var game: Node
var failures := 0

func _init() -> void:
	call_deferred("_run")

func _expect(condition: bool, message: String) -> void:
	if condition:
		print("PASS ", message)
	else:
		failures += 1
		printerr("FAIL ", message)

func _wait_frames(count: int = 2) -> void:
	for _index in range(count):
		await process_frame

func _control(id: String) -> Control:
	if game == null or game.screen == null:
		return null
	return game.screen.find_child(id, true, false) as Control

func _click(id: String) -> bool:
	var control := _control(id)
	if control == null:
		_expect(false, "%s exists for mouse click" % id)
		return false
	var center: Vector2 = control.get_global_rect().get_center()
	var is_button := control is BaseButton
	var fired := [0]
	if is_button:
		# Proves the event reached the control, not just that the phase happened
		# to change for another reason. Never touch `control` after this point:
		# a successful click frees it with the rebuilt screen.
		control.pressed.connect(func(): fired[0] += 1, CONNECT_ONE_SHOT)
	for is_pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = is_pressed
		event.position = center
		event.global_position = center
		Input.parse_input_event(event)
		# Deferred UI callbacks rebuild the screen; cached Controls die after a
		# successful click, so every click reacquires its node by name.
		await _wait_frames(2)
	_expect(not is_button or fired[0] > 0, "%s press/release fires pressed" % id)
	return true

func _shop_is_attached() -> bool:
	# Node.name may be auto-suffixed while a queue_free()d screen is still a child.
	return game.screen != null and game.screen.is_inside_tree() and game.screen.find_child("CommandRail", true, false) != null

func _hover_without_rebuild(id: String) -> void:
	var control := _control(id)
	if control == null:
		_expect(false, "%s exists for mouse hover" % id)
		return
	var deck_id: int = game.screen.get_instance_id()
	var target_id: int = control.get_instance_id()
	var center: Vector2 = control.get_global_rect().get_center()
	var entered := [0]
	control.mouse_entered.connect(func(): entered[0] += 1, CONNECT_ONE_SHOT)
	# Leave any previous target first; otherwise an already-hovered control
	# could make an undelivered/no-op motion look like a passing regression.
	for position in [Vector2(4, 4), center]:
		var event := InputEventMouseMotion.new()
		event.position = position
		event.global_position = position
		Input.parse_input_event(event)
		await _wait_frames(2)
	_expect(entered[0] > 0, "%s actually receives mouse_entered from motion" % id)
	_expect(_shop_is_attached(), "%s hover leaves the shop screen attached" % id)
	_expect(game.screen.get_instance_id() == deck_id, "BUG-DUEL-01: %s hover does not rebuild the shop screen" % id)
	var current := _control(id)
	_expect(current != null and current.get_instance_id() == target_id, "%s hover preserves the target card" % id)

func _run() -> void:
	if "--sync-only" in OS.get_cmdline_user_args():
		_run_sync_suite()
		return
	if DisplayServer.get_name() == "headless":
		printerr("REFUSED: headless hit-testing is not representative. Run windowed, or add --sync-only.")
		quit(2)
		return
	game = load("res://main.tscn").instantiate()
	game.save_path = "user://tests/input-probe-%d.json" % Time.get_ticks_usec()
	game.test_seed = 1103
	game.test_shop_offer_ids.assign(["guard", "blade", "artillery", "drone", "bot"])
	root.add_child(game)
	await _wait_frames(2)

	_expect(_control("NewGameButton") != null, "menu NewGameButton attached")
	var menu_id: int = game.screen.get_instance_id()
	await _click("NewGameButton")
	_expect(game.phase == &"shop", "real NewGameButton click enters shop")
	_expect(_shop_is_attached(), "shop screen is attached after the click")
	_expect(game.screen.get_instance_id() != menu_id, "shop replaces the menu screen")

	await _hover_without_rebuild("OfferCard0")
	# Populate a lineup slot so hover covers both recruitment and lineup cards.
	var starter_uid: String = game.run_state.collection[0].uid
	await _click("DeckToggle%s" % starter_uid)
	_expect(game.run_state.deck.size() == 1, "lineup click places the starter unit")
	# The card's full-size transparent button owns hit-testing inside LineupSlot0.
	# Hover it rather than the PanelContainer behind it.
	await _hover_without_rebuild("DeckToggle%s" % starter_uid)

	# Prices rotate through stable fixture offers so merges and unrelated random
	# catalogue changes cannot obscure input dispatch failures. All four purchases
	# still use BuyButton0 mouse events; no direct purchase fallback exists.
	var purchase_ids := ["drone", "bot", "sniper", "blade"]
	game.run_state.coins = 40
	for index in purchase_ids.size():
		game.shop_offers[0] = game._offer_for_card(purchase_ids[index])
		game.show_shop()
		await _wait_frames(2)
		var before_coins: int = game.run_state.coins
		var before_count: int = game.run_state.collection.size()
		var price: int = int(game.shop_offers[0].cost)
		await _click("BuyButton0")
		_expect(game.run_state.coins == before_coins - price, "purchase %d deducts the %d coin card price" % [index + 1, price])
		_expect(game.run_state.collection.size() == before_count + 1, "purchase %d adds the fixture card" % (index + 1))
		_expect(_shop_is_attached(), "shop still attached after purchase %d" % (index + 1))

	for _slot in range(5):
		if game.run_state.deck.size() == 5:
			break
		var uid := ""
		for item in game.run_state.collection:
			if item.uid not in game.run_state.deck:
				uid = item.uid
				break
		if uid.is_empty():
			_expect(false, "bench supplies a unit for lineup")
			break
		await _click("DeckToggle%s" % uid)
	_expect(game.run_state.deck.size() == 5, "five units are placed through real clicks")
	var launch := _control("StartMission")
	_expect(launch != null and not launch.disabled, "StartMission enables at five units")
	await _click("StartMission")
	_expect(game.phase == &"briefing", "real StartMission click enters briefing")
	await _cleanup(0 if failures == 0 else 1)

func _cleanup(exit_code: int) -> void:
	if game != null:
		game.queue_free()
		await _wait_frames(2)
	print("INPUT PROBE %s" % ("PASS" if failures == 0 else "FAIL (%d)" % failures))
	quit(exit_code)

# --- synchronous suite runner (no window, no Input.parse_input_event) ---------
# tests/test_runner.gd calls suites synchronously, so the input-flow suite must
# stay synchronous. This mode executes it before the parent registers it.

var sync_run := 0
var sync_failed := 0

func record_assertion(condition: bool, message: String) -> void:
	sync_run += 1
	if not condition:
		sync_failed += 1
		printerr("  FAIL: ", message)

func _run_sync_suite() -> void:
	var script = load("res://tests/test_input_flow.gd")
	if script == null:
		printerr("FAIL: cannot load tests/test_input_flow.gd")
		quit(1)
		return
	var tests_run := 0
	var tests_failed := 0
	var suite = script.new()
	suite.runner = self
	for method in suite.get_method_list():
		var method_name: String = method.name
		if not method_name.begins_with("test_"):
			continue
		var before_assertions := sync_run
		var before_failures := sync_failed
		suite.call(method_name)
		tests_run += 1
		if sync_run == before_assertions:
			tests_failed += 1
			printerr("  test_input_flow::%s ran no assertion" % method_name)
			print("FAIL test_input_flow::", method_name)
		elif sync_failed == before_failures:
			print("PASS test_input_flow::", method_name)
		else:
			tests_failed += 1
			print("FAIL test_input_flow::", method_name)
	print("SYNC SUITE %d/%d tests, %d assertions" % [tests_run - tests_failed, tests_run, sync_run])
	quit(0 if tests_run > 0 and tests_failed == 0 else 1)

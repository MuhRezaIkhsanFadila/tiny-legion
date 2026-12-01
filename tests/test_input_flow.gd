extends "res://tests/test_base.gd"

# Runner suite.call() is synchronous: these tests must NOT await frames.
# Handler regression checks are not proof of hit-testing. Run input_probe.gd
# windowed for Input.parse_input_event coverage, or --headless -- --sync-only
# to execute this suite before it is registered in test_runner.gd.

func _fixture(duel: bool = false) -> Dictionary:
	var directory := make_temp_dir("input-flow")
	var game = load("res://main.tscn").instantiate()
	game.save_path = directory.path_join("run.json")
	game.test_seed = 1103
	game.start_new_game()
	if duel:
		game.add_test_cards_and_fill_deck()
		game.start_mission()
		game.show_duel()
	return {"game": game, "directory": directory}

func _dispose(fixture: Dictionary) -> void:
	fixture.game.free()
	remove_tree(fixture.directory)

func test_duel_hover_handlers_preserve_screen_and_card_instances() -> void:
	var fixture := _fixture(true)
	var game = fixture.game
	var uid: String = game.run_state.deck[0]
	var card = game.card_view_for_uid(uid)
	if not check(card != null, "duel hover target exists"):
		_dispose(fixture)
		return
	var screen_id: int = game.screen.get_instance_id()
	var card_id: int = card.get_instance_id()
	card.mouse_entered.emit()
	eq(game.hovered_uid, uid, "enter handler reached controller")
	eq(game.screen.get_instance_id(), screen_id, "BUG-DUEL-01: enter does not rebuild screen")
	var current = game.card_view_for_uid(uid)
	if check(current != null, "card remains after enter"):
		eq(current.get_instance_id(), card_id, "enter updates existing card")
		check(current.find_child("Prediction", true, false) != null, "hover reveals prediction")
		current.mouse_exited.emit()
		eq(game.hovered_uid, "", "exit clears hover state")
		eq(game.screen.get_instance_id(), screen_id, "exit does not rebuild screen")
		current = game.card_view_for_uid(uid)
		if check(current != null, "card remains after exit"):
			eq(current.get_instance_id(), card_id, "exit updates existing card")
			# configure() queue_free()s old content. Without a frame pump, the
			# retired Prediction still exists under a queued ancestor. Inspect
			# the newest content column, not find_child() across retired columns.
			var content = current.get_child(current.get_child_count() - 1)
			check(content.find_child("Prediction", true, false) == null, "new content hides prediction after exit")
	_dispose(fixture)

func test_duel_gui_input_handler_preserves_instances_and_enables_confirm() -> void:
	var fixture := _fixture(true)
	var game = fixture.game
	var uid: String = game.run_state.deck[0]
	var card = game.card_view_for_uid(uid)
	if not check(card != null, "duel click target exists"):
		_dispose(fixture)
		return
	var screen_id: int = game.screen.get_instance_id()
	var card_id: int = card.get_instance_id()
	# Direct handler seam only, deliberately not labelled a real mouse click.
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	card.gui_input.emit(event)
	eq(game.selected_uid, uid, "gui_input handler selects the card")
	eq(game.screen.get_instance_id(), screen_id, "BUG-DUEL-01: selection does not rebuild screen")
	var current = game.card_view_for_uid(uid)
	if check(current != null, "card remains after selection"):
		eq(current.get_instance_id(), card_id, "selection updates existing card")
		check(current.get_meta("selected", false), "selected visual state is updated")
	var confirm = game.screen.find_child("ConfirmDuel", true, false)
	if check(confirm != null, "confirmation remains attached to screen"):
		check(not confirm.disabled, "selection enables confirmation")
	_dispose(fixture)

func test_command_deck_hover_signals_preserve_screen_instance() -> void:
	var fixture := _fixture()
	var game = fixture.game
	# Populate one formation slot to cover both recruitment and lineup hover.
	game._select_command_unit(game.run_state.collection[0].uid)
	var screen_id: int = game.screen.get_instance_id()
	# Godot auto-renames a replacement while the queued old screen still exists.
	eq(game.screen.get_script().resource_path, "res://scripts/command_deck_view.gd", "shop screen is a CommandDeck view")
	for node_name in ["OfferCard0", "LineupSlot0"]:
		var target = game.screen.find_child(node_name, true, false)
		if not check(target != null, "%s hover target exists" % node_name):
			continue
		var target_id: int = target.get_instance_id()
		# Signal seam only; no claim that an OS/window hit-test was exercised.
		target.mouse_entered.emit()
		eq(game.screen.get_instance_id(), screen_id, "%s enter preserves CommandDeck" % node_name)
		var current = game.screen.find_child(node_name, true, false)
		if check(current != null, "%s remains after hover" % node_name):
			eq(current.get_instance_id(), target_id, "%s is not replaced on hover" % node_name)
			current.mouse_exited.emit()
			eq(game.screen.get_instance_id(), screen_id, "%s exit preserves CommandDeck" % node_name)
	_dispose(fixture)

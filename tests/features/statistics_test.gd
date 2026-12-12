extends SceneTree

const FIXTURE = preload("res://tests/support/game_fixture.gd")
var failures: int = 0


func _initialize() -> void:
	call_deferred("run_checks")


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func click(button: Button) -> void:
	var point := button.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = point
	root.push_input(motion, true)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.pressed = down
		root.push_input(event, true)
		await process_frame


func press_escape() -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_ESCAPE
	event.pressed = true
	root.push_input(event, true)
	await process_frame


func run_checks() -> void:
	root.content_scale_size = Vector2i.ZERO
	root.size = Vector2i(1280, 720)
	var game = FIXTURE.create_game(root)
	await process_frame
	game.pause_menu.set_open(true)
	var entry: Button = game.pause_menu.statistics_button
	await click(entry)
	var screen = game.pause_menu.statistics
	check(is_instance_valid(screen) and screen.is_visible_in_tree() and paused,
		"Clicking statistics opens the records and keeps the game paused")
	if not is_instance_valid(screen):
		quit(1)
		return
	var played: float = game.session.stats.play_seconds
	await create_timer(0.06).timeout
	check(game.session.stats.play_seconds == played, "Statistics cannot advance play time")
	await click(screen.tabs[1])
	for filter: OptionButton in screen.body.find_children("*", "OptionButton", true, false):
		check(filter.disabled, "No-record filters cannot offer nonexistent records")
	await press_escape()
	check(paused and not screen.visible and entry.has_focus(),
		"Escape from statistics returns to pause with entry focus")
	game.pause_menu.set_open(false)

	game.session.money = 200
	game.session.purchase()
	game.session.stats.partial = true
	game.pause_menu.set_open(true)
	await click(entry)
	await click(screen.tabs[1])
	var products: GridContainer = screen.body.get_node("Catalog")
	var pictures := products.find_children("*", "TextureRect", true, false)
	check(pictures.size() == game.session.DRINK_DATA.size(), "All product pictures are present")
	for i in pictures.size():
		check(pictures[i].texture.resource_path == game.session.DRINK_DATA[i].asset,
			"Each product uses its catalog artwork")
	var filters: Array[Node] = screen.body.find_children("*", "OptionButton", true, false)
	check(filters.size() == 2 and not filters[0].disabled and not filters[1].disabled,
		"Stage and category filters are available after a purchase")
	await click(screen.tabs[2])
	var exact_price_visible := false
	for label: Label in screen.body.find_children("*", "Label", true, false):
		if label.tooltip_text == "100 Gold":
			exact_price_visible = true
	check(exact_price_visible, "The paid purchase appears under gold spent at its exact price")
	await click(screen.criteria_button)
	var explanation: Label = screen.get_node("Canvas/Info/Text")
	check(explanation.is_visible_in_tree() and explanation.text.contains("이전 저장"),
		"Older saves explain the start of the recording period")
	await press_escape()
	check(paused and screen.is_visible_in_tree() and screen.criteria_button.has_focus(),
		"Escape in the explanation returns to statistics")
	await press_escape()
	check(paused and entry.has_focus(), "Records return focus to the pause entry")
	game.pause_menu.set_open(false)
	game.session.purchase_count = 104
	game.session.ramen_purchases = 11
	game.session.stats.spent_products = 1500
	game.session.stats.spent_ramen = 1200
	game.session.water_count = 1
	game.session.green_tea_count = 1
	game.session.ion_count = 1
	for i in range(3, 15):
		game.session.extra_counts[i] = 1
	for i in 6:
		game.session.ramen_counts[game.session.RAMEN.DATA[i][0]] = 1
	game.pause_menu.set_open(true)
	await click(entry)
	var summary: Array[String] = []
	for label: Label in screen.body.find_children("*", "Label", true, false):
		summary.append(label.text)
	check("115" in summary and "21종" in summary, "Both stages count toward purchases and species")
	await click(screen.tabs[1])
	var prices: Array[String] = []
	for label: Label in screen.body.find_children("*", "Label", true, false):
		prices.append(label.tooltip_text)
	check("300 Gold" in prices and "1,200 Gold" in prices, "Machine spending is separated")
	filters = screen.body.find_children("*", "OptionButton", true, false)
	filters[0].item_selected.emit(2)
	check(not screen.body.has_node("Catalog") and screen.body.has_node("RamenCatalog"),
		"Parking filter shows only ramen")
	filters = screen.body.find_children("*", "OptionButton", true, false)
	filters[1].item_selected.emit(1)
	check(screen.body.has_node("Catalog") and not screen.body.has_node("RamenCatalog"),
		"Drink category restores the beverage catalog")
	game.session.ramen_counts["gold_ramen"] = 1
	game.session.campaign.issues = 2
	game.session.campaign.taste = 3
	game.session.campaign.tickets = 3
	game.session.stage_items = {"river": {40: 1, 2: 1}, "market": {2: 1}}
	game.session.stage_spent = {"river": 3600, "market": 3800}
	game.session.stage_buys = {"river": 2, "market": 1}
	game.session.stats.spent_products += 7400
	await click(screen.tabs[0])
	summary.clear()
	for label: Label in screen.body.find_children("*", "Label", true, false):
		summary.append(label.text)
	check("118" in summary and "23종" in summary, "Repeat items across places count once")
	await click(screen.tabs[1])
	screen._filter_products(0, false)
	prices.clear()
	for label: Label in screen.body.find_children("*", "Label", true, false):
		prices.append(label.tooltip_text)
	check("300 Gold" in prices and "3,600 Gold" in prices, "Local costs stay out of alley totals")
	screen._filter_products(6, true)
	screen._filter_products(4, false)
	check(screen.body.get_node("river").get_child_count() == 4, "Only river pizzas match")
	var slices: Array[Node] = screen.body.get_node("river").find_children(
		"*", "TextureRect", true, false
	)
	var river_slice: AtlasTexture = game.session.STAGES.texture(2, "river")
	var shown: AtlasTexture = slices[0].texture
	check(shown.atlas == river_slice.atlas and shown.region == river_slice.region,
		"Filtered pizza artwork follows the selected location")
	screen._filter_products(2, false)
	check(screen.body.get_node("river").get_child_count() == 2, "Only river ramen match")
	game.pause_menu.set_open(false)
	game.queue_free()
	await process_frame
	print("Statistics checks: %d failures" % failures)
	quit(1 if failures else 0)

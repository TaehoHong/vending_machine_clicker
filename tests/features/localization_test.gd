extends SceneTree

const STAGES = preload("res://src/data/stage_catalog.gd")
const MENU = preload("res://src/features/main_menu/main_menu.tscn")
const DRINKS = preload("res://src/features/drinks/drink_screen.tscn")
const DATA = preload("res://src/data/drink_catalog.gd").DATA

func _initialize() -> void:
	call_deferred("run_checks")
	create_timer(10).timeout.connect(func() -> void: quit(1))

func run_checks() -> void:
	var menu = MENU.instantiate()
	var drinks = DRINKS.instantiate()
	root.add_child(menu)
	root.add_child(drinks)
	var hud = preload("res://src/features/quests/hud_design.tscn").instantiate()
	var session = preload("res://src/game/game_session.gd").new()
	session.tutorial_step = session.QUESTS.TUTORIAL.size()
	session.extra_counts[9] = 1
	root.add_child(hud)
	hud.setup(session)
	hud.set_purchase_bonus("보리차", 5)
	var bonus_messages := {
		"ko": "보리차 · 발견 골드 +5 · 다시 수색",
		"en": "Barley Tea: +5 gold · Search again",
		"ja": "麦茶：探索ゴールド+5 · もう一度探す",
		"zh_CN": "大麦茶：搜寻金币+5 · 再搜一次",
		"zh_TW": "麥茶：搜尋金幣+5 · 再找一次",
	}
	var unlocked: Array[int] = []
	for locale: String in ["ko", "en", "ja", "zh_CN", "zh_TW"]:
		TranslationServer.set_locale(locale)
		await process_frame
		hud.refresh()
		assert(hud.goal.text == bonus_messages[locale], "Bonus hint: " + locale)
		var font: Font = hud.goal.get_theme_font("font")
		var font_size: int = hud.goal.get_theme_font_size("font_size")
		var text_width := font.get_string_size(hud.goal.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		assert(text_width <= hud.goal.size.x, "The full search reward and action must fit on the HUD")
		var expected: String = {
			"ko": "새 게임", "en": "New Game", "ja": "はじめから",
			"zh_CN": "新游戏", "zh_TW": "新遊戲",
		}[locale]
		assert(menu.new_game_button.tr(menu.new_game_button.text) == expected,
			"The active language must change the visible title menu")
		drinks.update_state(2, unlocked)
		drinks.select_drink(2)
		assert(drinks.detail_status.text == drinks.tr("빈캔이 %d개 부족합니다") % 3)
		if locale != "ko":
			assert(not drinks.detail_status.text.contains("빈캔"))
			for key: String in STAGES.NAMES + STAGES.ITEMS + STAGES.EXTRA_NAMES:
				assert(drinks.tr(key) != key, "%s: %s" % [locale, key])
			for item: Array in session.RAMEN.DATA:
				for key: String in [item[1], item[2]]:
					assert(drinks.tr(key) != key, "%s: %s" % [locale, key])
			for data: Dictionary in DATA:
				for field: String in ["name", "description"]:
					assert(drinks.tr(data[field]) != data[field], "%s: %s" % [locale, data[field]])
	# 이동만으로 결제되지 않고, 현재 언어의 해금 버튼을 따로 눌러야 한다.
	drinks.update_state(5, unlocked)
	drinks.dismiss_details()
	var purchases: Array[int] = []
	drinks.unlock_requested.connect(func(index: int) -> void: purchases.append(index))
	drinks.products[2].grab_focus()
	assert(drinks.selected_index == -1 and purchases.is_empty())
	await _press_key(KEY_ENTER)
	assert(drinks.selected_index == 2 and purchases.is_empty())
	await _press_key(KEY_TAB)
	assert(drinks.get_unlock_button(2).has_focus() and purchases.is_empty())
	await _press_key(KEY_ENTER)
	assert(purchases == [2])
	print("Five languages cover menu actions, product names, drink/ramen effects and costs.")
	quit()


func _press_key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		root.push_input(event, true)
		await process_frame

extends "res://src/features/play/stage_view.gd"

const RAMEN = preload("res://src/data/ramen_catalog.gd")
const BACKGROUND = preload("res://assets/parking/background.png")
const MACHINE_RECT := Rect2(427, 119, 295, 418)

var _cups: Array[TextureRect] = shelf


func _ready() -> void:
	setup(session)
	cabinet.texture = preload("res://assets/parking/machine.png")
	cabinet.position = MACHINE_RECT.position
	cabinet.size = MACHINE_RECT.size
	_layout_shelf(Rect2(38, 94, 172, 171), RAMEN.ORDER)
	for slot in _cups.size():
		_cups[slot].texture = RAMEN.texture(RAMEN.ORDER[slot])


func refresh() -> void:
	rebuild()

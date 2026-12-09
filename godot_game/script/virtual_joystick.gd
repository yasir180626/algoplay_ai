extends Control

@export var max_distance: float = 65.0

@onready var base: Control = $Base
@onready var knob: Control = $Knob

var output: Vector2 = Vector2.ZERO
var touch_index: int = -1

func _ready() -> void:
	_reset_knob()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and touch_index == -1:
			touch_index = event.index
			_update_knob(event.position)
		elif not event.pressed and event.index == touch_index:
			touch_index = -1
			_reset_knob()
			
	elif event is InputEventScreenDrag and event.index == touch_index:
		_update_knob(event.position)

func _update_knob(touch_pos: Vector2) -> void:
	var center := size / 2.0
	var delta := touch_pos - center
	if delta.length() > max_distance:
		delta = delta.normalized() * max_distance
	
	knob.position = center + delta - (knob.size / 2.0)
	output = delta / max_distance

func _reset_knob() -> void:
	knob.position = (size / 2.0) - (knob.size / 2.0)
	output = Vector2.ZERO

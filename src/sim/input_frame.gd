class_name InputFrame
extends RefCounted

var tick: int
var pressed: bool


func _init(tick_index: int, throttle_pressed: bool) -> void:
	tick = tick_index
	pressed = throttle_pressed

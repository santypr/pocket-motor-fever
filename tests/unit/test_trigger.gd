extends RefCounted

const RaceTrigger = preload("res://src/platform/trigger.gd")


static func run(expect: Callable, tree_root: Node) -> void:
	var trigger := RaceTrigger.new()
	tree_root.add_child(trigger)
	await tree_root.get_tree().process_frame

	expect.call(not trigger.pressed, "The trigger starts without an owner")
	trigger._input(_touch_event(8, false))
	expect.call(not trigger.pressed, "A release without an owner is ignored")

	expect.call(trigger.capture_touch(4), "The first touch owns the trigger")
	expect.call(not trigger.capture_touch(7), "A second finger cannot steal it")
	var cancel := _touch_event(4, false)
	cancel.canceled = true
	trigger._input(cancel)
	expect.call(not trigger.pressed and trigger.touch_owner == -1, "Canceling the owner releases the trigger")

	expect.call(trigger.capture_touch(2), "A new touch can acquire after cancellation")
	var drag_release := _touch_event(2, false)
	drag_release.position = Vector2(-100, -100)
	trigger._input(drag_release)
	expect.call(not trigger.pressed, "Dragging outside and releasing clears the owning touch")

	var mouse_press := InputEventMouseButton.new()
	mouse_press.button_index = MOUSE_BUTTON_LEFT
	mouse_press.pressed = true
	trigger._gui_input(mouse_press)
	expect.call(trigger.pressed and trigger.owns_mouse, "Mouse input can own the trigger")
	expect.call(not trigger.capture_touch(9), "Touch cannot take ownership from the mouse")
	var mouse_release := InputEventMouseButton.new()
	mouse_release.button_index = MOUSE_BUTTON_LEFT
	mouse_release.pressed = false
	trigger._input(mouse_release)
	expect.call(not trigger.pressed and not trigger.owns_mouse, "Mouse release clears its ownership")

	Input.action_press("throttle")
	expect.call(Input.is_action_pressed("throttle"), "The throttle action supports keyboard input")
	trigger.capture_touch(3)
	trigger.release_touch(3)
	expect.call(
		not trigger.pressed and Input.is_action_pressed("throttle"),
		"Releasing touch does not cancel simultaneous keyboard throttle"
	)
	Input.action_release("throttle")

	trigger.capture_touch(1)
	trigger.release_all()
	expect.call(not trigger.pressed and trigger.touch_owner == -1, "Global release clears ownership on focus loss")
	trigger.queue_free()
	await tree_root.get_tree().process_frame


static func _touch_event(index: int, is_pressed: bool) -> InputEventScreenTouch:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.pressed = is_pressed
	return event

class_name RaceTrigger
extends Control

signal power_changed(active: bool)

var pressed: bool = false
var touch_owner: int = -1
var owns_mouse: bool = false
var text_scale_percent: int = 100
var caption_label: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	tooltip_text = "Gatillo: mantén pulsado para acelerar y suelta antes de la curva"
	caption_label = Label.new()
	caption_label.name = "Caption"
	caption_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption_label.focus_mode = Control.FOCUS_NONE
	caption_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption_label.add_theme_color_override("font_color", Color("fffaf0"))
	add_child(caption_label)
	caption_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_update_caption()
	get_window().focus_exited.connect(release_all)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		if touch.pressed and touch_owner == -1 and not owns_mouse and get_global_rect().has_point(touch.position):
			capture_touch(touch.index)
			accept_event()
	elif event is InputEventMouseButton:
		var mouse: InputEventMouseButton = event
		if mouse.button_index == MOUSE_BUTTON_LEFT and mouse.pressed and not owns_mouse and touch_owner == -1:
			owns_mouse = true
			_set_pressed(true)
			accept_event()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		if touch.index == touch_owner and (not touch.pressed or touch.canceled):
			release_touch(touch.index)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var mouse: InputEventMouseButton = event
		if mouse.button_index == MOUSE_BUTTON_LEFT and not mouse.pressed and owns_mouse:
			owns_mouse = false
			_set_pressed(false)
			get_viewport().set_input_as_handled()


func capture_touch(index: int) -> bool:
	if touch_owner != -1 or owns_mouse:
		return false
	touch_owner = index
	_set_pressed(true)
	return true


func release_touch(index: int) -> bool:
	if index != touch_owner:
		return false
	touch_owner = -1
	_set_pressed(false)
	return true


func release_all() -> void:
	touch_owner = -1
	owns_mouse = false
	_set_pressed(false)


func set_text_scale_percent(value: int) -> void:
	text_scale_percent = clampi(value, 100, 150)
	caption_label.add_theme_font_size_override("font_size", int(24 * text_scale_percent / 100))


func _set_pressed(value: bool) -> void:
	if pressed == value:
		return
	pressed = value
	_update_caption()
	queue_redraw()
	power_changed.emit(pressed)


func _update_caption() -> void:
	if caption_label == null:
		return
	caption_label.text = (
		"POTENCIA\nSUELTA PARA FRENAR"
		if pressed
		else "ACELERAR\nSUELTA ANTES DE LA CURVA"
	)
	caption_label.add_theme_font_size_override("font_size", int(24 * text_scale_percent / 100))


func _draw() -> void:
	var background: Color = Color("df6b2d") if pressed else Color("286b62")
	draw_rect(Rect2(Vector2.ZERO, size), background)
	draw_rect(Rect2(Vector2.ZERO, size), Color("f5eedb"), false, 3.0, true)

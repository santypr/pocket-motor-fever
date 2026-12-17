extends Control

const GameCatalog = preload("res://src/content/catalog.gd")
const RaceSession = preload("res://src/sim/race_session.gd")
const AIDriver = preload("res://src/sim/ai_driver.gd")
const RaceScoring = preload("res://src/sim/scoring.gd")
const CupState = preload("res://src/sim/cup_state.gd")
const ProfileStore = preload("res://src/platform/profile_store.gd")
const RaceTrigger = preload("res://src/platform/trigger.gd")

const TRACKS_BY_CUP: Array[String] = ["P01", "P02", "P03"]
const CARS_BY_CUP: Array[String] = ["M01", "R01", "G01"]
const CURVE_CUE_DISTANCE_UM: int = 1_500_000
const BACKGROUND: Color = Color("101b1c")
const TRACK_COLOR: Color = Color("384445")
const TRACK_EDGE: Color = Color("e9dfc7")
const PLAYER_COLOR: Color = Color("f28b43")
const RIVAL_COLOR: Color = Color("5cbad0")

var cars: Array[Dictionary] = []
var tracks: Array[Dictionary] = []
var player_session: RaceSession
var rival_session: RaceSession
var rival_driver = AIDriver.new()
var cup_state = CupState.new()
var profile_store = ProfileStore.new()
var mode: String = "Crono"
var phase: String = "menu"
var selected_car_id: String = "M01"
var selected_track_id: String = "P01"
var setup_id: String = "serie"
var cup_instance_id: String = ""
var cup_round_results: Array[Dictionary] = []
var duel_heat_results: Array[Dictionary] = []
var input_trace: Array[Dictionary] = []
var last_pressed: bool = false
var result_message: String = ""
var title_label: Label
var status_label: Label
var summary_label: Label
var track_picker: OptionButton
var car_picker: OptionButton
var mode_picker: OptionButton
var setup_picker: OptionButton
var trigger: RaceTrigger
var start_button: Button
var recovery_button: Button
var pause_button: Button
var repeat_button: Button
var accessibility_toggle: CheckButton
var handedness_picker: OptionButton
var text_scale_slider: HSlider
var text_scale_label: Label
var selected_track: Dictionary
var reduced_motion: bool = false
var handedness: String = "right"
var text_scale_percent: int = 100
var pending_cup_event_id: String = ""
var pending_cup_save: bool = false
var profile_load_status: String = "new"
var player_render_from_um: float = 0.0
var player_render_to_um: float = 0.0
var player_render_distance_um: float = 0.0
var rival_render_from_um: float = 0.0
var rival_render_to_um: float = 0.0
var rival_render_distance_um: float = 0.0


func _ready() -> void:
	cars = GameCatalog.cars()
	tracks = GameCatalog.tracks()
	var load_result: Dictionary = profile_store.load_profile()
	profile_load_status = str(load_result["status"])
	_restore_preferences()
	var saved_cup: Dictionary = profile_store.profile.get("cup", {})
	if not saved_cup.is_empty() and not bool(saved_cup.get("closed", false)) and int(saved_cup.get("next_index", 0)) > 0:
		cup_state.restore(saved_cup)
		cup_instance_id = str(saved_cup.get("instance_id", ""))
		mode = "Copa Mesa de Tres"
		result_message = "Hay una copa en curso. Puedes continuar sin conexión."
	if load_result["status"] == "recovered":
		result_message = "Se recuperó una copia válida del progreso."
	elif load_result["status"] == "future_version":
		result_message = "El perfil es de una versión posterior; esta sesión no guardará cambios."
	elif load_result["status"] == "corrupt":
		result_message = "Las dos copias del perfil son ilegibles. Puedes jugar sin guardar o respaldarlas y reiniciar."
	_build_interface()
	if not result_message.is_empty():
		status_label.text = result_message
	if mode == "Copa Mesa de Tres":
		mode_picker.select(2)
		_on_mode_selected(2)
		start_button.text = "CONTINUAR COPA"
	_select_track(selected_track_id)
	_apply_accessibility_preferences()
	resized.connect(_layout_controls)
	_layout_controls()
	queue_redraw()
	get_window().focus_exited.connect(_pause_for_focus_loss)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.is_action_pressed("pause_race") and not event.is_echo():
		_pause_or_resume()
		get_viewport().set_input_as_handled()


func _physics_process(_delta: float) -> void:
	if phase != "racing" or player_session == null:
		return
	player_render_from_um = player_render_to_um
	var throttle: bool = trigger.pressed or Input.is_action_pressed("throttle")
	var player_state: Dictionary = player_session.tick(throttle)
	player_render_to_um = float(player_session.sim.state.s_um)
	if rival_session != null and rival_session.phase not in [RaceSession.Phase.FINISHED, RaceSession.Phase.ABANDONED]:
		rival_render_from_um = rival_render_to_um
		var rival_throttle: bool = rival_driver.next_input(rival_session.sim)
		rival_session.tick(rival_throttle)
		rival_render_to_um = float(rival_session.sim.state.s_um)
	var accepted_pressed: bool = bool(player_state["accepted_pressed"])
	if player_session.phase == RaceSession.Phase.RUNNING and accepted_pressed != last_pressed:
		input_trace.append({"tick": player_session.elapsed_ticks, "pressed": accepted_pressed})
		last_pressed = accepted_pressed
	if player_state["phase"] == RaceSession.Phase.FINISHED:
		if rival_session == null or rival_session.phase == RaceSession.Phase.FINISHED:
			_complete_heat()
	status_label.text = _status_text()
	summary_label.text = _live_summary()
	queue_redraw()


func _process(_delta: float) -> void:
	if phase != "racing" or player_session == null:
		return
	var interpolation_fraction: float = Engine.get_physics_interpolation_fraction()
	player_render_distance_um = lerpf(
		player_render_from_um,
		player_render_to_um,
		interpolation_fraction
	)
	rival_render_distance_um = lerpf(
		rival_render_from_um,
		rival_render_to_um,
		interpolation_fraction
	)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACKGROUND)
	_draw_track()
	if phase == "racing" and player_session != null:
		_draw_car(
			player_session.sim.track,
			player_render_distance_um,
			PLAYER_COLOR,
			player_session.sim.state.drift_mdeg
		)
		if rival_session != null and selected_track.closed:
			_draw_car(
				rival_session.sim.track,
				rival_render_distance_um,
				RIVAL_COLOR,
				rival_session.sim.state.drift_mdeg
			)


func _build_interface() -> void:
	title_label = _label("POCKET MOTOR FEVER", Vector2(32, 18), Vector2(420, 42), 28, Color("fff5df"))
	title_label.tooltip_text = "Juego de carreras de gatillo: levanta el pulgar antes de la curva"
	status_label = _label("En las curvas, levanta el gatillo. La guía mantiene el carril.", Vector2(32, 62), Vector2(650, 32), 16, Color("d8e5d8"))
	summary_label = _label("", Vector2(32, 104), Vector2(650, 36), 16, Color("f4d28a"))

	mode_picker = _option_button(Vector2(32, 151), Vector2(220, 48), "Modo")
	mode_picker.add_item("Crono")
	mode_picker.add_item("Contra máquina")
	mode_picker.add_item("Copa Mesa de Tres")
	mode_picker.item_selected.connect(_on_mode_selected)

	car_picker = _option_button(Vector2(264, 151), Vector2(205, 48), "Coche")
	for car in cars:
		car_picker.add_item("%s · %s" % [car["name"], car["family"]])
	car_picker.item_selected.connect(_on_car_selected)

	track_picker = _option_button(Vector2(481, 151), Vector2(236, 48), "Pista")
	for track in tracks:
		track_picker.add_item(track["name"])
	track_picker.item_selected.connect(_on_track_selected)

	setup_picker = _option_button(Vector2(729, 151), Vector2(194, 48), "Ajuste")
	setup_picker.add_item("Serie")
	setup_picker.add_item("Suave")
	setup_picker.item_selected.connect(_on_setup_selected)

	start_button = _button("SALIR A PISTA", Vector2(32, 218), Vector2(220, 58), _start_event)
	recovery_button = _button("RESPALDAR Y REINICIAR PERFIL", Vector2(267, 218), Vector2(330, 58), _restart_corrupt_profile)
	recovery_button.visible = not profile_store.writable
	recovery_button.disabled = profile_load_status == "future_version"
	pause_button = _button("PAUSA", Vector2(790, 18), Vector2(132, 44), _pause_or_resume)
	pause_button.visible = false
	repeat_button = _button("OTRA VEZ", Vector2(267, 218), Vector2(190, 58), _result_action)
	repeat_button.visible = false
	accessibility_toggle = CheckButton.new()
	accessibility_toggle.text = "Reducir movimiento"
	accessibility_toggle.position = Vector2(32, 294)
	accessibility_toggle.size = Vector2(240, 40)
	accessibility_toggle.add_theme_color_override("font_color", Color("fff5df"))
	accessibility_toggle.tooltip_text = "Desactiva movimiento de cámara y animaciones"
	accessibility_toggle.toggled.connect(_on_reduced_motion_changed)
	add_child(accessibility_toggle)
	handedness_picker = _option_button(Vector2(282, 293), Vector2(192, 42), "Mano del gatillo")
	handedness_picker.add_item("Gatillo a la derecha")
	handedness_picker.add_item("Gatillo a la izquierda")
	handedness_picker.item_selected.connect(_on_handedness_selected)
	text_scale_label = _label("Texto 100 %", Vector2(494, 297), Vector2(120, 32), 15, Color("fff5df"))
	text_scale_slider = HSlider.new()
	text_scale_slider.position = Vector2(615, 294)
	text_scale_slider.size = Vector2(220, 40)
	text_scale_slider.min_value = 100
	text_scale_slider.max_value = 150
	text_scale_slider.step = 10
	text_scale_slider.value = text_scale_percent
	text_scale_slider.tooltip_text = "Tamaño del texto, de 100 a 150 por ciento"
	text_scale_slider.focus_mode = Control.FOCUS_ALL
	text_scale_slider.value_changed.connect(_on_text_scale_changed)
	add_child(text_scale_slider)

	trigger = RaceTrigger.new()
	trigger.name = "Throttle"
	trigger.position = Vector2(32, 365)
	trigger.size = Vector2(330, 142)
	trigger.visible = false
	add_child(trigger)
	trigger.set_text_scale_percent(text_scale_percent)


func _on_reduced_motion_changed(value: bool) -> void:
	reduced_motion = value
	_save_preferences()
	queue_redraw()


func _on_handedness_selected(index: int) -> void:
	handedness = "right" if index == 0 else "left"
	_layout_controls()
	_save_preferences()


func _on_text_scale_changed(value: float) -> void:
	text_scale_percent = int(value)
	text_scale_label.text = "Texto %d %%" % text_scale_percent
	trigger.set_text_scale_percent(text_scale_percent)
	for node in get_children():
		if node is Label:
			node.add_theme_font_size_override(
				"font_size",
				int(int(node.get_meta("base_font_size", 16)) * text_scale_percent / 100)
			)
		elif node is Button:
			node.add_theme_font_size_override(
				"font_size",
				int(int(node.get_meta("base_font_size", 17)) * text_scale_percent / 100)
			)
	_save_preferences()


func _restore_preferences() -> void:
	var preferences: Dictionary = profile_store.profile.get("preferences", {})
	reduced_motion = bool(preferences.get("reduced_motion", false))
	handedness = str(preferences.get("handedness", "right"))
	text_scale_percent = clampi(int(preferences.get("text_scale_percent", 100)), 100, 150)


func _apply_accessibility_preferences() -> void:
	accessibility_toggle.set_pressed_no_signal(reduced_motion)
	handedness_picker.select(0 if handedness == "right" else 1)
	text_scale_slider.value = text_scale_percent
	_on_text_scale_changed(text_scale_percent)
	_layout_controls()


func _save_preferences() -> void:
	if not profile_store.writable:
		return
	var next_profile: Dictionary = profile_store.profile.duplicate(true)
	next_profile["preferences"] = {
		"handedness": handedness,
		"text_scale_percent": text_scale_percent,
		"reduced_motion": reduced_motion,
		"sound": false,
		"vibration": false
	}
	var result: Dictionary = profile_store.save(next_profile)
	if not result.get("ok", false):
		status_label.text = "Preferencias aún no guardadas: %s" % result.get("error", "reintenta")


func _layout_controls() -> void:
	if trigger == null:
		return
	var scale_x: float = size.x / 960.0
	var scale_y: float = size.y / 540.0
	var horizontal_padding: float = 32.0 * scale_x
	var gap: float = 8.0 * scale_x
	var picker_width: float = (size.x - horizontal_padding * 2.0 - gap * 3.0) / 4.0
	title_label.position = Vector2(horizontal_padding, 18.0 * scale_y)
	title_label.size = Vector2(420.0 * scale_x, 42.0 * scale_y)
	status_label.position = Vector2(horizontal_padding, 62.0 * scale_y)
	status_label.size = Vector2(650.0 * scale_x, 32.0 * scale_y)
	summary_label.position = Vector2(horizontal_padding, 104.0 * scale_y)
	summary_label.size = Vector2(650.0 * scale_x, 36.0 * scale_y)
	mode_picker.position = Vector2(horizontal_padding, 151.0 * scale_y)
	car_picker.position = Vector2(horizontal_padding + picker_width + gap, 151.0 * scale_y)
	track_picker.position = Vector2(horizontal_padding + (picker_width + gap) * 2.0, 151.0 * scale_y)
	setup_picker.position = Vector2(horizontal_padding + (picker_width + gap) * 3.0, 151.0 * scale_y)
	for picker in [mode_picker, car_picker, track_picker, setup_picker]:
		picker.size = Vector2(picker_width, 48.0 * scale_y)
	start_button.position = Vector2(horizontal_padding, 218.0 * scale_y)
	start_button.size = Vector2(220.0 * scale_x, 58.0 * scale_y)
	recovery_button.position = Vector2(horizontal_padding + 235.0 * scale_x, 218.0 * scale_y)
	recovery_button.size = Vector2(330.0 * scale_x, 58.0 * scale_y)
	repeat_button.position = recovery_button.position
	repeat_button.size = Vector2(190.0 * scale_x, 58.0 * scale_y)
	pause_button.position = Vector2(size.x - 170.0 * scale_x, 18.0 * scale_y)
	pause_button.size = Vector2(138.0 * scale_x, 44.0 * scale_y)
	accessibility_toggle.position = Vector2(horizontal_padding, 294.0 * scale_y)
	accessibility_toggle.size = Vector2(240.0 * scale_x, 40.0 * scale_y)
	handedness_picker.position = Vector2(282.0 * scale_x, 293.0 * scale_y)
	handedness_picker.size = Vector2(192.0 * scale_x, 42.0 * scale_y)
	text_scale_label.position = Vector2(494.0 * scale_x, 297.0 * scale_y)
	text_scale_label.size = Vector2(120.0 * scale_x, 32.0 * scale_y)
	text_scale_slider.position = Vector2(615.0 * scale_x, 294.0 * scale_y)
	text_scale_slider.size = Vector2(220.0 * scale_x, 40.0 * scale_y)
	var right_side: bool = handedness == "right"
	var trigger_width: float = minf(330.0 * scale_x, size.x * 0.36)
	trigger.position = Vector2(size.x - trigger_width - horizontal_padding if right_side else horizontal_padding, size.y - 165.0 * scale_y)
	trigger.size = Vector2(trigger_width, 132.0 * scale_y)


func _start_event() -> void:
	if phase == "results":
		_result_action()
		return
	if mode == "Copa Mesa de Tres":
		if cup_instance_id.is_empty():
			cup_instance_id = str(Time.get_ticks_usec())
			cup_state = CupState.new()
			cup_round_results.clear()
		_start_cup_round()
		return
	_start_race()


func _restart_corrupt_profile() -> void:
	var restarted: Dictionary = profile_store.restart_with_recovery()
	if restarted.get("ok", false):
		profile_load_status = "ok"
		recovery_button.visible = false
		status_label.text = "Perfil reiniciado. Se conservaron copias de recuperación."
	else:
		status_label.text = "No se pudo respaldar el perfil: %s" % restarted.get("error", "reintenta")


func _start_cup_round() -> void:
	if cup_state.next_index >= TRACKS_BY_CUP.size():
		phase = "results"
		result_message = cup_state.title()
		_show_results()
		return
	selected_track_id = TRACKS_BY_CUP[cup_state.next_index]
	selected_car_id = CARS_BY_CUP[cup_state.next_index]
	_select_track(selected_track_id)
	_start_race()


func _start_race() -> void:
	var car: Dictionary = _configured_car(GameCatalog.car_by_id(selected_car_id))
	var track: Dictionary = GameCatalog.track_by_id(selected_track_id)
	if car.is_empty() or track.is_empty():
		status_label.text = "No se pudo cargar el coche o la pista."
		return
	var error: String = RaceSim.validate_specs(car, track)
	if not error.is_empty():
		status_label.text = "Contenido inválido: %s" % error
		return
	selected_track = track
	var completed_heats: int = cup_round_results.size() if mode == "Copa Mesa de Tres" else duel_heat_results.size()
	var lane := completed_heats % 2 if mode != "Crono" and track.closed else 0
	player_session = RaceSession.new(car, TrackSpec.for_lane(track, lane))
	player_session.start()
	player_render_from_um = 0.0
	player_render_to_um = 0.0
	player_render_distance_um = 0.0
	if mode != "Crono":
		rival_session = RaceSession.new(car, TrackSpec.for_lane(track, 1 - lane))
		rival_session.start()
		rival_render_from_um = 0.0
		rival_render_to_um = 0.0
		rival_render_distance_um = 0.0
	else:
		rival_session = null
	rival_driver = AIDriver.new()
	input_trace.clear()
	last_pressed = false
	phase = "racing"
	_set_race_controls(true)
	status_label.text = "PREPARADOS · tres segundos"
	summary_label.text = "%s · %s · %s" % [track["name"], car["name"], setup_id]


func _complete_heat() -> void:
	if phase != "racing":
		return
	phase = "results"
	trigger.release_all()
	var player_result := _result_for(player_session)
	var rival_result: Dictionary = _result_for(rival_session) if rival_session != null else {}

	if mode == "Crono":
		if bool(player_result["competitive"]):
			var record_key: String = "%s-r%d|%s|%s|%s|%s|sim1|balance1" % [
				selected_track_id, selected_track.track_rev, selected_car_id, setup_id, mode, "lane-A"
			]
			var save_result: Dictionary = profile_store.record_crono(record_key, player_result, input_trace)
			result_message = "¡Nueva marca!" if save_result.get("improved", false) else "Crono terminado"
			if save_result.get("ok", false):
				result_message += " · guardado local confirmado"
			else:
				result_message = "Resultado aún no guardado · " + str(save_result.get("error", "reintenta"))
		else:
			result_message = "Práctica: este intento no actualiza la marca."
	elif mode == "Contra máquina":
		duel_heat_results.append({"player": player_result, "rival": rival_result})
		var required_heats: int = 2 if selected_track.closed else 1
		if duel_heat_results.size() < required_heats:
			result_message = "Primera manga completada. Intercambia carriles para la segunda."
		else:
			result_message = _duel_result_text()
	else:
		cup_round_results.append({"player": player_result, "rival": rival_result})
		var required_heats: int = 2 if selected_track.closed else 1
		if cup_round_results.size() >= required_heats:
			var aggregate_player: Dictionary = _aggregate_heats(cup_round_results, "player")
			var aggregate_rival: Dictionary = _aggregate_heats(cup_round_results, "rival")
			var event_id: String = "%s-%d" % [cup_instance_id, cup_state.next_index]
			var cup_result: Dictionary = cup_state.record(event_id, aggregate_player, aggregate_rival)
			if cup_result["ok"]:
				var save: Dictionary = profile_store.commit_cup_event(event_id, _cup_profile_data())
				result_message = "Prueba registrada · %s" % cup_state.title()
				if not save.get("ok", false):
					pending_cup_event_id = event_id
					pending_cup_save = true
					result_message = "Puntos de copa en memoria; guardado pendiente: %s" % save.get("error", "reintenta")
		else:
			result_message = "Primera manga completada. Intercambia carriles para la segunda."

	_show_results()


func _result_action() -> void:
	if pending_cup_save:
		_retry_cup_save()
		return
	if mode == "Contra máquina" and duel_heat_results.size() < (2 if selected_track.closed else 1):
		_start_race()
		return
	if mode == "Copa Mesa de Tres":
		var required_heats: int = 2 if selected_track.closed else 1
		if cup_round_results.size() < required_heats:
			_start_race()
			return
		cup_round_results.clear()
		if cup_state.next_index < TRACKS_BY_CUP.size():
			_start_cup_round()
		else:
			phase = "results"
			result_message = cup_state.title()
			_show_results()
		return
	_reset_to_menu()


func _pause_or_resume() -> void:
	if phase == "racing" and player_session.phase in [RaceSession.Phase.RUNNING, RaceSession.Phase.COUNTDOWN]:
		player_session.pause("manual")
		if rival_session != null:
			rival_session.pause("manual")
		phase = "paused"
		trigger.release_all()
		pause_button.text = "REANUDAR"
		status_label.text = "PAUSA · intento convertido en práctica"
	elif phase == "paused":
		player_session.resume()
		if rival_session != null:
			rival_session.resume()
		phase = "racing"
		pause_button.text = "PAUSA"
		status_label.text = "Cuenta atrás · potencia a cero"


func _pause_for_focus_loss() -> void:
	if phase == "racing" and player_session != null:
		player_session.pause("focus_lost")
		if rival_session != null:
			rival_session.pause("focus_lost")
		phase = "paused"
		trigger.release_all()
		pause_button.text = "REANUDAR"
		status_label.text = "PAUSA · aplicación fuera de foco · intento de práctica"


func _show_results() -> void:
	_set_race_controls(false)
	pause_button.visible = false
	var heats_required: int = 2 if selected_track.closed else 1
	var waiting_for_heat: bool = (
		(mode == "Contra máquina" and duel_heat_results.size() < heats_required)
		or (mode == "Copa Mesa de Tres" and cup_round_results.size() < heats_required)
	)
	repeat_button.visible = mode != "Copa Mesa de Tres" or cup_state.closed
	repeat_button.text = "SEGUNDA MANGA" if waiting_for_heat else "VOLVER AL MENÚ"
	start_button.visible = mode == "Copa Mesa de Tres" and not cup_state.closed
	start_button.text = "REINTENTAR GUARDADO" if pending_cup_save else ("SEGUNDA MANGA" if waiting_for_heat else "SIGUIENTE PRUEBA")
	status_label.text = result_message
	summary_label.text = _final_summary()
	queue_redraw()


func _reset_to_menu() -> void:
	phase = "menu"
	duel_heat_results.clear()
	cup_round_results.clear()
	cup_instance_id = ""
	pending_cup_event_id = ""
	pending_cup_save = false
	start_button.visible = true
	start_button.text = "SALIR A PISTA"
	repeat_button.visible = false
	pause_button.visible = false
	_set_race_controls(false)
	status_label.text = "Elige una prueba. Levanta el pulgar antes de la curva."
	summary_label.text = ""
	queue_redraw()


func _set_race_controls(active: bool) -> void:
	var menu_visible: bool = not active and phase == "menu"
	mode_picker.visible = menu_visible
	car_picker.visible = menu_visible
	track_picker.visible = menu_visible
	setup_picker.visible = menu_visible
	accessibility_toggle.visible = menu_visible
	handedness_picker.visible = menu_visible
	text_scale_label.visible = menu_visible
	text_scale_slider.visible = menu_visible
	trigger.visible = active
	pause_button.visible = active
	start_button.visible = not active
	recovery_button.visible = menu_visible and profile_load_status == "corrupt"
	repeat_button.visible = false


func _status_text() -> String:
	if player_session.phase == RaceSession.Phase.COUNTDOWN:
		return "PREPARADOS · %d" % ceili(float(player_session.countdown_ticks) / 120.0)
	if player_session.phase == RaceSession.Phase.PAUSED:
		return "PAUSA · práctica"
	if player_session.phase == RaceSession.Phase.RUNNING:
		if player_session.sim.state.rearm_required:
			return "SALIDA · suelta y vuelve a pulsar el gatillo"
		if _curve_warning_is_due():
			return "CURVA PRÓXIMA · levanta el gatillo antes de entrar"
		return "EN MARCHA · %s" % _format_ticks(player_session.elapsed_ticks)
	return status_label.text


func _curve_warning_is_due() -> bool:
	if player_session == null:
		return false
	var track: Dictionary = player_session.sim.track
	var track_length: int = track.length_um
	var current_distance: int = int(player_session.sim.state.s_um) % track_length
	var was_curve := false
	for segment in track.segments:
		var is_curve: bool = segment.radius_um > 0
		if is_curve and not was_curve:
			var distance: int = segment.start_um - current_distance
			if track.closed:
				distance = posmod(distance, track_length)
			if distance >= 0 and distance <= CURVE_CUE_DISTANCE_UM:
				return true
		was_curve = is_curve
	return false


func _live_summary() -> String:
	if phase != "racing":
		return summary_label.text
	var snapshot: Dictionary = player_session.sim.snapshot()
	var laps: String = "Vuelta %d/%d" % [
		int(snapshot["lap"]) + 1,
		int(selected_track.get("target_laps", 1))
	] if selected_track["closed"] else "Progreso %d%%" % int(float(snapshot["s_um"]) * 100.0 / float(selected_track["length_um"]))
	var deslots: String = " · salidas %d" % snapshot["deslots"]
	var checkpoint_text: String = ""
	if not selected_track.closed and rival_session != null:
		var checkpoint_index: int = int(snapshot["checkpoint_index"])
		var rival_checkpoints: Array = rival_session.sim.state.checkpoint_ticks
		if checkpoint_index > 0 and rival_checkpoints.size() >= checkpoint_index:
			checkpoint_text = " · parcial rival %s" % _format_ticks(int(rival_checkpoints[checkpoint_index - 1]))
	return "%s · %s%s%s" % [laps, _format_ticks(player_session.elapsed_ticks), deslots, checkpoint_text]


func _final_summary() -> String:
	if player_session == null:
		return ""
	var player: Dictionary = _result_for(player_session)
	var text: String = "%s · %s · %d salidas" % [
		_format_ticks(int(player["score_ticks"])),
		"competitivo" if player["competitive"] else "práctica",
		player["deslots"]
	]
	if rival_session != null and rival_session.phase == RaceSession.Phase.FINISHED:
		var rival: Dictionary = _result_for(rival_session)
		text += " · máquina %s" % _format_ticks(int(rival["score_ticks"]))
	if selected_track_id == "P03":
		text += " · desviación frente a 10 s/vuelta"
	return text


func _result_for(session: RaceSession) -> Dictionary:
	if session == null:
		return {"status": "DNF", "competitive": false, "score_ticks": 0, "deslots": 0}
	return {
		"status": session.result_status,
		"competitive": session.competitive,
		"score_ticks": session.score_ticks,
		"deslots": session.sim.state.deslots,
		"config": {
			"track_id": selected_track_id,
			"track_rev": selected_track.track_rev,
			"lane_id": session.sim.track.lane_id,
			"car_id": selected_car_id,
			"setup_id": setup_id,
			"mode": mode
		}
	}


func _aggregate_heats(heats: Array[Dictionary], participant: String) -> Dictionary:
	var results: Array[Dictionary] = []
	for heat in heats:
		results.append(heat[participant])
	for result in results:
		if str(result["status"]) != "FIN":
			return {"status": "DNF", "score_ticks": 0, "competitive": false}
	var score: int = 0
	for result in results:
		score += int(result["score_ticks"])
	return {"status": "FIN", "score_ticks": score, "competitive": true}


func _duel_result_text() -> String:
	var player: Dictionary = _aggregate_heats(duel_heat_results, "player")
	var rival: Dictionary = _aggregate_heats(duel_heat_results, "rival")
	var outcome: int = RaceScoring.compare(player, rival)
	if outcome > 0:
		return "Duelo terminado · victoria"
	if outcome < 0:
		return "Duelo terminado · vence la máquina"
	return "Duelo terminado · empate"


func _cup_profile_data() -> Dictionary:
	var data: Dictionary = cup_state.to_dict()
	data["instance_id"] = cup_instance_id
	return data


func _retry_cup_save() -> void:
	var save: Dictionary = profile_store.commit_cup_event(pending_cup_event_id, _cup_profile_data())
	if save.get("ok", false):
		pending_cup_save = false
		pending_cup_event_id = ""
		result_message = "Copa guardada. Puedes continuar."
		_show_results()
	else:
		result_message = "Resultado aún no guardado: %s" % save.get("error", "reintenta")
		_show_results()


func _configured_car(source: Dictionary) -> Dictionary:
	var configured: Dictionary = source.duplicate(true)
	if setup_id == "suave":
		configured["acceleration_um_s2"] = int(int(configured["acceleration_um_s2"]) * 850 / 1000)
		configured["max_speed_um_s"] = int(int(configured["max_speed_um_s"]) * 950 / 1000)
	return configured


func _select_track(track_id: String) -> void:
	selected_track_id = track_id
	selected_track = GameCatalog.track_by_id(track_id)
	if track_picker != null:
		for index in range(tracks.size()):
			if tracks[index]["id"] == track_id:
				track_picker.select(index)
				break
	queue_redraw()


func _on_mode_selected(index: int) -> void:
	mode = ["Crono", "Contra máquina", "Copa Mesa de Tres"][index]
	car_picker.disabled = mode == "Copa Mesa de Tres"
	track_picker.disabled = mode == "Copa Mesa de Tres"
	setup_picker.disabled = mode == "Copa Mesa de Tres"


func _on_car_selected(index: int) -> void:
	selected_car_id = cars[index]["id"]


func _on_track_selected(index: int) -> void:
	_select_track(tracks[index]["id"])


func _on_setup_selected(index: int) -> void:
	setup_id = "serie" if index == 0 else "suave"


func _label(text: String, position: Vector2, dimensions: Vector2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.position = position
	label.size = dimensions
	label.add_theme_font_size_override("font_size", font_size)
	label.set_meta("base_font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.focus_mode = Control.FOCUS_ALL
	label.tooltip_text = text
	add_child(label)
	return label


func _option_button(position: Vector2, dimensions: Vector2, label: String) -> OptionButton:
	var picker := OptionButton.new()
	picker.position = position
	picker.size = dimensions
	picker.tooltip_text = label
	picker.focus_mode = Control.FOCUS_ALL
	picker.add_theme_font_size_override("font_size", 17)
	picker.set_meta("base_font_size", 17)
	picker.add_theme_color_override("font_color", Color("fff5df"))
	add_child(picker)
	return picker


func _button(text: String, position: Vector2, dimensions: Vector2, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.position = position
	button.size = dimensions
	button.focus_mode = Control.FOCUS_ALL
	button.tooltip_text = text
	button.add_theme_font_size_override("font_size", 17)
	button.set_meta("base_font_size", 17)
	button.add_theme_color_override("font_color", Color("fffaf0"))
	button.pressed.connect(callback)
	add_child(button)
	return button


func _draw_track() -> void:
	if selected_track.is_empty():
		return
	var view := _track_transform()
	var width := _road_width()
	var points := PackedVector2Array()
	var right := PackedVector2Array()
	var left := PackedVector2Array()
	for piece in selected_track.layout:
		var samples := 1 if piece.turn == 0 else 12
		for index in range(samples):
			var fraction := float(index) / samples
			var center := view * TrackSpec.point(piece, fraction)
			var offset := Vector2.DOWN.rotated(piece.angle + piece.turn * fraction) * width * 0.22
			points.append(center)
			right.append(center + offset)
			left.append(center - offset)
	points.append(view * TrackSpec.point(selected_track.layout[-1], 1.0))
	draw_polyline(points, TRACK_EDGE, width + 3, true)
	draw_polyline(points, TRACK_COLOR, width, true)
	for piece in selected_track.layout:
		var start: Vector2 = view * piece.origin
		var across := Vector2.DOWN.rotated(piece.angle) * width * 0.5
		if piece.surface_factor == 800 or piece.code == "slow":
			var strip := PackedVector2Array()
			for index in range(13):
				strip.append(view * TrackSpec.point(piece, index / 12.0))
			draw_polyline(strip, Color("99613b") if piece.surface_factor == 800 else Color("9c7427"), width, true)
		draw_line(start - across, start + across, BACKGROUND, 1.5, true)
		if piece.code in ["start", "finish", "control"]:
			var marker := start if piece.code == "start" else view * TrackSpec.point(piece, 1.0)
			if piece.code == "control":
				draw_line(marker - across, marker + across, Color("f3bb52"), 5.0, true)
			else:
				var cell := width / 8
				draw_set_transform(marker, piece.angle)
				for row in range(8):
					for col in range(2):
						var color := Color.WHITE if (row + col) % 2 == 0 else Color.BLACK
						var corner := Vector2(col - 1, row - 4) * cell
						draw_rect(Rect2(corner, Vector2.ONE * cell), color)
				draw_set_transform(Vector2.ZERO)
	if selected_track.closed:
		right.append(right[0])
		left.append(left[0])
		for slot in [right, left]:
			draw_polyline(slot, Color("b6b8ac"), 3.5, true)
			draw_polyline(slot, BACKGROUND, 1.5, true)
	else:
		draw_polyline(points, Color("d7cdb5"), 2.0, true)


func _road_width() -> float:
	return clampf(_track_transform().x.x * 0.23, 16, 44)


func _track_transform() -> Transform2D:
	var bounds: Rect2 = selected_track.bounds
	var available := _track_preview_bounds().size - Vector2(48, 48)
	var zoom := minf(available.x / maxf(bounds.size.x, 0.01), available.y / maxf(bounds.size.y, 0.01))
	return Transform2D(0, Vector2.ONE * zoom, 0, _track_center() - bounds.get_center() * zoom)


func _track_center() -> Vector2:
	if phase == "menu":
		return Vector2(size.x * 0.74, size.y * 0.78)
	return Vector2(size.x * 0.69, size.y * 0.43)


func _track_radii() -> Vector2:
	if phase == "menu":
		return Vector2(size.x * 0.20, size.y * 0.11)
	return Vector2(size.x * 0.255, size.y * 0.165)


func _track_preview_bounds() -> Rect2:
	var radii := _track_radii()
	return Rect2(_track_center() - radii, radii * 2.0)


func _draw_car(track: Dictionary, distance_um: float, color: Color, drift_mdeg: int) -> void:
	var along := fposmod(distance_um, track.length_um) if track.closed else minf(distance_um, track.length_um)
	var index := 0
	while index + 1 < track.segments.size() and along >= track.segments[index + 1].start_um:
		index += 1
	var segment: Dictionary = track.segments[index]
	var piece: Dictionary = selected_track.layout[index]
	var fraction: float = (along - segment.start_um) / segment.length_um
	var angle: float = piece.angle + piece.turn * fraction
	var center := _track_transform() * TrackSpec.point(piece, fraction)
	if track.closed:
		center += Vector2.DOWN.rotated(angle) * _road_width() * (0.22 if track.lane_id == "A" else -0.22)
	if color == PLAYER_COLOR and not reduced_motion:
		draw_circle(center, 19.0, Color(PLAYER_COLOR, 0.16))
	var drift_radians: float = float(drift_mdeg) / 1000.0 * PI / 180.0
	var car_angle: float = angle + drift_radians
	var scale: float = clampf(_road_width() / 40, 0.5, 1)
	var pivot_offset := Vector2(16, 0).rotated(car_angle) * scale
	draw_set_transform(center - pivot_offset, car_angle, Vector2.ONE * scale)
	var body := PackedVector2Array([
		Vector2(-13, -7), Vector2(11, -7), Vector2(16, 0), Vector2(11, 7), Vector2(-13, 7)
	])
	draw_colored_polygon(body, color)
	draw_polyline(PackedVector2Array([
		body[0], body[1], body[2], body[3], body[4], body[0]
	]), Color("101b1c"), 2.0, true)
	draw_set_transform(Vector2.ZERO)


func _format_ticks(ticks: int) -> String:
	var milliseconds: int = int(ticks * 1000 / 120)
	var minutes: int = int(milliseconds / 60_000)
	var seconds: int = int(milliseconds / 1000) % 60
	var fraction: int = milliseconds % 1000
	return "%02d:%02d.%03d" % [minutes, seconds, fraction]

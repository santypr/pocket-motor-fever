class_name RaceState
extends RefCounted

var tick: int = 0
var s_um: int = 0
var v_um_s: int = 0
var deslots: int = 0
var reposition_ticks: int = 0
var rearm_required: bool = false
var previous_pressed: bool = false
var lap: int = 0
var lap_start_tick: int = 0
var lap_ticks: Array[int] = []
var checkpoint_index: int = 0
var checkpoint_ticks: Array[int] = []
var finished: bool = false
var invalid_reason: String = ""
var drift_mdeg: int = 0

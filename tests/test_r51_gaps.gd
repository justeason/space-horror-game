extends SceneTree
## Round 51: the two design-bible gaps built on REAL model state.
##   E07 Battery Inspection  -- the battery pack's own condition (loose lug,
##        swelling from a sustained hot spell) drives what the technician sees,
##        measures and fixes; sign-off is only possible after the real checks.
##   A07 Solar Array Observation -- the EXT-05 feed is really watched (the
##        workstation's camera request), the L / R output is read from the
##        power panel, and the logged finding must agree with the arrays' real
##        state (film / tilt on the right wing, output-low otherwise).
var _ok := true
var main: Node
var dp: Node
var s: Node
var link: Node
var so: Node
var pd: Node


func _init() -> void:
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	get_root().add_child(main)
	current_scene = main
	for i in 12: await process_frame
	main.get_node("StationAI").set_enabled(false)
	dp = main.get_node("DayPlan")
	s = main.get_node("DeckB/DeckBSystems")
	link = main.get_node("DeckB/DeckALinks/EngineeringBusLink")
	so = main.get_node("DeckB/DeckALinks/SolarObservation")
	pd = main.get_node("Equipment/PowerDistribution")
	var clr: Node = main.get_node("DayPlan/Clearance")
	clr.load_dict({"level": 3})
	clr.dev_set_deck_b(4)
	await _registry()
	await _e07()
	await _a07()
	print("")
	print("ALL TESTS PASSED" if _ok else "SOME TESTS FAILED")
	quit()


func _check(label: String, cond: bool) -> void:
	if cond:
		print("PASS: ", label)
	else:
		print("FAIL: ", label)
		_ok = false


func _order(t: StringName) -> Dictionary:
	for i in range(dp.orders.size() - 1, -1, -1):
		if StringName(dp.orders[i]["type"]) == t:
			return dp.orders[i]
	return {}


func _wait_closed(t: StringName, max_s: float = 3.0) -> Dictionary:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(max_s * 1000.0):
		await process_frame
		if String(_order(t).get("status", "")) == "done":
			break
	return _order(t)


func _registry() -> void:
	var T = preload("res://scripts/deck_b/deck_b_tasks.gd")
	_check("e07_battery and a07_solar_obs are registered with their design ids", String(T.entry(&"e07_battery").get("design", "")) == "E07" and String(T.entry(&"a07_solar_obs").get("design", "")) == "A07")
	_check("both have real equipment (an order adapter)", dp.order_equipment(&"e07_battery") != null and dp.order_equipment(&"a07_solar_obs") != null)


func _fresh_pack() -> void:
	s.thermal["batt_term"] = ""
	s.thermal["batt_swell"] = 0.0
	s.thermal["batt_flag"] = false
	s.thermal["batt_T"] = 22.0


func _e07() -> void:
	# --- the pack model itself
	_fresh_pack()
	var base_v: float = s.batt_voltage()
	var base_t: float = s._equip_target("batt_T")
	s.thermal["batt_term"] = "loose"
	_check("a loose lug really sags the pack voltage (%.1f -> %.1f V) and heats it (+3 C)" % [base_v, s.batt_voltage()], s.batt_voltage() < 26.5 and base_v >= 26.5 and absf(s._equip_target("batt_T") - base_t - 3.0) < 0.01)
	s.thermal["batt_term"] = ""
	s.thermal["batt_T"] = 30.0
	var sw0: float = float(s.thermal["batt_swell"])
	for i in 100:
		s._step_thermal(0.25)
	_check("a pack below 36 C does not swell", float(s.thermal["batt_swell"]) == sw0)
	s.thermal["batt_T"] = 40.0
	for i in 100:
		s.thermal["batt_T"] = 40.0
		s._step_thermal(0.25)
	_check("a sustained hot spell swells it (%.2f)" % float(s.thermal["batt_swell"]), float(s.thermal["batt_swell"]) > 0.1)
	_fresh_pack()

	# --- a healthy pack: normal inspection
	var o: Dictionary = dp.raise_order(&"e07_battery", "test")
	_check("E07 order raised", not o.is_empty())
	s.thermal["batt_term"] = ""            # (the order's seed may have loosened a lug)
	link.e07["start_loose"] = false
	link.on_part(&"batt_sign")
	_check("signing at once is refused (nothing checked)", not link.e07.get("signed", false))
	for id in ["batt_look", "batt_read", "batt_term", "batt_volts"]:
		link.on_part(StringName(id))
	_check("all four checks ready", link._e07_missing().is_empty())
	link.on_part(&"batt_sign")
	var od: Dictionary = await _wait_closed(&"e07_battery")
	_check("healthy pack: closed verified_normal ('%s')" % od.get("outcome", ""), String(od.get("status", "")) == "done" and String(od.get("outcome", "")) == "verified_normal")

	# --- a loose lug: found, torqued (3 clicks), voltage re-read after the fix
	_fresh_pack()
	o = dp.raise_order(&"e07_battery", "test")
	s.thermal["batt_term"] = "loose"
	link.e07["start_loose"] = true
	link.on_part(&"batt_look")
	_check("looking at the case reveals the skewed lug", bool(link.e07["saw_loose"]))
	link.on_part(&"batt_read")
	link.on_part(&"batt_volts")
	_check("the low voltage is reported by the model", s.batt_voltage() < 26.5)
	link.on_part(&"batt_term")
	link.on_part(&"batt_term")
	_check("two clicks are not enough: still loose", String(s.thermal["batt_term"]) == "loose")
	link.on_part(&"batt_term")
	_check("third click torques the lug: the model's fault is gone", String(s.thermal["batt_term"]) == "")
	link.on_part(&"batt_sign")
	_check("a voltage read BEFORE the fix does not count", not link.e07.get("signed", false) and not bool(link.e07["volts"]))
	link.on_part(&"batt_volts")
	var st: String = JSON.stringify(link.state_dict())
	link.load_dict(JSON.parse_string(st))
	_check("mid-procedure state survives a save/load round trip", JSON.stringify(link.state_dict()) == st)
	link.on_part(&"batt_sign")
	od = await _wait_closed(&"e07_battery")
	_check("loose lug: closed repaired ('%s'); record: '%s'" % [od.get("outcome", ""), String(s.service_log.back().get("fault", "")).left(40)], String(od.get("outcome", "")) == "repaired")

	# --- a swollen pack: logged, never repaired, never nagged again
	_fresh_pack()
	o = dp.raise_order(&"e07_battery", "test")
	s.thermal["batt_term"] = ""
	link.e07["start_loose"] = false
	s.thermal["batt_swell"] = 0.9
	for id in ["batt_look", "batt_read", "batt_term", "batt_volts"]:
		link.on_part(StringName(id))
	_check("the bulged case is seen", bool(link.e07["saw_swell"]) and s.batt_voltage() >= 26.5)
	link.on_part(&"batt_sign")
	od = await _wait_closed(&"e07_battery")
	_check("swelling: closed swelling_logged, pack flagged ('%s')" % od.get("outcome", ""), String(od.get("outcome", "")) == "swelling_logged" and bool(s.thermal["batt_flag"]))
	_check("a flagged pack is not scheduled again", not link.task_feasible(&"e07_battery"))
	_fresh_pack()


func _tasks() -> Array:
	return get_nodes_in_group(&"solar_task")


func _clean() -> Node:
	for t in _tasks():
		if t.has_method("soil"):
			return t
	return null


func _hinge() -> Node:
	for t in _tasks():
		if t.get("variant") != null:
			return t
	return null


func _select(want: String) -> void:
	for i in so.FINDINGS.size():
		if String(so.FINDINGS[i][0]) == want:
			so.obs["sel"] = i


func _a07() -> void:
	var clean: Node = _clean()
	var hinge: Node = _hinge()
	_check("the solar tasks exist", clean != null and hinge != null)
	var saved_patches: Array = clean.patches.duplicate()
	var saved_wing: String = clean.wing
	var saved_hw: String = hinge.wing
	var saved_var: String = hinge.variant
	clean.patches = [0.0, 0.0, 0.0]
	hinge.variant = "ok"
	_check("healthy arrays: the truth is NORMAL", so.truth() == "normal")

	var o: Dictionary = dp.raise_order(&"a07_solar_obs", "test")
	_check("A07 order raised", not o.is_empty())
	_select("normal")
	so.on_part(&"obs_log")
	_check("logging with no evidence is refused", not so.obs.get("logged", false))
	# The feed is REALLY watched: the workstation's camera request.
	var net: Node = get_first_node_in_group(&"camera_network")
	net.request("test_display", "EXT-05", true)
	var t0: int = Time.get_ticks_msec()
	await create_timer(0.6).timeout
	_check("watching EXT-05 accumulates view time (%.1f s)" % float(so.obs["view_s"]), float(so.obs["view_s"]) > 0.2)
	net.request("test_display", "", false)
	var before: float = float(so.obs["view_s"])
	await create_timer(0.4).timeout
	_check("looking away stops the clock", float(so.obs["view_s"]) == before)
	so.obs["view_s"] = so.VIEW_S
	so.on_part(&"obs_log")
	_check("the power-panel reading is also required", not so.obs.get("logged", false))
	pd.on_part(&"solar")
	_check("the SOLAR button on the power panel records the reading", bool(so.obs["telem"]))
	_select("film")
	so.on_part(&"obs_log")
	_check("a finding the arrays do not support is refused (counted, no penalty)", not so.obs.get("logged", false) and int(so.obs["wrong"]) == 1)
	_select("normal")
	so.on_part(&"obs_log")
	var od: Dictionary = await _wait_closed(&"a07_solar_obs")
	_check("healthy: closed verified_normal ('%s')" % od.get("outcome", ""), String(od.get("outcome", "")) == "verified_normal")

	# --- film on the RIGHT wing (visible on EXT-05)
	clean.wing = "R"
	clean.patches = [0.9, 0.9, 0.9]
	_check("film on the right wing: truth FILM", so.truth() == "film")
	o = dp.raise_order(&"a07_solar_obs", "test")
	so.obs["view_s"] = so.VIEW_S
	pd.on_part(&"solar")
	_select("normal")
	so.on_part(&"obs_log")
	_check("'normal' is refused while a film is on the wing", not so.obs.get("logged", false))
	_select("film")
	so.on_part(&"obs_log")
	od = await _wait_closed(&"a07_solar_obs")
	_check("film logged: observed_film, EVA recommended ('%s')" % od.get("outcome", ""), String(od.get("outcome", "")) == "observed_film" and String(s.service_log.back().get("action", "")).find("EVA") != -1)

	# --- the same film on the LEFT wing is NOT visible: output low
	clean.wing = "L"
	_check("film on the LEFT wing is telemetry only: truth OUTPUT", so.truth() == "output")
	# --- a tilted section on the right wing
	clean.patches = [0.0, 0.0, 0.0]
	hinge.wing = "R"
	hinge.variant = "latch"
	_check("a latch fault on the right wing: truth TILT", so.truth() == "tilt")
	var st: String = JSON.stringify(so.state_dict())
	so.load_dict(JSON.parse_string(st))
	_check("A07 state survives a save/load round trip", JSON.stringify(so.state_dict()) == st)

	clean.patches = saved_patches
	clean.wing = saved_wing
	hinge.wing = saved_hw
	hinge.variant = saved_var
	_check("restored: truth NORMAL again", so.truth() == "normal" or saved_var != "ok" or saved_patches.any(func(p): return float(p) > 0.0))
	var _unused: int = t0

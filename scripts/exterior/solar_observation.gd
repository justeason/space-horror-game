extends "res://scripts/deck_b/deck_b_room.gd"
## Round 51 -- A07 SOLAR ARRAY OBSERVATION: look at the arrays, cross-check
## what the camera shows against the telemetry, and log the condition.
##
## Evidence (all REAL, nothing here simulates the arrays):
##   * EXT-05 SOLAR TRUSS on the workstation (Cameras tab): the live render
##     of the RIGHT wing -- surface film patches on the outer panel
##     (solar_clean_task.gd) and a tilted / unlatched section
##     (solar_hinge_task.gd) are really visible; the LEFT wing is not.
##   * The SOLAR button on the Bus A power panel: per-wing output (L / R)
##     from solar_arrays.gd's power model.
## The technician logs ONE finding on the SOLAR OBSERVATION LOG (Engineering,
## beside the power panel):
##     NORMAL | SURFACE FILM | PANEL TILTED | OUTPUT LOW - CAUSE NOT VISIBLE
## A finding is accepted only if it agrees with the arrays' real state at
## that moment (film / tilt on the right wing; any wing's output below
## nominal with no visible cause, e.g. a coupler fault or anything on the
## left wing). A disagreeing entry is refused with a hint -- no penalty.
## The log is a RECORD: it never repairs anything (the EVA tasks do) and it
## never changes the arrays. Impossible sightings / panel-count
## contradictions are deliberately NOT here (story round).
## Outcomes: verified_normal | observed_film | observed_tilt | observed_output.

const CAM := "EXT-05"
const VIEW_S := 4.0
const FINDINGS := [["normal", "NORMAL"], ["film", "SURFACE FILM"], ["tilt", "PANEL TILTED"], ["output", "OUTPUT LOW · CAUSE NOT VISIBLE"]]
const OBS_TYPE := &"a07_solar_obs"

var obs := {"view_s": 0.0, "telem": false, "sel": 0, "wrong": 0, "saw_truth": ""}
var _lbl: Label3D
var _sel_lbl: Label3D


func _ready() -> void:
	room_id = &"engineering"
	add_to_group(&"solar_obs")
	_room_ready([OBS_TYPE])
	_build_panel()
	_refresh()


func _build_panel() -> void:
	var p := Node3D.new()
	p.name = "SolarObservationLog"
	p.position = Vector3(-3.3, 1.45, 3.21)       # beside the Bus A power panel
	add_child(p)
	dbox(Vector3(0.36, 0.34, 0.04), Vector3(0, 0, 0.02), Color(0.2, 0.22, 0.25), p)
	dbox(Vector3(0.38, 0.03, 0.05), Vector3(0, 0.19, 0.02), Color(0.3, 0.6, 0.9), p)
	text("SOLAR OBSERVATION LOG", Vector3(0, 0.16, 0.042), 8, Color(0.95, 0.95, 0.9), p)
	_lbl = readout(Vector3(0, 0.07, 0.042), Vector2(0.32, 0.12), p, 8)
	_sel_lbl = readout(Vector3(0, -0.04, 0.042), Vector2(0.32, 0.06), p, 8, Color(1.0, 0.85, 0.45))
	button("obs_cycle", Vector3(-0.08, -0.13, 0.045), Color(0.95, 0.75, 0.2), p, Vector3(0.09, 0.04, 0.02))
	text("FINDING", Vector3(-0.08, -0.165, 0.042), 6, Color(0.9, 0.9, 0.9), p)
	button("obs_log", Vector3(0.08, -0.13, 0.045), Color(0.25, 0.9, 0.4), p, Vector3(0.09, 0.04, 0.02))
	text("LOG", Vector3(0.08, -0.165, 0.042), 6, Color(0.9, 0.9, 0.9), p)
	for n in p.get_children():
		_layer_a(n)
	flush_clicks(p, 0.045)


func _layer_a(n: Node) -> void:
	if n is VisualInstance3D:
		(n as VisualInstance3D).layers = 1
	for c in n.get_children():
		_layer_a(c)


func _arrays() -> Node:
	return get_tree().get_first_node_in_group(&"solar_arrays") if is_inside_tree() else null


func _net() -> Node:
	return get_tree().get_first_node_in_group(&"camera_network") if is_inside_tree() else null


## What is really there, as the four findings. Film / tilt are what EXT-05
## can show (right wing only); anything else that costs output is telemetry
## only.
func truth() -> String:
	var sa: Node = _arrays()
	if sa == null:
		return "normal"
	for t in get_tree().get_nodes_in_group(&"solar_task"):
		if String(t.get("wing")) != "R":
			continue
		if t.has_method("soil") and float(t.soil()) >= 0.1:
			return "film"
		if t.get("variant") != null and String(t.get("variant")) != "ok":
			return "tilt"
	for w in ["L", "R"]:
		if float(sa.wing_factor(w)) < 0.97:
			return "output"
	return "normal"


func on_output_checked() -> void:
	if has_open(OBS_TYPE):
		obs["telem"] = true
		_refresh()


func on_part(id: StringName) -> void:
	match String(id):
		"obs_cycle":
			obs["sel"] = (int(obs["sel"]) + 1) % FINDINGS.size()
			sfx(&"click")
		"obs_log":
			_log()
	_refresh()


func _log() -> void:
	if not has_open(OBS_TYPE):
		say("Solar observation log: no observation is open.")
		return
	var miss: Array = missing()
	if not miss.is_empty():
		sfx(&"fail")
		say("Not yet: " + ", ".join(miss) + ".")
		return
	var want: String = String(FINDINGS[int(obs["sel"])][0])
	var tr: String = truth()
	if want != tr:
		obs["wrong"] = int(obs["wrong"]) + 1
		sfx(&"fail")
		var hint: String = "That does not fit the readings — look again at the feed and the L / R outputs." if want == "normal" else "Not what the evidence shows. Re-check the feed and the L / R outputs."
		say("Entry refused: " + hint, 4.5)
		return
	obs["saw_truth"] = tr
	obs["logged"] = true
	sfx(&"success")
	say("Solar observation logged: %s." % String(FINDINGS[int(obs["sel"])][1]).to_lower(), 4.0)


## What still has to happen before a finding can be logged.
func missing() -> Array:
	var m: Array = []
	if float(obs["view_s"]) < VIEW_S:
		m.append("watch the %s feed on the workstation (Cameras tab) for %d s" % [CAM, int(VIEW_S)])
	if not bool(obs["telem"]):
		m.append("read the SOLAR output on the Bus A power panel")
	return m


func _process(delta: float) -> void:
	if has_open(OBS_TYPE) and not bool(obs.get("logged", false)):
		var net: Node = _net()
		# Any display currently showing EXT-05 (in practice the workstation's
		# Cameras page: it only requests a feed that is really on screen).
		if net != null and net.has_method("demanded") and net.demanded().values().has(CAM):
			obs["view_s"] = minf(float(obs["view_s"]) + delta, VIEW_S)
	if Engine.get_process_frames() % 10 == 0:
		_refresh()


func _refresh() -> void:
	if _lbl == null:
		return
	var sa: Node = _arrays()
	var l: float = float(sa.wing_factor("L")) if sa != null else 1.0
	var r: float = float(sa.wing_factor("R")) if sa != null else 1.0
	var open_now: bool = has_open(OBS_TYPE)
	_lbl.text = "%s VIEWED %d / %d s\nPANEL READ %s\nOUTPUT L %d %%  R %d %%" % [CAM, int(float(obs["view_s"])), int(VIEW_S), "YES" if bool(obs["telem"]) else "—", roundi(l * 100.0) if bool(obs["telem"]) else 0, roundi(r * 100.0) if bool(obs["telem"]) else 0]
	if not bool(obs["telem"]):
		_lbl.text = "%s VIEWED %d / %d s\nPANEL READ —\nOUTPUT (read the power panel)" % [CAM, int(float(obs["view_s"])), int(VIEW_S)]
	_sel_lbl.text = ("> " + String(FINDINGS[int(obs["sel"])][1])) if open_now else "(no observation open)"


# ------------------------------------------------------------ the order
func task_rearm(t: StringName, _seed: int) -> void:
	if t == OBS_TYPE:
		obs = {"view_s": 0.0, "telem": false, "sel": 0, "wrong": 0, "saw_truth": ""}
		_refresh()


func task_done(t: StringName) -> bool:
	if t != OBS_TYPE:
		return true
	if bool(obs.get("logged", false)) and not outcome.has(t):
		var tr: String = String(obs["saw_truth"])
		var res: String = "verified_normal" if tr == "normal" else "observed_" + tr
		var fault: String = {"normal": "none seen", "film": "surface film on the right wing's outer panel", "tilt": "a right-wing section out of line", "output": "wing output below nominal, cause not visible from EXT-05"}[tr]
		var act: String = "arrays observed on EXT-05; L / R output read; condition logged" + ("" if tr == "normal" else " — EVA inspection recommended")
		close_task(t, res, "solar arrays L / R", fault, act, "L %d %% · R %d %%" % [roundi(float(_arrays().wing_factor("L")) * 100.0) if _arrays() != null else 100, roundi(float(_arrays().wing_factor("R")) * 100.0) if _arrays() != null else 100])
	return outcome.has(t)


func task_next(t: StringName) -> Dictionary:
	if t != OBS_TYPE:
		return {}
	if float(obs["view_s"]) < VIEW_S:
		return {"action": "Workstation Cameras tab: watch the EXT-05 solar truss feed (%d s)" % int(VIEW_S), "short": "WATCH EXT-05", "room": &"control_room"}
	if not bool(obs["telem"]):
		return {"action": "Bus A power panel (Engineering): read the SOLAR output", "short": "READ SOLAR", "room": &"engineering"}
	return {"action": "Solar observation log (Engineering): choose the FINDING and LOG it", "short": "LOG FINDING", "room": &"engineering"}


func task_progress(t: StringName) -> String:
	if t != OBS_TYPE:
		return ""
	return "%d/2 evidence" % (2 - missing().size())


func task_detail(t: StringName) -> Array:
	if t != OBS_TYPE:
		return []
	return ["Evidence: the EXT-05 feed (right wing only) and the L / R outputs on the power panel.",
		"Log what both agree on. A wing that under-performs with nothing visible is OUTPUT LOW."]


func task_feasible(_t: StringName) -> bool:
	return true


func state_dict() -> Dictionary:
	return {"obs": obs.duplicate(), "outcome": outcome.duplicate()}


func load_dict(d: Dictionary) -> void:
	for k in d.get("obs", {}):
		obs[k] = d["obs"][k]
	obs["sel"] = int(obs["sel"])
	obs["wrong"] = int(obs["wrong"])
	obs["view_s"] = float(obs["view_s"])
	outcome = {}
	for ok in d.get("outcome", {}):
		outcome[StringName(ok)] = d["outcome"][ok]
	_refresh()

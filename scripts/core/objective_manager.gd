class_name ObjectiveManager
extends Node
## SYS-015 Quest / Objective tracker synchronized with UI-WIN-015 and HUD.

signal all_objectives_done()

var objectives: Array[Dictionary] = []  # {id, text_key, status: pending/active/done/failed}


func register_objective(obj_id: String, text_key: String, active: bool = false) -> void:
	objectives.append({
		"id": obj_id,
		"text_key": text_key,
		"status": "active" if active else "pending",
	})
	if active:
		EventBus.objective_updated.emit(obj_id, text_key, "active")


func set_active(obj_id: String) -> void:
	for o in objectives:
		if o["id"] == obj_id:
			o["status"] = "active"
			EventBus.objective_updated.emit(obj_id, o["text_key"], "active")
			AudioManager.play_ui("ui_objective")
			return


func complete(obj_id: String) -> void:
	var all_done := true
	for o in objectives:
		if o["id"] == obj_id:
			o["status"] = "done"
			EventBus.objective_updated.emit(obj_id, o["text_key"], "done")
		if o["status"] != "done":
			all_done = false
	if all_done and not objectives.is_empty():
		all_objectives_done.emit()


func get_active_objective() -> Dictionary:
	for o in objectives:
		if o["status"] == "active":
			return o
	return {}


func refresh_all_objectives() -> void:
	for o in objectives:
		var st: String = String(o.get("status", "pending"))
		if st == "active" or st == "done":
			EventBus.objective_updated.emit(String(o.get("id", "")), String(o.get("text_key", "")), st)

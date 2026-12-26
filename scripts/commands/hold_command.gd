class_name HoldCommand
extends TacticalCommand


func _init(p_actor: Node) -> void:
	command_name = "hold"
	actor = p_actor


func execute(_delta: float) -> bool:
	if cancelled:
		return true
	if not is_instance_valid(actor):
		finished.emit(false)
		return true
	if actor.has_method("hold_position"):
		actor.call("hold_position")
	finished.emit(true)
	return true

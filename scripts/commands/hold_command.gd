class_name HoldCommand
extends TacticalCommand


func _init(p_actor: Node) -> void:
	command_name = "hold"
	actor = p_actor


func execute(_delta: float) -> bool:
	if actor and actor.has_method("hold_position"):
		actor.call("hold_position")
	finished.emit(true)
	return true

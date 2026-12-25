class_name MoveCommand
extends TacticalCommand

var arrival_dist: float = 0.6


func _init(p_actor: Node, p_target: Vector3) -> void:
	command_name = "move"
	actor = p_actor
	target_position = p_target


func execute(_delta: float) -> bool:
	if cancelled or actor == null or not is_instance_valid(actor):
		return true
	if actor.has_method("set_command_destination"):
		actor.call("set_command_destination", target_position)
	var dist := (actor as Node3D).global_position.distance_to(target_position)
	if dist <= arrival_dist:
		finished.emit(true)
		return true
	return false

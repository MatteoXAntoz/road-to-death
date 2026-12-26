class_name PushCommand
extends TacticalCommand

var barricade_node: Node3D = null
var push_reach: float = 1.45


func _init(p_actor: Node, p_barricade: Node3D, p_dest: Vector3) -> void:
	command_name = "push"
	actor = p_actor
	barricade_node = p_barricade
	target_position = p_dest


func execute(delta: float) -> bool:
	if cancelled:
		return true
	if not is_instance_valid(actor) or not is_instance_valid(barricade_node) or not (actor is Node3D):
		finished.emit(false)
		return true

	var bc: BarricadeComponent = barricade_node.get_node_or_null("BarricadeComponent") as BarricadeComponent
	if not is_instance_valid(bc):
		finished.emit(false)
		return true
	if bc.is_locked or not bc.is_pushable:
		finished.emit(bc.is_locked)
		return true

	var actor_3d: Node3D = actor as Node3D
	var to_barricade: Vector3 = barricade_node.global_position - actor_3d.global_position
	to_barricade.y = 0.0
	var dist_to_barricade: float = to_barricade.length()

	if dist_to_barricade > push_reach:
		if actor.has_method("set_command_destination"):
			actor.call("set_command_destination", barricade_node.global_position)
		return false

	var push_dir: Vector3 = target_position - barricade_node.global_position
	push_dir.y = 0.0
	if push_dir.length() > 0.25:
		var push_spd: float = 1.45
		if actor is CharacterController:
			var cc: CharacterController = actor as CharacterController
			if cc.balancing != null:
				push_spd = cc.balancing.push_speed
		var snapped: bool = bc.try_move_by(push_dir.normalized() * push_spd * delta)
		if dist_to_barricade > 0.85 and actor.has_method("set_command_destination"):
			actor.call("set_command_destination", barricade_node.global_position)
		if snapped:
			EventBus.tutorial_completed.emit("push")
			finished.emit(true)
			return true
		return false

	finished.emit(true)
	return true

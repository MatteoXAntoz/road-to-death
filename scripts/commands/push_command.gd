class_name PushCommand
extends TacticalCommand

var barricade_node: Node3D = null


func _init(p_actor: Node, p_barricade: Node3D, p_dest: Vector3) -> void:
	command_name = "push"
	actor = p_actor
	barricade_node = p_barricade
	target_position = p_dest


func execute(_delta: float) -> bool:
	if cancelled or actor == null or barricade_node == null:
		return true
	var bc := barricade_node.get_node_or_null("BarricadeComponent") as BarricadeComponent
	if bc and not bc.is_locked:
		var dir := (target_position - barricade_node.global_position)
		dir.y = 0.0
		if dir.length() > 0.25:
			bc.try_move_by(dir.normalized() * _delta * 1.4)
			return false
		else:
			bc.lock_at_position(target_position)
	finished.emit(true)
	return true

class_name DriveCommand
extends TacticalCommand

var vehicle: Node = null


func _init(p_actor: Node, p_vehicle: Node, p_target: Vector3) -> void:
	command_name = "drive"
	actor = p_actor
	vehicle = p_vehicle
	target_position = p_target


func execute(_delta: float) -> bool:
	if cancelled or vehicle == null:
		return true
	if vehicle.has_method("command_drive_to"):
		var done := bool(vehicle.call("command_drive_to", target_position))
		if done:
			finished.emit(true)
		return done
	finished.emit(false)
	return true

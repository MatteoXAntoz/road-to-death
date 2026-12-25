class_name TacticalCommand
extends RefCounted
## Base command for Bird's-Eye planning (Command Pattern, Production Script 15.1).

signal finished(success: bool)

var command_name: String = "command"
var actor: Node = null
var target_position: Vector3 = Vector3.ZERO
var cancelled: bool = false


func execute(_delta: float) -> bool:
	return true


func cancel() -> void:
	cancelled = true
	finished.emit(false)

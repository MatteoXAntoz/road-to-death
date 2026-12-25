class_name InteractCommand
extends TacticalCommand

var interactable: InteractableComponent = null


func _init(p_actor: Node, p_interactable: InteractableComponent) -> void:
	command_name = "interact"
	actor = p_actor
	interactable = p_interactable


func execute(_delta: float) -> bool:
	if cancelled or actor == null or interactable == null:
		return true
	var ok := interactable.trigger(actor)
	finished.emit(ok)
	return true

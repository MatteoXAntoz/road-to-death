extends Node
## Connects SceneLoader to Main/LevelContainer on boot.

func _ready() -> void:
	var lc := get_parent().get_node_or_null("LevelContainer")
	if lc:
		SceneLoader.set_level_container(lc)

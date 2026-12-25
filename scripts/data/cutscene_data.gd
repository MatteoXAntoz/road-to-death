class_name CutsceneData
extends Resource

@export var id: String = ""
@export var level_id: String = ""
@export var skippable: bool = true
@export var beats: Array[Dictionary] = []
@export var on_end: Dictionary = {}

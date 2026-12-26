class_name LevelStandaloneGuard
extends Node
## Ensures F6 standalone scene runs have UIManager, DebugTools, and valid GameState without parent-busy errors.


func _ready() -> void:
	if get_node_or_null("/root/Main/UIManager") != null:
		return
	call_deferred("_install_standalone_ui")


func _install_standalone_ui() -> void:
	if not is_inside_tree():
		return
	if get_node_or_null("/root/Main/UIManager") != null:
		return
	var scene_root: Node = get_tree().current_scene
	if scene_root == null:
		scene_root = get_parent()
	if scene_root == null:
		scene_root = self

	var ui_mgr: UIManager = scene_root.get_node_or_null("UIManager") as UIManager
	if ui_mgr == null:
		var ui_script: Script = load("res://scripts/ui/ui_manager.gd") as Script
		if ui_script != null:
			ui_mgr = ui_script.new() as UIManager
			ui_mgr.name = "UIManager"
			scene_root.add_child(ui_mgr)

	if scene_root.get_node_or_null("DebugTools") == null:
		var dbg_script: Script = load("res://scripts/core/debug_tools.gd") as Script
		if dbg_script != null:
			var dbg: DebugTools = dbg_script.new() as DebugTools
			dbg.name = "DebugTools"
			scene_root.add_child(dbg)

	if ui_mgr != null:
		ui_mgr.hide_window("UI-WIN-001")
		ui_mgr.hide_window("UI-WIN-006")
	if GameState.current_state == GameState.State.BOOT:
		GameState.change_to(GameState.State.LOADING, true)

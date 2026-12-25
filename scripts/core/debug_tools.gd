class_name DebugTools
extends CanvasLayer
## SYS-025 Debug overlay (active ONLY in debug builds, toggled with F12).

var _panel: PanelContainer
var _lbl: Label
var _god: bool = false


func _ready() -> void:
	layer = 95
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not OS.is_debug_build():
		visible = false
		set_process(false)
		set_process_unhandled_input(false)
		return
	_panel = PanelContainer.new()
	_panel.visible = false
	_panel.position = Vector2(20, 20)
	var vb := VBoxContainer.new()
	_lbl = Label.new()
	vb.add_child(_lbl)
	var b_god := Button.new()
	b_god.text = "Toggle Godmode"
	b_god.pressed.connect(func():
		_god = not _god
		for p in get_tree().get_nodes_in_group("player"):
			var hc := p.get_node_or_null("HealthComponent") as HealthComponent
			if hc:
				hc.godmode = _god
	)
	vb.add_child(b_god)
	var b_save := Button.new()
	b_save.text = "Delete Autosave"
	b_save.pressed.connect(func(): SaveSystem.delete_slot("autosave"))
	vb.add_child(b_save)
	_panel.add_child(vb)
	add_child(_panel)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_toggle"):
		_panel.visible = not _panel.visible


func _process(_delta: float) -> void:
	if _panel and _panel.visible:
		_lbl.text = "FPS: %d | State: %s | CP: %s | God: %s" % [
			Engine.get_frames_per_second(),
			GameState.State.keys()[GameState.current_state],
			GameState.current_checkpoint,
			str(_god),
		]

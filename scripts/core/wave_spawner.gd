class_name WaveSpawner
extends Node
## SYS-016 Data-driven Wave Spawner (uses ObjectPool).

signal wave_started(wave_index: int)
signal wave_completed(wave_index: int)

@export var spawn_markers: Array[NodePath] = []
var _active_wave: int = 0


func trigger_wave(wave_index: int, entries: Array) -> void:
	_active_wave = wave_index
	wave_started.emit(wave_index)
	for entry in entries:
		if typeof(entry) == TYPE_DICTIONARY:
			var marker_idx := int(entry.get("marker", 0))
			if marker_idx >= 0 and marker_idx < spawn_markers.size():
				var _m := get_node_or_null(spawn_markers[marker_idx])
	wave_completed.emit(wave_index)

class_name NoiseEmitter
extends Node3D
## Emits gameplay noise events to attract zombies & trigger audio cues.

@export var source_id: String = "generic"


func emit_noise(radius: float, override_source: String = "") -> void:
	var sid := override_source if not override_source.is_empty() else source_id
	var mult := GameState.get_difficulty_mult("noise")
	EventBus.noise_made.emit(global_position, radius * mult, sid)

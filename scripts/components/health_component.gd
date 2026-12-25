class_name HealthComponent
extends Node
## SYS-012 Health / Bite / Transformation delay component.

signal health_changed(current: float, maximum: float)
signal died()
signal infected_changed(is_infected: bool, remaining_sec: float)

@export var max_health: float = 100.0
var current_health: float = 100.0
var is_dead: bool = false
var is_infected: bool = false
var transform_time_sec: float = 0.0
var medication_active: bool = false
var godmode: bool = false


func _ready() -> void:
	current_health = max_health


func _process(delta: float) -> void:
	if is_infected and not is_dead:
		var drain := 0.2 if medication_active else 1.0
		transform_time_sec = maxf(0.0, transform_time_sec - delta * drain)
		infected_changed.emit(is_infected, transform_time_sec)
		if transform_time_sec <= 0.0:
			kill()


func apply_damage(amount: float, source_pos: Vector3 = Vector3.ZERO, is_player: bool = false) -> void:
	if is_dead or godmode or amount <= 0.0:
		return
	var mult := GameState.get_difficulty_mult("damage") if is_player else 1.0
	current_health = maxf(0.0, current_health - amount * mult)
	health_changed.emit(current_health, max_health)
	if is_player:
		EventBus.player_damaged.emit(amount * mult, source_pos, current_health, max_health)
	if current_health <= 0.0:
		kill()


func heal(amount: float, is_player: bool = false) -> void:
	if is_dead or amount <= 0.0:
		return
	current_health = minf(max_health, current_health + amount)
	health_changed.emit(current_health, max_health)
	if is_player:
		EventBus.player_healed.emit(current_health, max_health)


func apply_bite(duration_sec: float = 600.0) -> void:
	is_infected = true
	transform_time_sec = duration_sec
	infected_changed.emit(true, transform_time_sec)


func apply_medication(bonus_sec: float = 600.0) -> void:
	# Per script rule: medication never cures, only slows turning.
	if is_infected:
		medication_active = true
		transform_time_sec += bonus_sec
		infected_changed.emit(true, transform_time_sec)


func kill() -> void:
	if is_dead:
		return
	is_dead = true
	current_health = 0.0
	health_changed.emit(0.0, max_health)
	died.emit()

class_name CityExplosionVFX
extends Node3D
## Dramatic distant city-outbreak explosion with orange-crimson flash, fireball & shockwave spheres,
## rising dark smoke plume, and lingering flickering fire-glow across the valley.

signal detonation_started()
signal explosion_finished()

@export var trigger_on_ready: bool = false
@export var peak_light_energy: float = 36.0
@export var lingering_glow_energy: float = 6.0
@export var fireball_peak_scale: float = 28.0
@export var shockwave_peak_scale: float = 68.0
@export var flash_duration: float = 3.2
@export var flicker_speed: float = 7.5

@onready var explosion_light: OmniLight3D = $ExplosionLight
@onready var fire_glow_light: OmniLight3D = $FireGlowLight
@onready var fireball_mesh: MeshInstance3D = $FireballMesh
@onready var shockwave_mesh: MeshInstance3D = $ShockwaveMesh
@onready var lingering_glow_mesh: MeshInstance3D = $LingeringGlowMesh
@onready var smoke_plume: GPUParticles3D = $SmokePlumeParticles

var _fireball_mat: StandardMaterial3D
var _shockwave_mat: StandardMaterial3D
var _glow_mat: StandardMaterial3D
var _is_burning: bool = false
var _glow_blend: float = 0.0
var _flicker_time: float = 0.0
var _active_tween: Tween = null


func _ready() -> void:
	explosion_light.omni_range = 320.0
	explosion_light.light_energy = 0.0
	fire_glow_light.omni_range = 180.0
	fire_glow_light.light_energy = 0.0

	_fireball_mat = _duplicate_override_material(fireball_mesh)
	_shockwave_mat = _duplicate_override_material(shockwave_mesh)
	_glow_mat = _duplicate_override_material(lingering_glow_mesh)

	_configure_smoke_scale_curve()

	fireball_mesh.visible = false
	shockwave_mesh.visible = false
	lingering_glow_mesh.visible = false
	smoke_plume.emitting = false

	if trigger_on_ready:
		trigger_explosion()


func _process(delta: float) -> void:
	if not _is_burning:
		return
	var reduce_flicker: bool = false
	if Settings:
		reduce_flicker = bool(Settings.get_value("flicker_reduce", false))
	_flicker_time += delta
	var wave: float = 1.0 if reduce_flicker else (
		0.76 + 0.14 * sin(_flicker_time * flicker_speed) + 0.10 * cos(_flicker_time * flicker_speed * 2.37 + 1.1)
	)
	fire_glow_light.light_energy = lingering_glow_energy * _glow_blend * wave
	if _glow_mat:
		_glow_mat.emission_energy_multiplier = 2.8 * _glow_blend * wave
		var col: Color = _glow_mat.albedo_color
		col.a = clampf(0.38 * _glow_blend * (0.85 + 0.15 * wave), 0.0, 1.0)
		_glow_mat.albedo_color = col


func trigger_explosion() -> void:
	if _active_tween and _active_tween.is_valid():
		_active_tween.kill()

	detonation_started.emit()

	fireball_mesh.visible = true
	fireball_mesh.scale = Vector3.ONE * 0.5
	if _fireball_mat:
		var fb_col: Color = _fireball_mat.albedo_color
		fb_col.a = 0.96
		_fireball_mat.albedo_color = fb_col
		_fireball_mat.emission_energy_multiplier = 7.5

	shockwave_mesh.visible = true
	shockwave_mesh.scale = Vector3.ONE * 0.8
	if _shockwave_mat:
		var sw_col: Color = _shockwave_mat.albedo_color
		sw_col.a = 0.62
		_shockwave_mat.albedo_color = sw_col
		_shockwave_mat.emission_energy_multiplier = 3.8

	lingering_glow_mesh.visible = true
	_glow_blend = 0.0
	_is_burning = true

	explosion_light.light_energy = peak_light_energy
	smoke_plume.restart()
	smoke_plume.emitting = true

	_active_tween = create_tween()
	_active_tween.set_parallel(true)

	_active_tween.tween_property(fireball_mesh, "scale", Vector3.ONE * fireball_peak_scale, 1.35).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	if _fireball_mat:
		_active_tween.tween_property(_fireball_mat, "albedo_color:a", 0.0, 1.55).set_delay(0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_active_tween.tween_property(_fireball_mat, "emission_energy_multiplier", 0.4, 1.65).set_delay(0.15)

	_active_tween.tween_property(shockwave_mesh, "scale", Vector3.ONE * shockwave_peak_scale, 1.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if _shockwave_mat:
		_active_tween.tween_property(_shockwave_mat, "albedo_color:a", 0.0, 1.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_active_tween.tween_property(_shockwave_mat, "emission_energy_multiplier", 0.0, 1.15)

	_active_tween.tween_property(explosion_light, "light_energy", 0.0, flash_duration).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_active_tween.tween_property(self, "_glow_blend", 1.0, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	_active_tween.chain().tween_callback(_on_explosion_tween_finished)


func stop_fire_glow() -> void:
	_is_burning = false
	_glow_blend = 0.0
	if _active_tween and _active_tween.is_valid():
		_active_tween.kill()
	explosion_light.light_energy = 0.0
	fire_glow_light.light_energy = 0.0
	fireball_mesh.visible = false
	shockwave_mesh.visible = false
	lingering_glow_mesh.visible = false
	smoke_plume.emitting = false


func _on_explosion_tween_finished() -> void:
	if fireball_mesh:
		fireball_mesh.visible = false
	if shockwave_mesh:
		shockwave_mesh.visible = false
	explosion_finished.emit()


func _duplicate_override_material(mesh_node: MeshInstance3D) -> StandardMaterial3D:
	if mesh_node == null:
		return null
	var base_mat: Material = mesh_node.get_surface_override_material(0)
	if base_mat is StandardMaterial3D:
		var dup: StandardMaterial3D = (base_mat as StandardMaterial3D).duplicate() as StandardMaterial3D
		mesh_node.set_surface_override_material(0, dup)
		return dup
	return null


func _configure_smoke_scale_curve() -> void:
	if smoke_plume == null:
		return
	var proc_mat: ParticleProcessMaterial = smoke_plume.process_material as ParticleProcessMaterial
	if proc_mat == null or proc_mat.scale_curve != null:
		return
	var curve: Curve = Curve.new()
	curve.add_point(Vector2(0.0, 0.38))
	curve.add_point(Vector2(0.35, 1.0))
	curve.add_point(Vector2(1.0, 1.65))
	var curve_tex: CurveTexture = CurveTexture.new()
	curve_tex.curve = curve
	proc_mat.scale_curve = curve_tex

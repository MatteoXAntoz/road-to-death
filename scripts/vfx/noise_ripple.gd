class_name NoiseRippleManager
extends Node3D
## Listens to EventBus.noise_made and spawns expanding translucent sound-ripple rings for loud noises.

const NOISE_RING_SHADER: Shader = preload("res://assets/vfx/noise_ring.gdshader")

@export var min_radius: float = 4.0
@export var max_active_rings: int = 24
@export var ripple_duration_base: float = 0.95
@export var ground_offset: float = 0.06
@export var default_ring_color: Color = Color(0.96, 0.56, 0.22, 0.80)
@export var decoy_ring_color: Color = Color(0.32, 0.82, 0.98, 0.86)
@export var heavy_ring_color: Color = Color(1.0, 0.32, 0.16, 0.88)


class RippleSlot:
	var mesh: MeshInstance3D
	var mat: ShaderMaterial
	var active: bool = false
	var elapsed: float = 0.0
	var duration: float = 0.95


var _slots: Array[RippleSlot] = []
var _shared_plane: PlaneMesh


func _ready() -> void:
	_shared_plane = PlaneMesh.new()
	_shared_plane.size = Vector2(2.0, 2.0)

	for i in range(max_active_rings):
		var slot: RippleSlot = RippleSlot.new()
		var mi: MeshInstance3D = MeshInstance3D.new()
		mi.name = "NoiseRipple_%d" % i
		mi.mesh = _shared_plane
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.top_level = true
		mi.visible = false

		var mat: ShaderMaterial = ShaderMaterial.new()
		mat.shader = NOISE_RING_SHADER
		mat.set_shader_parameter("ring_color", default_ring_color)
		mat.set_shader_parameter("progress", 0.0)
		mi.material_override = mat

		add_child(mi)
		slot.mesh = mi
		slot.mat = mat
		_slots.append(slot)

	if EventBus and not EventBus.noise_made.is_connected(_on_noise_made):
		EventBus.noise_made.connect(_on_noise_made)


func _exit_tree() -> void:
	if EventBus and EventBus.noise_made.is_connected(_on_noise_made):
		EventBus.noise_made.disconnect(_on_noise_made)


func _process(delta: float) -> void:
	for slot: RippleSlot in _slots:
		if not slot.active:
			continue
		slot.elapsed += delta
		var safe_dur: float = maxf(slot.duration, 0.01)
		var t: float = clampf(slot.elapsed / safe_dur, 0.0, 1.0)
		var eased: float = 1.0 - pow(1.0 - t, 1.65)
		slot.mat.set_shader_parameter("progress", eased)
		if slot.elapsed >= safe_dur:
			slot.active = false
			slot.mesh.visible = false


func _on_noise_made(world_pos: Vector3, radius: float, source_id: String) -> void:
	if radius < min_radius:
		return
	spawn_ripple(world_pos, radius, source_id)


func spawn_ripple(world_pos: Vector3, radius: float, source_id: String = "") -> void:
	if radius < min_radius or _slots.is_empty():
		return
	var slot: RippleSlot = _acquire_slot()
	if slot == null:
		return

	var col: Color = default_ring_color
	if source_id == "phone_alarm" or source_id.contains("decoy"):
		col = decoy_ring_color
	elif radius >= 12.0:
		col = heavy_ring_color

	var dur: float = ripple_duration_base + clampf((radius - min_radius) * 0.035, 0.0, 0.9)
	slot.active = true
	slot.elapsed = 0.0
	slot.duration = dur
	slot.mesh.global_position = world_pos + Vector3(0.0, ground_offset, 0.0)
	slot.mesh.scale = Vector3(radius, 1.0, radius)
	slot.mat.set_shader_parameter("ring_color", col)
	slot.mat.set_shader_parameter("progress", 0.0)
	slot.mesh.visible = true


func _acquire_slot() -> RippleSlot:
	var oldest: RippleSlot = _slots[0]
	var max_ratio: float = -1.0
	for slot: RippleSlot in _slots:
		if not slot.active:
			return slot
		var ratio: float = slot.elapsed / maxf(slot.duration, 0.01)
		if ratio > max_ratio:
			max_ratio = ratio
			oldest = slot
	return oldest

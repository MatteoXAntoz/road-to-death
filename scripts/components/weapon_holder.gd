class_name WeaponHolder
extends Node3D
## SYS-011 Weapon/Tool holder: supports non-lethal defense in L1 and firearm extension for L2+.

signal swung(hit_body: Node)

@export var equipped_weapon: WeaponData
var _cooldown: float = 0.0
var _owner_actor: Node3D


func _ready() -> void:
	_owner_actor = get_parent() as Node3D


func _process(delta: float) -> void:
	if _cooldown > 0.0:
		_cooldown -= delta


func try_primary_action(origin: Vector3, forward_dir: Vector3) -> bool:
	if _cooldown > 0.0 or equipped_weapon == null:
		return false
	_cooldown = equipped_weapon.cooldown_sec
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(origin, origin + forward_dir.normalized() * equipped_weapon.range_m)
	q.collision_mask = PhysicsLayers.MASK_ZOMBIE | PhysicsLayers.MASK_PROP_PUSHABLE
	var hit := space.intersect_ray(q)
	AudioManager.play_sfx_3d("sfx_melee_shove", origin, -1.0)
	EventBus.noise_made.emit(origin, equipped_weapon.noise_radius, "shove")
	if not hit.is_empty():
		var col: Node = hit["collider"]
		if col and col.has_method("apply_stagger"):
			col.call("apply_stagger", forward_dir.normalized() * 4.4, 1.8)
			GameState.attacks_fended += 1
			swung.emit(col)
			return true
	swung.emit(null)
	return false

class_name ObjectPool
extends Node
## SYS-024 Reusable Object Pool (warm-allocated during level load).

var _prefab: PackedScene
var _pool: Array[Node] = []
var _parent_target: Node


func initialize(prefab: PackedScene, count: int, parent_target: Node) -> void:
	_prefab = prefab
	_parent_target = parent_target
	for _i in range(count):
		var inst := _prefab.instantiate()
		inst.set_process(false)
		inst.set_physics_process(false)
		if inst is Node3D:
			(inst as Node3D).visible = false
		_parent_target.add_child(inst)
		_pool.append(inst)


func acquire() -> Node:
	for item in _pool:
		if is_instance_valid(item) and not item.is_processing():
			item.set_process(true)
			item.set_physics_process(true)
			if item is Node3D:
				(item as Node3D).visible = true
			return item
	if _prefab and _parent_target:
		var extra := _prefab.instantiate()
		_parent_target.add_child(extra)
		_pool.append(extra)
		return extra
	return null


func release(item: Node) -> void:
	if not is_instance_valid(item):
		return
	item.set_process(false)
	item.set_physics_process(false)
	if item is Node3D:
		(item as Node3D).visible = false

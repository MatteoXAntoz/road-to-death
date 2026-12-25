class_name PhysicsLayers
extends Object
## Central 3D physics layer definitions (Production Script Chapter 4.4).

const WORLD: int = 1
const PLAYER: int = 2
const ZOMBIE: int = 3
const VEHICLE: int = 4
const PROP_PUSHABLE: int = 5
const TRIGGER_INTERACT: int = 6
const PROJECTILE: int = 7

const MASK_WORLD: int = 1 << (WORLD - 1)
const MASK_PLAYER: int = 1 << (PLAYER - 1)
const MASK_ZOMBIE: int = 1 << (ZOMBIE - 1)
const MASK_VEHICLE: int = 1 << (VEHICLE - 1)
const MASK_PROP_PUSHABLE: int = 1 << (PROP_PUSHABLE - 1)
const MASK_TRIGGER_INTERACT: int = 1 << (TRIGGER_INTERACT - 1)
const MASK_PROJECTILE: int = 1 << (PROJECTILE - 1)

const MASK_SOLID_ACTORS: int = MASK_WORLD | MASK_VEHICLE | MASK_PROP_PUSHABLE
const MASK_INTERACT_RAY: int = MASK_WORLD | MASK_VEHICLE | MASK_PROP_PUSHABLE | MASK_TRIGGER_INTERACT | MASK_ZOMBIE

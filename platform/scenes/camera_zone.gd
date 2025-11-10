class_name CameraZone extends Area2D

const MAX_LIMIT = 10_000_000

@export var zone : CollisionShape2D

@export var trap_top : bool = false
@export var trap_left : bool = false
@export var trap_right : bool = false
@export var trap_bottom : bool = false

@export var zoom_scale : float = 1.0

var zone_top : float = -MAX_LIMIT
var zone_left : float = -MAX_LIMIT
var zone_bottom : float = MAX_LIMIT
var zone_right : float = MAX_LIMIT




func _ready() -> void:
	if zone == null: return
	zone_top = zone.global_position.y - zone.shape.extents.y
	zone_left = zone.global_position.x - zone.shape.extents.x
	zone_bottom = zone.global_position.y + zone.shape.extents.y
	zone_right = zone.global_position.x + zone.shape.extents.x

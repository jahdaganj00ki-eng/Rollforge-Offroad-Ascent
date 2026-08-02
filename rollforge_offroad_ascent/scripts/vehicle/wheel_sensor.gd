extends RayCast2D
class_name WheelSensor

const MAX_SUSPENSION_TRAVEL: float = 40.0

var is_grounded: bool = false
var suspension_compression: float = 0.0
var ground_normal: Vector2 = Vector2.UP
var ground_point: Vector2 = Vector2.ZERO
var wheel_rotation: float = 0.0


func _ready() -> void:
	target_position = Vector2(0.0, MAX_SUSPENSION_TRAVEL)
	enabled = true


func force_refresh() -> void:
	var prev_global_pos: Vector2 = global_position
	force_raycast_update()
	
	is_grounded = is_colliding()
	if is_grounded:
		ground_point = get_collision_point()
		ground_normal = get_collision_normal()
		suspension_compression = clampf(prev_global_pos.distance_to(ground_point), 0.0, MAX_SUSPENSION_TRAVEL)
	else:
		suspension_compression = MAX_SUSPENSION_TRAVEL * 1.5


func get_rest_length() -> float:
	return MAX_SUSPENSION_TRAVEL
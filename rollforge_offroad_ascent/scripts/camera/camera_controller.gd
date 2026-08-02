extends Camera2D
class_name CameraController

@export var target: Node2D
@export var follow_speed: float = 6.0
@export var vertical_offset: float = -120.0
@export var zoom_min: float = 0.9
@export var zoom_max: float = 1.3
@export var zoom_speed_factor: float = 0.002


func _ready() -> void:
	make_current()


func _process(delta: float) -> void:
	if not is_instance_valid(target):
		return
	
	var target_pos: Vector2 = target.global_position
	
	var velocity: Vector2 = Vector2.ZERO
	if target is RigidBody2D:
		velocity = (target as RigidBody2D).linear_velocity
	elif target.has_method("get_velocity"):
		velocity = target.get_velocity()
	
	var desired_position: Vector2 = target_pos
	desired_position.x += velocity.x * follow_speed * 0.005
	desired_position.y += vertical_offset
	
	var dist: float = global_position.distance_to(desired_position)
	if dist > 200.0:
		global_position = desired_position
	else:
		global_position = global_position.lerp(desired_position, delta * follow_speed)
	
	var speed: float = abs(velocity.x)
	var desired_zoom: float = clamp(zoom_max - speed * zoom_speed_factor, zoom_min, zoom_max)
	zoom = zoom.lerp(Vector2(desired_zoom, desired_zoom), delta * 3.0)
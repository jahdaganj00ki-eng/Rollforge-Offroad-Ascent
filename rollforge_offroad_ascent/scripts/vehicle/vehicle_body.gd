extends RigidBody2D
class_name VehicleBody

const MAX_MOTOR_FORCE: float = 2000.0
const BRAKE_FORCE: float = 800.0
const ROLLOVER_ANGLE_DEG: float = 120.0
const SPRING_STIFFNESS: float = 3000.0
const SPRING_DAMPING: float = 150.0
const GRIP_STRENGTH: float = 150.0
const ANGULAR_DAMPING: float = 0.5
const CRASH_SPEED_DELTA: float = 800.0

@onready var wheel_rear: WheelSensor = $WheelRear/WheelSensor
@onready var wheel_front: WheelSensor = $WheelFront/WheelSensor

var throttle_input: float = 0.0
var cumulative_roll_angle: float = 0.0
var is_crashed: bool = false
var has_setup_children: bool = false
var last_linear_velocity: Vector2 = Vector2.ZERO
var any_wheel_grounded: bool = false
var both_wheels_grounded: bool = false


func _ready() -> void:
	if not has_setup_children:
		setup_children()
		has_setup_children = true


func setup_children() -> void:
	if not has_node("CollisionShape2D"):
		var shape: CollisionShape2D = CollisionShape2D.new()
		shape.name = "CollisionShape2D"
		var rect: RectangleShape2D = RectangleShape2D.new()
		rect.size = Vector2(100.0, 30.0)
		shape.shape = rect
		add_child(shape)
	
	if not has_node("ChassisSprite"):
		var sprite: Sprite2D = Sprite2D.new()
		sprite.name = "ChassisSprite"
		sprite.modulate = Color(0.2, 0.5, 1.0)
		sprite.scale = Vector2(3.0, 1.0)
		add_child(sprite)
	
	if not has_node("WheelRear"):
		var rear: Marker2D = Marker2D.new()
		rear.name = "WheelRear"
		rear.position = Vector2(-38.0, 18.0)
		add_child(rear)
		
		var sensor: RayCast2D = RayCast2D.new()
		sensor.name = "WheelSensor"
		sensor.target_position = Vector2(0.0, 40.0)
		sensor.enabled = true
		sensor.exclude_parent = true
		sensor.collision_mask = 1
		sensor.set_script(load("res://scripts/vehicle/wheel_sensor.gd"))
		rear.add_child(sensor)
		
		var dot: Sprite2D = Sprite2D.new()
		dot.name = "WheelDot"
		dot.position = Vector2(0.0, 0.0)
		dot.modulate = Color(0.1, 0.1, 0.1)
		dot.scale = Vector2(0.6, 0.6)
		rear.add_child(dot)
	
	if not has_node("WheelFront"):
		var front: Marker2D = Marker2D.new()
		front.name = "WheelFront"
		front.position = Vector2(38.0, 18.0)
		add_child(front)
		
		var sensor: RayCast2D = RayCast2D.new()
		sensor.name = "WheelSensor"
		sensor.target_position = Vector2(0.0, 40.0)
		sensor.enabled = true
		sensor.exclude_parent = true
		sensor.collision_mask = 1
		sensor.set_script(load("res://scripts/vehicle/wheel_sensor.gd"))
		front.add_child(sensor)
		
		var dot: Sprite2D = Sprite2D.new()
		dot.name = "WheelDot"
		dot.position = Vector2(0.0, 0.0)
		dot.modulate = Color(0.1, 0.1, 0.1)
		dot.scale = Vector2(0.6, 0.6)
		front.add_child(dot)


func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	if is_crashed:
		apply_passive_damping(state)
		last_linear_velocity = state.linear_velocity
		return
	
	if state.transform.origin.y > 900.0:
		is_crashed = true
		GlobalSignals.vehicle_crashed.emit()
		return
	
	throttle_input = Input.get_action_strength("move_forward") - Input.get_action_strength("move_backward")
	
	wheel_rear.force_refresh()
	wheel_front.force_refresh()
	any_wheel_grounded = wheel_rear.is_grounded or wheel_front.is_grounded
	both_wheels_grounded = wheel_rear.is_grounded and wheel_front.is_grounded
	
	if any_wheel_grounded:
		var motor_force: float = throttle_input * MAX_MOTOR_FORCE
		state.apply_central_force(Vector2(motor_force, 0.0))
	else:
		state.apply_central_force(Vector2(throttle_input * MAX_MOTOR_FORCE * 0.05, 0.0))
	
	if throttle_input < -0.05 and both_wheels_grounded:
		var vel_x: float = state.linear_velocity.x
		var brake_dir: float = -sign(vel_x) if abs(vel_x) > 10.0 else -1.0
		state.apply_central_force(Vector2(brake_dir * BRAKE_FORCE, 0.0))
	
	apply_suspension_and_grip(state)
	apply_passive_damping(state)
	detect_rollover(state)
	detect_hard_crash(state)
	last_linear_velocity = state.linear_velocity


func apply_suspension_and_grip(state: PhysicsDirectBodyState2D) -> void:
	var wheel_data: Array[Dictionary] = [
		{"sensor": wheel_rear, "local_pos": Vector2(-38.0, 18.0)},
		{"sensor": wheel_front, "local_pos": Vector2(38.0, 18.0)}
	]
	
	for entry: Dictionary in wheel_data:
		var sensor: WheelSensor = entry["sensor"]
		if not sensor.is_grounded:
			continue
		
		var contact: Vector2 = sensor.ground_point
		var normal: Vector2 = sensor.ground_normal
		var compression: float = sensor.suspension_compression
		var rest_length: float = sensor.get_rest_length()
		var norm_compression: float = clampf(compression / rest_length, 0.0, 1.2)
		
		var wheel_local: Vector2 = entry["local_pos"]
		var wheel_world: Vector2 = state.transform * wheel_local
		var r: Vector2 = contact - wheel_world
		var vel_at_wheel: Vector2 = state.linear_velocity + state.angular_velocity * Vector2(-r.y, r.x)
		
		var spring_mag: float = norm_compression * SPRING_STIFFNESS
		var normal_vel: float = vel_at_wheel.dot(normal)
		var damp_mag: float = -normal_vel * SPRING_DAMPING
		var total_spring: Vector2 = normal * maxf(spring_mag + damp_mag, 0.0)
		state.apply_force(total_spring, contact)
		
		var tangent: Vector2 = Vector2(-normal.y, normal.x)
		var lateral_vel: float = vel_at_wheel.dot(tangent)
		var grip: Vector2 = -tangent * lateral_vel * GRIP_STRENGTH
		state.apply_force(grip, contact)


func apply_passive_damping(state: PhysicsDirectBodyState2D) -> void:
	state.angular_velocity *= (1.0 - ANGULAR_DAMPING * state.step)


func detect_rollover(state: PhysicsDirectBodyState2D) -> void:
	var up_dot: float = state.transform.y.dot(Vector2.UP)
	var angle_deg: float = rad_to_deg(acos(clampf(up_dot, -1.0, 1.0)))
	var dt: float = state.step
	
	if angle_deg > ROLLOVER_ANGLE_DEG:
		cumulative_roll_angle += angle_deg * dt
	else:
		cumulative_roll_angle = maxf(cumulative_roll_angle - dt * 60.0, 0.0)
	
	var timeout: float = 0.8 if not any_wheel_grounded else 2.5
	if cumulative_roll_angle >= timeout and not is_crashed:
		trigger_crash()
	
	if state.transform.y.y > 0.0 and not any_wheel_grounded:
		cumulative_roll_angle += dt * 4.0


func detect_hard_crash(state: PhysicsDirectBodyState2D) -> void:
	if is_crashed or not any_wheel_grounded:
		return
	
	var speed_delta: float = last_linear_velocity.length() - state.linear_velocity.length()
	if speed_delta < CRASH_SPEED_DELTA:
		return
	
	var has_hard_contact: bool = false
	for i in state.get_contact_count():
		var cn: Vector2 = state.get_contact_local_normal(i)
		if cn.dot(Vector2.DOWN) > 0.5 and cn.dot(state.transform.x) > 0.5:
			has_hard_contact = true
			break
	
	if has_hard_contact:
		trigger_crash()


func trigger_crash() -> void:
	if is_crashed:
		return
	is_crashed = true
	GlobalSignals.vehicle_crashed.emit()


func apply_respawn_at(target_position: Vector2, target_rotation: float) -> void:
	freeze = true
	global_position = target_position
	rotation = target_rotation
	linear_velocity = Vector2.ZERO
	angular_velocity = 0.0
	constant_force = Vector2.ZERO
	constant_torque = 0.0
	cumulative_roll_angle = 0.0
	is_crashed = false
	last_linear_velocity = Vector2.ZERO
	
	await get_tree().physics_frame
	await get_tree().physics_frame
	
	freeze = false
	GlobalSignals.vehicle_respawned.emit()


func _draw() -> void:
	if not OS.is_debug_build():
		return
	
	var pos_rear: Vector2 = $WheelRear.position
	var pos_front: Vector2 = $WheelFront.position
	
	for local_pos: Vector2 in [pos_rear, pos_front]:
		draw_circle(local_pos, 5.0, Color(0.1, 0.1, 0.1))
	
	if wheel_rear.is_grounded:
		draw_circle(to_local(wheel_rear.ground_point), 3.0, Color(0.0, 1.0, 0.0))
		draw_line(pos_rear, to_local(wheel_rear.ground_point), Color(0.0, 1.0, 0.0, 0.4), 1.0)
	else:
		draw_circle(pos_rear, 2.0, Color(1.0, 0.0, 0.0))
	
	if wheel_front.is_grounded:
		draw_circle(to_local(wheel_front.ground_point), 3.0, Color(0.0, 1.0, 0.0))
		draw_line(pos_front, to_local(wheel_front.ground_point), Color(0.0, 1.0, 0.0, 0.4), 1.0)
	else:
		draw_circle(pos_front, 2.0, Color(1.0, 0.0, 0.0))
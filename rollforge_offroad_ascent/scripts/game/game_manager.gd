extends Node2D
class_name GameManager

@onready var vehicle: VehicleBody = $Vehicle
@onready var terrain_generator: TerrainGenerator = $TerrainGenerator
@onready var camera: CameraController = $CameraController
@onready var game_ui: GameUI = $GameUI

var has_initialized: bool = false


func _ready() -> void:
	GlobalSignals.vehicle_crashed.connect(_on_vehicle_crashed)
	GlobalSignals.vehicle_respawned.connect(_on_vehicle_respawned)
	GlobalSignals.checkpoint_activated.connect(_on_checkpoint_activated)
	GlobalSignals.game_started.emit()
	
	terrain_generator.seed_initial_chunks()
	
	await get_tree().physics_frame
	await get_tree().physics_frame
	
	var terrain_y: float = terrain_generator.get_height_at(vehicle.global_position.x)
	vehicle.global_position = Vector2(vehicle.global_position.x, terrain_y - 60.0)
	GameState.start_position = vehicle.global_position
	GameState.start_rotation = 0.0
	
	has_initialized = true


func _process(_delta: float) -> void:
	if not has_initialized:
		return
	if is_instance_valid(vehicle):
		terrain_generator.update_chunks(vehicle.global_position.x)
		
		var distance: float = max(vehicle.global_position.x - GameState.start_position.x, 0.0)
		GameState.distance = distance
		GlobalSignals.distance_updated.emit(distance)
		
		var speed_kmh: float = abs(vehicle.linear_velocity.x) * 0.5
		game_ui.update_speed(speed_kmh)


func _on_vehicle_crashed() -> void:
	GameState.is_respawning = true
	GlobalSignals.vehicle_respawning.emit()
	
	var respawn_pos: Vector2 = GameState.get_respawn_position()
	var respawn_rot: float = GameState.get_respawn_rotation()
	
	var terrain_y: float = terrain_generator.get_height_at(respawn_pos.x)
	respawn_pos.y = terrain_y - 60.0
	
	var vehicle_ref: VehicleBody = vehicle as VehicleBody
	if is_instance_valid(vehicle_ref):
		vehicle_ref.apply_respawn_at(respawn_pos, respawn_rot)


func _on_vehicle_respawned() -> void:
	GameState.is_respawning = false
	camera.global_position = vehicle.global_position + Vector2(0.0, -100.0)


func _on_checkpoint_activated(_cp: Node) -> void:
	pass
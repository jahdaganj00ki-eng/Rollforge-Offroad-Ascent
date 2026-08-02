extends Node

var distance: float = 0.0
var last_checkpoint_position: Vector2 = Vector2.ZERO
var last_checkpoint_rotation: float = 0.0
var checkpoint_active: bool = false
var is_respawning: bool = false
var start_position: Vector2 = Vector2(100.0, 400.0)
var start_rotation: float = 0.0


func reset_to_start() -> void:
	distance = 0.0
	last_checkpoint_position = Vector2.ZERO
	last_checkpoint_rotation = 0.0
	checkpoint_active = false
	is_respawning = false


func activate_checkpoint(position: Vector2, rotation: float) -> void:
	last_checkpoint_position = position
	last_checkpoint_rotation = rotation
	checkpoint_active = true


func get_respawn_position() -> Vector2:
	if checkpoint_active:
		return last_checkpoint_position
	return start_position


func get_respawn_rotation() -> float:
	if checkpoint_active:
		return last_checkpoint_rotation
	return start_rotation
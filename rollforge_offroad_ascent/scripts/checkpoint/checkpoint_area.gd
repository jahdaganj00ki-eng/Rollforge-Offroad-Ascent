extends Area2D
class_name CheckpointArea

@export var respawn_position_marker: Marker2D
@export var flag_sprite: Sprite2D

var is_activated: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	
	if respawn_position_marker == null:
		respawn_position_marker = $RespawnPosition
	if flag_sprite == null:
		flag_sprite = $FlagSprite


func _on_body_entered(body: Node) -> void:
	if is_activated:
		return
	if not body is VehicleBody:
		return
	if GameState.is_respawning:
		return
	
	is_activated = true
	set_deferred("monitoring", false)
	
	if flag_sprite != null:
		flag_sprite.modulate = Color(0.3, 0.8, 0.3)
	
	var spawn_pos: Vector2 = respawn_position_marker.global_position
	var spawn_rot: float = respawn_position_marker.rotation
	
	GameState.activate_checkpoint(spawn_pos, spawn_rot)
	GlobalSignals.checkpoint_activated.emit(self)



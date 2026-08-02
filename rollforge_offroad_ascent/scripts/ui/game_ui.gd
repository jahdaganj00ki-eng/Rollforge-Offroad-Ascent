extends CanvasLayer
class_name GameUI

var distance_label: Label
var speed_label: Label
var respawn_overlay: ColorRect
var checkpoint_label: Label
var checkpoint_tween: Tween


func _ready() -> void:
	GlobalSignals.distance_updated.connect(_on_distance_updated)
	GlobalSignals.vehicle_respawning.connect(_on_respawning)
	GlobalSignals.vehicle_respawned.connect(_on_respawned)
	GlobalSignals.checkpoint_activated.connect(_on_checkpoint_activated)
	
	_create_labels()
	_create_overlay()
	_create_checkpoint_label()


func _create_labels() -> void:
	distance_label = Label.new()
	distance_label.name = "DistanceLabel"
	distance_label.position = Vector2(20, 20)
	distance_label.add_theme_font_size_override("font_size", 32)
	distance_label.text = "Distance: 0 m"
	add_child(distance_label)
	
	speed_label = Label.new()
	speed_label.name = "SpeedLabel"
	speed_label.position = Vector2(20, 60)
	speed_label.add_theme_font_size_override("font_size", 24)
	speed_label.text = "0 km/h"
	add_child(speed_label)


func _create_overlay() -> void:
	respawn_overlay = ColorRect.new()
	respawn_overlay.name = "RespawnOverlay"
	respawn_overlay.color = Color(0.0, 0.0, 0.0, 0.0)
	respawn_overlay.size = Vector2(1920, 1080)
	respawn_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(respawn_overlay)


func _create_checkpoint_label() -> void:
	checkpoint_label = Label.new()
	checkpoint_label.name = "CheckpointLabel"
	checkpoint_label.position = Vector2(960, 200)
	checkpoint_label.add_theme_font_size_override("font_size", 40)
	checkpoint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	checkpoint_label.modulate = Color(0.3, 0.9, 0.3, 0.0)
	checkpoint_label.text = "Checkpoint!"
	add_child(checkpoint_label)


func _on_distance_updated(distance: float) -> void:
	var meters: int = floori(distance / 10.0)
	distance_label.text = "Distance: " + str(meters) + " m"


func _on_respawning() -> void:
	var tween: Tween = create_tween()
	tween.tween_property(respawn_overlay, "color", Color(0.0, 0.0, 0.0, 0.6), 0.3)


func _on_respawned() -> void:
	var tween: Tween = create_tween()
	tween.tween_property(respawn_overlay, "color", Color(0.0, 0.0, 0.0, 0.0), 0.3)


func _on_checkpoint_activated(_cp: Node) -> void:
	if checkpoint_tween != null and checkpoint_tween.is_valid():
		checkpoint_tween.kill()
	
	checkpoint_tween = create_tween()
	checkpoint_tween.tween_property(checkpoint_label, "modulate", Color(0.3, 0.9, 0.3, 1.0), 0.2)
	checkpoint_tween.tween_property(checkpoint_label, "modulate", Color(0.3, 0.9, 0.3, 0.0), 1.0).set_delay(0.5)


func update_speed(speed_kmh: float) -> void:
	speed_label.text = str(floori(speed_kmh)) + " km/h"
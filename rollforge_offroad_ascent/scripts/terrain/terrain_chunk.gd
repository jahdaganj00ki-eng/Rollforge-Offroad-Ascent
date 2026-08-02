extends StaticBody2D
class_name TerrainChunk

const TERRAIN_BOTTOM: float = 800.0

var heightmap: PackedFloat32Array = []
var chunk_width: float = 800.0
var chunk_start_x: float = 0.0
var resolution: int = 64
var cached_step: float = 0.0
var is_setup: bool = false

@onready var polygon: Polygon2D = $Polygon2D
@onready var collision: CollisionPolygon2D = $CollisionPolygon2D
@onready var notifier: VisibleOnScreenNotifier2D = $VisibleOnScreenNotifier2D


func generate(points: PackedFloat32Array, start_x: float) -> void:
	chunk_start_x = start_x
	chunk_width = 800.0
	resolution = points.size()
	heightmap = points
	cached_step = chunk_width / float(max(heightmap.size() - 1, 1))
	
	notifier.position = Vector2(chunk_width * 0.5, 300.0)
	notifier.rect = Rect2(-chunk_width * 0.5, -600.0, chunk_width, 1200.0)
	
	if not is_setup:
		notifier.screen_exited.connect(_on_screen_exited)
		is_setup = true
	
	build_mesh()


func build_mesh() -> void:
	var polygon_points: PackedVector2Array = PackedVector2Array()
	
	for i: int in range(heightmap.size()):
		polygon_points.append(Vector2(float(i) * cached_step, heightmap[i]))
	
	polygon_points.append(Vector2(chunk_width, TERRAIN_BOTTOM))
	polygon_points.append(Vector2(0.0, TERRAIN_BOTTOM))
	
	polygon.polygon = polygon_points
	collision.polygon = polygon_points


func _on_screen_exited() -> void:
	if not is_queued_for_deletion():
		queue_free()


func get_height_at(world_x: float) -> float:
	if heightmap.is_empty():
		return TERRAIN_BOTTOM
	
	var local_x: float = world_x - chunk_start_x
	var index: float = local_x / cached_step
	var i: int = clampi(floori(index), 0, heightmap.size() - 2)
	var t: float = index - float(i)
	var h0: float = heightmap[i]
	var h1: float = heightmap[mini(i + 1, heightmap.size() - 1)]
	
	return lerpf(h0, h1, t)
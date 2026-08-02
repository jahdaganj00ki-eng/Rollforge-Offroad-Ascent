extends Node2D
class_name TerrainGenerator

const CHUNK_WIDTH: float = 800.0
const CHUNKS_AHEAD: int = 6
const CHUNKS_BEHIND: int = 2
const HEIGHTMAP_RESOLUTION: int = 64
const BASE_HEIGHT: float = 500.0
const SEED_CHUNKS: int = 3
const CHECKPOINT_INTERVAL: int = 4
const CHECKPOINT_X_OFFSET: float = 700.0

@export var chunk_scene: PackedScene
@export var checkpoint_scene: PackedScene

var noise: FastNoiseLite = FastNoiseLite.new()
var last_seen_chunk_index: int = -999
var chunks_by_index: Dictionary = {}
var checkpoints_by_chunk: Dictionary = {}


func _ready() -> void:
	noise.seed = randi()
	noise.frequency = 0.004
	noise.noise_type = FastNoiseLite.TYPE_PERLIN
	noise.fractal_octaves = 3
	noise.fractal_gain = 0.5
	noise.fractal_lacunarity = 2.0


func seed_initial_chunks() -> void:
	for i in range(SEED_CHUNKS):
		spawn_chunk(i)


func update_chunks(player_x: float) -> void:
	var current_chunk_index: int = floori(player_x / CHUNK_WIDTH)
	if current_chunk_index == last_seen_chunk_index:
		return
	last_seen_chunk_index = current_chunk_index
	
	var min_index: int = current_chunk_index - CHUNKS_BEHIND
	var max_index: int = current_chunk_index + CHUNKS_AHEAD
	
	for i in range(min_index, max_index + 1):
		if i < 0:
			continue
		if not chunks_by_index.has(i):
			spawn_chunk(i)
	
	var to_delete: Array[int] = []
	for index: int in chunks_by_index.keys():
		if index < min_index or index > max_index:
			to_delete.append(index)
	
	for index: int in to_delete:
		var chunk: Node = chunks_by_index[index]
		if is_instance_valid(chunk):
			chunk.queue_free()
		chunks_by_index.erase(index)
		
		if checkpoints_by_chunk.has(index):
			var cp_node: Node = checkpoints_by_chunk[index]
			if is_instance_valid(cp_node):
				cp_node.queue_free()
			checkpoints_by_chunk.erase(index)


func spawn_chunk(index: int) -> void:
	if chunks_by_index.has(index):
		return
	
	var chunk: Node2D = chunk_scene.instantiate()
	var start_x: float = float(index) * CHUNK_WIDTH
	chunk.name = "Chunk_" + str(index)
	chunk.position = Vector2(start_x, 0.0)
	
	var heights: PackedFloat32Array = generate_heightmap(start_x)
	if chunk.has_method("generate"):
		chunk.generate(heights, start_x)
	
	add_child(chunk)
	chunks_by_index[index] = chunk
	
	if index > 0 and (index % CHECKPOINT_INTERVAL == 0):
		spawn_checkpoint(index, start_x)


func spawn_checkpoint(chunk_index: int, chunk_start_x: float) -> void:
	if checkpoints_by_chunk.has(chunk_index):
		return
	if checkpoint_scene == null:
		return
	
	var cp_x: float = chunk_start_x + CHECKPOINT_X_OFFSET
	var cp_y: float = get_height_at(cp_x) - 30.0
	
	var cp: Area2D = checkpoint_scene.instantiate()
	cp.name = "Checkpoint_" + str(chunk_index)
	cp.global_position = Vector2(cp_x, cp_y)
	
	add_child(cp)
	checkpoints_by_chunk[chunk_index] = cp


func generate_heightmap(start_x: float) -> PackedFloat32Array:
	var result: PackedFloat32Array = PackedFloat32Array()
	var step: float = CHUNK_WIDTH / float(HEIGHTMAP_RESOLUTION)
	
	for i in range(HEIGHTMAP_RESOLUTION + 1):
		var world_x: float = start_x + float(i) * step
		var noise_value: float = noise.get_noise_1d(world_x)
		var sin_wave: float = sin(world_x * 0.015) * 30.0
		var sin_wave2: float = sin(world_x * 0.007) * 60.0
		var difficulty_ramp: float = 1.0 + world_x * 0.0003
		var elevation: float = BASE_HEIGHT + (noise_value * 120.0 + sin_wave + sin_wave2) * difficulty_ramp
		result.append(clampf(elevation, 250.0, 750.0))
	
	return result


func get_height_at(world_x: float) -> float:
	var chunk_index: int = floori(world_x / CHUNK_WIDTH)
	if chunks_by_index.has(chunk_index):
		var chunk: Node = chunks_by_index[chunk_index]
		if chunk.has_method("get_height_at"):
			return chunk.get_height_at(world_x)
	
	var start_x: float = float(chunk_index) * CHUNK_WIDTH
	var heights: PackedFloat32Array = generate_heightmap(start_x)
	if heights.is_empty():
		return BASE_HEIGHT
	return heights[0]
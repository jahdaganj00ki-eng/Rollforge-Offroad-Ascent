extends Node

signal game_started()
signal game_over()
signal distance_updated(distance: float)
signal checkpoint_activated(checkpoint_node: Node)
signal vehicle_crashed()
signal vehicle_respawning()
signal vehicle_respawned()
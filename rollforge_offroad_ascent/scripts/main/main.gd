extends Node2D
class_name Main


func _ready() -> void:
	var menu: PackedScene = load("res://scenes/menu/main_menu.tscn")
	var menu_instance: Control = menu.instantiate()
	add_child(menu_instance)
	
	if menu_instance.has_node("VBoxContainer/PlayButton"):
		var play_button: Button = menu_instance.get_node("VBoxContainer/PlayButton")
		play_button.pressed.connect(_on_play_pressed)
	
	if menu_instance.has_node("VBoxContainer/QuitButton"):
		var quit_button: Button = menu_instance.get_node("VBoxContainer/QuitButton")
		quit_button.pressed.connect(_on_quit_pressed)


func _on_play_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/game/game.tscn")


func _on_quit_pressed() -> void:
	get_tree().quit()
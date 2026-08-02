extends Control
class_name MainMenu


func _ready() -> void:
	var play_button: Button = $VBoxContainer/PlayButton
	var quit_button: Button = $VBoxContainer/QuitButton
	
	play_button.pressed.connect(_on_play_pressed)
	quit_button.pressed.connect(_on_quit_pressed)


func _on_play_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/game/game.tscn")


func _on_quit_pressed() -> void:
	get_tree().quit()
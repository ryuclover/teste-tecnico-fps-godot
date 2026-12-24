class_name MainMenu
extends Control


const CENA_JOGO: String = "res://main.tscn"

@onready var new_game_btn: Button = $CenterContainer/VBox/NewGameButton
@onready var quit_btn: Button = $CenterContainer/VBox/QuitButton


func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	new_game_btn.pressed.connect(_on_new_game_pressed)
	quit_btn.pressed.connect(_on_quit_pressed)


func _on_new_game_pressed() -> void:
	get_tree().change_scene_to_file(CENA_JOGO)


func _on_quit_pressed() -> void:
	get_tree().quit()

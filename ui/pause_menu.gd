class_name PauseMenu
extends Control


const CENA_MENU_PRINCIPAL: String = "res://ui/main_menu.tscn"

var player: Player = null

@onready var menu_panel: PanelContainer = $CenterContainer/MenuPanel
@onready var settings_panel: PanelContainer = $CenterContainer/SettingsPanel
@onready var resume_btn: Button = $CenterContainer/MenuPanel/VBox/ResumeButton
@onready var settings_btn: Button = $CenterContainer/MenuPanel/VBox/SettingsButton
@onready var quit_btn: Button = $CenterContainer/MenuPanel/VBox/QuitButton
@onready var back_btn: Button = $CenterContainer/SettingsPanel/VBox/BackButton
@onready var sens_slider: HSlider = $CenterContainer/SettingsPanel/VBox/SensSlider
@onready var vol_slider: HSlider = $CenterContainer/SettingsPanel/VBox/VolSlider


func _ready() -> void:
	visible = false
	resume_btn.pressed.connect(_on_resume_pressed)
	settings_btn.pressed.connect(_on_settings_pressed)
	quit_btn.pressed.connect(_on_quit_pressed)
	back_btn.pressed.connect(_on_back_pressed)
	sens_slider.value_changed.connect(_on_sens_changed)
	vol_slider.value_changed.connect(_on_vol_changed)
	player = get_tree().get_first_node_in_group("player") as Player
	if player:
		sens_slider.value = player.sensibilidade
	vol_slider.value = db_to_linear(AudioServer.get_bus_volume_db(0))


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if player and player.vida <= 0:
		return
	if visible:
		_on_resume_pressed()
	else:
		_pausar()


func _pausar() -> void:
	visible = true
	menu_panel.visible = true
	settings_panel.visible = false
	get_tree().paused = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _on_resume_pressed() -> void:
	visible = false
	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _on_settings_pressed() -> void:
	menu_panel.visible = false
	settings_panel.visible = true


func _on_back_pressed() -> void:
	settings_panel.visible = false
	menu_panel.visible = true


func _on_quit_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(CENA_MENU_PRINCIPAL)


func _on_sens_changed(valor: float) -> void:
	if player:
		player.sensibilidade = valor


func _on_vol_changed(valor: float) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(valor))

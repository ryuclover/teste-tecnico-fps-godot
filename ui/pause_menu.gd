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
@onready var sens_valor: Label = $CenterContainer/SettingsPanel/VBox/SensHeader/SensValor
@onready var vol_slider: HSlider = $CenterContainer/SettingsPanel/VBox/VolSlider
@onready var vol_valor: Label = $CenterContainer/SettingsPanel/VBox/VolHeader/VolValor
@onready var fov_slider: HSlider = $CenterContainer/SettingsPanel/VBox/FovSlider
@onready var fov_valor: Label = $CenterContainer/SettingsPanel/VBox/FovHeader/FovValor
@onready var som_click: AudioStreamPlayer = $SomClick
@onready var som_hover: AudioStreamPlayer = $SomHover


func _ready() -> void:
	visible = false
	resume_btn.pressed.connect(_on_resume_pressed)
	settings_btn.pressed.connect(_on_settings_pressed)
	quit_btn.pressed.connect(_on_quit_pressed)
	back_btn.pressed.connect(_on_back_pressed)
	for btn: Button in [resume_btn, settings_btn, quit_btn, back_btn]:
		btn.mouse_entered.connect(_on_btn_hover)

	sens_slider.value_changed.connect(_on_sens_changed)
	vol_slider.value_changed.connect(_on_vol_changed)
	fov_slider.value_changed.connect(_on_fov_changed)

	player = get_tree().get_first_node_in_group("player") as Player
	if player:
		sens_slider.value = player.sensibilidade
		fov_slider.value = player.fov_base
		_atualizar_sens_label(player.sensibilidade)
		_atualizar_fov_label(player.fov_base)
	var vol_lin: float = clamp(db_to_linear(AudioServer.get_bus_volume_db(0)), 0.0, 1.0)
	vol_slider.value = vol_lin
	_atualizar_vol_label(vol_lin)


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


func _on_btn_hover() -> void:
	som_hover.play()


func _on_resume_pressed() -> void:
	som_click.play()
	visible = false
	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _on_settings_pressed() -> void:
	som_click.play()
	menu_panel.visible = false
	settings_panel.visible = true


func _on_back_pressed() -> void:
	som_click.play()
	settings_panel.visible = false
	menu_panel.visible = true


func _on_quit_pressed() -> void:
	som_click.play()
	get_tree().paused = false
	get_tree().change_scene_to_file(CENA_MENU_PRINCIPAL)


func _on_sens_changed(valor: float) -> void:
	if player:
		player.sensibilidade = valor
	_atualizar_sens_label(valor)


func _on_vol_changed(valor: float) -> void:
	var db: float = -80.0 if valor <= 0.01 else linear_to_db(valor)
	AudioServer.set_bus_volume_db(0, db)
	_atualizar_vol_label(valor)


func _on_fov_changed(valor: float) -> void:
	if player:
		player.fov_base = valor
		if not player.mirando and player.camera:
			player.camera.fov = valor
	_atualizar_fov_label(valor)


func _atualizar_sens_label(valor: float) -> void:
	sens_valor.text = "%.4f" % valor


func _atualizar_vol_label(valor: float) -> void:
	vol_valor.text = "%d%%" % int(round(valor * 100.0))


func _atualizar_fov_label(valor: float) -> void:
	fov_valor.text = "%d" % int(round(valor))

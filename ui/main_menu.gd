class_name MainMenu
extends Control


const CENA_JOGO: String = "res://main.tscn"
const ATRASO_TRANSICAO: float = 0.08
const VELOCIDADE_ORBITA: float = 0.12
const RAIO_ORBITA: float = 8.5
const ALTURA_CAMERA: float = 3.2

var _angulo: float = 0.35

@onready var new_game_btn: Button = $Layout/MenuCard/VBox/NewGameButton
@onready var quit_btn: Button = $Layout/MenuCard/VBox/QuitButton
@onready var camera_fundo: Camera3D = $Fundo3D/SubViewport/CenaFundo/CameraFundo
@onready var som_click: AudioStreamPlayer = $SomClick
@onready var som_hover: AudioStreamPlayer = $SomHover


func _ready() -> void:
	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	new_game_btn.pressed.connect(_on_new_game_pressed)
	quit_btn.pressed.connect(_on_quit_pressed)
	new_game_btn.mouse_entered.connect(_on_btn_hover)
	quit_btn.mouse_entered.connect(_on_btn_hover)


func _process(delta: float) -> void:
	_angulo += delta * VELOCIDADE_ORBITA
	var cam_x: float = sin(_angulo) * RAIO_ORBITA
	var cam_z: float = cos(_angulo) * 4.5 + 3.5
	camera_fundo.position = Vector3(cam_x, ALTURA_CAMERA, cam_z)
	camera_fundo.look_at(Vector3(-2.0, 1.8, -5.0), Vector3.UP)


func _on_btn_hover() -> void:
	som_hover.play()


func _on_new_game_pressed() -> void:
	new_game_btn.disabled = true
	som_click.play()
	await get_tree().create_timer(ATRASO_TRANSICAO).timeout
	if is_inside_tree():
		get_tree().change_scene_to_file(CENA_JOGO)


func _on_quit_pressed() -> void:
	som_click.play()
	get_tree().quit()

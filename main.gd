class_name Main
extends Node3D


const CENA_INIMIGO: PackedScene = preload("res://characters/enemy/enemy.tscn")
const PONTOS_POR_ABATE: int = 50
const SPAWN_TEMPO_MIN: float = 1.0
const SPAWN_TEMPO_MAX: float = 2.5
const PAUSA_ENTRE_ONDAS: float = 5.0
const INIMIGOS_BASE_ONDA: int = 5
const INCREMENTO_ONDA: int = 3

var pontos: int = 0
var onda_atual: int = 1
var inimigos_para_spawnar: int = 0
var inimigos_vivos: int = 0
var _em_pausa_onda: bool = false

@onready var timer: Timer = $Timer
@onready var pontos_label: Label = $HUD/PontosLabel
@onready var vida_label: Label = $HUD/VidaLabel
@onready var arma_label: Label = $HUD/ArmaLabel
@onready var onda_label: Label = $HUD/OndaLabel
@onready var game_over_panel: PanelContainer = $HUD/GameOverPanel
@onready var reiniciar_btn: Button = $HUD/GameOverPanel/VBox/ReiniciarButton
@onready var player: Player = $player
@onready var arma: Arma = $player/head/Camera3D/arma
@onready var spawns: Array[Marker3D] = [$Spawn1, $Spawn2, $Spawn3]


func _ready() -> void:
	timer.timeout.connect(_on_timer_timeout)
	player.vida_alterada.connect(_on_player_vida_alterada)
	player.morreu.connect(_on_player_morreu)
	arma.arma_trocada.connect(_on_arma_trocada)
	reiniciar_btn.pressed.connect(_on_reiniciar_pressed)
	_on_arma_trocada(Arma.ARMAS[arma.arma_atual]["nome"])
	_iniciar_onda(1)


func _iniciar_onda(numero: int) -> void:
	onda_atual = numero
	inimigos_para_spawnar = INIMIGOS_BASE_ONDA + (onda_atual - 1) * INCREMENTO_ONDA
	_em_pausa_onda = false
	_atualizar_onda_label()
	sortear_tempo()


func _atualizar_onda_label() -> void:
	var restantes: int = inimigos_para_spawnar + inimigos_vivos
	onda_label.text = "Onda: " + str(onda_atual) + " | Restantes: " + str(restantes)


func sortear_tempo() -> void:
	timer.wait_time = randf_range(SPAWN_TEMPO_MIN, SPAWN_TEMPO_MAX)
	timer.start()


func _on_timer_timeout() -> void:
	if _em_pausa_onda:
		_iniciar_onda(onda_atual + 1)
		return

	if inimigos_para_spawnar <= 0:
		return

	# spawn
	var ponto: Marker3D = spawns.pick_random()
	var inimigo: Enemy = CENA_INIMIGO.instantiate() as Enemy
	add_child(inimigo)
	inimigo.global_position = ponto.global_position
	inimigo.morreu.connect(somar_pontos)
	inimigos_para_spawnar -= 1
	inimigos_vivos += 1
	_atualizar_onda_label()

	if inimigos_para_spawnar > 0:
		sortear_tempo()


func somar_pontos() -> void:
	# pontos
	pontos += PONTOS_POR_ABATE
	pontos_label.text = "Pontos: " + str(pontos)
	inimigos_vivos = max(0, inimigos_vivos - 1)

	if inimigos_para_spawnar == 0 and inimigos_vivos == 0 and not _em_pausa_onda:
		_em_pausa_onda = true
		onda_label.text = "Onda " + str(onda_atual) + " concluída! Próxima em 5s..."
		timer.wait_time = PAUSA_ENTRE_ONDAS
		timer.start()
	else:
		_atualizar_onda_label()


func _on_player_vida_alterada(nova_vida: int) -> void:
	vida_label.text = "Vida: " + str(nova_vida)


func _on_arma_trocada(nome_arma: String) -> void:
	arma_label.text = "Arma: " + nome_arma + " [1/2/3]"


func _on_player_morreu() -> void:
	game_over_panel.visible = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().paused = true


func _on_reiniciar_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

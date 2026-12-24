class_name Main
extends Node3D


const CENA_INIMIGO: PackedScene = preload("res://characters/enemy/enemy.tscn")
const CENA_MENU_PRINCIPAL: String = "res://ui/main_menu.tscn"
const PONTOS_POR_ABATE: int = 50
const BONUS_HEADSHOT: int = 25
const SPAWN_TEMPO_MIN: float = 0.9
const SPAWN_TEMPO_MAX: float = 2.3
const PAUSA_ENTRE_ONDAS: float = 5.0
const INIMIGOS_BASE_ONDA: int = 5
const INCREMENTO_ONDA: int = 3
const DURACAO_HITMARKER: float = 0.14
const DURACAO_HEADSHOT_TXT: float = 0.55
const VELOCIDADE_FADE_DANO: float = 2.2
const ALPHA_FLASH_DANO: float = 0.42
const VIDA_CRITICA: int = 30
const VIDA_MEDIA: int = 60

var pontos: int = 0
var headshots: int = 0
var onda_atual: int = 1
var inimigos_para_spawnar: int = 0
var inimigos_vivos: int = 0
var _em_pausa_onda: bool = false
var _vida_anterior: int = Player.VIDA_MAXIMA
var _flash_dano_alpha: float = 0.0
var _hit_id: int = 0

@onready var timer: Timer = $Timer
@onready var pontos_label: Label = $HUD/ScoreCard/VBox/PontosLabel
@onready var headshots_label: Label = $HUD/ScoreCard/VBox/HeadshotsLabel
@onready var onda_label: Label = $HUD/OndaCard/OndaLabel
@onready var vida_label: Label = $HUD/VidaCard/VBox/VidaLabel
@onready var vida_bar: ProgressBar = $HUD/VidaCard/VBox/VidaBar
@onready var arma_label: Label = $HUD/ArmaCard/VBox/ArmaLabel
@onready var mira: Control = $HUD/Mira
@onready var hitmarker: Control = $HUD/Hitmarker
@onready var headshot_label: Label = $HUD/HeadshotLabel
@onready var damage_flash: ColorRect = $HUD/DamageFlash
@onready var game_over_panel: PanelContainer = $HUD/GameOverPanel
@onready var stats_label: Label = $HUD/GameOverPanel/VBox/StatsLabel
@onready var reiniciar_btn: Button = $HUD/GameOverPanel/VBox/ReiniciarButton
@onready var menu_btn: Button = $HUD/GameOverPanel/VBox/MenuButton
@onready var player: Player = $player
@onready var arma: Arma = $player/head/Camera3D/arma
@onready var spawns: Array[Marker3D] = [$Spawn1, $Spawn2, $Spawn3]


func _ready() -> void:
	timer.timeout.connect(_on_timer_timeout)
	player.vida_alterada.connect(_on_player_vida_alterada)
	player.morreu.connect(_on_player_morreu)
	arma.arma_trocada.connect(_on_arma_trocada)
	arma.mira_alterada.connect(_on_mira_alterada)
	arma.acertou_alvo.connect(_on_acertou_alvo)
	reiniciar_btn.pressed.connect(_on_reiniciar_pressed)
	menu_btn.pressed.connect(_on_menu_pressed)
	_on_arma_trocada(Arma.ARMAS[arma.arma_atual]["nome"])
	_atualizar_cor_vida(Player.VIDA_MAXIMA)
	_iniciar_onda(1)


func _process(delta: float) -> void:
	if _em_pausa_onda and not timer.is_stopped():
		var segs: int = int(ceil(timer.time_left))
		onda_label.text = "ONDA " + str(onda_atual) + " LIMPA! PRÓXIMA EM " + str(segs) + "s"

	if _flash_dano_alpha > 0.0:
		_flash_dano_alpha = max(0.0, _flash_dano_alpha - delta * VELOCIDADE_FADE_DANO)
		damage_flash.color = Color(0.85, 0.08, 0.08, _flash_dano_alpha)


func sortear_tempo() -> void:
	timer.wait_time = randf_range(SPAWN_TEMPO_MIN, SPAWN_TEMPO_MAX)
	timer.start()


func somar_pontos(foi_headshot: bool = false) -> void:
	# pontos
	pontos += PONTOS_POR_ABATE
	if foi_headshot:
		pontos += BONUS_HEADSHOT
		headshots += 1
		headshots_label.text = "HEADSHOTS: " + str(headshots)
	pontos_label.text = "PONTOS: " + str(pontos)
	inimigos_vivos = max(0, inimigos_vivos - 1)

	if inimigos_para_spawnar == 0 and inimigos_vivos == 0 and not _em_pausa_onda:
		_em_pausa_onda = true
		onda_label.text = "ONDA " + str(onda_atual) + " LIMPA! PRÓXIMA EM 5s"
		timer.wait_time = PAUSA_ENTRE_ONDAS
		timer.start()
	else:
		_atualizar_onda_label()


func _iniciar_onda(numero: int) -> void:
	onda_atual = numero
	inimigos_para_spawnar = INIMIGOS_BASE_ONDA + (onda_atual - 1) * INCREMENTO_ONDA
	_em_pausa_onda = false
	_atualizar_onda_label()
	sortear_tempo()


func _atualizar_onda_label() -> void:
	var restantes: int = inimigos_para_spawnar + inimigos_vivos
	onda_label.text = "ONDA " + str(onda_atual) + "  |  ZUMBIS: " + str(restantes)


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


func _on_player_vida_alterada(nova_vida: int) -> void:
	vida_label.text = "HP  " + str(nova_vida) + " / " + str(Player.VIDA_MAXIMA)
	vida_bar.value = nova_vida
	_atualizar_cor_vida(nova_vida)
	if nova_vida < _vida_anterior:
		_flash_dano_alpha = ALPHA_FLASH_DANO
	_vida_anterior = nova_vida


func _atualizar_cor_vida(vida_val: int) -> void:
	var fill: StyleBoxFlat = vida_bar.get_theme_stylebox("fill") as StyleBoxFlat
	if not fill:
		return
	var cor: Color = Color(0.25, 0.82, 0.42, 1.0)
	if vida_val <= VIDA_CRITICA:
		cor = Color(0.92, 0.22, 0.18, 1.0)
	elif vida_val <= VIDA_MEDIA:
		cor = Color(0.95, 0.72, 0.2, 1.0)
	fill.bg_color = cor


func _on_arma_trocada(nome_arma: String) -> void:
	arma_label.text = nome_arma.to_upper()


func _on_mira_alterada(esta_mirando: bool) -> void:
	mira.visible = not esta_mirando


func _on_acertou_alvo(foi_headshot: bool) -> void:
	_hit_id += 1
	var id_atual: int = _hit_id
	var cor: Color = Color(1.0, 0.32, 0.15, 1.0) if foi_headshot else Color.WHITE
	for child: Node in hitmarker.get_children():
		var rect: ColorRect = child as ColorRect
		if rect:
			rect.color = cor
	hitmarker.visible = true
	if foi_headshot:
		headshot_label.visible = true

	await get_tree().create_timer(DURACAO_HITMARKER).timeout
	if is_inside_tree() and id_atual == _hit_id:
		hitmarker.visible = false

	if foi_headshot:
		await get_tree().create_timer(DURACAO_HEADSHOT_TXT - DURACAO_HITMARKER).timeout
		if is_inside_tree() and id_atual == _hit_id:
			headshot_label.visible = false


func _on_player_morreu() -> void:
	var texto_stats: String = "Pontos: %d\nOnda: %d\nHeadshots: %d" % [pontos, onda_atual, headshots]
	stats_label.text = texto_stats
	game_over_panel.visible = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().paused = true


func _on_reiniciar_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_menu_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(CENA_MENU_PRINCIPAL)

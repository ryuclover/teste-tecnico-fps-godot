class_name Main
extends Node3D


const CENA_INIMIGO: PackedScene = preload("res://characters/enemy/enemy.tscn")
const PONTOS_POR_ABATE: int = 50
const SPAWN_TEMPO_MIN: float = 1.5
const SPAWN_TEMPO_MAX: float = 4.0

var pontos: int = 0

@onready var timer: Timer = $Timer
@onready var pontos_label: Label = $HUD/PontosLabel
@onready var spawns: Array[Marker3D] = [$Spawn1, $Spawn2, $Spawn3]


func _ready() -> void:
	# timer
	timer.timeout.connect(_on_timer_timeout)
	sortear_tempo()


func sortear_tempo() -> void:
	timer.wait_time = randf_range(SPAWN_TEMPO_MIN, SPAWN_TEMPO_MAX)
	timer.start()


func _on_timer_timeout() -> void:
	# spawn
	var ponto: Marker3D = spawns.pick_random()
	var inimigo: Enemy = CENA_INIMIGO.instantiate() as Enemy
	add_child(inimigo)
	inimigo.global_position = ponto.global_position
	inimigo.morreu.connect(somar_pontos)
	sortear_tempo()


func somar_pontos() -> void:
	# pontos
	pontos += PONTOS_POR_ABATE
	pontos_label.text = "Pontos: " + str(pontos)

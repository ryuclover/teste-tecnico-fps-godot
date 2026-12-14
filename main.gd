extends Node3D

@onready var timer = $Timer
@onready var pontos_label = $HUD/PontosLabel
@onready var spawns = [$Spawn1, $Spawn2, $Spawn3]

var cena_inimigo = preload("res://enemy.tscn")
var pontos = 0

func _ready():
	# timer
	timer.timeout.connect(_on_timer_timeout)
	sortear_tempo()

func sortear_tempo():
	timer.wait_time = randf_range(1.5, 4.0)
	timer.start()

func _on_timer_timeout():
	# spawn
	var ponto = spawns.pick_random()
	var inimigo = cena_inimigo.instantiate()
	add_child(inimigo)
	inimigo.global_position = ponto.global_position
	inimigo.morreu.connect(somar_pontos)
	sortear_tempo()

func somar_pontos():
	# pontos
	pontos += 50
	pontos_label.text = "Pontos: " + str(pontos)

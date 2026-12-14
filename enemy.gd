extends CharacterBody3D

signal morreu

@onready var modelo = $Modelo

var velocidade = 2.0
var gravidade = 12.0
var vida = 1
var player = null
var mat_vermelho = StandardMaterial3D.new()

func _ready():
	player = get_tree().get_first_node_in_group("player")
	mat_vermelho.albedo_color = Color.RED

func _physics_process(delta):
	# gravidade
	if not is_on_floor():
		velocity.y -= gravidade * delta

	# movimento
	if player:
		var direcao = (player.global_position - global_position)
		direcao.y = 0
		direcao = direcao.normalized()
		velocity.x = direcao.x * velocidade
		velocity.z = direcao.z * velocidade
		look_at(Vector3(player.global_position.x, global_position.y, player.global_position.z), Vector3.UP, true)

	move_and_slide()

func levar_tiro():
	if vida <= 0:
		return
	vida -= 1

	# piscar
	var malhas = modelo.find_children("", "MeshInstance3D", true, false)
	for m in malhas:
		m.material_override = mat_vermelho

	if vida <= 0:
		$CollisionShape3D.disabled = true
		morreu.emit()
		await get_tree().create_timer(0.08).timeout
		queue_free()
		return

	await get_tree().create_timer(0.1).timeout
	for m in malhas:
		m.material_override = null

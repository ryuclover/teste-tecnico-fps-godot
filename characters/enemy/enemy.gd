class_name Enemy
extends CharacterBody3D


signal morreu

const FLASH_MORTE_DURACAO: float = 0.08
const FLASH_DANO_DURACAO: float = 0.1

var velocidade: float = 2.0
var gravidade: float = 12.0
var vida: int = 1
var player: Node3D = null
var mat_vermelho: StandardMaterial3D = StandardMaterial3D.new()
var malhas: Array[Node] = []

@onready var modelo: Node3D = $Modelo
@onready var colisao: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	player = get_tree().get_first_node_in_group("player") as Node3D
	mat_vermelho.albedo_color = Color.RED
	malhas = modelo.find_children("", "MeshInstance3D", true, false)


func _physics_process(delta: float) -> void:
	# gravidade
	if not is_on_floor():
		velocity.y -= gravidade * delta

	# movimento
	if player:
		var direcao: Vector3 = player.global_position - global_position
		direcao.y = 0
		if direcao.length_squared() > 0.001:
			direcao = direcao.normalized()
			velocity.x = direcao.x * velocidade
			velocity.z = direcao.z * velocidade
			var alvo_olhar: Vector3 = Vector3(
				player.global_position.x,
				global_position.y,
				player.global_position.z
			)
			look_at(alvo_olhar, Vector3.UP, true)

	move_and_slide()


func levar_tiro() -> void:
	if vida <= 0:
		return
	vida -= 1

	# piscar
	for m: MeshInstance3D in malhas:
		m.material_override = mat_vermelho

	if vida <= 0:
		colisao.disabled = true
		morreu.emit()
		await get_tree().create_timer(FLASH_MORTE_DURACAO).timeout
		if is_inside_tree():
			queue_free()
		return

	await get_tree().create_timer(FLASH_DANO_DURACAO).timeout
	if not is_inside_tree():
		return
	for m: MeshInstance3D in malhas:
		m.material_override = null

class_name Player
extends CharacterBody3D


const ALTURA_CABECA_NORMAL: float = 1.6
const ALTURA_CABECA_AGACHADO: float = 0.9
const ALTURA_COLISAO_NORMAL: float = 2.0
const ALTURA_COLISAO_AGACHADO: float = 1.0
const VELOCIDADE_AGACHAR: float = 10.0

var velocidade: float = 6.0
var velocidade_agachado: float = 3.0
var aceleracao: float = 12.0
var desacelerar: float = 18.0
var forca_pulo: float = 6.0
var gravidade: float = 12.0
var sensibilidade: float = 0.003

@onready var head: Node3D = $head
@onready var colisao: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	var mouse_solto: bool = Input.get_mouse_mode() == Input.MOUSE_MODE_VISIBLE
	if event is InputEventMouseButton and event.pressed and mouse_solto:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

	var mouse_preso: bool = Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and mouse_preso:
		rotate_y(-event.relative.x * sensibilidade)
		head.rotate_x(-event.relative.y * sensibilidade)
		head.rotation.x = clamp(head.rotation.x, deg_to_rad(-85), deg_to_rad(85))


func _physics_process(delta: float) -> void:
	# pulo
	if not is_on_floor():
		velocity.y -= gravidade * delta
	elif Input.is_action_just_pressed("pular"):
		velocity.y = forca_pulo

	# agachar
	var vel_atual: float = velocidade
	var capsula: CapsuleShape3D = colisao.shape as CapsuleShape3D
	if Input.is_action_pressed("agachar"):
		vel_atual = velocidade_agachado
		head.position.y = lerp(head.position.y, ALTURA_CABECA_AGACHADO, VELOCIDADE_AGACHAR * delta)
		capsula.height = lerp(capsula.height, ALTURA_COLISAO_AGACHADO, VELOCIDADE_AGACHAR * delta)
		colisao.position.y = lerp(colisao.position.y, 0.5, VELOCIDADE_AGACHAR * delta)
	else:
		head.position.y = lerp(head.position.y, ALTURA_CABECA_NORMAL, VELOCIDADE_AGACHAR * delta)
		capsula.height = lerp(capsula.height, ALTURA_COLISAO_NORMAL, VELOCIDADE_AGACHAR * delta)
		colisao.position.y = lerp(colisao.position.y, 1.0, VELOCIDADE_AGACHAR * delta)

	# direcao
	var input_dir: Vector2 = Input.get_vector("esquerda", "direita", "frente", "tras")
	var direcao: Vector3 = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()

	# movimento
	if direcao:
		velocity.x = lerp(velocity.x, direcao.x * vel_atual, aceleracao * delta)
		velocity.z = lerp(velocity.z, direcao.z * vel_atual, aceleracao * delta)
	else:
		velocity.x = lerp(velocity.x, 0.0, desacelerar * delta)
		velocity.z = lerp(velocity.z, 0.0, desacelerar * delta)

	move_and_slide()

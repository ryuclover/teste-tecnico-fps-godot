class_name Arma
extends Node3D


signal arma_trocada(nome_arma: String)

enum TipoArma {
	PISTOLA,
	SUBMETRALHADORA,
	SHOTGUN,
}

const FEIXE_DURACAO: float = 0.05
const ALCANCE_TIRO: float = 50.0
const ARMAS: Dictionary = {
	TipoArma.PISTOLA: {
		"nome": "Pistola",
		"automatica": false,
		"cadencia": 0.25,
		"dano": 1,
		"dano_headshot": 3,
		"projeteis": 1,
		"espalhamento": 0.0,
		"pitch": 1.0,
	},
	TipoArma.SUBMETRALHADORA: {
		"nome": "Submetralhadora",
		"automatica": true,
		"cadencia": 0.1,
		"dano": 1,
		"dano_headshot": 2,
		"projeteis": 1,
		"espalhamento": 0.025,
		"pitch": 1.2,
	},
	TipoArma.SHOTGUN: {
		"nome": "Shotgun",
		"automatica": false,
		"cadencia": 0.7,
		"dano": 1,
		"dano_headshot": 2,
		"projeteis": 5,
		"espalhamento": 0.07,
		"pitch": 0.75,
	},
}

@export var raycast: RayCast3D
@export var tiro: MeshInstance3D
@export var dono: CollisionObject3D

var arma_atual: TipoArma = TipoArma.PISTOLA
var _cooldown: float = 0.0
var _tiro_id: int = 0

@onready var som: AudioStreamPlayer = $AudioStreamPlayer
@onready var modelos: Dictionary = {
	TipoArma.PISTOLA: $Pistola,
	TipoArma.SUBMETRALHADORA: $Submetralhadora,
	TipoArma.SHOTGUN: $Shotgun,
}


func _ready() -> void:
	if raycast and dono:
		raycast.add_exception(dono)
	_selecionar_arma(TipoArma.PISTOLA)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("arma_1"):
		_selecionar_arma(TipoArma.PISTOLA)
	elif event.is_action_pressed("arma_2"):
		_selecionar_arma(TipoArma.SUBMETRALHADORA)
	elif event.is_action_pressed("arma_3"):
		_selecionar_arma(TipoArma.SHOTGUN)
	elif event is InputEventMouseButton and event.pressed:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_selecionar_arma((arma_atual + 1) % 3 as TipoArma)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_selecionar_arma((arma_atual + 2) % 3 as TipoArma)


func _physics_process(delta: float) -> void:
	if _cooldown > 0.0:
		_cooldown -= delta

	var mouse_preso: bool = Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED
	if not mouse_preso or _cooldown > 0.0:
		return

	var dados: Dictionary = ARMAS[arma_atual]
	var quer_atirar: bool = false
	if dados["automatica"]:
		quer_atirar = Input.is_action_pressed("atirar")
	else:
		quer_atirar = Input.is_action_just_pressed("atirar")

	if quer_atirar:
		atirar()


func _selecionar_arma(tipo: TipoArma) -> void:
	arma_atual = tipo
	for chave: TipoArma in modelos:
		var modelo_no: Node3D = modelos[chave] as Node3D
		modelo_no.visible = (chave == arma_atual)
	var nome: String = ARMAS[arma_atual]["nome"]
	arma_trocada.emit(nome)


func atirar() -> void:
	var dados: Dictionary = ARMAS[arma_atual]
	_cooldown = dados["cadencia"]

	# som
	som.pitch_scale = dados["pitch"]
	som.play()

	# tiro
	var projeteis: int = dados["projeteis"]
	var esp: float = dados["espalhamento"]
	for i: int in range(projeteis):
		var offset_x: float = randf_range(-esp, esp) * ALCANCE_TIRO
		var offset_y: float = randf_range(-esp, esp) * ALCANCE_TIRO
		raycast.target_position = Vector3(offset_x, offset_y, -ALCANCE_TIRO)
		raycast.force_raycast_update()
		_aplicar_acerto(dados["dano"], dados["dano_headshot"])

	raycast.target_position = Vector3(0.0, 0.0, -ALCANCE_TIRO)

	# feixe
	_tiro_id += 1
	var id_atual: int = _tiro_id
	tiro.visible = true
	await get_tree().create_timer(FEIXE_DURACAO).timeout
	if is_inside_tree() and id_atual == _tiro_id:
		tiro.visible = false


func _aplicar_acerto(dano: int, dano_headshot: int) -> void:
	if not raycast.is_colliding():
		return
	var alvo: Object = raycast.get_collider()
	if alvo and alvo.is_in_group("headshot"):
		var inimigo: Node = (alvo as Node).get_parent()
		if inimigo and inimigo.has_method("levar_tiro"):
			inimigo.levar_tiro(dano_headshot)
	elif alvo and alvo.has_method("levar_tiro"):
		alvo.levar_tiro(dano)

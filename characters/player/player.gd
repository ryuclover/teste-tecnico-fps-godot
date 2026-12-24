class_name Player
extends CharacterBody3D


signal vida_alterada(nova_vida: int)
signal morreu

const CENA_ANIMACOES: PackedScene = preload("res://assets/characters/animations/UAL1_Standard.glb")
const VIDA_MAXIMA: int = 100
const ALTURA_CABECA_NORMAL: float = 1.6
const ALTURA_CABECA_AGACHADO: float = 0.9
const ALTURA_COLISAO_NORMAL: float = 2.0
const ALTURA_COLISAO_AGACHADO: float = 1.0
const VELOCIDADE_AGACHAR: float = 10.0
const LIMITE_ANGULO_CAMERA: float = 85.0
const FATOR_SENS_MIRA: float = 0.55
const FATOR_VEL_MIRA: float = 0.72
const BOB_FREQUENCIA: float = 10.0
const BOB_AMPLITUDE: float = 0.045
const BOB_AMPLITUDE_MIRA: float = 0.012
const VELOCIDADE_BOB_LERP: float = 10.0
const INTERVALO_PASSO: float = 0.42
const INTERVALO_PASSO_AGACHADO: float = 0.62
const ATRASO_PASSO_PARADO: float = 0.08

@export var velocidade: float = 6.0
@export var velocidade_agachado: float = 3.0
@export var aceleracao: float = 12.0
@export var desacelerar: float = 18.0
@export var forca_pulo: float = 6.0
@export var gravidade: float = 12.0
@export var sensibilidade: float = 0.003
@export var fov_base: float = 75.0

var vida: int = VIDA_MAXIMA
var mirando: bool = false
var _tempo_bob: float = 0.0
var _tempo_passo: float = 0.0
var _anim_player: AnimationPlayer = null
var _anim_atual: String = ""

@onready var head: Node3D = $head
@onready var camera: Camera3D = $head/Camera3D
@onready var colisao: CollisionShape3D = $CollisionShape3D
@onready var arma: Arma = $head/Camera3D/arma
@onready var som_passos: AudioStreamPlayer = $SomPassos
@onready var som_dano: AudioStreamPlayer = $SomDano
@onready var modelo: Node3D = $Modelo


func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	camera.fov = fov_base
	arma.mira_alterada.connect(_on_mira_alterada)
	_iniciar_animacoes()
	var malhas: Array[Node] = modelo.find_children("", "MeshInstance3D", true, false)
	for m: MeshInstance3D in malhas:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


func _unhandled_input(event: InputEvent) -> void:
	var mouse_preso: bool = Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and mouse_preso:
		var sens: float = sensibilidade * (FATOR_SENS_MIRA if mirando else 1.0)
		var mov: InputEventMouseMotion = event as InputEventMouseMotion
		rotate_y(-mov.relative.x * sens)
		head.rotate_x(-mov.relative.y * sens)
		var lim: float = deg_to_rad(LIMITE_ANGULO_CAMERA)
		head.rotation.x = clamp(head.rotation.x, -lim, lim)
		arma.registrar_sway(mov.relative)


func _physics_process(delta: float) -> void:
	# pulo
	if not is_on_floor():
		velocity.y -= gravidade * delta
	elif Input.is_action_just_pressed("pular"):
		velocity.y = forca_pulo

	# agachar
	var agachado: bool = Input.is_action_pressed("agachar")
	var vel_atual: float = velocidade_agachado if agachado else velocidade
	if mirando:
		vel_atual *= FATOR_VEL_MIRA
	var capsula: CapsuleShape3D = colisao.shape as CapsuleShape3D
	if agachado:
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
	_atualizar_bob_e_passos(delta, direcao.length() > 0.1, agachado)
	_atualizar_animacao(direcao.length() > 0.1, agachado)


func levar_dano(quantidade: int) -> void:
	if vida <= 0:
		return
	vida = max(0, vida - quantidade)
	som_dano.pitch_scale = randf_range(0.92, 1.08)
	som_dano.play()
	vida_alterada.emit(vida)
	if vida <= 0:
		morreu.emit()


func _iniciar_animacoes() -> void:
	var skeletons: Array[Node] = modelo.find_children("", "Skeleton3D", true, false)
	if skeletons.is_empty():
		return
	var skel: Skeleton3D = skeletons[0] as Skeleton3D
	var temp: Node = CENA_ANIMACOES.instantiate()
	var players: Array[Node] = temp.find_children("", "AnimationPlayer", true, false)
	if players.is_empty():
		temp.free()
		return

	var origem: AnimationPlayer = players[0] as AnimationPlayer
	var lib: AnimationLibrary = AnimationLibrary.new()
	var desejadas: Array[String] = ["Idle", "Walk", "Crouch_Idle", "Crouch_Fwd", "Jump"]

	for nome: String in desejadas:
		if not origem.has_animation(nome):
			continue
		var anim: Animation = origem.get_animation(nome).duplicate() as Animation
		if nome != "Jump":
			anim.loop_mode = Animation.LOOP_LINEAR
		for i: int in range(anim.get_track_count()):
			var caminho: String = str(anim.track_get_path(i))
			var partes: PackedStringArray = caminho.split(":")
			if partes.size() >= 2:
				anim.track_set_path(i, NodePath(skel.name + ":" + partes[1]))
		lib.add_animation(nome, anim)

	if lib.get_animation_list().is_empty():
		temp.free()
		return

	_anim_player = AnimationPlayer.new()
	_anim_player.root_node = NodePath("..")
	_anim_player.add_animation_library("", lib)
	skel.get_parent().add_child(_anim_player)
	temp.free()
	_tocar_animacao("Idle")


func _tocar_animacao(nome: String) -> void:
	if not _anim_player or _anim_atual == nome:
		return
	if not _anim_player.has_animation(nome):
		return
	_anim_atual = nome
	_anim_player.play(nome, 0.15)


func _atualizar_bob_e_passos(delta: float, movendo: bool, agachado: bool) -> void:
	if is_on_floor() and movendo:
		var freq: float = BOB_FREQUENCIA * (0.65 if agachado else 1.0)
		var amp: float = BOB_AMPLITUDE_MIRA if mirando else BOB_AMPLITUDE
		_tempo_bob += delta * freq
		var bob_y: float = sin(_tempo_bob) * amp
		camera.position.y = lerp(camera.position.y, bob_y, VELOCIDADE_BOB_LERP * delta)
		arma.definir_balanco(Vector2(cos(_tempo_bob * 0.5) * 0.012, sin(_tempo_bob) * 0.01))

		_tempo_passo -= delta
		if _tempo_passo <= 0.0:
			som_passos.pitch_scale = randf_range(0.88, 1.12)
			som_passos.play()
			_tempo_passo = INTERVALO_PASSO_AGACHADO if agachado else INTERVALO_PASSO
	else:
		camera.position.y = lerp(camera.position.y, 0.0, VELOCIDADE_BOB_LERP * delta)
		arma.definir_balanco(Vector2.ZERO)
		_tempo_passo = ATRASO_PASSO_PARADO


func _atualizar_animacao(movendo: bool, agachado: bool) -> void:
	if not is_on_floor():
		_tocar_animacao("Jump")
	elif agachado:
		_tocar_animacao("Crouch_Fwd" if movendo else "Crouch_Idle")
	else:
		_tocar_animacao("Walk" if movendo else "Idle")


func _on_mira_alterada(esta_mirando: bool) -> void:
	mirando = esta_mirando

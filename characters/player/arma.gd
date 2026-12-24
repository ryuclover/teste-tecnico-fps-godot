class_name Arma
extends Node3D


signal arma_trocada(nome_arma: String)
signal mira_alterada(mirando: bool)
signal acertou_alvo(foi_headshot: bool)

enum TipoArma {
	PISTOLA,
	SUBMETRALHADORA,
	SHOTGUN,
}

const CENA_ANIMACOES: PackedScene = preload("res://assets/characters/animations/UAL1_Standard.glb")
const FEIXE_DURACAO: float = 0.05
const ALCANCE_TIRO: float = 55.0
const FATOR_ESPALHAMENTO_MIRA: float = 0.35
const REDUCAO_FOV_MIRA: float = 18.0
const VELOCIDADE_MIRA: float = 14.0
const VELOCIDADE_RECUO: float = 14.0
const VELOCIDADE_SWAY: float = 8.0
const FATOR_SWAY_MOUSE: float = 0.0012
const FATOR_SWAY_MIRA: float = 0.2
const SWAY_MAXIMO: float = 0.035
const ESCALA_OCULTA: Vector3 = Vector3(0.001, 0.001, 0.001)
const ARMAS: Dictionary = {
	TipoArma.PISTOLA: {
		"nome": "Pistola",
		"automatica": false,
		"cadencia": 0.24,
		"dano": 1,
		"dano_headshot": 3,
		"projeteis": 1,
		"espalhamento": 0.0,
		"pitch": 1.05,
		"recuo_z": 0.06,
		"recuo_x": 0.14,
		"pos_normal": Vector3(0.08, -0.04, -0.08),
		"pos_mira": Vector3(-0.04, 0.04, 0.04),
		"offset_mao": Vector3(0.0, 0.02, -0.04),
		"muzzle": Vector3(0.0, 0.045, -0.36),
	},
	TipoArma.SUBMETRALHADORA: {
		"nome": "Submetralhadora",
		"automatica": true,
		"cadencia": 0.095,
		"dano": 1,
		"dano_headshot": 2,
		"projeteis": 1,
		"espalhamento": 0.025,
		"pitch": 1.25,
		"recuo_z": 0.045,
		"recuo_x": 0.08,
		"pos_normal": Vector3(0.08, -0.05, -0.08),
		"pos_mira": Vector3(-0.04, 0.02, 0.04),
		"offset_mao": Vector3(0.0, 0.01, -0.08),
		"muzzle": Vector3(0.0, 0.04, -0.5),
	},
	TipoArma.SHOTGUN: {
		"nome": "Shotgun",
		"automatica": false,
		"cadencia": 0.68,
		"dano": 1,
		"dano_headshot": 2,
		"projeteis": 6,
		"espalhamento": 0.075,
		"pitch": 0.72,
		"recuo_z": 0.12,
		"recuo_x": 0.24,
		"pos_normal": Vector3(0.1, -0.06, -0.06),
		"pos_mira": Vector3(-0.04, 0.03, 0.04),
		"offset_mao": Vector3(0.0, 0.01, -0.14),
		"muzzle": Vector3(0.0, 0.045, -0.72),
	},
}

@export var raycast: RayCast3D
@export var tiro: MeshInstance3D
@export var dono: CollisionObject3D
@export var camera: Camera3D

var arma_atual: TipoArma = TipoArma.PISTOLA
var _cooldown: float = 0.0
var _tiro_id: int = 0
var _mirando: bool = false
var _recuo_z: float = 0.0
var _recuo_x: float = 0.0
var _sway: Vector2 = Vector2.ZERO
var _balanco: Vector2 = Vector2.ZERO
var _skel_bracos: Skeleton3D = null
var _anim_bracos: AnimationPlayer = null
var _idx_hand_r: int = -1
var _idx_head: int = -1
var _idx_neck: int = -1

@onready var som: AudioStreamPlayer = $AudioStreamPlayer
@onready var som_troca: AudioStreamPlayer = $SomTroca
@onready var bracos_player: Node3D = $BracosPlayer
@onready var suporte_arma: Node3D = $SuporteArma
@onready var muzzle_flash: MeshInstance3D = $SuporteArma/MuzzleFlash
@onready var muzzle_light: OmniLight3D = $SuporteArma/MuzzleLight
@onready var modelos: Dictionary = {
	TipoArma.PISTOLA: $SuporteArma/Pistola,
	TipoArma.SUBMETRALHADORA: $SuporteArma/Submetralhadora,
	TipoArma.SHOTGUN: $SuporteArma/Shotgun,
}


func _ready() -> void:
	if raycast and dono:
		raycast.add_exception(dono)
	_iniciar_bracos()
	_selecionar_arma(TipoArma.PISTOLA, false)


func _unhandled_input(event: InputEvent) -> void:
	var mouse_preso: bool = Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED
	if not mouse_preso:
		return

	if event.is_action_pressed("arma_1"):
		_selecionar_arma(TipoArma.PISTOLA, true)
	elif event.is_action_pressed("arma_2"):
		_selecionar_arma(TipoArma.SUBMETRALHADORA, true)
	elif event.is_action_pressed("arma_3"):
		_selecionar_arma(TipoArma.SHOTGUN, true)
	elif event is InputEventMouseButton and event.pressed:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_selecionar_arma((arma_atual + 1) % 3 as TipoArma, true)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_selecionar_arma((arma_atual + 2) % 3 as TipoArma, true)


func _process(delta: float) -> void:
	_atualizar_pose(delta)
	_atualizar_suporte_mao()


func _physics_process(delta: float) -> void:
	if _cooldown > 0.0:
		_cooldown -= delta

	var mouse_preso: bool = Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED
	var quer_mirar: bool = mouse_preso and Input.is_action_pressed("mirar")
	if quer_mirar != _mirando:
		_mirando = quer_mirar
		mira_alterada.emit(_mirando)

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


func registrar_sway(relativo: Vector2) -> void:
	var x: float = clamp(-relativo.x * FATOR_SWAY_MOUSE, -SWAY_MAXIMO, SWAY_MAXIMO)
	var y: float = clamp(relativo.y * FATOR_SWAY_MOUSE, -SWAY_MAXIMO, SWAY_MAXIMO)
	_sway = Vector2(x, y)


func definir_balanco(valor: Vector2) -> void:
	_balanco = valor


func atirar() -> void:
	var dados: Dictionary = ARMAS[arma_atual]
	_cooldown = dados["cadencia"]
	_recuo_z = dados["recuo_z"]
	_recuo_x = dados["recuo_x"]

	if _anim_bracos and _anim_bracos.has_animation("Pistol_Shoot"):
		_anim_bracos.stop()
		_anim_bracos.play("Pistol_Shoot")

	# som
	som.pitch_scale = float(dados["pitch"]) * randf_range(0.95, 1.05)
	som.play()

	# tiro
	var projeteis: int = dados["projeteis"]
	var esp: float = float(dados["espalhamento"])
	if _mirando:
		esp *= FATOR_ESPALHAMENTO_MIRA

	var acertou: bool = false
	var deu_headshot: bool = false
	for i: int in range(projeteis):
		var offset_x: float = randf_range(-esp, esp) * ALCANCE_TIRO
		var offset_y: float = randf_range(-esp, esp) * ALCANCE_TIRO
		raycast.target_position = Vector3(offset_x, offset_y, -ALCANCE_TIRO)
		raycast.force_raycast_update()
		var resultado: int = _aplicar_acerto(dados["dano"], dados["dano_headshot"])
		if resultado == 2:
			acertou = true
			deu_headshot = true
		elif resultado == 1:
			acertou = true

	raycast.target_position = Vector3(0.0, 0.0, -ALCANCE_TIRO)
	if acertou:
		acertou_alvo.emit(deu_headshot)

	# feixe
	_tiro_id += 1
	var id_atual: int = _tiro_id
	var pos_ponta: Vector3 = position + suporte_arma.position + (dados["muzzle"] as Vector3)
	tiro.position = Vector3(pos_ponta.x, pos_ponta.y, pos_ponta.z - (ALCANCE_TIRO * 0.5))
	tiro.visible = true
	muzzle_flash.visible = true
	muzzle_light.visible = true
	await get_tree().create_timer(FEIXE_DURACAO).timeout
	if is_inside_tree() and id_atual == _tiro_id:
		tiro.visible = false
		muzzle_flash.visible = false
		muzzle_light.visible = false


func _iniciar_bracos() -> void:
	var malhas: Array[Node] = bracos_player.find_children("", "MeshInstance3D", true, false)
	for m: MeshInstance3D in malhas:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var skeletons: Array[Node] = bracos_player.find_children("", "Skeleton3D", true, false)
	if skeletons.is_empty():
		return
	_skel_bracos = skeletons[0] as Skeleton3D
	_idx_hand_r = _skel_bracos.find_bone("hand_r")
	_idx_head = _skel_bracos.find_bone("Head")
	_idx_neck = _skel_bracos.find_bone("neck_01")

	var temp: Node = CENA_ANIMACOES.instantiate()
	var players: Array[Node] = temp.find_children("", "AnimationPlayer", true, false)
	if players.is_empty():
		temp.free()
		return

	var origem: AnimationPlayer = players[0] as AnimationPlayer
	var lib: AnimationLibrary = AnimationLibrary.new()
	var nomes: Array[String] = ["Pistol_Aim_Neutral", "Pistol_Shoot"]
	for nome: String in nomes:
		if not origem.has_animation(nome):
			continue
		var anim: Animation = origem.get_animation(nome).duplicate() as Animation
		if nome == "Pistol_Aim_Neutral":
			anim.loop_mode = Animation.LOOP_LINEAR
		else:
			anim.loop_mode = Animation.LOOP_NONE
		for i: int in range(anim.get_track_count()):
			var caminho: String = str(anim.track_get_path(i))
			var partes: PackedStringArray = caminho.split(":")
			if partes.size() >= 2:
				anim.track_set_path(i, NodePath(_skel_bracos.name + ":" + partes[1]))
		lib.add_animation(nome, anim)

	if lib.get_animation_list().is_empty():
		temp.free()
		return

	_anim_bracos = AnimationPlayer.new()
	_anim_bracos.root_node = NodePath("..")
	_anim_bracos.add_animation_library("", lib)
	_skel_bracos.get_parent().add_child(_anim_bracos)
	_anim_bracos.animation_finished.connect(_on_anim_bracos_finished)
	temp.free()
	if _anim_bracos.has_animation("Pistol_Aim_Neutral"):
		_anim_bracos.play("Pistol_Aim_Neutral")


func _on_anim_bracos_finished(anim_name: StringName) -> void:
	if anim_name == &"Pistol_Shoot" and _anim_bracos.has_animation("Pistol_Aim_Neutral"):
		_anim_bracos.play("Pistol_Aim_Neutral", 0.08)


func _atualizar_suporte_mao() -> void:
	if not _skel_bracos:
		return
	if _idx_head >= 0:
		_skel_bracos.set_bone_pose_scale(_idx_head, ESCALA_OCULTA)
	if _idx_neck >= 0:
		_skel_bracos.set_bone_pose_scale(_idx_neck, ESCALA_OCULTA)
	if _idx_hand_r >= 0:
		var pose_mao: Transform3D = _skel_bracos.get_bone_global_pose(_idx_hand_r)
		var pos_mao_mundo: Vector3 = _skel_bracos.to_global(pose_mao.origin)
		var pos_mao_local: Vector3 = to_local(pos_mao_mundo)
		var offset_mao: Vector3 = ARMAS[arma_atual]["offset_mao"] as Vector3
		suporte_arma.position = pos_mao_local + offset_mao
		suporte_arma.rotation = Vector3.ZERO


func _atualizar_pose(delta: float) -> void:
	var dados: Dictionary = ARMAS[arma_atual]
	var alvo_pos: Vector3 = dados["pos_mira"] if _mirando else dados["pos_normal"]

	_recuo_z = lerp(_recuo_z, 0.0, VELOCIDADE_RECUO * delta)
	_recuo_x = lerp(_recuo_x, 0.0, VELOCIDADE_RECUO * delta)
	_sway = _sway.lerp(Vector2.ZERO, VELOCIDADE_SWAY * delta)

	var fator_sway: float = FATOR_SWAY_MIRA if _mirando else 1.0
	var offset: Vector3 = Vector3(
		_sway.x * fator_sway + _balanco.x * fator_sway,
		_sway.y * fator_sway + _balanco.y * fator_sway,
		_recuo_z
	)
	position = position.lerp(alvo_pos + offset, VELOCIDADE_MIRA * delta)
	rotation.x = lerp(rotation.x, _recuo_x, VELOCIDADE_MIRA * delta)

	if camera:
		var fov_base: float = 75.0
		if dono is Player:
			fov_base = (dono as Player).fov_base
		var fov_alvo: float = (fov_base - REDUCAO_FOV_MIRA) if _mirando else fov_base
		camera.fov = lerp(camera.fov, fov_alvo, VELOCIDADE_MIRA * delta)


func _selecionar_arma(tipo: TipoArma, tocar_som: bool) -> void:
	if tocar_som and tipo != arma_atual:
		som_troca.play()
	arma_atual = tipo
	for chave: TipoArma in modelos:
		var modelo_no: Node3D = modelos[chave] as Node3D
		modelo_no.visible = (chave == arma_atual)

	var dados: Dictionary = ARMAS[arma_atual]
	muzzle_flash.position = dados["muzzle"]
	muzzle_light.position = (dados["muzzle"] as Vector3) + Vector3(0.0, 0.03, -0.05)

	arma_trocada.emit(dados["nome"])


func _aplicar_acerto(dano: int, dano_headshot: int) -> int:
	if not raycast.is_colliding():
		return 0
	var alvo: Object = raycast.get_collider()
	if alvo and alvo.is_in_group("headshot"):
		var inimigo: Node = (alvo as Node).get_parent()
		if inimigo and inimigo.has_method("levar_tiro"):
			inimigo.levar_tiro(dano_headshot, true)
			return 2
	elif alvo and alvo.has_method("levar_tiro"):
		alvo.levar_tiro(dano, false)
		return 1
	return 0

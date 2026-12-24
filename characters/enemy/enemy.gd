class_name Enemy
extends CharacterBody3D


signal morreu(foi_headshot: bool)

enum Estado {
	PERSEGUINDO,
	ATACANDO,
	MORTO,
}

const CENA_ANIMACOES: PackedScene = preload("res://assets/characters/animations/UAL1_Standard.glb")
const TEX_PELE: Texture2D = preload("res://assets/characters/meshes/T_Superhero_Male_Dark.png")
const TEX_NORMAL: Texture2D = preload("res://assets/characters/meshes/T_Superhero_Male_Normal.png")
const TEX_ROUGH: Texture2D = preload(
	"res://assets/characters/meshes/T_Superhero_Male_Roughness.png"
)
const FLASH_DANO_DURACAO: float = 0.1
const FLASH_MORTE_DURACAO: float = 0.12
const DURACAO_MORTE: float = 1.15
const DANO_CONTATO: int = 20
const DISTANCIA_ATAQUE: float = 1.65
const INTERVALO_ATAQUE: float = 1.05
const VELOCIDADE_ANDAR: float = 2.0
const VIDA_INICIAL: int = 3
const GRAVIDADE: float = 12.0
const VELOCIDADE_ANIM_ANDAR: float = 0.85
const COR_PELE_ZUMBI: Color = Color(0.42, 0.62, 0.38, 1.0)
const COR_OLHOS_ZUMBI: Color = Color(1.0, 0.78, 0.15, 1.0)
const COR_CABELO_ZUMBI: Color = Color(0.1, 0.1, 0.1, 1.0)
const COR_FLASH_DANO: Color = Color(0.95, 0.15, 0.12, 1.0)
const COR_FLASH_HEADSHOT: Color = Color(1.0, 0.55, 0.08, 1.0)
const OSSOS_BRACOS_ZUMBI: Array[String] = [
	"clavicle_l",
	"clavicle_r",
	"upperarm_l",
	"upperarm_r",
	"lowerarm_l",
	"lowerarm_r",
	"hand_l",
	"hand_r",
]

static var _lib_animacoes: AnimationLibrary = null
static var _mat_pele: StandardMaterial3D = null
static var _mat_olhos: StandardMaterial3D = null
static var _mat_cabelo: StandardMaterial3D = null

var estado: Estado = Estado.PERSEGUINDO
var velocidade: float = VELOCIDADE_ANDAR
var vida: int = VIDA_INICIAL
var player: Node3D = null
var _mat_flash: StandardMaterial3D = StandardMaterial3D.new()
var _malhas: Array[Node] = []
var _anim_player: AnimationPlayer = null
var _tempo_ataque: float = 0.0
var _flash_id: int = 0

@onready var modelo: Node3D = $Modelo
@onready var colisao: CollisionShape3D = $CollisionShape3D
@onready var colisao_cabeca: CollisionShape3D = $HeadHitbox/CollisionShape3D
@onready var som_hit: AudioStreamPlayer3D = $SomHit
@onready var som_headshot: AudioStreamPlayer3D = $SomHeadshot
@onready var som_morte: AudioStreamPlayer3D = $SomMorte


func _ready() -> void:
	player = get_tree().get_first_node_in_group("player") as Node3D
	_mat_flash.albedo_color = COR_FLASH_DANO
	_mat_flash.emission_enabled = true
	_mat_flash.emission = COR_FLASH_DANO
	_mat_flash.emission_energy_multiplier = 0.8

	_malhas = modelo.find_children("", "MeshInstance3D", true, false)
	_aplicar_visual_zumbi()
	_configurar_animacoes()


func _physics_process(delta: float) -> void:
	if estado == Estado.MORTO:
		return

	# gravidade
	if not is_on_floor():
		velocity.y -= GRAVIDADE * delta

	if _tempo_ataque > 0.0:
		_tempo_ataque -= delta

	# movimento
	if player:
		var direcao: Vector3 = player.global_position - global_position
		direcao.y = 0.0
		var distancia: float = direcao.length()

		if distancia > 0.05:
			var dir_norm: Vector3 = direcao.normalized()
			if estado == Estado.PERSEGUINDO:
				velocity.x = dir_norm.x * velocidade
				velocity.z = dir_norm.z * velocidade
			else:
				velocity.x = 0.0
				velocity.z = 0.0

			var alvo_olhar: Vector3 = Vector3(
				player.global_position.x,
				global_position.y,
				player.global_position.z
			)
			look_at(alvo_olhar, Vector3.UP, true)

		if distancia <= DISTANCIA_ATAQUE and _tempo_ataque <= 0.0:
			_executar_ataque()
		elif estado == Estado.ATACANDO and _tempo_ataque <= INTERVALO_ATAQUE * 0.45:
			estado = Estado.PERSEGUINDO
			if _anim_player and _anim_player.has_animation("Walk"):
				_anim_player.play("Walk", 0.15, VELOCIDADE_ANIM_ANDAR)

	move_and_slide()


func levar_tiro(dano: int = 1, foi_headshot: bool = false) -> void:
	if estado == Estado.MORTO:
		return
	vida -= dano

	if foi_headshot:
		som_headshot.play()
		_mat_flash.albedo_color = COR_FLASH_HEADSHOT
		_mat_flash.emission = COR_FLASH_HEADSHOT
	else:
		som_hit.play()
		_mat_flash.albedo_color = COR_FLASH_DANO
		_mat_flash.emission = COR_FLASH_DANO

	_piscar()

	if vida <= 0:
		_morrer(foi_headshot)


func _aplicar_visual_zumbi() -> void:
	if _mat_pele == null:
		_mat_pele = StandardMaterial3D.new()
		_mat_pele.albedo_texture = TEX_PELE
		_mat_pele.albedo_color = COR_PELE_ZUMBI
		_mat_pele.normal_enabled = true
		_mat_pele.normal_texture = TEX_NORMAL
		_mat_pele.roughness_texture = TEX_ROUGH

		_mat_olhos = StandardMaterial3D.new()
		_mat_olhos.albedo_color = COR_OLHOS_ZUMBI
		_mat_olhos.emission_enabled = true
		_mat_olhos.emission = COR_OLHOS_ZUMBI
		_mat_olhos.emission_energy_multiplier = 3.2

		_mat_cabelo = StandardMaterial3D.new()
		_mat_cabelo.albedo_color = COR_CABELO_ZUMBI
		_mat_cabelo.roughness = 0.9

	for m: MeshInstance3D in _malhas:
		if not m.mesh:
			continue
		var mat_orig: Material = m.mesh.surface_get_material(0)
		var nome_mat: String = mat_orig.resource_name.to_lower() if mat_orig else ""
		var nome_no: String = m.name.to_lower()
		if "eye" in nome_mat or "eye" in nome_no:
			m.set_surface_override_material(0, _mat_olhos)
		elif "hair" in nome_mat or "hair" in nome_no or nome_no == "face":
			m.set_surface_override_material(0, _mat_cabelo)
		else:
			m.set_surface_override_material(0, _mat_pele)


func _configurar_animacoes() -> void:
	var skeletons: Array[Node] = modelo.find_children("", "Skeleton3D", true, false)
	if skeletons.is_empty():
		return
	var skel: Skeleton3D = skeletons[0] as Skeleton3D
	var lib: AnimationLibrary = _obter_lib_animacoes(skel.name)
	if lib == null or lib.get_animation_list().is_empty():
		return

	_anim_player = AnimationPlayer.new()
	_anim_player.root_node = NodePath("..")
	_anim_player.add_animation_library("", lib)
	skel.get_parent().add_child(_anim_player)

	if _anim_player.has_animation("Walk"):
		_anim_player.play("Walk", -1.0, VELOCIDADE_ANIM_ANDAR)


func _obter_lib_animacoes(skel_name: String) -> AnimationLibrary:
	if _lib_animacoes != null:
		return _lib_animacoes

	var temp: Node = CENA_ANIMACOES.instantiate()
	var players: Array[Node] = temp.find_children("", "AnimationPlayer", true, false)
	if players.is_empty():
		temp.free()
		return null

	var origem: AnimationPlayer = players[0] as AnimationPlayer
	var push_anim: Animation = null
	if origem.has_animation("Push"):
		push_anim = origem.get_animation("Push")

	var lib: AnimationLibrary = AnimationLibrary.new()
	var nomes: Array[String] = ["Walk", "Punch_Jab", "Death01"]
	for nome: String in nomes:
		if not origem.has_animation(nome):
			continue
		var anim: Animation = origem.get_animation(nome).duplicate() as Animation
		anim.loop_mode = Animation.LOOP_LINEAR if nome == "Walk" else Animation.LOOP_NONE
		for i: int in range(anim.get_track_count()):
			var caminho: String = str(anim.track_get_path(i))
			var partes: PackedStringArray = caminho.split(":")
			if partes.size() >= 2:
				var osso: String = partes[1]
				anim.track_set_path(i, NodePath(skel_name + ":" + osso))
				if nome == "Walk" and push_anim and osso in OSSOS_BRACOS_ZUMBI:
					_aplicar_pose_braco_zumbi(anim, i, push_anim, osso)
		lib.add_animation(nome, anim)

	temp.free()
	_lib_animacoes = lib
	return _lib_animacoes


func _aplicar_pose_braco_zumbi(
	walk_anim: Animation,
	track_idx: int,
	push_anim: Animation,
	osso: String
) -> void:
	if walk_anim.track_get_type(track_idx) != Animation.TYPE_ROTATION_3D:
		return
	for p_idx: int in range(push_anim.get_track_count()):
		if push_anim.track_get_type(p_idx) != Animation.TYPE_ROTATION_3D:
			continue
		var p_partes: PackedStringArray = str(push_anim.track_get_path(p_idx)).split(":")
		if p_partes.size() >= 2 and p_partes[1] == osso:
			if push_anim.track_get_key_count(p_idx) > 0:
				var rot_zumbi: Quaternion = push_anim.track_get_key_value(p_idx, 0) as Quaternion
				for k: int in range(walk_anim.track_get_key_count(track_idx)):
					walk_anim.track_set_key_value(track_idx, k, rot_zumbi)
			return


func _executar_ataque() -> void:
	estado = Estado.ATACANDO
	_tempo_ataque = INTERVALO_ATAQUE
	if _anim_player and _anim_player.has_animation("Punch_Jab"):
		_anim_player.play("Punch_Jab", 0.1)
	if player and player.has_method("levar_dano"):
		player.levar_dano(DANO_CONTATO)


func _piscar() -> void:
	_flash_id += 1
	var id_atual: int = _flash_id
	for m: MeshInstance3D in _malhas:
		m.material_override = _mat_flash
	var duracao: float = FLASH_MORTE_DURACAO if vida <= 0 else FLASH_DANO_DURACAO
	await get_tree().create_timer(duracao).timeout
	if not is_inside_tree() or id_atual != _flash_id:
		return
	for m: MeshInstance3D in _malhas:
		m.material_override = null


func _morrer(foi_headshot: bool) -> void:
	estado = Estado.MORTO
	velocity = Vector3.ZERO
	colisao.disabled = true
	colisao_cabeca.disabled = true
	som_morte.play()
	morreu.emit(foi_headshot)

	if _anim_player and _anim_player.has_animation("Death01"):
		_anim_player.play("Death01", 0.1)

	await get_tree().create_timer(DURACAO_MORTE).timeout
	if is_inside_tree():
		queue_free()

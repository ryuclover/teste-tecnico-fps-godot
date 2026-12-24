class_name Enemy
extends CharacterBody3D


signal morreu

const CENA_ANIMACOES: PackedScene = preload("res://assets/characters/animations/UAL1_Standard.glb")
const FLASH_MORTE_DURACAO: float = 0.08
const FLASH_DANO_DURACAO: float = 0.1
const DANO_CONTATO: int = 20
const DISTANCIA_ATAQUE: float = 1.6
const INTERVALO_ATAQUE: float = 1.0

var velocidade: float = 2.0
var gravidade: float = 12.0
var vida: int = 3
var player: Node3D = null
var mat_vermelho: StandardMaterial3D = StandardMaterial3D.new()
var malhas: Array[Node] = []
var _tempo_ataque: float = 0.0

@onready var modelo: Node3D = $Modelo
@onready var colisao: CollisionShape3D = $CollisionShape3D
@onready var colisao_cabeca: CollisionShape3D = $HeadHitbox/CollisionShape3D


func _ready() -> void:
	player = get_tree().get_first_node_in_group("player") as Node3D
	mat_vermelho.albedo_color = Color.RED
	malhas = modelo.find_children("", "MeshInstance3D", true, false)
	_iniciar_animacao()


func _iniciar_animacao() -> void:
	var skeletons: Array[Node] = modelo.find_children("", "Skeleton3D", true, false)
	if skeletons.is_empty():
		push_warning("Skeleton3D nao encontrado no inimigo")
		return
	var skel_inimigo: Skeleton3D = skeletons[0] as Skeleton3D
	var temp_anim: Node = CENA_ANIMACOES.instantiate()
	var anim_players: Array[Node] = temp_anim.find_children("", "AnimationPlayer", true, false)
	if anim_players.is_empty():
		push_warning("AnimationPlayer nao encontrado em UAL1_Standard")
		temp_anim.free()
		return

	var anim_origem: AnimationPlayer = anim_players[0] as AnimationPlayer
	var nome_anim: String = "Walk"
	if not anim_origem.has_animation(nome_anim):
		var lista: PackedStringArray = anim_origem.get_animation_list()
		push_warning("Walk_Loop nao encontrada. Disponiveis: " + str(lista))
		temp_anim.free()
		return

	var anim: Animation = anim_origem.get_animation(nome_anim).duplicate() as Animation
	anim.loop_mode = Animation.LOOP_LINEAR
	for i: int in range(anim.get_track_count()):
		var caminho: String = str(anim.track_get_path(i))
		var partes: PackedStringArray = caminho.split(":")
		if partes.size() >= 2:
			anim.track_set_path(i, NodePath(skel_inimigo.name + ":" + partes[1]))

	var lib: AnimationLibrary = AnimationLibrary.new()
	lib.add_animation(nome_anim, anim)

	var anim_player: AnimationPlayer = AnimationPlayer.new()
	anim_player.root_node = NodePath("..")
	anim_player.add_animation_library("", lib)
	skel_inimigo.get_parent().add_child(anim_player)
	anim_player.play(nome_anim)
	temp_anim.free()


func _physics_process(delta: float) -> void:
	# gravidade
	if not is_on_floor():
		velocity.y -= gravidade * delta

	if _tempo_ataque > 0.0:
		_tempo_ataque -= delta

	# movimento
	if player and vida > 0:
		var direcao: Vector3 = player.global_position - global_position
		direcao.y = 0
		var distancia: float = direcao.length()
		if distancia > 0.03:
			direcao = direcao.normalized()
			velocity.x = direcao.x * velocidade
			velocity.z = direcao.z * velocidade
			var alvo_olhar: Vector3 = Vector3(
				player.global_position.x,
				global_position.y,
				player.global_position.z
			)
			look_at(alvo_olhar, Vector3.UP, true)

		if distancia <= DISTANCIA_ATAQUE and _tempo_ataque <= 0.0:
			if player.has_method("levar_dano"):
				player.levar_dano(DANO_CONTATO)
			_tempo_ataque = INTERVALO_ATAQUE

	move_and_slide()


func levar_tiro(dano: int = 1) -> void:
	if vida <= 0:
		return
	vida -= dano

	# piscar
	for m: MeshInstance3D in malhas:
		m.material_override = mat_vermelho

	if vida <= 0:
		colisao.disabled = true
		colisao_cabeca.disabled = true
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

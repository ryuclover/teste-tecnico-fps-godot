class_name Arma
extends MeshInstance3D


const FEIXE_DURACAO: float = 0.05

var _tiro_id: int = 0

@onready var raycast: RayCast3D = $"../RayCast3D"
@onready var tiro: MeshInstance3D = $"../RayCast3D/tiro"
@onready var som: AudioStreamPlayer = $AudioStreamPlayer


func _ready() -> void:
	raycast.add_exception($"../../..")


func _process(_delta: float) -> void:
	var mouse_preso: bool = Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED
	if Input.is_action_just_pressed("atirar") and mouse_preso:
		atirar()


func atirar() -> void:
	# som
	som.play()

	# tiro
	if raycast.is_colliding():
		var alvo: Object = raycast.get_collider()
		if alvo and alvo.has_method("levar_tiro"):
			alvo.levar_tiro()

	# feixe
	_tiro_id += 1
	var id_atual: int = _tiro_id
	tiro.visible = true
	await get_tree().create_timer(FEIXE_DURACAO).timeout
	if is_inside_tree() and id_atual == _tiro_id:
		tiro.visible = false

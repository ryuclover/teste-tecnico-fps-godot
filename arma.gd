extends MeshInstance3D

@onready var raycast = $"../RayCast3D"
@onready var tiro = $"../RayCast3D/tiro"

func _ready():
	raycast.add_exception($"../../..")

func _process(_delta):
	if Input.is_action_just_pressed("atirar") and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		atirar()

func atirar():
	# som
	$AudioStreamPlayer.play()

	# tiro
	if raycast.is_colliding():
		var alvo = raycast.get_collider()
		print("Acertou: ", alvo.name)
		if alvo.has_method("levar_tiro"):
			alvo.levar_tiro()

	# feixe
	tiro.visible = true
	await get_tree().create_timer(0.05).timeout
	tiro.visible = false

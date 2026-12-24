class_name PosteLuz
extends Node3D


const ENERGIA_PADRAO: float = 5.5
const ENERGIA_APAGADA: float = 0.6
const INTERVALO_PISCAR_MIN: float = 0.08
const INTERVALO_PISCAR_MAX: float = 0.35
const INTERVALO_NORMAL_MIN: float = 1.8
const INTERVALO_NORMAL_MAX: float = 4.5

@export var piscar: bool = false
@export var sombra_ativa: bool = false
@export var cor_luz: Color = Color(1.0, 0.82, 0.50, 1.0)
@export var energia: float = ENERGIA_PADRAO

var _tempo_troca: float = 2.0
var _ligada: bool = true

@onready var luz: SpotLight3D = $SpotLight3D
@onready var lampada: MeshInstance3D = $Lampada


func _ready() -> void:
	luz.light_color = cor_luz
	luz.light_energy = energia
	luz.shadow_enabled = sombra_ativa
	var mat: StandardMaterial3D = lampada.material_override as StandardMaterial3D
	if mat:
		mat.albedo_color = cor_luz
		mat.emission = cor_luz
	_tempo_troca = randf_range(INTERVALO_NORMAL_MIN, INTERVALO_NORMAL_MAX)


func _process(delta: float) -> void:
	if not piscar:
		return
	_tempo_troca -= delta
	if _tempo_troca > 0.0:
		return
	_ligada = not _ligada
	if _ligada:
		luz.light_energy = energia
		lampada.visible = true
		_tempo_troca = randf_range(INTERVALO_NORMAL_MIN, INTERVALO_NORMAL_MAX)
	else:
		luz.light_energy = ENERGIA_APAGADA
		lampada.visible = false
		_tempo_troca = randf_range(INTERVALO_PISCAR_MIN, INTERVALO_PISCAR_MAX)

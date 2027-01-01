extends Area2D
## Trampolim: quem cai em cima é jogado bem alto.

@export var forca := 520.0

@onready var sprite: Sprite2D = $Sprite

const NORMAL := preload("res://assets/sprites/objetos/trampolim.png")
const AMASSADO := preload("res://assets/sprites/objetos/trampolim_amassado.png")


func _ready() -> void:
	body_entered.connect(_entrou)


func _entrou(corpo: Node2D) -> void:
	if corpo is Jogador and corpo.velocity.y >= 0.0:
		corpo.impulsionar(forca)
		Jogo.som("trampolim")
		sprite.texture = AMASSADO
		await get_tree().create_timer(0.18).timeout
		sprite.texture = NORMAL

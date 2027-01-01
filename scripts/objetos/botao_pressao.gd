extends Area2D
## Botão de pressão: fica ligado enquanto alguém (ou uma caixa) estiver em cima.
## Liga o canal da mesma cor (portões e plataformas).

@export var canal := 1

var _em_cima := 0

@onready var sprite: Sprite2D = $Sprite
@onready var luz: Polygon2D = $Luz

const SOLTO := preload("res://assets/sprites/objetos/botao_solto.png")
const APERTADO := preload("res://assets/sprites/objetos/botao_apertado.png")


func _ready() -> void:
	body_entered.connect(_entrou)
	body_exited.connect(_saiu)
	luz.color = Jogo.cor_do_canal(canal)


func _entrou(corpo: Node2D) -> void:
	if not corpo.is_in_group("peso"):
		return
	_em_cima += 1
	if _em_cima == 1:
		sprite.texture = APERTADO
		luz.color = Jogo.cor_do_canal(canal).lightened(0.4)
		Jogo.som("botao_liga")
		Jogo.definir_fonte(canal, self, true)


func _saiu(corpo: Node2D) -> void:
	if not corpo.is_in_group("peso"):
		return
	_em_cima = maxi(_em_cima - 1, 0)
	if _em_cima == 0:
		sprite.texture = SOLTO
		luz.color = Jogo.cor_do_canal(canal)
		Jogo.som("botao_desliga")
		Jogo.definir_fonte(canal, self, false)

extends Area2D
## Alavanca: chegue perto e aperte S (Pipo) ou seta para baixo (Glinda)
## para ligar/desligar o canal da mesma cor.

@export var canal := 2
@export var ligada := false

@onready var sprite: Sprite2D = $Sprite
@onready var luz: Polygon2D = $Luz

const ESQUERDA := preload("res://assets/sprites/objetos/alavanca_esquerda.png")
const DIREITA := preload("res://assets/sprites/objetos/alavanca_direita.png")
const TECLAS := {"p1": "S", "p2": "a seta para baixo"}

var _perto: Array = []


func _ready() -> void:
	add_to_group("interagivel")
	body_entered.connect(_entrou)
	body_exited.connect(_saiu)
	_atualizar()
	if ligada:
		Jogo.definir_fonte.call_deferred(canal, self, true)


func usar(_quem: Node) -> void:
	ligada = not ligada
	Jogo.som("alavanca")
	Jogo.definir_fonte(canal, self, ligada)
	_atualizar()
	var t := create_tween()
	sprite.scale = Vector2(1.2, 0.85)
	t.tween_property(sprite, "scale", Vector2.ONE, 0.15)


func _atualizar() -> void:
	sprite.texture = DIREITA if ligada else ESQUERDA
	luz.color = Jogo.cor_do_canal(canal).lightened(0.4 if ligada else 0.0)


func _entrou(corpo: Node2D) -> void:
	if corpo is Jogador and not corpo in _perto:
		_perto.append(corpo)
		_atualizar_dica()


func _saiu(corpo: Node2D) -> void:
	if corpo in _perto:
		_perto.erase(corpo)
		_atualizar_dica()


func _atualizar_dica() -> void:
	if _perto.is_empty():
		Jogo.esconder_dica(self)
		return
	var partes: Array = []
	for j in _perto:
		partes.append("%s, aperte %s" % [j.nome, TECLAS.get(j.prefixo, "S")])
	Jogo.mostrar_dica(self, " / ".join(partes) + " para usar a alavanca.")

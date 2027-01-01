extends Area2D
## Espinhos ou água: o personagem volta para a última bandeira
## (sem perder vidas — errar faz parte!). Caixas voltam para o lugar.


func _ready() -> void:
	body_entered.connect(_entrou)


func _entrou(corpo: Node2D) -> void:
	if corpo is Jogador:
		corpo.morrer()
	elif corpo is Caixa:
		corpo.voltar_ao_inicio()

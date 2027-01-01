extends Area2D
## Bandeira de checkpoint: quando um da dupla encosta, os dois passam a
## voltar para cá se caírem.

var _ativada := false

@onready var pano: Sprite2D = $Pano


func _ready() -> void:
	body_entered.connect(_entrou)
	pano.modulate = Color(0.45, 0.45, 0.5)


func _entrou(corpo: Node2D) -> void:
	if _ativada or not corpo is Jogador:
		return
	_ativada = true
	Jogo.som("bandeira")
	Jogo.avisar("Bandeira! Se alguém cair, volta para cá.", 2.0)
	for j in get_tree().get_nodes_in_group("jogador"):
		var lado := -10.0 if j.prefixo == "p1" else 10.0
		j.ponto_retorno = global_position + Vector2(lado, 0)
	pano.modulate = Color.WHITE
	pano.scale = Vector2(1.4, 1.4)
	create_tween().tween_property(pano, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK)

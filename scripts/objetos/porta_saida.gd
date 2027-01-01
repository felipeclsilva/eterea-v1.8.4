extends Area2D
## Porta de saída: a fase só termina quando os DOIS estão na porta.

var _dentro := {}
var _terminou := false

@onready var sprite_topo: Sprite2D = $Topo
@onready var sprite_base: Sprite2D = $Base


func _ready() -> void:
	body_entered.connect(_entrou)
	body_exited.connect(_saiu)


func _entrou(corpo: Node2D) -> void:
	if not corpo is Jogador or _terminou:
		return
	_dentro[corpo] = true
	_atualizar()


func _saiu(corpo: Node2D) -> void:
	if corpo is Jogador:
		_dentro.erase(corpo)
		_atualizar()


func _atualizar() -> void:
	if _terminou:
		return
	var jogadores := get_tree().get_nodes_in_group("jogador")
	var todos := not jogadores.is_empty()
	for j in jogadores:
		if not _dentro.has(j):
			todos = false
	if todos:
		_terminou = true
		Jogo.esconder_dica(self)
		for j in jogadores:
			j.comemorar()
		sprite_topo.modulate = Color(1.3, 1.3, 0.8)
		sprite_base.modulate = Color(1.3, 1.3, 0.8)
		Jogo.concluir_fase()
	elif _dentro.size() == 1:
		var quem: Jogador = _dentro.keys()[0]
		var outro := "a Glinda" if quem.nome == "Pipo" else "o Pipo"
		Jogo.mostrar_dica(self, "%s chegou na porta! Agora falta %s." % [quem.nome, outro])
	else:
		Jogo.esconder_dica(self)

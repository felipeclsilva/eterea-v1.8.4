extends Area2D
## Placa de dica: quando alguém chega perto, aparece no canto da tela um
## cartão com um mini tutorial desenhado e animado (quase sem texto, para as
## crianças entenderem só olhando). Os desenhos ficam em ilustracoes.gd.
##
## Se "ilustracao" ficar vazio, a placa mostra o "texto" na caixa do topo
## da tela, como antes.

## Nome do desenho do tutorial (veja a lista em scripts/objetos/ilustracoes.gd).
@export var ilustracao := ""
## O que o desenho ensina (serve de anotação para quem edita a fase).
@export_multiline var texto := "Dica!"

var _perto := 0

@onready var sprite: Sprite2D = $Sprite


func _ready() -> void:
	body_entered.connect(_entrou)
	body_exited.connect(_saiu)


func _entrou(corpo: Node2D) -> void:
	if corpo is Jogador:
		_perto += 1
		if _perto == 1:
			if ilustracao != "":
				Jogo.mostrar_tutorial(self, ilustracao)
			else:
				Jogo.mostrar_dica(self, texto)
			# pulinho da placa para mostrar que ela "falou"
			var t := create_tween()
			t.tween_property(sprite, "position:y", -12.0, 0.08)
			t.tween_property(sprite, "position:y", -9.0, 0.12)


func _saiu(corpo: Node2D) -> void:
	if corpo is Jogador:
		_perto = maxi(_perto - 1, 0)
		if _perto == 0:
			if ilustracao != "":
				Jogo.esconder_tutorial(self)
			else:
				Jogo.esconder_dica(self)

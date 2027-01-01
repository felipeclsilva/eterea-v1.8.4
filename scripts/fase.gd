extends Node2D
## Script principal de cada fase. Liga os dois jogadores entre si,
## configura a câmera e avisa o Jogo que a fase começou.

@export var nome_fase := "Fase 1"
@export_multiline var licao := "Juntos somos mais fortes!"
@export_multiline var dica_inicial := ""
## Tamanho da fase em tiles (largura, altura). Usado para os limites da câmera.
@export var tamanho_em_tiles := Vector2i(60, 20)

const TAM := 18


func _ready() -> void:
	var jogadores := get_tree().get_nodes_in_group("jogador")
	var limite_queda := float(tamanho_em_tiles.y * TAM + 40)
	for j in jogadores:
		for outro in jogadores:
			if outro != j:
				j.parceiro = outro
		j.limite_queda = limite_queda
	for c in get_tree().get_nodes_in_group("caixa"):
		c.limite_queda = limite_queda

	var camera: Camera2D = $Camera
	camera.alvos = jogadores
	camera.limit_left = 0
	camera.limit_top = -TAM * 4
	camera.limit_right = tamanho_em_tiles.x * TAM
	camera.limit_bottom = tamanho_em_tiles.y * TAM
	camera.posicionar_ja()

	Jogo.fase_iniciada(get_tree().get_nodes_in_group("estrela").size())
	if dica_inicial != "":
		await get_tree().create_timer(2.6).timeout
		Jogo.avisar(dica_inicial, 5.0)

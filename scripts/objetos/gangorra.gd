extends StaticBody2D
## Gangorra: quando alguém cai em cima de um lado, o amigo que está em pé no
## outro lado é jogado bem alto! O Pipo pula na gangorra e a Glinda voa.
## (A Glinda pula baixinho, então quando ela cai o Pipo sobe só um pouco.)
##
## A origem da gangorra é o chão, no meio dela.

const LARGURA := 54.0
const TOPO := -12.0              ## altura da tábua em relação ao chão
const QUEDA_MINIMA := 120.0      ## velocidade de queda mínima para jogar o amigo
const MULTIPLICADOR := 1.5       ## quanto da queda vira impulso para o amigo
const FORCA_MINIMA := 330.0
const FORCA_MAXIMA := 560.0

const TEX_RETA := preload("res://assets/sprites/objetos/gangorra_reta.png")
const TEX_ESQUERDA := preload("res://assets/sprites/objetos/gangorra_esquerda.png")
const TEX_DIREITA := preload("res://assets/sprites/objetos/gangorra_direita.png")

var _vel_antes := {}             ## jogador -> velocidade de queda no quadro anterior
var _no_chao_antes := {}         ## jogador -> estava no chão no quadro anterior
var _tempo_inclinada := 0.0

@onready var sprite: Sprite2D = $Sprite


func _physics_process(delta: float) -> void:
	# a tábua volta a ficar reta depois de um tempinho
	if _tempo_inclinada > 0.0:
		_tempo_inclinada -= delta
		if _tempo_inclinada <= 0.0:
			sprite.texture = TEX_RETA

	# percebe quando alguém acabou de cair em cima de um dos lados
	for no in get_tree().get_nodes_in_group("jogador"):
		var j := no as Jogador
		var no_chao := j.is_on_floor()
		var lado := _lado_de(j)
		if lado != 0 and no_chao and not _no_chao_antes.get(j, true):
			var queda: float = _vel_antes.get(j, 0.0)
			if queda > QUEDA_MINIMA:
				_pousou(j, lado, queda)
		_vel_antes[j] = j.velocity.y
		_no_chao_antes[j] = no_chao


## -1 = em pé no lado esquerdo, 1 = no lado direito, 0 = fora da gangorra.
func _lado_de(j: Jogador) -> int:
	var rel := j.global_position - global_position
	if absf(rel.y - TOPO) > 4.0 or absf(rel.x) > LARGURA / 2.0 + 6.0:
		return 0
	if rel.x < -2.0:
		return -1
	if rel.x > 2.0:
		return 1
	return 0


func _pousou(quem: Jogador, lado: int, queda: float) -> void:
	sprite.texture = TEX_ESQUERDA if lado < 0 else TEX_DIREITA
	_tempo_inclinada = 0.35
	Jogo.som("pesado", 1.3)
	var forca := clampf(queda * MULTIPLICADOR, FORCA_MINIMA, FORCA_MAXIMA)
	for no in get_tree().get_nodes_in_group("jogador"):
		var outro := no as Jogador
		if outro != quem and outro.ativo and outro.is_on_floor() and _lado_de(outro) == -lado:
			outro.impulsionar(forca)
			Jogo.som("trampolim", 1.2)

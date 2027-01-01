extends Node2D
## Cutscene final (aparece depois da Fase 7, antes da tela de parabéns).
## Conta o fim da história: a dupla volta até a nave, cada um conserta uma
## parte com o seu talento, as peças encontradas nas fases voltam para o
## lugar, o cristal de energia liga o motor e os dois voltam juntos para casa.
##
## Enter, espaço, W, seta para cima ou clique passam a fala.
## Esc ou o botão "Pular história" vão direto para a tela final.

signal avancou

const VELOCIDADE_TEXTO := 32.0   ## letras por segundo na caixa de fala
const CHAO_Y := 300.0            ## altura dos personagens em pé (escala 2)
const QTD_ESTRELAS_LONGE := 40
const QTD_ESTRELAS_PERTO := 14

## Onde a nave fica quando está em pé no chão (escala 2).
const NAVE_EM_PE := Vector2(500, 292)
## Pontos da nave em pé: topo da cúpula, beirada do disco e entrada da cúpula.
const TOPO_CUPULA := Vector2(503, 242)
const BEIRADA := Vector2(462, 264)
const ENTRADA := Vector2(500, 278)
## Índice do cristal de energia em Jogo.PECAS: é ele que liga o motor.
const CRISTAL := 6

## Céu estrelado do final: cada estrela pega nas fases acende no céu da cidade;
## as que a dupla não pegou ficam apagadinhas.
const TEX_ESTRELINHA := preload("res://assets/sprites/objetos/estrelinha.png")
const CEU_AREA := Rect2(12, 14, 616, 136)    ## onde as estrelas aparecem (acima dos prédios)
const CEU_DISTANCIA := 10.0                  ## distância mínima entre duas estrelas
const CEU_TEMPO_ACENDER := 3.5               ## segundos para acender todas as estrelas pegas

## Música de cada momento da história (arquivos em assets/musica).
## Todas tocam o mesmo tema da amizade, cada uma de um jeito.
## Quando a nave chega em casa, entra a música "final", a mesma da tela de parabéns.
const MUSICA_CHEGADA := "fim_chegada"     ## a dupla volta até a nave
const MUSICA_CONSERTO := "fim_conserto"   ## cada um conserta uma parte
const MUSICA_ENERGIA := "fim_energia"     ## o cristal (ou a amizade) vira energia
const MUSICA_VIAGEM := "fim_viagem"       ## a decolagem e a viagem de volta

## Quem pode falar na caixa de fala. Fala com quem = "" é do narrador.
const FALANTES := {
	"pipo": {
		"nome": "Pipo",
		"cor": Color(0.53, 0.96, 0.73),
		"retrato": preload("res://assets/sprites/personagens/pipo_1.png"),
	},
	"glinda": {
		"nome": "Glinda",
		"cor": Color(1.0, 0.62, 0.78),
		"retrato": preload("res://assets/sprites/personagens/glinda_1.png"),
	},
}
const TEX_ESTRELA := preload("res://assets/sprites/cutscene/estrela.png")
const TEX_ESTRELA_BRILHO := preload("res://assets/sprites/cutscene/estrela_brilho.png")
const TEX_NAVE := preload("res://assets/sprites/cutscene/nave.png")

@onready var fundo_espaco: CanvasLayer = %FundoEspaco
@onready var fundo_casa: CanvasLayer = %FundoCasa
@onready var mundo: Node2D = %Mundo
@onready var espaco: Node2D = %Espaco
@onready var superficie: Node2D = %Superficie
@onready var planeta_verde: Sprite2D = %PlanetaVerde
@onready var planeta_casa: Sprite2D = %PlanetaCasa
@onready var cidade: Node2D = %Cidade             ## prédios e casas do planeta de casa
@onready var nave_espaco: Node2D = %NaveEspaco
@onready var balanco: Node2D = %Balanco
@onready var nave: Node2D = %Nave
@onready var fogo_nave: AnimatedSprite2D = %FogoNave
@onready var corpo_nave: Sprite2D = %CorpoNave
@onready var pipo: AnimatedSprite2D = %Pipo
@onready var glinda: AnimatedSprite2D = %Glinda
@onready var coracao: Sprite2D = %Coracao
@onready var efeitos: Node2D = %Efeitos
@onready var caixa_fala: PanelContainer = %CaixaFala
@onready var retrato: TextureRect = %Retrato
@onready var nome: Label = %Nome
@onready var texto: Label = %Texto
@onready var seta: Label = %Seta
@onready var titulo_final: Label = %TituloFinal
@onready var preto: ColorRect = %Preto

var _tempo := 0.0
var _acabou := false             ## já saiu da cutscene (evita trocar de cena duas vezes)
var _digitando := false          ## o texto ainda está aparecendo letra por letra
var _esperando := false          ## esperando o jogador passar a fala
var _letras := 0.0
var _falante := ""               ## quem está falando agora (balança de leve)
var _tremor := 0.0               ## força do tremor de tela
var _tempo_tremor := 0.0
var _fumaca_de: Node2D = null    ## a nave que está soltando fumaça (null = nenhuma)
var _fumaca_ponto := Vector2(-48, 4)  ## de onde sai a fumaça (atrás ou embaixo da nave)
var _tempo_fumaca := 0.0


func _ready() -> void:
	get_tree().paused = false
	Jogo.tocar_musica(MUSICA_CHEGADA, 1.0)
	%BotaoPular.pressed.connect(_pular)
	caixa_fala.modulate.a = 0.0
	preto.modulate.a = 1.0
	_criar_estrelas(%EstrelasLonge, QTD_ESTRELAS_LONGE, 0.55)
	_criar_estrelas(%EstrelasPerto, QTD_ESTRELAS_PERTO, 1.0)
	_rodar()


# ------------------------------------------------------------------ roteiro
func _rodar() -> void:
	await _ato_chegada()
	await _ato_conserto()
	await _ato_decolagem()
	await _ato_viagem()
	await _ato_casa()
	await _ato_ceu_estrelado()
	await _ato_final()


## Ato 1: a dupla volta até a nave quebrada no Planeta Verde.
func _ato_chegada() -> void:
	fundo_espaco.visible = false
	fundo_casa.visible = false
	cidade.visible = false
	espaco.visible = false
	superficie.visible = true
	coracao.visible = false
	pipo.position = Vector2(-40, CHAO_Y)
	glinda.position = Vector2(-100, CHAO_Y)
	pipo.flip_h = false
	glinda.flip_h = false
	_fumaca_de = nave
	_fumaca_ponto = Vector2(-48, 4)
	await _fade(0.0, 0.8)

	# os dois chegam andando lado a lado
	pipo.play("andar")
	glinda.play("andar")
	var t := create_tween().set_parallel()
	t.tween_property(pipo, "position:x", 250.0, 2.2)
	t.tween_property(glinda, "position:x", 320.0, 2.6)
	await t.finished
	pipo.play("parado")
	glinda.play("parado")
	glinda.flip_h = true

	await _falar("", "Depois de atravessar os sete lugares, Pipo e Glinda voltaram até a nave.")
	await _falar("pipo", "Conseguimos! Chegamos juntos!")
	await _falar("glinda", "Mas olha só... a nave continua quebrada.")
	if Jogo.total_pecas() > 0:
		await _falar("pipo", "Vamos consertar com as peças que a gente achou! Cada um faz a sua parte.")
	else:
		await _falar("pipo", "Vamos consertar! Cada um faz a sua parte.")


## Ato 2: cada um conserta uma parte da nave com o seu talento.
func _ato_conserto() -> void:
	_trocar_musica(MUSICA_CONSERTO, 0.8)
	# talento da Glinda: ela é forte e desentorta a nave
	await _falar("glinda", "A nave está torta. Deixa comigo, eu sou forte!")
	_esconder_fala()
	glinda.flip_h = false
	glinda.play("andar")
	var anda := create_tween()
	anda.tween_property(glinda, "position:x", 402.0, 0.8)
	await anda.finished
	_som("empurrar")
	var empurra := create_tween().set_parallel()
	empurra.tween_property(glinda, "position:x", 414.0, 1.0)
	empurra.tween_property(nave, "rotation", 0.0, 1.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	empurra.tween_property(nave, "position", NAVE_EM_PE, 1.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await empurra.finished
	glinda.play("parado")
	_som("pesado")
	_tremer(3.0, 0.4)
	await _esperar(0.5)

	# as peças encontradas nas fases voam até a nave, uma de cada vez
	# (o cristal de energia fica para o final: é ele que liga o motor)
	var pecas := Jogo.lista_pecas()
	pecas.erase(CRISTAL)
	if not pecas.is_empty():
		await _falar("glinda", "Primeiro as peças! Cada uma no seu lugar.")
		_esconder_fala()
		for n in pecas.size():
			var quem: AnimatedSprite2D = pipo if n % 2 == 0 else glinda
			_peca_voando(Jogo.TEXTURAS_PECAS[pecas[n]], quem.position + Vector2(0, -34),
				ENTRADA + Vector2(randf_range(-26, 26), randf_range(-4, 10)), 1.0 + n * 0.08)
			await _esperar(0.4)
		await _esperar(1.1)
	var achadas := Jogo.total_pecas()
	var total := Jogo.PECAS.size()
	if achadas == total:
		await _falar("", "Todas as %d peças voltaram para o lugar!" % total)
	elif achadas > 0:
		await _falar("", "Faltaram algumas peças... mas a dupla deu um jeitinho, juntos!")
	else:
		await _falar("", "Sem as peças, a dupla usou a criatividade para consertar a nave!")

	# talento do Pipo: ele pula bem alto e conserta o vidro lá em cima
	await _falar("pipo", "Agora é a minha vez! Eu pulo lá no alto e conserto o vidro.")
	_esconder_fala()
	_som("pulo_pipo")
	await _pular_para(pipo, TOPO_CUPULA, 90.0, 1.0)
	await _esperar(0.2)
	for i in 4:
		_som("alavanca", 1.0 + i * 0.15)
		_brilho(TOPO_CUPULA + Vector2(randf_range(-22, 22), randf_range(18, 36)))
		_brilho(TOPO_CUPULA + Vector2(randf_range(-22, 22), randf_range(18, 36)))
		_tremer(1.0, 0.15)
		await _esperar(0.35)
	_som("botao_liga")
	corpo_nave.texture = TEX_NAVE
	_fumaca_de = null
	_piscar(corpo_nave, Color(1.6, 1.6, 1.6))
	await _esperar(0.4)
	await _falar("pipo", "Pronto! A nave está novinha!")
	_esconder_fala()

	# os dois se afastam um pouco para olhar a nave
	_som("pulo_pipo")
	_pular_para(pipo, Vector2(270, CHAO_Y), 60.0, 0.9)
	glinda.flip_h = true
	glinda.play("andar")
	var volta := create_tween()
	volta.tween_property(glinda, "position:x", 340.0, 0.9)
	await volta.finished
	glinda.play("parado")
	glinda.flip_h = false
	await _esperar(0.3)

	_trocar_musica(MUSICA_ENERGIA, 1.2)
	await _falar("", "Mas o motor da nave estava sem energia...")
	await _falar("glinda", "E agora? Como a gente liga o motor?")
	var tem_cristal := Jogo.tem_peca(CRISTAL)
	if tem_cristal:
		await _falar("pipo", "Com o cristal de energia que a gente achou juntos!")
	else:
		await _falar("pipo", "Já sei! Com a força da nossa amizade!")
	_esconder_fala()

	# o cristal (ou um coração da amizade) voa dos dois até a nave
	var meio := (pipo.position + glinda.position) / 2.0 + Vector2(0, -40)
	if tem_cristal:
		_peca_voando(Jogo.TEXTURAS_PECAS[CRISTAL], meio, ENTRADA, 1.2)
	else:
		_coracao_voando(meio, ENTRADA, 1.2)
	await _esperar(1.5)

	# o motor liga!
	_som("botao_liga", 0.8)
	_som("trampolim", 0.7)
	fogo_nave.visible = true
	fogo_nave.play("queimar")
	_piscar(corpo_nave, Color(1.5, 1.2, 1.4))
	_tremer(2.0, 0.5)
	var liga := create_tween()
	liga.tween_property(nave, "position:y", NAVE_EM_PE.y - 6, 0.25).set_trans(Tween.TRANS_SINE)
	liga.tween_property(nave, "position:y", NAVE_EM_PE.y, 0.25).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	await _esperar(0.6)

	if tem_cristal:
		await _falar("", "O cristal de energia acendeu o motor. Vrum!")
	else:
		await _falar("", "A amizade dos dois virou energia para a nave!")


## Ato 3: os dois entram na nave e decolam.
func _ato_decolagem() -> void:
	await _falar("glinda", "Vamos voltar para casa!")
	_esconder_fala()

	# Pipo pula alto até a cúpula; a Glinda sobe só um degrau até a beirada
	_som("pulo_pipo")
	await _pular_para(pipo, TOPO_CUPULA, 90.0, 1.0)
	glinda.play("andar")
	var anda := create_tween()
	anda.tween_property(glinda, "position:x", 424.0, 0.8)
	await anda.finished
	_som("pulo_glinda")
	await _pular_para(glinda, BEIRADA, 30.0, 0.6)
	await _falar("pipo", "Isso! Ninguém fica para trás!")
	_esconder_fala()

	# os dois entram na cúpula
	_som("clique")
	var entra := create_tween().set_parallel()
	for quem in [pipo, glinda]:
		entra.tween_property(quem, "position", ENTRADA, 0.4).set_trans(Tween.TRANS_SINE)
		entra.tween_property(quem, "scale", Vector2.ZERO, 0.4).set_ease(Tween.EASE_IN)
	await entra.finished
	pipo.visible = false
	glinda.visible = false
	await _esperar(0.4)

	# silêncio na contagem, e a música da viagem entra junto com a decolagem
	_trocar_musica("", 1.0)
	await _falar("", "Três... dois... um... decolar!")
	_esconder_fala()

	# VRUUUM! a nave sobe soltando fumaça
	_trocar_musica(MUSICA_VIAGEM)
	_som("explosao", 0.7)
	_tremer(4.0, 1.2)
	_fumaca_de = nave
	_fumaca_ponto = Vector2(0, 34)
	var sobe := create_tween().set_parallel()
	sobe.tween_property(nave, "position:y", -120.0, 1.8) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	sobe.tween_property(preto, "modulate:a", 1.0, 0.6).set_delay(1.5)
	await sobe.finished
	_fumaca_de = null
	_limpar_efeitos()


## Ato 4: a viagem pelo espaço até o planeta de casa.
func _ato_viagem() -> void:
	superficie.visible = false
	fundo_espaco.visible = true
	espaco.visible = true
	nave_espaco.position = Vector2(-90, 230)
	nave_espaco.scale = Vector2(2, 2)
	planeta_verde.position = Vector2(110, 300)
	planeta_verde.scale = Vector2(2.4, 2.4)
	planeta_casa.position = Vector2(560, 90)
	planeta_casa.scale = Vector2(0.35, 0.35)

	# a nave sai do Planeta Verde, que vai ficando para trás
	var t := create_tween().set_parallel()
	t.tween_property(preto, "modulate:a", 0.0, 1.0)
	t.tween_property(nave_espaco, "position", Vector2(250, 190), 2.6) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(planeta_verde, "position", Vector2(40, 330), 2.6)
	t.tween_property(planeta_verde, "scale", Vector2(1.2, 1.2), 2.6)
	await t.finished

	await _falar("pipo", "Tchau, Planeta Verde!")
	await _falar("glinda", "Obrigada pelas aventuras!")

	# o planeta de casa aparece lá longe
	var aparece := create_tween().set_parallel()
	aparece.tween_property(planeta_casa, "scale", Vector2(0.8, 0.8), 1.5).set_trans(Tween.TRANS_SINE)
	aparece.tween_property(planeta_casa, "position", Vector2(540, 110), 1.5)
	aparece.tween_property(planeta_verde, "position", Vector2(-40, 360), 1.5)
	await _falar("", "A nave voou, voou... até que um planeta azul apareceu lá longe.")
	await _falar("pipo", "Olha, Glinda! É a nossa casa!")
	_esconder_fala()
	_som("bandeira")

	# a nave vai até o planeta de casa
	var vai := create_tween().set_parallel()
	vai.tween_property(nave_espaco, "position", Vector2(520, 130), 2.2) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	vai.tween_property(nave_espaco, "scale", Vector2(0.3, 0.3), 2.2).set_ease(Tween.EASE_IN)
	vai.tween_property(planeta_casa, "scale", Vector2(2.6, 2.6), 2.2) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	vai.tween_property(planeta_casa, "position", Vector2(520, 150), 2.2)
	vai.tween_property(preto, "modulate:a", 1.0, 0.6).set_delay(1.7)
	await vai.finished


## Ato 5: a nave pousa em casa, devagarzinho desta vez.
func _ato_casa() -> void:
	fundo_espaco.visible = false
	espaco.visible = false
	superficie.visible = true
	fundo_casa.visible = true
	cidade.visible = true
	nave.position = Vector2(NAVE_EM_PE.x, -80)
	nave.rotation = 0.0
	corpo_nave.texture = TEX_NAVE
	fogo_nave.visible = true
	_trocar_musica("final", 0.8)
	await _fade(0.0, 0.8)

	var desce := create_tween()
	desce.tween_property(nave, "position", NAVE_EM_PE, 2.2) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await desce.finished
	_som("pesado", 1.3)
	_tremer(1.5, 0.3)
	fogo_nave.visible = false
	_som("botao_desliga")
	await _esperar(0.6)

	# os dois saem da cúpula pulando
	for dados in [[pipo, Vector2(250, CHAO_Y), 70.0, "pulo_pipo"], [glinda, Vector2(320, CHAO_Y), 40.0, "pulo_glinda"]]:
		var quem: AnimatedSprite2D = dados[0]
		quem.position = ENTRADA
		quem.scale = Vector2.ZERO
		quem.flip_h = true
		quem.visible = true
		var sai := create_tween()
		sai.tween_property(quem, "scale", Vector2(2, 2), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await sai.finished
		_som(dados[3])
		await _pular_para(quem, dados[1], dados[2], 0.9)
	pipo.flip_h = false
	await _esperar(0.3)

	await _falar("", "Pipo e Glinda finalmente chegaram em casa, na cidade deles!")
	await _falar("glinda", "A gente conseguiu, Pipo!")
	await _falar("pipo", "Sozinho eu não ia conseguir...")
	await _falar("glinda", "...mas juntos, a gente chegou lá!")
	await _falar("", "Cada um ajudou com o seu talento. E ninguém ficou para trás.")
	_esconder_fala()


## Ato 6: anoitece e o céu se enche com as estrelas que a dupla pegou nas fases.
func _ato_ceu_estrelado() -> void:
	if _acabou:
		return
	var total := Jogo.total_estrelas_possiveis()
	var pegas := clampi(Jogo.total_estrelas(), 0, total)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026  # o céu é sempre o mesmo

	# anoitece devagar
	var gradiente: CanvasItem = fundo_casa.get_node("Gradiente")
	var anoitece := create_tween().set_parallel()
	anoitece.tween_property(gradiente, "modulate", Color(0.38, 0.36, 0.66), 2.0)
	anoitece.tween_property(cidade, "modulate", Color(0.7, 0.68, 0.86), 2.0)

	# um lugar no céu para cada estrela das 7 fases
	var ceu := Node2D.new()
	superficie.add_child(ceu)
	superficie.move_child(ceu, cidade.get_index())  # atrás dos prédios
	var pontos: Array[Vector2] = []
	var tentativas := 0
	while pontos.size() < total and tentativas < 8000:
		tentativas += 1
		var p := Vector2(rng.randi_range(int(CEU_AREA.position.x), int(CEU_AREA.end.x)),
			rng.randi_range(int(CEU_AREA.position.y), int(CEU_AREA.end.y)))
		var perto := false
		for q in pontos:
			if q.distance_to(p) < CEU_DISTANCIA:
				perto = true
				break
		if not perto:
			pontos.append(p)

	# primeiro todas aparecem bem fraquinhas
	var sprites: Array[Sprite2D] = []
	var surgir: Array[Tween] = []
	for p in pontos:
		var s := Sprite2D.new()
		s.texture = TEX_ESTRELA_BRILHO
		s.position = p
		s.modulate = Color(1, 1, 1, 0)
		ceu.add_child(s)
		sprites.append(s)
		var t := s.create_tween()
		t.tween_interval(rng.randf_range(0.0, 1.2))
		t.tween_property(s, "modulate:a", 0.3, 1.0)
		surgir.append(t)
	await _falar("", "A noite chegou... e o céu se encheu com as estrelas que a dupla pegou nas fases!")
	_esconder_fala()

	# escolhe as que acendem (espalhadas pelo céu) e acende da esquerda para a direita
	var ordem := range(pontos.size())
	for i in range(ordem.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var troca: int = ordem[i]
		ordem[i] = ordem[j]
		ordem[j] = troca
	var acesas := ordem.slice(0, mini(pegas, ordem.size()))
	acesas.sort_custom(func(a, b): return pontos[a].x < pontos[b].x)
	var intervalo := clampf(CEU_TEMPO_ACENDER / maxf(acesas.size(), 1.0), 0.02, 0.15)
	for n in acesas.size():
		if _acabou:
			return
		var idx: int = acesas[n]
		var s := sprites[idx]
		surgir[idx].kill()
		s.texture = TEX_ESTRELINHA
		s.modulate = Color.WHITE
		s.scale = Vector2(2.4, 2.4)
		var t := s.create_tween()
		t.tween_property(s, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_callback(_piscar_estrela.bind(s))
		if n % 3 == 0:
			_som("coracao", 1.0 + 0.8 * float(n) / maxf(acesas.size(), 1.0))
		await _esperar(intervalo)
	_som("vitoria", 1.2)
	await _esperar(0.8)
	if pegas >= total:
		await _falar("", "Vocês pegaram TODAS as %d estrelas! O céu inteiro brilhou!" % total)
	else:
		await _falar("", "Vocês pegaram %d de %d estrelas! As apagadinhas ainda esperam por vocês." % [pegas, total])
	_esconder_fala()


## A estrela acesa fica piscando de leve, cada uma num ritmo.
func _piscar_estrela(s: Sprite2D) -> void:
	var t := s.create_tween().set_loops()
	t.tween_property(s, "modulate:a", 0.55, randf_range(0.6, 1.4))
	t.tween_property(s, "modulate:a", 1.0, randf_range(0.6, 1.4))


## Ato 7: a dupla comemora e aparece a tela de parabéns.
func _ato_final() -> void:
	_som("pulo_pipo")
	_som("pulo_glinda")
	_pular_para(pipo, pipo.position, 40.0, 0.6)
	await _pular_para(glinda, glinda.position, 30.0, 0.6)

	# coração da amizade aparece entre os dois
	coracao.position = Vector2((pipo.position.x + glinda.position.x) / 2.0, 270)
	coracao.scale = Vector2.ZERO
	coracao.visible = true
	_som("coracao")
	var t := create_tween().set_parallel()
	t.tween_property(coracao, "scale", Vector2(2, 2), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(coracao, "position:y", 236.0, 0.8).set_trans(Tween.TRANS_SINE)

	titulo_final.visible = true
	titulo_final.scale = Vector2(0.2, 0.2)
	titulo_final.modulate.a = 0.0
	var ti := create_tween().set_parallel()
	ti.tween_property(titulo_final, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	ti.tween_property(titulo_final, "modulate:a", 1.0, 0.3)
	_som("vitoria")
	await _esperar(2.6)
	await _fade(1.0, 0.7)
	_terminar()


# ------------------------------------------------------------------ fala
## Mostra uma fala na caixa do topo e espera o jogador passar.
func _falar(quem: String, fala: String) -> void:
	if _acabou:
		return
	var dados: Dictionary = FALANTES.get(quem, {})
	retrato.visible = not dados.is_empty()
	nome.visible = not dados.is_empty()
	if not dados.is_empty():
		retrato.texture = dados.retrato
		nome.text = dados.nome
		nome.add_theme_color_override("font_color", dados.cor)
	texto.text = fala
	texto.visible_characters = 0
	_letras = 0.0
	_falante = quem
	_digitando = true
	_esperando = true
	seta.visible = false
	if caixa_fala.modulate.a < 1.0:
		create_tween().tween_property(caixa_fala, "modulate:a", 1.0, 0.2)
	await avancou
	_falante = ""


func _esconder_fala() -> void:
	create_tween().tween_property(caixa_fala, "modulate:a", 0.0, 0.2)


func _unhandled_input(evento: InputEvent) -> void:
	if _acabou:
		return
	if evento.is_action_pressed("pausar"):
		get_viewport().set_input_as_handled()
		_pular()
		return
	var passou: bool = evento.is_action_pressed("ui_accept") \
		or evento.is_action_pressed("p1_pular") \
		or evento.is_action_pressed("p2_pular") \
		or (evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT)
	if not passou or (evento is InputEventKey and evento.echo):
		return
	get_viewport().set_input_as_handled()
	if _digitando:
		# primeiro aperto: mostra a fala inteira de uma vez
		_letras = texto.text.length()
	elif _esperando:
		_esperando = false
		Jogo.som("clique")
		avancou.emit()


# ------------------------------------------------------------------ a cada quadro
func _process(delta: float) -> void:
	_tempo += delta

	# texto aparecendo letra por letra
	if _digitando:
		_letras += delta * VELOCIDADE_TEXTO
		texto.visible_characters = int(_letras)
		if _letras >= texto.text.length():
			texto.visible_characters = -1
			_digitando = false
	seta.visible = _esperando and not _digitando and fmod(_tempo, 0.8) < 0.5

	# a nave balança devagar no espaço
	balanco.position.y = sin(_tempo * 2.2) * 2.0

	# quem está falando dá pulinhos
	pipo.offset.y = -absf(sin(_tempo * 12.0)) * 2.0 if _falante == "pipo" and _digitando else 0.0
	glinda.offset.y = -absf(sin(_tempo * 12.0)) * 2.0 if _falante == "glinda" and _digitando else 0.0

	# fumaça saindo da nave (quebrada ou decolando)
	if _fumaca_de and _fumaca_de.visible:
		_tempo_fumaca -= delta
		if _tempo_fumaca <= 0.0:
			_tempo_fumaca = 0.12
			var ponto := _fumaca_ponto.rotated(_fumaca_de.rotation) * (_fumaca_de.scale.x / 2.0)
			_fumaca(_fumaca_de.position + ponto)

	# tremor de tela
	if _tempo_tremor > 0.0:
		_tempo_tremor -= delta
		mundo.position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _tremor
		if _tempo_tremor <= 0.0:
			mundo.position = Vector2.ZERO


# ------------------------------------------------------------------ efeitos
func _criar_estrelas(camada: Parallax2D, quantidade: int, brilho: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = quantidade  # sempre o mesmo céu
	for i in quantidade:
		var estrela := Sprite2D.new()
		estrela.texture = TEX_ESTRELA_BRILHO if rng.randf() < 0.18 else TEX_ESTRELA
		estrela.position = Vector2(rng.randf_range(0, 640), rng.randf_range(0, 360))
		estrela.modulate = Color(1, 1, 1, brilho * rng.randf_range(0.5, 1.0))
		camada.add_child(estrela)
		# algumas estrelas piscam
		if rng.randf() < 0.4:
			var t := estrela.create_tween().set_loops()
			t.tween_property(estrela, "modulate:a", 0.15, rng.randf_range(0.6, 1.4))
			t.tween_property(estrela, "modulate:a", estrela.modulate.a, rng.randf_range(0.6, 1.4))


func _fumaca(onde: Vector2) -> void:
	var f: Sprite2D = %ModeloFumaca.duplicate()
	f.visible = true
	f.position = onde + Vector2(randf_range(-3, 3), randf_range(-3, 3))
	f.scale = Vector2.ONE * randf_range(0.7, 1.1)
	f.modulate.a = 0.8
	efeitos.add_child(f)
	var t := f.create_tween().set_parallel()
	t.tween_property(f, "position", f.position + Vector2(randf_range(-14, -6), randf_range(-24, -14)), 1.0)
	t.tween_property(f, "scale", f.scale * 1.8, 1.0)
	t.tween_property(f, "modulate:a", 0.0, 1.0)
	t.chain().tween_callback(f.queue_free)


## Estrelinha que pisca no lugar onde o Pipo está consertando.
func _brilho(onde: Vector2) -> void:
	var b: Sprite2D = %ModeloBrilho.duplicate()
	b.visible = true
	b.position = onde
	b.scale = Vector2.ZERO
	efeitos.add_child(b)
	var t := b.create_tween()
	t.tween_property(b, "scale", Vector2(3, 3), 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(b, "scale", Vector2.ZERO, 0.3)
	t.tween_callback(b.queue_free)


## Uma peça da nave sai de cima de um personagem e voa em arco até a nave.
func _peca_voando(textura: Texture2D, de: Vector2, para: Vector2, tom: float) -> void:
	var p: Sprite2D = %ModeloCoracao.duplicate()
	p.texture = textura
	p.visible = true
	p.position = de
	p.scale = Vector2.ZERO
	efeitos.add_child(p)
	var arco := func(v: float) -> void:
		var pos := de.lerp(para, v)
		pos.y -= sin(v * PI) * 70.0
		p.position = pos
	var t := p.create_tween()
	t.tween_property(p, "scale", Vector2(2, 2), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_method(arco, 0.0, 1.0, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.parallel().tween_property(p, "rotation", TAU, 0.9)
	t.parallel().tween_property(p, "scale", Vector2(1, 1), 0.9).set_ease(Tween.EASE_IN)
	await t.finished
	p.queue_free()
	_som("pesado", tom + 0.4)
	_som("alavanca", tom)
	_brilho(para)
	_brilho(para + Vector2(randf_range(-8, 8), randf_range(-8, 4)))
	_tremer(0.8, 0.12)
	_piscar(corpo_nave, Color(1.4, 1.3, 1.1))


## Um coração sai de cima de um personagem e voa em arco até a nave.
## Quando chega, toca o som (cada vez mais agudo) e a nave pisca.
func _coracao_voando(de: Vector2, para: Vector2, tom: float) -> void:
	var c: Sprite2D = %ModeloCoracao.duplicate()
	c.visible = true
	c.position = de
	c.scale = Vector2.ZERO
	efeitos.add_child(c)
	var arco := func(p: float) -> void:
		var pos := de.lerp(para, p)
		pos.y -= sin(p * PI) * 60.0
		c.position = pos
	var t := c.create_tween()
	t.tween_property(c, "scale", Vector2(2, 2), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_method(arco, 0.0, 1.0, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.parallel().tween_property(c, "scale", Vector2(0.8, 0.8), 0.9).set_ease(Tween.EASE_IN)
	await t.finished
	c.queue_free()
	_som("coracao", tom)
	_brilho(para)
	_piscar(corpo_nave, Color(1.4, 1.1, 1.25))


## A nave (ou outra coisa) fica clarinha por um instante.
func _piscar(alvo: CanvasItem, cor: Color) -> void:
	var t := alvo.create_tween()
	alvo.modulate = cor
	t.tween_property(alvo, "modulate", Color.WHITE, 0.35)


func _limpar_efeitos() -> void:
	for e in efeitos.get_children():
		e.queue_free()


func _tremer(forca: float, duracao: float) -> void:
	_tremor = forca
	_tempo_tremor = duracao


## Pulo em arco de onde o personagem está até o destino.
func _pular_para(quem: AnimatedSprite2D, destino: Vector2, altura: float, duracao: float) -> void:
	var inicio := quem.position
	quem.play("pulo")
	var arco := func(p: float) -> void:
		var pos := inicio.lerp(destino, p)
		pos.y -= sin(p * PI) * altura
		quem.position = pos
	var t := create_tween()
	t.tween_method(arco, 0.0, 1.0, duracao)
	await t.finished
	quem.position = destino
	quem.play("parado")
	# esticadinha ao cair no chão
	var pouso := create_tween()
	pouso.tween_property(quem, "scale", Vector2(2.3, 1.7), 0.06)
	pouso.tween_property(quem, "scale", Vector2(2, 2), 0.12)


func _fade(alvo: float, duracao: float) -> void:
	var t := create_tween()
	t.tween_property(preto, "modulate:a", alvo, duracao)
	await t.finished


func _esperar(segundos: float) -> void:
	await get_tree().create_timer(segundos).timeout


func _som(nome_som: String, tom := 1.0) -> void:
	if not _acabou:
		Jogo.som(nome_som, tom)


## Troca a música da cutscene ("" = parar). Depois de pular a história, não mexe mais.
func _trocar_musica(nome_musica: String, fade := 0.0) -> void:
	if _acabou:
		return
	if nome_musica == "":
		Jogo.parar_musica(fade)
	else:
		Jogo.tocar_musica(nome_musica, fade)


# ------------------------------------------------------------------ saída
func _pular() -> void:
	if _acabou:
		return
	Jogo.som("clique")
	_terminar()


func _terminar() -> void:
	if _acabou:
		return
	_acabou = true
	Jogo.mostrar_tela_final()

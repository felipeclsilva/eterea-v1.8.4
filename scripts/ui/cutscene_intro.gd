extends Node2D
## Cutscene de introdução (aparece ao clicar em "Jogar").
## Conta a história: a nave de Pipo e Glinda quebra no espaço, cai no
## Planeta Verde, as 7 peças da nave se espalham pelo planeta e os dois
## descobrem que só juntos vão conseguir achar as peças e voltar.
##
## Enter, espaço, W, seta para cima ou clique passam a fala.
## Esc ou o botão "Pular história" vão direto para a Fase 1.

signal avancou

const VELOCIDADE_TEXTO := 32.0   ## letras por segundo na caixa de fala
const CHAO_Y := 300.0            ## altura dos personagens em pé (escala 2)
const QTD_ESTRELAS_LONGE := 40
const QTD_ESTRELAS_PERTO := 14

## Música de cada momento da história (arquivos em assets/musica).
## Todas tocam o mesmo tema da amizade, cada uma de um jeito.
const MUSICA_ESPACO := "intro_espaco"     ## viagem tranquila pelo espaço
const MUSICA_PERIGO := "intro_perigo"     ## o motor explode e a nave cai
const MUSICA_PLANETA := "intro_planeta"   ## o Planeta Verde e os talentos
const MUSICA_JUNTOS := "intro_juntos"     ## "...mas juntos, a gente consegue!"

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
const TEX_NAVE_QUEBRADA := preload("res://assets/sprites/cutscene/nave_quebrada.png")

@onready var fundo_espaco: CanvasLayer = %FundoEspaco
@onready var mundo: Node2D = %Mundo
@onready var espaco: Node2D = %Espaco
@onready var superficie: Node2D = %Superficie
@onready var planeta: Sprite2D = %Planeta
@onready var nave_espaco: Node2D = %NaveEspaco
@onready var balanco: Node2D = %Balanco
@onready var fogo: AnimatedSprite2D = %Fogo
@onready var corpo_espaco: Sprite2D = %CorpoEspaco
@onready var nave_caida: Sprite2D = %NaveCaida
@onready var caixa: Sprite2D = %Caixa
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
var _tempo_fumaca := 0.0


func _ready() -> void:
	get_tree().paused = false
	Jogo.tocar_musica(MUSICA_ESPACO, 1.0)
	%BotaoPular.pressed.connect(_pular)
	caixa_fala.modulate.a = 0.0
	preto.modulate.a = 1.0
	_criar_estrelas(%EstrelasLonge, QTD_ESTRELAS_LONGE, 0.55)
	_criar_estrelas(%EstrelasPerto, QTD_ESTRELAS_PERTO, 1.0)
	_rodar()


# ------------------------------------------------------------------ roteiro
func _rodar() -> void:
	await _ato_espaco()
	await _ato_planeta()
	await _ato_final()


## Ato 1: a viagem no espaço e o motor quebrando.
func _ato_espaco() -> void:
	fundo_espaco.visible = true
	espaco.visible = true
	superficie.visible = false
	nave_espaco.position = Vector2(-90, 190)
	var t := create_tween().set_parallel()
	t.tween_property(preto, "modulate:a", 0.0, 1.0)
	t.tween_property(nave_espaco, "position", Vector2(240, 190), 2.4) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await t.finished

	await _falar("", "Pipo e Glinda são melhores amigos.")
	await _falar("", "Eles viajam juntos pelo espaço na sua nave.")
	_esconder_fala()

	# alarme: a nave pisca e treme (a música calma some)
	_trocar_musica("", 0.6)
	_som("alarme")
	_tremer(1.5, 1.2)
	var pisca := create_tween().set_loops(3)
	pisca.tween_property(corpo_espaco, "modulate", Color(1.0, 0.45, 0.45), 0.2)
	pisca.tween_property(corpo_espaco, "modulate", Color.WHITE, 0.2)
	await _esperar(1.3)

	# PUM! o motor explode e entra a música de perigo
	_trocar_musica(MUSICA_PERIGO)
	_som("explosao")
	_tremer(5.0, 0.6)
	_explosao(nave_espaco.position + Vector2(-58, 6), 1.2)
	_explosao(nave_espaco.position + Vector2(-40, -6), 0.8)
	fogo.visible = false
	corpo_espaco.texture = TEX_NAVE_QUEBRADA
	_fumaca_de = nave_espaco
	await _esperar(0.8)

	await _falar("", "De repente... PUM! O motor da nave quebrou!")
	await _falar("pipo", "Socorro! A nave está caindo!")
	await _falar("glinda", "Segura firme, Pipo!")
	_esconder_fala()

	# a nave rodopia e cai no planeta verde
	var queda := create_tween().set_parallel()
	queda.tween_property(nave_espaco, "position", Vector2(530, 112), 2.4) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	queda.tween_property(nave_espaco, "rotation", TAU * 1.5, 2.4).set_ease(Tween.EASE_IN)
	queda.tween_property(nave_espaco, "scale", Vector2(0.3, 0.3), 2.4).set_ease(Tween.EASE_IN)
	queda.tween_property(planeta, "scale", Vector2(2.6, 2.6), 2.4) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	queda.tween_property(planeta, "position", Vector2(520, 150), 2.4)
	queda.tween_property(preto, "modulate:a", 1.0, 0.6).set_delay(1.9)
	await queda.finished
	_fumaca_de = null
	_limpar_efeitos()


## Ato 2: a queda no Planeta Verde e a descoberta dos talentos.
func _ato_planeta() -> void:
	fundo_espaco.visible = false
	espaco.visible = false
	superficie.visible = true
	pipo.visible = false
	glinda.visible = false
	caixa.visible = false
	coracao.visible = false
	nave_caida.position = Vector2(720, -60)
	nave_caida.rotation = 0.7
	await _fade(0.0, 0.8)

	# a nave risca o céu e bate no chão
	_fumaca_de = nave_caida
	var t := create_tween().set_parallel()
	t.tween_property(nave_caida, "position", Vector2(500, 298), 1.1) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(nave_caida, "rotation", 0.35, 1.1)
	await t.finished
	_som("explosao")
	_som("pesado")
	_trocar_musica("", 0.3)
	_tremer(6.0, 0.7)
	_explosao(Vector2(470, 318), 1.3)
	_explosao(Vector2(530, 314), 1.0)
	_explosao(Vector2(500, 300), 0.8)
	var assenta := create_tween()
	assenta.tween_property(nave_caida, "rotation", 0.22, 0.25).set_trans(Tween.TRANS_BACK)
	# com a batida, as peças da nave voam longe, cada uma para um lado
	for i in Jogo.PECAS.size():
		_peca_voa_longe(Jogo.TEXTURAS_PECAS[i], i)
	await _esperar(1.0)

	_trocar_musica(MUSICA_PLANETA, 2.0)
	await _falar("", "Eles caíram num planeta desconhecido: o Planeta Verde!")
	_esconder_fala()

	# os dois saem da nave pulando
	caixa.visible = true
	caixa.position = Vector2(440, 270)
	var cai := create_tween()
	cai.tween_property(caixa, "position", Vector2(392, 306), 0.45) \
		.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_som("pesado", 1.2)
	await _esperar(0.5)
	pipo.position = Vector2(486, 270)
	pipo.flip_h = true
	pipo.visible = true
	_som("pulo_pipo")
	await _pular_para(pipo, Vector2(250, CHAO_Y), 70.0, 0.8)
	pipo.flip_h = false
	glinda.position = Vector2(486, 270)
	glinda.flip_h = true
	glinda.visible = true
	_som("pulo_glinda")
	await _pular_para(glinda, Vector2(320, CHAO_Y), 40.0, 0.9)
	await _esperar(0.3)

	await _falar("glinda", "Ufa! Você está bem, Pipo?")
	await _falar("pipo", "Estou! Mas a nossa nave quebrou...")
	await _falar("glinda", "E as peças da nave voaram para todo lado!")
	await _falar("", "Sete peças se espalharam por sete lugares cheios de desafios.")
	await _falar("", "Para consertar a nave e voltar para casa, eles precisam achar as peças.")

	# talento do Pipo: pulo bem alto
	_som("pulo_pipo")
	_pular_para(pipo, pipo.position, 110.0, 1.0)
	await _falar("pipo", "Eu pulo bem alto!")

	# talento da Glinda: empurra a caixa pesada
	glinda.flip_h = false
	glinda.play("andar")
	var anda := create_tween()
	anda.tween_property(glinda, "position:x", 356.0, 0.5)
	await anda.finished
	_som("empurrar")
	var empurra := create_tween().set_parallel()
	empurra.tween_property(glinda, "position:x", 386.0, 1.0)
	empurra.tween_property(caixa, "position:x", 422.0, 1.0)
	await empurra.finished
	glinda.play("parado")
	await _falar("glinda", "E eu sou forte! Empurro caixas pesadas!")

	glinda.flip_h = true
	glinda.play("andar")
	var volta := create_tween()
	volta.tween_property(glinda, "position:x", 320.0, 0.8)
	await volta.finished
	glinda.play("parado")
	await _falar("", "Cada um tem um talento diferente.")
	await _falar("pipo", "Sozinho eu não consigo...")
	_trocar_musica(MUSICA_JUNTOS, 0.4)
	await _falar("glinda", "...mas juntos, a gente consegue!")
	_esconder_fala()


## Ato 3: a dupla comemora e o jogo começa.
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
	_som("bandeira")
	await _esperar(2.2)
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

	# fumaça saindo da nave quebrada
	if _fumaca_de and _fumaca_de.visible:
		_tempo_fumaca -= delta
		if _tempo_fumaca <= 0.0:
			_tempo_fumaca = 0.12
			var atras := Vector2(-48, 4).rotated(_fumaca_de.rotation) * (_fumaca_de.scale.x / 2.0)
			_fumaca(_fumaca_de.position + atras)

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


func _explosao(onde: Vector2, tamanho := 1.0) -> void:
	var e: AnimatedSprite2D = %ModeloExplosao.duplicate()
	e.visible = true
	e.position = onde
	e.scale = Vector2(2, 2) * tamanho
	efeitos.add_child(e)
	e.play("explodir")
	e.animation_finished.connect(e.queue_free)


## Uma peça da nave sai voando da batida e some longe (cada uma vai para um lado).
func _peca_voa_longe(textura: Texture2D, n: int) -> void:
	var p := Sprite2D.new()
	p.texture = textura
	p.scale = Vector2(2, 2)
	var de := nave_caida.position + Vector2(randf_range(-16, 16), -10)
	p.position = de
	efeitos.add_child(p)
	var lado := -1.0 if n % 2 == 0 else 1.0
	var para := Vector2(500 + lado * (180 + n * 40), -40)
	var altura := 120.0 + n * 18.0
	var arco := func(v: float) -> void:
		var pos := de.lerp(para, v)
		pos.y -= sin(v * PI) * altura
		p.position = pos
	var t := p.create_tween()
	t.tween_interval(n * 0.08)
	t.tween_method(arco, 0.0, 1.0, 1.4).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(p, "rotation", lado * TAU * 2.0, 1.4)
	t.tween_callback(p.queue_free)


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
	Jogo.iniciar_jogo()

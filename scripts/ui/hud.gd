extends CanvasLayer
## Interface durante a fase: peças da nave, nome da fase, caixa de texto,
## pausa (Esc) e painel de fase concluída.
##
## As 7 peças da nave ficam soltas, alinhadas no canto esquerdo: apagadinhas
## (cinza) até a dupla encontrar, e aí vão colorindo. A peça escondida nesta
## fase pisca de leve para as crianças saberem o que procurar.
##
## Quando alguém chega perto de uma placa, o mini tutorial desenhado aparece
## num cartão no canto direito, embaixo do número da fase.
##
## Os textos (alavancas, porta e avisos) aparecem numa única caixa no topo
## da tela. Se um personagem passar por trás dela, a caixa fica quase
## transparente para ninguém perder a ação.

const ALFA_ATRAS := 0.2          ## transparência quando alguém está atrás
const TEMPO_CONTROLES := 7.0     ## segundos mostrando os controles no começo
const LARGURA_MAXIMA := 320.0    ## largura máxima do texto antes de quebrar a linha
const TUTORIAL := preload("res://scripts/objetos/balao_tutorial.gd")
const TOPO_TUTORIAL := 32.0      ## o cartão do tutorial fica logo abaixo do número da fase
const TEX_ESTRELA := preload("res://assets/sprites/objetos/estrela.png")
const TEX_ESTRELINHA := preload("res://assets/sprites/objetos/estrelinha.png")
const TEX_PORTA := preload("res://assets/sprites/objetos/porta_base.png")
const ATRASO_NOTA := 1.6         ## quando a primeira estrelinha da nota acende (o painel aparece em 1.2 s)

@onready var linha_pecas: HBoxContainer = %LinhaPecas
@onready var linha_pecas_fim: HBoxContainer = %LinhaPecasFim
@onready var label_estrelas: Label = %LabelEstrelas
@onready var nota: HBoxContainer = %Nota
@onready var label_fase: Label = %LabelFase
@onready var caixa_texto: PanelContainer = %CaixaTexto
@onready var texto: Label = %Texto
@onready var controles: PanelContainer = %Controles
@onready var painel_pausa: Control = %PainelPausa
@onready var painel_fim: Control = %PainelFim
@onready var label_licao: Label = %LabelLicao
@onready var label_resultado: Label = %LabelResultado
@onready var botao_continuar: Button = %BotaoContinuar
@onready var botao_proxima: Button = %BotaoProxima

var _dica := ""                  ## texto fixo (placa/alavanca/porta por perto)
var _aviso := ""                 ## aviso rápido (tem prioridade sobre a dica)
var _tempo_aviso := 0.0
var _tempo_controles := TEMPO_CONTROLES
var _alfa_caixa := 0.0
var _alfa_controles := 1.0
var _tempo := 0.0
var _icones: Array[TextureRect] = []   ## ícones das peças no canto da tela
var _tutorial: Node2D            ## cartão com o mini tutorial das placas


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	painel_pausa.visible = false
	painel_fim.visible = false
	caixa_texto.modulate.a = 0.0
	var fase := get_parent()
	if "nome_fase" in fase:
		# "Fase 1 - Cada um tem um talento" -> canto mostra só "Fase 1"
		label_fase.text = fase.nome_fase.get_slice(" - ", 0)
	_icones = _montar_pecas(linha_pecas)
	# o cartão do tutorial fica por baixo dos painéis de pausa e de fim de fase
	_tutorial = TUTORIAL.new()
	_tutorial.set("na_tela", true)
	add_child(_tutorial)
	move_child(_tutorial, painel_pausa.get_index())
	Jogo.tutorial_mudou.connect(_tutorial_mudou)
	Jogo.peca_coletada.connect(_peca_coletada)
	Jogo.estrelas_mudaram.connect(_estrelas_mudaram)
	_estrelas_mudaram(Jogo.estrelas_pegas, Jogo.estrelas_total)
	Jogo.mensagem.connect(_mostrar_aviso)
	Jogo.dica_mudou.connect(func(t: String): _dica = t)
	Jogo.fase_concluida.connect(_fase_concluida)
	botao_continuar.pressed.connect(_continuar)
	%BotaoReiniciar.pressed.connect(func(): Jogo.som("clique"); Jogo.reiniciar_fase())
	%BotaoMenu.pressed.connect(func(): Jogo.som("clique"); Jogo.ir_menu())
	botao_proxima.pressed.connect(func(): Jogo.som("clique"); Jogo.proxima_fase())
	# o nome completo da fase aparece primeiro na caixa de texto
	if "nome_fase" in fase:
		_mostrar_aviso(fase.nome_fase, 2.5)


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	_tempo += delta
	# a peça desta fase (ainda não encontrada) "chama" de leve
	var i := Jogo.peca_da_fase()
	if i < _icones.size() and not Jogo.tem_peca(i):
		var pulso := 0.5 + 0.5 * sin(_tempo * 5.0)
		(_icones[i].material as ShaderMaterial).set_shader_parameter("cor", pulso * 0.35)
		_icones[i].position.y = -roundf(absf(sin(_tempo * 3.0)) * 2.0)
	_tempo_aviso -= delta
	_tempo_controles -= delta

	# qual texto mostrar
	var atual := _aviso if _tempo_aviso > 0.0 else _dica
	if atual != "" and atual != texto.text:
		texto.text = atual
		# a caixa encolhe para textos curtos e quebra linha nos compridos
		var fonte := texto.get_theme_font("font")
		var largura := fonte.get_string_size(atual, HORIZONTAL_ALIGNMENT_LEFT, -1, texto.get_theme_font_size("font_size")).x
		texto.custom_minimum_size.x = minf(ceilf(largura) + 2.0, LARGURA_MAXIMA)
		caixa_texto.reset_size()
		caixa_texto.position.x = (get_viewport().get_visible_rect().size.x - caixa_texto.size.x) / 2.0

	# transparência: some quando não há texto, fica clarinha se tem alguém atrás
	var alvo := 1.0 if atual != "" else 0.0
	if alvo > 0.0 and _alguem_atras(caixa_texto):
		alvo = ALFA_ATRAS
	_alfa_caixa = move_toward(_alfa_caixa, alvo, delta * 6.0)
	caixa_texto.modulate.a = _alfa_caixa

	var alvo_controles := 1.0 if _tempo_controles > 0.0 else 0.0
	if alvo_controles > 0.0 and _alguem_atras(controles):
		alvo_controles = ALFA_ATRAS
	_alfa_controles = move_toward(_alfa_controles, alvo_controles, delta * 3.0)
	controles.modulate.a = _alfa_controles
	controles.visible = _alfa_controles > 0.01


## Algum personagem está atrás desta caixa? (testa os pés e a cabeça)
func _alguem_atras(caixa: Control) -> bool:
	var area := caixa.get_global_rect().grow(6)
	var tela := get_viewport().get_canvas_transform()
	for j in get_tree().get_nodes_in_group("jogador"):
		var pes: Vector2 = tela * j.global_position
		var cabeca: Vector2 = tela * (j.global_position + Vector2(0, -24))
		if area.has_point(pes) or area.has_point(cabeca) or area.has_point((pes + cabeca) / 2.0):
			return true
	return false


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("pausar") and not painel_fim.visible:
		if painel_pausa.visible:
			_continuar()
		else:
			_pausar()
		get_viewport().set_input_as_handled()


func _pausar() -> void:
	Jogo.som("clique")
	get_tree().paused = true
	painel_pausa.visible = true
	botao_continuar.grab_focus()


func _continuar() -> void:
	Jogo.som("clique")
	get_tree().paused = false
	painel_pausa.visible = false


## Cria um ícone para cada peça da nave (apagadinho ou colorido).
func _montar_pecas(linha: HBoxContainer) -> Array[TextureRect]:
	for filho in linha.get_children():
		filho.queue_free()
	var icones: Array[TextureRect] = []
	for i in Jogo.PECAS.size():
		var icone := TextureRect.new()
		icone.texture = Jogo.TEXTURAS_PECAS[i]
		icone.custom_minimum_size = Vector2(16, 16)
		icone.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icone.pivot_offset = Vector2(8, 8)
		icone.material = Jogo.material_peca(Jogo.tem_peca(i))
		linha.add_child(icone)
		icones.append(icone)
	return icones


## A peça foi encontrada: o ícone dá um pulo e vai colorindo.
func _peca_coletada(indice: int) -> void:
	if indice >= _icones.size():
		return
	var icone := _icones[indice]
	icone.position.y = 0.0
	var t := create_tween().set_parallel()
	t.tween_property(icone.material, "shader_parameter/cor", 1.0, 0.8).from(0.0)
	t.tween_property(icone, "scale", Vector2.ONE, 0.5).from(Vector2(2.2, 2.2)) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Contador de estrelas embaixo das peças (dá um pulinho a cada estrela).
func _estrelas_mudaram(pegas: int, total: int) -> void:
	label_estrelas.text = "%d/%d" % [pegas, total]
	label_estrelas.get_parent().visible = total > 0
	if pegas > 0:
		label_estrelas.pivot_offset = label_estrelas.size / 2.0
		create_tween().tween_property(label_estrelas, "scale", Vector2.ONE, 0.25).from(Vector2(1.4, 1.4))


## Nota da fase: 3 estrelinhas, cada uma com o seu motivo embaixo.
## As que a dupla ganhou acendem uma de cada vez; as outras ficam apagadas.
func _montar_nota() -> void:
	for filho in nota.get_children():
		filho.queue_free()
	var motivos := [
		[TEX_PORTA, "Chegaram juntos"],
		[Jogo.TEXTURAS_PECAS[Jogo.peca_da_fase()], "Peça da nave"],
		[TEX_ESTRELINHA, "Estrelas %d/%d" % [Jogo.estrelas_pegas, Jogo.estrelas_total]],
	]
	for i in motivos.size():
		var ganhou: bool = Jogo.motivos_nota[i] if i < Jogo.motivos_nota.size() else false
		var coluna := VBoxContainer.new()
		coluna.alignment = BoxContainer.ALIGNMENT_CENTER
		coluna.add_theme_constant_override("separation", 2)
		coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var estrela := TextureRect.new()
		estrela.texture = TEX_ESTRELA
		estrela.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		estrela.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		estrela.custom_minimum_size = Vector2(26, 26)
		estrela.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		estrela.pivot_offset = Vector2(13, 13)
		estrela.material = Jogo.material_peca(false)
		coluna.add_child(estrela)
		var linha := HBoxContainer.new()
		linha.alignment = BoxContainer.ALIGNMENT_CENTER
		linha.add_theme_constant_override("separation", 3)
		var icone := TextureRect.new()
		icone.texture = motivos[i][0]
		icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icone.custom_minimum_size = Vector2(14, 14)
		icone.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		linha.add_child(icone)
		var texto_motivo := Label.new()
		texto_motivo.text = motivos[i][1]
		linha.add_child(texto_motivo)
		coluna.add_child(linha)
		nota.add_child(coluna)
		if ganhou:
			var t := create_tween()
			t.tween_interval(ATRASO_NOTA + i * 0.45)
			t.tween_callback(Jogo.som.bind("coracao", 1.2 + i * 0.15))
			t.tween_property(estrela.material, "shader_parameter/cor", 1.0, 0.25)
			t.parallel().tween_property(estrela, "scale", Vector2.ONE, 0.35).from(Vector2(1.8, 1.8)) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		else:
			linha.modulate.a = 0.45


## Mostra (ou esconde, com "") o mini tutorial de uma placa no canto direito.
func _tutorial_mudou(nome: String) -> void:
	if nome == "":
		_tutorial.call("fechar")
		return
	_tutorial.call("configurar", nome)
	var tam: Vector2 = _tutorial.call("tamanho")
	var largura := get_viewport().get_visible_rect().size.x
	# a origem do cartão é o meio da borda de baixo
	_tutorial.position = Vector2(roundf(largura - 8.0 - tam.x / 2.0), TOPO_TUTORIAL + 2.0 + tam.y)
	_tutorial.call("abrir")


func _mostrar_aviso(t: String, duracao: float) -> void:
	_aviso = t
	_tempo_aviso = duracao


func _fase_concluida() -> void:
	var fase := get_parent()
	label_licao.text = fase.licao if "licao" in fase else ""
	var peca := Jogo.peca_da_fase()
	if Jogo.peca_achada_agora:
		label_resultado.text = "Peça da nave: %s!" % Jogo.PECAS[peca].titulo
	elif Jogo.tem_peca(peca):
		label_resultado.text = "Vocês já tinham achado esta peça!"
	else:
		label_resultado.text = "A peça desta fase ficou escondida..."
	_montar_nota()
	var icones_fim := _montar_pecas(linha_pecas_fim)
	if Jogo.peca_achada_agora and peca < icones_fim.size():
		# a peça nova vai colorindo de novo, quando o painel aparece
		var icone := icones_fim[peca]
		icone.pivot_offset = Vector2(8, 8)
		var mat := icone.material as ShaderMaterial
		mat.set_shader_parameter("cor", 0.0)
		var t := create_tween()
		t.tween_interval(1.5)
		t.tween_property(mat, "shader_parameter/cor", 1.0, 0.7)
		t.parallel().tween_property(icone, "scale", Vector2.ONE, 0.5).from(Vector2(2, 2)) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	botao_proxima.text = "Ir para o final" if Jogo.fase_atual >= Jogo.FASES.size() - 1 else "Próxima fase"
	_dica = ""
	_tutorial.call("fechar")
	_tempo_aviso = 0.0
	_tempo_controles = 0.0
	await get_tree().create_timer(1.2).timeout
	painel_fim.visible = true
	painel_fim.modulate.a = 0.0
	create_tween().tween_property(painel_fim, "modulate:a", 1.0, 0.3)
	botao_proxima.grab_focus()

extends Control
## Menu principal: Jogar (abre a cutscene com a história), Como jogar, Fases e Sair.
##
## O título balança letra por letra, as 7 peças da nave flutuam em volta dele
## (apagadinhas até a dupla encontrar), a nave quebrada solta fumaça e
## Pipo e Glinda dão pulinhos, um de cada vez.

const TEX_FUMACA := preload("res://assets/sprites/cutscene/fumaca.png")
const TEX_PIPO := preload("res://assets/sprites/personagens/pipo_1.png")
const TEX_GLINDA := preload("res://assets/sprites/personagens/glinda_1.png")
const TEX_PORTA := preload("res://assets/sprites/objetos/porta_base.png")
const TEX_BANDEIRA := preload("res://assets/sprites/objetos/bandeira_pano.png")
const TEX_ESTRELA := preload("res://assets/sprites/objetos/estrela.png")
const PASTA_TUTORIAL := "res://assets/sprites/tutorial/%s.png"

const TITULO := "Etérea"
const TAMANHO_TITULO := 96
## Onde cada peça da nave flutua (um arco em volta do título).
const POSICOES_PECAS := [
	Vector2(140, 92), Vector2(160, 56), Vector2(196, 26), Vector2(320, 16),
	Vector2(444, 26), Vector2(480, 56), Vector2(500, 92),
]
const COR_PIPO := Color(0.22, 0.72, 0.39)
const COR_GLINDA := Color(0.69, 0.24, 0.33)

@onready var painel_menu: Control = %PainelMenu
@onready var painel_como: Control = %PainelComoJogar
@onready var painel_fases: Control = %PainelFases
@onready var cabecalho: Control = %Cabecalho
@onready var letras: Control = %Letras
@onready var pecas: Control = %Pecas
@onready var pipo: AnimatedSprite2D = %Pipo
@onready var glinda: AnimatedSprite2D = %Glinda
@onready var nave: Sprite2D = %Nave
@onready var efeitos: Node2D = %Efeitos
@onready var botao_jogar: Button = %BotaoJogar

var _tempo := 0.0
var _tempo_fumaca := 0.0
var _letras: Array[Label] = []
var _sprites_pecas: Array[Sprite2D] = []


func _ready() -> void:
	get_tree().paused = false
	Jogo.tocar_musica(Jogo.MUSICA_PRINCIPAL)
	_montar_titulo()
	_montar_pecas()
	_montar_como_jogar()
	_montar_fases()
	_mostrar(painel_menu)
	%BotaoJogar.pressed.connect(_clique.bind(func(): Jogo.mostrar_introducao()))
	%BotaoComoJogar.pressed.connect(_clique.bind(func(): _mostrar(painel_como)))
	%BotaoFases.pressed.connect(_clique.bind(func(): _mostrar(painel_fases)))
	%BotaoSair.pressed.connect(_clique.bind(func(): get_tree().quit()))
	%BotaoVoltarComo.pressed.connect(_clique.bind(func(): _mostrar(painel_menu)))
	%BotaoVoltarFases.pressed.connect(_clique.bind(func(): _mostrar(painel_menu)))
	# na web não existe "sair do jogo"
	if OS.has_feature("web"):
		%BotaoSair.visible = false
	# o título entra caindo, letra por letra
	for i in _letras.size():
		var l := _letras[i]
		l.modulate.a = 0.0
		var t := l.create_tween()
		t.tween_interval(0.1 + i * 0.08)
		t.tween_property(l, "modulate:a", 1.0, 0.2)


# ------------------------------------------------------------------ montagem
## Cada letra do título é um Label separado, para poder balançar sozinha.
func _montar_titulo() -> void:
	var fonte: Font = get_theme_font("font", "Label")
	var larguras: Array[float] = []
	var total := 0.0
	for ch in TITULO:
		var w := fonte.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, TAMANHO_TITULO).x
		larguras.append(w)
		total += w
	var x := roundf((letras.size.x - total) / 2.0)
	for i in TITULO.length():
		var l := Label.new()
		l.text = TITULO[i]
		l.theme_type_variation = &"TituloJogo"
		l.add_theme_font_size_override("font_size", TAMANHO_TITULO)
		l.add_theme_color_override("font_shadow_color", Color(0.1, 0.11, 0.17, 0.55))
		l.add_theme_constant_override("shadow_offset_x", 4)
		l.add_theme_constant_override("shadow_offset_y", 4)
		l.add_theme_constant_override("outline_size", 8)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.position = Vector2(x, 0)
		letras.add_child(l)
		_letras.append(l)
		x += larguras[i]


## As 7 peças da nave flutuam em volta do título.
func _montar_pecas() -> void:
	for i in Jogo.PECAS.size():
		var s := Sprite2D.new()
		s.texture = Jogo.TEXTURAS_PECAS[i]
		s.scale = Vector2(2, 2)
		s.position = POSICOES_PECAS[i]
		s.material = Jogo.material_peca(Jogo.tem_peca(i))
		pecas.add_child(s)
		_sprites_pecas.append(s)


## "Como jogar" com desenhos: cada personagem com as suas teclas e o seu talento.
func _montar_como_jogar() -> void:
	var duplas: HBoxContainer = %Duplas
	duplas.add_child(_cartao(TEX_PIPO, "PIPO", COR_PIPO, ["tecla_a", "tecla_w", "tecla_d", "tecla_s"],
		"Pula bem alto!"))
	duplas.add_child(_cartao(TEX_GLINDA, "GLINDA", COR_GLINDA, ["tecla_esq", "tecla_cima", "tecla_dir", "tecla_baixo"],
		"É forte: empurra caixas!"))
	var regras: VBoxContainer = %Regras
	regras.add_child(_regra([_tex("portao_azul"), _tex("botao_azul")],
		"Botão, alavanca e portão da mesma cor funcionam juntos."))
	regras.add_child(_regra([TEX_GLINDA, TEX_PIPO], "Um pode subir na cabeça do outro: é a escadinha!"))
	regras.add_child(_regra([Jogo.TEXTURAS_PECAS[0]], "Cada fase esconde uma peça da nave. Achem todas!"))
	regras.add_child(_regra([TEX_ESTRELA], "Peguem as estrelas: elas mostram o caminho!"))
	regras.add_child(_regra([TEX_PORTA], "A fase só termina quando os DOIS chegam na porta."))
	regras.add_child(_regra([TEX_BANDEIRA], "Caiu? Tudo bem! Vocês voltam para a última bandeira."))


func _cartao(retrato: Texture2D, nome: String, cor: Color, teclas: Array, talento: String) -> Control:
	var caixa := PanelContainer.new()
	caixa.theme_type_variation = &"CaixaPequena"
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 6)
	caixa.add_child(linha)
	linha.add_child(_icone(retrato, 2))
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 1)
	linha.add_child(coluna)
	var titulo := Label.new()
	titulo.text = nome
	titulo.add_theme_color_override("font_color", cor)
	coluna.add_child(titulo)
	var linha_teclas := HBoxContainer.new()
	linha_teclas.add_theme_constant_override("separation", 2)
	for t in teclas:
		linha_teclas.add_child(_icone(_tex(t), 2))
	coluna.add_child(linha_teclas)
	var texto := Label.new()
	texto.text = talento
	coluna.add_child(texto)
	return caixa


func _regra(icones: Array, texto: String) -> Control:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 4)
	var area := HBoxContainer.new()
	area.custom_minimum_size = Vector2(50, 18)
	area.alignment = BoxContainer.ALIGNMENT_END
	area.add_theme_constant_override("separation", 1)
	for t in icones:
		area.add_child(_icone(t, 1))
	linha.add_child(area)
	var l := Label.new()
	l.text = texto
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	linha.add_child(l)
	return linha


func _icone(textura: Texture2D, escala: int) -> TextureRect:
	var r := TextureRect.new()
	r.texture = textura
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = textura.get_size() * escala
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _tex(nome: String) -> Texture2D:
	return load(PASTA_TUTORIAL % nome)


## Um botão por fase, com a peça da nave escondida nela (colorida se já achada)
## e, do lado, a melhor nota da fase (até 3 estrelinhas).
func _montar_fases() -> void:
	var grade: GridContainer = %GradeFases
	for i in Jogo.FASES.size():
		var b := Button.new()
		b.text = "%d. %s" % [i + 1, Jogo.NOMES_FASES[i]]
		b.icon = Jogo.TEXTURAS_PECAS[i] if i < Jogo.TEXTURAS_PECAS.size() else null
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(196, 26)
		if not Jogo.tem_peca(i):
			var apagado := Color(0.35, 0.38, 0.5, 0.6)
			for nome_cor in ["icon_normal_color", "icon_hover_color", "icon_focus_color", "icon_pressed_color"]:
				b.add_theme_color_override(nome_cor, apagado)
		b.pressed.connect(_clique.bind(func(): Jogo.ir_para_fase(i)))
		var celula := HBoxContainer.new()
		celula.add_theme_constant_override("separation", 3)
		celula.add_child(b)
		var nota: int = Jogo.notas_por_fase.get(i, 0)
		for n in Jogo.NOTA_MAXIMA:
			var estrela := _icone(TEX_ESTRELA, 1)
			estrela.material = Jogo.material_peca(n < nota)
			celula.add_child(estrela)
		grade.add_child(celula)


# ------------------------------------------------------------------ navegação
func _clique(acao: Callable) -> void:
	Jogo.som("clique")
	acao.call()


func _mostrar(painel: Control) -> void:
	for p in [painel_menu, painel_como, painel_fases]:
		p.visible = p == painel
	# o título só aparece no menu, para os painéis caberem na tela
	var no_menu := painel == painel_menu
	cabecalho.visible = no_menu
	$Centro.offset_top = 116.0 if no_menu else 0.0
	$Centro.offset_bottom = -100.0 if no_menu else -22.0
	var primeiro := _primeiro_botao(painel)
	if primeiro:
		primeiro.grab_focus.call_deferred()


func _primeiro_botao(no: Node) -> Button:
	for filho in no.get_children():
		if filho is Button and filho.visible:
			return filho
		var achado := _primeiro_botao(filho)
		if achado:
			return achado
	return null


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("pausar") and not painel_menu.visible:
		Jogo.som("clique")
		_mostrar(painel_menu)


# ------------------------------------------------------------------ animação
func _process(delta: float) -> void:
	_tempo += delta

	# Pipo e Glinda dão pulinhos, um de cada vez
	var p1 := absf(sin(_tempo * 3.0))
	var p2 := absf(sin(_tempo * 3.0 + PI / 2.0))
	pipo.position.y = 300.0 - p1 * 10.0
	glinda.position.y = 300.0 - p2 * 6.0
	pipo.play("pulo" if p1 > 0.15 else "parado")
	glinda.play("pulo" if p2 > 0.15 else "parado")

	# o título balança como uma onda
	for i in _letras.size():
		_letras[i].position.y = roundf(sin(_tempo * 2.5 + i * 0.7) * 4.0)

	# as peças flutuam
	for i in _sprites_pecas.size():
		var base: Vector2 = POSICOES_PECAS[i]
		_sprites_pecas[i].position = base + Vector2(0, roundf(sin(_tempo * 2.0 + i * 0.9) * 3.0))

	# o botão Jogar "respira" para chamar a atenção
	botao_jogar.pivot_offset = botao_jogar.size / 2.0
	var s := 1.0 + absf(sin(_tempo * 2.2)) * 0.06
	botao_jogar.scale = Vector2(s, s)

	# fumaça saindo da nave quebrada
	_tempo_fumaca -= delta
	if _tempo_fumaca <= 0.0:
		_tempo_fumaca = 0.3
		_fumaca(nave.position + (Vector2(-48, 4) * nave.scale).rotated(nave.rotation))


func _fumaca(onde: Vector2) -> void:
	var f := Sprite2D.new()
	f.texture = TEX_FUMACA
	f.position = onde + Vector2(randf_range(-3, 3), randf_range(-3, 3))
	f.scale = Vector2.ONE * randf_range(0.8, 1.2)
	f.modulate.a = 0.7
	efeitos.add_child(f)
	var t := f.create_tween().set_parallel()
	t.tween_property(f, "position", f.position + Vector2(randf_range(-16, -6), randf_range(-40, -26)), 1.4)
	t.tween_property(f, "scale", f.scale * 2.0, 1.4)
	t.tween_property(f, "modulate:a", 0.0, 1.4)
	t.chain().tween_callback(f.queue_free)

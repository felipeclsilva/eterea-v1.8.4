extends Control
## Tela final: parabéns para a dupla!

@onready var label_pecas: Label = %LabelPecas
@onready var linha_pecas: HBoxContainer = %LinhaPecas
@onready var pipo: AnimatedSprite2D = %Pipo
@onready var glinda: AnimatedSprite2D = %Glinda

var _tempo := 0.0


func _ready() -> void:
	Jogo.tocar_musica("final")
	var total := Jogo.PECAS.size()
	if Jogo.total_pecas() == total:
		label_pecas.text = "Vocês acharam TODAS as %d peças da nave!" % total
	else:
		label_pecas.text = "Vocês acharam %d de %d peças da nave!" % [Jogo.total_pecas(), total]
	label_pecas.text += "\nE pegaram %d de %d estrelas!" % [Jogo.total_estrelas(), Jogo.total_estrelas_possiveis()]
	# as peças aparecem uma de cada vez, colorindo
	for i in total:
		var icone := TextureRect.new()
		icone.texture = Jogo.TEXTURAS_PECAS[i]
		icone.custom_minimum_size = Vector2(16, 16)
		icone.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		icone.material = Jogo.material_peca(false)
		linha_pecas.add_child(icone)
		if Jogo.tem_peca(i):
			var t := create_tween()
			t.tween_interval(0.4 + i * 0.25)
			t.tween_property(icone.material, "shader_parameter/cor", 1.0, 0.4)
	%BotaoDeNovo.pressed.connect(func(): Jogo.som("clique"); Jogo.iniciar_jogo())
	%BotaoMenu.pressed.connect(func(): Jogo.som("clique"); Jogo.ir_menu())
	%BotaoDeNovo.grab_focus.call_deferred()


func _process(delta: float) -> void:
	# a dupla comemora pulando
	_tempo += delta
	var p1 := absf(sin(_tempo * 5.0))
	var p2 := absf(sin(_tempo * 5.0 + 1.5))
	pipo.position.y = 300.0 - p1 * 20.0
	glinda.position.y = 300.0 - p2 * 12.0
	pipo.play("pulo" if p1 > 0.15 else "parado")
	glinda.play("pulo" if p2 > 0.15 else "parado")

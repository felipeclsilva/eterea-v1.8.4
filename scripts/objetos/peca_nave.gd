extends Area2D
## Peça da nave: cada fase esconde uma peça num lugar que só a dupla alcança.
## Quem encostar pega a peça para os dois. No HUD, a peça sai de "apagadinha"
## e fica colorida. Se a peça já foi encontrada antes (ao repetir a fase),
## ela aparece transparente, só para lembrar onde estava.

## Qual peça é esta (posição em Jogo.PECAS). -1 = a peça da fase atual.
@export_range(-1, 6) var indice := -1

const TEX_BRILHO := preload("res://assets/sprites/cutscene/estrela_brilho.png")

var _pega := false
var _tempo := 0.0
var _tempo_faisca := 0.0

@onready var sprite: Sprite2D = $Sprite


func _ready() -> void:
	add_to_group("peca")
	if indice < 0:
		indice = Jogo.peca_da_fase()
	sprite.texture = Jogo.TEXTURAS_PECAS[indice]
	body_entered.connect(_entrou)
	_tempo = randf() * TAU
	if Jogo.tem_peca(indice):
		_pega = true
		sprite.modulate.a = 0.3


func _process(delta: float) -> void:
	_tempo += delta
	sprite.position.y = roundf(sin(_tempo * 3.0) * 2.0)
	queue_redraw()
	if _pega:
		return
	# faisquinhas em volta da peça para chamar a atenção
	_tempo_faisca -= delta
	if _tempo_faisca <= 0.0:
		_tempo_faisca = 0.45
		_faisca()


## Um brilho redondo e suave atrás da peça.
func _draw() -> void:
	if _pega:
		return
	var r := 10.0 + sin(_tempo * 4.0) * 1.5
	draw_circle(Vector2(0, sprite.position.y), r, Color(1.0, 0.95, 0.6, 0.25))
	draw_circle(Vector2(0, sprite.position.y), r * 0.65, Color(1.0, 0.98, 0.8, 0.3))


func _faisca() -> void:
	var f := Sprite2D.new()
	f.texture = TEX_BRILHO
	f.position = Vector2(randf_range(-11, 11), randf_range(-12, 8)).round()
	f.scale = Vector2.ZERO
	f.z_index = 1
	add_child(f)
	var t := f.create_tween()
	t.tween_property(f, "scale", Vector2.ONE, 0.15)
	t.tween_property(f, "position:y", f.position.y - 6.0, 0.4)
	t.parallel().tween_property(f, "modulate:a", 0.0, 0.4)
	t.tween_callback(f.queue_free)


func _entrou(corpo: Node2D) -> void:
	if _pega or not corpo is Jogador:
		return
	_pega = true
	Jogo.pegar_peca(indice)
	Jogo.avisar("Vocês acharam %s da nave!" % Jogo.PECAS[indice].nome, 3.0)
	var t := create_tween().set_parallel()
	t.tween_property(sprite, "position:y", -26.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(sprite, "scale", Vector2(2, 2), 0.45)
	t.tween_property(sprite, "modulate:a", 0.0, 0.3).set_delay(0.35)
	t.chain().tween_callback(queue_free)

extends Area2D
## Estrelinha: coletável só por diversão. As estrelas também formam trilhas
## que mostram o caminho da fase (e algumas ficam escondidas em lugares difíceis).

var _pega := false
var _tempo := 0.0

@onready var sprite: Sprite2D = $Sprite


func _ready() -> void:
	add_to_group("estrela")
	body_entered.connect(_entrou)
	_tempo = global_position.x * 0.04  # cada estrela balança num tempo diferente


func _process(delta: float) -> void:
	if _pega:
		return
	_tempo += delta
	sprite.position.y = roundf(sin(_tempo * 3.0) * 1.5)


func _entrou(corpo: Node2D) -> void:
	if _pega or not corpo is Jogador:
		return
	_pega = true
	Jogo.pegar_estrela()
	var t := create_tween().set_parallel()
	t.tween_property(sprite, "position:y", -14.0, 0.3).set_ease(Tween.EASE_OUT)
	t.tween_property(sprite, "scale", Vector2(1.6, 1.6), 0.3)
	t.tween_property(sprite, "modulate:a", 0.0, 0.3)
	t.chain().tween_callback(queue_free)

extends Node2D
## Cenário do menu principal: sol, morros ao longe e brilhinhos no céu.
## Tudo é desenhado aqui mesmo (sem imagens), em blocos, no estilo pixel.

const COR_SOL := Color(1.0, 0.93, 0.6)
const COR_SOL_BRILHO := Color(1.0, 0.95, 0.7, 0.25)
const COR_MORRO_LONGE := Color(0.62, 0.82, 0.86)
const COR_MORRO_PERTO := Color(0.5, 0.78, 0.55)
const COR_MORRO_SOMBRA := Color(0.42, 0.68, 0.48)
const TEX_BRILHO := preload("res://assets/sprites/cutscene/estrela_brilho.png")

var _tempo := 0.0
var _tempo_brilho := 0.0


func _process(delta: float) -> void:
	_tempo += delta
	queue_redraw()
	# brilhinhos que aparecem e somem no céu
	_tempo_brilho -= delta
	if _tempo_brilho <= 0.0:
		_tempo_brilho = randf_range(0.25, 0.6)
		_brilho()


func _draw() -> void:
	# sol com um brilho que "respira"
	var sol := Vector2(560, 58)
	var r := 22.0 + sin(_tempo * 1.5) * 2.0
	draw_circle(sol, r + 14.0, COR_SOL_BRILHO)
	draw_circle(sol, r + 7.0, COR_SOL_BRILHO)
	draw_circle(sol, r, COR_SOL)
	# morros ao longe (dois andares), feitos de colunas de 4 px
	_morros(250.0, 26.0, 0.018, 0.0, COR_MORRO_LONGE)
	_morros(286.0, 20.0, 0.026, 1.7, COR_MORRO_PERTO)
	_morros(300.0, 10.0, 0.04, 3.1, COR_MORRO_SOMBRA)


func _morros(base: float, altura: float, freq: float, fase: float, cor: Color) -> void:
	for x in range(0, 640, 4):
		var y := base - absf(sin(x * freq + fase)) * altura - sin(x * freq * 2.3 + fase) * altura * 0.3
		y = floorf(y / 2.0) * 2.0  # degrauzinhos de pixel
		draw_rect(Rect2(x, y, 4, 330 - y), cor)


func _brilho() -> void:
	var b := Sprite2D.new()
	b.texture = TEX_BRILHO
	b.position = Vector2(randf_range(10, 630), randf_range(10, 150)).round()
	b.scale = Vector2.ZERO
	add_child(b)
	var t := b.create_tween()
	t.tween_property(b, "scale", Vector2.ONE, 0.3)
	t.tween_property(b, "scale", Vector2.ZERO, 0.5)
	t.tween_callback(b.queue_free)

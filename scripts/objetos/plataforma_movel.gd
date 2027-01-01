@tool
extends AnimatableBody2D
## Plataforma que se move entre a posição inicial e (inicial + deslocamento).
## canal = 0: vai e volta sozinha.  canal > 0: vai quando o canal liga e volta
## quando desliga (como um elevador).

@export var canal := 0
@export var deslocamento := Vector2(0, -72):
	set(v):
		deslocamento = v
		queue_redraw()
@export_range(1, 6) var largura_tiles := 2:
	set(v):
		largura_tiles = v
		_montar()
@export var velocidade := 45.0
@export var pausa_nas_pontas := 0.6

const TAM := 18.0
const TEXTURA := preload("res://assets/sprites/objetos/plataforma.png")

var _inicio := Vector2.ZERO
var _indo := true
var _espera := 0.0

@onready var forma: CollisionShape2D = $Forma
@onready var visual: Node2D = $Visual
@onready var luz: Polygon2D = $Luz


func _ready() -> void:
	_montar()
	if Engine.is_editor_hint():
		return
	_inicio = position
	luz.color = Jogo.cor_do_canal(canal)
	luz.visible = canal > 0


func _montar() -> void:
	if not is_node_ready():
		return
	for f in visual.get_children():
		f.queue_free()
	for i in largura_tiles:
		var s := Sprite2D.new()
		s.texture = TEXTURA
		s.position = Vector2(TAM * (i + 0.5), TAM * 0.5)
		visual.add_child(s)
	var r := RectangleShape2D.new()
	r.size = Vector2(TAM * largura_tiles, 8)
	forma.shape = r
	forma.position = Vector2(TAM * largura_tiles / 2.0, 4)
	# a cor do canal fica na faixa do meio da própria plataforma (e não pendurada embaixo)
	luz.polygon = PackedVector2Array([Vector2(2, 6), Vector2(TAM * largura_tiles - 2, 6),
		Vector2(TAM * largura_tiles - 2, 8), Vector2(2, 8)])
	queue_redraw()


func _draw() -> void:
	if Engine.is_editor_hint():
		var w := TAM * largura_tiles
		draw_rect(Rect2(deslocamento, Vector2(w, 8)), Color(1, 1, 0, 0.5), false, 1.0)
		draw_line(Vector2(w / 2, 4), deslocamento + Vector2(w / 2, 4), Color(1, 1, 0, 0.5), 1.0)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var alvo: Vector2
	if canal == 0:
		if _espera > 0.0:
			_espera -= delta
			return
		alvo = _inicio + deslocamento if _indo else _inicio
		position = position.move_toward(alvo, velocidade * delta)
		if position.is_equal_approx(alvo):
			_indo = not _indo
			_espera = pausa_nas_pontas
	else:
		alvo = _inicio + deslocamento if Jogo.canal_ativo(canal) else _inicio
		position = position.move_toward(alvo, velocidade * delta)

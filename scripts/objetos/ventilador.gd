extends Area2D
## Ventilador: sopra para cima e faz quem estiver em cima dele flutuar.
## canal = 0: sempre ligado. canal > 0: só liga quando o canal da mesma cor
## está ligado (por um botão ou alavanca).
##
## A origem é o chão, no meio do ventilador.

@export var canal := 0
@export_range(2, 12) var altura_tiles := 6
@export var empurrao := 1700.0   ## força do vento (a gravidade é 980)
@export var vel_maxima := 140.0  ## velocidade máxima de subida

const TAM := 18.0
const TEX_1 := preload("res://assets/sprites/objetos/ventilador_1.png")
const TEX_2 := preload("res://assets/sprites/objetos/ventilador_2.png")
const TEX_VENTO := preload("res://assets/sprites/objetos/vento.png")

var _tempo := 0.0
var _tempo_vento := 0.0
var _quadro := 0

@onready var sprite: Sprite2D = $Sprite
@onready var forma: CollisionShape2D = $Forma
@onready var luz: Polygon2D = $Luz
@onready var ventos: Node2D = $Ventos


func _ready() -> void:
	var r := RectangleShape2D.new()
	r.size = Vector2(16, TAM * altura_tiles)
	forma.shape = r
	forma.position = Vector2(0, -TAM * altura_tiles / 2.0)
	luz.color = Jogo.cor_do_canal(canal)
	luz.visible = canal > 0


func ligado() -> bool:
	return canal == 0 or Jogo.canal_ativo(canal)


func _physics_process(delta: float) -> void:
	if not ligado():
		return
	for corpo in get_overlapping_bodies():
		var j := corpo as Jogador
		if j and j.ativo:
			j.velocity.y = maxf(j.velocity.y - empurrao * delta, -vel_maxima)


func _process(delta: float) -> void:
	if not ligado():
		return
	# as pás giram
	_tempo += delta
	if _tempo > 0.06:
		_tempo = 0.0
		_quadro = 1 - _quadro
		sprite.texture = TEX_1 if _quadro == 0 else TEX_2
	# risquinhos de vento subindo
	_tempo_vento -= delta
	if _tempo_vento <= 0.0:
		_tempo_vento = 0.09
		var v := Sprite2D.new()
		v.texture = TEX_VENTO
		v.position = Vector2(roundf(randf_range(-7, 7)), -10)
		ventos.add_child(v)
		var t := v.create_tween().set_parallel()
		var duracao := 0.25 * altura_tiles
		t.tween_property(v, "position:y", -TAM * altura_tiles, duracao)
		t.tween_property(v, "modulate:a", 0.0, duracao).set_ease(Tween.EASE_IN)
		t.chain().tween_callback(v.queue_free)

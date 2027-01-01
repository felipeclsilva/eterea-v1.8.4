extends StaticBody2D
## Plataforma que cai: quando alguém pisa, ela treme um pouquinho e cai!
## Depois de um tempo ela volta para o lugar. Rápido, atravessem juntos!
##
## A origem é o canto de cima, à esquerda (igual à plataforma móvel).

@export_range(1, 4) var largura_tiles := 1
@export var tempo_tremer := 0.7
@export var tempo_voltar := 2.5

const TAM := 18.0
const TEXTURA := preload("res://assets/sprites/objetos/plataforma_cai.png")

enum Estado { FIRME, TREMENDO, CAIDA }
var _estado := Estado.FIRME

@onready var visual: Node2D = $Visual
@onready var forma: CollisionShape2D = $Forma
@onready var sensor: Area2D = $Sensor


func _ready() -> void:
	for i in largura_tiles:
		var s := Sprite2D.new()
		s.texture = TEXTURA
		s.centered = false
		s.position = Vector2(TAM * i, 0)
		visual.add_child(s)
	var r := RectangleShape2D.new()
	r.size = Vector2(TAM * largura_tiles, 8)
	forma.shape = r
	forma.position = Vector2(TAM * largura_tiles / 2.0, 4)
	var r2 := RectangleShape2D.new()
	r2.size = Vector2(TAM * largura_tiles - 4, 4)
	sensor.get_node("Forma").shape = r2
	sensor.get_node("Forma").position = Vector2(TAM * largura_tiles / 2.0, -2)
	sensor.body_entered.connect(_pisou)


func _pisou(corpo: Node2D) -> void:
	if _estado != Estado.FIRME or not corpo is Jogador:
		return
	_estado = Estado.TREMENDO
	Jogo.som("empurrar", 1.4)
	var t := create_tween()
	for i in int(tempo_tremer / 0.1):
		t.tween_property(visual, "position:x", 1.0 if i % 2 == 0 else -1.0, 0.05)
		t.tween_property(visual, "position:x", 0.0, 0.05)
	t.tween_callback(_cair)


func _cair() -> void:
	_estado = Estado.CAIDA
	forma.set_deferred("disabled", true)
	Jogo.som("pesado", 1.5)
	var t := create_tween().set_parallel()
	t.tween_property(visual, "position:y", 40.0, 0.45).set_ease(Tween.EASE_IN)
	t.tween_property(visual, "modulate:a", 0.0, 0.45)
	t.chain().tween_interval(tempo_voltar)
	t.chain().tween_callback(_voltar)


func _voltar() -> void:
	visual.position = Vector2.ZERO
	forma.set_deferred("disabled", false)
	var t := create_tween()
	t.tween_property(visual, "modulate:a", 1.0, 0.3)
	t.tween_callback(func(): _estado = Estado.FIRME)

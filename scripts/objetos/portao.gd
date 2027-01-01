@tool
extends StaticBody2D
## Portão feito de blocos. Abre (fica transparente e deixa passar) quando o
## canal da mesma cor está ligado. Com "invertido", fecha quando o canal liga.

@export var canal := 1:
	set(v):
		canal = v
		queue_redraw()
@export_range(1, 8) var altura_blocos := 3:
	set(v):
		altura_blocos = v
		_montar()
@export var invertido := false

const TAM := 18.0
const TEXTURA := preload("res://assets/sprites/objetos/portao_bloco.png")

var aberto := false
var _quer_fechar := false

@onready var forma: CollisionShape2D = $Forma
@onready var blocos: Node2D = $Blocos
@onready var area_dentro: Area2D = $AreaDentro


func _ready() -> void:
	blocos.show_behind_parent = true  # o contorno colorido aparece por cima dos blocos
	_montar()
	if Engine.is_editor_hint():
		return
	Jogo.canal_mudou.connect(_canal_mudou)
	_aplicar(Jogo.canal_ativo(canal) != invertido, false)


## Os blocos ficam para cima a partir da origem (a origem é o pé do portão).
func _montar() -> void:
	if not is_node_ready():
		return
	for filho in blocos.get_children():
		filho.queue_free()
	for i in altura_blocos:
		var s := Sprite2D.new()
		s.texture = TEXTURA
		s.position = Vector2(0, -TAM * (i + 0.5))
		blocos.add_child(s)
	var r := RectangleShape2D.new()
	r.size = Vector2(TAM, TAM * altura_blocos)
	forma.shape = r
	forma.position = Vector2(0, -TAM * altura_blocos / 2.0)
	var r2 := RectangleShape2D.new()
	r2.size = Vector2(TAM - 2, TAM * altura_blocos - 2)
	area_dentro.get_node("Forma").shape = r2
	area_dentro.get_node("Forma").position = forma.position
	queue_redraw()


func _draw() -> void:
	var cor := Jogo.cor_do_canal(canal) if not Engine.is_editor_hint() else _cor_editor()
	var ret := Rect2(-TAM / 2, -TAM * altura_blocos, TAM, TAM * altura_blocos)
	draw_rect(ret, Color(cor, 0.35 if aberto else 0.9), false, 2.0)
	if not aberto:
		for i in altura_blocos:
			var y := -TAM * (i + 0.5)
			draw_circle(Vector2(0, y), 3.0, cor)


func _cor_editor() -> Color:
	var cores := [Color.WHITE, Color(0.45, 0.75, 1), Color(1, 0.62, 0.25), Color(0.78, 0.5, 1), Color(0.45, 0.95, 0.5)]
	return cores[clampi(canal, 0, cores.size() - 1)]


func _canal_mudou(c: int, ativo: bool) -> void:
	if c == canal:
		_aplicar(ativo != invertido, true)


func _aplicar(abrir: bool, com_som: bool) -> void:
	if abrir:
		_quer_fechar = false
		if aberto:
			return
		aberto = true
		forma.set_deferred("disabled", true)
		_animar(0.25, -4.0)
		if com_som:
			Jogo.som("portao", 1.1)
	else:
		_quer_fechar = true
		_tentar_fechar(com_som)
	queue_redraw()


## Só fecha quando ninguém estiver no meio do portão (para ninguém ficar preso).
func _tentar_fechar(com_som: bool) -> void:
	if not _quer_fechar or not aberto:
		return
	for corpo in area_dentro.get_overlapping_bodies():
		if corpo.is_in_group("peso"):
			return
	_quer_fechar = false
	aberto = false
	forma.set_deferred("disabled", false)
	_animar(1.0, 0.0)
	if com_som:
		Jogo.som("portao", 0.85)
	queue_redraw()


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _quer_fechar and aberto:
		_tentar_fechar(true)


func _animar(alfa: float, y: float) -> void:
	var t := create_tween().set_parallel()
	t.tween_property(blocos, "modulate:a", alfa, 0.25)
	t.tween_property(blocos, "position:y", y, 0.25).set_trans(Tween.TRANS_BACK)

extends Camera2D
## Câmera que acompanha os dois jogadores ao mesmo tempo: fica no meio da
## dupla e afasta o zoom quando eles se separam.

## Zoom mais aberto para as crianças verem o que vem pela frente (antes era 1.7).
@export var zoom_perto := 1.3
@export var zoom_longe := 1.0
@export var margem := Vector2(120, 90)
@export var suavidade := 4.0
## A câmera olha um pouco para a frente (as fases vão sempre para a direita).
@export var olhar_frente := 40.0

var alvos: Array = []


func _ready() -> void:
	make_current()


func posicionar_ja() -> void:
	if alvos.is_empty():
		return
	global_position = _centro()
	var z := _zoom_ideal()
	zoom = Vector2(z, z)


func _process(delta: float) -> void:
	if alvos.is_empty():
		return
	var peso := 1.0 - exp(-suavidade * delta)
	global_position = global_position.lerp(_centro(), peso)
	var z := lerpf(zoom.x, _zoom_ideal(), peso)
	zoom = Vector2(z, z)


func _centro() -> Vector2:
	var soma := Vector2.ZERO
	for a in alvos:
		soma += a.global_position
	return soma / alvos.size() + Vector2(olhar_frente, -24)


func _zoom_ideal() -> float:
	var minimo: Vector2 = alvos[0].global_position
	var maximo: Vector2 = minimo
	for a in alvos:
		minimo = minimo.min(a.global_position)
		maximo = maximo.max(a.global_position)
	var tamanho := (maximo - minimo) + margem * 2.0
	var tela := get_viewport_rect().size
	var z := minf(tela.x / tamanho.x, tela.y / tamanho.y)
	return clampf(z, zoom_longe, zoom_perto)

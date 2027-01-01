class_name Caixa
extends CharacterBody2D
## Caixa pesada: só a Glinda consegue empurrar. Serve de degrau e pode
## ficar em cima de um botão para segurá-lo apertado.

const GRAVIDADE := 980.0
const ATRITO := 900.0

var _empurrao := 0.0
var _posicao_inicial := Vector2.ZERO
var limite_queda := 100000.0


func _ready() -> void:
	add_to_group("peso")
	add_to_group("caixa")
	_posicao_inicial = global_position


func empurrar(velocidade_x: float) -> void:
	_empurrao = velocidade_x


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y = minf(velocity.y + GRAVIDADE * delta, 900.0)
	if _empurrao != 0.0 and is_on_floor():
		velocity.x = _empurrao
	else:
		velocity.x = move_toward(velocity.x, 0.0, ATRITO * delta)
	_empurrao = 0.0
	move_and_slide()
	if global_position.y > limite_queda:
		voltar_ao_inicio()


## Se a caixa cair na água ou para fora da fase, ela volta para o lugar.
func voltar_ao_inicio() -> void:
	velocity = Vector2.ZERO
	global_position = _posicao_inicial
	scale = Vector2(0.2, 0.2)
	create_tween().tween_property(self, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
	Jogo.avisar("A caixa voltou para o lugar dela!", 2.0)

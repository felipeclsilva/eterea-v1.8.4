class_name Jogador
extends CharacterBody2D
## Personagem controlado por um dos dois jogadores.
## Pipo (jogador 1) pula alto. Glinda (jogador 2) pula baixo, mas é forte e
## consegue empurrar caixas. Um pode subir na cabeça do outro ("escadinha").

@export var nome := "Pipo"
## Prefixo das ações no Mapa de Entrada: "p1" (W A S D) ou "p2" (setas).
@export var prefixo := "p1"
@export var forca_pulo := 360.0
@export var pode_empurrar := false
@export var som_do_pulo := "pulo_pipo"

const GRAVIDADE := 980.0
const VELOCIDADE := 110.0
const ACELERACAO := 1000.0
const FREIO := 1400.0
const VEL_EMPURRAR := 60.0
const TEMPO_COYOTE := 0.1        ## dá para pular logo depois de sair da borda
const TEMPO_BUFFER := 0.12       ## aperto do pulo um pouquinho antes de tocar o chão
const DISTANCIA_MAXIMA := 520.0  ## a dupla não pode se separar demais
const QUEDA_MAXIMA := 900.0

var parceiro: Jogador
var ponto_retorno := Vector2.ZERO
var limite_queda := 100000.0
var ativo := true
var travado := false             ## true quando a fase termina

var _coyote := 0.0
var _buffer := 0.0
var _sobre_parceiro := false
var _base: CharacterBody2D = null  ## caixa embaixo dos pés
var _estava_no_chao := true
var _tempo_pesado := 0.0
var _espera_aviso := 0.0
var _espera_som_empurrar := 0.0
var _camadas_colisao := 0
var _tween_nome: Tween

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var etiqueta: Label = $Nome
@onready var area_uso: Area2D = $AreaUso
@onready var cabeca: AnimatableBody2D = $Cabeca  ## "plataforma" em cima da cabeça


func _ready() -> void:
	add_to_group("jogador")
	add_to_group("peso")
	ponto_retorno = global_position
	_camadas_colisao = collision_layer
	# não tropeça na própria cabeça :)
	add_collision_exception_with(cabeca)
	# o nome aparece no começo da fase e depois some, para não poluir a tela
	_mostrar_nome(5.0)
	sprite.play("parado")


func _physics_process(delta: float) -> void:
	_espera_aviso = maxf(_espera_aviso - delta, 0.0)
	_espera_som_empurrar = maxf(_espera_som_empurrar - delta, 0.0)
	if not ativo:
		return

	# ----- gravidade
	if not is_on_floor():
		velocity.y = minf(velocity.y + GRAVIDADE * delta, QUEDA_MAXIMA)
		_coyote -= delta
	else:
		_coyote = TEMPO_COYOTE

	# ----- andar
	var direcao := 0.0
	if not travado:
		direcao = Input.get_axis(prefixo + "_esquerda", prefixo + "_direita")
	direcao = _segurar_perto_do_parceiro(direcao)
	if direcao != 0.0:
		velocity.x = move_toward(velocity.x, direcao * VELOCIDADE, ACELERACAO * delta)
		sprite.flip_h = direcao < 0.0
	else:
		velocity.x = move_toward(velocity.x, 0.0, FREIO * delta)

	# ----- pular
	if not travado and Input.is_action_just_pressed(prefixo + "_pular"):
		_buffer = TEMPO_BUFFER
	else:
		_buffer -= delta
	if _buffer > 0.0 and _coyote > 0.0:
		_pular(forca_pulo)
	if Input.is_action_just_released(prefixo + "_pular") and velocity.y < 0.0:
		velocity.y *= 0.45  # soltar o botão cedo = pulo mais baixo

	# ----- carona: em cima da caixa anda junto com ela
	# (em cima da cabeça do amigo a carona é automática: a cabeça é uma plataforma)
	var extra := 0.0
	if is_instance_valid(_base):
		extra = _base.velocity.x
	velocity.x += extra
	move_and_slide()
	velocity.x -= extra

	_verificar_colisoes(delta)

	# ----- usar alavancas
	if not travado and Input.is_action_just_pressed(prefixo + "_usar"):
		for area in area_uso.get_overlapping_areas():
			if area.has_method("usar"):
				area.usar(self)
				break

	if global_position.y > limite_queda:
		morrer()

	_animar()


func _pular(forca: float) -> void:
	velocity.y = -forca
	_buffer = 0.0
	_coyote = 0.0
	Jogo.som(som_do_pulo, randf_range(0.95, 1.05))
	_esticar(Vector2(0.8, 1.25))


## Usado pelo trampolim.
func impulsionar(forca: float) -> void:
	velocity.y = -forca
	_coyote = 0.0
	_esticar(Vector2(0.75, 1.35))


func _segurar_perto_do_parceiro(direcao: float) -> float:
	if direcao == 0.0 or not is_instance_valid(parceiro):
		return direcao
	var dx := global_position.x - parceiro.global_position.x
	if absf(dx) > DISTANCIA_MAXIMA and signf(dx) == signf(direcao):
		if _espera_aviso <= 0.0:
			_espera_aviso = 3.0
			Jogo.avisar("Ei, %s! Não deixe seu amigo para trás!" % nome, 2.0)
		return 0.0
	return direcao


func _verificar_colisoes(delta: float) -> void:
	_sobre_parceiro = false
	_base = null
	var empurrando_pesado := false
	for i in get_slide_collision_count():
		var colisao := get_slide_collision(i)
		var objeto := colisao.get_collider()
		var normal := colisao.get_normal()
		if normal.y < -0.7:
			if objeto is CharacterBody2D:
				_base = objeto
			elif is_instance_valid(parceiro) and objeto == parceiro.cabeca:
				_sobre_parceiro = true
		if objeto is Caixa and absf(normal.x) > 0.7 and _quer_andar_para(-normal.x):
			if pode_empurrar:
				objeto.empurrar(-normal.x * VEL_EMPURRAR)
				if _espera_som_empurrar <= 0.0 and objeto.is_on_floor():
					_espera_som_empurrar = 0.25
					Jogo.som("empurrar", randf_range(0.9, 1.1))
			else:
				empurrando_pesado = true

	# o Pipo tenta empurrar a caixa: ela é pesada demais para ele
	if empurrando_pesado:
		_tempo_pesado += delta
		if _tempo_pesado > 0.4 and _espera_aviso <= 0.0:
			_espera_aviso = 4.0
			Jogo.som("pesado")
			Jogo.avisar("Muito pesada para o %s! Só a Glinda consegue empurrar." % nome, 2.5)
	else:
		_tempo_pesado = 0.0

	# amassadinha ao cair no chão
	if is_on_floor() and not _estava_no_chao:
		_esticar(Vector2(1.25, 0.8))
	_estava_no_chao = is_on_floor()


func _quer_andar_para(lado: float) -> bool:
	if travado:
		return false
	var direcao := Input.get_axis(prefixo + "_esquerda", prefixo + "_direita")
	return direcao != 0.0 and signf(direcao) == signf(lado)


func _animar() -> void:
	if not is_on_floor():
		sprite.play("pulo")
	elif absf(velocity.x) > 8.0:
		sprite.play("andar")
	else:
		sprite.play("parado")


func _esticar(escala: Vector2) -> void:
	sprite.scale = escala
	var t := create_tween()
	t.tween_property(sprite, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Caiu nos espinhos, na água ou para fora da fase: volta para a última bandeira.
func morrer() -> void:
	if not ativo:
		return
	ativo = false
	velocity = Vector2.ZERO
	collision_layer = 0
	cabeca.collision_layer = 0
	Jogo.som("ops")
	var frases := [
		"Ops! Tudo bem errar. Tente de novo!",
		"Quase! Vocês conseguem!",
		"Errar faz parte. Respire e tente outra vez!",
		"Não desista! Juntos vocês chegam lá!",
	]
	Jogo.avisar(frases.pick_random(), 2.0)
	var t := create_tween()
	t.tween_property(sprite, "scale", Vector2(1.4, 0.2), 0.12)
	t.tween_property(sprite, "modulate:a", 0.0, 0.2)
	t.tween_interval(0.35)
	t.tween_callback(_renascer)


func _renascer() -> void:
	global_position = ponto_retorno
	velocity = Vector2.ZERO
	collision_layer = _camadas_colisao
	cabeca.collision_layer = 16
	sprite.scale = Vector2.ONE
	sprite.modulate.a = 1.0
	ativo = true
	_mostrar_nome(1.5)
	var t := create_tween().set_loops(4)
	t.tween_property(sprite, "modulate:a", 0.3, 0.08)
	t.tween_property(sprite, "modulate:a", 1.0, 0.08)


func _mostrar_nome(segundos: float) -> void:
	if _tween_nome:
		_tween_nome.kill()
	etiqueta.modulate.a = 1.0
	_tween_nome = etiqueta.create_tween()
	_tween_nome.tween_interval(segundos)
	_tween_nome.tween_property(etiqueta, "modulate:a", 0.0, 0.6)


func comemorar() -> void:
	travado = true
	var t := create_tween().set_loops(3)
	t.tween_property(sprite, "position:y", sprite.position.y - 8.0, 0.15)
	t.tween_property(sprite, "position:y", sprite.position.y, 0.15)

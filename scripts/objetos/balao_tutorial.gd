extends Node2D
## Cartão com um mini tutorial animado: um desenho que se mexe em "quadros",
## como um gibi (os desenhos estão em ilustracoes.gd). Quando alguém chega
## perto de uma placa, o HUD mostra este cartão no canto da tela.
##
## Com "na_tela" (o HUD usa assim) o cartão fica preso na tela e não tem
## rabinho; sem ele, vira um balão no mundo, com a ponta do rabinho na origem.
## Se um personagem passar por trás, ele fica quase transparente para ninguém
## perder a ação.

const Ilustracoes := preload("res://scripts/objetos/ilustracoes.gd")

const CAUDA := 6.0               ## altura do rabinho do balão
const BANDA_CHAO := 7.0          ## faixa de chão desenhada no pé do balão
const TEMPO_QUADRO := 0.75       ## segundos de cada quadro (se o desenho não disser outro)
const TEMPO_MOVER := 0.3         ## quanto tempo um boneco leva para ir de um lugar ao outro
const ALFA_ATRAS := 0.25         ## transparência quando alguém está atrás do balão

const ESCURO := Color(0.101961, 0.109804, 0.172549)
const CREME := Color(1.0, 0.98, 0.91)
const SOMBRA := Color(0.101961, 0.109804, 0.172549, 0.35)
const TERRA := Color(0.8, 0.5, 0.36)
const GRAMA := Color(0.47, 0.78, 0.3)
const AGUA := Color(0.33, 0.75, 0.96)
const AGUA_CLARA := Color(0.72, 0.92, 1.0)

const TEX := {
	"pipo": preload("res://assets/sprites/personagens/pipo_1.png"),
	"pipo_pulo": preload("res://assets/sprites/personagens/pipo_2.png"),
	"glinda": preload("res://assets/sprites/personagens/glinda_1.png"),
	"glinda_pulo": preload("res://assets/sprites/personagens/glinda_2.png"),
	"caixa": preload("res://assets/sprites/objetos/caixa.png"),
	"botao": preload("res://assets/sprites/objetos/botao_solto.png"),
	"botao_on": preload("res://assets/sprites/objetos/botao_apertado.png"),
	"portao": preload("res://assets/sprites/objetos/portao_bloco.png"),
	"alavanca": preload("res://assets/sprites/objetos/alavanca_esquerda.png"),
	"alavanca_on": preload("res://assets/sprites/objetos/alavanca_direita.png"),
	"plataforma": preload("res://assets/sprites/objetos/plataforma.png"),
	"porta_base": preload("res://assets/sprites/objetos/porta_base.png"),
	"porta_topo": preload("res://assets/sprites/objetos/porta_topo.png"),
	"mastro": preload("res://assets/sprites/objetos/bandeira_mastro.png"),
	"pano": preload("res://assets/sprites/objetos/bandeira_pano.png"),
	"espinho": preload("res://assets/sprites/objetos/espinho.png"),
	"trampolim": preload("res://assets/sprites/objetos/trampolim.png"),
	"trampolim_on": preload("res://assets/sprites/objetos/trampolim_amassado.png"),
	"coracao": preload("res://assets/sprites/objetos/coracao.png"),
	"chao": preload("res://assets/sprites/tiles/grama_07.png"),
	"terra": preload("res://assets/sprites/tiles/terra_03.png"),
	"nave": preload("res://assets/sprites/cutscene/nave_quebrada.png"),
	"seta_cima": preload("res://assets/sprites/tutorial/seta_cima.png"),
	"seta_baixo": preload("res://assets/sprites/tutorial/seta_baixo.png"),
	"seta_dir": preload("res://assets/sprites/tutorial/seta_direita.png"),
	"seta_esq": preload("res://assets/sprites/tutorial/seta_esquerda.png"),
	"certo": preload("res://assets/sprites/tutorial/certo.png"),
	"errado": preload("res://assets/sprites/tutorial/errado.png"),
	"estrela": preload("res://assets/sprites/tutorial/estrela.png"),
	"tecla_w": preload("res://assets/sprites/tutorial/tecla_w.png"),
	"tecla_a": preload("res://assets/sprites/tutorial/tecla_a.png"),
	"tecla_s": preload("res://assets/sprites/tutorial/tecla_s.png"),
	"tecla_d": preload("res://assets/sprites/tutorial/tecla_d.png"),
	"tecla_cima": preload("res://assets/sprites/tutorial/tecla_cima.png"),
	"tecla_baixo": preload("res://assets/sprites/tutorial/tecla_baixo.png"),
	"tecla_esq": preload("res://assets/sprites/tutorial/tecla_esq.png"),
	"tecla_dir": preload("res://assets/sprites/tutorial/tecla_dir.png"),
}
## Pasta com os desenhos extras dos tutoriais (portões, botões, alavancas e
## plataformas de cada cor: "portao_azul", "botao_laranja_on", "plataforma_verde"...).
const PASTA_TUTORIAL := "res://assets/sprites/tutorial/%s.png"

static var _cache_tex := {}

## true = cartão fixo na tela (dentro do HUD); false = balão no mundo.
var na_tela := false

var _dados := {}
var _w := 96.0
var _h := 64.0
var _sprites := {}               ## id do elemento -> Sprite2D
var _tweens := {}                ## id do elemento -> Tween do movimento
var _quadro := 0
var _tempo_quadro := 0.0
var _tempo := 0.0
var _aberto := false
var _alfa := 1.0
var _tween_abrir: Tween


func _ready() -> void:
	visible = false
	scale = Vector2.ZERO
	z_index = 0 if na_tela else 20


## Escolhe o desenho (nome de uma ilustração de ilustracoes.gd) e começa do primeiro quadro.
func configurar(nome: String) -> void:
	_dados = Ilustracoes.obter(nome)
	_w = _dados.get("w", 96)
	_h = _dados.get("h", 64)
	for id in _tweens:
		_tweens[id].kill()
	_tweens.clear()
	for id in _sprites:
		_sprites[id].visible = false
	_quadro = 0
	_tempo_quadro = 0.0
	if _aberto:
		_mostrar_quadro(0, false)
	queue_redraw()


## Tamanho de dentro do cartão (sem a borda).
func tamanho() -> Vector2:
	return Vector2(_w, _h)


func abrir() -> void:
	if _aberto:
		return
	_aberto = true
	visible = true
	_quadro = 0
	_tempo_quadro = 0.0
	_mostrar_quadro(0, false)
	if _tween_abrir:
		_tween_abrir.kill()
	_tween_abrir = create_tween()
	_tween_abrir.tween_property(self, "scale", Vector2.ONE, 0.25) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func fechar() -> void:
	if not _aberto:
		return
	_aberto = false
	if _tween_abrir:
		_tween_abrir.kill()
	_tween_abrir = create_tween()
	_tween_abrir.tween_property(self, "scale", Vector2.ZERO, 0.15).set_ease(Tween.EASE_IN)
	_tween_abrir.tween_callback(func(): visible = false)


func _process(delta: float) -> void:
	if not visible or _dados.is_empty():
		return
	_tempo += delta

	# passa para o próximo quadro do desenho
	_tempo_quadro += delta
	var quadros: Array = _dados.quadros
	if _tempo_quadro >= _duracao(_quadro):
		_tempo_quadro = 0.0
		_quadro = (_quadro + 1) % quadros.size()
		# ao recomeçar, os bonecos voltam direto (sem "andar para trás")
		_mostrar_quadro(_quadro, _quadro != 0)

	# setas e teclas piscam ou pulam para chamar a atenção
	for id in _sprites:
		var s: Sprite2D = _sprites[id]
		match s.get_meta("anim", ""):
			"pisca":
				s.self_modulate.a = 1.0 if fmod(_tempo, 0.5) < 0.32 else 0.15
			"pula":
				s.offset.y = -roundf(absf(sin(_tempo * 6.0)) * 2.0)
			_:
				s.self_modulate.a = 1.0
				s.offset.y = 0.0

	# fica quase transparente se alguém estiver atrás
	var alvo := ALFA_ATRAS if _alguem_atras() else 1.0
	_alfa = move_toward(_alfa, alvo, delta * 5.0)
	modulate.a = _alfa


func _duracao(i: int) -> float:
	var tempos: Array = _dados.get("tempos", [])
	if i < tempos.size():
		return tempos[i]
	return _dados.get("tempo", TEMPO_QUADRO)


# ------------------------------------------------------------------ desenho
## Retângulo de dentro do balão (em coordenadas locais).
func _interior() -> Rect2:
	var cauda := 0.0 if na_tela else CAUDA
	return Rect2(-roundf(_w / 2.0), -cauda - _h, _w, _h)


## Linha do "chão" do desenho: os bonecos ficam em pé nela (y = 0 nas ilustrações).
func _y_chao() -> float:
	return _interior().end.y - BANDA_CHAO


func _draw() -> void:
	if _dados.is_empty():
		return
	var r := _interior()
	var fora := r.grow(2)
	# sombra, contorno com cantinhos cortados (estilo pixel) e fundo
	draw_rect(Rect2(fora.position + Vector2(0, 2), fora.size), SOMBRA)
	draw_rect(fora.grow_individual(-1, 0, -1, 0), ESCURO)
	draw_rect(fora.grow_individual(0, -1, 0, -1), ESCURO)
	draw_rect(r, CREME)
	# rabinho apontando para a placa (só no balão do mundo)
	if not na_tela:
		draw_colored_polygon(PackedVector2Array([
			Vector2(-5, fora.end.y - 1), Vector2(5, fora.end.y - 1), Vector2(0, 0)]), ESCURO)
	# chão e água do desenho
	var y0 := _y_chao()
	for faixa in _dados.get("chao", [[0, _w]]):
		var x0: float = r.position.x + faixa[0]
		var largura: float = faixa[1] - faixa[0]
		draw_rect(Rect2(x0, y0, largura, r.end.y - y0), TERRA)
		draw_rect(Rect2(x0, y0, largura, 2), GRAMA)
	for faixa in _dados.get("agua", []):
		var x0: float = r.position.x + faixa[0]
		var largura: float = faixa[1] - faixa[0]
		draw_rect(Rect2(x0, y0 + 2, largura, r.end.y - y0 - 2), AGUA)
		draw_rect(Rect2(x0, y0 + 2, largura, 1), AGUA_CLARA)


func _textura(nome: String) -> Texture2D:
	if nome == "peca":
		return Jogo.TEXTURAS_PECAS[Jogo.peca_da_fase()]
	if TEX.has(nome):
		return TEX[nome]
	if not _cache_tex.has(nome):
		var caminho := PASTA_TUTORIAL % nome
		_cache_tex[nome] = load(caminho) if ResourceLoader.exists(caminho) else TEX.estrela
	return _cache_tex[nome]


## Posição do canto de cima do sprite para ele ficar "em pé" no ponto (x, y).
func _posicao(tex: Texture2D, nome: String, x: float, y: float) -> Vector2:
	var r := _interior()
	var base := Vector2(r.position.x + x, _y_chao() + y)
	var tam := tex.get_size()
	# a plataforma fica pendurada pelo topo (o "chão" dela é em cima)
	if nome.begins_with("plataforma"):
		return (base - Vector2(tam.x / 2.0, 0)).round()
	return (base - Vector2(tam.x / 2.0, tam.y)).round()


func _sprite(id: String) -> Sprite2D:
	if not _sprites.has(id):
		var s := Sprite2D.new()
		s.centered = false
		s.visible = false
		add_child(s)
		_sprites[id] = s
	return _sprites[id]


## Mostra um quadro: cada elemento é [id, textura, x, y, extras].
## Um elemento que já estava na tela com o mesmo id "anda" até o novo lugar.
func _mostrar_quadro(i: int, suave: bool) -> void:
	var quadro: Array = _dados.quadros[i]
	var usados := {}
	for el in quadro:
		var id: String = el[0]
		var nome_tex: String = el[1]
		var extras: Dictionary = el[4] if el.size() > 4 else {}
		var s := _sprite(id)
		var tex := _textura(nome_tex)
		var alvo := _posicao(tex, nome_tex, el[2], el[3])
		var cor: Color = extras.get("cor", Color.WHITE)
		cor.a = extras.get("a", 1.0)
		s.texture = tex
		s.flip_h = extras.get("flip", false)
		s.set_meta("anim", extras.get("anim", ""))
		s.z_index = extras.get("z", 0)
		if _tweens.has(id):
			_tweens[id].kill()
			_tweens.erase(id)
		if suave and s.visible and (s.position.distance_to(alvo) > 0.5 or s.modulate != cor):
			var t := create_tween().set_parallel()
			t.tween_property(s, "position", alvo, extras.get("mover", TEMPO_MOVER)) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			t.tween_property(s, "modulate", cor, 0.2)
			_tweens[id] = t
		else:
			s.position = alvo
			s.modulate = cor
		s.visible = true
		usados[id] = true
	for id in _sprites:
		if not usados.has(id):
			_sprites[id].visible = false


## Algum personagem está atrás do balão? (testa os pés, o meio e a cabeça)
func _alguem_atras() -> bool:
	var area := _interior().grow(4)
	area.position += global_position  # o cartão não fica girado nem esticado
	# no HUD, a posição dos personagens precisa ser convertida para a tela
	var tela := get_viewport().get_canvas_transform() if na_tela else Transform2D.IDENTITY
	for j in get_tree().get_nodes_in_group("jogador"):
		for alt in [0.0, -12.0, -24.0]:
			if area.has_point(tela * (j.global_position + Vector2(0, alt))):
				return true
	return false

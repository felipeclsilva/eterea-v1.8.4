extends Node
## Autoload "Jogo": guarda o estado geral da partida, troca de cenas,
## toca sons/música e controla os "canais" (botões, alavancas e portões).

signal canal_mudou(canal: int, ativo: bool)
## Uma peça da nave foi encontrada (índice da peça em PECAS).
signal peca_coletada(indice: int)
## As estrelinhas pegas na fase mudaram.
signal estrelas_mudaram(pegas: int, total: int)
signal mensagem(texto: String, duracao: float)
## Texto fixo enquanto alguém está perto de uma placa, alavanca ou porta ("" = nada).
signal dica_mudou(texto: String)
## Desenho do tutorial que o HUD deve mostrar ("" = nenhum). Vem das placas.
signal tutorial_mudou(nome: String)
signal fase_concluida

const FASES := [
	"res://cenas/fases/fase_1.tscn",
	"res://cenas/fases/fase_2.tscn",
	"res://cenas/fases/fase_3.tscn",
	"res://cenas/fases/fase_4.tscn",
	"res://cenas/fases/fase_5.tscn",
	"res://cenas/fases/fase_6.tscn",
	"res://cenas/fases/fase_7.tscn",
]
## Nome curto de cada fase (aparece no menu de fases).
const NOMES_FASES := [
	"Cada um tem um talento",
	"Um ajuda o outro",
	"Juntos chegamos lá",
	"Confiar no amigo",
	"Cada um na sua vez",
	"Ninguém fica para trás",
	"A grande jornada",
]

## As 7 peças da nave que se espalharam com a queda: uma escondida em cada fase,
## na mesma ordem das fases. No fim, a dupla usa as peças para consertar a nave.
const PECAS := [
	{"id": "engrenagem", "nome": "a Engrenagem", "titulo": "Engrenagem"},
	{"id": "asa", "nome": "a Asa", "titulo": "Asa"},
	{"id": "antena", "nome": "a Antena", "titulo": "Antena"},
	{"id": "turbina", "nome": "a Turbina", "titulo": "Turbina"},
	{"id": "painel", "nome": "o Painel", "titulo": "Painel"},
	{"id": "vidro", "nome": "o Vidro da cúpula", "titulo": "Vidro da cúpula"},
	{"id": "cristal", "nome": "o Cristal de energia", "titulo": "Cristal de energia"},
]
const TEXTURAS_PECAS := [
	preload("res://assets/sprites/objetos/peca_engrenagem.png"),
	preload("res://assets/sprites/objetos/peca_asa.png"),
	preload("res://assets/sprites/objetos/peca_antena.png"),
	preload("res://assets/sprites/objetos/peca_turbina.png"),
	preload("res://assets/sprites/objetos/peca_painel.png"),
	preload("res://assets/sprites/objetos/peca_vidro.png"),
	preload("res://assets/sprites/objetos/peca_cristal.png"),
]
## Shader que deixa a peça "apagadinha" (cinza) até ela ser encontrada.
const SHADER_APAGADO := preload("res://recursos/apagado.gdshader")
const CENA_MENU := "res://cenas/ui/menu_principal.tscn"
const CENA_INTRO := "res://cenas/ui/cutscene_intro.tscn"
const CENA_HISTORIA_FINAL := "res://cenas/ui/cutscene_final.tscn"
const CENA_FINAL := "res://cenas/ui/tela_final.tscn"
const CENA_ESTRELA := "res://cenas/objetos/estrela.tscn"
## Música do menu e das fases (arquivo em assets/musica, sem a extensão).
const MUSICA_PRINCIPAL := "trilha"
const VOLUME_MUSICA := -8.0
const VOLUME_MUDO := -40.0       ## volume em que a música "sumiu" durante um fade

## Cores de cada canal: botão, alavanca e portão do mesmo canal têm a mesma cor.
const CORES_CANAL := {
	0: Color(1, 1, 1),
	1: Color(0.45, 0.75, 1.0),   # azul
	2: Color(1.0, 0.62, 0.25),   # laranja
	3: Color(0.78, 0.5, 1.0),    # roxo
	4: Color(0.45, 0.95, 0.5),   # verde
}

const SONS := {
	"pulo_pipo": preload("res://assets/sons/pulo_pipo.wav"),
	"pulo_glinda": preload("res://assets/sons/pulo_glinda.wav"),
	"coracao": preload("res://assets/sons/coracao.wav"),
	"botao_liga": preload("res://assets/sons/botao_liga.wav"),
	"botao_desliga": preload("res://assets/sons/botao_desliga.wav"),
	"alavanca": preload("res://assets/sons/alavanca.wav"),
	"portao": preload("res://assets/sons/portao.wav"),
	"ops": preload("res://assets/sons/ops.wav"),
	"bandeira": preload("res://assets/sons/bandeira.wav"),
	"trampolim": preload("res://assets/sons/trampolim.wav"),
	"clique": preload("res://assets/sons/clique.wav"),
	"vitoria": preload("res://assets/sons/vitoria.wav"),
	"empurrar": preload("res://assets/sons/empurrar.wav"),
	"pesado": preload("res://assets/sons/pesado.wav"),
	"explosao": preload("res://assets/sons/explosao.wav"),
	"alarme": preload("res://assets/sons/alarme.wav"),
}

var fase_atual := 0
var pecas_coletadas := {}        ## índice da peça -> true (vale para o jogo todo)
var peca_achada_agora := false   ## a peça desta fase foi pega nesta tentativa
var fases_concluidas := {}       ## índice da fase -> true
var estrelas_pegas := 0          ## estrelas pegas na fase atual
var estrelas_total := 0          ## quantas estrelas a fase atual tem
var estrelas_por_fase := {}      ## melhor resultado de cada fase
var _total_estrelas_possiveis := -1  ## guardado depois da primeira conta
var notas_por_fase := {}         ## melhor nota (0 a 3 estrelinhas) de cada fase
var motivos_nota: Array = []     ## os 3 motivos da nota da última fase concluída

## A nota de cada fase vai de 1 a 3 estrelinhas, e cada uma tem um motivo:
## chegar juntos na porta, achar a peça da nave e pegar todas as estrelas.
const NOTA_MAXIMA := 3
var em_transicao := false

var _fontes := {}                ## canal -> { id_da_fonte: true }
var _musica: AudioStreamPlayer
var _musica_saindo: AudioStreamPlayer   ## a música anterior, sumindo aos poucos numa troca
var _fade_musica: Tween
var _musica_atual := ""
var _sons: Array[AudioStreamPlayer] = []
var _dicas: Array = []           ## [[fonte, texto], ...] — a última é a que aparece
var _tutoriais: Array = []       ## [[placa, desenho], ...] — o último é o que aparece


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_musica = AudioStreamPlayer.new()
	_musica.volume_db = VOLUME_MUSICA
	add_child(_musica)
	_musica_saindo = AudioStreamPlayer.new()
	_musica_saindo.volume_db = VOLUME_MUSICA
	add_child(_musica_saindo)
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.volume_db = -4.0
		add_child(p)
		_sons.append(p)


# ------------------------------------------------------------------ áudio
func som(nome: String, tom := 1.0) -> void:
	if not SONS.has(nome):
		return
	for p in _sons:
		if not p.playing:
			p.stream = SONS[nome]
			p.pitch_scale = tom
			p.play()
			return


## Toca uma música de assets/musica (aceita .ogg, .mp3 ou .wav) em loop.
## Se a mesma música já está tocando, ela continua sem recomeçar — por isso
## a trilha segue sem cortes do menu para as fases.
## Com "fade" (em segundos), a música anterior vai sumindo enquanto a nova aparece:
## as cutscenes usam isso para trocar de música a cada momento da história.
func tocar_musica(nome: String, fade := 0.0) -> void:
	if nome == _musica_atual and _musica.playing:
		return
	var stream: AudioStream = null
	for ext in ["ogg", "mp3", "wav"]:
		var caminho := "res://assets/musica/%s.%s" % [nome, ext]
		if ResourceLoader.exists(caminho):
			stream = load(caminho)
			break
	if stream == null:
		return
	_musica_atual = nome
	if stream is AudioStreamOggVorbis or stream is AudioStreamMP3:
		stream.loop = true
	elif stream is AudioStreamWAV:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = int(stream.get_length() * stream.mix_rate)
	# a música que estava tocando passa para o outro player e some aos poucos
	if _fade_musica:
		_fade_musica.kill()
	var anterior := _musica
	_musica = _musica_saindo
	_musica_saindo = anterior
	_musica.stream = stream
	_musica.play()
	if fade <= 0.0:
		_musica.volume_db = VOLUME_MUSICA
		_musica_saindo.stop()
		return
	_musica.volume_db = VOLUME_MUDO
	_fade_musica = create_tween().set_parallel()
	_fade_musica.tween_property(_musica, "volume_db", VOLUME_MUSICA, fade)
	_fade_musica.tween_property(_musica_saindo, "volume_db", VOLUME_MUDO, fade)
	_fade_musica.chain().tween_callback(_musica_saindo.stop)


## Para a música (com "fade", ela vai sumindo aos poucos).
func parar_musica(fade := 0.0) -> void:
	_musica_atual = ""
	if _fade_musica:
		_fade_musica.kill()
	_musica_saindo.stop()
	if fade <= 0.0:
		_musica.stop()
		return
	_fade_musica = create_tween()
	_fade_musica.tween_property(_musica, "volume_db", VOLUME_MUDO, fade)
	_fade_musica.tween_callback(_musica.stop)


# ------------------------------------------------------------------ canais
## Uma "fonte" (botão ou alavanca) liga/desliga um canal.
## O canal fica ativo enquanto pelo menos uma fonte estiver ligada.
func definir_fonte(canal: int, fonte: Object, ligada: bool) -> void:
	var antes := canal_ativo(canal)
	if not _fontes.has(canal):
		_fontes[canal] = {}
	var id := fonte.get_instance_id()
	if ligada:
		_fontes[canal][id] = true
	else:
		_fontes[canal].erase(id)
	var depois := canal_ativo(canal)
	if antes != depois:
		canal_mudou.emit(canal, depois)


func canal_ativo(canal: int) -> bool:
	return _fontes.has(canal) and not _fontes[canal].is_empty()


func limpar_canais() -> void:
	_fontes.clear()


# ------------------------------------------------------------------ dicas
## Alavancas e a porta mostram o texto na caixa do topo da tela.
## (As placas mostram um cartão com desenhos: ver mostrar_tutorial e balao_tutorial.gd.)
func mostrar_dica(fonte: Object, texto: String) -> void:
	_tirar_dica(fonte)
	_dicas.append([fonte, texto])
	dica_mudou.emit(texto)


func esconder_dica(fonte: Object) -> void:
	_tirar_dica(fonte)
	dica_mudou.emit(_dicas[-1][1] if not _dicas.is_empty() else "")


func _tirar_dica(fonte: Object) -> void:
	for i in range(_dicas.size() - 1, -1, -1):
		if _dicas[i][0] == fonte:
			_dicas.remove_at(i)


## Placas: mostram um mini tutorial desenhado num cartão no canto da tela.
func mostrar_tutorial(fonte: Object, nome: String) -> void:
	_tirar_tutorial(fonte)
	_tutoriais.append([fonte, nome])
	tutorial_mudou.emit(nome)


func esconder_tutorial(fonte: Object) -> void:
	_tirar_tutorial(fonte)
	tutorial_mudou.emit(_tutoriais[-1][1] if not _tutoriais.is_empty() else "")


func _tirar_tutorial(fonte: Object) -> void:
	for i in range(_tutoriais.size() - 1, -1, -1):
		if _tutoriais[i][0] == fonte:
			_tutoriais.remove_at(i)


func cor_do_canal(canal: int) -> Color:
	return CORES_CANAL.get(canal, Color.WHITE)


# ------------------------------------------------------------------ fases
## "Jogar" no menu: primeiro a cutscene com a história, depois a Fase 1.
func mostrar_introducao() -> void:
	trocar_cena(CENA_INTRO)


func iniciar_jogo() -> void:
	fase_atual = 0
	pecas_coletadas.clear()
	fases_concluidas.clear()
	estrelas_por_fase.clear()
	notas_por_fase.clear()
	trocar_cena(FASES[0])


func fase_iniciada(total_estrelas := 0) -> void:
	em_transicao = false
	limpar_canais()
	peca_achada_agora = false
	estrelas_pegas = 0
	estrelas_total = total_estrelas
	estrelas_mudaram.emit(estrelas_pegas, estrelas_total)
	tocar_musica(MUSICA_PRINCIPAL)


# ------------------------------------------------------------------ peças da nave
## Índice da peça que fica escondida na fase atual.
func peca_da_fase() -> int:
	return clampi(fase_atual, 0, PECAS.size() - 1)


func tem_peca(indice: int) -> bool:
	return pecas_coletadas.has(indice)


func pegar_peca(indice: int) -> void:
	if indice == peca_da_fase():
		peca_achada_agora = true
	if pecas_coletadas.has(indice):
		return
	pecas_coletadas[indice] = true
	som("coracao", 1.15)
	som("bandeira", 1.3)
	peca_coletada.emit(indice)


# ------------------------------------------------------------------ estrelas
func pegar_estrela() -> void:
	estrelas_pegas += 1
	som("coracao", randf_range(1.5, 1.75))
	estrelas_mudaram.emit(estrelas_pegas, estrelas_total)


## Soma das melhores notas de todas as fases (até 21).
func total_notas() -> int:
	var soma := 0
	for v in notas_por_fase.values():
		soma += v
	return soma


## Quantas estrelas existem nas 7 fases juntas (conta direto nas cenas, uma vez só).
## É o tamanho do céu estrelado da cutscene final.
func total_estrelas_possiveis() -> int:
	if _total_estrelas_possiveis >= 0:
		return _total_estrelas_possiveis
	var soma := 0
	for caminho in FASES:
		var cena: PackedScene = load(caminho)
		var estado := cena.get_state()
		for i in estado.get_node_count():
			var instancia := estado.get_node_instance(i)
			if instancia and instancia.resource_path == CENA_ESTRELA:
				soma += 1
	_total_estrelas_possiveis = soma
	return soma


## Soma das estrelas pegas em todas as fases (o melhor de cada fase).
func total_estrelas() -> int:
	var soma := 0
	for v in estrelas_por_fase.values():
		soma += v
	return soma


func total_pecas() -> int:
	return pecas_coletadas.size()


## Índices das peças encontradas, em ordem.
func lista_pecas() -> Array:
	var lista := pecas_coletadas.keys()
	lista.sort()
	return lista


## Material que deixa a peça apagadinha (cor = 0) ou colorida (cor = 1).
func material_peca(colorida: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER_APAGADO
	m.set_shader_parameter("cor", 1.0 if colorida else 0.0)
	return m


func avisar(texto: String, duracao := 2.5) -> void:
	mensagem.emit(texto, duracao)


func concluir_fase() -> void:
	if em_transicao:
		return
	em_transicao = true
	fases_concluidas[fase_atual] = true
	estrelas_por_fase[fase_atual] = maxi(estrelas_por_fase.get(fase_atual, 0), estrelas_pegas)
	motivos_nota = [
		true,                                                  # chegaram juntos na porta
		tem_peca(peca_da_fase()),                              # acharam a peça da nave
		estrelas_total > 0 and estrelas_pegas >= estrelas_total,  # pegaram todas as estrelas
	]
	var nota := motivos_nota.count(true)
	notas_por_fase[fase_atual] = maxi(notas_por_fase.get(fase_atual, 0), nota)
	parar_musica()
	som("vitoria")
	fase_concluida.emit()


## Depois da última fase vem a cutscene final, e só depois a tela de parabéns.
func proxima_fase() -> void:
	fase_atual += 1
	if fase_atual >= FASES.size():
		trocar_cena(CENA_HISTORIA_FINAL)
	else:
		trocar_cena(FASES[fase_atual])


## Chamado no fim da cutscene final (ou ao pular a história).
func mostrar_tela_final() -> void:
	trocar_cena(CENA_FINAL)


func reiniciar_fase() -> void:
	trocar_cena(FASES[fase_atual])


func ir_para_fase(indice: int) -> void:
	fase_atual = clampi(indice, 0, FASES.size() - 1)
	trocar_cena(FASES[fase_atual])


func ir_menu() -> void:
	trocar_cena(CENA_MENU)


func trocar_cena(caminho: String) -> void:
	get_tree().paused = false
	limpar_canais()
	_dicas.clear()
	_tutoriais.clear()
	get_tree().change_scene_to_file.call_deferred(caminho)

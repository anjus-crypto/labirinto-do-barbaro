extends RefCounted
## Reputação, exploradores do Labirinto, a runa do treino, realeza e nobres,
## a investigação escondida e os dois finais.

const ExplorerScript := preload("res://scripts/explorer.gd")

const FINAL_FLOOR := 10
const NEED_PALACE := 20
const NEED_ARCHIVE := 25
const NEED_DUCHESS := 35
const NEED_KING := 40
const NEED_PRISON := 45
const NEED_ESCAPE := 55

# runa do Campo de Treino
const RUNE_READ_RANGE := 170.0
const RUNE_LINES := [
	"RECORDE MUNDIAL  -  ANDAR 47  -  xX_Sombra_Xx",
	"RECORDE MUNDIAL  -  ANDAR 52  -  DonaMorte99",
	"RECORDE MUNDIAL  -  ANDAR 58  -  zerei_sem_dormir",
	"RECORDE MUNDIAL  -  ANDAR 61  -  ???",
]
const RUNE_SECRET := "A MALDIÇÃO JÁ ACABOU.  QUEM AINDA DIZ QUE NÃO?"

const EXPLORER_NAMES := ["Berna", "Oto", "Ysa", "Dunc", "Mirra", "Caio", "Hobb", "Sela", "Tuk", "Nara"]
const EXPLORER_RACES := ["humano", "barbaro", "fera", "fada", "anao", "draconico"]

var main: Node
var reputation := 0
var clues := {}
var done := {}                # coisas que só acontecem uma vez
var rune_read := 0.0
var rune_t := 0.0
var rune_line := 0


# ---------------------------------------------------------------- reputação (sem números na tela)

func add_reputation(v: int) -> void:
	var before := reputation_feel()
	reputation = clampi(reputation + v, 0, 100)
	if v > 0 and reputation_feel() != before:
		main.note(reputation_feel())


func reputation_feel() -> String:
	if reputation < 10:
		return "Ninguém sabe quem você é."
	if reputation < NEED_PALACE:
		return "Alguns exploradores já ouviram seu nome."
	if reputation < NEED_DUCHESS:
		return "Na Guilda, falam de você com respeito."
	if reputation < NEED_ESCAPE:
		return "Os nobres perguntam quem você é."
	return "Seu nome abre portas que ninguém abre."


func add_clue(id: String, text: String) -> void:
	if clues.has(id):
		return
	clues[id] = text
	main.note("Estranho: " + text)
	main.show_message("Algo não se encaixa nessa história...")


# ---------------------------------------------------------------- exploradores dentro do Labirinto

func spawn_explorers() -> void:
	var cells: Array = main.maze.dead_ends()
	var names: Array = EXPLORER_NAMES.duplicate()
	names.shuffle()
	var kinds := ["ferido", "mercador", "parceiro", "andarilho"]
	kinds.shuffle()
	var n: int = main.rng.randi_range(1, 2)
	for i in n:
		if cells.is_empty():
			return
		var c: Vector2i = cells.pop_at(main.rng.randi() % cells.size())
		var e = ExplorerScript.new()
		e.main = main
		e.kind = kinds[i]
		e.who = names[i]
		e.race = EXPLORER_RACES[main.rng.randi() % EXPLORER_RACES.size()]
		e.position = main.maze.center(c)
		main.world.add_child(e)


func talk(e: Node) -> void:
	var p = main.player
	match String(e.kind):
		"ferido":
			var cost := 15
			main.open_menu("UM EXPLORADOR FERIDO",
				"%s está encostado na parede, segurando a perna.\n\n— Armadilha... Esse lugar é cheio delas. Você tem algo pra estancar isso?\n\nPedras na bolsa: %d" % [e.who, p.stones],
				[["Dar um curativo e uma poção (%d pedras)" % cost, _help_wounded.bind(e, cost), p.stones >= cost],
				["Voltar", main.close_menu]])
		"mercador":
			var cost: int = 35 + main.floor_num * 6
			main.open_menu("UM MERCADOR PERDIDO",
				"%s montou uma banquinha no escuro, como se fosse a coisa mais normal do mundo.\n\n— Poção fresquinha. Aqui embaixo o preço é outro, né.\n\n%s   Pedras: %d" % [e.who, main.health_feel(), p.stones],
				[["Comprar poção de vida (%d pedras)" % cost, _buy_potion.bind(e, cost), p.stones >= cost and p.hp < p.max_hp],
				["Voltar", main.close_menu]])
		"parceiro":
			var full: bool = main.party.size() >= main.W.PARTY_MAX
			main.open_menu("UM EXPLORADOR SOZINHO",
				"%s aperta o cabo da arma quando te vê, depois respira aliviado.\n\n— Meu grupo se perdeu nesses corredores. Posso andar com você até a saída?%s" % [e.who, "\n\n(Seu grupo já está cheio.)" if full else ""],
				[["Vem comigo", _join.bind(e), not full], ["Voltar", main.close_menu]])
		"andarilho":
			var text := "%s fala sozinho, riscando a parede com uma pedra.\n\n" % e.who
			if reputation >= 10:
				text += "— Você eu sei quem é. Pra você eu conto: uma vez uma Fenda me cuspiu pra fora dos muros. Disseram que lá fora é só maldição e morte, né? Tinha grama. E passarinho."
				add_clue("andarilho", "Um explorador jura que saiu dos muros por uma Fenda e viu grama e pássaros.")
			else:
				text += "— Não falo com quem eu nunca ouvi falar. Vai fazer um nome primeiro."
			main.open_menu("O HOMEM QUE RISCA PAREDES", text, [["Voltar", main.close_menu]])


func _help_wounded(e: Node, cost: int) -> void:
	main.player.stones -= cost
	add_reputation(8)
	main.maze.reveal_traps()
	e.queue_free()
	main.interact_target = null
	main.open_menu("OBRIGADO", "— Eu não vou esquecer isso. Vou contar na Guilda.\n\nAntes de ir, %s te mostra onde estão as armadilhas deste andar." % e.who,
		[["Continuar", main.close_menu]])


func _buy_potion(e: Node, cost: int) -> void:
	main.player.stones -= cost
	main.player.hp = main.player.max_hp
	e.queue_free()
	main.interact_target = null
	main.close_menu()
	main.show_message("O mercador recolhe a banca e some no escuro.")


func _join(e: Node) -> void:
	var id := "achado_" + String(e.who)
	var style := "ranged" if e.race == "fada" else "melee"
	main.party.append({"id": id, "name": e.who, "hp": 100.0, "max_hp": 100.0, "style": style, "power": 0.9, "race": e.race, "merc": true})
	var a = main.AllyScript.new()
	a.main = main
	a.owner_player = main.player
	a.kind = "companion"
	a.comp = main.party[-1]
	a.orbit = main.rng.randf() * TAU
	a.position = e.position
	main.world.add_child(a)
	add_reputation(4)
	e.queue_free()
	main.interact_target = null
	main.close_menu()
	main.show_message("%s se juntou a você." % a.comp["name"])


# ---------------------------------------------------------------- runa do recorde mundial

func rune_pos() -> Vector2:
	return Vector2(main.TRAIN_W / 2.0, main.WALL + 170.0)


func rune_text() -> String:
	var lines: Array = RUNE_LINES.duplicate()
	lines.append("SEU RECORDE  -  ANDAR %d" % main.best_floor)
	if reputation >= NEED_PALACE:
		lines.append(RUNE_SECRET)
	return lines[rune_line % lines.size()]


func reset_rune() -> void:
	rune_read = 0.0
	rune_t = 0.0


func update_rune(delta: float) -> void:
	rune_t += delta
	if rune_t >= 4.0:          # a runa muda sozinha
		rune_t = 0.0
		rune_line += 1
	var p = main.player
	var reading: bool = p.global_position.distance_to(rune_pos()) < RUNE_READ_RANGE and p.velocity.length() < 10.0
	if not reading:
		rune_read = 0.0
		return
	var before := rune_read
	rune_read += delta
	if rune_text() == RUNE_SECRET and rune_read > 1.5:
		add_clue("runa", "A runa do treino escreveu, na língua do SEU mundo, que a maldição já acabou.")
	if before < 3.0 and rune_read >= 3.0:
		main.show_message("Alguém está olhando pra você...")
	if before < 6.0 and rune_read >= 6.0:
		main.show_message("Você está parado tempo demais encarando uma runa que ninguém entende!")
	if rune_read >= 9.0:
		rune_read = 0.0
		main.pending_hunt = true
		main.suspicion = 100.0
		main.open_menu("JÁ ERA",
			"Fenrik parou de gritar. O pátio inteiro está em silêncio.\n\n— Ninguém consegue ler essa runa. Ninguém. E você está aí, mexendo os lábios...\n\nAlguém já saiu correndo para o Ministério.",
			[["Sair correndo", main._leave_training]])


func draw_rune(ci: CanvasItem) -> void:
	var font := ThemeDB.fallback_font
	var pos := rune_pos()
	var tt := Time.get_ticks_msec() * 0.001
	var glow := 0.65 + 0.35 * sin(tt * 2.0)
	var stone := Rect2(pos - Vector2(280, 46), Vector2(560, 92))
	ci.draw_rect(stone, Color(0.2, 0.19, 0.22))
	ci.draw_rect(stone, Color(0.45, 0.6, 1.0, glow), false, 3.0)
	ci.draw_string(font, Vector2(stone.position.x, pos.y + 7), rune_text(), HORIZONTAL_ALIGNMENT_CENTER, stone.size.x, 19, Color(0.6, 0.8, 1.0, glow))


# ---------------------------------------------------------------- realeza e nobres

func palace() -> void:
	if reputation < NEED_PALACE:
		main.open_menu("PALÁCIO REAL", "Os guardas cruzam as lanças.\n\n— O Palácio não recebe desconhecidos. Faça um nome primeiro.\n\n%s" % reputation_feel(), [["Voltar", main.close_menu]])
		return
	main.open_menu("SALÃO DOS NOBRES",
		"Lustres, vinho caro e sorrisos que medem o seu valor.\n\n%s" % reputation_feel(),
		[["Ouvir o Barão Edric", _baron],
		["Conversar em particular com a Duquesa Morvane", _duchess, reputation >= NEED_DUCHESS],
		["Pedir audiência com o Rei Aldemar", _king, reputation >= NEED_KING],
		["Voltar", main.close_menu]])


func _baron() -> void:
	main.open_menu("BARÃO EDRIC",
		"— Explorador, hein? A nobreza vive das pedras que vocês trazem. Sem Labirinto não há luz nas lamparinas, nem pão, nem coroa.\n\nEle baixa a voz:\n— Por isso ninguém no Palácio quer que nada mude.",
		[["Voltar ao salão", palace]])


func _duchess() -> void:
	add_clue("duquesa", "A Duquesa viu carroças do Rei chegarem de noite, cheias de fruta fresca. De onde, se lá fora está tudo morto?")
	main.open_menu("DUQUESA MORVANE",
		"A duquesa fecha a porta da sacada.\n\n— Você parece ser alguém que repara nas coisas. Então repare: de madrugada chegam carroças para a cozinha do Rei. Fruta fresca. Peixe de mar. Me diga, explorador: de que mar?",
		[["Voltar ao salão", palace]])


func _king() -> void:
	var opts := []
	if not done.has("rei_premio"):
		done["rei_premio"] = true
		main.player.stones += 120
	if clues.size() >= 2:
		opts.append(["Perguntar de onde vêm as frutas da cozinha real", _accuse_king])
	opts.append(["Fazer uma reverência e sair", palace])
	main.open_menu("REI ALDEMAR III",
		"O Rei mal levanta os olhos do trono.\n\n— A Coroa reconhece seus serviços.\n\nUm pajem te entrega uma bolsa (na primeira visita: 120 pedras).\n\n— Lembre-se: fora destes muros só existe a maldição da bruxa. Quem sai, morre. É por isso que a Coroa os protege.",
		opts)


func _accuse_king() -> void:
	main.add_suspicion(30.0, "pergunta proibida")
	add_reputation(-10)
	main.open_menu("SILÊNCIO", "O Rei te olha por muito tempo. Muito tempo mesmo.\n\n— Que imaginação. Cuidado com ela.\n\nVocê sai escoltado.",
		[["Voltar", main.close_menu]])


func archive() -> void:
	add_clue("arquivo", "Os registros trancados mostram: ninguém morre da contaminação há quarenta anos.")
	main.open_menu("ESTANTE TRANCADA",
		"Odélia olha para os lados e gira uma chave pequena.\n\n— Só abro para quem tem nome na cidade.\n\nSão os livros de óbitos do distrito contaminado. A última morte pela maldição da bruxa foi registrada há QUARENTA ANOS. Depois disso, só execuções.",
		[["Voltar às estantes", main._building_action.bind("library")]])


# ---------------------------------------------------------------- o distrito contaminado (prisão)

func prison() -> void:
	if reputation < NEED_PRISON:
		main.open_menu("PORTÃO DA PRISÃO",
			"O 6º Distrito. O ar cheira a mofo e os guardas usam panos no rosto.\n\n— Área contaminada. Só entra preso... ou gente muito importante. Você não é nenhum dos dois. Ainda.",
			[["Voltar", main.close_menu]])
		return
	var opts := [["Visitar o velho astrônomo na última cela", _old_man]]
	var ready: bool = clues.has("prisao") and clues.size() >= 3 and reputation >= NEED_ESCAPE
	if ready:
		opts.append(["Fugir pelo velho portão, para fora dos muros (FIM DA HISTÓRIA)", ending.bind("verdade")])
	opts.append(["Voltar", main.close_menu])
	var text := "O guarda reconhece seu nome e abre o portão sem perguntas.\n\nCuriosamente, depois de entrar, ele tira o pano do rosto."
	if clues.has("prisao") and not ready:
		text += "\n\nVocê ainda não tem certeza suficiente, nem confiança da cidade o bastante, para arriscar o que está pensando."
	main.open_menu("O DISTRITO CONTAMINADO", text, opts)


func _old_man() -> void:
	add_clue("prisao", "O astrônomo do Rei, preso há anos: a maldição se desfez, e o Rei mente para manter a cidade trancada.")
	main.open_menu("O ASTRÔNOMO",
		"— Eu era o astrônomo da Coroa. Medi o céu além dos muros. A maldição da bruxa se desfez há muito tempo.\n\nContei ao Rei. Ele me agradeceu... e me trancou aqui. Sem medo do lado de fora, quem ficaria? Quem desceria ao Labirinto pra pagar os luxos dele?",
		[["Voltar ao portão", prison]])


# ---------------------------------------------------------------- finais

func ending(which: String) -> void:
	main._save_best()
	var title := "FIM  -  O ÚLTIMO ANDAR"
	var text := "O décimo andar fica em silêncio. No coração do Labirinto se abre uma porta que você conhece: a tela de vitória de \"Abismo Eterno\".\n\nVocê zerou o jogo. De novo. Só que desta vez com cicatrizes.\n\nVocê conquistou o Labirinto, %s." % main.char_name
	if which == "verdade":
		title = "FIM  -  A VERDADE"
		text = "O portão enferrujado cede. Do outro lado não há névoa, nem maldição, nem morte.\n\nHá um campo aberto, vento e um céu enorme.\n\nAtrás de você, os muros de Velgard continuam guardando uma mentira. Na sua frente, um mundo inteiro que ninguém deste jogo tinha visto.\n\nVocê descobriu a verdade e fugiu, %s." % main.char_name
	main.open_menu(title, text, [["Começar uma nova partida", main.restart]])

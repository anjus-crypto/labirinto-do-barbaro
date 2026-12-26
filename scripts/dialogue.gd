extends Node
## IA dos NPCs.
## - Modo local (padrão): motor de regras com personalidade, memória e segredos. Não precisa de internet.
## - Modo Claude: envia a conversa para a API da Anthropic com a chave que o jogador digitou.
## O resultado é sempre: {reply, sus, rel, reveal, source, error}

signal reply_ready(npc_id: String, result: Dictionary)

const W := preload("res://scripts/world_data.gd")
const API_URL := "https://api.anthropic.com/v1/messages"
const API_VERSION := "2026-10-21"
const MAX_HISTORY := 16

var main: Node
var http: HTTPRequest
var busy := false
var pending_npc := ""
var pending_text := ""

const ACCENTS := [["á", "a"], ["à", "a"], ["â", "a"], ["ã", "a"], ["é", "e"], ["ê", "e"], ["í", "i"],
	["ó", "o"], ["ô", "o"], ["õ", "o"], ["ú", "u"], ["ü", "u"], ["ç", "c"]]

# Palavras terminadas em espaço só valem como palavra inteira.
const MODERN := ["celular", "internet", "computador", "videogame", "video game", "game ", "games ", "jogo ", "jogos ",
	"save ", "salvar o jogo", "wifi", "wi-fi", "carro ", "carros ", "aviao", "televis", "tv ", "youtube", "anime",
	"manhwa", "manga ", "reencarn", "planeta terra", "brasil", "escola", "faculdade", "onibus", "pix ",
	"eletric", "abismo eterno", "npc", "respawn", "bug ", "lag ", "quest", "speedrun", "tutorial", "hp ", "xp ",
	"level up", "upar", "pc ", "smartphone", "rede social", "instagram", "tiktok", "pizza", "refrigerante",
	"hamburguer", "shopping", "dolar", "real ", "reais ", "cinema", "netflix", "foguete", "robo "]
const NAIVE := ["onde estou", "que lugar e esse", "que lugar e este", "que ano e", "em que ano", "quem e o rei",
	"o que e uma essencia", "o que e essencia", "o que e o labirinto", "o que e labirinto", "que cidade e essa",
	"que cidade e esta", "nome dessa cidade", "o que e um portal", "nao lembro de nada", "perdi a memoria",
	"esqueci tudo", "quem sou eu", "qual e o meu nome", "qual o meu nome", "sabe meu nome", "o que sao pedras",
	"o que e pedra magica", "como funciona esse mundo", "que mundo e esse"]
const SPIRIT := ["espirito maligno", "espiritos malignos", "outro mundo", "reencarn", "sou de fora",
	"tambem e de fora", "voce tambem e", "vim de outro", "nao sou daqui"]
const CODE := ["abismo eterno", "tambem jogou", "voce jogou", "jogador ", "de outro mundo", "tambem e de fora", "tambem veio"]
const GREET := ["oi ", "ola", "bom dia", "boa tarde", "boa noite", "saudac", "e ai", "eai", "salve ", "hey ", "opa "]
const WHO := ["quem e voce", "quem e vc", "seu nome", "como se chama", "quem es", "o que voce faz", "o que vc faz",
	"seu trabalho", "sua funcao", "fale de voce", "fala de voce", "quem e tu"]
const LAB := ["labirinto", "portal", "andar", "fenda", "guardiao", "monstro"]
const ESS := ["essencia"]
const HUNT := ["cacador", "cacadores", "ministerio", "guilhotina", "execuc", "inquisi"]
const SHOP := ["preco", "comprar", "vender", "quanto custa", "pedra", "loja", "pocao", "pocoes", "arma ", "armadura"]
const WHERE := ["onde fica", "onde e ", "como chego", "caminho", "distrito", "mapa", "onde tem", "onde posso", "onde acho"]
const RUMOR := ["novidade", "boato", "rumor", "fofoca", "noticia", "o que ha de novo", "historia", "segredo", "sabe de algo", "fiquei sabendo"]
const HELP := ["ajuda", "conselho", "dica", "me ensina", "ficar forte", "ficar mais forte", "treinar", "treino", "maestria"]
const THANKS := ["obrigad", "valeu", "agradec"]
const BYE := ["tchau", "adeus", "ate mais", "ate logo", "falou ", "fui "]
const INSULT := ["idiota", "burro", "otario", "lixo ", "imbecil", "feio", "fedido", "covarde", "inutil", "verme"]
const PRAISE := ["bonit", "linda", "lindo", "admiro", "gosto de voce", "amigo", "incrivel", "sabio", "sabia", "respeito"]
const MYNAME := ["meu nome e ", "me chamo ", "pode me chamar de "]
const JOIN := ["vem comigo", "venha comigo", "vamos juntos", "junte-se", "junte se", "juntar ao meu grupo", "entrar no meu grupo",
	"fazer grupo", "formar grupo", "formar um grupo", "fazer um grupo", "me acompanhe", "me acompanha", "explorar comigo",
	"descer comigo", "lutar comigo", "ir comigo", "recrut", "meu grupo", "minha equipe", "quer ir junto", "topa ir"]
const LEAVE := ["saia do grupo", "sair do grupo", "deixe o grupo", "deixar o grupo", "nao precisa mais vir", "pode ficar na cidade", "fica na cidade"]
const WHEN := ["quando abre", "quando o portal", "que horas", "horario", "abre quando", "proxima abertura", "abre de novo", "esta aberto", "ta aberto", "portal abre"]
## Palavras que apontam para um lugar, mesmo sem dizer o nome do prédio.
const PLACE_HINTS := {"mago": "torre", "magia": "torre", "feitic": "torre", "clerig": "templo", "sacerdot": "templo",
	"rezar": "templo", "guerreir": "treino", "treinar": "treino", "livro": "biblioteca", "ler ": "biblioteca", "biblio": "biblioteca",
	"mercenari": "guilda", "registro": "guilda", "dormir": "hospedaria", "cama": "hospedaria", "cerveja": "taverna", "beber": "taverna",
	"pocao": "boticario", "pocoes": "boticario", "afiar": "forja", "armadura": "armeiro", "apagar essencia": "capela"}
const DIRS := {Vector2i(0, 0): "a noroeste", Vector2i(1, 0): "ao norte", Vector2i(2, 0): "a nordeste", Vector2i(0, 1): "a oeste",
	Vector2i(2, 1): "a leste", Vector2i(0, 2): "a sudoeste", Vector2i(1, 2): "ao sul", Vector2i(2, 2): "a sudeste", Vector2i(1, 1): "no centro"}

const STYLE := {
	"ordin": ["Cidadão, ", ""], "taren": ["Cara! ", " Bora fazer grupo um dia?"], "vaskor": ["Hm. ", ""],
	"tharos": ["Ora, ora. ", ""], "celeste": ["", " Que a Aurora te guarde."], "elian": ["Ah, ", ""],
	"brakka": ["HA! ", ""], "rook": ["Tsc. ", ""], "noxa": ["Ssss... ", ""], "fenrik": ["ESCUTA AQUI! ", ""],
	"lysandra": ["Claro! ", ""], "gerda": ["Querido, ", " Mais uma caneca?"], "kiri": ["Ei, ei! ", " Tem uma moedinha?"],
	"hilda": ["Hmpf. ", ""], "amyra": ["Os espíritos sussurram... ", ""], "szarvek": ["...", ""], "mott": ["Heh heh. ", ""],
	"ilse": ["Ah! ", ""], "morvane": ["Hm... ", ""], "edric": ["Meu caro! ", ""],
}

const RUMORS := [
	"Dizem que um grupo inteiro sumiu no quarto andar semana passada.",
	"O Ministério guilhotinou mais um espírito maligno ontem, na praça do 1º Distrito.",
	"Um explorador voltou do Labirinto falando sozinho. Coisa feia.",
	"Os mascarados se encontram em algum porão do Bairro Baixo. Quem procura, acha... ou some.",
	"A Capela do Esquecimento cobra cada vez mais caro pra apagar essências.",
	"Os dracônicos andam inquietos. Algo sobre o Coração do Dragão de um herdeiro.",
	"O Templo da Aurora perdoa muita coisa... se a doação for generosa.",
	"Um Guardião de Fenda apareceu mais cedo do que devia no terceiro andar.",
]


func _ready() -> void:
	http = HTTPRequest.new()
	http.timeout = 60.0
	add_child(http)
	http.request_completed.connect(_on_http_done)


# ---------------------------------------------------------------- entrada pública

func ask(npc_id: String, text: String) -> void:
	if busy:
		return
	var mem: Dictionary = main.npc_mem(npc_id)
	var hist: Array = mem["history"]
	hist.append({"role": "user", "content": text})
	while hist.size() > MAX_HISTORY:
		hist.pop_front()
	while hist.size() > 0 and hist[0]["role"] != "user":
		hist.pop_front()
	if main.settings["ai_mode"] == "claude" and String(main.settings["api_key"]).strip_edges() != "":
		_ask_claude(npc_id, text)
	else:
		var r := reply_offline(npc_id, text)
		_finish(npc_id, r)


func _finish(npc_id: String, r: Dictionary) -> void:
	var mem: Dictionary = main.npc_mem(npc_id)
	mem["history"].append({"role": "assistant", "content": r["reply"]})
	call_deferred("emit_signal", "reply_ready", npc_id, r)


# ---------------------------------------------------------------- IA local

func _norm(s: String) -> String:
	s = s.to_lower()
	for p in ACCENTS:
		s = s.replace(p[0], p[1])
	for ch in [",", ".", "!", "?", ";", ":", "\"", "(", ")", "—", "-"]:
		s = s.replace(ch, " ")
	return " " + s + " "


func _find(t: String, words: Array) -> String:
	for w in words:
		var key: String = w
		if key.ends_with(" "):
			if t.find(" " + key) >= 0:
				return key.strip_edges()
		elif t.find(key) >= 0:
			return key
	return ""


func _pick(arr: Array, mem: Dictionary) -> String:
	var used: Array = mem.get("used", [])
	var fresh := arr.filter(func(x): return not used.has(x))
	if fresh.is_empty():
		fresh = arr
	var s: String = fresh[randi() % fresh.size()]
	used.append(s)
	if used.size() > 30:
		used.pop_front()
	mem["used"] = used
	return s


func reply_offline(npc_id: String, text: String) -> Dictionary:
	var npc: Dictionary = main.npc_info(npc_id)
	var mem: Dictionary = main.npc_mem(npc_id)
	var secret: String = npc["secret"]
	var t := _norm(text)
	var pname: String = main.char_name
	var knows: bool = mem["knows_name"]
	var call := pname if knows else ""
	var sus := 0
	var rel := 0
	var reveal := false
	var lines: Array = []

	var modern := _find(t, MODERN)
	var naive := _find(t, NAIVE)
	var spirit := _find(t, SPIRIT)
	var code := _find(t, CODE)

	# --- reações de espírito maligno / caçador primeiro
	if secret == "espirito":
		if modern != "" or spirit != "" or code != "":
			rel += 6 if code == "" else 10
			if mem["revealed"]:
				lines.append(_pick([
					"(baixando a voz) Cuidado, irmão. Aqui as paredes têm ouvidos.",
					"Sinto falta de \"%s\" também... mas fale baixo." % (modern if modern != "" else "casa"),
					"Lembra da regra da mesa redonda: nunca diga seu nome verdadeiro.",
				], mem))
			elif int(mem["rel"]) + rel >= 14 or code != "":
				reveal = true
				lines.append(_reveal_line(npc_id))
			else:
				lines.append(_pick([
					"(um olhar nervoso ao redor) ...Você disse \"%s\"? Não repita isso perto dos outros." % (modern if modern != "" else spirit),
					"Hm. Que palavra estranha... estranha e familiar. Volte a falar comigo depois.",
					"(um sorriso nervoso) Você também tem esse olhar de quem não é daqui.",
				], mem))
			return _result(npc_id, lines, sus, rel, reveal)
	elif modern != "" or spirit != "" or naive != "":
		var hunter := secret == "cacador"
		if modern != "":
			sus += 18 if hunter else 6
			lines.append(_pick([
				"\"%s\"? Que palavra é essa? De onde você tirou isso?" % modern,
				"Nunca ouvi falar de \"%s\". É algum monstro do Labirinto?" % modern,
				"Hã? \"%s\"? Você está bem?" % modern,
			], mem) if not hunter else _pick([
				"(os olhos se estreitam) \"%s\"... palavra curiosa. Onde aprendeu isso?" % modern,
				"Interessante. Já ouvi gente falando \"%s\". Gente que acabou na guilhotina." % modern,
				"Repita essa palavra, por favor. \"%s\", não é? Vou me lembrar dela." % modern,
			], mem))
		if spirit != "":
			sus += 25 if hunter else 8
			lines.append(_pick([
				"Shh! Não fale de espíritos malignos em voz alta. O Ministério escuta tudo.",
				"Por que você está falando disso? Isso dá guilhotina, sabia?",
			], mem) if not hunter else _pick([
				"Espíritos malignos... você parece saber muito sobre eles. Por quê?",
				"Hm. Pouca gente puxa esse assunto por vontade própria.",
			], mem))
		if naive != "" and modern == "":
			sus += 10 if hunter else 5
			if naive.find("nome") >= 0 and knows:
				sus += 6
				lines.append("Você não sabe o próprio nome? É %s, ora! Bateu a cabeça?" % pname)
			else:
				lines.append(_pick([
					"Como assim? Todo mundo sabe disso. Você bateu a cabeça no Labirinto?",
					"Que pergunta estranha... até criança sabe isso.",
					"Você está esquisito hoje. Muito esquisito.",
				], mem))
		if npc_id == "vaskor" or hunter:
			sus = int(sus * 1.3)
		return _result(npc_id, lines, sus, rel, reveal)

	# --- apresentação do jogador
	var myname := _find(t, MYNAME)
	if myname != "":
		var said := t.substr(t.find(myname) + myname.length()).strip_edges().split(" ")[0]
		if said != "" and said.to_lower() != _norm(pname).strip_edges().to_lower().split(" ")[0]:
			if _knew_you(npc_id):
				sus += 12
				lines.append("Hã? \"%s\"? Seu nome é %s, eu te conheço desde pequeno! Que brincadeira é essa?" % [said.capitalize(), pname])
			else:
				lines.append("Prazer, %s. Vou lembrar." % said.capitalize())
		else:
			mem["knows_name"] = true
			rel += 2
			lines.append(_pick(["Prazer, %s." % pname, "%s... bom nome. Combina com você." % pname, "Certo, %s. Vou lembrar de você." % pname], mem))

	# --- intenções comuns
	if _find(t, INSULT) != "":
		rel -= 6
		lines.append(_pick(["Repete isso e você vai ver.", "Que grosseria. Sai daqui.", "Você tem coragem, hein?"], mem))
	if _find(t, GREET) != "" and lines.is_empty():
		rel += 1
		lines.append(_greeting(npc_id, call, mem))
	if _find(t, WHO) != "":
		lines.append(_about(npc_id))
	var join := false
	var leave := false
	if _find(t, LEAVE) != "" and main.in_party(npc_id):
		leave = true
		lines.append(_pick(["Tudo bem. Fico por aqui, então.", "Certo. Se mudar de ideia, sabe onde me achar."], mem))
	elif _find(t, JOIN) != "":
		var jr := _join_reply(npc_id, mem)
		join = jr[0]
		rel += int(jr[2])
		lines.append(jr[1])
	if _find(t, WHEN) != "":
		lines.append(main.portal_when_text(npc_id == "ordin"))
	if _find(t, WHERE) != "" or (t.find("onde") >= 0 and lines.is_empty()):
		lines.append(_directions(t))
	if _find(t, HUNT) != "":
		lines.append(_hunters_line(npc_id))
	if _find(t, ESS) != "":
		lines.append(_pick([
			"Essências caem dos monstros. Quanto mais raro o monstro, mais forte a essência... e mais olhares você atrai.",
			"Cuidado com quantas essências você carrega. O corpo tem limite, e só a Capela apaga.",
			"Humanos que viram magos ou clérigos não conseguem absorver essências. Preço do poder.",
		], mem))
	if _find(t, LAB) != "":
		lines.append(_labyrinth_line(npc_id, mem))
	if _find(t, SHOP) != "":
		lines.append(_shop_line(npc_id))
	if _find(t, RUMOR) != "":
		lines.append(_rumor(npc_id, mem))
		rel += 1
	if _find(t, HELP) != "":
		lines.append(_help_line(npc_id))
	if _find(t, PRAISE) != "":
		rel += 3
		lines.append(_pick(["Heh. Você sabe falar.", "Elogio não paga cerveja... mas ajuda.", "Gostei de você."], mem))
	if _find(t, THANKS) != "":
		rel += 2
		lines.append(_pick(["Não há de quê.", "Disponha.", "Volte sempre."], mem))
	if _find(t, BYE) != "":
		lines.append(_pick(["Até mais. Não morra no Labirinto.", "Vá com cuidado.", "Até."], mem))

	if lines.is_empty():
		lines.append(_smalltalk(npc_id, mem))
	var r := _result(npc_id, lines, sus, rel, reveal)
	r["join"] = join
	r["leave"] = leave
	return r


func _result(npc_id: String, lines: Array, sus: int, rel: int, reveal: bool) -> Dictionary:
	var st: Array = STYLE.get(npc_id, ["", ""])
	var body := " ".join(lines)
	# "Querido, O Portal" -> "Querido, o Portal" (nomes próprios ficam como estão)
	if String(st[0]).ends_with(", ") and body.get_slice(" ", 0) in ["O", "A", "Os", "As", "Hã?", "Você", "Eu", "Não", "Sim", "Isso", "Se", "Deve", "Dizem", "Ouvi"]:
		body = body[0].to_lower() + body.substr(1)
	var reply: String = st[0] + body
	if randf() < 0.35 and st[1] != "" and sus == 0:
		reply += st[1]
	return {"reply": reply, "sus": sus, "rel": rel, "reveal": reveal, "source": "local", "error": "", "join": false, "leave": false}


## Pedido para descer junto ao Labirinto: [aceita, fala, mudança de relação]
func _join_reply(npc_id: String, mem: Dictionary) -> Array:
	if main.in_party(npc_id):
		return [false, "Já combinei de ir com você, esqueceu? Me avise quando o Portal abrir.", 0]
	if not W.RECRUITS.has(npc_id):
		match npc_id:
			"ordin":
				return [false, "Eu guardo o Portal, não entro nele. Procure a Guilda, eles alugam mercenários.", 0]
			"vaskor":
				return [false, "(um sorriso frio) Eu? Acompanhar você? Que convite... curioso.", 0]
			"kiri":
				return [false, "Eu?! Lá dentro? Tá doido? Eu só sei correr!", 0]
		return [false, _pick(["Não sou de lutar. Tente a Guilda dos Exploradores, eles alugam mercenários.",
			"Lá embaixo? Nem pensar. Mas ouvi dizer que a Guilda aluga gente corajosa."], mem), 0]
	if main.party.size() >= W.PARTY_MAX:
		return [false, "Seu grupo já está cheio. Mais gente só atrapalha lá dentro.", 0]
	var need: int = W.RECRUITS[npc_id]["min_rel"]
	if int(mem["rel"]) >= need:
		return [true, _pick(["Fechado! Quando o Portal abrir, desço com você.", "Conte comigo. Mas se eu morrer lá, a culpa é sua.",
			"Já estava na hora de alguém me chamar. Vamos!"], mem), 2]
	return [false, _pick(["Mal te conheço. Ninguém desce com um estranho.", "Hm. Primeiro me mostre que dá pra confiar em você.",
		"Talvez... um dia. Ainda não confio em você o bastante."], mem), 0]


func _knew_you(npc_id: String) -> bool:
	var npc: Dictionary = main.npc_info(npc_id)
	return npc["race"] == main.player.base_race() and npc["role"].find("anci") >= 0


func _greeting(npc_id: String, call: String, mem: Dictionary) -> String:
	var who := (", " + call) if call != "" else ""
	if int(mem["rel"]) < -5:
		return "Você de novo%s? O que quer?" % who
	if int(mem["rel"]) > 10:
		return _pick(["Ah, que bom te ver%s!" % who, "Meu amigo%s! Senta aí." % who], mem)
	return _pick(["Olá%s." % who, "Saudações%s." % who, "Fala%s. O que manda?" % who], mem)


func _about(npc_id: String) -> String:
	var npc: Dictionary = main.npc_info(npc_id)
	return "Sou %s, %s. %s" % [npc["name"], npc["role"], _flavor(npc_id)]


func _flavor(npc_id: String) -> String:
	match npc_id:
		"ordin":
			return "Ninguém entra no Portal sem passar por mim."
		"taren":
			return "Ainda vou ser um explorador famoso, você vai ver!"
		"vaskor":
			return "Meu trabalho é proteger a cidade de... impurezas."
		"tharos":
			return "Minha família financia metade das expedições da cidade."
		"celeste":
			return "Cuido dos feridos e das almas cansadas."
		"elian":
			return "Minhas poções são as melhores de Velgard, sem modéstia."
		"brakka":
			return "Se tem metal, eu conserto. Se não tem, eu arrumo!"
		"rook":
			return "Eu sei coisas. Coisas custam pedras."
		"noxa":
			return "Vendo o que os outros não ousam vender."
		"fenrik":
			return "Treino aqui faz você chegar na metade do caminho. O resto, só sangrando no Labirinto!"
		"lysandra":
			return "Registro exploradores e pago recompensas."
		"gerda":
			return "Aqui todo mundo bebe e todo mundo fala. Eu só escuto."
		"kiri":
			return "Eu vejo tudo que acontece nos becos."
		"hilda":
			return "Guardo as tradições do nosso povo. Honra acima da vida."
		"amyra":
			return "Falo com os espíritos da floresta."
		"szarvek":
			return "A Fala do Dragão não é para os fracos."
		"mott":
			return "Enterro quem o Labirinto devolve. E quem o Ministério condena."
		"ilse":
			return "Nunca passei da Muralha. Ninguém passa... não é?"
		"morvane":
			return "Na corte, quem fala muito dura pouco."
		"edric":
			return "Cada pedra que você traz acende uma lamparina na minha casa. Continue assim."
	return ""


func _directions(t: String) -> String:
	var want := ""
	for k in PLACE_HINTS:
		if t.find(k) >= 0:
			want = PLACE_HINTS[k]
	for b in W.BUILDINGS:
		var nm := _norm(b["name"])
		var hit: bool = want != "" and nm.find(want) >= 0
		for word in nm.split(" ", false):
			if word.length() >= 5 and t.find(word) >= 0:
				hit = true
		if hit:
			var cell: Vector2i = b["cell"]
			if cell == Vector2i(1, 1):
				return "%s fica na Praça do Portal, no centro da cidade." % b["name"]
			return "%s fica no %s, %s da Praça do Portal. Saia da praça por esse lado e procure a placa." % [b["name"], _district_name(cell), DIRS[cell]]
	if t.find("portal") >= 0 or t.find("labirinto") >= 0 or t.find("praca") >= 0:
		return "O Portal do Labirinto fica na Praça, bem no centro da cidade. Todas as ruas levam até lá."
	return "Onde fica o quê? A cidade tem a Praça do Portal no meio e distritos em volta. Se quer saber de tudo, a Biblioteca tem um guia das ruas, ao norte da praça."


func _district_name(cell: Vector2i) -> String:
	for d in W.DISTRICTS:
		if d["cells"].has(cell):
			return d["name"]
	return "centro"


func _hunters_line(npc_id: String) -> String:
	if npc_id == "vaskor":
		return "O Ministério da Ordem existe para encontrar espíritos malignos. Eles se entregam sozinhos: palavras estranhas, ignorância do básico, poder rápido demais."
	if main.npc_info(npc_id)["secret"] == "cacador":
		return "Os caçadores fazem um trabalho necessário. Por que, tem algo a esconder?"
	return "Os caçadores do Ministério vestem cinza... ou se disfarçam. Ninguém sabe quantos existem."


func _labyrinth_line(npc_id: String, mem: Dictionary) -> String:
	if mem["revealed"]:
		return "Lembra do jogo? Use a memória com cuidado: cada segredo que você \"sabe\" demais aumenta a desconfiança."
	match npc_id:
		"ordin":
			return "O Portal abre para todos os exploradores registrados. A cada três andares existe uma Fenda com um Guardião."
		"fenrik", "lysandra":
			return "Os Guardiões das Fendas aparecem a cada três andares. Derrote um e você ganha poder próprio da sua raça."
	return _pick([
		"O Labirinto devora os fracos. Vá preparado.",
		"Dizem que quanto mais fundo, mais raras as essências.",
		"Depois de cada andar você acampa. Cuidado com quem senta ao seu lado na fogueira.",
	], mem)


func _shop_line(npc_id: String) -> String:
	match npc_id:
		"elian":
			return "Poções no Boticário, aqui no 3º Distrito. Curam tudo, mas não são baratas."
		"brakka":
			return "Na Forja eu afio sua arma. Cada afiada fica mais cara, porque o metal reclama!"
		"noxa":
			return "No Mercado Negro tenho pergaminhos de memória e essências sem perguntas. Por um preço."
		"gerda":
			return "Cerveja é por conta da casa se você contar uma boa história."
	return "As lojas ficam no 3º Distrito, o Mercado. Coisas proibidas, no Bairro Baixo."


func _help_line(npc_id: String) -> String:
	match npc_id:
		"fenrik":
			return "No Campo de Treino você chega a 50% de maestria. Depois disso, boneco nenhum te ensina: só combate de verdade, dentro do Portal!"
		"celeste":
			return "Se as pessoas desconfiam de você, uma doação ao Templo acalma os ânimos."
		"hilda", "amyra", "szarvek":
			return "Seu povo tem um caminho próprio de poder. Derrote os Guardiões e ele se revela."
	return "Treine no 4º Distrito, compre poções no 3º e não fale besteira perto do Ministério."


func _rumor(npc_id: String, mem: Dictionary) -> String:
	# Fofoqueiros às vezes dão pistas verdadeiras sobre os segredos da cidade.
	if npc_id in ["gerda", "rook", "kiri", "noxa", "mott"] and randf() < 0.6:
		var spirits: Array = main.npcs_with_secret("espirito")
		var hunters: Array = main.npcs_with_secret("cacador").filter(func(x): return x != "vaskor")
		if randf() < 0.5 and not hunters.is_empty():
			var h: String = hunters[randi() % hunters.size()]
			return "Fica de olho em %s. Faz perguntas demais pra quem diz ser %s." % [main.npc_info(h)["name"], main.npc_info(h)["role"]]
		if not spirits.is_empty():
			var s: String = spirits[randi() % spirits.size()]
			return "%s anda falando umas palavras esquisitas quando acha que ninguém escuta." % main.npc_info(s)["name"]
	return _pick(RUMORS, mem)


func _smalltalk(npc_id: String, mem: Dictionary) -> String:
	var npc: Dictionary = main.npc_info(npc_id)
	return _pick([
		"Hm. Não entendi bem o que você quer.",
		"Fale direito. Estou ocupado sendo %s." % npc["role"],
		"Se quer saber onde fica algo, pergunte. Se quer saber de tudo, vá à Biblioteca.",
		"Você é estranho... mas tudo bem, essa cidade é cheia de gente estranha.",
	], mem)


func _reveal_line(npc_id: String) -> String:
	var hunters: Array = main.npcs_with_secret("cacador").filter(func(x): return x != "vaskor")
	var tip := "Até agora não descobri nenhum caçador disfarçado."
	if not hunters.is_empty():
		tip = "Um conselho: %s é caçador disfarçado. Não fale nada estranho perto dele." % main.npc_info(hunters[0])["name"]
	return "(segurando seu braço, em voz baixa) Eu também vim de lá. Também joguei Abismo Eterno... Nunca diga isso a mais ninguém. %s Tome, uma lembrança do jogo: te ajudo a lembrar de mais um segredo no Labirinto." % tip


# ---------------------------------------------------------------- Claude (API)

func _system_prompt(npc_id: String) -> String:
	var npc: Dictionary = main.npc_info(npc_id)
	var mem: Dictionary = main.npc_mem(npc_id)
	var p = main.player
	var secret_txt := "Você é exatamente quem parece ser."
	match String(npc["secret"]):
		"espirito":
			secret_txt = "SEGREDO: você é um espírito maligno (uma pessoa do nosso mundo moderno que jogou o jogo \"Abismo Eterno\" e reencarnou aqui). Você esconde isso de todos. Se o jogador usar palavras do mundo moderno ou mencionar \"Abismo Eterno\", você fica nervoso mas curioso. Quando confiar nele (relação alta ou ele mencionar o jogo), revele que também é de lá (reveals_secret = true). Você nunca aumenta a suspeita dele por palavras modernas."
		"cacador":
			secret_txt = "SEGREDO: você é um caçador de espíritos do Ministério da Ordem disfarçado. Nunca revele isso. Investigue o jogador sutilmente. Palavras modernas, ignorância de coisas básicas deste mundo ou interesse por espíritos malignos aumentam muito a suspeita (15 a 30)."
	var places := []
	for b in W.BUILDINGS:
		var cell: Vector2i = b["cell"]
		places.append("%s (%s, %s da Praça)" % [b["name"], _district_name(cell), DIRS[cell]])
	var recruit_txt := "Você NÃO desce ao Labirinto com ninguém (joins_party sempre false); se pedirem, sugira a Guilda dos Exploradores, que aluga mercenários."
	if W.RECRUITS.has(npc_id):
		recruit_txt = "Você aceita descer ao Labirinto com o jogador (joins_party = true) só se ele pedir E você confiar nele (relação atual %d; você precisa de pelo menos %d, ou de uma conversa que te convença muito). O grupo dele tem %d de no máximo %d pessoas; se estiver cheio, recuse." % [int(mem["rel"]), int(W.RECRUITS[npc_id]["min_rel"]), main.party.size(), W.PARTY_MAX]
	if main.in_party(npc_id):
		recruit_txt = "Você JÁ combinou de descer ao Labirinto com o jogador. Se ele pedir para você sair do grupo, leaves_party = true."
	var time_txt := "Agora é %s do dia %d (%s). %s" % [main.period_name(), main.day_number(), main.clock_text(main.clock),
		main.portal_when_text(true) if npc_id == "ordin" else "Sobre o Portal você sabe só por alto: " + main.portal_when_text(false)]
	return """Você é um NPC de um jogo de fantasia sombria em português do Brasil. Fique SEMPRE no personagem.

MUNDO: a cidade de Velgard é cercada por uma Grande Muralha e dividida em 6 distritos (1º Coroa, com o Palácio Real e os nobres; 2º Templos; 3º Mercado e Exploradores; 4º Bairro Baixo; 5º Bairro dos Clãs; 6º Contaminado, hoje uma prisão isolada), com a Praça do Portal no centro, onde fica o Portal do Labirinto. O povo acredita que fora dos muros só existe a maldição de uma bruxa; o Rei Aldemar III governa e ninguém sai. Exploradores descem o Labirinto, matam monstros, coletam pedras mágicas e absorvem essências. Existem bárbaros, homens-fera, fadas, anões, dracônicos e humanos. "Espíritos malignos" são pessoas de outro mundo que possuem corpos daqui; quando descobertos, o Ministério da Ordem os executa na guilhotina. Ninguém aqui conhece tecnologia moderna (celular, internet, carro, videogame etc.). Não existem mapas à venda: quem quer saber onde fica algo pergunta às pessoas ou lê o "Guia das Ruas" na Biblioteca.
LUGARES (use para dar direções em palavras, nunca fale em "mapa"): %s.
O PORTAL abre a cada 30 horas e fica aberto 2 horas; os sinos tocam quando abre; lá dentro o tempo da cidade não passa. Um dia tem 24 horas.
HUMANOS nascem sem profissão: guerreiros aprendem com Fenrik no Campo de Treino, magos estudam com Mestre Aldric na Torre Arcana, clérigos se consagram no Templo da Aurora. Magos e clérigos não absorvem essências.
HORA: %s

SEU PERSONAGEM: %s, %s (raça: %s). Personalidade: %s. Você sabe sobre: %s. Fica no %s.
%s
Relação atual com o jogador (-50 a 50): %d. %s
GRUPO: %s

O JOGADOR: chama-se %s, é %s. Ele pode ser um espírito maligno tentando se passar por nativo.

REGRAS DE RESPOSTA:
- Responda em 1 a 3 frases curtas, no tom do personagem, em português do Brasil.
- Nunca diga que é uma IA. Nunca saia do mundo do jogo. Nunca fale em números de status, níveis ou barras.
- suspicion_delta (0 a 30): quanto a fala do jogador deveria aumentar a desconfiança de que ele é um espírito maligno. Palavras modernas, falar do jogo, não saber coisas básicas ou o próprio nome = alto. Perguntar onde fica um lugar ou quando o Portal abre é normal (0). Conversa normal = 0.
- relationship_delta (-10 a 10): como a fala mudou sua opinião sobre ele.
- reveals_secret: true apenas se nesta resposta você revelar seu segredo de espírito maligno.
- joins_party: true apenas se nesta resposta você aceitar descer ao Labirinto com ele.
- leaves_party: true apenas se você sair do grupo dele nesta resposta.""" % [
		"; ".join(places), time_txt,
		npc["name"], npc["role"], _race_label(npc["race"]),
		npc["personality"], npc["knows"], _district_name(npc["cell"]),
		secret_txt, int(mem["rel"]),
		"Você já sabe o nome dele." if mem["knows_name"] else "Você ainda não sabe o nome dele.",
		recruit_txt,
		main.char_name, p.rd["name"],
	]


func _race_label(r: String) -> String:
	match r:
		"humano":
			return "Humano"
		"fera":
			return "Homem-fera"
		"anao":
			return "Anão"
		"fada":
			return "Fada"
		"draconico":
			return "Dracônico"
		"barbaro":
			return "Bárbaro"
	return r


func _ask_claude(npc_id: String, text: String) -> void:
	busy = true
	pending_npc = npc_id
	pending_text = text
	var hist: Array = main.npc_mem(npc_id)["history"]
	var msgs := []
	for h in hist:
		msgs.append({"role": h["role"], "content": h["content"]})
	var schema := {
		"type": "object",
		"properties": {
			"reply": {"type": "string"},
			"suspicion_delta": {"type": "integer"},
			"relationship_delta": {"type": "integer"},
			"reveals_secret": {"type": "boolean"},
			"joins_party": {"type": "boolean"},
			"leaves_party": {"type": "boolean"},
		},
		"required": ["reply", "suspicion_delta", "relationship_delta", "reveals_secret", "joins_party", "leaves_party"],
		"additionalProperties": false,
	}
	var body := {
		"model": main.settings["model"],
		"max_tokens": 4000,
		"system": _system_prompt(npc_id),
		"messages": msgs,
		"output_config": {"effort": "low", "format": {"type": "json_schema", "schema": schema}},
	}
	var headers := PackedStringArray([
		"x-api-key: " + String(main.settings["api_key"]).strip_edges(),
		"anthropic-version: " + API_VERSION,
		"content-type: application/json",
	])
	if OS.has_feature("web"):
		# no navegador a API exige este aviso explícito (a chave fica visível na página)
		headers.append("anthropic-dangerous-direct-browser-access: true")
	var err := http.request(API_URL, headers, HTTPClient.METHOD_POST, JSON.stringify(body))
	if err != OK:
		_fallback(npc_id, text, "falha ao enviar (%d)" % err)


func _on_http_done(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var npc_id := pending_npc
	var text := pending_text
	busy = false
	if result != HTTPRequest.RESULT_SUCCESS:
		_fallback(npc_id, text, "sem conexão (%d)" % result)
		return
	var data = JSON.parse_string(body.get_string_from_utf8())
	if code != 200 or typeof(data) != TYPE_DICTIONARY:
		var msg := "erro %d" % code
		if typeof(data) == TYPE_DICTIONARY and data.has("error"):
			msg += ": " + String(data["error"].get("message", ""))
		_fallback(npc_id, text, msg)
		return
	if data.get("stop_reason", "") == "refusal":
		_fallback(npc_id, text, "a IA recusou responder")
		return
	var out := ""
	for block in data.get("content", []):
		if block.get("type", "") == "text":
			out += String(block.get("text", ""))
	var parsed = JSON.parse_string(out)
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("reply"):
		_fallback(npc_id, text, "resposta inválida")
		return
	var r := {
		"reply": String(parsed["reply"]),
		"sus": clampi(int(parsed.get("suspicion_delta", 0)), 0, 30),
		"rel": clampi(int(parsed.get("relationship_delta", 0)), -10, 10),
		"reveal": bool(parsed.get("reveals_secret", false)) and main.npc_info(npc_id)["secret"] == "espirito",
		"source": "claude",
		"error": "",
		"join": bool(parsed.get("joins_party", false)) and W.RECRUITS.has(npc_id),
		"leave": bool(parsed.get("leaves_party", false)),
	}
	_finish(npc_id, r)


## Se a API falhar, a IA local responde no lugar (o jogo nunca trava).
func _fallback(npc_id: String, text: String, why: String) -> void:
	busy = false
	var mem: Dictionary = main.npc_mem(npc_id)
	var hist: Array = mem["history"]
	if hist.size() > 0 and hist[hist.size() - 1]["role"] == "user":
		hist.pop_back()
	hist.append({"role": "user", "content": text})
	var r := reply_offline(npc_id, text)
	r["error"] = why
	_finish(npc_id, r)

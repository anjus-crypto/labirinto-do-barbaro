extends RefCounted
## Telas de essências, bestiário e o texto dos atributos.

const Catalogo := preload("res://nucleo/catalogo.gd")

const NOME_COR := {"rubra": "RUBRA (ataque)", "azul": "AZUL (defesa)", "verde": "VERDE (movimento)"}
const POR_PAGINA := 8

## Como responder a cada tipo de golpe (tela de morte e bestiário).
const COMO := {
	"cone": "Golpe à frente: vá para o lado ou para as costas.",
	"proj": "Tiro: ande para o lado, não para trás.",
	"salto": "Salto: saia da marca redonda antes de ela encher.",
	"zona": "Chão perigoso: não fique em cima; puxe a luta para outro canto.",
	"anel": "Anel: o centro é seguro. Corra para PERTO do monstro.",
	"chuva": "Chuva: olhe o chão e fique entre as marcas.",
	"investida": "Investida: saia da linha. Um pilar no caminho o derruba.",
	"oculto": "Ele some: não pare de andar até a marca aparecer.",
	"minas": "Marcas com atraso: decore onde estão e não volte lá.",
	"cura": "Ele se cura: bata forte para interromper.",
}

## chave -> [texto, é porcentagem?]
const ATR := {"vida": ["de vida", false], "folego": ["de fôlego", false], "dano": ["de dano", false], "dano_pct": ["de dano", true], "crit": ["de crítico", true],
	"crit_mult": ["de força nos críticos", true], "vel": ["de velocidade", true], "atk_vel": ["de velocidade de ataque", true], "red": ["de dano recebido", true],
	"roubo": ["de roubo de vida", true], "regen": ["de vida por segundo", false], "rec": ["de tempo de recarga", true], "post": ["de dano de postura", true],
	"queima": ["de queimadura", false], "cura": ["de cura", true], "ativa": ["de força nos poderes", true], "esq": ["na esquiva", true], "dur_poder": ["s de duração do poder", false],
	"aliado_n": ["aliado invocado", false], "aliado_f": ["de força dos aliados", true], "visao": ["de visão no escuro", true], "pedras": ["de pedras", true],
	"susp": ["de desconfiança", true], "frasco": ["frasco por andar", false], "coracoes": ["uso do Coração do Dragão", false], "res": ["de ganho de recurso", true]}

var main: Node


static func atributos(d: Dictionary) -> String:
	var l := []
	for k in d:
		if not ATR.has(k) or absf(float(d[k])) < 0.0001:
			continue
		var v := float(d[k]) * (-1.0 if k == "red" else 1.0)
		var pct: bool = ATR[k][1]
		var n := snappedf(v * (100.0 if pct else 1.0), 0.1)
		var txt := ("%+d" % int(n)) if is_equal_approx(n, roundf(n)) else ("%+.1f" % n).replace(".", ",")
		l.append("%s%s %s" % [txt, "%" if pct else "", ATR[k][0]])
	return ", ".join(l)


func marcas_txt(id: String) -> String:
	return ", ".join(Catalogo.monstro(id)["marcas"].map(func(m): return Catalogo.NOME_MARCA[m]))


func _nome(id: String) -> String:
	return String(Catalogo.monstro(id)["nome"])


# ---------------------------------------------------------------- encontrada

func oferecer(id: String, depois: Callable) -> void:
	var f = main.ficha
	var e: Dictionary = Catalogo.essencia(id)
	var txt := "Rank %d  ·  Marca: %s\n\n%s\n\nPASSIVA  %s: %s\n%s" % [int(e["rank"]), marcas_txt(id), e["atributos_desc"], e["passiva"]["nome"], e["passiva"]["desc"], e["sistema"]["desc"]]
	var ops := []
	var pode: bool = f.pode_absorver(id)
	for cor in Catalogo.CORES:
		var a: Dictionary = e["ativas"][cor]
		ops.append(["%s  %s: %s" % [NOME_COR[cor], a["nome"], a["desc"]], _absorver.bind(id, cor, depois), pode])
	if f.tem(id):
		txt += "\n\nVocê já carrega esta essência."
	elif not pode:
		txt += "\n\nSeu corpo não aguenta mais nenhuma (%d de %d). Solte uma na Capela do Esquecimento, ou viva mais." % [f.essencias.size(), f.espacos()]
	else:
		txt += "\n\nA cor decide o poder que você vai usar em luta. Espaços: %d de %d." % [f.essencias.size(), f.espacos()]
	if int(e["rank"]) <= 6:
		txt += "\nÉ rara: vão comentar."
	ops.append(["Deixar para trás", depois])
	main.som.tocar("essencia")
	main.open_menu(String(e["nome"]).to_upper(), txt, ops)


func _absorver(id: String, cor: String, depois: Callable) -> void:
	main.ficha.absorver(id, cor)
	main.player.recalc()
	main.som.tocar("essencia", 1.0, 0.8)
	main.ring_fx(main.player.global_position, 130.0, {"rubra": Color("ff5a4a"), "azul": Color("5aa0ff"), "verde": Color("6ae07a")}[cor])
	main.show_message("Absorveu: " + _nome(id))
	if int(Catalogo.essencia(id)["rank"]) <= 6:
		main.add_suspicion(8.0, "essência rara")
	depois.call()


# ---------------------------------------------------------------- no corpo

## mexer: no acampamento, na cama ou com seu povo dá para alimentar, escolher e ligar apostas.
func abrir(voltar: Callable, mexer: bool) -> void:
	var f = main.ficha
	var txt := "Espaços: %d de %d.  Pedras: %d\n" % [f.essencias.size(), f.espacos(), main.player.stones]
	var ms: Dictionary = f.marcas()
	for m in ms:
		var n := int(ms[m])
		txt += "\n%s %d/3" % [Catalogo.NOME_MARCA[m], mini(n, 3)]
		for i in 2:
			txt += "   %s %d: %s" % ["●" if n >= i + 2 else "○", i + 2, Catalogo.EFEITO_MARCA[m][i]]
	for id in f.residuos:
		txt += "\nFicou no corpo de %s: %s" % [_nome(id), atributos(f.residuos[id])]
	if f.essencias.is_empty():
		txt += "\nSeu corpo ainda não carrega nenhuma essência."
	txt += "\n\nEm luta: as três primeiras da lista, nas teclas 1, 2 e 3."
	var ops := []
	for i in f.essencias.size():
		var e: Dictionary = f.essencias[i]
		var tag := "[%d] " % (i + 1) if i < 3 else "[-] "
		ops.append([tag + "%s, %s%s" % [_nome(e["id"]), e["cor"], "  nível %d" % int(e["nivel"]) if int(e["nivel"]) > 1 else ""], ver.bind(i, voltar, mexer)])
	ops.append(["Voltar", voltar])
	main.open_menu("ESSÊNCIAS NO CORPO", txt, ops)


func ver(i: int, voltar: Callable, mexer: bool) -> void:
	var f = main.ficha
	var e: Dictionary = f.essencias[i]
	var d: Dictionary = Catalogo.essencia(e["id"])
	var a: Dictionary = d["ativas"][e["cor"]]
	var s: Dictionary = d["sistema"]
	var txt := "Marca: %s\n%s\n\nPASSIVA  %s: %s\nPODER  %s: %s\n\n%s" % [marcas_txt(e["id"]), d["atributos_desc"], d["passiva"]["nome"], d["passiva"]["desc"], a["nome"], a["desc"], s["desc"]]
	var ops := []
	var de_novo := ver.bind(i, voltar, mexer)
	match String(s["t"]):
		"alimentar":
			var custo: int = f.custo_alimentar(i)
			txt += "\n\nNível %d. Já ganhou: %s." % [int(e["nivel"]), atributos(e["ganhos"]) if not e["ganhos"].is_empty() else "nada"]
			var resto := atributos(f.previa_residuo(i))
			if float(s.get("residuo", 0.0)) > 0.0:
				txt += "\nSe remover agora, fica no corpo: %s." % (resto if resto != "" else "nada")
			for par in [["vida", "vida"], ["dano", "dano"], ["folego", "fôlego"]]:
				ops.append(["Dar %d pedras: mais %s" % [custo, par[1]], _alimentar.bind(i, par[0], de_novo), mexer and custo > 0 and main.player.stones >= custo])
		"escolha":
			for op in ["a", "b", "c"]:
				if s.has(op):
					ops.append([("● " if e["opcao"] == op else "○ ") + atributos({s[op][0]: s[op][1]}), _mudar.bind(i, "opcao", op, de_novo), mexer])
		"aposta":
			ops.append(["Desligar a aposta" if e["aposta"] else "Ligar a aposta", _mudar.bind(i, "aposta", not e["aposta"], de_novo), mexer])
		"contador":
			txt += "\nContagem: %d." % int(e["cont"])
	if i > 0:
		ops.append(["Passar para cima na lista", _subir.bind(i, voltar, mexer), mexer])
	if not mexer:
		txt += "\n\n(Mudar algo aqui pede calma: no acampamento, na Hospedaria ou com seu povo.)"
	ops.append(["Voltar à lista", abrir.bind(voltar, mexer)])
	main.open_menu(String(d["nome"]).to_upper(), txt, ops)


func _alimentar(i: int, atr: String, depois: Callable) -> void:
	var custo: int = main.ficha.custo_alimentar(i)
	if main.player.stones < custo or not main.ficha.alimentar(i, atr):
		return
	main.player.stones -= custo
	main.player.recalc()
	main.som.tocar("essencia")
	main.salvar()
	depois.call()


func _mudar(i: int, chave: String, v, depois: Callable) -> void:
	main.ficha.essencias[i][chave] = v
	main.player.recalc()
	main.salvar()
	depois.call()


func _subir(i: int, voltar: Callable, mexer: bool) -> void:
	var l: Array = main.ficha.essencias
	var e = l[i]
	l.remove_at(i)
	l.insert(i - 1, e)
	main.salvar()
	abrir(voltar, mexer)


## Capela do Esquecimento.
func capela(voltar: Callable) -> void:
	var f = main.ficha
	var preco: int = f.preco_remover()
	var ops := []
	for i in f.essencias.size():
		var resto := atributos(f.previa_residuo(i))
		ops.append(["Apagar %s (%d pedras)%s" % [_nome(f.essencias[i]["id"]), preco, "  fica no corpo: " + resto if resto != "" else ""], _apagar.bind(i, preco, voltar), main.player.stones >= preco])
	ops.append(["Voltar", voltar])
	main.open_menu("CAPELA DO ESQUECIMENTO", "Aqui as essências são apagadas do corpo. O preço sobe a cada vez, até 300.\nAs que comeram pedras deixam uma parte da força para trás, para sempre.\n\nPedras: %d" % main.player.stones, ops)


func _apagar(i: int, preco: int, voltar: Callable) -> void:
	main.player.stones -= preco
	main.ficha.remover(i)
	main.player.recalc()
	main.salvar()
	capela(voltar)


# ---------------------------------------------------------------- bestiário

func bestiario(voltar: Callable, pagina := 0) -> void:
	var l: Array = Catalogo.lista()
	var vistos := 0
	var vencidos := 0
	for m in l:
		if main.saber.conhece(m["id"]):
			vistos += 1
			if int(main.saber.ficha(m["id"])["vencido"]) > 0:
				vencidos += 1
	var paginas := int(ceil(l.size() / float(POR_PAGINA)))
	var ops := []
	for i in range(pagina * POR_PAGINA, mini(l.size(), (pagina + 1) * POR_PAGINA)):
		var m: Dictionary = l[i]
		var sabe: bool = main.saber.conhece(m["id"])
		var venceu: bool = sabe and int(main.saber.ficha(m["id"])["vencido"]) > 0
		ops.append(["Andar %d  ·  %s%s" % [int(m["andar"]), m["nome"] if sabe else "? ? ?", "  (vencido)" if venceu else ""], criatura.bind(m["id"], voltar, pagina), sabe])
	ops.append(["Página seguinte", bestiario.bind(voltar, pagina + 1), pagina < paginas - 1])
	ops.append(["Página anterior", bestiario.bind(voltar, pagina - 1), pagina > 0])
	ops.append(["Voltar", voltar])
	main.open_menu("BESTIÁRIO", "O que você aprendeu continua com você, mesmo depois de morrer.\nVistos: %d de %d  ·  Vencidos: %d  ·  Página %d de %d" % [vistos, l.size(), vencidos, pagina + 1, paginas], ops)


func criatura(id: String, voltar: Callable, pagina: int) -> void:
	var m: Dictionary = Catalogo.monstro(id)
	var f: Dictionary = main.saber.ficha(id)
	var venceu := int(f["vencido"]) > 0
	var txt := "Andar %d%s  ·  Encontros: %d  ·  Vitórias: %d  ·  Te matou: %d%s\n\n" % [int(m["andar"]), "  ·  GUARDIÃO" if m["guardiao"] else "", int(f["vistas"]), int(f["vencido"]), int(f["mortes"]), "\n(vencido com ajudas)" if f["ajuda"] else ""]
	txt += "%s\n" % (m["dica"] if venceu or int(f["mortes"]) > 0 else "Você ainda não entendeu o truque dele.")
	txt += "\nGOLPES VISTOS"
	for a in m["ataques"]:
		if f["golpes"].has(a["nome"]) or f["golpes"].has(a["id"]):
			txt += "\n%s. %s" % [a["nome"], COMO.get(a["forma"]["t"], "")]
	txt += "\n\nPARTES"
	for p in m["partes"]:
		txt += "\n%s, essência %s%s" % [p["nome"], p["cor"], "  (ponto fraco)" if p["fraca"] and venceu else ""]
	if venceu:
		var e: Dictionary = m["essencia"]
		txt += "\n\nESSÊNCIA (%s): %s\n%s: %s" % [marcas_txt(id), e["atributos_desc"], e["passiva"]["nome"], e["passiva"]["desc"]]
		for cor in Catalogo.CORES:
			txt += "\n%s. %s: %s" % [cor.capitalize(), e["ativas"][cor]["nome"], e["ativas"][cor]["desc"]]
	main.open_menu(String(m["nome"]).to_upper(), txt, [["Voltar ao bestiário", bestiario.bind(voltar, pagina)]])

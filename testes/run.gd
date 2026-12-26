extends SceneTree
## Testes sem tela:  godot --headless --path . -s res://testes/run.gd  [-- --lutas]

const Catalogo := preload("res://nucleo/catalogo.gd")
const Ficha := preload("res://nucleo/ficha.gd")
const Combate := preload("res://nucleo/combate.gd")
const Formas := preload("res://nucleo/formas.gd")
const Robo := preload("res://nucleo/robo.gd")
const Armas := preload("res://nucleo/armas.gd")

var ok := 0
var parte := -1
var partes := 1
var falhas: Array = []


func _init() -> void:
	# "--parte 2/4" roda só um quarto das lutas; "--parte 0/4" roda só as regras
	var args := OS.get_cmdline_user_args()
	var i := args.find("--parte")
	if i >= 0:
		var x := args[i + 1].split("/")
		parte = int(x[0])
		partes = int(x[1])
	if parte <= 0:
		_catalogo()
		_formas()
		_ficha()
		_heroi()
		_touro()
		_todas_as_essencias()
	if parte != 0:
		_lutas(args.has("--lutas"))
	for f in falhas:
		printerr("FALHOU: ", f)
	print("%d verificações certas, %d falhas" % [ok, falhas.size()])
	quit(1 if falhas.size() > 0 else 0)


func ve(cond: bool, nome: String) -> void:
	if cond:
		ok += 1
	else:
		falhas.append(nome)


func nova(id: String, ficha = null, raca := "barbaro", andar := 1, semente := 7) -> RefCounted:
	var c := Combate.new()
	c.iniciar(Catalogo.monstro(id), andar, {"raca": raca, "atributos": {"vel_base": 230.0}}, ficha, semente)
	return c


func cmd(d := {}) -> Dictionary:
	var x: Dictionary = Combate.COMANDO_VAZIO.duplicate()
	x.merge(d, true)
	return x


func _catalogo() -> void:
	var l := Catalogo.lista()
	ve(l.size() == 66, "catálogo tem 66 monstros")
	for a in range(1, 11):
		ve(Catalogo.do_andar(a).size() >= 2, "andar %d tem pelo menos 2 monstros" % a)
	for m in l:
		var fase1: Array = m["ataques"].filter(func(x): return int(x["fase"]) == 1)
		ve(fase1.size() >= 2, m["id"] + " tem 2 golpes na fase 1")
		ve(m["ataques"].any(func(x): return int(x["fase"]) == 1 and float(x["dist_min"]) < 80.0), m["id"] + " tem golpe de perto")
		for x in m["ataques"]:
			ve(float(x["preparo"]) >= 0.45, "%s/%s avisa com 0,45 s ou mais" % [m["id"], x["nome"]])
			ve(float(x["dano"]) <= 70.0, "%s/%s não passa de 70 de dano" % [m["id"], x["nome"]])
		ve(m["partes"].filter(func(p): return p["fraca"]).size() == 1, m["id"] + " tem um ponto fraco")


func _formas() -> void:
	var cone := {"t": "cone", "raio": 100, "graus": 90}
	ve(Formas.pega(cone, Vector2.ZERO, Vector2.RIGHT, Vector2(80, 0), 10), "cone pega na frente")
	ve(not Formas.pega(cone, Vector2.ZERO, Vector2.RIGHT, Vector2(-80, 0), 10), "cone não pega atrás")
	var anel := {"t": "anel", "ri": 95, "re": 270}
	ve(not Formas.pega(anel, Vector2.ZERO, Vector2.RIGHT, Vector2(40, 0), 16), "centro do anel é seguro")
	ve(Formas.pega(anel, Vector2.ZERO, Vector2.RIGHT, Vector2(150, 0), 16), "faixa do anel pega")


func _ficha() -> void:
	var f := Ficha.new()
	ve(f.espacos() == 1, "começa com 1 espaço")
	f.ganhar_vivencia(180)
	ve(f.nivel == 3 and f.espacos() == 2, "180 de Vivência dá nível 3 e 2 espaços")
	ve(f.absorver("roi_pedra", "rubra"), "absorve o Rói-Pedra")
	ve(not f.absorver("roi_pedra", "azul"), "não repete a mesma essência")
	ve(f.absorver("touro_cinza", "azul"), "absorve a segunda")
	ve(not f.absorver("sineira", "azul"), "sem espaço, recusa")
	for i in 9:
		ve(f.alimentar(0, "vida"), "alimenta %d" % i)
	ve(f.custo_alimentar(0) == 0 and int(f.essencias[0]["nivel"]) == 10, "para no nível 10")
	ve(is_equal_approx(f.essencias[0]["ganhos"]["vida"], 36.0), "9 níveis dão +36 de vida")
	f.remover(0)
	ve(is_equal_approx(f.residuos["roi_pedra"]["vida"], 9.0), "fica 25% ao remover")
	f.absorver("roi_pedra", "rubra")
	f.alimentar(f.achar("roi_pedra"), "vida")
	f.remover(f.achar("roi_pedra"))
	ve(is_equal_approx(f.residuos["roi_pedra"]["vida"], 9.0), "o resto guarda o maior, não soma")
	var g := Ficha.new()
	g.carregar(JSON.parse_string(JSON.stringify(f.salvar())))
	ve(g.nivel == f.nivel and g.essencias.size() == f.essencias.size() and is_equal_approx(g.atributos().get("vida", 0.0), f.atributos().get("vida", 0.0)), "salvar e carregar mantém a ficha")


func _heroi() -> void:
	var c := nova("touro_cinza")
	c.m.estado = "atordoado"
	c.m.atordoa = 99.0
	c.m.pos = c.h.pos + Vector2(80, 0)
	var antes: float = c.m.vida
	c.passo(cmd({"leve": true, "mira": Vector2.RIGHT}))
	ve(is_equal_approx(c.h.folego, 85.0), "golpe leve gasta 15 de fôlego")
	for i in 60:
		c.passo(cmd({"mira": Vector2.RIGHT}))
	ve(c.m.vida < antes, "golpe leve fere")
	var dif_leve: float = antes - c.m.vida
	antes = c.m.vida
	c.passo(cmd({"leve": true, "segurar": true, "mira": Vector2.RIGHT}))
	for i in 90:
		c.passo(cmd({"segurar": true, "mira": Vector2.RIGHT}))
	ve(antes - c.m.vida > dif_leve * 1.4, "segurar vira golpe pesado")
	c = nova("touro_cinza")
	c.passo(cmd({"esquiva": true, "mover": Vector2.UP}))
	for i in 8:
		c.passo(cmd())
	var vida: float = c.h.vida
	c.ferir_heroi(30.0, {"nome": "x"})
	ve(c.h.vida == vida and c.h.perfeita, "esquiva perfeita não toma dano")
	for i in 60:
		c.passo(cmd())
	c.ferir_heroi(30.0, {"nome": "x"})
	ve(is_equal_approx(vida - c.h.vida, 30.0), "sem esquiva toma o dano cheio")
	c.ferir_heroi(30.0, {"nome": "x"})
	ve(is_equal_approx(vida - c.h.vida, 30.0), "não apanha duas vezes seguidas")
	for r in Armas.ARMAS:
		c = nova("touro_cinza", null, r)
		c.h.res = 100.0
		c.passo(cmd({"ativa": 10, "mira": Vector2.RIGHT}))
		c.h.res = 100.0
		for i in 40:
			c.passo(cmd())
		c.h.res = 100.0
		c.passo(cmd({"ativa": 11, "mira": Vector2.RIGHT}))
		ve(c.h.res < 100.0, "habilidades de " + r)


func _touro() -> void:
	var c := nova("touro_cinza")
	var r1: Dictionary = c.m.filtrar(100.0, 0.0, "leve", c.h.pos)
	ve(is_equal_approx(r1["dano"], 15.0) or is_equal_approx(r1["dano"], 30.0), "a pele segura 70%")
	c.m.estado = "andar"
	c.m.pos = c.pocas[0]["pos"]
	c.m.passo(1.0 / 60.0)
	r1 = c.m.filtrar(100.0, 0.0, "leve", c.h.pos)
	ve(is_equal_approx(r1["dano"], 100.0), "na água a pele amolece")
	c = nova("touro_cinza")
	c.m.golpe = Catalogo.monstro("touro_cinza")["ataques"][1]
	c.m.pos = c.pilares[1]["pos"] + Vector2(-150, 0)
	c.m.dir = Vector2.RIGHT
	c.m.origem = c.m.pos
	c.m._ir("ativo")
	for i in 40:
		c.m.passo(1.0 / 60.0)
	ve(not c.pilares[1]["vivo"] and c.m.estado == "atordoado", "investida no pilar quebra o pilar e atordoa")


## Toda essência, em todas as cores, precisa funcionar numa luta sem erro.
func _todas_as_essencias() -> void:
	for mm in Catalogo.lista():
		for cor in Catalogo.CORES:
			var f := Ficha.new()
			f.absorver(mm["id"], cor)
			var c := nova("roi_pedra", f)
			c.m.estado = "andar"
			c.m.pos = c.h.pos + Vector2(90, 0)
			c.h.vida = 50.0
			c.passo(cmd({"ativa": 0, "mira": Vector2.RIGHT}))
			ve(c.poderes.lista[0]["rec"] > 0.0 or mm["id"] == "maestro_mudo", "%s %s é usada" % [mm["id"], cor])
			for i in 30:
				c.passo(cmd({"leve": i % 20 == 0, "mira": Vector2.RIGHT}))
			ve(is_finite(c.h.vida) and is_finite(c.m.vida), "%s %s mantém números válidos" % [mm["id"], cor])


func _lutas(detalhe: bool) -> void:
	var venceu_total := 0
	var idx := 0
	for mm in Catalogo.lista() + [Catalogo.CACADOR]:
		idx += 1
		if parte > 0 and idx % partes != parte - 1:
			continue
		var andar := maxi(1, int(mm["andar"]))
		var vit := 0
		var tempo := 0.0
		var golpes := 0
		var n := 4 if detalhe else 1
		for s in n:
			var f := Ficha.new()
			f.ganhar_vivencia([0, 80, 180, 300, 440, 600, 780, 990, 1230, 1500][andar - 1])
			var at := {"vel_base": 230.0, "dano": 3.0 * (andar - 1), "dano_pct": 0.05 * (andar - 1), "red": minf(0.3, 0.03 * (andar - 1))}
			var c := Combate.new()
			c.iniciar(mm, andar, {"raca": "barbaro", "atributos": at, "vida_max": 100.0 + 8.0 * (andar - 1), "folego_max": 100.0 + 3.0 * (andar - 1)}, f, 100 + s)
			var robo := Robo.new()
			robo.habil = 0.9
			while c.fim == "" and c.tempo < 240.0:
				c.passo(robo.comando(c))
				c.eventos.clear()
			ve(is_finite(c.h.pos.x) and is_finite(c.m.pos.x) and c.sala.grow(5).has_point(c.m.pos), mm["id"] + " fica dentro da sala")
			ve(c.dano_causado > 0.0, mm["id"] + " pode ser ferido")
			vit += 1 if c.fim == "venceu" else 0
			tempo += c.tempo
			golpes += c.golpes_sofridos
		venceu_total += vit
		if detalhe:
			print("%-24s andar %2d  vitórias %d/%d  tempo %3.0fs  golpes sofridos %.1f" % [mm["id"], andar, vit, n, tempo / n, float(golpes) / n])
	print("robô venceu ", venceu_total)

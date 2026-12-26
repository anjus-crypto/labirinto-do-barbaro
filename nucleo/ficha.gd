extends RefCounted
## A ficha da partida: nível, Vivência, essências absorvidas (com o sistema próprio de cada uma),
## restos deixados no corpo, frascos e registro de monstros vencidos.

const Catalogo := preload("res://nucleo/catalogo.gd")

## Vivência total para chegar aos níveis 2 a 10.
const NIVEIS := [80, 180, 300, 440, 600, 780, 990, 1230, 1500]
const NIVEL_ESPACO := [1, 3, 5, 7, 9]
const NIVEL_MAX := 10
const FRASCOS := 3
const PRECO_REMOVER := [100, 200, 300]

var nivel := 1
var vivencia := 0
var essencias: Array = []      # [{id, cor, nivel, ganhos, opcao, aposta, cont, golpes}]
var residuos := {}             # id -> {atributo: valor}
var vitorias := {}             # id -> quantas vezes venceu
var sem_essencia := 0          # vitórias seguidas sem essência
var removidas := 0
var frascos_max := FRASCOS
var frascos := FRASCOS
var andares := 0
var teimosia_usada := false


func espacos() -> int:
	var n := 0
	for v in NIVEL_ESPACO:
		if nivel >= v:
			n += 1
	return n


func proximo_nivel() -> int:
	return NIVEIS[nivel - 1] if nivel < NIVEL_MAX else 0


## Soma Vivência e devolve quantos níveis subiu.
func ganhar_vivencia(v: int) -> int:
	vivencia += maxi(0, v)
	var antes := nivel
	while nivel < NIVEL_MAX and vivencia >= NIVEIS[nivel - 1]:
		nivel += 1
	return nivel - antes


func tem(id: String) -> bool:
	return achar(id) >= 0


func achar(id: String) -> int:
	for i in essencias.size():
		if essencias[i]["id"] == id:
			return i
	return -1


func pode_absorver(id: String) -> bool:
	return not tem(id) and essencias.size() < espacos() and not Catalogo.essencia(id).is_empty()


func absorver(id: String, cor: String) -> bool:
	if not pode_absorver(id) or not cor in Catalogo.CORES:
		return false
	essencias.append({"id": id, "cor": cor, "nivel": 1, "ganhos": {}, "opcao": "a", "aposta": false, "cont": 0, "golpes": 0})
	return true


func preco_remover() -> int:
	return PRECO_REMOVER[mini(removidas, PRECO_REMOVER.size() - 1)]


## Tira a essência. As que evoluem deixam uma parte do que ganharam, para sempre.
## O resto guardado é o maior já alcançado, não soma a cada vez.
func remover(i: int) -> Dictionary:
	if i < 0 or i >= essencias.size():
		return {}
	var e: Dictionary = essencias[i]
	var resto := previa_residuo(i)
	for k in resto:
		var velho: Dictionary = residuos.get(e["id"], {})
		velho[k] = maxf(float(velho.get(k, 0.0)), float(resto[k]))
		residuos[e["id"]] = velho
	essencias.remove_at(i)
	removidas += 1
	return resto


func previa_residuo(i: int) -> Dictionary:
	var e: Dictionary = essencias[i]
	var s: Dictionary = Catalogo.essencia(e["id"])["sistema"]
	var out := {}
	var frac: float = float(s.get("residuo", 0.0))
	if frac > 0.0:
		for k in e["ganhos"]:
			out[k] = float(e["ganhos"][k]) * frac
	return out


func custo_alimentar(i: int) -> int:
	var s: Dictionary = Catalogo.essencia(essencias[i]["id"])["sistema"]
	if s["t"] != "alimentar" or int(essencias[i]["nivel"]) >= int(s["max"]):
		return 0
	return int(s["custo"]) * int(essencias[i]["nivel"])


func alimentar(i: int, atributo: String) -> bool:
	if custo_alimentar(i) <= 0 or not atributo in ["vida", "dano", "folego"]:
		return false
	var s: Dictionary = Catalogo.essencia(essencias[i]["id"])["sistema"]
	var g: Dictionary = essencias[i]["ganhos"]
	# +4 de vida ou fôlego; dano rende menos por ponto
	var v: float = float(s["ganho"]) * (0.5 if atributo == "dano" else 1.0)
	g[atributo] = float(g.get(atributo, 0.0)) + v
	essencias[i]["nivel"] = int(essencias[i]["nivel"]) + 1
	return true


func marcas() -> Dictionary:
	var out := {}
	for e in essencias:
		for m in Catalogo.monstro(e["id"])["marcas"]:
			out[m] = int(out.get(m, 0)) + 1
	return out


func marca(m: String) -> int:
	return int(marcas().get(m, 0))


## Um acontecimento conta para as essências do tipo CONTADOR.
func contar(ev: String, n := 1) -> void:
	for e in essencias:
		var s: Dictionary = Catalogo.essencia(e["id"])["sistema"]
		if s["t"] == "contador" and s["ev"] == ev:
			e["cont"] = int(e["cont"]) + n


func sofreu_golpe() -> void:
	for e in essencias:
		e["golpes"] = int(e["golpes"]) + 1
	contar("golpe_sofrido")


## No acampamento o DESGASTE volta ao normal.
func descansar() -> void:
	for e in essencias:
		e["golpes"] = 0


## Soma dos atributos permanentes de todas as essências, restos e marcas.
func atributos() -> Dictionary:
	var t := {}
	for id in residuos:
		_somar(t, residuos[id])
	var ms := marcas()
	for e in essencias:
		var d: Dictionary = Catalogo.essencia(e["id"])
		_somar(t, d["atributos"])
		_somar(t, e["ganhos"])
		var p: Dictionary = d["passiva"]
		if p["t"] == "stat":
			for k in p:
				if not k in ["t", "nome", "desc"]:
					_mais(t, k, p[k])
		elif p["t"] == "especie":
			_mais(t, "dano", minf(float(p["max"]), float(p["v"]) * vitorias.size()))
		var s: Dictionary = d["sistema"]
		match s["t"]:
			"contador":
				var vezes := mini(int(s["max"]), int(int(e["cont"]) / maxi(1, int(s["cada"]))))
				_mais(t, s["stat"], float(s["v"]) * vezes)
			"escolha":
				var op: Array = s[e["opcao"]]
				_mais(t, op[0], op[1])
			"aposta":
				if e["aposta"]:
					_mais(t, "dano_pct", s["dano"])
					_mais(t, "red", -float(s["sofre"]))
			"desgaste":
				var gasto := float(e["golpes"]) / float(s["usos"])
				_mais(t, s["stat"], maxf(0.0, float(s["v"]) * (1.0 - gasto)))
			"vinculo":
				if int(ms.get(s["marca"], 0)) >= (2 if Catalogo.monstro(e["id"])["marcas"].has(s["marca"]) else 1):
					_mais(t, s["stat"], s["v"])
	if int(ms.get("sangue", 0)) >= 2:
		_mais(t, "roubo", 0.03)
	if int(ms.get("pedra", 0)) >= 2:
		_mais(t, "post", 0.15)
	return t


func _somar(t: Dictionary, d: Dictionary) -> void:
	for k in d:
		_mais(t, k, d[k])


func _mais(t: Dictionary, k: String, v) -> void:
	t[k] = float(t.get(k, 0.0)) + float(v)


## Quanto vale uma vitória. Devolve {vivencia, essencia}.
func registrar_vitoria(id: String, sem_dano: bool, sorte: float, repetido := false) -> Dictionary:
	var m: Dictionary = Catalogo.monstro(id)
	var nova := not vitorias.has(id)
	vitorias[id] = int(vitorias.get(id, 0)) + 1
	var v := 20
	if nova:
		v = 150 if m["guardiao"] else 100
	elif not repetido:
		v = 60
	if sem_dano:
		v += 50
	if nova:
		contar("especie")
	if m["num"] == 0:
		return {"vivencia": v, "essencia": false}
	var chance := 1.0 if (m["guardiao"] or sem_dano) else 0.35 + 0.20 * sem_essencia
	var caiu := sorte < chance
	sem_essencia = 0 if caiu else sem_essencia + 1
	return {"vivencia": v, "essencia": caiu}


func salvar() -> Dictionary:
	return {"nivel": nivel, "vivencia": vivencia, "essencias": essencias.duplicate(true), "residuos": residuos.duplicate(true),
		"vitorias": vitorias.duplicate(), "sem_essencia": sem_essencia, "removidas": removidas, "frascos_max": frascos_max,
		"frascos": frascos, "andares": andares}


func carregar(d: Dictionary) -> void:
	nivel = clampi(int(d.get("nivel", 1)), 1, NIVEL_MAX)
	vivencia = int(d.get("vivencia", 0))
	essencias = []
	for e in d.get("essencias", []):
		if not Catalogo.essencia(e["id"]).is_empty():
			essencias.append(e)
	residuos = d.get("residuos", {})
	vitorias = d.get("vitorias", {})
	sem_essencia = int(d.get("sem_essencia", 0))
	removidas = int(d.get("removidas", 0))
	frascos_max = int(d.get("frascos_max", FRASCOS))
	frascos = int(d.get("frascos", FRASCOS))
	andares = int(d.get("andares", 0))

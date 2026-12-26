extends RefCounted
## O que as essências fazem durante a luta: passivas, ativas, sistemas próprios e marcas.

const Catalogo := preload("res://nucleo/catalogo.gd")

var c: RefCounted          # combate
var ficha: RefCounted
var lista: Array = []      # [{id, cor, dados, pas, sis, ativa, rec, trancada, estado...}]
var ms := {}               # marcas somadas
var prox_pct := 0.0        # bônus guardado para o próximo golpe
var prox_post := 0.0
var prox_crit := 0.0
var saiu_do_escuro := false
var ultima_ativa := -1
var usos_ativa := 0
var reflexo_t := 0.0
var primeiro := false
var acum_dano := 0.0
var atraso: Array = []     # [{t, v}]
var pulso_t := 0.0
var gratis := false
var pausou := 0.0         # quanto tempo passou sem atacar antes deste golpe


func iniciar(combate: RefCounted, f) -> void:
	c = combate
	ficha = f
	if ficha == null:
		return
	ms = ficha.marcas()
	for e in ficha.essencias:
		var d: Dictionary = Catalogo.essencia(e["id"])
		lista.append({"id": e["id"], "cor": e["cor"], "pas": d["passiva"], "sis": d["sistema"], "ativa": d["ativas"][e["cor"]], "rec": 0.0, "trancada": 0.0,
			"n": 0.0, "pilha": 0, "t": 0.0, "lado": 0, "guardado": 0.0})


func marca(m: String) -> int:
	return int(ms.get(m, 0))


func _pas(t: String) -> Dictionary:
	for e in lista:
		if e["pas"]["t"] == t:
			return e["pas"]
	return {}


# ---------------------------------------------------------------- tempo

func passo(dt: float) -> void:
	reflexo_t -= dt
	for e in lista:
		e["rec"] = maxf(0.0, e["rec"] - dt)
		e["trancada"] = maxf(0.0, e["trancada"] - dt)
		e["t"] += dt
		var p: Dictionary = e["pas"]
		var s: Dictionary = e["sis"]
		if s["t"] == "estacoes" and e["t"] >= float(s["s"]):
			e["t"] = 0.0
			e["lado"] = 1 - e["lado"]
		elif p["t"] in ["estado", "aliado"] and s["t"] != "estacoes" and e["t"] >= float(p["s"]):
			e["t"] = 0.0
			e["lado"] = 1 - e["lado"]
			if p["t"] == "aliado":
				c.ferir_monstro(float(p["d"]), 4.0, {"tipo": "aliado", "de": c.h.pos})
		if s["t"] == "carga" and s["ev"] == "parado" and c.h.parado_t > 0.0:
			e["n"] += dt
			_ver_carga(e)
	var pp := _pas("pulso")
	if not pp.is_empty():
		pulso_t += dt
		if pulso_t >= float(pp["s"]):
			pulso_t = 0.0
			gratis = true
	var pe := _pas("parado_escudo")
	if not pe.is_empty() and c.h.parado_t >= float(pe["s"]) and _pronto("parado_escudo", float(pe["cd"])):
		c.h.escudo = maxf(c.h.escudo, float(pe["v"]))
		c.h.escudo_t = 6.0
	for a in atraso.duplicate():
		a["t"] -= dt
		if a["t"] <= 0.0:
			atraso.erase(a)
			c._perder_vida(a["v"])
	if c.h.buff_t > 0.0 and c.h.buff.has("aura"):
		acum_dano += dt
		if acum_dano >= 0.5:
			acum_dano = 0.0
			if c.m.pos.distance_to(c.h.pos) < 130.0 + c.m.raio:
				c.ferir_monstro(float(c.h.buff["aura"]) * 0.5, 2.0, {"tipo": "sistema", "de": c.h.pos})


var _prontos := {}

func _pronto(k: String, cd: float) -> bool:
	if c.tempo < float(_prontos.get(k, 0.0)):
		return false
	_prontos[k] = c.tempo + cd
	return true


func regen() -> float:
	var v := 0.0
	for e in lista:
		if e["pas"]["t"] == "parado_regen" and c.h.parado_t >= float(e["pas"]["s"]):
			v += float(e["pas"]["v"])
	return v + soma("regen")


## Bônus que mudam durante a luta (estações, ritmo, vida baixa...).
func soma(k: String) -> float:
	var v := 0.0
	for e in lista:
		var s: Dictionary = e["sis"]
		if s["t"] == "estacoes":
			var op: Array = s["b" if e["lado"] == 1 else "a"]
			if op[0] == k:
				v += float(op[1])
		if e["pas"]["t"] == "estado" and k == "red" and e["lado"] == 1:
			v += float(e["pas"]["red"])
	return v


# ---------------------------------------------------------------- ao bater

func bonus_dano(tipo: String, de: Vector2) -> float:
	var h = c.h
	var v := prox_pct + soma("dano_pct")
	prox_pct = 0.0
	for e in lista:
		var p: Dictionary = e["pas"]
		var s: Dictionary = e["sis"]
		match String(p["t"]):
			"costas":
				if c.m.lado(de) == "costas":
					v += float(p["v"])
			"vida_baixa":
				if h.vida < h.vida_max * float(p["lim"]):
					v += float(p["v"])
			"pausa":
				if pausou >= float(p["s"]):
					v += float(p["v"])
			"embalo":
				if h.correndo_t >= float(p["s"]):
					v += float(p["v"])
			"estado":
				if e["lado"] == 0:
					v += float(p["dano"])
		if s["t"] == "ritmo":
			v += float(s["v"]) * int(e["pilha"])
		if s["t"] == "divida" and tipo == "pesado" and e["guardado"] > 0.0:
			v += e["guardado"] / 45.0
			e["guardado"] = 0.0
	if marca("sangue") >= 3 and h.vida < h.vida_max * 0.3:
		v += 0.3
	return v


func bonus_critico() -> float:
	var v := prox_crit
	prox_crit = 0.0
	if marca("breu") >= 3 and saiu_do_escuro:
		v += 1.0
	saiu_do_escuro = false
	return v


func gastar_postura() -> float:
	var v := prox_post
	prox_post = 0.0
	return v


func ao_acertar(tipo: String, crit: bool, _dano: float) -> void:
	_evento("acerto")
	if crit:
		_evento("critico")
	var m = c.m
	for e in lista:
		var p: Dictionary = e["pas"]
		match String(p["t"]):
			"corroi":
				m.corroido = mini(int(p["max"]), m.corroido + 1)
			"status":
				if c.rng.randf() < float(p["ch"]):
					m.por_status(p["st"], 4.0)
			"crit_marca":
				if crit:
					m.por_status("marca", 6.0)
			"pavio":
				if tipo == "pesado" and m.status.has("queima"):
					m.status.erase("queima")
					c.ferir_monstro(float(p["v"]), 10.0, {"tipo": "sistema", "de": c.h.pos})
					c.ev("onda", {"pos": m.pos, "raio": 90.0})
			"executa":
				if not m.guardiao and m.vida > 0.0 and m.vida < m.vida_max * float(p["v"]):
					m.vida = 0.0
	if tipo == "pesado" and marca("brasa") >= 2:
		m.por_status("queima", 4.0)
	if tipo != "ativa" and marca("geada") >= 2:
		if marca("geada") >= 3 and m.status.has("lento") and _pronto("congela", 9.0):
			m.parar(1.5)
		m.por_status("lento", 3.0)


func ao_quebrar_postura() -> void:
	if marca("brasa") >= 3 and c.m.status.has("queima"):
		c.m.status.erase("queima")
		c.ferir_monstro(45.0, 0.0, {"tipo": "sistema", "de": c.h.pos})
		c.ev("onda", {"pos": c.m.pos, "raio": 130.0})


func ao_quebrar_parte() -> void:
	for e in lista:
		if e["pas"]["t"] == "cura_parte":
			c.curar(float(e["pas"]["v"]), true)
		elif e["pas"]["t"] == "atordoa_parte":
			c.m.parar(float(e["pas"]["s"]))


# ---------------------------------------------------------------- ao esquivar

func ao_esquivar() -> void:
	_evento("esquiva")
	saiu_do_escuro = true
	if marca("breu") >= 2:
		c.m.confundir(0.8)
	var p := _pas("crit_esquiva")
	if not p.is_empty():
		prox_crit = maxf(prox_crit, float(p["v"]))
	p = _pas("nuvem")
	if not p.is_empty() and _pronto("nuvem", 2.0):
		c.zonas.append({"pos": c.h.pos, "raio": 85.0, "t": 3.0, "dps": float(p["dps"]), "st": p["st"], "de": "h", "acum": 0.0})


func ao_esquiva_perfeita() -> void:
	_evento("esquiva_perfeita")
	var p := _pas("apos_esquiva")
	if not p.is_empty():
		prox_pct += float(p["v"])


# ---------------------------------------------------------------- ao apanhar

func fator_sofrido() -> float:
	var p := _pas("primeiro_dano")
	if not p.is_empty() and not primeiro:
		primeiro = true
		return 1.0 - float(p["v"])
	return 1.0


func ao_sofrer(d: float, perto: bool) -> float:
	if ficha != null:
		ficha.sofreu_golpe()
	_evento("golpe_sofrido")
	for e in lista:
		var p: Dictionary = e["pas"]
		var s: Dictionary = e["sis"]
		if s["t"] == "ritmo":
			e["pilha"] = 0
		elif s["t"] == "divida":
			e["guardado"] = minf(float(s["max"]), e["guardado"] + d * float(s["guarda"]))
		match String(p["t"]):
			"apos_dano":
				prox_pct = maxf(prox_pct, float(p["v"]))
			"casco_onda":
				e["n"] += d
				if e["n"] >= float(p["v"]):
					e["n"] = 0.0
					_area(float(p["dano"]))
			"atraso":
				var depois := d * float(p["v"])
				atraso.append({"t": 3.0, "v": depois})
				d -= depois
	var dev : float = (float(_pas("devolve").get("v", 0.0)) + c.attr("devolve")) if perto else 0.0
	if dev > 0.0:
		c.ferir_monstro(d * dev, 0.0, {"tipo": "sistema", "de": c.h.pos})
	return d


func ao_curar() -> void:
	atraso.clear()


func reflete() -> bool:
	var p := _pas("reflexo")
	if p.is_empty() or reflexo_t > 0.0:
		return false
	reflexo_t = float(p["cd"])
	return true


func imune(st: String) -> bool:
	for e in lista:
		if e["pas"]["t"] == "anti" and e["pas"]["st"] == st:
			return true
	return false


func firme() -> bool:
	return marca("pedra") >= 3 and c.h.parado_t > 0.4


func teimosia() -> bool:
	if _pas("teimosia").is_empty() or ficha == null or ficha.teimosia_usada:
		return false
	ficha.teimosia_usada = true
	return true


# ---------------------------------------------------------------- sistemas

func _evento(ev: String) -> void:
	for e in lista:
		var s: Dictionary = e["sis"]
		if s["t"] == "carga" and s["ev"] == ev:
			e["n"] += 1.0
			_ver_carga(e)
		elif s["t"] == "ritmo" and s["ev"] == ev:
			e["pilha"] = mini(int(s["max"]), int(e["pilha"]) + 1)


func _ver_carga(e: Dictionary) -> void:
	var s: Dictionary = e["sis"]
	if e["n"] < float(s["n"]):
		return
	e["n"] = 0.0
	var v := float(s["v"])
	match String(s["ef"]):
		"escudo":
			c.h.escudo = maxf(c.h.escudo, v)
			c.h.escudo_t = 6.0
		"area":
			_area(v)
		"cura":
			c.curar(v, true)
		"dano":
			prox_pct = maxf(prox_pct, v)
		"postura":
			prox_post = maxf(prox_post, v)
	c.ev("carga", {"pos": c.h.pos, "id": e["id"]})


func _area(v: float) -> void:
	c.ev("onda", {"pos": c.h.pos, "raio": 140.0})
	if c.m.alvo_valido() and c.m.pos.distance_to(c.h.pos) < 140.0 + c.m.raio:
		c.ferir_monstro(v, 10.0, {"tipo": "sistema", "de": c.h.pos})


# ---------------------------------------------------------------- ativas

## Só as três primeiras essências têm tecla. Devolve {} se não der para usar.
func tentar_usar(i: int) -> Dictionary:
	if i < 0 or i >= mini(3, lista.size()):
		return {}
	var e: Dictionary = lista[i]
	if e["rec"] > 0.0 or e["trancada"] > 0.0:
		return {}
	var d: Dictionary = e["ativa"]
	if not gratis:
		if c.h.folego <= 0.0:
			return {}
		c.h.folego = maxf(0.0, c.h.folego - float(d["custo"]))
		c.h.folego_t = 0.6
	gratis = false
	e["rec"] = float(d["rec"]) * clampf(1.0 + c.attr("rec") + soma("rec"), 0.6, 1.4)
	usos_ativa += 1
	var p := _pas("ativa_alterna")
	if not p.is_empty() and ultima_ativa != i:
		prox_pct += float(p["v"])
	ultima_ativa = i
	if marca("som") >= 3 and usos_ativa % 3 == 0:
		c.executar(d)
	# conta depois: o bônus de RITMO vale para a próxima
	_evento("ativa")
	return d


func recarregar() -> void:
	for e in lista:
		if e["ativa"]["t"] != "recarrega":
			e["rec"] = 0.0


## i < 0: escolhe uma ao acaso
func trancar(i: int, s: float) -> int:
	var n := mini(3, lista.size())
	if n == 0 or imune("sela"):
		return -1
	if i < 0:
		i = c.rng.randi() % n
	lista[i]["trancada"] = s
	c.ev("trancou", {"i": i})
	return i


func destrancar() -> void:
	for e in lista:
		e["trancada"] = 0.0

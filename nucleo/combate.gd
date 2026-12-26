extends RefCounted
## Uma luta: um herói contra um monstro numa sala fechada.
## Não conhece tela, teclado nem nós. Recebe comandos, avança em passos fixos e
## devolve o que aconteceu em `eventos`, para quem desenha e toca som.

const Formas := preload("res://nucleo/formas.gd")
const Armas := preload("res://nucleo/armas.gd")
const Monstro := preload("res://nucleo/monstro.gd")
const Poderes := preload("res://nucleo/poderes.gd")

const PASSO := 1.0 / 60.0
const RAIO_HEROI := 16.0
const ESQ_TOTAL := 0.45
const ESQ_INV := Vector2(0.05, 0.30)
const ESQ_VEL := 520.0
const FRASCO_T := 1.0
const FRASCO_CURA := 40.0
const FILA_T := 0.15
const COMANDO_VAZIO := {"mover": Vector2.ZERO, "mira": Vector2.ZERO, "leve": false, "segurar": false, "pesado": false, "esquiva": false, "ativa": -1, "frasco": false}

class Heroi:
	extends RefCounted
	var raca := "barbaro"
	var pos := Vector2.ZERO
	var dir := Vector2.RIGHT
	var vel := Vector2.ZERO
	var vida := 100.0
	var vida_max := 100.0
	var folego := 100.0
	var folego_max := 100.0
	var folego_t := 0.0
	var res := 0.0              # recurso da raça (fúria, mana...)
	var res_regen := 0.0
	var q_custo := 35.0
	var q_rec := 0.0
	var a := {}                 # atributos somados
	var estado := "livre"       # livre leve pesado esquiva frasco ativa dano morto
	var t := 0.0
	var fase := ""              # preparo ativo recup
	var golpe := {}
	var acertou := false
	var combo := 0
	var inv := 0.0
	var trava := 0.0
	var esq_dir := Vector2.RIGHT
	var perfeita := false
	var escudo := 0.0
	var escudo_t := 0.0
	var reduz_v := 0.0
	var reduz_t := 0.0
	var oculto_t := 0.0
	var buff := {}
	var buff_t := 0.0
	var status := {}            # nome -> segundos
	var frascos := 3
	var parado_t := 0.0
	var correndo_t := 0.0
	var sem_atacar_t := 0.0
	var corredor := 0.0
	var teimosia := true
	var coracoes := 0           # Coração do Dragão

var sala := Rect2(0, 0, 1200, 900)
var margem := 0.0               # quando a sala encolhe
var pilares: Array = []
var pocas: Array = []
var tochas: Array = []
var objetos: Array = []
var projeteis: Array = []
var zonas: Array = []
var atrasados: Array = []       # golpes com hora marcada (a marca aparece no chão)
var aliados: Array = []
var eventos: Array = []
var rng := RandomNumberGenerator.new()
var tempo := 0.0
var andar := 1
var h := Heroi.new()
var m: RefCounted
var poderes: RefCounted
var fim := ""                   # "" enquanto luta; depois "venceu" ou "morreu"
var ajuda := {"dano": 1.0, "vel": 1.0, "preparo": 1.0, "vida": 1.0, "janela": 0.0}
var toque_extra := 0.0
var treino := false
var golpes_sofridos := 0
var dano_causado := 0.0
var ultimo_golpe := ""
var fila := ""
var fila_t := 0.0
var ruido := Vector2.ZERO       # onde o herói fez barulho por último
var ruido_t := 0.0
var vistos := {}                # golpes do monstro já vistos (para o bestiário)
var seq := 0


## heroi: {raca, vida, vida_max, folego_max, frascos, atributos, res, res_regen, q_custo, coracoes}
func iniciar(ficha_monstro: Dictionary, n_andar: int, heroi: Dictionary, ficha, semente: int, ajudas := {}) -> void:
	rng.seed = semente
	andar = maxi(1, n_andar)
	for k in ajudas:
		ajuda[k] = ajudas[k]
	h.raca = heroi.get("raca", "barbaro")
	h.a = heroi.get("atributos", {})
	h.vida_max = float(heroi.get("vida_max", 100.0))
	h.vida = minf(h.vida_max, float(heroi.get("vida", h.vida_max)))
	h.folego_max = float(heroi.get("folego_max", 100.0))
	h.folego = h.folego_max
	h.frascos = int(heroi.get("frascos", 3))
	h.res = float(heroi.get("res", 0.0))
	h.res_regen = float(heroi.get("res_regen", 0.0))
	h.q_custo = float(heroi.get("q_custo", 35.0))
	h.coracoes = int(heroi.get("coracoes", 0))
	_montar_sala()
	poderes = Poderes.new()
	poderes.iniciar(self, ficha)
	h.pos = Vector2(sala.position.x + 180.0, sala.get_center().y)
	m = Monstro.new()
	m.iniciar(self, ficha_monstro)


func _montar_sala() -> void:
	var c := sala.get_center()
	pilares = [
		{"pos": c + Vector2(-190, -150 + rng.randf_range(-40, 40)), "raio": 38.0, "vivo": true},
		{"pos": c + Vector2(200, 150 + rng.randf_range(-40, 40)), "raio": 38.0, "vivo": true},
	]
	pocas = [{"pos": c + Vector2(-240, 220), "raio": 95.0, "aviso": 0.0, "choque": 0.0}]
	tochas = []
	for p in [Vector2(90, 70), Vector2(sala.size.x - 90, 70), Vector2(90, sala.size.y - 70), Vector2(sala.size.x - 90, sala.size.y - 70)]:
		tochas.append({"pos": sala.position + p, "acesa": true})


func ev(tipo: String, d := {}) -> void:
	d["ev"] = tipo
	eventos.append(d)


# ---------------------------------------------------------------- passo

func passo(cmd: Dictionary) -> void:
	if fim != "":
		return
	var dt := PASSO
	tempo += dt
	ruido_t += dt
	_tempos_heroi(dt)
	poderes.passo(dt)
	if h.trava > 0.0:
		h.trava -= dt
		_guardar_fila(cmd)
	else:
		_heroi(dt, cmd)
	m.passo(dt)
	_projeteis(dt)
	_zonas(dt)
	_atrasados(dt)
	_pocas(dt)
	_aliados(dt)
	if h.vida <= 0.0 and fim == "":
		h.estado = "morto"
		fim = "morreu"
		ev("morreu", {"golpe": ultimo_golpe})


func _guardar_fila(cmd: Dictionary) -> void:
	var quer := ""
	if cmd["esquiva"]:
		quer = "esquiva"
	elif cmd["ativa"] >= 0:
		quer = "ativa%d" % cmd["ativa"]
	elif cmd["pesado"]:
		quer = "pesado"
	elif cmd["leve"]:
		quer = "leve"
	elif cmd["frasco"]:
		quer = "frasco"
	if quer != "":
		fila = quer
		fila_t = FILA_T


func _tempos_heroi(dt: float) -> void:
	h.inv = maxf(0.0, h.inv - dt)
	h.q_rec = maxf(0.0, h.q_rec - dt * (2.0 if h.buff_t > 0.0 and h.raca == "anao" else 1.0))
	h.escudo_t -= dt
	if h.escudo_t <= 0.0:
		h.escudo = 0.0
	h.reduz_t -= dt
	h.oculto_t = maxf(0.0, h.oculto_t - dt)
	h.buff_t = maxf(0.0, h.buff_t - dt)
	h.sem_atacar_t += dt
	h.res = minf(100.0, h.res + h.res_regen * dt)
	fila_t -= dt
	if fila_t <= 0.0:
		fila = ""
	h.folego_t -= dt
	if h.folego_t <= 0.0 and h.estado in ["livre", "dano"]:
		var rapidez := 35.0 * (0.5 if h.status.has("medo") else 1.0)
		h.folego = minf(h.folego_max, h.folego + rapidez * dt)
	for s in h.status.keys():
		h.status[s] -= dt
		var dps := 0.0
		match s:
			"queima":
				dps = 4.0
			"sangra", "veneno":
				dps = 3.0
		if dps > 0.0:
			_perder_vida(dps * dt * float(ajuda["dano"]))
		if h.status[s] <= 0.0:
			h.status.erase(s)
	if poca_em(h.pos) >= 0:
		h.status.erase("queima")
		h.status.erase("ferrugem")
	var regen: float = float(h.a.get("regen", 0.0)) + poderes.regen()
	if regen > 0.0:
		curar(regen * dt, false)


func attr(k: String) -> float:
	return float(h.a.get(k, 0.0))


func velocidade_heroi() -> float:
	var v := float(h.a.get("vel_base", 230.0)) * clampf(1.0 + attr("vel") + poderes.soma("vel"), 0.6, 1.4)
	if h.buff_t > 0.0:
		v *= 1.0 + float(h.buff.get("vel", 0.0))
	if h.status.has("lento"):
		v *= 0.7
	return v


func _heroi(dt: float, cmd: Dictionary) -> void:
	_guardar_fila(cmd)
	var mover: Vector2 = cmd["mover"]
	if mover.length() > 1.0:
		mover = mover.normalized()
	var mira: Vector2 = cmd["mira"]
	h.t += dt
	var quer := Vector2.ZERO
	match h.estado:
		"livre":
			if mira != Vector2.ZERO:
				h.dir = mira.normalized()
			elif mover != Vector2.ZERO:
				h.dir = mover.normalized()
			quer = mover * velocidade_heroi()
			if _consumir_fila(mover):
				quer = Vector2.ZERO if h.estado != "esquiva" else quer
		"leve", "pesado":
			quer = _golpear(dt, mover, mira, bool(cmd["segurar"]))
		"esquiva":
			quer = h.esq_dir * ESQ_VEL * (1.0 if h.t < 0.32 else 0.25)
			if h.t >= ESQ_TOTAL:
				_livre()
		"frasco":
			quer = mover * velocidade_heroi() * 0.35
			if h.t >= FRASCO_T:
				h.frascos -= 1
				curar(FRASCO_CURA * (1.0 + attr("cura")), true)
				ev("bebeu")
				_livre()
			elif fila == "esquiva":
				_consumir_fila(mover)
		"ativa":
			if h.t >= 0.35:
				_livre()
		"dano":
			quer = h.vel * 0.85
			if h.t >= 0.25:
				_livre()
	# chão de gelo: a velocidade demora a mudar
	if m.regra_t == "gelo" and h.estado != "esquiva":
		h.vel = h.vel.lerp(quer, 1.0 - exp(-3.2 * dt))
	else:
		h.vel = quer
	h.pos = conter(h.pos + h.vel * dt, RAIO_HEROI)
	if h.vel.length() > 20.0:
		h.parado_t = 0.0
		h.correndo_t += dt
		if h.vel.length() > velocidade_heroi() * 0.55:
			barulho()
	else:
		h.parado_t += dt
		h.correndo_t = 0.0
	if margem > 0.0 and not sala.grow(-margem).has_point(h.pos):
		_perder_vida(9.0 * dt * float(ajuda["dano"]))


func barulho() -> void:
	ruido = h.pos
	ruido_t = 0.0


func _livre() -> void:
	h.estado = "livre"
	h.fase = ""
	h.t = 0.0


func _gastar(v: float) -> bool:
	if h.folego <= 0.0:
		ev("sem_folego")
		return false
	h.folego = maxf(0.0, h.folego - v)
	h.folego_t = 0.6
	return true


func _consumir_fila(mover: Vector2) -> bool:
	if fila == "":
		return false
	var q := fila
	fila = ""
	match q:
		"esquiva":
			if not _gastar(maxf(8.0, 25.0 + attr("esq") + poderes.soma("esq"))):
				return false
			h.estado = "esquiva"
			h.t = 0.0
			h.perfeita = false
			h.esq_dir = mover.normalized() if mover != Vector2.ZERO else -h.dir
			barulho()
			poderes.ao_esquivar()
			ev("esquiva", {"pos": h.pos})
			return true
		"leve", "pesado":
			if not _gastar(15.0 if q == "leve" else 30.0):
				return false
			_comecar_golpe(q)
			return true
		"frasco":
			if h.frascos <= 0 or h.vida >= h.vida_max:
				ev("negado", {"texto": "Sem frascos" if h.frascos <= 0 else "Sua vida está cheia"})
				return false
			h.estado = "frasco"
			h.t = 0.0
			ev("bebendo")
			return true
	if q.begins_with("ativa"):
		return _usar_ativa(int(q.substr(5)))
	return false


func _comecar_golpe(q: String) -> void:
	h.golpe = Armas.golpe(h.raca, q)
	var r := 1.0 / clampf(1.0 + attr("atk_vel"), 0.7, 1.6)
	h.golpe["preparo"] *= r
	h.golpe["recup"] *= r
	h.estado = q
	h.fase = "preparo"
	h.t = 0.0
	h.acertou = false
	h.combo += 1
	poderes.pausou = h.sem_atacar_t
	h.sem_atacar_t = 0.0
	barulho()
	ev("balanco", {"tipo": q, "pos": h.pos})


func _golpear(_dt: float, mover: Vector2, mira: Vector2, segurar: bool) -> Vector2:
	var g: Dictionary = h.golpe
	match h.fase:
		"preparo":
			if mira != Vector2.ZERO:
				h.dir = mira.normalized()
			if h.t >= float(g["preparo"]):
				if h.estado == "leve" and segurar and h.folego > 0.0:
					# continuou segurando: a mesma pose sobe para o golpe pesado
					var ja := h.t
					h.golpe = Armas.golpe(h.raca, "pesado")
					h.estado = "pesado"
					h.t = ja
					h.folego = maxf(0.0, h.folego - 15.0)
					return Vector2.ZERO
				h.fase = "ativo"
				h.t = 0.0
				ev("golpe_ativo", {"tipo": h.estado, "pos": h.pos, "dir": h.dir})
				if String(g["forma"]["t"]) == "proj":
					_atirar(g)
			return mover * velocidade_heroi() * (0.4 if h.estado == "leve" else 0.0)
		"ativo":
			if String(g["forma"]["t"]) == "cone" and not h.acertou:
				h.acertou = _acertar_forma(g["forma"], h.pos, h.dir, float(g["dano"]), float(g["post"]), h.estado)
			if h.t >= float(g["ativo"]):
				h.fase = "recup"
				h.t = 0.0
			return h.dir * (90.0 if h.estado == "leve" else 150.0) if String(g["forma"]["t"]) == "cone" else Vector2.ZERO
		"recup":
			if h.t >= float(g["recup"]):
				_livre()
			elif fila == "esquiva" and h.t >= float(g["recup"]) * 0.4:
				_consumir_fila(mover)
			elif fila == "leve" and h.estado == "leve" and h.t >= float(g["recup"]) * 0.6:
				_consumir_fila(mover)
	return Vector2.ZERO


func _atirar(g: Dictionary) -> void:
	projeteis.append({"pos": h.pos + h.dir * 22.0, "vel": h.dir * float(g["forma"]["vel"]), "raio": float(g["forma"]["raio"]), "dano": float(g["dano"]),
		"post": float(g["post"]), "de": "h", "t": 1.1, "tipo": h.estado, "st": "", "visual": "flecha" if h.raca == "fada" else "orbe"})


# ---------------------------------------------------------------- dano no monstro

## Aplica um golpe do herói a tudo que a forma alcança. Devolve se acertou algo.
func _acertar_forma(forma: Dictionary, pos: Vector2, dir: Vector2, dano: float, post: float, tipo: String, st := "", roubo := 0.0) -> bool:
	var pegou := false
	for tch in tochas:
		if not tch["acesa"] and Formas.pega(forma, pos, dir, tch["pos"], 30.0):
			tch["acesa"] = true
			m.ao_acender()
			ev("tocha", {"pos": tch["pos"], "acesa": true})
			pegou = true
	for o in objetos.duplicate():
		if Formas.pega(forma, pos, dir, o["pos"], float(o["raio"])):
			ferir_objeto(o, dano * (1.0 + attr("dano_pct")) + attr("dano"))
			pegou = true
	if m.alvo_valido() and Formas.pega(forma, pos, dir, m.pos, m.raio):
		ferir_monstro(dano, post, {"tipo": tipo, "de": pos, "st": st, "roubo": roubo})
		pegou = true
	return pegou


func ferir_objeto(o: Dictionary, dano: float) -> void:
	o["vida"] -= dano
	ev("objeto_atingido", {"pos": o["pos"], "id": o["id"]})
	if o["vida"] <= 0.0 and objetos.has(o):
		objetos.erase(o)
		ev("objeto_quebrou", {"pos": o["pos"], "id": o["id"], "tipo": o["tipo"]})
		m.ao_quebrar_objeto(o)


## info: tipo (leve pesado ativa aliado sistema), de (posição de quem bate), st, roubo
func ferir_monstro(base: float, post: float, info: Dictionary) -> float:
	if not m.alvo_valido() or fim != "":
		return 0.0
	var tipo: String = info.get("tipo", "leve")
	var direto := tipo in ["leve", "pesado", "ativa"]
	var de: Vector2 = info.get("de", h.pos)
	var fixo := attr("dano") * (1.0 if tipo in ["leve", "pesado"] else 0.6 if tipo == "ativa" else 0.0)
	var pct := attr("dano_pct")
	var crit := false
	var mult := 1.0
	var parte := -1
	if direto:
		pct += poderes.bonus_dano(tipo, de)
		if h.buff_t > 0.0:
			pct += float(h.buff.get("dano", 0.0))
		if h.status.has("ferrugem"):
			pct -= 0.2
		if tipo == "ativa":
			pct += attr("ativa") + poderes.soma("ativa")
		parte = m.parte_atingida(de)
		if m.partes[parte]["fraca"]:
			mult *= 1.35
		var chance: float = minf(0.5, 0.05 + attr("crit") + poderes.soma("crit")) + poderes.bonus_critico()
		crit = h.oculto_t > 0.0 or rng.randf() < chance
		if crit:
			mult *= 1.75 + attr("crit_mult")
	if m.estado == "atordoado":
		mult *= 1.25
	if m.status.has("marca"):
		mult *= 1.15
	mult *= 1.0 + float(m.corroido) * 0.03
	mult = minf(mult, 3.0)
	var dano := maxf(1.0, (base + fixo) * maxf(0.2, 1.0 + pct) * mult)
	if direto and tipo != "ativa":
		dano *= 1.0 + attr("maestria")
	var r: Dictionary = m.filtrar(dano, post * (1.0 + attr("post") + poderes.soma("post")) + (poderes.gastar_postura() if direto else 0.0), tipo, de)
	dano = r["dano"]
	if r.get("aparou", false):
		ev("aparou", {"pos": m.pos})
		return 0.0
	m.vida -= dano
	dano_causado += dano
	if parte >= 0:
		m.ferir_parte(parte, dano)
	if m.estado != "atordoado":
		m.ferir_postura(r["post"])
	if direto:
		var p: float = 0.08 if tipo == "pesado" else 0.05
		h.trava = p * (0.5 if r.get("armadura", false) else 1.0)
		m.trava = p
		h.oculto_t = 0.0
		var steal: float = attr("roubo") + poderes.soma("roubo") + float(info.get("roubo", 0.0)) + (float(h.buff.get("roubo", 0.0)) if h.buff_t > 0.0 else 0.0)
		if steal > 0.0:
			curar(dano * steal, false)
		if attr("queima") > 0.0:
			m.por_status("queima", 3.0)
		h.res = minf(100.0, h.res + float(h.a.get("res_golpe", 6.0)) * (1.6 if tipo == "pesado" else 1.0)) if h.buff_t <= 0.0 else h.res
		poderes.ao_acertar(tipo, crit, dano)
	var st: String = info.get("st", "")
	if st != "":
		m.por_status(st, 4.0)
	ev("acerto", {"pos": m.pos, "de": de, "dano": dano, "crit": crit, "tipo": tipo, "armadura": r.get("armadura", false), "parte": parte})
	m.checar_vida()
	return dano


## Troca de fase: o monstro ruge e afasta quem está colado nele.
func empurrao_de_fase() -> void:
	var v: Vector2 = h.pos - m.pos
	if v.length() < m.raio + 120.0:
		h.pos = conter(h.pos + v.normalized() * 90.0, RAIO_HEROI)


func venceu() -> void:
	if fim == "":
		fim = "venceu"
		ev("venceu", {"pos": m.pos})


# ---------------------------------------------------------------- dano no herói

## info: nome, id (evita contar a mesma esquiva duas vezes), de, st, perto, proj
func ferir_heroi(dano: float, info: Dictionary) -> bool:
	if h.estado == "morto" or fim != "":
		return false
	if h.estado == "esquiva" and h.t >= ESQ_INV.x and h.t <= ESQ_INV.y + float(ajuda["janela"]):
		if not h.perfeita:
			h.perfeita = true
			poderes.ao_esquiva_perfeita()
			ev("esquiva_perfeita", {"pos": h.pos})
		return false
	if h.inv > 0.0:
		return false
	if info.get("proj", false) and poderes.reflete():
		ev("refletiu", {"pos": h.pos})
		return false
	var red := clampf(attr("red") + poderes.soma("red") + (float(h.buff.get("red", 0.0)) if h.buff_t > 0.0 else 0.0), -0.6, 0.6)
	var d: float = minf(dano, 70.0) * (1.0 + 0.08 * (andar - 1)) * float(ajuda["dano"]) * (1.0 - red) * poderes.fator_sofrido()
	if treino:
		d *= 0.5
	if h.reduz_t > 0.0:
		d *= 1.0 - h.reduz_v
	if m.status.has("medo"):
		d *= 0.85
	d = maxf(1.0, d * m.fator_dano())
	var absorveu := minf(h.escudo, d)
	h.escudo -= absorveu
	d -= absorveu
	h.inv = 0.4
	ultimo_golpe = info.get("nome", "")
	if d <= 0.0:
		ev("escudo_segurou", {"pos": h.pos})
		return true
	golpes_sofridos += 1
	d = poderes.ao_sofrer(d, bool(info.get("perto", false)))
	_perder_vida(d)
	m.ao_ferir_heroi(d)
	h.combo = 0
	var de: Vector2 = info.get("de", m.pos)
	h.trava = 0.06
	if not poderes.firme():
		if h.estado != "ativa":
			h.estado = "dano"
			h.fase = ""
			h.t = 0.0
		var emp := (h.pos - de).normalized() if h.pos != de else Vector2.LEFT
		h.vel = emp * float(info.get("empurra", 240.0))
	var st: String = info.get("st", "")
	if st != "" and not poderes.imune(st):
		h.status[st] = 3.5
		if st == "sela":
			poderes.trancar(-1, 6.0)
	if h.raca == "barbaro":
		h.res = minf(100.0, h.res + d * 0.8)
	ev("heroi_ferido", {"pos": h.pos, "de": de, "dano": d, "nome": ultimo_golpe})
	return true


func _perder_vida(d: float) -> void:
	h.vida -= d
	if treino:
		h.vida = maxf(1.0, h.vida)
	if h.vida > 0.0:
		return
	if h.coracoes > 0:
		h.coracoes -= 1
		h.vida = h.vida_max * 0.3
		h.inv = 2.0
		ev("coracao", {"pos": h.pos})
	elif poderes.teimosia():
		h.vida = 1.0
		h.inv = 1.2
		ev("teimosia", {"pos": h.pos})
	else:
		h.vida = 0.0


func curar(v: float, mostrar: bool) -> void:
	if h.vida <= 0.0:
		return
	h.vida = minf(h.vida_max, h.vida + v)
	if mostrar:
		poderes.ao_curar()
		ev("curou", {"pos": h.pos, "v": v})


# ---------------------------------------------------------------- habilidades

## 0 a 2: essências · 10: habilidade Q da raça · 11: poder E da raça
func _usar_ativa(i: int) -> bool:
	var d := {}
	if i >= 10:
		var hab: Dictionary = Armas.HABILIDADES[h.raca]["q" if i == 10 else "e"]
		var custo := h.q_custo if i == 10 else 100.0
		if h.res < custo or (i == 10 and h.q_rec > 0.0) or (i == 11 and h.buff_t > 0.0):
			ev("negado", {"texto": "Ainda não"})
			return false
		h.res -= custo
		if i == 10:
			h.q_rec = float(hab.get("rec", 6.0)) * clampf(1.0 + attr("rec"), 0.6, 1.3)
		d = hab
	else:
		d = poderes.tentar_usar(i)
		if d.is_empty():
			ev("negado", {"texto": "Ainda não"})
			return false
	h.estado = "ativa"
	h.t = 0.0
	h.sem_atacar_t = 0.0
	barulho()
	ev("ativa", {"nome": d["nome"], "t": d["t"], "pos": h.pos, "dir": h.dir, "raio": d.get("raio", 0)})
	executar(d)
	return true


func executar(d: Dictionary) -> void:
	var post := float(d.get("post", 12.0)) + (18.0 if poderes.marca("som") >= 2 else 0.0)
	var st: String = d.get("st", "")
	match String(d["t"]):
		"golpe":
			_acertar_forma({"t": "cone", "raio": d["raio"], "graus": d["graus"]}, h.pos, h.dir, float(d["dano"]), post, "ativa", st, float(d.get("roubo", 0.0)))
		"circ":
			var onde: Vector2 = m.pos if d.has("no_alvo") and m.alvo_valido() else h.pos
			_acertar_forma({"t": "circ", "raio": d["raio"]}, onde, h.dir, float(d["dano"]), post, "ativa", st)
			ev("onda", {"pos": onde, "raio": d["raio"]})
			if d.has("empurra") and m.pos.distance_to(h.pos) < float(d["raio"]) + m.raio:
				m.empurrar((m.pos - h.pos).normalized() * 70.0)
		"avanco":
			var fim_p := conter(h.pos + h.dir * float(d["dist"]), RAIO_HEROI)
			_acertar_forma({"t": "linha", "comp": float(d["dist"]), "larg": 80.0}, h.pos, h.dir, float(d["dano"]), post, "ativa", st)
			ev("rastro", {"de": h.pos, "ate": fim_p})
			h.pos = fim_p
			h.inv = maxf(h.inv, 0.35)
		"proj":
			var n := int(d["n"])
			var leque := deg_to_rad(float(d.get("leque", 0.0)))
			for k in n:
				var ang := 0.0 if n == 1 else leque * (float(k) / (n if leque > 6.0 else n - 1) - 0.5)
				projeteis.append({"pos": h.pos + h.dir * 20.0, "vel": h.dir.rotated(ang) * 560.0, "raio": 11.0, "dano": float(d["dano"]),
					"post": post / n, "de": "h", "t": 1.3, "tipo": "ativa", "st": st, "visual": "orbe"})
		"escudo":
			h.escudo = maxf(h.escudo, float(d["v"]))
			h.escudo_t = float(d["s"])
		"reduz":
			h.reduz_v = float(d["v"])
			h.reduz_t = float(d["s"])
		"cura":
			curar(h.vida_max * float(d["pct"]) if d.has("pct") else float(d["v"]), true)
		"zona":
			var alvo: Vector2 = m.pos if m.alvo_valido() and m.pos.distance_to(h.pos) < 420.0 else h.pos + h.dir * 180.0
			zonas.append({"pos": alvo, "raio": float(d["raio"]), "t": float(d["s"]), "dps": float(d["dps"]), "st": st, "de": "h", "acum": 0.0})
		"salto":
			var ant := h.pos
			h.pos = conter(h.pos + h.dir * float(d["dist"]), RAIO_HEROI)
			h.inv = maxf(h.inv, 0.35)
			ev("rastro", {"de": ant, "ate": h.pos})
			poderes.ao_esquivar()
		"puxa":
			var v: Vector2 = m.pos - h.pos
			if m.alvo_valido() and v.length() < float(d["raio"]) + m.raio:
				if m.guardiao:
					h.pos = conter(h.pos + v.normalized() * maxf(0.0, v.length() - m.raio - 50.0), RAIO_HEROI)
				else:
					m.empurrar(-v.normalized() * maxf(0.0, v.length() - m.raio - 50.0))
				ferir_monstro(float(d["dano"]), post, {"tipo": "ativa", "de": h.pos, "st": st})
		"limpa":
			h.status.clear()
			poderes.destrancar()
			if float(d.get("v", 0.0)) > 0.0:
				curar(float(d["v"]), true)
			h.folego = minf(h.folego_max, h.folego + float(d.get("folego", 0.0)))
		"oculto":
			h.oculto_t = float(d["s"])
			m.confundir(1.5)
		"para":
			m.parar(float(d["s"]))
		"recarrega":
			poderes.recarregar()
		"buff":
			h.buff = d
			h.buff_t = float(d["s"]) + attr("dur_poder")
			if d.has("cura"):
				curar(h.vida_max * float(d["cura"]), true)
			ev("buff", {"nome": d["nome"], "pos": h.pos})
		"invoca":
			aliados = aliados.filter(func(x): return x["tipo"] != "espirito")
			for k in int(d["n"]) + int(attr("aliado_n")):
				aliados.append({"tipo": "espirito", "pos": h.pos + Vector2.from_angle(TAU * k / 3.0) * 50.0, "dir": h.dir, "t": float(d["s"]), "rec": 0.6,
					"dano": float(d["dano"]) * (1.0 + attr("aliado_f")), "longe": d.has("longe"), "vida": INF, "raca": h.raca, "bate": 0.0})


# ---------------------------------------------------------------- coisas soltas pela sala

func _projeteis(dt: float) -> void:
	for p in projeteis.duplicate():
		p["t"] -= dt
		p["pos"] += p["vel"] * dt
		var some: bool = p["t"] <= 0.0 or not sala.has_point(p["pos"])
		for pil in pilares:
			if pil["vivo"] and p["pos"].distance_to(pil["pos"]) < float(pil["raio"]):
				some = true
		if p["de"] == "h":
			for o in objetos.duplicate():
				if p["pos"].distance_to(o["pos"]) < float(o["raio"]) + p["raio"]:
					ferir_objeto(o, float(p["dano"]) * (1.0 + attr("dano_pct")) + attr("dano"))
					some = true
			for tch in tochas:
				if not tch["acesa"] and p["pos"].distance_to(tch["pos"]) < 45.0:
					tch["acesa"] = true
					m.ao_acender()
					ev("tocha", {"pos": tch["pos"], "acesa": true})
			if not some and m.alvo_valido() and p["pos"].distance_to(m.pos) < m.raio + p["raio"]:
				if m.reflete():
					p["de"] = "m"
					p["vel"] = -p["vel"] * 0.7
					p["dano"] = minf(25.0, float(p["dano"]))
					p["t"] = 1.5
					p["nome"] = "Golpe refletido"
					ev("refletiu", {"pos": p["pos"]})
				else:
					ferir_monstro(p["dano"], p["post"], {"tipo": p["tipo"], "de": p["pos"] - p["vel"].normalized() * 60.0, "st": p["st"]})
					some = true
		elif p["pos"].distance_to(h.pos) < RAIO_HEROI + p["raio"]:
			if ferir_heroi(p["dano"], {"nome": p.get("nome", "Projétil"), "de": p["pos"], "st": p["st"], "proj": true}):
				some = true
		if some:
			projeteis.erase(p)


func _zonas(dt: float) -> void:
	for z in zonas.duplicate():
		z["t"] -= dt
		z["acum"] += dt
		if z["acum"] >= 0.4:
			z["acum"] -= 0.4
			if z["de"] == "h":
				if m.alvo_valido() and m.pos.distance_to(z["pos"]) < float(z["raio"]) + m.raio * 0.5:
					ferir_monstro(float(z["dps"]) * 0.4, 0.0, {"tipo": "sistema", "de": z["pos"], "st": z["st"]})
			elif h.pos.distance_to(z["pos"]) < float(z["raio"]) and h.inv <= 0.0 and h.estado != "esquiva":
				if float(z["dps"]) > 0.0:
					_perder_vida(float(z["dps"]) * 0.4 * float(ajuda["dano"]) * (1.0 - clampf(attr("red"), -0.6, 0.6)))
					ultimo_golpe = z.get("nome", "Chão perigoso")
				if z["st"] != "" and not poderes.imune(z["st"]):
					h.status[z["st"]] = 1.2
		if z["t"] <= 0.0:
			zonas.erase(z)


## Golpe com hora marcada: a marca enche e estoura no fim.
func marcar(forma: Dictionary, pos: Vector2, dir: Vector2, espera: float, dano: float, nome: String, st := "", segue := false) -> void:
	seq += 1
	atrasados.append({"id": seq, "forma": forma, "pos": pos, "dir": dir, "t": 0.0, "dur": espera, "dano": dano, "nome": nome, "st": st, "segue": segue})


func _atrasados(dt: float) -> void:
	for a in atrasados.duplicate():
		a["t"] += dt
		if a["segue"] and a["t"] < a["dur"] * 0.75:
			a["pos"] = h.pos
		if a["t"] >= a["dur"]:
			atrasados.erase(a)
			ev("impacto", {"pos": a["pos"], "forma": a["forma"], "dir": a["dir"]})
			if Formas.pega(a["forma"], a["pos"], a["dir"], h.pos, RAIO_HEROI):
				ferir_heroi(a["dano"], {"nome": a["nome"], "de": a["pos"], "st": a["st"]})


func poca_em(p: Vector2) -> int:
	for i in pocas.size():
		if p.distance_to(pocas[i]["pos"]) < float(pocas[i]["raio"]):
			return i
	return -1


func _pocas(dt: float) -> void:
	for p in pocas:
		if p["aviso"] > 0.0:
			p["aviso"] -= dt
			if p["aviso"] <= 0.0:
				p["choque"] = 1.6
				ev("choque", {"pos": p["pos"], "raio": p["raio"]})
		elif p["choque"] > 0.0:
			p["choque"] -= dt
			if h.pos.distance_to(p["pos"]) < float(p["raio"]):
				ferir_heroi(20.0, {"nome": "Água eletrificada", "de": p["pos"]})


func _aliados(dt: float) -> void:
	for a in aliados.duplicate():
		a["t"] -= dt
		a["rec"] -= dt
		a["bate"] = maxf(0.0, a["bate"] - dt)
		if a["t"] <= 0.0:
			aliados.erase(a)
			continue
		if not m.alvo_valido():
			continue
		var v: Vector2 = m.pos - a["pos"]
		var quer: float = 220.0 if a["longe"] else m.raio + 34.0
		a["dir"] = v.normalized()
		if absf(v.length() - quer) > 16.0:
			var rumo: Vector2 = v.normalized() * signf(v.length() - quer)
			a["pos"] = conter(a["pos"] + (rumo + rumo.orthogonal() * 0.25) * 190.0 * dt, 14.0)
		elif a["rec"] <= 0.0:
			a["rec"] = 1.7
			a["bate"] = 0.3
			if a["longe"]:
				projeteis.append({"pos": a["pos"], "vel": a["dir"] * 520.0, "raio": 7.0, "dano": a["dano"], "post": 2.0, "de": "h", "t": 1.2, "tipo": "aliado", "st": "", "visual": "orbe"})
			else:
				ferir_monstro(a["dano"], 3.0, {"tipo": "aliado", "de": a["pos"]})


## Mantém um corpo dentro da sala e fora dos pilares.
func conter(p: Vector2, raio: float) -> Vector2:
	for pil in pilares:
		if not pil["vivo"]:
			continue
		var v: Vector2 = p - pil["pos"]
		var minimo := float(pil["raio"]) + raio
		if v.length() < minimo:
			p = pil["pos"] + (v.normalized() if v != Vector2.ZERO else Vector2.RIGHT) * minimo
	return Vector2(clampf(p.x, sala.position.x + raio, sala.end.x - raio), clampf(p.y, sala.position.y + raio, sala.end.y - raio))


func pilar_em(p: Vector2, raio: float) -> int:
	for i in pilares.size():
		if pilares[i]["vivo"] and p.distance_to(pilares[i]["pos"]) < float(pilares[i]["raio"]) + raio + 4.0:
			return i
	return -1


func quebrar_pilar(i: int) -> void:
	pilares[i]["vivo"] = false
	ev("pilar", {"pos": pilares[i]["pos"], "i": i})


func perto_da_luz(p: Vector2, raio := 330.0) -> bool:
	for t in tochas:
		if t["acesa"] and t["pos"].distance_to(p) < raio:
			return true
	return false


func criar_objeto(tipo: String, pos: Vector2, vida: float, raio := 26.0, dados := {}) -> Dictionary:
	seq += 1
	var o := {"id": seq, "tipo": tipo, "pos": pos, "raio": raio, "vida": vida, "vida_max": vida, "dados": dados}
	objetos.append(o)
	return o


func ponto_livre(margem_p := 110.0) -> Vector2:
	for i in 30:
		var p := Vector2(rng.randf_range(sala.position.x + margem_p, sala.end.x - margem_p), rng.randf_range(sala.position.y + margem_p, sala.end.y - margem_p))
		if pilar_em(p, 40.0) < 0 and p.distance_to(h.pos) > 120.0:
			return p
	return sala.get_center()


## Tudo que precisa de marca no chão agora: [{id, forma, pos, dir, prog, seguro}]
func avisos() -> Array:
	var out: Array = m.avisos()
	for a in atrasados:
		out.append({"id": a["id"], "forma": a["forma"], "pos": a["pos"], "dir": a["dir"], "prog": a["t"] / a["dur"]})
	return out

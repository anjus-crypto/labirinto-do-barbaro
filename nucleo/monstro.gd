extends RefCounted
## O monstro: escolhe golpes, avisa, bate, descansa. Cada um tem uma REGRA própria
## (campo "regra" da ficha) que muda como se luta com ele.

const Formas := preload("res://nucleo/formas.gd")
const VIDA_ANDAR := [600.0, 700.0, 800.0, 950.0, 1100.0, 1250.0, 1400.0, 1550.0, 1700.0, 1900.0]

var c: RefCounted
var f: Dictionary                # ficha do catálogo
var id := ""
var nome := ""
var guardiao := false
var pos := Vector2.ZERO
var dir := Vector2.LEFT
var raio := 30.0
var vel_base := 120.0
var vida := 600.0
var vida_max := 600.0
var postura := 120.0
var postura_max := 120.0
var postura_t := 0.0
var partes: Array = []           # [{nome, cor, fraca, vida, quebrada}]
var fase := 1
var estado := "entrada"          # entrada andar preparo ativo recup atordoado sumido desfeito transicao morto
var t := 0.0
var trava := 0.0
var golpe := {}
var travou := false
var bateu := false
var alvo := Vector2.ZERO         # ponto mirado pelo golpe
var origem := Vector2.ZERO
var ultimo := ""
var repetiu := 0
var pausa := 0.8
var andando := 0.0
var volta := 1.0
var status := {}
var corroido := 0
var atordoa := 2.5
var confuso := 0.0
var cura_dano := 0.0
var movendo := false

# regra
var regra := {}
var regra_t := ""
var rt := 0.0                    # relógio da regra
var ativa_t := 0.0               # janela em que a regra está desligada
var forma_b := false
var escudo_vivo := 0.0
var vezes := 0
var bonus_dano := 0.0
var tipo_ant := ""
var tipo_n := 0
var alvo_som := Vector2.ZERO
var bebidas := 0
var roubadas: Array = []
var mare_alta := false
var limite_corrente := 0.0


func iniciar(combate: RefCounted, ficha: Dictionary) -> void:
	c = combate
	f = ficha
	id = f["id"]
	nome = f["nome"]
	guardiao = f["guardiao"]
	raio = float(f["raio"])
	vel_base = float(f["velocidade"])
	vida_max = VIDA_ANDAR[clampi(c.andar, 1, 10) - 1] * float(f["vida_mult"]) * float(c.ajuda["vida"])
	if c.treino:
		vida_max *= 0.6
	vida = vida_max
	postura_max = float(f["postura"])
	postura = postura_max
	for p in f["partes"]:
		partes.append({"nome": p["nome"], "cor": p["cor"], "fraca": p["fraca"], "vida": vida_max * float(p["vida_frac"]), "quebrada": false})
	pos = c.sala.get_center() + Vector2(c.sala.size.x * 0.22, 0)
	alvo_som = pos
	regra = f["regra"].duplicate()
	regra_t = regra["t"]
	_preparar_regra()


func r(k: String, padrao := 0.0) -> float:
	return float(regra.get(k, padrao))


# ---------------------------------------------------------------- passo

func passo(dt: float) -> void:
	if estado == "morto":
		return
	if trava > 0.0:
		trava -= dt
		return
	t += dt
	movendo = false
	confuso = maxf(0.0, confuso - dt)
	_status(dt)
	_regra(dt)
	if estado == "morto":
		return
	postura_t += dt
	if postura_t > 4.0 and estado != "atordoado":
		postura = minf(postura_max, postura + 15.0 * dt)
	match estado:
		"entrada", "transicao":
			if t >= 1.2:
				_ir("andar")
				pausa = 0.4
		"andar":
			_andar(dt)
		"preparo":
			_preparo()
		"ativo":
			_ativo(dt)
		"recup":
			if t >= tempo_recup():
				_ir("andar")
				pausa = _nova_pausa()
		"atordoado":
			if t >= atordoa:
				postura = postura_max
				_ir("andar")
				pausa = 0.5
		"sumido":
			pos = pos.move_toward(c.h.pos, 260.0 * dt)
			if t >= r("dur", 1.8):
				_emergir()
		"desfeito":
			if t >= 5.0:
				_remontar()


func _ir(e: String) -> void:
	estado = e
	t = 0.0
	bateu = false


func _nova_pausa() -> float:
	var p: float = [0.75, 0.5, 0.3][fase - 1]
	if regra_t == "compasso":
		var s := r("s", 1.5)
		return maxf(0.05, s - fmod(c.tempo, s))
	return p * c.rng.randf_range(0.7, 1.3)


func fator_vel() -> float:
	var v := 1.0 + 0.1 * (fase - 1)
	if status.has("lento"):
		v *= 0.7
	if regra_t == "furia":
		v *= 1.0 + 0.3 * (1.0 - vida / vida_max)
	if partes[2]["quebrada"]:
		v *= 0.85
	return v * float(c.ajuda["vel"])


func tempo_preparo() -> float:
	var p: float = float(golpe["preparo"]) * float(c.ajuda["preparo"]) + c.toque_extra
	var pres: Dictionary = c.poderes._pas("presagio")
	if not pres.is_empty():
		p *= 1.0 + float(pres["v"])
	if status.has("lento"):
		p *= 1.12
	return p


func tempo_recup() -> float:
	return float(golpe["recup"]) * (1.0 - 0.1 * (fase - 1))


# ---------------------------------------------------------------- pensar

## Onde o monstro acha que o herói está.
func alvo_atual() -> Vector2:
	if regra_t == "som":
		if c.ruido_t < 0.1 and c.ruido.distance_to(pos) < 700.0:
			alvo_som = c.ruido
		if c.h.pos.distance_to(pos) < raio + 34.0:
			alvo_som = c.h.pos
		return alvo_som
	if confuso > 0.0 or c.h.oculto_t > 0.0:
		return alvo
	return c.h.pos


func _andar(dt: float) -> void:
	andando += dt
	pausa -= dt
	var a := alvo_atual()
	if confuso <= 0.0 and c.h.oculto_t <= 0.0:
		alvo = a
	var v := a - pos
	if v.length() > 4.0:
		dir = Vector2.from_angle(rotate_toward(dir.angle(), v.angle(), 4.5 * dt))
	if pausa <= 0.0:
		var g := _escolher(v.length())
		if not g.is_empty():
			_comecar(g)
			return
	# aproxima-se dando a volta, sem grudar
	var quer := raio + 62.0
	var rumo := Vector2.ZERO
	if v.length() > quer + 14.0:
		rumo = v.normalized()
	elif v.length() < quer - 22.0:
		rumo = -v.normalized() * 0.6
	rumo += v.normalized().orthogonal() * volta * 0.35
	if c.rng.randf() < dt * 0.35:
		volta = -volta
	if vel_base > 0.0:
		_mover(rumo * vel_base * fator_vel(), dt)


func _mover(v: Vector2, dt: float) -> void:
	movendo = v.length() > 10.0
	pos = c.conter(pos + v * dt, raio)
	_prender()


func _prender() -> void:
	if regra_t == "corrente":
		var centro: Vector2 = c.sala.get_center()
		if pos.distance_to(centro) > limite_corrente:
			pos = centro + (pos - centro).normalized() * limite_corrente


func _escolher(dist: float) -> Dictionary:
	var ops: Array = []
	var total := 0.0
	var folga := andando > 2.5
	for g in f["ataques"]:
		if int(g["fase"]) > fase:
			continue
		if g["id"] == ultimo and repetiu >= 2:
			continue
		var perto: bool = dist >= float(g["dist_min"]) - raio * 0.3 and dist <= float(g["dist_max"]) + raio
		if not perto and not folga:
			continue
		if g["forma"]["t"] == "cura" and vida > vida_max * 0.85:
			continue
		var peso := float(g["peso"]) * (0.3 if g["id"] == ultimo else 1.0) * (1.0 if perto else 0.2)
		if vida < vida_max * 0.5 and g["forma"]["t"] in ["cura", "anel"]:
			peso *= 1.6
		ops.append([g, peso])
		total += peso
	var x: float = c.rng.randf() * total
	for o in ops:
		x -= o[1]
		if x <= 0.0:
			return o[0]
	return {}


func _comecar(g: Dictionary) -> void:
	golpe = g
	repetiu = repetiu + 1 if g["id"] == ultimo else 1
	ultimo = g["id"]
	andando = 0.0
	travou = false
	cura_dano = 0.0
	origem = pos
	c.vistos[g["id"]] = true
	_ir("preparo")
	c.ev("aviso", {"nome": g["nome"], "forma": g["forma"]["t"], "pos": pos, "dur": tempo_preparo()})


func _preparo() -> void:
	var total := tempo_preparo()
	var forma: Dictionary = golpe["forma"]
	if t < total * 0.6:
		var a := alvo_atual()
		alvo = a
		var v := a - pos
		if forma.get("tras", false):
			v = -v
		if v.length() > 1.0:
			dir = Vector2.from_angle(rotate_toward(dir.angle(), v.angle(), 0.10))
	elif not travou:
		travou = true
		if forma["t"] == "salto":
			alvo = c.conter(alvo.move_toward(pos, 0.0), raio)
			origem = pos
	if forma["t"] == "salto" and t > total * 0.6:
		var k := (t - total * 0.6) / (total * 0.4)
		pos = c.conter(origem.lerp(alvo, clampf(k, 0.0, 1.0)), raio)
	if t >= total:
		_ir("ativo")
		origem = pos
		_disparar()


func _disparar() -> void:
	var forma: Dictionary = golpe["forma"]
	var d := float(golpe["dano"])
	var st: String = golpe.get("st", "")
	c.ev("golpe_monstro", {"nome": golpe["nome"], "forma": forma["t"], "pos": pos, "dir": dir})
	match String(forma["t"]):
		"proj":
			var n := int(forma["n"]) + (2 if fase == 3 and int(forma["n"]) > 1 else 0)
			for i in n:
				var ang := 0.0 if n == 1 else deg_to_rad(float(forma["leque"])) * (float(i) / (n - 1) - 0.5)
				c.projeteis.append({"pos": pos + dir * raio, "vel": dir.rotated(ang) * float(forma["vel"]), "raio": 9.0, "dano": d, "post": 0.0, "de": "m", "t": 2.6, "tipo": "", "st": st, "nome": golpe["nome"], "visual": "monstro"})
		"zona":
			for i in (1 if fase < 3 else 2):
				c.zonas.append({"pos": c.conter(alvo + Vector2.from_angle(c.rng.randf() * TAU) * 90.0 * i, 20.0), "raio": float(forma["raio"]), "t": float(forma["dur"]), "dps": d, "st": st, "de": "m", "acum": 0.0, "nome": golpe["nome"]})
		"minas":
			for i in int(forma["n"]) + fase - 1:
				var p: Vector2 = alvo if i == 0 else c.conter(alvo + Vector2.from_angle(c.rng.randf() * TAU) * c.rng.randf_range(90, 230), 20.0)
				c.marcar({"t": "circ", "raio": forma["raio"]}, p, Vector2.RIGHT, float(forma["atraso"]) + 0.18 * i, d, golpe["nome"], st)
		"chuva":
			_chover(int(forma["n"]) + fase - 1, d, golpe["nome"], st, float(forma["raio"]))
		"oculto":
			pass
	if golpe.get("apaga", false) or (regra_t == "luz" and c.rng.randf() < 0.25):
		_apagar_tocha()


func _chover(n: int, d: float, nome_g: String, st := "", raio_c := 65.0) -> void:
	for i in n:
		var p: Vector2 = c.h.pos if i == 0 else c.conter(c.h.pos + Vector2.from_angle(c.rng.randf() * TAU) * c.rng.randf_range(80, 330), 20.0)
		c.marcar({"t": "circ", "raio": raio_c}, p, Vector2.RIGHT, 1.0 + 0.12 * i, d, nome_g, st)


## A forma de acerto do golpe atual, no formato de Formas (ou {} se não acerta direto).
func forma_acerto() -> Dictionary:
	var forma: Dictionary = golpe["forma"]
	match String(forma["t"]):
		"cone":
			return forma
		"salto":
			return {"t": "circ", "raio": forma["raio"]}
		"anel":
			return forma
	return {}


func _ativo(dt: float) -> void:
	var forma: Dictionary = golpe["forma"]
	var dur := float(golpe["ativo"])
	var tipo := String(forma["t"])
	if tipo == "investida":
		var passo_v := float(forma["comp"]) / dur * fator_vel() * (1.35 if regra_t == "gelo" else 1.0)
		pos += dir * passo_v * dt
		movendo = true
		if not bateu and pos.distance_to(c.h.pos) < raio + 16.0 + float(forma["larg"]) * 0.18:
			bateu = c.ferir_heroi(golpe["dano"], {"nome": golpe["nome"], "de": pos, "st": golpe.get("st", ""), "perto": true, "empurra": 420.0})
		var i: int = c.pilar_em(pos, raio)
		if i >= 0:
			c.quebrar_pilar(i)
			_bater_no_pilar()
			return
		var dentro: Vector2 = c.conter(pos, raio)
		if dentro.distance_to(pos) > 1.0:
			pos = dentro
			t = dur
		_prender()
	elif tipo == "cura":
		vida = minf(vida_max, vida + vida_max * float(forma["frac"]) * dt / dur)
		if cura_dano > vida_max * 0.05:
			c.ev("interrompeu", {"pos": pos})
			atordoar(1.6)
			return
	elif tipo == "oculto":
		pos = pos.move_toward(c.h.pos, 300.0 * dt)
	else:
		var fa := forma_acerto()
		if not fa.is_empty() and not bateu and Formas.pega(fa, pos, dir, c.h.pos, 16.0):
			var escapou: bool = tipo == "anel" and regra_t == "cepo" and Formas.coberto(pos, c.h.pos, c.pilares)
			if not escapou:
				bateu = c.ferir_heroi(golpe["dano"], {"nome": golpe["nome"], "de": pos, "st": golpe.get("st", ""), "perto": tipo == "cone"})
				if bateu and forma.get("rouba", false):
					_roubar()
	if t >= dur:
		if tipo == "oculto":
			c.marcar({"t": "circ", "raio": forma["raio"]}, c.h.pos, Vector2.RIGHT, 0.7, golpe["dano"], golpe["nome"], golpe.get("st", ""))
			pos = c.conter(c.h.pos + Vector2.from_angle(c.rng.randf() * TAU) * 60.0, raio)
		if regra_t == "eco" or (regra_t == "coracao" and fase == 2):
			var fe := forma_acerto()
			if not fe.is_empty():
				c.marcar(fe, pos, dir, r("s", 2.0), float(golpe["dano"]) * 0.6, golpe["nome"] + " (eco)")
			elif tipo == "investida":
				c.marcar({"t": "linha", "comp": origem.distance_to(pos), "larg": forma["larg"]}, origem, dir, r("s", 2.0), float(golpe["dano"]) * 0.6, golpe["nome"] + " (eco)")
		_ir("recup")


func _bater_no_pilar() -> void:
	if regra_t == "armadura":
		ativa_t = r("dur", 8.0)
	if regra_t == "corrente":
		limite_corrente = maxf(150.0, limite_corrente - 110.0)
	c.ferir_monstro(vida_max * 0.03, 0.0, {"tipo": "sistema", "de": pos})
	if estado != "morto":
		atordoar(3.0)


# ---------------------------------------------------------------- sofrer

func alvo_valido() -> bool:
	return not estado in ["morto", "sumido", "desfeito"] and not (estado == "ativo" and golpe.get("forma", {}).get("t", "") == "oculto")


func lado(de: Vector2) -> String:
	var a := absf(dir.angle_to(de - pos))
	if a < deg_to_rad(55.0):
		return "frente"
	return "costas" if a > deg_to_rad(125.0) else "flanco"


## Frente, costas e flancos correspondem às três partes.
func parte_atingida(de: Vector2) -> int:
	return {"frente": 0, "costas": 1, "flanco": 2}[lado(de)]


func filtrar(dano: float, post: float, tipo: String, de: Vector2) -> Dictionary:
	var out := {"dano": dano, "post": post}
	if tipo == "sistema":
		return out
	var red := 0.0
	var direto := tipo in ["leve", "pesado", "ativa"]
	match regra_t:
		"armadura":
			red = r("v") if ativa_t <= 0.0 else 0.0
		"coracao":
			red = 0.6 if fase == 1 and ativa_t <= 0.0 else 0.0
		"luz":
			red = 0.0 if c.perto_da_luz(pos) else r("v")
		"objetos_armadura":
			red = r("v") if _objetos(regra["obj"]) > 0 else 0.0
		"casca":
			red = r("v") if lado(de) == "frente" and estado != "atordoado" else 0.0
		"papo":
			if estado == "recup":
				out["dano"] *= r("v", 2.0)
			else:
				red = 1.0 - r("fora", 0.65)
		"formas":
			if (tipo == "leve" and not forma_b) or (tipo == "pesado" and forma_b):
				red = 0.65
		"espinhos":
			if direto and lado(de) == "frente" and c.h.pos.distance_to(pos) < 150.0:
				c.ferir_heroi(minf(14.0, dano * r("v")), {"nome": "Espinhos", "de": pos})
		"escudo_vivo":
			if escudo_vivo > 0.0:
				escudo_vivo -= dano * (2.2 if tipo == "pesado" else 1.0)
				out["dano"] = dano * 0.08
				out["post"] = post * 0.3
				out["armadura"] = true
				if escudo_vivo <= 0.0:
					rt = 0.0
					c.ev("escudo_quebrou", {"pos": pos})
				return out
		"repete":
			if tipo in ["leve", "pesado"] and estado != "atordoado":
				tipo_n = tipo_n + 1 if tipo == tipo_ant else 1
				tipo_ant = tipo
				if tipo_n > int(r("max", 2.0)):
					tipo_n = 0
					out["aparou"] = true
					if estado == "andar" or estado == "recup":
						golpe = f["ataques"][0]
						travou = false
						_ir("preparo")
						t = tempo_preparo() * 0.35
					return out
		"jogador":
			if direto and estado == "andar" and c.rng.randf() < 0.3:
				out["aparou"] = true
				pos = c.conter(pos + (pos - c.h.pos).normalized().rotated(0.6 * volta) * 110.0, raio)
				return out
	if red > 0.0 and estado != "atordoado":
		out["dano"] *= 1.0 - red
		out["armadura"] = true
	elif red > 0.0:
		out["dano"] *= 1.0 - red * 0.4
	cura_dano += out["dano"]
	if estado == "entrada" or estado == "transicao":
		out["dano"] *= 0.5
	return out


func ferir_parte(i: int, dano: float) -> void:
	var p: Dictionary = partes[i]
	if p["quebrada"]:
		return
	p["vida"] -= dano
	if p["vida"] <= 0.0:
		p["quebrada"] = true
		c.ev("parte_quebrou", {"pos": pos, "i": i, "nome": p["nome"], "cor": p["cor"]})
		ferir_postura(30.0)
		c.poderes.ao_quebrar_parte()


func ferir_postura(v: float) -> void:
	if estado in ["atordoado", "morto", "transicao"]:
		return
	postura -= v
	postura_t = 0.0
	if postura <= 0.0:
		postura = 0.0
		c.ev("postura", {"pos": pos})
		atordoar(2.5)
		c.poderes.ao_quebrar_postura()


func atordoar(s: float) -> void:
	if estado == "morto":
		return
	atordoa = s
	_ir("atordoado")


## Controle vindo do herói. Guardiões resistem.
func parar(s: float) -> void:
	if estado in ["atordoado", "morto", "transicao", "entrada"]:
		return
	atordoar(s * (0.25 if guardiao else 1.0))


func confundir(s: float) -> void:
	confuso = maxf(confuso, s * (0.4 if guardiao else 1.0))


func empurrar(v: Vector2) -> void:
	pos = c.conter(pos + v * (0.3 if guardiao else 1.0), raio)


func por_status(s: String, dur: float) -> void:
	status[s] = maxf(float(status.get(s, 0.0)), dur)


func _status(dt: float) -> void:
	for s in status.keys():
		status[s] -= dt
		var dps := 0.0
		match s:
			"queima":
				dps = 7.0 + c.attr("queima")
			"sangra", "veneno":
				dps = 6.0
		if dps > 0.0 and alvo_valido():
			vida -= dps * dt
			c.dano_causado += dps * dt
			checar_vida()
		if estado == "morto":
			return
		if status[s] <= 0.0:
			status.erase(s)


func checar_vida() -> void:
	if estado == "morto" or estado == "desfeito":
		return
	if vida <= 0.0:
		vida = 0.0
		if regra_t == "remonta" and vezes < int(r("vezes", 1.0)):
			vezes += 1
			_ir("desfeito")
			c.criar_objeto("nucleo", pos, 70.0, 24.0)
			c.ev("desfez", {"pos": pos})
			return
		_ir("morto")
		c.venceu()
		return
	var nova := 3 if vida < vida_max * 0.25 else 2 if vida < vida_max * 0.6 else 1
	if nova > fase:
		fase = nova
		_ir("transicao")
		c.ev("fase", {"n": fase, "pos": pos})
		c.empurrao_de_fase()


func ao_ferir_heroi(d: float) -> void:
	if regra_t == "suga":
		vida = minf(vida_max, vida + d * r("v", 1.0))


func fator_dano() -> float:
	var v := 1.0 + bonus_dano
	if regra_t == "furia":
		v += r("v") * (1.0 - vida / vida_max)
	if regra_t == "calor":
		v += 0.25 * rt / r("s", 20.0)
	if partes[0]["quebrada"]:
		v *= 0.85
	return v


func reflete() -> bool:
	return regra_t == "refletor" and not estado in ["recup", "atordoado"]


# ---------------------------------------------------------------- regras próprias

func _objetos(tipo: String) -> int:
	var n := 0
	for o in c.objetos:
		if o["tipo"] == tipo:
			n += 1
	return n


func _espalhar(tipo: String, n: int, vida_o: float, raio_o := 26.0) -> void:
	for i in n:
		c.criar_objeto(tipo, c.ponto_livre(), vida_o * (1.0 + 0.06 * (c.andar - 1)), raio_o)


func _preparar_regra() -> void:
	match regra_t:
		"devora":
			_espalhar("monte", int(r("n", 4)), 45.0)
		"ladrao":
			_espalhar("ninho", 1, 70.0)
		"eletrica":
			for i in int(r("n", 3)) - 1:
				c.pocas.append({"pos": c.ponto_livre(150.0), "raio": 90.0, "aviso": 0.0, "choque": 0.0})
		"sombras":
			_espalhar("sombra", int(r("n", 2)), 20.0, raio)
		"objetos_cura", "objetos_armadura":
			_espalhar(regra["obj"], int(r("n", 3)), 55.0)
		"escudo_vivo":
			escudo_vivo = r("v", 90.0)
		"encolhe":
			var s: Rect2 = c.sala
			for p in [Vector2(130, 130), Vector2(s.size.x - 130, 130), Vector2(130, s.size.y - 130), Vector2(s.size.x - 130, s.size.y - 130)]:
				c.criar_objeto("ancora", s.position + p, 60.0)
		"corrente":
			limite_corrente = r("raio", 360.0)


func _regra(dt: float) -> void:
	rt += dt
	if ativa_t > 0.0:
		ativa_t -= dt
	match regra_t:
		"armadura", "coracao":
			if c.poca_em(pos) >= 0 and ativa_t <= 0.0:
				ativa_t = r("dur", 8.0)
				c.ev("armadura_caiu", {"pos": pos})
			if regra_t == "coracao":
				_regra_coracao()
		"devora":
			if rt > 9.0 and estado == "andar" and _objetos("monte") > 0:
				for o in c.objetos:
					if o["tipo"] == "monte":
						_mover((o["pos"] - pos).normalized() * vel_base * 1.3, dt)
						if pos.distance_to(o["pos"]) < raio + 34.0:
							c.objetos.erase(o)
							bonus_dano += r("v", 0.05)
							raio += 2.0
							vida = minf(vida_max, vida + vida_max * 0.04)
							rt = 0.0
							c.ev("comeu", {"pos": pos})
						break
		"rastro":
			if rt > 0.7 and movendo:
				rt = 0.0
				c.zonas.append({"pos": pos, "raio": 34.0, "t": 5.0, "dps": 2.0, "st": regra["st"], "de": "m", "acum": 0.0, "nome": "Rastro"})
		"eletrica":
			if rt > 7.0:
				rt = 0.0
				for p in c.pocas:
					p["aviso"] = 1.1
				c.ev("aviso", {"nome": "Água carregada", "forma": "circ", "pos": pos, "dur": 1.1})
		"formas":
			if rt > r("s", 8.0):
				rt = 0.0
				forma_b = not forma_b
				c.ev("forma", {"pos": pos, "b": forma_b})
		"some":
			if rt > r("s", 9.0) and estado == "andar":
				rt = 0.0
				_ir("sumido")
				c.ev("sumiu", {"pos": pos})
		"sombras":
			_mover_sombras(dt)
		"objetos_cura":
			var n := _objetos(regra["obj"])
			if n > 0 and vida < vida_max:
				vida = minf(vida_max, vida + vida_max * r("v", 0.004) * 0.45 * n * dt)
			if n < int(r("n")) and rt > 24.0:
				rt = 0.0
				_espalhar(regra["obj"], 1, 55.0)
		"objetos_armadura":
			if _objetos(regra["obj"]) > 0:
				rt = 0.0
			elif rt > r("s", 20.0):
				rt = 0.0
				_espalhar(regra["obj"], int(r("n")), 55.0)
				c.ev("armadura_voltou", {"pos": pos})
		"corrente":
			if rt > 14.0:
				rt = 0.0
				limite_corrente = minf(r("raio"), limite_corrente + 110.0)
		"escudo_vivo":
			if escudo_vivo <= 0.0 and rt > r("s", 13.0):
				escudo_vivo = r("v", 90.0)
				c.ev("armadura_voltou", {"pos": pos})
		"sela":
			if rt > r("s", 10.0):
				rt = 0.0
				c.poderes.trancar(-1, 6.0)
		"calor":
			if c.poca_em(pos) >= 0:
				rt = maxf(0.0, rt - 9.0 * dt)
			elif rt > r("s", 22.0):
				rt = 0.0
				c.marcar({"t": "circ", "raio": 300.0}, pos, dir, 1.6, 50.0, "Explosão de calor", "queima")
		"encolhe":
			var alvo_m := 45.0 * _objetos("ancora") * clampf(c.tempo / 40.0, 0.0, 1.0)
			c.margem = move_toward(c.margem, alvo_m, 40.0 * dt)
		"chuva":
			if rt > r("s", 7.0):
				rt = 0.0
				_chover(int(r("n", 5)), 20.0, "O teto cai")
		"mare":
			_mare()
		"marca":
			if rt > r("s", 8.0):
				rt = 0.0
				c.marcar({"t": "circ", "raio": 80.0}, c.h.pos, Vector2.RIGHT, 2.0, 28.0, "Marca", "", true)
		"jogador":
			if vida < vida_max * 0.5 and bebidas < int(r("frascos", 1.0)) and estado == "andar" and rt > 12.0:
				rt = 0.0
				bebidas += 1
				golpe = {"id": "beber", "nome": "Beber Frasco", "preparo": 0.5, "ativo": 1.4, "recup": 0.6, "dano": 0, "forma": {"t": "cura", "frac": 0.12}, "fase": 1}
				cura_dano = 0.0
				_ir("preparo")
				c.ev("aviso", {"nome": "Beber Frasco", "forma": "cura", "pos": pos, "dur": 0.5})


func _mare() -> void:
	# metade do tempo só o centro é seguro; na outra metade, só a borda
	if rt > r("s", 8.0):
		rt = 0.0
		mare_alta = not mare_alta
		var centro: Vector2 = c.sala.get_center()
		if mare_alta:
			c.marcar({"t": "anel", "ri": 270.0, "re": 900.0}, centro, Vector2.RIGHT, 2.2, 26.0, "Maré")
		else:
			c.marcar({"t": "circ", "raio": 290.0}, centro, Vector2.RIGHT, 2.2, 26.0, "Maré")


func _regra_coracao() -> void:
	# cada fase lembra uma regra que o jogador já aprendeu
	if fase == 1 and rt > 9.0:
		rt = 0.0
		_chover(5, 22.0, "O teto cai")
		if ativa_t <= 0.0:
			ativa_t = 5.0
			c.ev("armadura_caiu", {"pos": pos})
	elif fase == 3 and rt > 8.0:
		rt = 0.0
		mare_alta = not mare_alta
		if mare_alta:
			c.marcar({"t": "anel", "ri": 230.0, "re": 900.0}, pos, Vector2.RIGHT, 2.0, 30.0, "Batida do Coração")
		else:
			c.marcar({"t": "circ", "raio": 260.0}, pos, Vector2.RIGHT, 2.0, 30.0, "Batida do Coração")


func _mover_sombras(dt: float) -> void:
	for o in c.objetos:
		if o["tipo"] == "sombra":
			var v: Vector2 = c.h.pos - o["pos"]
			if v.length() > 120.0:
				o["pos"] = c.conter(o["pos"] + (v.normalized() + v.normalized().orthogonal() * (0.7 if o["id"] % 2 == 0 else -0.7)) * vel_base * 0.8 * dt, raio)
	if rt > 6.0 and estado == "andar":
		rt = 0.0
		var ss: Array = c.objetos.filter(func(o): return o["tipo"] == "sombra")
		if ss.size() < int(r("n", 2)):
			_espalhar("sombra", 1, 20.0, raio)
		elif not ss.is_empty():
			var s: Dictionary = ss[c.rng.randi() % ss.size()]
			var p: Vector2 = s["pos"]
			s["pos"] = pos
			pos = p


func _emergir() -> void:
	c.marcar({"t": "circ", "raio": 105.0}, c.h.pos, Vector2.RIGHT, 0.75, 26.0, "Emboscada")
	pos = c.conter(c.h.pos + Vector2.from_angle(c.rng.randf() * TAU) * 40.0, raio)
	golpe = f["ataques"][0]
	_ir("recup")
	c.ev("surgiu", {"pos": pos})


func _remontar() -> void:
	for o in c.objetos.duplicate():
		if o["tipo"] == "nucleo":
			c.objetos.erase(o)
	vida = vida_max * r("frac", 0.35)
	postura = postura_max
	_ir("transicao")
	c.ev("remontou", {"pos": pos})


func _roubar() -> void:
	var i: int = c.poderes.trancar(-1, 999.0 if regra_t == "ladrao" and _objetos("ninho") > 0 else 7.0)
	if i >= 0:
		roubadas.append(i)
		c.ev("roubou", {"i": i})


func _apagar_tocha() -> void:
	var acesas: Array = c.tochas.filter(func(x): return x["acesa"])
	if acesas.size() <= 1:
		return
	var a: Dictionary = acesas[c.rng.randi() % acesas.size()]
	a["acesa"] = false
	c.ev("tocha", {"pos": a["pos"], "acesa": false})


func ao_acender() -> void:
	if regra_t == "luz":
		c.ferir_monstro(vida_max * 0.03, 25.0, {"tipo": "sistema", "de": pos})


func ao_quebrar_objeto(o: Dictionary) -> void:
	match String(o["tipo"]):
		"nucleo":
			vezes = 99
			estado = "atordoado"
			vida = 0.0
			checar_vida()
		"ninho":
			c.poderes.destrancar()
			ferir_postura(60.0)
		"sombra":
			c.marcar({"t": "circ", "raio": 80.0}, o["pos"], Vector2.RIGHT, 0.6, 14.0, "Sombra falsa")
		_:
			ferir_postura(20.0)
			if regra_t == "objetos_armadura" and _objetos(regra["obj"]) == 0:
				c.ev("armadura_caiu", {"pos": pos})
				atordoar(2.0)


# ---------------------------------------------------------------- para quem desenha

## Texto curto e se o momento é bom para bater.
func sinal() -> Array:
	match estado:
		"atordoado":
			return ["ABERTO", true]
		"desfeito":
			return ["QUEBRE O NÚCLEO", true]
		"sumido":
			return ["SUMIU", false]
	match regra_t:
		"armadura", "coracao":
			if regra_t == "armadura" or fase == 1:
				return ["ENDURECIDO", false] if ativa_t <= 0.0 else ["VULNERÁVEL", true]
		"luz":
			return ["NA LUZ", true] if c.perto_da_luz(pos) else ["NO ESCURO", false]
		"objetos_armadura":
			return ["PROTEGIDO", false] if _objetos(regra["obj"]) > 0 else ["VULNERÁVEL", true]
		"escudo_vivo":
			return ["ESCUDO", false] if escudo_vivo > 0.0 else ["VULNERÁVEL", true]
		"formas":
			return ["USE GOLPE LEVE", true] if forma_b else ["USE GOLPE PESADO", true]
		"papo":
			return ["PAPO CHEIO", true] if estado == "recup" else ["", false]
		"calor":
			return ["ESQUENTANDO", false] if rt > r("s", 20.0) * 0.6 else ["", false]
		"refletor":
			return ["REFLETE", false] if reflete() else ["", false]
	return ["", false]


func avisos() -> Array:
	if estado != "preparo":
		return []
	var forma: Dictionary = golpe["forma"]
	var prog := clampf(t / tempo_preparo(), 0.0, 1.0)
	var base := {"id": -1, "pos": pos, "dir": dir, "prog": prog}
	match String(forma["t"]):
		"cone":
			base["forma"] = forma
		"investida":
			base["forma"] = {"t": "linha", "comp": forma["comp"], "larg": float(forma["larg"]) + raio}
		"salto":
			base["forma"] = {"t": "circ", "raio": forma["raio"]}
			base["pos"] = alvo
		"anel":
			base["forma"] = forma
		"zona":
			base["forma"] = {"t": "circ", "raio": forma["raio"]}
			base["pos"] = alvo
		"proj":
			base["forma"] = {"t": "linha", "comp": 260.0, "larg": 34.0}
		_:
			return []
	return [base]

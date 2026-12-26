extends RefCounted
## Joga sozinho: serve para os testes e para a demonstração. Vê só o que um jogador vê:
## marcas no chão, posição do monstro, objetos e o próprio fôlego.

const Formas := preload("res://nucleo/formas.gd")

var habil := 1.0          # chance de reagir a cada golpe
var visto := {}
var espera := 0.0


func comando(c: RefCounted) -> Dictionary:
	var cmd: Dictionary = c.COMANDO_VAZIO.duplicate()
	var h = c.h
	var m = c.m
	espera -= c.PASSO
	var alvo: Vector2 = m.pos
	var raio: float = m.raio
	# objetos que sustentam o monstro vêm primeiro
	var melhor := INF
	for o in c.objetos:
		if o["tipo"] in ["sombra"]:
			continue
		var d: float = o["pos"].distance_to(h.pos)
		if d < melhor and (o["tipo"] == "nucleo" or d < 420.0 or m.regra_t == "objetos_armadura"):
			melhor = d
			alvo = o["pos"]
			raio = o["raio"]
	if m.regra_t == "luz" and melhor == INF and not c.perto_da_luz(m.pos):
		for t in c.tochas:
			if not t["acesa"]:
				alvo = t["pos"]
				raio = 20.0
	var v: Vector2 = alvo - h.pos
	cmd["mira"] = v.normalized() if v != Vector2.ZERO else Vector2.RIGHT
	# perigo: sai da marca; se não der tempo, esquiva
	for a in c.avisos():
		if not Formas.pega(a["forma"], a["pos"], a["dir"], h.pos, 24.0):
			continue
		var chave: String = str(a["id"]) + m.ultimo + str(m.repetiu)
		if not visto.has(chave):
			visto[chave] = c.rng.randf() < habil
		if not visto[chave]:
			continue
		var fuga: Vector2 = (h.pos - a["pos"]).normalized()
		match String(a["forma"]["t"]):
			"cone", "linha":
				var lado: Vector2 = a["dir"].orthogonal()
				fuga = lado * (1.0 if lado.dot(h.pos - a["pos"]) >= 0.0 else -1.0)
			"anel":
				fuga = -fuga
		if fuga == Vector2.ZERO:
			fuga = Vector2.RIGHT
		cmd["mover"] = fuga
		if a["prog"] > 0.86 and h.estado in ["livre", "leve", "pesado"]:
			cmd["esquiva"] = true
		return cmd
	for p in c.projeteis:
		if p["de"] == "m" and p["pos"].distance_to(h.pos) < 80.0 and c.rng.randf() < 0.25 * habil:
			cmd["mover"] = p["vel"].normalized().orthogonal()
			cmd["esquiva"] = true
			return cmd
	if h.vida < h.vida_max * 0.4 and h.frascos > 0 and v.length() > 190.0:
		cmd["frasco"] = true
	var longe: bool = c.Armas.ARMAS[h.raca]["leve"][5]["t"] == "proj"
	var alcance: float = 300.0 if longe else raio + float(c.Armas.ARMAS[h.raca]["leve"][5]["raio"]) - 24.0
	if h.folego < 32.0 and v.length() < 260.0:
		cmd["mover"] = -v.normalized()
		return cmd
	if h.vida < h.vida_max * 0.4 and h.frascos > 0 and v.length() <= 190.0:
		cmd["mover"] = -v.normalized()
		return cmd
	for z in c.zonas:
		if z["de"] == "m" and z["pos"].distance_to(h.pos) < float(z["raio"]) + 10.0:
			cmd["mover"] = (h.pos - z["pos"]).normalized()
			return cmd
	if v.length() > alcance:
		cmd["mover"] = v.normalized()
	elif espera <= 0.0 and h.folego > 30.0:
		var aberto: bool = m.estado in ["atordoado", "recup"]
		var alterna: bool = m.regra_t in ["repete", "formas"] and ((m.regra_t == "repete" and h.combo % 2 == 1) or (m.regra_t == "formas" and not m.forma_b))
		if (aberto and h.folego > 60.0) or alterna:
			cmd["pesado"] = true
		else:
			cmd["leve"] = true
	if m.alvo_valido() and v.length() < 230.0 and c.rng.randf() < 0.03:
		cmd["ativa"] = [0, 1, 2, 10, 11][c.rng.randi() % 5]
	return cmd

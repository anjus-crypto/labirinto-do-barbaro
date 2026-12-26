extends Node3D
## O que se vê: câmera fixa a 45 graus, luzes e o lugar atual (covil, labirinto, treino ou cidade).
## Só apresenta. Quem manda são as posições 2D do jogo: 100 px = 1 metro, y do jogo = z daqui.

const Arte := preload("res://visao/arte.gd")
const Humano := preload("res://visao/humano3d.gd")
const Mon := preload("res://visao/monstro3d.gd")
const Lugares := preload("res://visao/lugares3d.gd")
const Armas := preload("res://nucleo/armas.gd")
const M := 0.01
const PERIGO := Color("ff6a2a")
const LUZES := 5
## Segundos para os olhos se acostumarem ao escuro.
const ADAPTA := {"anao": 2.5, "fera": 3.5, "fada": 4.5, "draconico": 5.5, "barbaro": 7.0, "humano": 8.0}

var main: Node
var cam: Camera3D
var amb: Environment
var sol: DirectionalLight3D
var luz_heroi: OmniLight3D
var luzes: Array = []           # poucas luzes, sempre levadas às tochas mais próximas
var fontes: Array = []          # [{pos: Vector3, cor, alcance, acesa}]
var cena: Node3D
var efeitos: Node3D
var modo := ""
var heroi: Humano
var heroi_raca := ""
var foco := Vector3.ZERO
var limites := Rect2()
var tremor := 0.0
var forca_tremor := 1.0
var clarao := true
var brilho := 0.0               # brilho mínimo escolhido nas opções
var reforcar := false
var adaptado := 0.0
var tempo := 0.0

# covil
var c: RefCounted
var monstro: Mon
var pecas := {}                 # peças vivas da cena: chave -> nó
var marcas := {}
var arco_cor := Color.WHITE
var jatos: Array = []
var negado_t := -9.0
var jato_i := 0
var sinal: Label3D

# labirinto e cidade
var bonecos := {}               # nó 2D -> nó 3D
var predios: Array = []         # [{no, rect}]
var folhas := {}


func _ready() -> void:
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.rotation_degrees = Vector3(-45, 0, 0)
	cam.size = 7.5
	cam.near = 0.1
	cam.far = 60.0
	add_child(cam)
	cam.current = true
	var we := WorldEnvironment.new()
	amb = Environment.new()
	amb.background_mode = Environment.BG_COLOR
	amb.background_color = Color("07070b")
	amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment = amb
	add_child(we)
	sol = DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-52, 32, 0)
	add_child(sol)
	luz_heroi = OmniLight3D.new()
	luz_heroi.light_color = Color("ffd9a8")
	luz_heroi.omni_attenuation = 1.2
	add_child(luz_heroi)
	for i in LUZES:
		var l := OmniLight3D.new()
		l.light_color = Color("ff9a4a")
		l.omni_attenuation = 1.1
		add_child(l)
		luzes.append(l)
	efeitos = Node3D.new()
	add_child(efeitos)
	for i in 10:
		jatos.append(_novo_jato())
	visible = false


static func v3(p: Vector2, y := 0.0) -> Vector3:
	return Vector3(p.x * M, y, p.y * M)


# ---------------------------------------------------------------- trocar de lugar

func _trocar(novo: String) -> void:
	if cena != null:
		cena.queue_free()
	cena = Node3D.new()
	add_child(cena)
	for f in efeitos.get_children():
		if not f in jatos:
			f.queue_free()
	modo = novo
	pecas = {}
	marcas = {}
	bonecos = {}
	predios = []
	folhas = {}
	fontes = []
	monstro = null
	c = null
	adaptado = 0.0
	tremor = 0.0
	visible = novo != ""


func apagar() -> void:
	_trocar("")


func por_heroi(raca: String, armado: bool) -> void:
	var chave := "%s|%s" % [raca, armado]
	if heroi != null and chave == heroi_raca:
		return
	if heroi != null:
		heroi.queue_free()
	heroi = Humano.new()
	add_child(heroi)
	heroi.montar(raca)
	if not armado:
		heroi.desarmar()
	heroi_raca = chave


func _luz(ambiente: Color, energia: float, cor_sol: Color, forca_sol: float) -> void:
	amb.ambient_light_color = ambiente
	amb.ambient_light_energy = energia + brilho
	sol.light_color = cor_sol
	sol.light_energy = forca_sol


func labirinto(andar: int) -> void:
	_trocar("labirinto")
	por_heroi(main.player.race, true)
	limites = main.arena.grow(30.0)
	Lugares.labirinto(self, main, andar)
	_luz(Color("2b3350"), 0.55, Color("8fa0d0"), 0.25)
	foco = v3(main.player.global_position)
	cam.size = 7.5


func treino() -> void:
	_trocar("treino")
	por_heroi(main.player.race, true)
	limites = main.arena.grow(30.0)
	Lugares.treino(self, main)
	_luz(Color("9a90a0"), 0.8, Color("fff0d0"), 0.9)
	foco = v3(main.player.global_position)
	cam.size = 7.5


func cidade() -> void:
	_trocar("cidade")
	por_heroi(main.player.race, false)
	limites = Rect2(Vector2.ZERO, main.city.size).grow(90.0)
	Lugares.cidade(self, main)
	foco = v3(main.player.global_position)
	cam.size = 7.0


func covil(combate: RefCounted, andar: int) -> void:
	_trocar("covil")
	c = combate
	por_heroi(c.h.raca, true)
	limites = c.sala.grow(40.0)
	Lugares.covil(self, c, andar)
	monstro = Mon.new()
	cena.add_child(monstro)
	monstro.montar(c.m.f)
	monstro.position = v3(c.m.pos)
	sinal = _rotulo("", 34, Color.WHITE)
	cena.add_child(sinal)
	heroi.position = v3(c.h.pos)
	foco = heroi.position
	_luz(Color("39415c"), 0.75, Color("b8c4e8"), 0.45)


# ---------------------------------------------------------------- quadro a quadro

func atualizar(dt: float) -> void:
	if modo == "" or heroi == null:
		return
	tempo += dt
	match modo:
		"covil":
			_ver_covil(dt)
		_:
			_ver_mapa(dt)
	_ver_luzes(dt)
	_ver_camera(dt)


func _ver_camera(dt: float) -> void:
	var alvo := heroi.position
	var tam := 7.0 if modo == "cidade" else 7.5
	if modo == "covil":
		var v := monstro.position - heroi.position
		v.y = 0.0
		alvo += (v * 0.35).limit_length(2.5)
		tam = clampf(5.6 + v.length() * 0.42, 7.5, 9.0)
	cam.size = lerpf(cam.size, tam, 1.0 - exp(-2.5 * dt))
	foco = foco.lerp(alvo, 1.0 - exp(-8.0 * dt))
	# mostra um pouco além das paredes, sem deixar a tela no vazio
	var vista := get_viewport().get_visible_rect().size
	var mx := cam.size * vista.x / maxf(1.0, vista.y) * 0.5
	var mz := cam.size * 0.5 / sin(PI / 4.0)
	var r := Rect2(limites.position * M, limites.size * M)
	foco.x = _prender(foco.x, r.position.x + mx, r.end.x - mx)
	foco.z = _prender(foco.z, r.position.y + mz - 0.6, r.end.y - mz + 0.6)
	foco.y = 0.0
	cam.position = foco + Vector3(0, 1, 1).normalized() * 20.0
	tremor = move_toward(tremor, 0.0, 30.0 * dt)
	cam.h_offset = randf_range(-1, 1) * tremor * M * forca_tremor
	cam.v_offset = randf_range(-1, 1) * tremor * M * forca_tremor


func _prender(v: float, a: float, b: float) -> float:
	return (a + b) * 0.5 if a > b else clampf(v, a, b)


func _ver_luzes(dt: float) -> void:
	var perto := fontes.filter(func(f): return f["acesa"])
	perto.sort_custom(func(a, b): return a["pos"].distance_squared_to(foco) < b["pos"].distance_squared_to(foco))
	for i in LUZES:
		var l: OmniLight3D = luzes[i]
		l.visible = i < perto.size() and perto[i]["pos"].distance_to(foco) < 12.0
		if l.visible:
			var f: Dictionary = perto[i]
			l.position = f["pos"]
			l.light_color = f["cor"]
			l.omni_range = f["alcance"]
			l.light_energy = float(f.get("forca", 1.4)) * (1.0 + 0.1 * sin(tempo * 9.0 + f["pos"].x * 7.0) * cos(tempo * 5.3 + i))
	for k in folhas:   # chamas tremem
		if is_instance_valid(k):
			k.scale.y = float(folhas[k]) * (1.0 + 0.18 * sin(tempo * 11.0 + k.get_instance_id() % 7))
	# no escuro os olhos se acostumam; luz forte desfaz isso
	if modo == "labirinto":
		var claro: bool = not perto.is_empty() and perto[0]["pos"].distance_to(heroi.position) < 2.2
		var alvo := 0.0 if claro else 1.0
		var base: String = main.player.base_race()
		adaptado = move_toward(adaptado, alvo, dt / (0.8 if claro else float(ADAPTA.get(base, 7.0))))
		luz_heroi.omni_range = lerpf(2.4, 5.2, adaptado)
		luz_heroi.light_energy = lerpf(0.7, 1.15, adaptado)
		luz_heroi.light_color = Color("ffd9a8").lerp(Color("a8c0ff"), adaptado)
	elif modo == "cidade":
		_ceu()
	else:
		luz_heroi.omni_range = 2.6
		luz_heroi.light_energy = 0.7 if modo == "covil" else 0.0
	luz_heroi.position = heroi.position + Vector3(0, 1.5, 0.3)


## A hora do dia muda a cor do sol e acende as lanternas.
func _ceu() -> void:
	var h: float = main.hour()
	var dia := clampf(minf(h - 5.0, 20.0 - h) / 2.5, 0.0, 1.0)
	var tarde := clampf(1.0 - absf(h - 18.5) / 2.0, 0.0, 1.0) + clampf(1.0 - absf(h - 6.5) / 1.5, 0.0, 1.0)
	var luz_sol := Color("7f93d8").lerp(Color("fff2dc"), dia).lerp(Color("ff9d5c"), minf(1.0, tarde) * 0.65)
	_luz(Color("2c3560").lerp(Color("a9b0c4"), dia), lerpf(0.7, 0.62, dia), luz_sol, lerpf(0.22, 1.0, dia))
	luz_heroi.omni_range = 2.8
	luz_heroi.light_energy = (1.0 - dia) * 0.8
	for f in fontes:
		if f.has("noite"):
			f["acesa"] = dia < 0.6


# ---------------------------------------------------------------- covil

func _fase(t: float, dur: float) -> float:
	return clampf(t / maxf(0.03, dur), 0.0, 1.0)


func _pose(h) -> Dictionary:
	var e := {"estado": h.estado, "fase": h.fase, "vel": h.vel.length() * M, "combo": h.combo, "p": 0.0}
	match String(h.estado):
		"leve", "pesado":
			e["p"] = _fase(h.t, float(h.golpe.get(h.fase, 0.3)))
			e["graus"] = float(h.golpe["forma"].get("graus", 60.0))
		"esquiva":
			e["p"] = _fase(h.t, 0.45)
		"frasco":
			e["p"] = _fase(h.t, 1.0)
		"ativa":
			e["p"] = _fase(h.t, 0.35)
		"dano":
			e["p"] = _fase(h.t, 0.25)
	return e


func _ir_para(n: Node3D, p: Vector3, dt: float) -> void:
	n.position = p if n.position.distance_to(p) > 1.2 else n.position.lerp(p, 1.0 - exp(-45.0 * dt))


func _ver_covil(dt: float) -> void:
	var h = c.h
	var m = c.m
	_ir_para(heroi, v3(h.pos), dt)
	var dir: Vector2 = h.esq_dir if h.estado == "esquiva" else h.dir
	heroi.virar(dir, dt, 26.0)
	heroi.posar(_pose(h), dt if h.trava <= 0.0 else 0.0)
	heroi.visible = h.oculto_t <= 0.0 or fmod(tempo, 0.16) < 0.07
	_ir_para(monstro, v3(m.pos), dt)
	monstro.visible = m.estado != "sumido"
	monstro.virar(m.dir, dt)
	monstro.posar(m, dt if m.trava <= 0.0 else 0.0)
	var s: Array = m.sinal()
	monstro.endurecer(not s[1] and s[0] in ["ENDURECIDO", "PROTEGIDO", "ESCUDO"])
	sinal.text = s[0]
	sinal.modulate = Color("9dffb0") if s[1] else Color("ffc46a")
	sinal.position = monstro.position + Vector3(0, monstro.altura() + 0.35, 0)
	_ver_marcas()
	_ver_pecas(dt)
	_abaixar_pilares(dt)


## Avisos no chão: a borda aparece na hora e o miolo enche até o golpe sair.
## Pilar na frente do herói ou do monstro se abaixa para não esconder ninguém.
func _abaixar_pilares(dt: float) -> void:
	if not cena.has_meta("pilares"):
		return
	for n in cena.get_meta("pilares"):
		var tapa := false
		for q in [heroi.position, v3(c.m.pos)]:
			tapa = tapa or (absf(n.position.x - q.x) < 0.95 and n.position.z > q.z and n.position.z - q.z < 1.9)
		n.scale.y = lerpf(n.scale.y, 0.25 if tapa else 1.0, 1.0 - exp(-10.0 * dt))


func _ver_marcas() -> void:
	var vivos := {}
	for a in c.avisos():
		var id = "%s|%s" % [a["id"], a["forma"]["t"]]
		vivos[id] = true
		var forma: Dictionary = a["forma"]
		if not marcas.has(id):
			var n := Arte.no(cena)
			var forca := 1.0 if reforcar else 0.8
			var b := Arte.peca(n, Arte.marca_chao(forma, true), Arte.mat_plano(Color(1.0, 0.72, 0.4, forca)))
			var ch := Arte.peca(n, Arte.marca_chao(forma, false), Arte.mat_plano(Color(PERIGO, 0.62 if reforcar else 0.46)))
			var fundo := Arte.peca(n, ch.mesh, Arte.mat_plano(Color(PERIGO, 0.2 if reforcar else 0.13)))
			b.position.y = 0.032
			ch.position.y = 0.026
			fundo.position.y = 0.02
			marcas[id] = {"no": n, "miolo": ch, "borda": b, "forma": forma, "prog": -1.0}
		var q: Dictionary = marcas[id]
		var pr: float = clampf(float(a["prog"]), 0.02, 1.0)
		q["no"].position = v3(a["pos"])
		q["no"].rotation.y = atan2(a["dir"].x, a["dir"].y)
		match String(forma["t"]):
			"cone", "circ":
				q["miolo"].scale = Vector3(pr, 1, pr)
			"linha":
				q["miolo"].scale = Vector3(1, 1, pr)
			"anel":
				if pr - float(q["prog"]) > 0.05 or pr >= 1.0:
					q["miolo"].mesh = Arte.marca_chao(forma, false, pr)
					q["prog"] = pr
	for id in marcas.keys():
		if vivos.has(id):
			continue
		var q: Dictionary = marcas[id]
		marcas.erase(id)
		var n: Node3D = q["no"]
		if clarao:
			q["miolo"].scale = Vector3.ONE
			q["miolo"].material_override = Arte.mat_plano(Color(1, 0.95, 0.85, 0.75))
		get_tree().create_timer(0.08).timeout.connect(func(): if is_instance_valid(n): n.queue_free())


## Objetos soltos, tiros, zonas e aliados: cria o que surgiu, move, apaga o que sumiu.
func _ver_pecas(dt: float) -> void:
	var vivos := {}
	for o in c.objetos:
		var k := "o%d" % o["id"]
		vivos[k] = true
		if not pecas.has(k):
			pecas[k] = Lugares.objeto(self, o, c)
		_ir_para(pecas[k], v3(o["pos"]), dt)
	for i in c.projeteis.size():
		var p: Dictionary = c.projeteis[i]
		var k := "p%d%s%s" % [i, p.get("visual", "monstro"), p["de"]]
		vivos[k] = true
		if not pecas.has(k):
			pecas[k] = Lugares.tiro(cena, p, monstro.cor2)
		pecas[k].position = v3(p["pos"], 0.55)
		pecas[k].rotation.y = atan2(p["vel"].x, p["vel"].y)
	for i in c.zonas.size():
		var z: Dictionary = c.zonas[i]
		var k := "z%d%s%d" % [i, z["de"], int(z["raio"])]
		vivos[k] = true
		if not pecas.has(k):
			var cor := Color("ff7a3a") if z["de"] == "m" else Color("6fc8ff")
			var n := Arte.no(cena)
			Arte.peca(n, Arte.malha_chao(), Arte.mat_plano(Color(cor, 0.55), "mancha"), Vector3(0, 0.024, 0), Vector3(float(z["raio"]) * 0.027, 1, float(z["raio"]) * 0.027))
			Arte.peca(n, Arte.marca_chao({"t": "circ", "raio": z["raio"]}, true), Arte.mat_plano(Color(cor, 0.7)), Vector3(0, 0.03, 0))
			pecas[k] = n
		pecas[k].position = v3(z["pos"])
	for i in c.aliados.size():
		var a: Dictionary = c.aliados[i]
		var k := "a%s%s%d" % [a["tipo"], a["raca"], i]
		vivos[k] = true
		if not pecas.has(k):
			pecas[k] = Lugares.aliado(cena, a)
			pecas[k].position = v3(a["pos"])
		var n: Node3D = pecas[k]
		var vel := n.position.distance_to(v3(a["pos"])) / maxf(dt, 0.001)
		_ir_para(n, v3(a["pos"]), dt)
		if n is Humano:
			n.virar(a["dir"], dt)
			var b := float(a["bate"])
			n.posar({"estado": "leve" if b > 0.0 else "livre", "fase": "preparo" if b > 0.2 else "ativo" if b > 0.1 else "recup", "p": fmod(0.3 - b, 0.1) * 10.0, "vel": minf(vel, 2.5), "combo": 0, "graus": 90.0}, dt)
		else:
			n.rotation.y = lerp_angle(n.rotation.y, atan2(a["dir"].x, a["dir"].y), 0.2)
			n.position.y = absf(sin(tempo * 9.0)) * 0.08 if not a["longe"] else 0.6 + sin(tempo * 3.0) * 0.12
	for i in c.tochas.size():
		if i < fontes.size():
			fontes[i]["acesa"] = c.tochas[i]["acesa"]
			if fontes[i].has("chama"):
				fontes[i]["chama"].visible = c.tochas[i]["acesa"]
	for i in c.pocas.size():
		var p: Dictionary = c.pocas[i]
		var k := "agua%d" % i
		vivos[k] = true
		if not pecas.has(k):
			pecas[k] = Lugares.poca(cena, p)
		var brilha: float = 1.0 if float(p["choque"]) > 0.0 else 0.5 if float(p["aviso"]) > 0.0 else 0.0
		pecas[k].get_child(1).visible = brilha > 0.0
	if c.margem > 0.0:
		vivos["margem"] = true
		if not pecas.has("margem"):
			pecas["margem"] = Arte.no(cena)
		var g: Node3D = pecas["margem"]
		if absf(float(g.get_meta("v", 0.0)) - c.margem) > 6.0:
			g.set_meta("v", c.margem)
			for x in g.get_children():
				x.queue_free()
			var r := Rect2(c.sala.position * M, c.sala.size * M)
			var mg: float = c.margem * M
			for q in [Rect2(r.position, Vector2(r.size.x, mg)), Rect2(r.position.x, r.end.y - mg, r.size.x, mg), Rect2(r.position, Vector2(mg, r.size.y)), Rect2(r.end.x - mg, r.position.y, mg, r.size.y)]:
				var cc: Vector2 = q.get_center()
				Arte.peca(g, Arte.malha_chao(), Arte.mat_plano(Color(0.75, 0.12, 0.1, 0.4)), Vector3(cc.x, 0.018, cc.y), Vector3(q.size.x, 1, q.size.y))
	if c.m.estado == "sumido":
		vivos["cova"] = true
		if not pecas.has("cova"):
			pecas["cova"] = Arte.no(cena)
			Arte.sombra(pecas["cova"], c.m.raio * M * 1.4)
			for i in 5:
				Arte.bola(pecas["cova"], Arte.mat(Color("5a5048"), "rocha"), Vector3(cos(i * 1.3) * 0.22, 0.04, sin(i * 1.3) * 0.2), Vector3(0.2, 0.14, 0.2))
		pecas["cova"].position = v3(c.m.pos)
	for k in pecas.keys():
		if not vivos.has(k):
			pecas[k].queue_free()
			pecas.erase(k)


## Transforma um acontecimento da luta em imagem.
func evento(e: Dictionary) -> void:
	var p: Vector3 = v3(e["pos"], 0.5) if e.has("pos") else Vector3.ZERO
	match String(e["ev"]):
		"golpe_ativo":
			var g: Dictionary = c.h.golpe
			if g.has("forma") and String(g["forma"]["t"]) == "cone":
				_corte(v3(e["pos"]), e["dir"], g["forma"], Color(1, 0.96, 0.85, 0.75 if e["tipo"] == "pesado" else 0.5), 0.55)
		"acerto":
			var cor := Color("c9c9c9") if e["armadura"] else Color("ffd27a") if e["crit"] else Color("ff5a4a")
			if e["tipo"] != "sistema":
				monstro.piscar()
				var lado: Vector2 = (e["de"] - e["pos"]).normalized() * c.m.raio * 0.7
				jorro(v3(e["pos"] + lado, 0.6), cor, 6 if e["armadura"] else 12, 2.6)
		"aparou":
			jorro(p, Color("ffffff"), 14, 3.5)
			texto(p + Vector3(0, 0.9, 0), "APAROU", Color("ffffff"))
		"parte_quebrou":
			monstro.quebrar(int(e["i"]))
			jorro(p, {"rubra": Color("ff5a4a"), "azul": Color("5aa0ff"), "verde": Color("6ae07a")}[e["cor"]], 22, 3.6)
			texto(p + Vector3(0, 1.0, 0), "%s QUEBROU" % String(e["nome"]).to_upper(), Color("ffe08a"))
		"postura":
			anel(e["pos"], 120.0, Color("ffe08a"))
			jorro(p, Color("ffe08a"), 18, 3.0)
		"heroi_ferido":
			heroi.piscar()
			jorro(p, Color("d02a2a"), 10, 2.2)
		"esquiva":
			jorro(v3(e["pos"], 0.08), Color("8a8378"), 6, 1.2)
		"esquiva_perfeita":
			anel(e["pos"], 70.0, Color("9fd8ff"))
			texto(p + Vector3(0, 0.9, 0), "PERFEITA", Color("9fd8ff"))
		"golpe_monstro":
			var forma: Dictionary = c.m.golpe.get("forma", {})
			if String(e["forma"]) == "cone":
				_corte(v3(e["pos"]), e["dir"], forma, Color(1.0, 0.55, 0.25, 0.8), 0.45)
			elif String(e["forma"]) in ["salto", "anel"]:
				anel(e["pos"], float(forma.get("re", forma.get("raio", 120.0))), Color("ffb070"))
				jorro(v3(e["pos"], 0.1), Color("8a7a68"), 20, 3.4)
		"impacto":
			jorro(v3(e["pos"], 0.1), Color("c89a70"), 12, 2.6)
		"onda":
			anel(e["pos"], float(e["raio"]), Color("ffe6b0"))
		"rastro":
			for i in 4:
				jorro(v3(e["de"].lerp(e["ate"], i / 3.0), 0.3), Color("fff0c8"), 5, 1.0)
		"curou", "bebeu":
			jorro(heroi.position + Vector3(0, 0.6, 0), Color("6ae07a"), 12, 1.4)
		"buff", "coracao", "teimosia":
			anel(c.h.pos, 130.0, Color("ff8a4a"))
			jorro(heroi.position + Vector3(0, 0.6, 0), Color("ff8a4a"), 18, 2.6)
		"objeto_atingido":
			jorro(v3(e["pos"], 0.3), Color("cfc2a8"), 6, 1.8)
		"objeto_quebrou", "pilar", "desfez", "escudo_quebrou", "armadura_caiu":
			jorro(v3(e["pos"], 0.4), Color("a8a096"), 24, 3.2)
			if e["ev"] == "pilar" and cena.has_meta("pilares"):
				Lugares.derrubar(cena.get_meta("pilares")[int(e["i"])])
		"surgiu", "sumiu", "remontou", "fase", "forma":
			jorro(v3(e["pos"], 0.3), Color("6a5f78"), 22, 2.8)
			if e["ev"] == "fase":
				anel(e["pos"], 260.0, Color("ff7a4a"))
		"choque":
			anel(e["pos"], float(e["raio"]), Color("8ad0ff"))
		"interrompeu":
			texto(p + Vector3(0, 1.0, 0), "INTERROMPIDO", Color("9dffb0"))
		"tocha":
			jorro(v3(e["pos"], 1.1), Color("ff9a4a"), 10, 1.6)
		"negado":
			if tempo - negado_t < 0.9:
				return
			negado_t = tempo
			texto(heroi.position + Vector3(0, 1.4, 0), String(e["texto"]), Color("c8c8d0"))
		"venceu":
			for i in 3:
				jorro(v3(e["pos"], 0.3 + i * 0.3), Color("9a928a"), 26, 2.4 + i)
			anel(e["pos"], 300.0, Color("ffe8b0"))


## Rastro claro que segue o alcance exato do golpe.
func _corte(pos: Vector3, dir: Vector2, forma: Dictionary, cor: Color, altura: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := float(forma["raio"]) * M
	var meio := deg_to_rad(float(forma["graus"])) * 0.5
	Arte._arco(st, r * 0.62, r, -meio, meio)
	var mt := Arte.mat_plano(cor, "", true)
	var n := Arte.peca(efeitos, st.commit(), mt, pos + Vector3(0, altura, 0), Vector3.ONE, Vector3(0, atan2(dir.x, dir.y), 0))
	var tw := n.create_tween()
	tw.tween_property(mt, "albedo_color:a", 0.0, 0.16)
	tw.tween_callback(n.queue_free)


# ---------------------------------------------------------------- labirinto, treino e cidade

func _ver_mapa(dt: float) -> void:
	var p = main.player
	_ir_para(heroi, v3(p.global_position), dt)
	heroi.visible = true
	heroi.virar(p.facing, dt)
	var rola: bool = p.dodge_t > 0.0
	heroi.posar({"estado": "esquiva" if rola else "livre", "fase": "", "p": 1.0 - p.dodge_t / 0.3, "vel": 0.0 if rola else p.velocity.length() * M}, dt)
	if p.hurt_flash > 0.0:
		heroi.piscar()
	for g in ["npcs", "explorers", "pickups", "portal", "companions"]:
		for n in get_tree().get_nodes_in_group(g):
			if n.is_queued_for_deletion():
				continue
			if not bonecos.has(n):
				var novo: Node3D = Lugares.boneco(self, g, n, main)
				novo.position = v3(n.global_position)
				bonecos[n] = novo
			_ver_boneco(g, n, bonecos[n], dt)
	for n in bonecos.keys():
		if not is_instance_valid(n) or n.is_queued_for_deletion():
			bonecos[n].queue_free()
			bonecos.erase(n)
	# prédio na frente do herói se abaixa para não esconder ninguém
	for b in predios:
		var r: Rect2 = b["rect"]
		var alto: float = b["alto"]
		var z := heroi.position.z
		var tapa: bool = heroi.position.x > r.position.x - 0.2 and heroi.position.x < r.end.x + 0.2 and z < r.position.y + 0.2 and z > r.position.y - alto
		var n: Node3D = b["no"]
		n.scale.y = lerpf(n.scale.y, 0.22 if tapa else 1.0, 1.0 - exp(-9.0 * dt))
		n.visible = absf(r.get_center().x - foco.x) < 11.0 and absf(r.get_center().y - foco.z) < 11.0
	if modo == "labirinto" and main.maze != null:
		Lugares.ver_armadilhas(self, main.maze)
		Lugares.ver_portas(self, main, tempo)
	elif modo == "cidade":
		Lugares.ver_portal(self, main.portal_open(), tempo, dt)
	elif modo == "treino" and cena.has_meta("runa"):
		cena.get_meta("runa").text = main.story.rune_text()


func _ver_boneco(g: String, n: Node, b: Node3D, dt: float) -> void:
	var alvo := v3(n.global_position)
	b.visible = absf(alvo.x - foco.x) < 8.5 and absf(alvo.z - foco.z) < 8.0
	if not b.visible:
		b.position = alvo
		return
	var rot: Label3D = b.get_meta("rotulo") if b.has_meta("rotulo") else null
	if g in ["npcs", "explorers", "companions"]:
		var vel := b.position.distance_to(alvo) / maxf(dt, 0.001)
		_ir_para(b, alvo, dt)
		var olha: Vector2 = n.facing if g == "npcs" else (main.player.global_position - n.global_position)
		if g == "companions" and n.walk_dir != Vector2.ZERO:
			olha = n.walk_dir
		b.virar(olha, dt, 8.0)
		var falando: bool = main.state == "chat" and g == "npcs" and main.chat_npc == n.npc_id
		b.posar({"estado": "fala" if falando else "livre", "fase": "", "p": 0.0, "vel": minf(vel, 2.4) if vel > 0.12 else 0.0}, dt)
	else:
		_ir_para(b, alvo, dt)
		b.rotation.y += dt * (1.6 if g == "portal" else 0.8 if n.kind != "chest" else 0.0)
	if rot != null:
		rot.text = Lugares.rotulo_de(g, n, main)
		rot.modulate = Color("ffd866") if main.interact_target is Node and main.interact_target == n else Color(1, 1, 1, 0.92)


# ---------------------------------------------------------------- efeitos

func _novo_jato() -> CPUParticles3D:
	var j := CPUParticles3D.new()
	j.emitting = false
	j.one_shot = true
	j.explosiveness = 0.95
	j.lifetime = 0.5
	j.direction = Vector3.UP
	j.spread = 75.0
	j.gravity = Vector3(0, -7, 0)
	j.scale_amount_min = 0.5
	j.scale_amount_max = 1.3
	var malha := BoxMesh.new()
	malha.size = Vector3(0.06, 0.06, 0.06)
	j.mesh = malha
	j.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	j.material_override = mt
	efeitos.add_child(j)
	return j


func jorro(pos: Vector3, cor: Color, n: int, forca: float) -> void:
	var j: CPUParticles3D = jatos[jato_i]
	jato_i = (jato_i + 1) % jatos.size()
	j.position = pos
	j.amount = maxi(1, n)
	j.material_override.albedo_color = cor
	j.initial_velocity_min = forca * 0.4
	j.initial_velocity_max = forca
	j.restart()
	j.emitting = true


func anel(pos: Vector2, raio: float, cor: Color) -> void:
	if not visible:
		return
	var mt := Arte.mat_plano(Color(cor, 0.85), "", true)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	Arte._arco(st, 0.86, 1.0, 0.0, TAU)
	var n := Arte.peca(efeitos, st.commit(), mt, v3(pos, 0.06), Vector3(0.1, 1, 0.1))
	var tw := n.create_tween().set_parallel()
	tw.tween_property(n, "scale", Vector3(raio * M, 1, raio * M), 0.32).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(mt, "albedo_color:a", 0.0, 0.36)
	tw.chain().tween_callback(n.queue_free)


func _rotulo(t: String, tam: int, cor: Color) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.font_size = tam
	l.pixel_size = 0.0055
	l.outline_size = 10
	l.modulate = cor
	l.outline_modulate = Color(0, 0, 0, 0.9)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.render_priority = 10
	l.outline_render_priority = 9
	return l


func texto(pos: Vector3, t: String, cor: Color, tam := 34) -> void:
	if not visible:
		return
	var l := _rotulo(t, tam, cor)
	efeitos.add_child(l)
	l.position = pos
	var tw := l.create_tween()
	tw.tween_property(l, "position", pos + Vector3(0, 0.55, 0), 0.7)
	tw.tween_property(l, "modulate:a", 0.0, 0.25)
	tw.tween_callback(l.queue_free)


func tremer(v: float) -> void:
	tremor = maxf(tremor, v)


## Ponto do chão embaixo do mouse, nas coordenadas do jogo.
func mira(mouse: Vector2) -> Vector2:
	var p = Plane(Vector3.UP, 0.0).intersects_ray(cam.project_ray_origin(mouse), cam.project_ray_normal(mouse))
	return Vector2(p.x, p.z) / M if p is Vector3 else Vector2.ZERO


## Onde um ponto do jogo aparece na tela (para setas e rótulos da interface).
func na_tela(pos: Vector2, y := 0.0) -> Vector2:
	return cam.unproject_position(v3(pos, y))

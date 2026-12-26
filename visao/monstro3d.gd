extends Node3D
## Monta qualquer monstro do catálogo com peças rígidas, a partir de corpo{plano, cor, cor2, extras},
## e dá pose a ele conforme o que a luta está fazendo. Frente do modelo = +Z.

const Arte := preload("res://visao/arte.gd")

var k := 1.0                 # tamanho: 1 = Touro de Cinza
var plano := "quad"
var extras: Array = []
var cor := Color.WHITE
var cor2 := Color.WHITE
var corpo: Node3D
var cabeca: Node3D
var rabo: Node3D
var braco_d: Node3D
var braco_e: Node3D
var pernas: Array = []       # [{no, fase, lado}]
var gomos: Array = []
var asas: Array = []
var frouxos: Array = []      # pontas que balançam (véu, tentáculo, corda)
var partes: Array = [[], [], []]   # peças de cada parte quebrável
var peles: Array = []
var crosta: Array = []       # armadura visível
var brilhos: Array = []
var olhos: StandardMaterial3D
var tempo := randf() * 9.0
var passo := 0.0
var andar := 0.0
var pisca := 0.0
var base_y := 0.0
var morte := 0.0
var m_pele: Material
var m_cor2: Material
var m_escuro: Material
var m_osso: Material
var m_metal: Material
var m_brilho: Material
var _branco: StandardMaterial3D
var _aviso: StandardMaterial3D


func montar(f: Dictionary) -> void:
	var c: Dictionary = f["corpo"]
	plano = c["plano"]
	extras = c["extras"]
	cor = Color(String(c["cor"]))
	cor2 = Color(String(c["cor2"]))
	k = float(f["raio"]) / 34.0
	var tx: String = {"quad": "pelo", "bipe": "tecido", "inseto": "escama", "verme": "gosma", "ave": "pelo", "flutua": "tecido", "cogumelo": "pele", "coracao": "gosma"}[plano]
	if extras.has("casco") or extras.has("cristais"):
		tx = "rocha"
	if extras.has("armadura"):
		tx = "metal"
	if extras.has("osso"):
		tx = "osso"
	m_pele = Arte.mat(cor.lightened(0.12), tx, 0.0, Vector2(2, 2))
	m_cor2 = Arte.mat(cor2, "", 0.12)
	m_escuro = Arte.mat(cor.darkened(0.45), tx, 0.0, Vector2(2, 2))
	m_osso = Arte.mat(Color("e4d9bd"), "osso")
	m_metal = Arte.mat(Color("b9c0cc"), "metal")
	m_brilho = Arte.mat(cor2.lightened(0.15), "", 1.8)
	olhos = StandardMaterial3D.new()
	olhos.albedo_color = Color("ffd27a")
	olhos.emission_enabled = true
	olhos.emission = Color("ff9a3a")
	olhos.emission_energy_multiplier = 1.6
	_branco = StandardMaterial3D.new()
	_branco.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_branco.albedo_color = Color(1, 0.93, 0.88)
	_aviso = Arte.mat_plano(Color(1.0, 0.42, 0.16, 0.0), "", true)
	Arte.sombra(self, 0.5 * k)
	corpo = Arte.no(self)
	corpo.scale = Vector3.ONE * k
	match plano:
		"quad": _quad()
		"bipe": _bipe()
		"inseto": _inseto()
		"verme": _verme()
		"ave": _ave()
		"flutua": _flutua()
		"cogumelo": _cogumelo()
		"coracao": _coracao()
	for e in extras:
		_extra(e)
	# partes sem peça própria usam o que estiver mais perto delas
	for i in 3:
		if partes[i].is_empty():
			var alvo: Node3D = [cabeca, corpo, corpo][i]
			var p := Arte.bola(alvo, m_escuro, [Vector3(0, 0.14, 0.06), Vector3(0, _alto() * 0.8, -0.2), Vector3(0, _alto() * 0.35, 0.18)][i], [Vector3(0.16, 0.1, 0.16), Vector3(0.3, 0.16, 0.26), Vector3(0.24, 0.16, 0.14)][i])
			partes[i].append(p)


func _alto() -> float:
	return {"quad": 0.95, "bipe": 1.2, "inseto": 0.6, "verme": 0.4, "ave": 1.0, "flutua": 1.3, "cogumelo": 0.9, "coracao": 1.4}[plano]


func altura() -> float:
	return (_alto() + 0.45) * k


func _p(malha: Mesh, pai: Node3D, m: Material, pos: Vector3, tam: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var n := Arte.peca(pai, malha, m, pos, tam, rot)
	peles.append(n)
	return n


func _olhos(z: float, y: float, sep: float, t := 0.045) -> void:
	for s in [-1, 1]:
		Arte.bola(cabeca, olhos, Vector3(sep * s, y, z), Vector3(t, t, t * 0.6))


# ---------------------------------------------------------------- corpos

func _quad() -> void:
	var b := Arte.malha_bola()
	_p(b, corpo, m_pele, Vector3(0, 0.72, 0.28), Vector3(0.66, 0.66, 0.7))
	_p(b, corpo, m_pele, Vector3(0, 0.66, -0.12), Vector3(0.56, 0.54, 0.8))
	_p(b, corpo, m_pele, Vector3(0, 0.66, -0.46), Vector3(0.54, 0.56, 0.5))
	Arte.bola(corpo, m_escuro, Vector3(0, 0.55, 0.0), Vector3(0.44, 0.4, 0.9))
	Arte.bola(corpo, m_escuro, Vector3(0, 0.95, 0.24), Vector3(0.34, 0.24, 0.56))
	cabeca = Arte.no(corpo, Vector3(0, 0.76, 0.6))
	_p(b, cabeca, m_pele, Vector3(0, 0.02, 0.1), Vector3(0.36, 0.38, 0.42))
	_p(b, cabeca, m_escuro, Vector3(0, -0.06, 0.3), Vector3(0.24, 0.22, 0.26))
	for s in [-1, 1]:
		Arte.bola(cabeca, Arte.mat(Color("171013")), Vector3(0.055 * s, -0.03, 0.42), Vector3(0.05, 0.04, 0.03))
	_olhos(0.27, 0.08, 0.12)
	for i in 4:
		var s := 1.0 if i % 2 == 0 else -1.0
		var q := Arte.no(corpo, Vector3(0.21 * s, 0.56, 0.32 if i < 2 else -0.46))
		_p(Arte.malha_membro(), q, m_pele, Vector3(0, -0.13, 0), Vector3(0.23, 0.32, 0.25))
		var j := Arte.no(q, Vector3(0, -0.28, 0))
		_p(Arte.malha_membro(), j, m_escuro, Vector3(0, -0.11, 0), Vector3(0.15, 0.24, 0.16))
		Arte.cilindro(j, Arte.mat(Color("1c1614")), Vector3(0, -0.245, 0.015), Vector3(0.17, 0.08, 0.19))
		pernas.append({"no": q, "joelho": j, "fase": 0.0 if i in [0, 3] else PI, "lado": s, "tras": i >= 2})
	rabo = Arte.no(corpo, Vector3(0, 0.78, -0.68))
	for i in 3:
		Arte.bola(rabo, m_escuro, Vector3(0, -0.06 - i * 0.1, -0.05 - i * 0.05), Vector3(0.08, 0.15, 0.08) * (1.0 + (0.4 if i == 2 else 0.0)))


func _bipe() -> void:
	var b := Arte.malha_bola()
	_p(b, corpo, m_pele, Vector3(0, 0.98, 0), Vector3(0.56, 0.5, 0.38))
	_p(Arte.malha_cilindro(), corpo, m_pele, Vector3(0, 0.74, 0), Vector3(0.36, 0.34, 0.27))
	Arte.cilindro(corpo, Arte.mat(Color("2a1d16"), "couro"), Vector3(0, 0.62, 0), Vector3(0.4, 0.09, 0.31))
	for s in [-1, 1]:
		Arte.caixa(corpo, m_escuro, Vector3(0, 0.47, 0.14 * s), Vector3(0.28, 0.28, 0.03), Vector3(-0.12 * s, 0, 0))
	cabeca = Arte.no(corpo, Vector3(0, 1.24, 0.04))
	_p(b, cabeca, m_osso if extras.has("osso") else m_pele, Vector3(0, 0.08, 0), Vector3(0.27, 0.31, 0.28))
	_olhos(0.13, 0.1, 0.06, 0.05)
	for s in [-1.0, 1.0]:
		var o := Arte.no(corpo, Vector3(0.28 * s, 1.1, 0))
		_p(b, o, m_pele, Vector3.ZERO, Vector3(0.22, 0.2, 0.22))
		_p(Arte.malha_membro(), o, m_pele, Vector3(0, -0.15, 0), Vector3(0.16, 0.32, 0.16))
		var c := Arte.no(o, Vector3(0, -0.3, 0))
		_p(Arte.malha_membro(), c, m_escuro, Vector3(0, -0.13, 0), Vector3(0.14, 0.3, 0.14))
		var m := Arte.no(c, Vector3(0, -0.3, 0))
		m.name = "mao"
		_p(b, m, m_pele, Vector3.ZERO, Vector3(0.14, 0.15, 0.14))
		c.name = "cotovelo"
		c.rotation.x = -0.7
		if s > 0:
			braco_d = o
		else:
			braco_e = o
		var q := Arte.no(corpo, Vector3(0.13 * s, 0.6, 0))
		_p(Arte.malha_membro(), q, m_escuro, Vector3(0, -0.14, 0), Vector3(0.19, 0.3, 0.19))
		var j := Arte.no(q, Vector3(0, -0.29, 0))
		_p(Arte.malha_membro(), j, m_escuro, Vector3(0, -0.13, 0), Vector3(0.15, 0.28, 0.15))
		Arte.caixa(j, Arte.mat(Color("1f1714"), "couro"), Vector3(0, -0.27, 0.05), Vector3(0.14, 0.08, 0.26))
		pernas.append({"no": q, "joelho": j, "fase": 0.0 if s > 0 else PI, "lado": s, "tras": false})


func _inseto() -> void:
	var b := Arte.malha_bola()
	_p(b, corpo, m_pele, Vector3(0, 0.5, -0.36), Vector3(0.74, 0.6, 0.86))
	_p(b, corpo, m_escuro, Vector3(0, 0.44, 0.14), Vector3(0.5, 0.42, 0.5))
	for i in 3:
		Arte.bola(corpo, m_cor2, Vector3(0, 0.78 - i * 0.05, -0.2 - i * 0.2), Vector3(0.2 - i * 0.04, 0.05, 0.13))
	cabeca = Arte.no(corpo, Vector3(0, 0.44, 0.42))
	_p(b, cabeca, m_pele, Vector3(0, 0, 0.04), Vector3(0.36, 0.3, 0.32))
	for i in 3:
		_olhos(0.17 - i * 0.03, 0.05 + i * 0.05, 0.05 + i * 0.05, 0.05)
	for s in [-1, 1]:
		Arte.cone(cabeca, m_osso, Vector3(0.09 * s, -0.09, 0.22), Vector3(0.07, 0.2, 0.07), Vector3(2.0, 0, 0.3 * s))
	if extras.has("tentaculos"):
		return
	var n := 4 if extras.has("patas8") else 3
	for i in n:
		for s in [-1.0, 1.0]:
			var q := Arte.no(corpo, Vector3(0.18 * s, 0.46, 0.3 - i * 0.2))
			q.rotation.y = s * (0.6 - i * 0.42)
			var a := Arte.no(q)
			a.rotation.z = s * 0.5
			_p(Arte.malha_membro(), a, m_escuro, Vector3(0.24 * s, 0, 0), Vector3(0.09, 0.5, 0.09), Vector3(0, 0, PI / 2 * s))
			var j := Arte.no(a, Vector3(0.47 * s, 0, 0))
			j.rotation.z = -s * 0.75
			Arte.cone(j, m_escuro, Vector3(0, -0.33, 0), Vector3(0.09, 0.72, 0.09), Vector3(PI, 0, 0))
			pernas.append({"no": a, "joelho": j, "fase": PI * ((i + (0 if s > 0 else 1)) % 2), "lado": s, "inseto": true})


func _verme() -> void:
	var b := Arte.malha_bola()
	for i in 8:
		var g := Arte.no(corpo, Vector3(0, 0.26, 0.42 - i * 0.2))
		var t := lerpf(0.54, 0.18, pow(i / 7.0, 1.4))
		_p(b, g, m_pele if i % 2 == 0 else m_escuro, Vector3.ZERO, Vector3(t, t * 0.92, 0.36))
		if i % 2 == 1:
			Arte.bola(g, m_cor2, Vector3(0, t * 0.42, 0), Vector3(t * 0.3, 0.05, 0.12))
		gomos.append(g)
	cabeca = Arte.no(corpo, Vector3(0, 0.4, 0.56))
	_p(b, cabeca, m_pele, Vector3(0, 0.02, 0.04), Vector3(0.5, 0.46, 0.46))
	Arte.bola(cabeca, Arte.mat(Color("2a0d10")), Vector3(0, -0.05, 0.24), Vector3(0.28, 0.2, 0.09))
	for i in 7:
		var a := TAU * i / 7.0
		Arte.cone(cabeca, m_osso, Vector3(cos(a) * 0.12, -0.05 + sin(a) * 0.085, 0.29), Vector3(0.04, 0.1, 0.04), Vector3(PI / 2, 0, 0))
	_olhos(0.2, 0.15, 0.13, 0.06)


func _ave() -> void:
	var b := Arte.malha_bola()
	_p(b, corpo, m_pele, Vector3(0, 0.72, 0), Vector3(0.46, 0.46, 0.66), Vector3(-0.35, 0, 0))
	Arte.bola(corpo, m_cor2, Vector3(0, 0.7, 0.17), Vector3(0.3, 0.32, 0.3))
	for i in 3:
		Arte.caixa(corpo, m_escuro, Vector3((i - 1) * 0.1, 0.62, -0.45), Vector3(0.1, 0.03, 0.42), Vector3(0.3, (i - 1) * 0.25, 0))
	cabeca = Arte.no(corpo, Vector3(0, 1.0, 0.24))
	Arte.peca(cabeca, Arte.malha_membro(), m_pele, Vector3(0, -0.08, -0.03), Vector3(0.2, 0.26, 0.2), Vector3(0.4, 0, PI))
	_p(b, cabeca, m_pele, Vector3(0, 0.08, 0.03), Vector3(0.26, 0.26, 0.3))
	partes[0].append(Arte.cone(cabeca, Arte.mat(Color("d8b45a"), "osso"), Vector3(0, 0.05, 0.3), Vector3(0.1, 0.36, 0.1), Vector3(PI / 2 + 0.12, 0, 0)))
	_olhos(0.12, 0.12, 0.09)
	for s in [-1.0, 1.0]:
		var a := Arte.no(corpo, Vector3(0.2 * s, 0.86, 0.04))
		for i in 4:
			_p(b, a, m_pele if i < 2 else m_escuro, Vector3((0.16 + i * 0.17) * s, 0, -0.06 - i * 0.05), Vector3(0.3, 0.05, 0.5 - i * 0.07), Vector3(0, 0.25 * i * s, 0))
		asas.append({"no": a, "lado": s})
		var q := Arte.no(corpo, Vector3(0.11 * s, 0.5, 0))
		Arte.cilindro(q, m_osso, Vector3(0, -0.14, 0), Vector3(0.05, 0.28, 0.05))
		var j := Arte.no(q, Vector3(0, -0.26, 0))
		Arte.cilindro(j, m_osso, Vector3(0, -0.11, 0), Vector3(0.04, 0.24, 0.04))
		for i in 3:
			Arte.cone(j, m_osso, Vector3((i - 1) * 0.04, -0.22, 0.07), Vector3(0.035, 0.15, 0.035), Vector3(PI / 2, (i - 1) * 0.4, 0))
		pernas.append({"no": q, "joelho": j, "fase": 0.0 if s > 0 else PI, "lado": s, "tras": false})


func _flutua() -> void:
	base_y = 0.22
	var b := Arte.malha_bola()
	_p(b, corpo, m_pele, Vector3(0, 1.02, 0), Vector3(0.5, 0.42, 0.34))
	_p(Arte.malha_cone(), corpo, m_pele, Vector3(0, 0.62, 0), Vector3(0.74, 1.0, 0.62))
	for i in 7:
		var a := TAU * i / 7.0
		var n := Arte.no(corpo, Vector3(cos(a) * 0.28, 0.2, sin(a) * 0.23))
		Arte.cone(n, m_escuro, Vector3(0, -0.1, 0), Vector3(0.17, 0.34, 0.08), Vector3(PI, -a + PI / 2, 0))
		frouxos.append(n)
	cabeca = Arte.no(corpo, Vector3(0, 1.26, 0.03))
	_p(b, cabeca, Arte.mat(Color("d9d2c4"), "osso") if not extras.has("boca") else m_escuro, Vector3(0, 0.08, 0), Vector3(0.26, 0.32, 0.26))
	_olhos(0.12, 0.1, 0.055, 0.055)
	for s in [-1.0, 1.0]:
		var o := Arte.no(corpo, Vector3(0.24 * s, 1.1, 0))
		_p(Arte.malha_membro(), o, m_pele, Vector3(0, -0.15, 0), Vector3(0.17, 0.34, 0.17))
		var c := Arte.no(o, Vector3(0, -0.3, 0))
		c.name = "cotovelo"
		c.rotation.x = -0.9
		_p(Arte.malha_membro(), c, m_escuro, Vector3(0, -0.13, 0), Vector3(0.15, 0.28, 0.15))
		var m := Arte.no(c, Vector3(0, -0.3, 0))
		m.name = "mao"
		Arte.bola(m, m_osso, Vector3.ZERO, Vector3(0.1, 0.12, 0.1))
		for i in 3:
			Arte.cone(m, m_osso, Vector3((i - 1) * 0.035, -0.07, 0.01), Vector3(0.025, 0.12, 0.025), Vector3(PI, 0, 0))
		if s > 0:
			braco_d = o
		else:
			braco_e = o


func _cogumelo() -> void:
	var b := Arte.malha_bola()
	_p(Arte.malha_membro(), corpo, Arte.mat(cor2, "pele"), Vector3(0, 0.36, 0), Vector3(0.62, 0.72, 0.62), Vector3(PI, 0, 0))
	for i in 9:
		var a := TAU * i / 9.0
		var q := Arte.no(corpo, Vector3(cos(a) * 0.3, 0.1, sin(a) * 0.3))
		Arte.cone(q, m_escuro, Vector3(cos(a) * 0.16, -0.02, sin(a) * 0.16), Vector3(0.14, 0.44, 0.14), Vector3(sin(a) * 1.35, 0, -cos(a) * 1.35))
		frouxos.append(q)
	cabeca = Arte.no(corpo, Vector3(0, 0.62, 0))
	partes[0].append(_p(b, cabeca, m_pele, Vector3(0, 0.24, 0), Vector3(1.24, 0.72, 1.24)))
	Arte.cilindro(cabeca, Arte.mat(cor2.darkened(0.25), "pele"), Vector3(0, 0.14, 0), Vector3(1.1, 0.06, 1.1))
	Arte.bola(cabeca, Arte.mat(Color("2a0d10")), Vector3(0, -0.13, 0.27), Vector3(0.24, 0.12, 0.09))
	_olhos(0.27, 0.0, 0.12, 0.08)


func _coracao() -> void:
	base_y = 0.35
	var b := Arte.malha_bola()
	_p(b, corpo, m_pele, Vector3(0.14, 0.95, 0), Vector3(0.78, 0.84, 0.74))
	_p(b, corpo, m_pele, Vector3(-0.17, 0.9, 0.02), Vector3(0.7, 0.86, 0.72))
	_p(Arte.malha_cone(), corpo, m_pele, Vector3(0, 0.38, 0), Vector3(0.84, 0.82, 0.76), Vector3(PI, 0, 0))
	for q in [[Vector3(0.2, 1.42, 0), "b8322f", 0.3], [Vector3(-0.2, 1.4, 0), "3a55b0", -0.35], [Vector3(0.0, 1.46, -0.1), "8a2a35", 0.0]]:
		var n := Arte.cilindro(corpo, Arte.mat(Color(q[1]), "gosma"), q[0], Vector3(0.2, 0.44, 0.2), Vector3(0, 0, -q[2]))
		Arte.rosca(corpo, m_osso, q[0] + Vector3(q[2] * 0.5, 0.2, 0), Vector3(0.24, 0.2, 0.24), Vector3(0, 0, -q[2]))
		partes[0 if q[2] > 0 else 1].append(n)
	for i in 10:
		var a := TAU * i / 10.0
		var q := Arte.no(corpo, Vector3(cos(a) * 0.25, 0.3, sin(a) * 0.25))
		for j in 4:
			Arte.bola(q, m_escuro, Vector3(cos(a), -0.32 * j * 0.6, sin(a)) * (0.13 + j * 0.2), Vector3(0.13, 0.13, 0.13) * (1.2 - j * 0.2))
		frouxos.append(q)
	cabeca = Arte.no(corpo, Vector3(0, 0.95, 0.34))
	Arte.bola(cabeca, Arte.mat(Color("f0e6d0")), Vector3(0, 0, 0.02), Vector3(0.36, 0.32, 0.16))
	Arte.bola(cabeca, m_brilho, Vector3(0, 0, 0.09), Vector3(0.17, 0.2, 0.08))
	Arte.bola(cabeca, Arte.mat(Color("120508")), Vector3(0, 0, 0.13), Vector3(0.05, 0.16, 0.03))


# ---------------------------------------------------------------- o que cada um tem de seu

func _mao(lado := "d") -> Node3D:
	var o := braco_d if lado == "d" else braco_e
	if o == null:
		return cabeca
	return o.get_node("cotovelo/mao")


## Cabo que sai da mão para a frente.
func _cabo(comp: float, lado := "d") -> Node3D:
	var n := Arte.no(_mao(lado))
	n.rotation.x = PI / 2 + 0.5
	Arte.cilindro(n, Arte.mat(Color("6d4a2c"), "madeira"), Vector3(0, comp * 0.32, 0), Vector3(0.05, comp, 0.05))
	return n


func _extra(e: String) -> void:
	var alto := _alto()
	match e:
		"chifres":
			for s in [-1.0, 1.0]:
				for i in 4:
					partes[0].append(Arte.peca(cabeca, Arte.malha_membro(), m_osso, Vector3((0.19 + i * 0.075) * s, 0.16 + i * i * 0.028, 0.08 + i * 0.05), Vector3(0.12, 0.16, 0.12) * (1.0 - i * 0.2), Vector3(0.4, 0, (-1.35 + i * 0.32) * s + PI)))
		"brasas":
			for i in 7:
				var n := Arte.bola(corpo, m_brilho, Vector3(sin(i * 2.4) * 0.24, alto * (0.62 + 0.05 * (i % 3)), 0.3 - i * 0.12 if plano == "quad" else 0.16), Vector3(0.07, 0.04, 0.09))
				brilhos.append(n)
		"casco":
			for i in 5:
				var a := (i - 2) * 0.42
				var n := Arte.bola(corpo, Arte.mat(cor.darkened(0.25), "rocha"), Vector3(0, alto * 0.86 - absf(a) * 0.12, -0.1 + a * 0.8), Vector3(0.62, 0.34, 0.34), Vector3(a * 0.6, 0, 0))
				partes[1].append(n)
		"cristais":
			for i in 8:
				var a := TAU * i / 8.0
				var n := Arte.cone(corpo, m_brilho, Vector3(cos(a) * 0.2, alto * 0.88, sin(a) * 0.22 - 0.05), Vector3(0.1, 0.24 + 0.12 * (i % 3), 0.1), Vector3(sin(a) * 0.7, 0, -cos(a) * 0.7))
				(partes[2] if plano == "bipe" else partes[1]).append(n)
		"sino":
			var pai := _mao() if braco_d else corpo
			var n := Arte.no(pai, Vector3(0, -0.12, 0.06) if braco_d else Vector3(0, alto + 0.1, -0.3))
			var s := 1.0 if braco_d else 1.7
			Arte.peca(n, Arte.malha_membro(), Arte.mat(cor2, "metal"), Vector3(0, -0.1 * s, 0), Vector3(0.36, 0.3, 0.36) * s, Vector3(PI, 0, 0))
			Arte.bola(n, Arte.mat(cor2, "metal"), Vector3(0, 0.04 * s, 0), Vector3(0.27, 0.2, 0.27) * s)
			Arte.bola(n, m_escuro, Vector3(0, -0.27 * s, 0), Vector3(0.09, 0.09, 0.09) * s)
			partes[0 if braco_d else 1].append(n)
			frouxos.append(n)
		"capuz":
			Arte.bola(cabeca, m_escuro, Vector3(0, 0.12, -0.05), Vector3(0.38, 0.42, 0.36))
			partes[1].append(Arte.cone(cabeca, m_escuro, Vector3(0, 0.3, -0.12), Vector3(0.28, 0.3, 0.28), Vector3(-0.7, 0, 0)))
		"espinhos":
			for i in 16:
				var n := Arte.cone(corpo, m_osso, Vector3(sin(i * 2.1) * 0.2, alto * 0.98, 0.3 - i * 0.055), Vector3(0.05, 0.36, 0.05), Vector3(-0.5, 0, -sin(i * 2.1) * 0.8))
				partes[1].append(n)
		"presas":
			for s in [-1.0, 1.0]:
				partes[0].append(Arte.cone(cabeca, m_osso, Vector3(0.12 * s, -0.13, 0.36), Vector3(0.08, 0.34, 0.08), Vector3(PI - 0.5 if plano == "quad" and k > 1.1 else 0.6, 0, 0.25 * s)))
		"papo":
			var n := Arte.bola(cabeca, Arte.mat(cor2, "pele"), Vector3(0, -0.18, 0.16), Vector3(0.46, 0.38, 0.4))
			partes[1].append(n)
			brilhos.append(n)
		"talheres":
			for i in 6:
				var s := 1.0 if i % 2 == 0 else -1.0
				partes[1].append(Arte.caixa(asas[i % 2]["no"], m_metal, Vector3((0.3 + (i / 2) * 0.16) * s, 0.03, -0.25), Vector3(0.03, 0.02, 0.36), Vector3(0, 0.3 * s, 0)))
		"antenas":
			for s in [-1.0, 1.0]:
				var n := Arte.no(cabeca, Vector3(0.08 * s, 0.18, 0.08))
				Arte.cilindro(n, m_escuro, Vector3(0, 0.14, 0), Vector3(0.03, 0.3, 0.03))
				Arte.bola(n, m_brilho, Vector3(0, 0.3, 0), Vector3(0.08, 0.08, 0.08))
				n.rotation = Vector3(0.5, 0, -0.4 * s)
				partes[0].append(n)
				frouxos.append(n)
		"patas6", "patas8", "asas", "luneta_":
			pass
		"ferrao":
			rabo = Arte.no(corpo, Vector3(0, 0.55, -0.74))
			for i in 4:
				Arte.bola(rabo, m_escuro, Vector3(0, i * 0.15, -0.08 + i * 0.04), Vector3(0.17, 0.2, 0.17) * (1.0 - i * 0.12))
			partes[0].append(Arte.cone(rabo, m_brilho, Vector3(0, 0.62, 0.12), Vector3(0.1, 0.32, 0.1), Vector3(1.4, 0, 0)))
		"osso":
			for i in 4:
				partes[1].append(Arte.rosca(corpo, m_osso, Vector3(0, 0.82 + i * 0.09, 0.02), Vector3(0.6 - absf(i - 1.5) * 0.05, 0.3, 0.44)))
		"raios":
			for i in 5:
				var n := Arte.caixa(gomos[i], m_brilho, Vector3(0, 0.26, 0), Vector3(0.03, 0.2, 0.12), Vector3(0.5, 0, 0))
				partes[1].append(n)
				brilhos.append(n)
		"pavio":
			Arte.cilindro(cabeca, Arte.mat(Color("2a1d16")), Vector3(0, 0.28, 0), Vector3(0.03, 0.14, 0.03))
			brilhos.append(Arte.cone(cabeca, Arte.mat(Color("ffb050"), "", 3.0), Vector3(0, 0.42, 0), Vector3(0.12, 0.24, 0.12)))
			for i in 5:
				Arte.cilindro(corpo, m_pele, Vector3(sin(i * 1.7) * 0.2, 0.5 - 0.06 * (i % 3), cos(i * 1.7) * 0.14), Vector3(0.07, 0.3, 0.07))
		"garras":
			var nos: Array = []
			if braco_d:
				nos = [_mao(), _mao("e")]
			else:
				for p in pernas:
					if not p["tras"]:
						nos.append(p["joelho"])
			for n in nos:
				for i in 3:
					partes[0].append(Arte.cone(n, m_osso, Vector3((i - 1) * 0.07, -0.25, 0.17), Vector3(0.06, 0.26, 0.06), Vector3(PI / 2 + 0.3, 0, 0)))
		"orelhas":
			for s in [-1.0, 1.0]:
				partes[0].append(Arte.cone(cabeca, m_escuro, Vector3(0.12 * s, 0.25, 0.04), Vector3(0.13, 0.24, 0.07), Vector3(-0.1, 0, -0.25 * s)))
		"cauda":
			for i in 4:
				partes[2].append(Arte.bola(rabo if rabo else corpo, m_pele, Vector3(0, 0.02 + i * 0.07, -0.16 - i * 0.14), Vector3(0.16, 0.16, 0.24) * (1.0 - i * 0.12)))
		"chapeu":
			var m := Arte.mat(cor.darkened(0.5), "couro")
			partes[2].append(Arte.cilindro(cabeca, m, Vector3(0, 0.2, 0), Vector3(0.58, 0.03, 0.58)))
			partes[2].append(Arte.cilindro(cabeca, m, Vector3(0, 0.3, 0), Vector3(0.28, 0.2, 0.28)))
		"tesoura":
			var c := _cabo(0.5)
			for s in [-1.0, 1.0]:
				Arte.caixa(c, m_metal, Vector3(0.06 * s, 0.68, 0), Vector3(0.07, 0.62, 0.02), Vector3(0, 0, -0.12 * s))
			partes[0].append(c)
		"saco":
			partes[1].append(Arte.bola(corpo, Arte.mat(Color("8a6a42"), "tecido"), Vector3(0.05, 1.05, -0.34), Vector3(0.7, 0.76, 0.56)))
		"corrente", "chicote":
			var pai := cabeca if plano == "quad" else _mao()
			var n := Arte.no(pai, Vector3(0, -0.1, 0.1))
			for i in 7:
				Arte.rosca(n, m_metal if e == "corrente" else m_cor2, Vector3(0, -0.02 - i * 0.02, 0.06 + i * 0.11), Vector3(0.12, 0.12, 0.15), Vector3(0, 0, PI / 2 * (i % 2)))
			frouxos.append(n)
			partes[0 if e == "chicote" else 1].append(n)
		"mascara":
			partes[0].append(Arte.bola(cabeca, Arte.mat(cor2, "madeira"), Vector3(0, 0.08, 0.09), Vector3(0.24, 0.3, 0.14)))
			_olhos(0.17, 0.11, 0.055, 0.05)
			Arte.cone(cabeca, Arte.mat(cor2.darkened(0.3), "couro"), Vector3(0, 0.02, 0.22), Vector3(0.09, 0.16, 0.09), Vector3(PI / 2, 0, 0))
		"colmeia":
			for i in 4:
				partes[1].append(Arte.rosca(corpo, m_cor2, Vector3(0, 0.88 + i * 0.13, -0.3), Vector3(0.52 - absf(i - 1.4) * 0.1, 0.7, 0.52 - absf(i - 1.4) * 0.1)))
			partes[1].append(Arte.bola(corpo, m_cor2, Vector3(0, 1.06, -0.3), Vector3(0.4, 0.56, 0.4)))
		"vidro":
			for i in 6:
				partes[1].append(Arte.cone(corpo, m_brilho, Vector3(sin(i * 2.0) * 0.18, 0.86, -0.1 - i * 0.05), Vector3(0.09, 0.28, 0.05), Vector3(-0.8, i, 0)))
		"espada", "cutelo":
			var c := _cabo(0.26)
			var g := 1.0 if e == "espada" else 2.6
			Arte.caixa(c, m_metal, Vector3(0.04 * (g - 1.0), 0.6, 0), Vector3(0.09 * g, 0.8, 0.025))
			if e == "espada":
				Arte.cone(c, m_metal, Vector3(0, 1.06, 0), Vector3(0.09, 0.14, 0.025))
			Arte.caixa(c, m_cor2, Vector3(0, 0.2, 0), Vector3(0.24, 0.05, 0.05))
			partes[0].append(c)
		"machado":
			var c := _cabo(0.9)
			for s in [-1.0, 1.0]:
				Arte.peca(c, Arte.malha_telhado(), m_metal, Vector3(0.15 * s, 0.66, 0), Vector3(0.36, 0.26, 0.04), Vector3(0, 0, PI / 2 * s))
			partes[0].append(c)
		"martelo":
			var c := _cabo(0.9)
			Arte.caixa(c, m_metal, Vector3(0, 0.74, 0), Vector3(0.46, 0.24, 0.24))
			partes[0].append(c)
		"faixa":
			Arte.cilindro(cabeca, m_cor2, Vector3(0, 0.13, 0), Vector3(0.29, 0.05, 0.3))
			var n := Arte.no(cabeca, Vector3(0, 0.13, -0.14))
			Arte.caixa(n, m_cor2, Vector3(0.03, -0.12, -0.08), Vector3(0.05, 0.36, 0.01), Vector3(0.5, 0, 0))
			frouxos.append(n)
			partes[1].append(n)
		"pintas":
			for i in 9:
				var a := i * 2.4
				var d := 0.12 + 0.05 * i
				Arte.bola(cabeca, Arte.mat(cor2, "pele"), Vector3(cos(a) * d, 0.24 + 0.36 * sqrt(maxf(0.05, 1.0 - pow(d / 0.63, 2))), sin(a) * d), Vector3(0.16, 0.06, 0.16))
		"galhada":
			for s in [-1.0, 1.0]:
				for i in 5:
					var y := 0.2 + i * 0.13
					partes[0].append(Arte.cilindro(cabeca, m_osso, Vector3((0.1 + i * 0.07) * s, y, -0.02), Vector3(0.045, 0.18, 0.045), Vector3(0, 0, -0.45 * s)))
					partes[0].append(Arte.cone(cabeca, m_osso, Vector3((0.12 + i * 0.07) * s, y + 0.08, 0.09), Vector3(0.04, 0.22, 0.04), Vector3(1.0, 0, -0.2 * s)))
		"velas":
			for i in 5:
				var x := (i - 2) * 0.12
				partes[1].append(Arte.cilindro(corpo, Arte.mat(Color("f2e8cc")), Vector3(x, alto + 0.12, -0.12), Vector3(0.05, 0.16, 0.05)))
				brilhos.append(Arte.cone(corpo, Arte.mat(Color("ffb050"), "", 3.0), Vector3(x, alto + 0.24, -0.12), Vector3(0.05, 0.1, 0.05)))
		"balanca":
			for s in [-1.0, 1.0]:
				var n := Arte.no(_mao("d" if s > 0 else "e"))
				Arte.cilindro(n, m_metal, Vector3(0, -0.14, 0.05), Vector3(0.02, 0.28, 0.02))
				Arte.bola(n, Arte.mat(Color("c0392b") if s > 0 else Color("2f6fc0"), "metal"), Vector3(0, -0.3, 0.05), Vector3(0.42, 0.12, 0.42))
				frouxos.append(n)
				partes[0 if s > 0 else 1].append(n)
		"pena", "batuta":
			var c := Arte.no(_mao())
			c.rotation.x = PI / 2 + 0.5
			Arte.cone(c, m_cor2, Vector3(0, 0.36, 0), Vector3(0.16 if e == "pena" else 0.04, 0.8, 0.03))
			partes[0].append(c)
		"coroa", "mitra", "elmo":
			match e:
				"coroa":
					for i in 6:
						var a := TAU * i / 6.0
						partes[0].append(Arte.cone(cabeca, Arte.mat(cor2, "metal"), Vector3(cos(a) * 0.14, 0.3, sin(a) * 0.14 + 0.02), Vector3(0.08, 0.18, 0.05)))
				"mitra":
					partes[0].append(Arte.cone(cabeca, m_escuro, Vector3(0, 0.42, 0), Vector3(0.3, 0.52, 0.18)))
					brilhos.append(Arte.caixa(cabeca, m_brilho, Vector3(0, 0.38, 0.08), Vector3(0.04, 0.2, 0.02)))
				"elmo":
					partes[2].append(Arte.bola(cabeca, m_metal, Vector3(0, 0.13, -0.01), Vector3(0.33, 0.32, 0.33)))
					for s in [-1.0, 1.0]:
						partes[2].append(Arte.cone(cabeca, m_osso, Vector3(0.2 * s, 0.27, 0), Vector3(0.08, 0.26, 0.08), Vector3(0, 0, -0.7 * s)))
		"harpa":
			var n := Arte.no(corpo, Vector3(0, 0.95, 0.24))
			Arte.rosca(n, Arte.mat(cor2, "madeira"), Vector3.ZERO, Vector3(0.8, 0.8, 1.0), Vector3(PI / 2, 0, 0))
			for i in 6:
				partes[0].append(Arte.cilindro(n, Arte.mat(Color("f6f0dc"), "", 0.6), Vector3((i - 2.5) * 0.1, 0, 0), Vector3(0.012, 0.6, 0.012)))
			partes[1].append(n)
		"fios":
			for i in 8:
				partes[2].append(Arte.cilindro(corpo, m_metal, Vector3(sin(i * 1.3) * 0.4, 1.0, cos(i * 1.3) * 0.32), Vector3(0.012, 1.3, 0.012), Vector3(cos(i) * 0.3, 0, sin(i) * 0.3)))
		"chaves":
			for i in 5:
				var n := Arte.no(corpo, Vector3((i - 2) * 0.1, 0.6, 0.18))
				Arte.rosca(n, m_cor2, Vector3(0, -0.04, 0), Vector3(0.11, 0.11, 0.11), Vector3(PI / 2, 0, 0))
				Arte.caixa(n, m_cor2, Vector3(0, -0.18, 0), Vector3(0.025, 0.2, 0.025))
				frouxos.append(n)
				partes[0].append(n)
			var c := _cabo(0.7)
			Arte.rosca(c, m_cor2, Vector3(0, 0.66, 0), Vector3(0.34, 0.34, 0.34), Vector3(PI / 2, 0, 0))
		"chamine":
			partes[0].append(Arte.cilindro(corpo, m_metal, Vector3(0.12, 1.42, -0.16), Vector3(0.2, 0.56, 0.2)))
			brilhos.append(Arte.caixa(corpo, m_brilho, Vector3(0, 0.95, 0.2), Vector3(0.28, 0.2, 0.03)))
			for i in 4:
				partes[1].append(Arte.caixa(corpo, m_metal, Vector3((i - 1.5) * 0.09, 0.95, 0.22), Vector3(0.02, 0.26, 0.03)))
		"pa":
			var c := _cabo(1.1)
			partes[0].append(Arte.caixa(c, m_metal, Vector3(0, 0.98, 0), Vector3(0.26, 0.36, 0.04)))
		"lampiao", "lanterna", "turibulo":
			var n := Arte.no(_mao("e"))
			Arte.cilindro(n, m_metal, Vector3(0, -0.1, 0.05), Vector3(0.02, 0.2, 0.02))
			Arte.cilindro(n, m_metal, Vector3(0, -0.2, 0.05), Vector3(0.2, 0.04, 0.2))
			brilhos.append(Arte.bola(n, m_brilho, Vector3(0, -0.31, 0.05), Vector3(0.18, 0.22, 0.18)))
			frouxos.append(n)
			partes[1 if e != "lanterna" else 0].append(n)
		"frascos":
			for i in 5:
				partes[2].append(Arte.bola(corpo, Arte.mat([Color("ff5a7a"), Color("6aff8a"), Color("7aa8ff")][i % 3], "", 0.9), Vector3((i - 2) * 0.1, 0.62, 0.18), Vector3(0.09, 0.14, 0.09)))
		"cano":
			var n := Arte.no(cabeca, Vector3(0, 0.03, 0.12))
			Arte.cilindro(n, m_metal, Vector3(0, 0, 0.32), Vector3(0.05, 0.66, 0.05), Vector3(PI / 2, 0, 0))
			brilhos.append(Arte.bola(n, m_brilho, Vector3(0, 0, 0.72), Vector3(0.26, 0.26, 0.26)))
			partes[0].append(n)
		"pincas":
			for s in [-1.0, 1.0]:
				var n := Arte.no(corpo, Vector3(0.36 * s, 0.42, 0.5))
				Arte.bola(n, m_pele, Vector3(0, 0, 0.1), Vector3(0.32, 0.24, 0.42))
				for q in [-1.0, 1.0]:
					Arte.cone(n, m_pele, Vector3(0.08 * q, 0, 0.4), Vector3(0.12, 0.34, 0.14), Vector3(PI / 2, -0.2 * q, 0))
				partes[0].append(n)
				frouxos.append(n)
		"veu":
			for i in 5:
				var a := -0.9 + i * 0.45
				var n := Arte.no(cabeca, Vector3(sin(a) * 0.12, 0.2, -cos(a) * 0.1))
				Arte.caixa(n, Arte.mat_plano(Color(cor2.lightened(0.4), 0.4)), Vector3(0, -0.34, -0.06), Vector3(0.2, 0.76, 0.01), Vector3(0.15, -a, 0))
				frouxos.append(n)
				partes[1].append(n)
		"tentaculos":
			for i in 8:
				var a := TAU * i / 8.0
				var q := Arte.no(corpo, Vector3(cos(a) * 0.24, 0.3, sin(a) * 0.3 - 0.05))
				for j in 5:
					Arte.bola(q, m_pele if j % 2 == 0 else m_escuro, Vector3(cos(a) * j * 0.15, -0.15 - 0.03 * j + 0.012 * j * j, sin(a) * j * 0.15), Vector3(0.2, 0.17, 0.2) * (1.0 - j * 0.14))
				frouxos.append(q)
				partes[2].append(q)
		"arco":
			var n := Arte.no(_mao("e"))
			n.rotation.x = 0.9
			for i in 9:
				var a := lerpf(-1.2, 1.2, i / 8.0)
				Arte.cilindro(n, Arte.mat(Color("7a5230"), "madeira"), Vector3(0, sin(a) * 0.5, cos(a) * 0.3 - 0.26), Vector3(0.04, 0.17, 0.04), Vector3(-a, 0, 0))
			Arte.cilindro(n, Arte.mat(Color("f6f0dc")), Vector3(0, 0, -0.15), Vector3(0.01, 0.92, 0.01))
			partes[0 if not extras.has("ave") else 2].append(n)
		"ave":
			var n := Arte.no(corpo, Vector3(-0.42, 1.55, 0.1))
			Arte.bola(n, m_cor2, Vector3.ZERO, Vector3(0.16, 0.18, 0.3))
			for s in [-1.0, 1.0]:
				var a := Arte.no(n)
				Arte.bola(a, m_cor2, Vector3(0.2 * s, 0, 0), Vector3(0.4, 0.03, 0.18))
				asas.append({"no": a, "lado": s})
			Arte.cone(n, Arte.mat(Color("d8b45a")), Vector3(0, 0, 0.18), Vector3(0.05, 0.1, 0.05), Vector3(PI / 2, 0, 0))
			partes[1].append(n)
		"armadura":
			for s in [-1.0, 1.0]:
				partes[2].append(Arte.bola(corpo, m_metal, Vector3(0.3 * s, 1.18, 0), Vector3(0.34, 0.26, 0.34)))
				Arte.cone(corpo, m_metal, Vector3(0.36 * s, 1.34, 0), Vector3(0.09, 0.18, 0.09), Vector3(0, 0, -0.5 * s))
			partes[1].append(Arte.bola(corpo, m_metal, Vector3(0, 0.98, 0.08), Vector3(0.54, 0.44, 0.34)))
			Arte.bola(cabeca, m_metal, Vector3(0, 0.12, -0.01), Vector3(0.33, 0.34, 0.33))
			brilhos.append(Arte.caixa(cabeca, m_brilho, Vector3(0, 0.12, 0.16), Vector3(0.2, 0.03, 0.02)))
		"espelho":
			var n := Arte.no(corpo, Vector3(0, 0.95, 0.24))
			partes[0].append(Arte.rosca(n, Arte.mat(Color("d8b45a"), "metal"), Vector3.ZERO, Vector3(1.0, 1.0, 1.3), Vector3(PI / 2, 0, 0)))
			partes[1].append(Arte.cilindro(n, Arte.mat(Color("bfe4ff"), "metal", 0.35), Vector3.ZERO, Vector3(0.84, 0.04, 1.1), Vector3(PI / 2, 0, 0)))
		"leque":
			var c := Arte.no(_mao())
			c.rotation.x = PI / 2 + 0.3
			for i in 7:
				var a := (i - 3) * 0.28
				Arte.caixa(c, m_cor2 if i % 2 else m_pele, Vector3(sin(a) * 0.3, cos(a) * 0.3, 0), Vector3(0.12, 0.5, 0.015), Vector3(0, 0, -a))
			partes[0].append(c)
		"laminas":
			for p in pernas:
				partes[0].append(Arte.caixa(p["joelho"], m_metal, Vector3(0, -0.33, 0.06), Vector3(0.02, 0.09, 0.46)))
			var c := _cabo(0.2)
			Arte.caixa(c, m_metal, Vector3(0, 0.45, 0), Vector3(0.05, 0.6, 0.02))
		"corais":
			for i in 11:
				var a := i * 2.4
				partes[1].append(Arte.cilindro(cabeca, m_pele if i % 2 else m_cor2, Vector3(cos(a) * 0.32, 0.6 + 0.05 * (i % 3), sin(a) * 0.32), Vector3(0.1, 0.5, 0.1), Vector3(sin(a) * 0.5, 0, -cos(a) * 0.5)))
		"relogio":
			var n := Arte.no(corpo, Vector3(0, 0.98, 0.2))
			partes[1].append(Arte.cilindro(n, Arte.mat(cor2), Vector3.ZERO, Vector3(0.44, 0.05, 0.44), Vector3(PI / 2, 0, 0)))
			Arte.rosca(n, m_metal, Vector3.ZERO, Vector3(0.5, 0.5, 0.5), Vector3(PI / 2, 0, 0))
			var pt := Arte.no(n, Vector3(0, 0, 0.05))
			Arte.caixa(pt, Arte.mat(Color("1d1410")), Vector3(0, 0.08, 0), Vector3(0.025, 0.18, 0.01))
			pt.set_meta("gira", true)
			frouxos.append(pt)
			partes[0].append(pt)
		"fraque":
			for s in [-1.0, 1.0]:
				partes[1].append(Arte.caixa(corpo, m_pele, Vector3(0.1 * s, 0.4, -0.17), Vector3(0.14, 0.5, 0.03), Vector3(0.18, 0, 0)))
			Arte.caixa(corpo, m_cor2, Vector3(0, 1.02, 0.18), Vector3(0.14, 0.3, 0.03))
		"crista":
			for i in 7:
				partes[1].append(Arte.cone(corpo, m_cor2, Vector3(0, alto + 0.08, 0.36 - i * 0.14), Vector3(0.05, 0.3 - absf(i - 2) * 0.03, 0.16), Vector3(-0.3, 0, 0)))
		"luneta":
			var c := Arte.no(_mao())
			c.rotation.x = PI / 2 + 0.4
			for i in 3:
				Arte.cilindro(c, Arte.mat(cor2, "metal"), Vector3(0, 0.2 + i * 0.26, 0), Vector3(0.12, 0.3, 0.12) * Vector3(1.0 + i * 0.25, 1, 1.0 + i * 0.25))
			brilhos.append(Arte.bola(c, m_brilho, Vector3(0, 0.88, 0), Vector3(0.17, 0.05, 0.17)))
			partes[0].append(c)
		"boca":
			Arte.bola(corpo, Arte.mat(Color("2a0d10")), Vector3(0, 0.95, 0.2), Vector3(0.5, 0.56, 0.2))
			for i in 12:
				var a := TAU * i / 12.0
				partes[0].append(Arte.cone(corpo, m_osso, Vector3(cos(a) * 0.23, 0.95 + sin(a) * 0.26, 0.3), Vector3(0.07, 0.2, 0.07), Vector3(0, 0, a + PI / 2)))
			brilhos.append(Arte.bola(corpo, m_brilho, Vector3(0, 0.95, 0.24), Vector3(0.16, 0.2, 0.1)))
		"toga":
			partes[2].append(Arte.cone(corpo, m_escuro, Vector3(0, 0.55, 0), Vector3(0.74, 1.0, 0.6)))
			partes[1].append(Arte.cilindro(corpo, m_cor2, Vector3(0, 1.16, 0), Vector3(0.5, 0.08, 0.4)))
		"ariete":
			var n := Arte.no(corpo, Vector3(0.36, 0.95, 0.1))
			Arte.cilindro(n, Arte.mat(Color("6d4a2c"), "madeira"), Vector3(0, 0, 0.2), Vector3(0.26, 1.3, 0.26), Vector3(PI / 2, 0, 0))
			Arte.bola(n, m_metal, Vector3(0, 0, 0.9), Vector3(0.38, 0.38, 0.34))
			partes[0].append(n)
		"compasso":
			var c := _cabo(0.2)
			for s in [-1.0, 1.0]:
				Arte.cone(c, m_metal, Vector3(0.13 * s, 0.55, 0), Vector3(0.05, 0.9, 0.05), Vector3(0, 0, -0.28 * s))
			partes[0].append(c)
		"veias":
			for i in 9:
				var a := TAU * i / 9.0
				brilhos.append(Arte.cilindro(corpo, m_brilho, Vector3(cos(a) * 0.37, 0.8, sin(a) * 0.33), Vector3(0.035, 0.66, 0.035), Vector3(sin(a) * 0.25, 0, -cos(a) * 0.35)))


# ---------------------------------------------------------------- vida

func piscar(s := 0.08) -> void:
	pisca = s


func quebrar(i: int) -> void:
	for n in partes[i]:
		if is_instance_valid(n):
			n.visible = false


## Crosta de pedra enquanto o monstro está endurecido.
func endurecer(liga: bool) -> void:
	if crosta.is_empty() and liga:
		for i in 9:
			var a := TAU * i / 9.0
			var alto := _alto()
			var raio := 0.3 if plano != "quad" else 0.32
			crosta.append(Arte.bola(corpo, Arte.mat(Color("9a958c"), "rocha"), Vector3(cos(a) * raio, alto * (0.66 + 0.14 * (i % 3)), sin(a) * raio * (1.6 if plano == "quad" else 0.8)), Vector3(0.27, 0.24, 0.24), Vector3(a, a, 0)))
	for n in crosta:
		n.visible = liga


## m = Monstro da luta (ou um dicionário parecido, na vitrine).
func posar(m, dt: float) -> void:
	tempo += dt
	var e: String = m.estado
	var t: float = m.t
	var forma := ""
	var p := 0.0
	if not m.golpe.is_empty():
		forma = m.golpe["forma"]["t"]
		match e:
			"preparo": p = clampf(t / maxf(0.05, m.tempo_preparo()), 0.0, 1.0)
			"ativo": p = clampf(t / maxf(0.05, float(m.golpe["ativo"])), 0.0, 1.0)
			"recup": p = clampf(t / maxf(0.05, m.tempo_recup()), 0.0, 1.0)
	var anda: bool = m.movendo or (e == "ativo" and forma == "investida")
	var rapido := 2.4 if e == "ativo" else 1.0
	andar = lerpf(andar, 1.0 if anda else 0.0, 1.0 - exp(-9.0 * dt))
	passo += dt * 8.5 * rapido / sqrt(k) * (1.0 if anda else 0.0)
	var resp := sin(tempo * 2.0)
	var pos := Vector3(0, base_y, 0)
	var rot := Vector3.ZERO
	var esc := Vector3(1.0 + resp * 0.008, 1.0 - resp * 0.012, 1.0 + resp * 0.008)
	var cab := Vector3(resp * 0.04, sin(tempo * 0.8) * 0.12, 0)
	var bd := Vector3(sin(passo) * 0.5 * andar - 0.15, 0, 0.12)
	var be := Vector3(-sin(passo) * 0.5 * andar - 0.1, 0, -0.12)
	var asa := sin(tempo * (5.0 if anda else 2.0)) * 0.35
	if base_y > 0.0:
		pos.y += sin(tempo * 1.7) * 0.06
	pos.y += absf(sin(passo)) * 0.05 * andar
	rot.x = 0.08 * andar
	var acende := 0.0
	var tremor := 0.0
	match e:
		"entrada", "transicao":
			var u := clampf(t / 1.2, 0.0, 1.0)
			cab.x = -0.6 * sin(u * PI)
			rot.x = -0.18 * sin(u * PI)
			bd = Vector3(-1.6 * sin(u * PI), 0, 0.7)
			be = Vector3(-1.6 * sin(u * PI), 0, -0.7)
			asa = sin(tempo * 14.0) * 0.7
			tremor = 0.02
			acende = sin(u * PI)
		"preparo":
			var q := ease(p, 0.45)
			acende = p
			match forma:
				"investida":
					rot.x = 0.2 * q
					cab.x = 0.5 * q
					pos.z = -0.22 * q
					bd = Vector3(0.7 * q, 0, 0.3)
					be = Vector3(0.7 * q, 0, -0.3)
					if pernas.size() > 0:
						tremor = 0.012 * q
				"salto", "chuva":
					rot.x = -0.42 * q if plano == "quad" else -0.22 * q
					pos.y += (0.16 if plano == "quad" else 0.05) * q
					bd = Vector3(-2.7 * q, 0, 0.35)
					be = Vector3(-2.7 * q, 0, -0.35)
					cab.x = -0.3 * q
					if forma == "salto" and p > 0.6:
						pos.y += sin((p - 0.6) / 0.4 * PI) * 0.9
				"anel":
					esc = Vector3(1.0 + 0.1 * q, 1.0 - 0.22 * q, 1.0 + 0.1 * q)
					tremor = 0.03 * q
					bd = Vector3(-0.7 * q, 0, -0.5 * q)
					be = Vector3(-0.7 * q, 0, 0.5 * q)
				"proj", "zona", "minas", "cura":
					bd = Vector3(-1.9 * q, 0, 0.2)
					be = Vector3(-1.2 * q, 0, -0.3)
					cab.x = -0.35 * q
					rot.x = -0.1 * q
				"oculto":
					esc = Vector3.ONE * (1.0 - 0.25 * q)
				_:
					var tras: bool = m.golpe["forma"].get("tras", false)
					bd = Vector3(-2.1 * q, 0.5 * q, 0.3)
					be = Vector3(0.4 * q, 0, -0.2)
					rot.y = 0.45 * q if plano != "quad" else 0.12 * q
					cab.x = 0.45 * q if plano == "quad" else -0.1 * q
					pos.z = -0.1 * q
					if tras:
						rot.x = 0.3 * q
						cab.y = 1.0 * q
		"ativo":
			acende = 1.0
			match forma:
				"investida":
					rot.x = 0.24
					cab.x = 0.6
					bd = Vector3(0.9, 0, 0.3)
					be = Vector3(0.9, 0, -0.3)
				"salto", "chuva":
					rot.x = 0.2
					esc = Vector3(1.12, 0.84, 1.12)
					bd = Vector3(0.1, 0, 0.3)
					be = Vector3(0.1, 0, -0.3)
				"anel":
					esc = Vector3(1.0, 1.0, 1.0) * lerpf(1.25, 1.0, p)
					bd = Vector3(-1.4, 0, 1.3)
					be = Vector3(-1.4, 0, -1.3)
					asa = 0.9
				"proj", "zona", "minas", "cura":
					bd = Vector3(-1.4, 0, 0.0)
					rot.x = 0.14
					cab.x = 0.2
				_:
					var tras: bool = m.golpe["forma"].get("tras", false)
					bd = Vector3(-0.35, -0.9, 0.1)
					rot.y = lerpf(0.2, -0.55, p) if plano != "quad" else lerpf(0.4, -0.4, p)
					cab.x = -0.35 if plano == "quad" else 0.1
					pos.z = 0.26 * sin(p * PI) * (-1.0 if tras else 1.0)
					rot.x = 0.42 if tras else 0.12
		"recup":
			var q := 1.0 - p
			rot.x = 0.16 * q
			cab.x = 0.3 * q
			bd = bd.lerp(Vector3(-0.2, -0.6, 0.1), q)
			esc.y *= 1.0 - 0.05 * q * (0.5 + 0.5 * sin(tempo * 9.0))
		"atordoado", "desfeito":
			rot.z = 0.14 * sin(tempo * 2.6)
			rot.x = 0.2
			cab = Vector3(0.55, sin(tempo * 2.6) * 0.4, 0.2)
			pos.y -= 0.12 if base_y == 0.0 else base_y * 0.8
			bd = Vector3(0.2, 0, 0.3)
			be = Vector3(0.2, 0, -0.3)
			asa = -0.5
			if e == "desfeito":
				esc = Vector3(1.25, 0.28, 1.25)
		"morto":
			morte = minf(1.0, morte + dt / 1.6)
			rot.z = 1.3 * ease(morte, 2.0)
			pos.y -= 0.1 * morte
			esc = Vector3.ONE * (1.0 - 0.75 * ease(morte, 4.0))
			cab.x = 0.6
	if tremor > 0.0:
		pos += Vector3(sin(tempo * 71.0), 0, cos(tempo * 83.0)) * tremor
	var v := 1.0 - exp(-(38.0 if e == "ativo" else 15.0) * dt)
	corpo.position = corpo.position.lerp(pos * k, v)
	corpo.rotation = corpo.rotation.lerp(rot, v)
	corpo.scale = corpo.scale.lerp(esc * k, v)
	if cabeca:
		cabeca.rotation = cabeca.rotation.lerp(cab, v)
	if braco_d:
		braco_d.rotation = braco_d.rotation.lerp(bd, v)
		braco_e.rotation = braco_e.rotation.lerp(be, v)
	if rabo:
		rabo.rotation = Vector3(0.12 * sin(tempo * 1.9), sin(tempo * 2.7) * 0.3, 0)
	for q in pernas:
		var f: float = passo + float(q["fase"])
		if q.get("inseto", false):
			q["no"].rotation.y = sin(f) * 0.35 * andar
			q["no"].rotation.z = q["lado"] * (0.5 + maxf(0.0, cos(f)) * 0.4 * andar)
		else:
			var raspa := 0.0
			if e == "preparo" and forma == "investida" and q["lado"] > 0 and not q["tras"]:
				raspa = maxf(0.0, sin(p * TAU * 2.0)) * 0.8
			q["no"].rotation.x = lerpf(q["no"].rotation.x, sin(f) * 0.55 * andar - raspa, 0.5)
			q["joelho"].rotation.x = maxf(0.0, -cos(f)) * 0.8 * andar + raspa * 0.9
	for i in gomos.size():
		gomos[i].position.x = sin(tempo * (6.0 if anda else 2.4) - i * 0.8) * 0.07 * (0.4 + andar) * minf(1.0, i * 0.4)
		gomos[i].position.y = 0.26 + maxf(0.0, sin(tempo * (6.0 if anda else 2.4) - i * 0.9)) * 0.06
	for a in asas:
		a["no"].rotation.z = a["lado"] * (asa + 0.15)
	for i in frouxos.size():
		var n: Node3D = frouxos[i]
		if n.has_meta("gira"):
			n.rotation.z = -tempo * (4.0 if e == "preparo" else 1.0)
		else:
			n.rotation.x = sin(tempo * 2.1 + i * 1.3) * 0.16 + andar * 0.2
			n.rotation.z = cos(tempo * 1.7 + i * 0.9) * 0.12
	olhos.emission_energy_multiplier = 1.4 + acende * 5.0
	olhos.emission = Color("ff9a3a").lerp(Color("ff3a1a"), acende)
	for n in brilhos:
		n.scale *= 1.0
	if pisca > 0.0:
		pisca -= dt
		var liga := pisca > 0.0
		for n in peles:
			if is_instance_valid(n):
				n.material_overlay = _branco if liga else null


func virar(dir: Vector2, dt: float) -> void:
	if dir != Vector2.ZERO:
		rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.y), 1.0 - exp(-14.0 * dt))

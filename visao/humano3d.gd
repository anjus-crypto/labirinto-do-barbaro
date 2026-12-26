extends Node3D
## Pessoa feita de peças rígidas. As mãos e os pés recebem um destino e o braço ou a perna
## se dobra até ele; a arma é filha da mão e aponta para onde a pose manda.
## Frente do modelo = +Z.

const Arte := preload("res://visao/arte.gd")

const APARENCIA := {
	"barbaro": {"pele": "b9774c", "roupa": "5b3a24", "tex": "couro", "cabelo": "3a2114", "alt": 1.12, "larg": 1.22, "arma": "machado"},
	"fera": {"pele": "8f6a44", "roupa": "4a3424", "tex": "pelo", "cabelo": "5e4128", "alt": 1.04, "larg": 1.02, "arma": "garras"},
	"fada": {"pele": "ecd3bb", "roupa": "3f7a55", "tex": "tecido", "cabelo": "e6d58f", "alt": 1.0, "larg": 0.82, "arma": "arco"},
	"anao": {"pele": "c98f6c", "roupa": "6a6e78", "tex": "metal", "cabelo": "a5532a", "alt": 0.8, "larg": 1.34, "arma": "martelo"},
	"draconico": {"pele": "4d8a78", "roupa": "3a3046", "tex": "escama", "cabelo": "2f5a50", "alt": 1.1, "larg": 1.08, "arma": "lanca"},
	"humano": {"pele": "d3a17c", "roupa": "5c6484", "tex": "tecido", "cabelo": "4b3423", "alt": 1.0, "larg": 1.0, "arma": "espada"},
	"humano_guerreiro": {"pele": "d3a17c", "roupa": "7d8592", "tex": "metal", "cabelo": "4b3423", "alt": 1.04, "larg": 1.1, "arma": "espada_escudo"},
	"humano_mago": {"pele": "d3a17c", "roupa": "3a3f8c", "tex": "tecido", "cabelo": "c9c4b8", "alt": 1.0, "larg": 0.94, "arma": "cajado", "saia": true},
	"humano_clerigo": {"pele": "d3a17c", "roupa": "e0d8c0", "tex": "tecido", "cabelo": "6b4a2c", "alt": 1.02, "larg": 1.02, "arma": "maca", "saia": true},
}

const BRACO := 0.2
const PERNA := 0.235

# Caminhada: 16 poses do ciclo de um pé, interpoladas com curva suave.
# Quadros 0-9 o pé está no chão indo para trás; 10-15 ele volta pelo ar.
const PASSADA := 0.15        # quanto o pé vai à frente e atrás
const ERGUE := 0.09          # altura do pé no ar
const ANDAR_Z := [1.0, 0.78, 0.56, 0.33, 0.11, -0.11, -0.33, -0.56, -0.78, -1.0, -0.85, -0.5, -0.05, 0.4, 0.75, 0.98]
const ANDAR_Y := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.1, 0.45, 0.8, 1.0, 0.85, 0.5, 0.15]
# ponta do pé: negativo levanta (calcanhar toca primeiro), positivo abaixa (impulso)
const ANDAR_PONTA := [-0.32, -0.16, -0.03, 0.0, 0.0, 0.0, 0.0, 0.08, 0.25, 0.48, 0.5, 0.25, 0.02, -0.12, -0.24, -0.33]

var raca := "humano"
var corpo: Node3D         # sobe e desce; tudo pende daqui
var tronco: Node3D
var cabeca: Node3D
var ombro := {}           # "d" e "e": {ombro, cotovelo, mao}
var perna := {}           # {quadril, joelho, pe}
var arma: Node3D
var arma_tipo := ""
var corda: Node3D
var peles: Array = []     # peças que piscam ao apanhar
var rabo: Node3D
var pisca := 0.0
var _branco: StandardMaterial3D

var mao_d := Vector3(0.2, -0.22, 0.2)
var mao_e := Vector3(-0.2, -0.26, 0.1)
var dir_arma := Vector3(0, 0.4, 1)
var _meta_d := mao_d
var _meta_e := mao_e
var _meta_dir := dir_arma
var passo := 0.0
var vel_v := 0.0
var inclina := Vector3.ZERO
var agacha := 0.0
var tempo := randf() * 10.0
var combo := 0


func montar(r: String, cores := {}) -> void:
	raca = r if APARENCIA.has(r) else "humano"
	var a: Dictionary = APARENCIA[raca].duplicate()
	a.merge(cores, true)
	var pele := Arte.mat(Color(a["pele"]), "escama" if raca == "draconico" else "pelo" if raca == "fera" else "pele", 0.0, Vector2(2, 2))
	var roupa := Arte.mat(Color(a["roupa"]), a["tex"], 0.0, Vector2(2, 1))
	var escuro := Arte.mat(Color(a["roupa"]).darkened(0.45), "couro", 0.0, Vector2(2, 1))
	var cabelo := Arte.mat(Color(a["cabelo"]), "pelo", 0.0, Vector2(2, 1))
	var l: float = a["larg"]
	Arte.sombra(self, 0.26 * l)
	corpo = Arte.no(self)
	corpo.scale = Vector3.ONE * float(a["alt"])
	tronco = Arte.no(corpo, Vector3(0, 0.5, 0))
	# tronco
	var peito_m := pele if raca in ["barbaro", "fera"] else roupa
	peles.append(Arte.bola(tronco, peito_m, Vector3(0, 0.27, 0), Vector3(0.36 * l, 0.36, 0.23 * l)))
	peles.append(Arte.cilindro(tronco, peito_m, Vector3(0, 0.1, 0), Vector3(0.25 * l, 0.22, 0.18 * l)))
	Arte.cilindro(tronco, escuro, Vector3(0, 0.0, 0), Vector3(0.28 * l, 0.07, 0.21 * l))
	Arte.caixa(tronco, Arte.mat(Color("d8b45a"), "metal"), Vector3(0, 0.0, 0.105 * l), Vector3(0.06, 0.05, 0.02))
	if a.has("saia"):
		Arte.peca(tronco, Arte.malha_cone(), roupa, Vector3(0, -0.13, 0), Vector3(0.46 * l, 0.62, 0.4 * l))
	else:
		for s in [-1, 1]:
			Arte.caixa(tronco, roupa if raca != "barbaro" else escuro, Vector3(0, -0.09, 0.1 * l * s), Vector3(0.17 * l, 0.17, 0.03), Vector3(-0.12 * s, 0, 0))
	if raca == "barbaro":
		# manto de pele, alça e pintura de guerra
		Arte.bola(tronco, cabelo, Vector3(0, 0.38, -0.05), Vector3(0.48, 0.16, 0.3))
		Arte.caixa(tronco, escuro, Vector3(0, 0.24, 0.118), Vector3(0.05, 0.42, 0.02), Vector3(0, 0, 0.75))
		Arte.caixa(tronco, Arte.mat(Color("3f6fb8")), Vector3(0.1, 0.32, 0.128), Vector3(0.1, 0.025, 0.02), Vector3(0, 0.3, 0.3))
	elif a["tex"] == "metal":
		for s in [-1, 1]:
			Arte.bola(tronco, roupa, Vector3(0.2 * l * s, 0.38, 0), Vector3(0.18, 0.13, 0.19))
	elif a.has("saia"):
		Arte.bola(tronco, roupa, Vector3(0, 0.39, -0.01), Vector3(0.4 * l, 0.12, 0.26))
	# cabeça
	cabeca = Arte.no(tronco, Vector3(0, 0.45, 0))
	Arte.cilindro(cabeca, pele, Vector3(0, 0, 0), Vector3(0.1, 0.1, 0.1))
	peles.append(Arte.bola(cabeca, pele, Vector3(0, 0.13, 0), Vector3(0.2, 0.24, 0.21)))
	peles.append(Arte.bola(cabeca, pele, Vector3(0, 0.12, 0.105), Vector3(0.04, 0.05, 0.05)))
	var olho := Arte.mat(Color("ffb347") if raca in ["fera", "draconico"] else Color("1b1410"), "", 0.8 if raca in ["fera", "draconico"] else 0.0)
	for s in [-1, 1]:
		Arte.bola(cabeca, olho, Vector3(0.045 * s, 0.155, 0.092), Vector3(0.03, 0.035, 0.02))
		Arte.caixa(cabeca, cabelo, Vector3(0.045 * s, 0.19, 0.094), Vector3(0.055, 0.014, 0.02), Vector3(0, 0, -0.2 * s))
	_cabelo(cabelo, pele, l)
	# braços e pernas
	for lado in ["d", "e"]:
		var s := 1.0 if lado == "d" else -1.0
		var o := Arte.no(tronco, Vector3(0.185 * l * s, 0.36, 0))
		var manga := pele if raca in ["barbaro", "fera"] else roupa
		var g := 0.095 * lerpf(1.0, l, 0.8)
		peles.append(Arte.bola(o, manga, Vector3.ZERO, Vector3.ONE * g * 1.35))
		peles.append(Arte.peca(o, Arte.malha_membro(), manga, Vector3(0, -BRACO * 0.5, 0), Vector3(g, BRACO, g)))
		var c := Arte.no(o, Vector3(0, -BRACO, 0))
		Arte.bola(c, manga, Vector3.ZERO, Vector3.ONE * g * 0.8)
		peles.append(Arte.peca(c, Arte.malha_membro(), pele, Vector3(0, -BRACO * 0.5, 0), Vector3(g * 0.86, BRACO, g * 0.86)))
		Arte.cilindro(c, escuro, Vector3(0, -BRACO * 0.68, 0), Vector3(g * 0.98, 0.07, g * 0.98))
		var m := Arte.no(c, Vector3(0, -BRACO, 0))
		peles.append(Arte.bola(m, pele, Vector3(0, -0.015, 0), Vector3(0.075, 0.08, 0.08) * lerpf(1.0, l, 0.6)))
		ombro[lado] = {"ombro": o, "cotovelo": c, "mao": m, "s": s}
		var q := Arte.no(corpo, Vector3(0.085 * l * s, 0.5, 0))
		var gp := 0.125 * lerpf(1.0, l, 0.7)
		Arte.peca(q, Arte.malha_membro(), escuro, Vector3(0, -PERNA * 0.5, 0), Vector3(gp, PERNA, gp))
		var j := Arte.no(q, Vector3(0, -PERNA, 0))
		Arte.bola(j, escuro, Vector3.ZERO, Vector3.ONE * gp * 0.74)
		Arte.peca(j, Arte.malha_membro(), escuro, Vector3(0, -PERNA * 0.5, 0), Vector3(gp * 0.8, PERNA, gp * 0.8))
		if raca == "barbaro":
			Arte.cilindro(j, cabelo, Vector3(0, -0.13, 0), Vector3(gp * 1.05, 0.1, gp * 1.05))
		var p := Arte.no(j, Vector3(0, -PERNA, 0))
		Arte.caixa(p, Arte.mat(Color("2c1f17"), "couro"), Vector3(0, 0.005, 0.035), Vector3(0.085, 0.06, 0.17))
		perna[lado] = {"quadril": q, "joelho": j, "pe": p, "s": s}
	if raca in ["fera", "draconico"]:
		rabo = Arte.no(tronco, Vector3(0, 0.0, -0.1))
		for i in 4:
			Arte.bola(rabo, pele, Vector3(0, -0.05 - 0.07 * i, -0.06 - 0.075 * i), Vector3(0.1, 0.13, 0.13) * (1.0 - i * (0.05 if raca == "fera" else 0.2)))
	arma_tipo = a["arma"]
	por_arma(arma_tipo)
	_branco = StandardMaterial3D.new()
	_branco.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_branco.albedo_color = Color(1, 0.9, 0.85)
	_pernas(0.0, 0.016)
	_aplicar(1.0)


func _cabelo(m: Material, pele: Material, l: float) -> void:
	Arte.bola(cabeca, m, Vector3(0, 0.18, -0.025), Vector3(0.225, 0.2, 0.22))
	match raca:
		"barbaro":
			Arte.bola(cabeca, m, Vector3(0, 0.05, 0.06), Vector3(0.16, 0.14, 0.12))
			Arte.bola(cabeca, m, Vector3(0, 0.03, -0.1), Vector3(0.17, 0.26, 0.09))
		"fera":
			for s in [-1, 1]:
				Arte.cone(cabeca, m, Vector3(0.075 * s, 0.29, -0.01), Vector3(0.08, 0.14, 0.05), Vector3(0, 0, -0.25 * s))
			Arte.bola(cabeca, pele, Vector3(0, 0.1, 0.12), Vector3(0.09, 0.075, 0.12))
			Arte.bola(cabeca, Arte.mat(Color("1b1410")), Vector3(0, 0.12, 0.18), Vector3(0.035, 0.03, 0.03))
		"fada":
			Arte.bola(cabeca, m, Vector3(0, 0.02, -0.09), Vector3(0.18, 0.4, 0.09))
			for s in [-1, 1]:
				Arte.cone(cabeca, pele, Vector3(0.125 * s, 0.15, -0.01), Vector3(0.045, 0.14, 0.03), Vector3(-0.3, 0, -1.15 * s))
				var asa := Arte.mat_plano(Color(0.65, 1.0, 0.85, 0.35))
				Arte.bola(tronco, asa, Vector3(0.2 * s, 0.36, -0.16), Vector3(0.34, 0.44, 0.015), Vector3(0, 0.5 * s, -0.5 * s))
		"anao":
			Arte.bola(cabeca, m, Vector3(0, 0.02, 0.085), Vector3(0.2, 0.22, 0.13))
			Arte.cone(cabeca, m, Vector3(0, -0.12, 0.11), Vector3(0.13, 0.2, 0.09), Vector3(PI, 0, 0))
			Arte.bola(cabeca, Arte.mat(Color("8a8f99"), "metal"), Vector3(0, 0.215, -0.01), Vector3(0.25, 0.17, 0.25))
		"draconico":
			for s in [-1, 1]:
				Arte.cone(cabeca, Arte.mat(Color("d9cba0"), "osso"), Vector3(0.07 * s, 0.29, -0.07), Vector3(0.05, 0.2, 0.05), Vector3(-0.7, 0, -0.25 * s))
			Arte.bola(cabeca, pele, Vector3(0, 0.1, 0.11), Vector3(0.12, 0.08, 0.13))
			Arte.bola(tronco, Arte.mat(Color("ff7a2a"), "", 1.6), Vector3(0, 0.28, 0.11 * l), Vector3(0.06, 0.06, 0.03))
		"humano_mago":
			Arte.cilindro(cabeca, Arte.mat(Color("2c3070"), "tecido"), Vector3(0, 0.23, 0), Vector3(0.38, 0.015, 0.38))
			Arte.cone(cabeca, Arte.mat(Color("2c3070"), "tecido"), Vector3(0, 0.38, -0.02), Vector3(0.22, 0.32, 0.22), Vector3(-0.15, 0, 0))
		"humano_guerreiro":
			Arte.bola(cabeca, Arte.mat(Color("9aa2ae"), "metal"), Vector3(0, 0.185, -0.01), Vector3(0.245, 0.22, 0.25))
			Arte.caixa(cabeca, Arte.mat(Color("a33327"), "pelo"), Vector3(0, 0.31, -0.03), Vector3(0.03, 0.09, 0.2))


## A arma nasce na origem da mão e cresce em +Z (a direção para onde aponta).
func por_arma(tipo: String) -> void:
	if arma != null:
		arma.queue_free()
	arma_tipo = tipo
	arma = Arte.no(ombro["e" if tipo == "arco" else "d"]["mao"])
	var pau := Arte.mat(Color("7a5230"), "madeira")
	var aco := Arte.mat(Color("cfd6e0"), "metal")
	var ouro := Arte.mat(Color("d8b45a"), "metal")
	var deitado := Vector3(PI / 2, 0, 0)
	match tipo:
		"machado":
			Arte.cilindro(arma, pau, Vector3(0, 0, 0.17), Vector3(0.04, 0.72, 0.04), deitado)
			Arte.cilindro(arma, Arte.mat(Color("3c2817"), "couro"), Vector3(0, 0, 0.0), Vector3(0.05, 0.14, 0.05), deitado)
			for s in [-1, 1]:
				Arte.peca(arma, Arte.malha_telhado(), aco, Vector3(0, 0.12 * s, 0.45), Vector3(0.27, 0.2, 0.035), Vector3(0, PI / 2, 0) if s < 0 else Vector3(PI, PI / 2, 0))
			Arte.caixa(arma, ouro, Vector3(0, 0, 0.45), Vector3(0.055, 0.07, 0.12))
		"martelo":
			Arte.cilindro(arma, pau, Vector3(0, 0, 0.17), Vector3(0.045, 0.7, 0.045), deitado)
			Arte.caixa(arma, Arte.mat(Color("878d99"), "metal"), Vector3(0, 0, 0.5), Vector3(0.17, 0.34, 0.17))
			for s in [-1, 1]:
				Arte.caixa(arma, ouro, Vector3(0, 0.15 * s, 0.5), Vector3(0.19, 0.04, 0.19))
		"lanca":
			Arte.cilindro(arma, pau, Vector3(0, 0, 0.2), Vector3(0.032, 1.3, 0.032), deitado)
			Arte.cone(arma, aco, Vector3(0, 0, 0.98), Vector3(0.09, 0.28, 0.03), deitado)
			Arte.cone(arma, Arte.mat(Color("a33327"), "pelo"), Vector3(0, 0, 0.8), Vector3(0.09, 0.12, 0.09), -deitado)
		"espada", "espada_escudo":
			var comp := 0.62 if tipo == "espada_escudo" else 0.5
			Arte.cilindro(arma, Arte.mat(Color("3c2817"), "couro"), Vector3(0, 0, -0.02), Vector3(0.035, 0.15, 0.035), deitado)
			Arte.caixa(arma, ouro, Vector3(0, 0, 0.07), Vector3(0.035, 0.2, 0.035))
			Arte.caixa(arma, aco, Vector3(0, 0, 0.08 + comp * 0.5), Vector3(0.018, 0.065, comp))
			Arte.cone(arma, aco, Vector3(0, 0, 0.12 + comp), Vector3(0.018, 0.09, 0.065), Vector3(PI / 2, 0, 0))
			if tipo == "espada_escudo":
				var e := Arte.no(ombro["e"]["mao"], Vector3(0, 0.05, 0.05))
				Arte.cilindro(e, Arte.mat(Color("7a3428"), "madeira"), Vector3.ZERO, Vector3(0.4, 0.04, 0.4), deitado)
				Arte.bola(e, ouro, Vector3(0, 0, 0.03), Vector3(0.12, 0.12, 0.06))
		"maca":
			Arte.cilindro(arma, pau, Vector3(0, 0, 0.15), Vector3(0.036, 0.5, 0.036), deitado)
			Arte.bola(arma, ouro, Vector3(0, 0, 0.42), Vector3.ONE * 0.16)
			for i in 6:
				Arte.caixa(arma, ouro, Vector3(cos(TAU * i / 6) * 0.08, sin(TAU * i / 6) * 0.08, 0.42), Vector3(0.03, 0.08, 0.13), Vector3(0, 0, TAU * i / 6 - PI / 2))
		"cajado":
			Arte.cilindro(arma, pau, Vector3(0, 0, 0.12), Vector3(0.038, 1.0, 0.038), deitado)
			Arte.rosca(arma, ouro, Vector3(0, 0, 0.66), Vector3(0.2, 0.2, 0.2))
			Arte.bola(arma, Arte.mat(Color("8f8bff"), "", 2.0), Vector3(0, 0, 0.66), Vector3.ONE * 0.12)
		"garras":
			for lado in ["d", "e"]:
				var g := arma if lado == "d" else Arte.no(ombro["e"]["mao"])
				g.set_meta("garra", true)
				for i in 3:
					Arte.cone(g, Arte.mat(Color("ece4d0"), "osso"), Vector3((i - 1) * 0.035, 0, 0.1), Vector3(0.024, 0.2, 0.024), deitado)
				if lado == "e":
					arma.set_meta("outra", g)
		"arco":
			var n := 9
			for i in n:
				var an := lerpf(-1.15, 1.15, float(i) / (n - 1))
				Arte.cilindro(arma, pau, Vector3(0, sin(an) * 0.4, cos(an) * 0.24 - 0.2), Vector3(0.032, 0.13, 0.032), Vector3(-an, 0, 0))
			corda = Arte.no(arma)
			for s in [-1, 1]:
				Arte.cilindro(corda, Arte.mat(Color("f0ead8")), Vector3.ZERO, Vector3(0.008, 1, 0.008))
			Arte.cilindro(corda, pau, Vector3.ZERO, Vector3(0.012, 0.5, 0.012), deitado)


func _mover_corda(puxa: float) -> void:
	if corda == null:
		return
	var meio := Vector3(0, 0, -0.1 - puxa * 0.3)
	for i in 2:
		var ponta := Vector3(0, 0.365 * (1 if i == 1 else -1), -0.1)
		var n: Node3D = corda.get_child(i)
		n.position = (ponta + meio) * 0.5
		n.scale.y = ponta.distance_to(meio)
		n.rotation = Vector3(atan2((ponta - meio).z, (ponta - meio).y), 0, 0)
	corda.get_child(2).position = meio + Vector3(0, 0, 0.25)
	corda.get_child(2).visible = puxa > 0.05


# ---------------------------------------------------------------- dobrar braços e pernas

static func _dobra(alvo: Vector3, a: float, b: float, polo: Vector3) -> Array:
	var d := clampf(alvo.length(), 0.06, a + b - 0.002)
	var eixo_y := -alvo.normalized()
	var x := eixo_y.cross(polo)     # assim joelho e cotovelo dobram para o lado do polo
	x = x.normalized() if x.length() > 0.01 else Vector3.RIGHT
	var z := x.cross(eixo_y)
	var ang1 := acos(clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0))
	var ang2 := PI - acos(clampf((a * a + b * b - d * d) / (2.0 * a * b), -1.0, 1.0))
	return [Basis(x, eixo_y, z) * Basis(Vector3.RIGHT, -ang1), Basis(Vector3.RIGHT, ang2)]


func _braco(lado: String, alvo: Vector3) -> void:
	var b: Dictionary = ombro[lado]
	var r := _dobra(alvo, BRACO, BRACO, Vector3(0.7 * b["s"], -0.6, -0.8))
	b["ombro"].basis = r[0]
	b["cotovelo"].basis = r[1]
	# a mão não herda o giro do braço: o escudo continua virado para a frente
	b["mao"].basis = (r[0] * r[1]).inverse()


func _aplicar(k: float) -> void:
	mao_d = mao_d.lerp(_meta_d, k)
	mao_e = mao_e.lerp(_meta_e, k)
	dir_arma = dir_arma.lerp(_meta_dir, k)
	if dir_arma.length() < 0.05:
		dir_arma = _meta_dir
	_braco("d", mao_d)
	_braco("e", mao_e)
	# a mão segura; a direção vem da pose, no espaço do corpo
	var z := (corpo.global_basis.orthonormalized() * dir_arma).normalized() if is_inside_tree() else dir_arma.normalized()
	var cima := corpo.global_basis.y.normalized() if is_inside_tree() else Vector3.UP
	if absf(z.dot(cima)) > 0.97:
		cima = corpo.global_basis.z.normalized() * -signf(z.y) if is_inside_tree() else Vector3.BACK
	if arma != null and is_inside_tree():
		var x := cima.cross(z).normalized()
		var base := Basis(x, z.cross(x), z).scaled(corpo.global_basis.get_scale())
		arma.global_basis = base
		if arma.has_meta("outra"):
			arma.get_meta("outra").global_basis = base


## Lê uma das curvas de 16 poses no ponto u (0 a 1 do ciclo).
static func _ciclo(curva: Array, u: float) -> float:
	var n := curva.size()
	var x := fposmod(u, 1.0) * n
	var i := int(x) % n
	return cubic_interpolate(curva[i], curva[(i + 1) % n], curva[(i + n - 1) % n], curva[(i + 2) % n], x - floorf(x))


func _pernas(vel: float, dt: float) -> void:
	var anda := clampf(vel / 2.3, 0.0, 1.0)
	vel_v = lerpf(vel_v, anda, 1.0 - exp(-12.0 * dt))
	passo += dt * (3.0 + vel * 3.9) * (1.0 if vel > 0.1 else 0.0)
	# quadril baixo quando o calcanhar toca, alto quando passa por cima do pé de apoio
	var balanco := (-0.02 + 0.015 * (1.0 - cos(passo * 2.0))) * vel_v
	corpo.position.y = lerpf(corpo.position.y, (balanco - agacha) * corpo.scale.y, 1.0 - exp(-20.0 * dt))
	for lado in ["d", "e"]:
		var p: Dictionary = perna[lado]
		var u := passo / TAU + (0.0 if lado == "d" else 0.5)
		# desconta a altura do corpo para o pé de apoio não sair do chão
		var chao: float = -0.45 - corpo.position.y / corpo.scale.y
		var pe := Vector3(0, chao + _ciclo(ANDAR_Y, u) * ERGUE * vel_v, _ciclo(ANDAR_Z, u) * PASSADA * vel_v)
		pe.x = 0.03 * p["s"] * (1.0 + agacha * 2.0)
		pe.z += (0.08 if lado == "e" else -0.09) * (1.0 - vel_v)
		var r := _dobra(pe, PERNA, PERNA, Vector3(0, 0.2, 1.0))
		p["quadril"].basis = r[0]
		p["joelho"].basis = r[1]
		p["pe"].basis = (r[0] * r[1]).inverse() * Basis(Vector3.RIGHT, _ciclo(ANDAR_PONTA, u) * vel_v)


# ---------------------------------------------------------------- pose

## e: {estado, fase, p (0 a 1 da fase), vel (m/s), tipo, combo, graus}
func posar(e: Dictionary, dt: float) -> void:
	tempo += dt
	var resp := sin(tempo * 2.2)
	var rapidez := 14.0
	var inc := Vector3(0.05 + 0.13 * vel_v, 0, 0)
	agacha = 0.0
	var balanca := cos(passo) * vel_v     # +1: pé direito à frente, braço esquerdo à frente
	_meta_d = Vector3(0.07, -0.26 + resp * 0.008 + balanca * balanca * 0.02, 0.15 - balanca * 0.09)
	_meta_e = Vector3(-0.04, -0.345 - resp * 0.008 + balanca * balanca * 0.04, 0.05 + balanca * 0.14)
	_meta_dir = Vector3(0.05, 0.55, 1.0)
	var puxa := 0.0
	match arma_tipo:
		"machado", "martelo":
			# segura com as duas mãos: a esquerda fica no cabo, mais à frente
			_meta_d = Vector3(-0.02, -0.25 + resp * 0.008, 0.16 - balanca * 0.03)
			_meta_dir = Vector3(-0.42, 0.5, 1.0)
		"lanca":
			_meta_d = Vector3(0.05, -0.2, 0.06)
			_meta_dir = Vector3(-0.05, 0.16, 1.0)
		"cajado":
			_meta_d = Vector3(0.09, -0.16, 0.2)
			_meta_dir = Vector3(0.0, 1.0, 0.28)
		"arco":
			_meta_e = Vector3(-0.02, -0.2, 0.26)
			_meta_d = Vector3(-0.06, -0.26, 0.16)
			_meta_dir = Vector3(0.05, 0.1, 1.0)
		"garras":
			_meta_d = Vector3(0.05, -0.2, 0.22 - balanca * 0.1)
			_meta_e = Vector3(-0.05, -0.2, 0.22 + balanca * 0.1)
			_meta_dir = Vector3(0, 0.2, 1.0)
		"espada_escudo":
			_meta_e = Vector3(0.02, -0.16, 0.25)
	var p: float = e.get("p", 0.0)
	var lado := 1.0 if int(e.get("combo", 0)) % 2 == 1 else -1.0
	var giro := 0.0
	match String(e.get("estado", "livre")):
		"leve", "pesado":
			rapidez = 34.0
			var forte: bool = e["estado"] == "pesado"
			var meio := deg_to_rad(float(e.get("graus", 90.0))) * 0.62
			if arma_tipo in ["arco", "cajado"]:
				match String(e["fase"]):
					"preparo":
						puxa = p
						_meta_e = Vector3(-0.0, -0.06, 0.38)
						_meta_d = Vector3(-0.12, -0.05, 0.2 - 0.18 * p)
						giro = -0.35
						if arma_tipo == "cajado":
							_meta_d = Vector3(0.05, 0.06 + 0.1 * p, 0.1)
							_meta_dir = Vector3(0, 1.0, -0.3 * p)
							giro = 0.15
					_:
						_meta_e = Vector3(0, -0.06, 0.36)
						_meta_d = Vector3(0.0, -0.06, -0.05) if arma_tipo == "arco" else Vector3(-0.02, -0.02, 0.38)
						if arma_tipo == "cajado":
							_meta_dir = Vector3(0, 0.15, 1.0)
			elif arma_tipo == "lanca":
				match String(e["fase"]):
					"preparo":
						_meta_d = Vector3(0.04, -0.16, 0.05 - 0.25 * p)
						giro = -0.5 * p
						agacha = 0.05 * p * (2.0 if forte else 1.0)
					"ativo":
						_meta_d = Vector3(-0.06, -0.1, 0.4)
						giro = 0.35
						agacha = 0.05
						rapidez = 60.0
					_:
						_meta_d = Vector3(-0.02, -0.14, 0.3 - 0.2 * p)
				_meta_dir = Vector3(-giro * 0.3, 0.04, 1.0)
			elif forte:
				match String(e["fase"]):
					"preparo":
						var q := ease(p, 0.4)
						_meta_d = Vector3(0.0, -0.1 + 0.42 * q, 0.16 - 0.16 * q)
						_meta_dir = Vector3(0.1, 0.4 + q, 1.0 - 1.9 * q)
						inc.x = -0.2 * q
						agacha = 0.03 * q
					"ativo":
						_meta_d = Vector3(-0.05, -0.2, 0.36)
						_meta_dir = Vector3(0, -0.42, 1.0)
						inc.x = 0.55
						agacha = 0.09
						rapidez = 55.0
					_:
						_meta_d = Vector3(-0.04, -0.27, 0.32 - 0.12 * p)
						_meta_dir = Vector3(0, -0.4 + 0.7 * p, 1.0)
						inc.x = 0.5 * (1.0 - p)
						agacha = 0.09 * (1.0 - p)
			else:
				var ang := 0.0
				match String(e["fase"]):
					"preparo":
						ang = meio * lado * ease(p, 0.5) * 1.15
						giro = ang * 0.5
					"ativo":
						ang = lerpf(meio, -meio, ease(minf(1.0, p * 1.15), 0.7)) * lado
						giro = ang * 0.55
						rapidez = 90.0
					_:
						ang = -meio * lado * (1.0 - p * 0.8)
						giro = ang * 0.4
				var rumo := Vector3(sin(ang), 0, cos(ang))
				_meta_d = Vector3(-0.1, -0.12, 0.06) + rumo * 0.28
				_meta_dir = rumo + Vector3(0, 0.02, 0)
				agacha = 0.035
				if arma_tipo == "garras" and lado < 0.0:
					_meta_e = Vector3(0.1, -0.12, 0.06) + rumo * 0.28
					_meta_d = Vector3(0.05, -0.2, 0.15)
		"esquiva":
			agacha = 0.17
			inc.x = 0.75
			rapidez = 26.0
			_meta_d = Vector3(0.0, -0.2, 0.2)
			_meta_e = Vector3(0.0, -0.2, 0.2)
			_meta_dir = Vector3(0.25, 0.1, -1.0)
		"frasco":
			_meta_e = Vector3(0.12, 0.08, 0.16)
			inc.x = -0.14
			cabeca.rotation.x = lerpf(cabeca.rotation.x, -0.5, 0.2)
		"ativa":
			_meta_e = Vector3(-0.02, 0.12, 0.3)
			_meta_d = Vector3(0.05, 0.18, 0.16)
			_meta_dir = Vector3(0, 1.0, 0.25)
			inc.x = -0.1
			agacha = 0.04
			rapidez = 30.0
		"dano":
			inc.x = -0.42
			agacha = 0.05
			_meta_d = Vector3(0.15, -0.12, 0.08)
			_meta_e = Vector3(-0.15, -0.12, 0.08)
			rapidez = 30.0
		"morto":
			agacha = 0.3
			inc.x = 1.25 * minf(1.0, p)
			_meta_d = Vector3(0.1, -0.2, 0.25)
			_meta_dir = Vector3(0.6, -0.4, 1.0)
			rapidez = 6.0
		"fala":
			_meta_e = Vector3(-0.02, -0.12 + sin(tempo * 5.0) * 0.05, 0.22)
			_meta_d = Vector3(0.07, -0.33, 0.06)
	if String(e.get("estado", "")) != "frasco":
		cabeca.rotation = cabeca.rotation.lerp(Vector3(-inc.x * 0.6, -giro * 0.7, sin(tempo * 0.7) * 0.03), 0.25)
	var k := 1.0 - exp(-rapidez * dt)
	if String(e.get("estado", "livre")) == "livre":
		giro = balanca * 0.1
	if arma_tipo in ["machado", "martelo", "lanca"] and not String(e.get("estado", "")) in ["frasco", "esquiva"]:
		# a segunda mão acompanha o cabo da arma
		_meta_e = mao_d + Vector3(0.37, 0, 0) * float(APARENCIA[raca]["larg"]) + dir_arma.normalized() * 0.2
	inclina = inclina.lerp(Vector3(inc.x, giro, -balanca * 0.05), k)
	tronco.rotation = inclina
	tronco.position.y = 0.5
	_pernas(float(e.get("vel", 0.0)), dt)
	_aplicar(k)
	_mover_corda(puxa)
	if rabo != null:
		rabo.rotation = Vector3(0.1 + 0.1 * resp, sin(tempo * 3.0) * 0.25 + balanca * 0.2, 0)
	if pisca > 0.0:
		pisca -= dt
		var liga := pisca > 0.0
		for m in peles:
			m.material_overlay = _branco if liga else null


func piscar(s := 0.09) -> void:
	pisca = s


## Sem arma na mão (gente da cidade).
func desarmar() -> void:
	if arma != null:
		arma.visible = false
	if arma != null and arma.has_meta("outra"):
		arma.get_meta("outra").visible = false
	arma_tipo = ""


func virar(dir: Vector2, dt: float, rapidez := 18.0) -> void:
	if dir == Vector2.ZERO:
		return
	rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.y), 1.0 - exp(-rapidez * dt))

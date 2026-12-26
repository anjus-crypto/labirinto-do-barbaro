extends RefCounted
## Constrói os lugares e os objetos em 3D: covil, labirinto, treino e a cidade de Velgard.

const Arte := preload("res://visao/arte.gd")
const Humano := preload("res://visao/humano3d.gd")
const Mon := preload("res://visao/monstro3d.gd")
const W := preload("res://scripts/world_data.gd")
const City := preload("res://scripts/city.gd")
const M := 0.01

## Cada andar tem a própria pedra: [parede, piso, textura da parede, textura do piso, enfeite]
const TEMA := [
	["8d8794", "7d7884", "parede", "piso", "osso"],
	["7a8478", "69736a", "rocha", "rocha", "teia"],
	["8f7f86", "7f7078", "parede", "rocha", "cogumelo"],
	["9a8a70", "86785f", "parede", "piso", "livro"],
	["9c6f58", "7c5c4c", "rocha", "piso", "brasa"],
	["6f8790", "5c727a", "parede", "piso", "osso"],
	["8aa6c4", "7c98b4", "rocha", "cristal", "gelo"],
	["b09c86", "a08c78", "rocha", "rocha", "coral"],
	["7d6f98", "675c80", "parede", "piso", "cristal"],
	["8c4c56", "6c3c46", "rocha", "rocha", "brasa"],
]


static func _tema(andar: int) -> Array:
	return TEMA[clampi(andar, 1, 10) - 1]


static func _chao(pai: Node3D, r: Rect2, m: Material, y := 0.0) -> MeshInstance3D:
	var c := r.get_center()
	return Arte.peca(pai, Arte.malha_chao(), m, Vector3(c.x, y, c.y), Vector3(r.size.x, 1, r.size.y))


static func _tocha(v, pos: Vector3, alcance := 4.0) -> Dictionary:
	var n := Arte.no(v.cena, pos)
	var ferro := Arte.mat(Color("3a3638"), "metal")
	Arte.cilindro(n, ferro, Vector3(0, -0.3, 0), Vector3(0.06, 0.6, 0.06))
	Arte.cone(n, ferro, Vector3(0, 0.0, 0), Vector3(0.2, 0.16, 0.2), Vector3(PI, 0, 0))
	var chama := Arte.no(n, Vector3(0, 0.08, 0))
	Arte.cone(chama, Arte.mat(Color("ff8a30"), "", 2.2), Vector3(0, 0.12, 0), Vector3(0.17, 0.3, 0.17))
	Arte.cone(chama, Arte.mat(Color("ffe08a"), "", 2.6), Vector3(0, 0.08, 0.03), Vector3(0.09, 0.18, 0.09))
	v.folhas[chama] = 1.0
	var f := {"pos": pos + Vector3(0, 0.35, 0.1), "cor": Color("ff9a4a"), "alcance": alcance, "acesa": true, "chama": chama}
	v.fontes.append(f)
	return f


static func _pedras(pai: Node3D, pos: Vector3, n: int, m: Material, raio: float, rr: RandomNumberGenerator) -> void:
	for i in n:
		var a := rr.randf() * TAU
		var t := rr.randf_range(0.08, 0.24)
		Arte.bola(pai, m, pos + Vector3(cos(a), 0, sin(a)) * raio * rr.randf() + Vector3(0, t * 0.25, 0), Vector3(t * 1.3, t, t * 1.1), Vector3(a, a * 2.0, 0))


static func _enfeite(pai: Node3D, tipo: String, pos: Vector3, rr: RandomNumberGenerator) -> void:
	var n := Arte.no(pai, pos)
	n.rotation.y = rr.randf() * TAU
	match tipo:
		"osso":
			for i in 3:
				Arte.cilindro(n, Arte.mat(Color("d8cfb8"), "osso"), Vector3(i * 0.09 - 0.1, 0.03, 0), Vector3(0.045, 0.3, 0.045), Vector3(PI / 2, i * 0.7, 0))
			Arte.bola(n, Arte.mat(Color("d8cfb8"), "osso"), Vector3(0.12, 0.08, 0.14), Vector3(0.16, 0.15, 0.18))
		"cogumelo":
			for i in 3:
				var h := rr.randf_range(0.12, 0.3)
				var p := Vector3(rr.randf_range(-0.2, 0.2), 0, rr.randf_range(-0.2, 0.2))
				Arte.cilindro(n, Arte.mat(Color("d8ccb0")), p + Vector3(0, h * 0.5, 0), Vector3(0.05, h, 0.05))
				Arte.bola(n, Arte.mat(Color("b05a78"), "gosma", 0.25), p + Vector3(0, h, 0), Vector3(0.2, 0.12, 0.2))
		"cristal", "gelo":
			var cor := Color("9a7ae0") if tipo == "cristal" else Color("a8dcff")
			for i in 4:
				Arte.cone(n, Arte.mat(cor, "cristal", 0.45), Vector3(rr.randf_range(-0.18, 0.18), 0.16, rr.randf_range(-0.14, 0.14)), Vector3(0.12, rr.randf_range(0.25, 0.5), 0.12), Vector3(rr.randf_range(-0.4, 0.4), 0, rr.randf_range(-0.4, 0.4)))
		"coral":
			for i in 5:
				Arte.cilindro(n, Arte.mat(Color("e08a78"), "osso"), Vector3(0, 0.16, 0), Vector3(0.05, 0.36, 0.05), Vector3(sin(i * 1.3) * 0.7, 0, cos(i * 1.3) * 0.7))
		"brasa":
			_pedras(n, Vector3.ZERO, 5, Arte.mat(Color("3c3230"), "rocha"), 0.2, rr)
			Arte.bola(n, Arte.mat(Color("ff6a20"), "", 1.4), Vector3(0, 0.03, 0), Vector3(0.14, 0.06, 0.14))
		"livro":
			for i in 4:
				Arte.caixa(n, Arte.mat([Color("7a3a34"), Color("3a5a6a"), Color("6a5a34")][i % 3], "couro"), Vector3(0, 0.03 + i * 0.05, 0), Vector3(0.24, 0.045, 0.17), Vector3(0, i * 0.4, 0))
		"teia":
			_pedras(n, Vector3.ZERO, 3, Arte.mat(Color("6f7a6c"), "rocha"), 0.2, rr)
			for i in 3:
				Arte.cilindro(n, Arte.mat(Color("5a7a48"), "tecido"), Vector3(i * 0.08 - 0.08, 0.14, 0), Vector3(0.03, 0.28, 0.03), Vector3(0.3 * (i - 1), 0, 0.4 * (i - 1)))


# ---------------------------------------------------------------- covil

static func covil(v, c, andar: int) -> void:
	var t := _tema(andar)
	var rr := RandomNumberGenerator.new()
	rr.seed = andar * 31 + int(c.pilares[0]["pos"].y)
	var r := Rect2(c.sala.position * M, c.sala.size * M)
	var parede := Arte.mat(Color(t[0]), t[2])
	_chao(v.cena, r, Arte.mat(Color(t[1]), t[3], 0.0, Vector2(r.size.x * 0.5, r.size.y * 0.5)))
	_chao(v.cena, r.grow(14.0), Arte.mat(Color("0d0c12")), -0.03)
	var e := 0.5
	Arte.peca(v.cena, Arte.blocos([Rect2(r.position.x - e, r.position.y - e, r.size.x + e * 2, e), Rect2(r.position.x - e, r.position.y, e, r.size.y), Rect2(r.end.x, r.position.y, e, r.size.y)], 1.25, 0.6), parede)
	# a parede da frente é baixa para não tapar a luta
	Arte.peca(v.cena, Arte.blocos([Rect2(r.position.x - e, r.end.y, r.size.x + e * 2, e)], 0.28, 0.6), parede)
	# colunas na parede do fundo e a porta por onde se entra
	var x := r.position.x + 1.0
	while x < r.end.x:
		Arte.caixa(v.cena, Arte.mat(Color(t[0]).darkened(0.18), t[2]), Vector3(x, 0.72, r.position.y - 0.05), Vector3(0.34, 1.44, 0.3))
		x += 2.0
	Arte.caixa(v.cena, Arte.mat(Color("4a3626"), "madeira"), Vector3(r.position.x - 0.02, 0.55, r.get_center().y), Vector3(0.12, 1.1, 1.1))
	var pil := []
	for p in c.pilares:
		var n := Arte.no(v.cena, v.v3(p["pos"]))
		var d: float = p["raio"] * M * 2.0
		Arte.sombra(n, p["raio"] * M * 1.2)
		Arte.cilindro(n, parede, Vector3(0, 0.6, 0), Vector3(d, 1.2, d))
		Arte.cilindro(n, Arte.mat(Color(t[0]).lightened(0.1), t[2]), Vector3(0, 0.08, 0), Vector3(d * 1.25, 0.16, d * 1.25))
		Arte.cilindro(n, Arte.mat(Color(t[0]).lightened(0.1), t[2]), Vector3(0, 1.22, 0), Vector3(d * 1.2, 0.14, d * 1.2))
		pil.append(n)
	v.cena.set_meta("pilares", pil)
	for tc in c.tochas:
		_tocha(v, v.v3(tc["pos"], 0.75), 4.6)
	for i in 14:
		var lado := i % 3
		var p := Vector2(rr.randf_range(r.position.x + 0.3, r.end.x - 0.3), r.position.y + rr.randf_range(0.1, 0.35))
		if lado == 1:
			p = Vector2(r.position.x + 0.25, rr.randf_range(r.position.y + 0.3, r.end.y - 0.3))
		elif lado == 2:
			p = Vector2(r.end.x - 0.25, rr.randf_range(r.position.y + 0.3, r.end.y - 0.3))
		_enfeite(v.cena, t[4], Vector3(p.x, 0, p.y), rr)


static func derrubar(n: Node3D) -> void:
	for f in n.get_children():
		f.queue_free()
	var rr := RandomNumberGenerator.new()
	rr.seed = 5
	_pedras(n, Vector3.ZERO, 14, Arte.mat(Color("85808a"), "rocha"), 0.55, rr)


static func poca(cena: Node3D, p: Dictionary) -> Node3D:
	var n := Arte.no(cena, Vector3(p["pos"].x * M, 0, p["pos"].y * M))
	var d: float = p["raio"] * M * 2.0
	var agua := Arte.mat(Color("4a90b8"), "agua", 0.0, Vector2(2, 2))
	Arte.cilindro(n, agua, Vector3(0, 0.004, 0), Vector3(d, 0.012, d))
	var raio := Arte.cilindro(n, Arte.mat_plano(Color(0.75, 0.95, 1.0, 0.6), "", true), Vector3(0, 0.02, 0), Vector3(d, 0.02, d))
	raio.visible = false
	return n


static func objeto(v, o: Dictionary, c) -> Node3D:
	var pai: Node3D = v.cena
	var tipo: String = o["tipo"]
	if tipo == "sombra":
		# cópia falsa do monstro: igual, mas um pouco mais escura
		var falso := Mon.new()
		pai.add_child(falso)
		var f: Dictionary = c.m.f.duplicate(true)
		f["corpo"]["cor"] = Color(f["corpo"]["cor"]).darkened(0.35).to_html(false)
		falso.montar(f)
		return falso
	var n := Arte.no(pai)
	Arte.sombra(n, o["raio"] * M)
	var rr := RandomNumberGenerator.new()
	rr.seed = int(o["id"])
	match tipo:
		"monte":
			_pedras(n, Vector3.ZERO, 9, Arte.mat(Color("a89a80"), "rocha"), 0.26, rr)
			Arte.bola(n, Arte.mat(Color("ffc24a"), "cristal", 0.8), Vector3(0, 0.2, 0), Vector3(0.16, 0.16, 0.16))
		"ninho":
			Arte.rosca(n, Arte.mat(Color("7a5c34"), "madeira"), Vector3(0, 0.1, 0), Vector3(0.7, 0.5, 0.7))
			for i in 4:
				Arte.cilindro(n, Arte.mat(Color("d0d4dc"), "metal"), Vector3(sin(i * 1.6) * 0.12, 0.16, cos(i * 1.6) * 0.12), Vector3(0.03, 0.34, 0.03), Vector3(1.0, i, 0.4))
		"nucleo":
			Arte.bola(n, Arte.mat(Color("ff5ac8"), "cristal", 1.6), Vector3(0, 0.35, 0), Vector3(0.36, 0.36, 0.36))
			_pedras(n, Vector3.ZERO, 6, Arte.mat(Color("8c8478"), "osso"), 0.3, rr)
		"ancora":
			Arte.caixa(n, Arte.mat(Color("7a7488"), "parede"), Vector3(0, 0.4, 0), Vector3(0.3, 0.8, 0.3))
			Arte.bola(n, Arte.mat(Color("8ad0ff"), "cristal", 1.3), Vector3(0, 0.92, 0), Vector3(0.24, 0.24, 0.24))
		"sebe", "canteiro":
			Arte.caixa(n, Arte.mat(Color("6a4c30"), "madeira"), Vector3(0, 0.08, 0), Vector3(0.56, 0.16, 0.5))
			for i in 6:
				Arte.bola(n, Arte.mat(Color("4f8a48"), "pelo"), Vector3(rr.randf_range(-0.2, 0.2), rr.randf_range(0.2, 0.42), rr.randf_range(-0.16, 0.16)), Vector3(0.24, 0.24, 0.24))
			Arte.bola(n, Arte.mat(Color("e87a9a"), "", 0.6), Vector3(0.05, 0.5, 0.1), Vector3(0.1, 0.1, 0.1))
		"vela":
			for i in 3:
				var h := 0.25 + 0.12 * i
				Arte.cilindro(n, Arte.mat(Color("e8dcc0")), Vector3(i * 0.13 - 0.13, h * 0.5, 0), Vector3(0.11, h, 0.11))
				Arte.cone(n, Arte.mat(Color("ffc860"), "", 2.4), Vector3(i * 0.13 - 0.13, h + 0.08, 0), Vector3(0.06, 0.14, 0.06))
		"bigorna":
			Arte.caixa(n, Arte.mat(Color("4a4c54"), "metal"), Vector3(0, 0.15, 0), Vector3(0.24, 0.3, 0.2))
			Arte.caixa(n, Arte.mat(Color("5c5e68"), "metal"), Vector3(0, 0.36, 0), Vector3(0.56, 0.14, 0.24))
		"cadeado":
			Arte.caixa(n, Arte.mat(Color("c09a3a"), "metal"), Vector3(0, 0.22, 0), Vector3(0.36, 0.34, 0.16))
			Arte.rosca(n, Arte.mat(Color("8a8c94"), "metal"), Vector3(0, 0.44, 0), Vector3(0.3, 0.5, 0.3), Vector3(PI / 2, 0, 0))
		"coral":
			for i in 7:
				Arte.cilindro(n, Arte.mat(Color("ff8a7a"), "osso", 0.3), Vector3(0, 0.26, 0), Vector3(0.07, 0.6, 0.07), Vector3(sin(i) * 0.6, 0, cos(i) * 0.6))
		"cristal":
			for i in 5:
				Arte.cone(n, Arte.mat(Color("a88aff"), "cristal", 0.8), Vector3(sin(i * 1.3) * 0.14, 0.3, cos(i * 1.3) * 0.14), Vector3(0.18, 0.66, 0.18), Vector3(sin(i) * 0.35, 0, cos(i) * 0.35))
		"ovo":
			Arte.bola(n, Arte.mat(Color("e8e0c8"), "osso", 0.2), Vector3(0, 0.28, 0), Vector3(0.4, 0.54, 0.4))
		_:
			Arte.caixa(n, Arte.mat(Color("8a7a60"), "madeira"), Vector3(0, 0.25, 0), Vector3(0.45, 0.5, 0.45))
	return n


static func tiro(cena: Node3D, p: Dictionary, cor_m: Color) -> Node3D:
	var n := Arte.no(cena)
	var r: float = float(p["raio"]) * M
	match String(p.get("visual", "monstro")):
		"flecha":
			Arte.cilindro(n, Arte.mat(Color("caa870"), "madeira"), Vector3.ZERO, Vector3(0.03, 0.5, 0.03), Vector3(PI / 2, 0, 0))
			Arte.cone(n, Arte.mat(Color("e8f0ff"), "metal", 0.4), Vector3(0, 0, 0.28), Vector3(0.09, 0.14, 0.09), Vector3(PI / 2, 0, 0))
		"orbe":
			Arte.bola(n, Arte.mat(Color("8ab0ff"), "", 2.2), Vector3.ZERO, Vector3.ONE * r * 2.4)
		_:
			Arte.bola(n, Arte.mat(cor_m.lightened(0.15), "", 1.6), Vector3.ZERO, Vector3.ONE * maxf(0.16, r * 2.0))
			Arte.bola(n, Arte.mat(Color("ff6a2a"), "", 1.8), Vector3(0, 0, -0.12), Vector3.ONE * maxf(0.1, r * 1.2))
	return n


static func aliado(cena: Node3D, a: Dictionary) -> Node3D:
	if a["tipo"] == "companheiro":
		var h := Humano.new()
		cena.add_child(h)
		h.montar(a["raca"], _cores(String(a.get("id", ""))))
		return h
	var n := Arte.no(cena)
	if a["longe"]:
		Arte.bola(n, Arte.mat(Color("7ae8c0"), "", 1.8), Vector3.ZERO, Vector3.ONE * 0.24)
		for l in [-1, 1]:
			Arte.caixa(n, Arte.mat(Color("c8fff0"), "", 1.0), Vector3(0.18 * l, 0.05, -0.04), Vector3(0.22, 0.02, 0.16), Vector3(0, 0, 0.5 * l))
		return n
	Arte.sombra(n, 0.24)
	var pelo := Arte.mat(Color("c8a878"), "pelo", 0.25)
	Arte.bola(n, pelo, Vector3(0, 0.34, 0), Vector3(0.26, 0.28, 0.62))
	Arte.bola(n, pelo, Vector3(0, 0.48, 0.34), Vector3(0.22, 0.22, 0.26))
	Arte.cone(n, pelo, Vector3(0, 0.44, 0.5), Vector3(0.12, 0.18, 0.12), Vector3(PI / 2, 0, 0))
	for l in [-1, 1]:
		Arte.cone(n, pelo, Vector3(0.07 * l, 0.63, 0.3), Vector3(0.08, 0.14, 0.06))
		Arte.bola(n, Arte.mat(Color("ffd050"), "", 2.0), Vector3(0.06 * l, 0.51, 0.45), Vector3.ONE * 0.04)
		for z in [-0.2, 0.2]:
			Arte.cilindro(n, pelo, Vector3(0.09 * l, 0.14, z), Vector3(0.07, 0.28, 0.07))
	Arte.cone(n, pelo, Vector3(0, 0.42, -0.42), Vector3(0.12, 0.36, 0.12), Vector3(-1.9, 0, 0))
	return n


# ---------------------------------------------------------------- labirinto

static func labirinto(v, main, andar: int) -> void:
	var t := _tema(andar)
	var rr := RandomNumberGenerator.new()
	rr.seed = main.floor_seed
	var a := Rect2(main.arena.position * M, main.arena.size * M)
	_chao(v.cena, a, Arte.mat(Color(t[1]), t[3], 0.0, a.size * 0.45))
	_chao(v.cena, a.grow(14.0), Arte.mat(Color("0b0a10")), -0.03)
	var rs := []
	for r in main.maze.walls:
		rs.append(Rect2(r.position * M, r.size * M))
	var e := 0.5
	rs.append_array([Rect2(a.position - Vector2(e, e), Vector2(a.size.x + e * 2, e)), Rect2(a.position.x - e, a.end.y, a.size.x + e * 2, e),
		Rect2(a.position.x - e, a.position.y, e, a.size.y), Rect2(a.end.x, a.position.y, e, a.size.y)])
	# em pedaços, para cada parte receber só as luzes de perto
	var quad := {}
	for r in rs:
		var k := Vector2i(int(r.get_center().x / 6.0), int(r.get_center().y / 6.0))
		if not quad.has(k):
			quad[k] = []
		quad[k].append(r)
	for k in quad:
		Arte.peca(v.cena, Arte.blocos(quad[k], 0.95, 0.7), Arte.mat(Color(t[0]), t[2]))
	for tp in main.torches:
		_tocha(v, v.v3(tp, 0.62))
	for cel in main.maze.open.keys():
		if rr.randf() < 0.3:
			var c2: Vector2 = main.maze.center(cel) + Vector2(rr.randf_range(-70, 70), -78 + rr.randf_range(-6, 6))
			_enfeite(v.cena, t[4], v.v3(c2), rr)
	# entradas dos covis
	for cv in main.covis:
		var n := Arte.no(v.cena, v.v3(cv["pos"]))
		var pedra := Arte.mat(Color(t[0]).lightened(0.12), t[2])
		for l in [-1, 1]:
			Arte.caixa(n, pedra, Vector3(0.48 * l, 0.6, 0), Vector3(0.26, 1.2, 0.34))
			Arte.bola(n, Arte.mat(Color("d8cfb8"), "osso"), Vector3(0.48 * l, 1.28, 0.02), Vector3(0.2, 0.2, 0.22))
		Arte.caixa(n, pedra, Vector3(0, 1.22, 0), Vector3(1.3, 0.24, 0.36))
		var cor := Color("c04a8a") if cv["guardiao"] else Color("d8703a")
		var vao := Arte.caixa(n, Arte.mat(cor, "mancha", 0.7), Vector3(0, 0.55, -0.02), Vector3(0.72, 1.08, 0.05))
		var rot: Label3D = v._rotulo("", 30, Color("ffd9a0"))
		rot.position = Vector3(0, 1.65, 0)
		n.add_child(rot)
		cv["no3d"] = n
		cv["vao"] = vao
		cv["rot"] = rot
		var f := {"pos": v.v3(cv["pos"], 0.9) + Vector3(0, 0, 0.4), "cor": cor, "alcance": 3.0, "acesa": not cv["vencido"]}
		cv["luz"] = f
		v.fontes.append(f)


static func ver_portas(v, main, tempo: float) -> void:
	for cv in main.covis:
		if not cv.has("no3d") or not is_instance_valid(cv["no3d"]):
			continue
		var perto: bool = main.player.global_position.distance_to(cv["pos"]) < 260.0
		cv["vao"].visible = not cv["vencido"]
		cv["vao"].scale = Vector3(0.72, 1.08, 0.05) * (1.0 + 0.03 * sin(tempo * 3.0))
		cv["luz"]["acesa"] = not cv["vencido"]
		cv["rot"].visible = perto
		cv["rot"].text = "covil vazio" if cv["vencido"] else main.rastro_de(cv)


static func ver_armadilhas(v, maze) -> void:
	if not v.cena.has_meta("arm"):
		v.cena.set_meta("arm", [])
	var nos: Array = v.cena.get_meta("arm")
	for i in maze.traps.size():
		var tr: Dictionary = maze.traps[i]
		if i >= nos.size():
			var n := Arte.no(v.cena, v.v3(tr["pos"]))
			match String(tr["kind"]):
				"isca":
					for k in 3:
						Arte.bola(n, Arte.mat(Color("ffc24a"), "cristal", 0.5), Vector3(cos(k * 2.1) * 0.09, 0.05, sin(k * 2.1) * 0.08), Vector3(0.1, 0.1, 0.1))
				"espinhos":
					Arte.caixa(n, Arte.mat(Color("2c282c"), "piso"), Vector3(0, 0.005, 0), Vector3(0.54, 0.012, 0.54))
					var g := Arte.no(n)
					for x in [-0.15, 0.0, 0.15]:
						for z in [-0.15, 0.0, 0.15]:
							Arte.cone(g, Arte.mat(Color("c0c4cc"), "metal"), Vector3(x, 0.14, z), Vector3(0.07, 0.3, 0.07))
				"alarme":
					Arte.caixa(n, Arte.mat(Color("54483e"), "piso"), Vector3(0, 0.006, 0), Vector3(0.38, 0.014, 0.38))
				"volta":
					Arte.rosca(n, Arte.mat(Color("7a5ac8"), "", 0.35), Vector3(0, 0.005, 0), Vector3(0.46, 0.05, 0.46))
			var marca := Arte.peca(n, Arte.marca_chao({"t": "circ", "raio": 34.0}, true), Arte.mat_plano(Color(1, 0.35, 0.25, 0.9)), Vector3(0, 0.03, 0))
			n.set_meta("marca", marca)
			nos.append(n)
		var no: Node3D = nos[i]
		no.get_meta("marca").visible = tr["found"] and not tr["used"]
		if tr["kind"] == "espinhos":
			no.get_child(1).position.y = 0.0 if float(tr["t"]) > 0.9 else -0.32
		elif tr["kind"] == "isca":
			no.visible = not tr["used"]


# ---------------------------------------------------------------- pessoas e itens

static func _cores(id: String) -> Dictionary:
	if id == "":
		return {}
	var h := absi(id.hash())
	var roupas := ["7a4a3a", "3f5f7a", "5a6a3a", "6a3f5f", "8a6a34", "44505e", "7a3434", "3a6a5e"]
	var cabelos := ["2a1c14", "6a4426", "a8702e", "c8b48a", "8a8a8e", "4a2418"]
	return {"roupa": roupas[h % roupas.size()], "cabelo": cabelos[int(h / 11.0) % cabelos.size()]}


static func boneco(v, g: String, n: Node, main) -> Node3D:
	var b: Node3D
	if g in ["npcs", "explorers", "companions"]:
		var id := ""
		var raca := "humano"
		if g == "npcs":
			id = n.npc_id
			raca = W.NPCS[id]["race"]
		elif g == "explorers":
			id = n.who
			raca = n.race
		else:
			id = n.comp["id"]
			raca = n.comp["race"]
		b = Humano.new()
		v.cena.add_child(b)
		b.montar(raca, _cores(id))
		if g == "npcs":
			b.desarmar()
		var rot: Label3D = v._rotulo("", 26, Color.WHITE)
		rot.position = Vector3(0, 1.5, 0)
		b.add_child(rot)
		b.set_meta("rotulo", rot)
		return b
	b = Arte.no(v.cena)
	if g == "portal":
		for i in 3:
			Arte.rosca(b, Arte.mat(Color("8a5af0").lightened(i * 0.15), "", 1.6), Vector3(0, 0.75, 0), Vector3(1.3 - i * 0.3, 0.9, 1.3 - i * 0.3), Vector3(PI / 2, 0, i * 0.7))
		Arte.bola(b, Arte.mat(Color("c8a8ff"), "", 1.8), Vector3(0, 0.75, 0), Vector3(0.5, 0.5, 0.14))
		v.fontes.append({"pos": v.v3(n.global_position, 0.9), "cor": Color("a070ff"), "alcance": 4.0, "acesa": true})
		var r2: Label3D = v._rotulo("PORTAL", 32, Color("d8c0ff"))
		r2.position = Vector3(0, 1.65, 0)
		b.add_child(r2)
		return b
	match String(n.kind):
		"chest":
			Arte.sombra(b, 0.24)
			Arte.caixa(b, Arte.mat(Color("7a4a26"), "madeira"), Vector3(0, 0.14, 0), Vector3(0.46, 0.28, 0.32))
			Arte.caixa(b, Arte.mat(Color("8a5a30"), "madeira"), Vector3(0, 0.31, 0), Vector3(0.48, 0.1, 0.34))
			Arte.caixa(b, Arte.mat(Color("e0b040"), "metal", 0.4), Vector3(0, 0.22, 0.17), Vector3(0.09, 0.12, 0.03))
		"stone":
			Arte.cone(b, Arte.mat(Color("ffc24a"), "cristal", 0.9), Vector3(0, 0.2, 0), Vector3(0.12, 0.16, 0.12))
			Arte.cone(b, Arte.mat(Color("ffc24a"), "cristal", 0.9), Vector3(0, 0.06, 0), Vector3(0.12, 0.12, 0.12), Vector3(PI, 0, 0))
		_:
			Arte.bola(b, Arte.mat(Color("ff4a5a"), "", 1.0), Vector3(0, 0.18, 0), Vector3(0.18, 0.18, 0.18))
	return b


static func rotulo_de(g: String, n: Node, main) -> String:
	var alvo: bool = main.interact_target is Node and main.interact_target == n
	if g == "npcs":
		var info: Dictionary = main.npc_info(n.npc_id)
		var mem: Dictionary = main.npc_mem(n.npc_id)
		var s: String = info["name"] if int(mem["talks"]) > 0 or mem["knows_name"] else ""
		if mem["revealed"]:
			s += " (espírito)"
		if main.in_party(n.npc_id):
			s += " (grupo)"
		return (s + "\n" if s != "" else "") + "[E] Conversar" if alvo else s
	if g == "explorers":
		var s: String = n.who + (" (ferido)" if n.kind == "ferido" else "")
		return s + "\n[E] Falar" if alvo else s
	return n.comp["name"]


# ---------------------------------------------------------------- treino

static func treino(v, main) -> void:
	var a := Rect2(main.arena.position * M, main.arena.size * M)
	_chao(v.cena, a, Arte.mat(Color("b09468"), "res://sprites/cidade/terra.png", 0.0, a.size * 0.6))
	_chao(v.cena, a.grow(14.0), Arte.mat(Color("4c5a3c"), "res://sprites/cidade/grama.png", 0.0, Vector2(20, 20)), -0.02)
	var mad := Arte.mat(Color("7a5836"), "madeira")
	Arte.peca(v.cena, Arte.blocos([Rect2(a.position.x - 0.2, a.position.y - 0.2, a.size.x + 0.4, 0.2), Rect2(a.position.x - 0.2, a.position.y, 0.2, a.size.y), Rect2(a.end.x, a.position.y, 0.2, a.size.y)], 0.7), mad)
	Arte.peca(v.cena, Arte.blocos([Rect2(a.position.x - 0.2, a.end.y, a.size.x + 0.4, 0.2)], 0.3), mad)
	for i in 5:
		var n := Arte.no(v.cena, Vector3(a.position.x + 1.6 + i * 2.3, 0, a.end.y - 1.2 - (i % 2) * 0.5))
		Arte.sombra(n, 0.2)
		Arte.cilindro(n, mad, Vector3(0, 0.5, 0), Vector3(0.1, 1.0, 0.1))
		Arte.cilindro(n, Arte.mat(Color("c8a860"), "tecido"), Vector3(0, 0.62, 0), Vector3(0.34, 0.5, 0.3))
		Arte.bola(n, Arte.mat(Color("d0b070"), "tecido"), Vector3(0, 1.02, 0), Vector3(0.26, 0.26, 0.26))
		Arte.cilindro(n, mad, Vector3(0, 0.76, 0), Vector3(0.07, 0.8, 0.07), Vector3(0, 0, PI / 2))
	var rp: Vector3 = v.v3(main.story.rune_pos())
	Arte.caixa(v.cena, Arte.mat(Color("5a5866"), "rocha"), rp + Vector3(0, 0.45, 0), Vector3(5.6, 0.9, 0.3))
	var r: Label3D = v._rotulo("", 30, Color("9ac8ff"))
	r.position = rp + Vector3(0, 0.55, 0.2)
	r.no_depth_test = false
	v.cena.add_child(r)
	v.cena.set_meta("runa", r)
	# círculo onde a ilusão aparece
	var cp: Vector3 = v.v3(main.TREINO_CIRCULO)
	Arte.peca(v.cena, Arte.marca_chao({"t": "circ", "raio": 90.0}, true), Arte.mat_plano(Color(0.55, 0.75, 1.0, 0.8)), cp + Vector3(0, 0.02, 0))
	Arte.peca(v.cena, Arte.marca_chao({"t": "circ", "raio": 60.0}, true), Arte.mat_plano(Color(0.55, 0.75, 1.0, 0.5)), cp + Vector3(0, 0.02, 0))
	var dica: Label3D = v._rotulo("círculo das ilusões", 26, Color("b8d8ff"))
	dica.position = cp + Vector3(0, 0.6, 0)
	v.cena.add_child(dica)


# ---------------------------------------------------------------- cidade

static func _cid(nome: String, cor := Color.WHITE, uv := Vector2.ONE) -> StandardMaterial3D:
	return Arte.mat(cor, "res://sprites/cidade/%s.png" % nome, 0.0, uv)


static func cidade(v, main) -> void:
	var city = main.city
	var cs: Vector2 = W.CELL * M
	for d in W.DISTRICTS:
		for cel in d["cells"]:
			var r := Rect2(Vector2(cel) * cs, cs)
			_chao(v.cena, r, _cid(City.GROUND.get(d["id"], "terra"), Color.WHITE.lerp(Color(d["color"]) * 2.6, 0.2), cs * 1.4))
	for cx in 3:
		for cy in 3:
			if Vector2i(cx, cy) == City.PRISON:
				continue
			var o := Vector2(cx, cy) * cs
			var m := o + cs * 0.5
			_chao(v.cena, Rect2(o.x, m.y - 0.4, cs.x, 0.8), _cid("rua", Color("d8d0c8"), Vector2(cs.x, 0.8) * 1.5), 0.006)
			_chao(v.cena, Rect2(m.x - 0.4, o.y, 0.8, cs.y), _cid("rua", Color("d8d0c8"), Vector2(0.8, cs.y) * 1.5), 0.008)
	var pedra := _cid("muro", Color("c8c0b8"))
	var gp: Vector3 = v.v3(city.gate_pos)
	Arte.cilindro(v.cena, _cid("lajota_clara", Color("d8d4cc"), Vector2(5, 5)), gp + Vector3(0, 0.006, 0), Vector3(5.0, 0.012, 5.0))
	# muros entre bairros e a Grande Muralha
	var muros := []
	for s in city.solids:
		if city._building_of(s).is_empty():
			muros.append(Rect2(s.position * M, s.size * M))
	Arte.peca(v.cena, Arte.blocos(muros, 0.8, 1.2), pedra)
	var t: Vector2 = city.size * M
	var g := 0.9
	Arte.peca(v.cena, Arte.blocos([Rect2(-g, -g, t.x + g * 2, g), Rect2(-g, 0, g, t.y), Rect2(t.x, 0, g, t.y)], 2.2, 1.0), pedra)
	Arte.peca(v.cena, Arte.blocos([Rect2(-g, t.y, t.x + g * 2, g)], 0.5, 1.0), pedra)
	var am := []
	var x := -g
	while x < t.x + g:
		am.append(Rect2(x, -0.32, 0.3, 0.3))
		x += 0.62
	var ameias := Arte.peca(v.cena, Arte.blocos(am, 0.3, 1.0), pedra)
	ameias.position.y = 2.2
	_chao(v.cena, Rect2(Vector2.ZERO, t).grow(16.0), Arte.mat(Color("2c3a28"), "res://sprites/cidade/grama_escura.png", 0.0, Vector2(40, 40)), -0.03)
	# anel do Portal
	var anel := Arte.no(v.cena, gp)
	for i in 16:
		var a := TAU * i / 16.0
		Arte.caixa(anel, Arte.mat(Color("8a8690"), "rocha"), Vector3(cos(a) * 0.86, 0.1, sin(a) * 0.86), Vector3(0.24, 0.2, 0.34), Vector3(0, -a, 0))
	var runas := Arte.rosca(anel, Arte.mat(Color("b080ff"), "", 1.8), Vector3(0, 0.2, 0), Vector3(1.78, 0.12, 1.78))
	var giro := Arte.no(anel, Vector3(0, 0.05, 0))
	for i in 3:
		Arte.peca(giro, Arte.malha_chao(), Arte.mat_plano(Color(0.55 + i * 0.15, 0.3 + i * 0.2, 1.0, 0.75), "mancha", true), Vector3(0, i * 0.02, 0), Vector3(2.0 - i * 0.5, 1, 1.5 - i * 0.3), Vector3(0, i, 0))
	Arte.cilindro(anel, Arte.mat(Color("0c0a12")), Vector3(0, 0.02, 0), Vector3(1.5, 0.03, 1.5))
	var luz := {"pos": gp + Vector3(0, 0.8, 0), "cor": Color("a878ff"), "alcance": 5.0, "acesa": false, "forca": 2.0}
	v.fontes.append(luz)
	v.cena.set_meta("portal", [runas, giro, luz])
	for b in W.BUILDINGS:
		_predio(v, b)
	# árvores nos mesmos lugares do mapa antigo
	var rr := RandomNumberGenerator.new()
	rr.seed = 17
	for d in W.DISTRICTS:
		if not String(City.GROUND.get(d["id"], "")).begins_with("grama"):
			continue
		for cel in d["cells"]:
			for i in 14:
				var p: Vector2 = City.cell_origin(cel) + Vector2(rr.randf_range(40, W.CELL.x - 40), rr.randf_range(60, W.CELL.y - 20))
				if not city._blocked_for_scenery(p):
					_arvore(v.cena, v.v3(p), rr.randf_range(0.85, 1.25))
	var pg: Vector3 = v.v3(Vector2(City.PRISON.x * W.CELL.x, City.PRISON.y * W.CELL.y + W.CELL.y * 0.5))
	Arte.caixa(v.cena, Arte.mat(Color("4a4654"), "metal"), pg + Vector3(0, 0.5, 0), Vector3(0.34, 1.0, 1.0))
	var rp: Label3D = v._rotulo("Portão da Prisão", 24, Color("d8c8f0"))
	rp.position = pg + Vector3(-0.3, 1.3, 0)
	v.cena.add_child(rp)


static func _arvore(pai: Node3D, p: Vector3, e: float) -> void:
	var n := Arte.no(pai, p)
	n.scale = Vector3.ONE * e
	Arte.sombra(n, 0.36)
	Arte.cilindro(n, Arte.mat(Color("6a4a30"), "madeira"), Vector3(0, 0.35, 0), Vector3(0.16, 0.7, 0.16))
	var folha := Arte.mat(Color("4f8244"), "pelo", 0.0, Vector2(2, 2))
	Arte.bola(n, folha, Vector3(0, 0.95, 0), Vector3(0.9, 0.75, 0.85))
	Arte.bola(n, Arte.mat(Color("669a54"), "pelo", 0.0, Vector2(2, 2)), Vector3(-0.1, 1.25, 0.06), Vector3(0.6, 0.55, 0.6))


static func _lapide(n: Node3D, p: Vector3, cruz: bool) -> void:
	var m := Arte.mat(Color("8c8a90"), "rocha")
	Arte.caixa(n, m, p + Vector3(0, 0.18, 0), Vector3(0.08 if cruz else 0.24, 0.36, 0.07))
	if cruz:
		Arte.caixa(n, m, p + Vector3(0, 0.25, 0), Vector3(0.24, 0.07, 0.07))


static func _predio(v, b: Dictionary) -> void:
	var r0: Rect2 = City.building_rect(b)
	var r := Rect2(r0.position * M, r0.size * M)
	var c := r.get_center()
	var n := Arte.no(v.cena, Vector3(c.x, 0, c.y))
	var l := r.size.x
	var f := r.size.y
	var id: String = b["id"]
	var alto := 2.3
	var porta := Arte.no(v.cena, Vector3(c.x, 0, r.end.y))
	match id:
		"cemiterio":
			_chao(n, Rect2(-l / 2, -f / 2, l, f), _cid("grama_escura", Color("a8b0a0"), r.size * 1.4), 0.01)
			var rr := RandomNumberGenerator.new()
			rr.seed = 99
			for i in 18:
				_lapide(n, Vector3(-l / 2 + 0.4 + (i % 6) * 0.52, 0, -f / 2 + 0.6 + int(i / 6.0) * 0.6), rr.randf() < 0.35)
			alto = 0.0
		"treino":
			_chao(n, Rect2(-l / 2, -f / 2, l, f), _cid("terra", Color("e0c8a0"), r.size * 1.4), 0.01)
			var mad := Arte.mat(Color("7a5836"), "madeira")
			for q in [[Vector3(0, 0.4, -f / 2), Vector3(l, 0.07, 0.07)], [Vector3(-l / 2, 0.4, 0), Vector3(0.07, 0.07, f)], [Vector3(l / 2, 0.4, 0), Vector3(0.07, 0.07, f)], [Vector3(-l / 4 - 0.18, 0.4, f / 2), Vector3(l / 2 - 0.36, 0.07, 0.07)], [Vector3(l / 4 + 0.18, 0.4, f / 2), Vector3(l / 2 - 0.36, 0.07, 0.07)]]:
				Arte.caixa(n, mad, q[0], q[1])
				Arte.caixa(n, mad, q[0] - Vector3(0, 0.2, 0), q[1])
			for i in 4:
				var p := Vector3(-l / 2 + 0.6 + i * 0.66, 0, -f / 2 + 0.7 + (i % 2) * 0.3)
				Arte.cilindro(n, mad, p + Vector3(0, 0.4, 0), Vector3(0.08, 0.8, 0.08))
				Arte.cilindro(n, Arte.mat(Color("d0b070"), "tecido"), p + Vector3(0, 0.55, 0), Vector3(0.28, 0.42, 0.24))
				Arte.bola(n, Arte.mat(Color("d8bc80"), "tecido"), p + Vector3(0, 0.88, 0), Vector3.ONE * 0.22)
			alto = 0.5
		"enclave_barbaro":
			_chao(n, Rect2(-l / 2, -f / 2, l, f), _cid("terra", Color("c8b090"), r.size * 1.4), 0.01)
			var est := Arte.mat(Color("6a4a2c"), "madeira")
			var x := -l / 2
			while x <= l / 2:
				Arte.cone(n, est, Vector3(x, 0.35, -f / 2), Vector3(0.14, 0.8, 0.14))
				x += 0.15
			for s in [-1, 1]:
				Arte.cone(n, Arte.mat(Color("a8805a"), "couro", 0.0, Vector2(3, 1)), Vector3(s * (l / 2 - 0.55), 0.55, -0.1), Vector3(1.0, 1.1, 1.0))
				Arte.caixa(n, Arte.mat(Color("2a1a10")), Vector3(s * (l / 2 - 0.55), 0.22, 0.32), Vector3(0.22, 0.42, 0.1), Vector3(-0.42, 0, 0))
			var fg := Arte.no(n, Vector3(0, 0, 0.1))
			for i in 4:
				Arte.cilindro(fg, est, Vector3(0, 0.05, 0), Vector3(0.07, 0.44, 0.07), Vector3(PI / 2, i * 0.8, 0))
			var chama := Arte.no(fg, Vector3(0, 0.05, 0))
			Arte.cone(chama, Arte.mat(Color("ff8a30"), "", 2.2), Vector3(0, 0.18, 0), Vector3(0.26, 0.42, 0.26))
			Arte.cone(chama, Arte.mat(Color("ffe08a"), "", 2.6), Vector3(0, 0.12, 0.06), Vector3(0.14, 0.24, 0.14))
			v.folhas[chama] = 1.0
			v.fontes.append({"pos": Vector3(c.x, 0.6, c.y + 0.1), "cor": Color("ff9a4a"), "alcance": 4.0, "acesa": true})
			alto = 1.1
		"torre":
			var ped := _cid("fachada_pedra_escura", Color("c8c0e0"), Vector2(4, 4))
			Arte.cilindro(n, ped, Vector3(0, 1.4, 0), Vector3(1.4, 2.8, 1.3))
			Arte.cilindro(n, _cid("muro_topo", Color("b8b0d0"), Vector2(3, 1)), Vector3(0, 2.8, 0), Vector3(1.6, 0.16, 1.5))
			Arte.cone(n, _cid("telhado_ardosia", Color("8a80d0"), Vector2(4, 2)), Vector3(0, 3.5, 0), Vector3(1.7, 1.4, 1.6))
			Arte.bola(n, Arte.mat(Color("a890ff"), "", 2.0), Vector3(0, 4.3, 0), Vector3.ONE * 0.2)
			Arte.caixa(n, _cid("muro", Color("a8a0b8"), Vector2(3, 1)), Vector3(0, 0.12, 0), Vector3(l, 0.24, f))
			_porta(n, 0.68, 0.24)
			alto = 4.0
		_:
			var st: Array = City.STYLE.get(id, ["telhado_barro", "fachada_enxaimel", ""])
			var h := 1.35 if id != "palacio" else 1.9
			Arte.caixa(n, _cid(st[1], Color("e8e4dc"), Vector2(3, 2)), Vector3(0, h / 2, 0), Vector3(l - 0.1, h, f - 0.1))
			var tel := _cid(st[0], Color("e8e0d8"), Vector2(3, 2))
			# duas águas com a cumeeira de lado a lado, viradas para a câmera
			var sobe := 0.62 + f * 0.14
			Arte.peca(n, Arte.malha_telhado(), tel, Vector3(0, h + sobe / 2, 0), Vector3(f + 0.2, sobe, l + 0.14), Vector3(0, PI / 2, 0))
			if id in ["taverna", "forja", "hospedaria", "palacio", "enclave_anao"]:
				Arte.caixa(n, Arte.mat(Color("7a7078"), "parede"), Vector3(l * 0.3, h + sobe * 0.8, -0.1), Vector3(0.24, 0.7, 0.24))
			if id in ["templo", "palacio", "capela"]:
				for s in ([-1, 1] if id != "capela" else [0]):
					Arte.cilindro(n, _cid(st[1], Color("f0ece4"), Vector2(2, 3)), Vector3(s * (l / 2 - 0.2), h * 0.75, f / 2 - 0.2), Vector3(0.44, h * 1.5, 0.44))
					Arte.cone(n, tel, Vector3(s * (l / 2 - 0.2), h * 1.5 + 0.35, f / 2 - 0.2), Vector3(0.6, 0.7, 0.6))
			var jan := []
			for s in [-1, 1]:
				if l > 1.9:
					jan.append(Arte.caixa(n, _cid("janela"), Vector3(s * l * 0.3, h * 0.55, f / 2 - 0.04), Vector3(0.36, 0.42, 0.04)))
			if st[2] != "":
				for s in [-1, 1]:
					var e := Arte.caixa(n, _cid(st[2]), Vector3(s * l * 0.15, h * 0.72, f / 2 - 0.02), Vector3(0.2, 0.52, 0.02))
					e.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			if b["action"] != "":
				_porta(n, f / 2, 0.0)
			if id in City.BARRELS:
				Arte.cilindro(n, Arte.mat(Color("8a6038"), "madeira"), Vector3(-l / 2 + 0.25, 0.18, f / 2 + 0.12), Vector3(0.28, 0.36, 0.28))
				Arte.caixa(n, Arte.mat(Color("9a7044"), "madeira"), Vector3(-l / 2 + 0.55, 0.13, f / 2 + 0.12), Vector3(0.26, 0.26, 0.26), Vector3(0, 0.3, 0))
			alto = h + sobe
	if alto > 0.6:
		v.predios.append({"no": n, "rect": r, "alto": alto})
	if b["action"] != "":
		var rot: Label3D = v._rotulo(b["name"], 24, Color("ffe8b8"))
		rot.position = Vector3(0, 1.35, 0.15)
		porta.add_child(rot)
		var lp := Vector3(0.36, 0.95, 0.12)
		Arte.caixa(porta, Arte.mat(Color("ffc864"), "", 1.8), lp, Vector3(0.09, 0.13, 0.09))
		Arte.caixa(porta, Arte.mat(Color("2a2624"), "metal"), lp + Vector3(0, 0.09, 0), Vector3(0.13, 0.04, 0.13))
		v.fontes.append({"pos": porta.position + lp + Vector3(0, 0, 0.25), "cor": Color("ffb868"), "alcance": 3.2, "acesa": true, "noite": true})


static func _porta(n: Node3D, z: float, y: float) -> void:
	Arte.caixa(n, Arte.mat(Color("3a2a1c"), "madeira"), Vector3(0, y + 0.42, z - 0.01), Vector3(0.54, 0.86, 0.06))
	Arte.caixa(n, _cid("porta"), Vector3(0, y + 0.39, z + 0.02), Vector3(0.42, 0.78, 0.05))


static func ver_portal(v, aberto: bool, tempo: float, dt: float) -> void:
	var p: Array = v.cena.get_meta("portal")
	p[0].visible = aberto
	p[1].visible = aberto
	p[1].rotation.y += dt * 1.4
	p[1].scale = Vector3.ONE * (1.0 + 0.06 * sin(tempo * 2.6))
	p[2]["acesa"] = aberto

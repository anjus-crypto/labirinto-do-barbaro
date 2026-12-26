extends RefCounted
## Materiais e formas básicas. Tudo é guardado em cache para o celular não sofrer.

static var _mats := {}
static var _malhas := {}
static var _tex := {}


static func tex(nome: String) -> Texture2D:
	if not _tex.has(nome):
		var p := nome if nome.begins_with("res://") else "res://texturas/%s.png" % nome
		_tex[nome] = load(p) if ResourceLoader.exists(p) else null
	return _tex[nome]


static func mat(cor: Color, textura := "", brilho := 0.0, uv := Vector2.ONE) -> StandardMaterial3D:
	var k := "%s|%s|%.2f|%s" % [cor.to_html(), textura, brilho, uv]
	if not _mats.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = cor
		m.roughness = 0.95 if textura != "metal" else 0.45
		m.metallic_specular = 0.25 if textura != "metal" else 0.8
		if textura != "":
			m.albedo_texture = tex(textura)
			m.uv1_scale = Vector3(uv.x, uv.y, 1.0)
		if brilho > 0.0:
			m.emission_enabled = true
			m.emission = cor
			m.emission_energy_multiplier = brilho
		_mats[k] = m
	return _mats[k]


## Sem luz e transparente: marcas no chão, brilhos e sombras.
static func mat_plano(cor: Color, textura := "", soma := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = cor
	m.no_depth_test = false
	if soma:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	if textura != "":
		m.albedo_texture = tex(textura)
	return m


static func _malha(k: String, faz: Callable) -> Mesh:
	if not _malhas.has(k):
		_malhas[k] = faz.call()
	return _malhas[k]


static func peca(pai: Node3D, malha: Mesh, m: Material, pos := Vector3.ZERO, tam := Vector3.ONE, rot := Vector3.ZERO) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = malha
	n.material_override = m
	n.position = pos
	n.rotation = rot
	n.scale = tam
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(n)
	return n


static func malha_caixa() -> Mesh:
	return _malha("caixa", func(): return BoxMesh.new())

static func malha_bola() -> Mesh:
	return _malha("bola", func():
		var s := SphereMesh.new()
		s.radius = 0.5
		s.height = 1.0
		s.radial_segments = 14
		s.rings = 7
		return s)

static func malha_cilindro() -> Mesh:
	return _malha("cil", func():
		var s := CylinderMesh.new()
		s.top_radius = 0.5
		s.bottom_radius = 0.5
		s.height = 1.0
		s.radial_segments = 12
		s.rings = 1
		return s)

## Membro: mais grosso em cima. Origem no topo, desce em -Y.
static func malha_membro() -> Mesh:
	return _malha("membro", func():
		var s := CylinderMesh.new()
		s.top_radius = 0.5
		s.bottom_radius = 0.36
		s.height = 1.0
		s.radial_segments = 10
		s.rings = 1
		return s)

static func malha_cone() -> Mesh:
	return _malha("cone", func():
		var s := CylinderMesh.new()
		s.top_radius = 0.0
		s.bottom_radius = 0.5
		s.height = 1.0
		s.radial_segments = 9
		s.rings = 1
		return s)

static func malha_rosca() -> Mesh:
	return _malha("rosca", func():
		var s := TorusMesh.new()
		s.inner_radius = 0.38
		s.outer_radius = 0.5
		s.rings = 16
		s.ring_segments = 6
		return s)

static func malha_telhado() -> Mesh:
	return _malha("telhado", func(): return PrismMesh.new())

static func malha_chao() -> Mesh:
	return _malha("chao", func():
		var s := PlaneMesh.new()
		s.size = Vector2.ONE
		return s)


static func caixa(p: Node3D, m: Material, pos: Vector3, tam: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	return peca(p, malha_caixa(), m, pos, tam, rot)

static func bola(p: Node3D, m: Material, pos: Vector3, tam: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	return peca(p, malha_bola(), m, pos, tam, rot)

static func cilindro(p: Node3D, m: Material, pos: Vector3, tam: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	return peca(p, malha_cilindro(), m, pos, tam, rot)

static func cone(p: Node3D, m: Material, pos: Vector3, tam: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	return peca(p, malha_cone(), m, pos, tam, rot)

static func rosca(p: Node3D, m: Material, pos: Vector3, tam: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	return peca(p, malha_rosca(), m, pos, tam, rot)


static func no(pai: Node3D, pos := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	pai.add_child(n)
	return n


## Sombra macia embaixo de quem anda.
static func sombra(pai: Node3D, raio: float) -> MeshInstance3D:
	var k := "sombra"
	if not _mats.has(k):
		_mats[k] = mat_plano(Color(0, 0, 0, 0.6), "mancha")
	return peca(pai, malha_chao(), _mats[k], Vector3(0, 0.012, 0), Vector3(raio * 2.6, 1, raio * 2.2))


## Vários retângulos (em metros) viram uma malha só, com topo e lados texturizados pelo mundo.
static func blocos(rects: Array, altura: float, escala_uv := 1.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in rects:
		var a := Vector3(r.position.x, 0, r.position.y)
		var b := Vector3(r.end.x, 0, r.end.y)
		var h := altura
		_face(st, [Vector3(a.x, h, a.z), Vector3(b.x, h, a.z), Vector3(b.x, h, b.z), Vector3(a.x, h, b.z)], Vector3.UP, escala_uv)
		_face(st, [Vector3(a.x, h, b.z), Vector3(b.x, h, b.z), Vector3(b.x, 0, b.z), Vector3(a.x, 0, b.z)], Vector3.BACK, escala_uv)
		_face(st, [Vector3(b.x, h, a.z), Vector3(a.x, h, a.z), Vector3(a.x, 0, a.z), Vector3(b.x, 0, a.z)], Vector3.FORWARD, escala_uv)
		_face(st, [Vector3(b.x, h, b.z), Vector3(b.x, h, a.z), Vector3(b.x, 0, a.z), Vector3(b.x, 0, b.z)], Vector3.RIGHT, escala_uv)
		_face(st, [Vector3(a.x, h, a.z), Vector3(a.x, h, b.z), Vector3(a.x, 0, b.z), Vector3(a.x, 0, a.z)], Vector3.LEFT, escala_uv)
	return st.commit()


static func _face(st: SurfaceTool, v: Array, n: Vector3, e: float) -> void:
	for i in [0, 1, 2, 0, 2, 3]:
		var p: Vector3 = v[i]
		var uv := Vector2(p.x, p.z) if n.y != 0.0 else (Vector2(p.x, -p.y) if n.x == 0.0 else Vector2(p.z, -p.y))
		st.set_normal(n)
		st.set_uv(uv * e)
		st.add_vertex(p)


## Desenho plano no chão para as formas de Formas.gd. Origem no centro, frente em +Z, em metros.
## parte: "cheio" (0 a 1 de progresso) ou "borda".
static func marca_chao(forma: Dictionary, borda: bool, prog := 1.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var esp := 0.045
	match String(forma["t"]):
		"cone":
			var r := float(forma["raio"]) / 100.0
			var meio := deg_to_rad(float(forma["graus"])) * 0.5
			if borda:
				_arco(st, r - esp, r, -meio, meio)
				_tira(st, Vector2.ZERO, Vector2(sin(meio), cos(meio)) * r, esp)
				_tira(st, Vector2.ZERO, Vector2(sin(-meio), cos(-meio)) * r, esp)
			else:
				_arco(st, 0.0, r * prog, -meio, meio)
		"linha":
			var c := float(forma["comp"]) / 100.0
			var l := float(forma["larg"]) / 200.0
			if borda:
				for q in [[Vector2(-l, 0), Vector2(-l, c)], [Vector2(l, 0), Vector2(l, c)], [Vector2(-l, c), Vector2(l, c)], [Vector2(-l, 0), Vector2(l, 0)]]:
					_tira(st, q[0], q[1], esp)
			else:
				_tira(st, Vector2.ZERO, Vector2(0, c * prog), l * 2.0)
		"circ":
			var r := float(forma["raio"]) / 100.0
			if borda:
				_arco(st, r - esp, r, 0, TAU)
			else:
				_arco(st, 0.0, r * prog, 0, TAU)
		"anel":
			var ri := float(forma["ri"]) / 100.0
			var re := float(forma["re"]) / 100.0
			if borda:
				_arco(st, ri, ri + esp, 0, TAU)
				_arco(st, re - esp, re, 0, TAU)
			else:
				_arco(st, ri, lerpf(ri, re, prog), 0, TAU)
	return st.commit()


static func _arco(st: SurfaceTool, r0: float, r1: float, a0: float, a1: float) -> void:
	var n := maxi(6, int((a1 - a0) / 0.14))
	for i in n:
		var a := lerpf(a0, a1, float(i) / n)
		var b := lerpf(a0, a1, float(i + 1) / n)
		var da := Vector3(sin(a), 0, cos(a))
		var db := Vector3(sin(b), 0, cos(b))
		for p in [da * r0, da * r1, db * r1, da * r0, db * r1, db * r0]:
			st.add_vertex(p)


static func _tira(st: SurfaceTool, a: Vector2, b: Vector2, larg: float) -> void:
	var n := (b - a).normalized().orthogonal() * larg * 0.5
	var p := [a + n, b + n, b - n, a - n]
	for i in [0, 1, 2, 0, 2, 3]:
		st.add_vertex(Vector3(p[i].x, 0, p[i].y))

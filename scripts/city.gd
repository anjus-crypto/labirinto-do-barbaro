extends Node2D
## A cidade de Velgard: distritos numerados, muros com portões, prédios e o Portal no centro.

const W := preload("res://scripts/world_data.gd")
const WALL_T := 22.0
const GAP := 200.0
const GREAT_WALL := 90.0          # espessura visível da Grande Muralha
const PRISON := Vector2i(2, 2)    # distrito contaminado

var main: Node
var solids: Array[Rect2] = []
var doors: Array = []          # [{pos, building}]
var gate_pos := Vector2.ZERO
var size := Vector2.ZERO
var gate: Node2D
var last_night := false

const Sprites := preload("res://scripts/sprites.gd")


func map_size() -> Vector2:
	return Vector2(W.CELL.x * 3, W.CELL.y * 3)


static func cell_origin(c: Vector2i) -> Vector2:
	return Vector2(c.x * W.CELL.x, c.y * W.CELL.y)


static func building_rect(b: Dictionary) -> Rect2:
	var r: Rect2 = b["rect"]
	return Rect2(cell_origin(b["cell"]) + r.position, r.size)


static func door_point(b: Dictionary) -> Vector2:
	var r := building_rect(b)
	return Vector2(r.get_center().x, r.end.y + 6.0)


## Monta as paredes (via main._make_wall) e devolve as áreas sólidas.
func build() -> void:
	size = map_size()
	solids.clear()
	doors.clear()
	# muros só entre distritos diferentes, com um portão no meio; a prisão não tem passagem
	for cx in range(1, 3):
		var x := cx * W.CELL.x
		for cy in 3:
			var a := Vector2i(cx - 1, cy)
			var b := Vector2i(cx, cy)
			if _district_of(a) == _district_of(b):
				continue
			var y0 := cy * W.CELL.y
			var mid := y0 + W.CELL.y / 2.0
			if a == PRISON or b == PRISON:
				_wall(Rect2(x - WALL_T / 2.0, y0, WALL_T, W.CELL.y))
				continue
			_wall(Rect2(x - WALL_T / 2.0, y0, WALL_T, mid - GAP / 2.0 - y0))
			_wall(Rect2(x - WALL_T / 2.0, mid + GAP / 2.0, WALL_T, y0 + W.CELL.y - mid - GAP / 2.0))
	for cy in range(1, 3):
		var y := cy * W.CELL.y
		for cx in 3:
			var a := Vector2i(cx, cy - 1)
			var b := Vector2i(cx, cy)
			if _district_of(a) == _district_of(b):
				continue
			var x0 := cx * W.CELL.x
			var mid := x0 + W.CELL.x / 2.0
			if a == PRISON or b == PRISON:
				_wall(Rect2(x0, y - WALL_T / 2.0, W.CELL.x, WALL_T))
				continue
			_wall(Rect2(x0, y - WALL_T / 2.0, mid - GAP / 2.0 - x0, WALL_T))
			_wall(Rect2(mid + GAP / 2.0, y - WALL_T / 2.0, x0 + W.CELL.x - mid - GAP / 2.0, WALL_T))
	# o único portão da prisão, pelo Bairro dos Clãs
	var prison_gate := Vector2(PRISON.x * W.CELL.x, PRISON.y * W.CELL.y + W.CELL.y / 2.0)
	doors.append({"pos": prison_gate + Vector2(-40, 0), "building": {"name": "Portão da Prisão", "action": "prison"}})
	for b in W.BUILDINGS:
		if b["id"] == "cemiterio":
			continue
		_wall(building_rect(b))
		if b["action"] != "":
			doors.append({"pos": door_point(b), "building": b})
	gate_pos = cell_origin(Vector2i(1, 1)) + W.CELL / 2.0
	# moldura externa (fora do mapa)
	main._make_wall(Rect2(-60, -60, size.x + 120, 60))
	main._make_wall(Rect2(-60, size.y, size.x + 120, 60))
	main._make_wall(Rect2(-60, 0, 60, size.y))
	main._make_wall(Rect2(size.x, 0, 60, size.y))
	if gate == null:
		gate = Node2D.new()
		gate.set_script(preload("res://scripts/city_gate.gd"))
		add_child(gate)
	gate.position = gate_pos
	queue_redraw()


func _wall(r: Rect2) -> void:
	if r.size.x <= 0.0 or r.size.y <= 0.0:
		return
	solids.append(r)
	main._make_wall(r)


func district_at(pos: Vector2) -> Dictionary:
	return _district_of(Vector2i(clampi(int(pos.x / W.CELL.x), 0, 2), clampi(int(pos.y / W.CELL.y), 0, 2)))


func _district_of(c: Vector2i) -> Dictionary:
	for d in W.DISTRICTS:
		if d["cells"].has(c):
			return d
	return W.DISTRICTS[4]


func is_walkable(pos: Vector2) -> bool:
	if not Rect2(Vector2.ZERO, size).has_point(pos):
		return false
	for r in solids:
		if r.has_point(pos):
			return false
	return true


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


## Redesenha quando a noite chega ou vai embora (janelas acesas).
func _process(_delta: float) -> void:
	if main == null:
		return
	var n := is_night()
	if n != last_night:
		last_night = n
		queue_redraw()


func is_night() -> bool:
	var h: float = main.hour()
	return h < 6.0 or h >= 19.0


func tx(n: String) -> Texture2D:
	return Sprites.sheet("cidade/" + n)


## Textura repetida num retângulo, com um tom por cima.
func tile(n: String, r: Rect2, mod: Color = Color.WHITE) -> void:
	var t := tx(n)
	if t == null or r.size.x <= 0.0 or r.size.y <= 0.0:
		draw_rect(r, mod)
		return
	draw_texture_rect(t, r, true, mod)


## Textura repetida dentro de um polígono (praça, telhado redondo).
func tile_poly(n: String, pts: PackedVector2Array, mod: Color = Color.WHITE) -> void:
	var t := tx(n)
	if t == null:
		draw_colored_polygon(pts, mod)
		return
	var uvs := PackedVector2Array()
	for p in pts:
		uvs.append(p / Vector2(t.get_width(), t.get_height()))
	draw_polygon(pts, PackedColorArray([mod]), uvs, t)


func circle_pts(c: Vector2, r: float, n: int = 48) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		pts.append(c + Vector2.from_angle(TAU * i / n) * r)
	return pts


## Objeto (porta, janela, árvore...) com a base em `base`.
func prop(n: String, base: Vector2, scale := 1.0) -> void:
	var t := tx(n)
	if t == null:
		return
	var s := Vector2(t.get_width(), t.get_height()) * scale
	draw_texture_rect(t, Rect2(base.x - s.x / 2.0, base.y - s.y, s.x, s.y), false)


const STYLE := {
	"ministerio": ["telhado_ardosia", "fachada_pedra_escura", "estandarte"],
	"palacio": ["telhado_ardosia", "fachada_pedra_clara", "estandarte_azul"],
	"templo": ["telhado_ardosia", "fachada_pedra_clara", ""],
	"capela": ["telhado_escuro", "fachada_pedra", ""],
	"biblioteca": ["telhado_barro", "fachada_pedra", ""],
	"boticario": ["telhado_madeira", "fachada_enxaimel", ""],
	"forja": ["telhado_ardosia", "fachada_pedra_escura", ""],
	"armeiro": ["telhado_barro", "fachada_enxaimel", ""],
	"mercado_negro": ["telhado_escuro", "fachada_tabua", ""],
	"porao": ["telhado_escuro", "fachada_tabua", ""],
	"guilda": ["telhado_barro", "fachada_enxaimel", "estandarte_azul"],
	"taverna": ["telhado_palha", "fachada_enxaimel", ""],
	"hospedaria": ["telhado_barro", "fachada_enxaimel", ""],
	"enclave_fera": ["telhado_palha", "fachada_tabua", ""],
	"enclave_fada": ["telhado_madeira", "fachada_tabua", ""],
	"enclave_anao": ["telhado_ardosia", "fachada_pedra_escura", ""],
	"enclave_draconico": ["telhado_escuro", "fachada_pedra", "estandarte"],
	"cadeia": ["telhado_ardosia", "fachada_pedra_escura", ""],
	"celas": ["telhado_escuro", "fachada_pedra_escura", ""],
}
const GROUND := {
	"d1": "lajota", "d2": "lajota_clara", "d3": "terra", "d4": "terra_escura", "praca": "lajota",
	"d5": "grama", "d6": "grama_escura",
}
const BARRELS := ["forja", "armeiro", "taverna", "mercado_negro", "boticario", "guilda"]


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var night := is_night()
	# chão de cada distrito
	for d in W.DISTRICTS:
		for cell in d["cells"]:
			tile(GROUND.get(d["id"], "terra"), Rect2(cell_origin(cell), W.CELL), Color.WHITE.lerp(d["color"] * 3.0, 0.12))
	# ruas de pedra ligando os portões (nenhuma entra no distrito contaminado)
	for cx in 3:
		for cy in 3:
			if Vector2i(cx, cy) == PRISON:
				continue
			var o := cell_origin(Vector2i(cx, cy))
			var c := o + W.CELL / 2.0
			var h_road := Rect2(o.x, c.y - 40, W.CELL.x, 80)
			var v_road := Rect2(c.x - 40, o.y, 80, W.CELL.y)
			for road in [h_road, v_road]:
				tile("rua", road)
			draw_rect(Rect2(h_road.position.x, h_road.position.y - 3, h_road.size.x, 3), Color(0, 0, 0, 0.25))
			draw_rect(Rect2(h_road.position.x, h_road.end.y, h_road.size.x, 3), Color(0, 0, 0, 0.25))
			draw_rect(Rect2(v_road.position.x - 3, v_road.position.y, 3, v_road.size.y), Color(0, 0, 0, 0.25))
			draw_rect(Rect2(v_road.end.x, v_road.position.y, 3, v_road.size.y), Color(0, 0, 0, 0.25))
	# praça do Portal
	tile_poly("rua", circle_pts(gate_pos, 252.0, 64))
	draw_arc(gate_pos, 252.0, 0, TAU, 64, Color(0.2, 0.18, 0.17), 6.0)
	draw_arc(gate_pos, 247.0, 0, TAU, 64, Color(0.55, 0.52, 0.48), 3.0)
	tile_poly("lajota_clara", circle_pts(gate_pos, 172.0, 56))
	draw_arc(gate_pos, 172.0, 0, TAU, 56, Color(0.25, 0.23, 0.22), 4.0)
	# árvores e objetos (decoração, não bloqueiam)
	_draw_scenery()
	# muros entre distritos
	for s in solids:
		if _building_of(s).is_empty():
			_draw_wall(s)
	# prédios (de cima para baixo, para os de baixo cobrirem os de cima)
	var list: Array = W.BUILDINGS.duplicate()
	list.sort_custom(func(a, b): return building_rect(a).end.y < building_rect(b).end.y)
	for b in list:
		match String(b["id"]):
			"cemiterio":
				_draw_cemetery(b)
			"treino":
				_draw_training_yard(b)
			"enclave_barbaro":
				_draw_camp(b)
			"torre":
				_draw_tower(b, night)
			"portao_sul":
				_draw_gatehouse(b)
			_:
				_draw_house(b, night)
		if b["action"] != "":
			_draw_sign(b, font)
			_draw_lantern(b)
	_draw_prison_gate(font)
	_draw_great_wall()
	# não há placas de distrito: para se localizar, pergunte ou leia o Guia das Ruas


## A Grande Muralha em volta de toda a cidade, com torres.
func _draw_great_wall() -> void:
	var t := GREAT_WALL
	var bands := [Rect2(-t, -t, size.x + t * 2.0, t), Rect2(-t, size.y, size.x + t * 2.0, t),
		Rect2(-t, 0, t, size.y), Rect2(size.x, 0, t, size.y)]
	for r in bands:
		tile("muro", r, Color(0.85, 0.82, 0.8))
		draw_rect(r, Color(0.08, 0.06, 0.06), false, 3.0)
	# passarela e ameias na borda de dentro
	var inner := Rect2(Vector2.ZERO, size)
	tile("muro_topo", Rect2(-18, -18, size.x + 36, 18))
	tile("muro_topo", Rect2(-18, size.y, size.x + 36, 18))
	tile("muro_topo", Rect2(-18, 0, 18, size.y))
	tile("muro_topo", Rect2(size.x, 0, 18, size.y))
	draw_rect(inner, Color(0.08, 0.06, 0.06), false, 4.0)
	var x := 0.0
	while x <= size.x:
		for y in [-30.0, size.y + 18.0]:
			draw_rect(Rect2(x - 8, y, 16, 14), Color(0.5, 0.48, 0.45))
			draw_rect(Rect2(x - 8, y, 16, 14), Color(0.1, 0.08, 0.08), false, 1.5)
		x += 40.0
	for cx in 4:
		for cy in 4:
			if cx in [1, 2] and cy in [1, 2]:
				continue
			var c := Vector2(clampf(cx * W.CELL.x, -20.0, size.x + 20.0), clampf(cy * W.CELL.y, -20.0, size.y + 20.0))
			tile_poly("muro_topo", circle_pts(c, 58.0, 24))
			draw_arc(c, 58.0, 0, TAU, 24, Color(0.08, 0.06, 0.06), 4.0)
			draw_arc(c, 40.0, 0, TAU, 24, Color(0.3, 0.28, 0.27), 3.0)


## Portão de ferro da prisão e o aviso de contaminação.
func _draw_prison_gate(font: Font) -> void:
	var g := Vector2(PRISON.x * W.CELL.x, PRISON.y * W.CELL.y + W.CELL.y / 2.0)
	var r := Rect2(g.x - 16, g.y - 80, 32, 160)
	draw_rect(r, Color(0.12, 0.1, 0.12))
	var y := r.position.y + 8.0
	while y < r.end.y:
		draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), Color(0.5, 0.45, 0.4), 4.0)
		y += 18.0
	draw_rect(r, Color(0.55, 0.3, 0.6), false, 3.0)
	draw_string_outline(font, Vector2(g.x - 150, g.y - 92), "PRISÃO - ÁREA CONTAMINADA", HORIZONTAL_ALIGNMENT_CENTER, 300, 14, 4, Color.BLACK)
	draw_string(font, Vector2(g.x - 150, g.y - 92), "PRISÃO - ÁREA CONTAMINADA", HORIZONTAL_ALIGNMENT_CENTER, 300, 14, Color(0.85, 0.65, 0.95))
	# névoa roxa sobre o distrito
	var o := cell_origin(PRISON)
	var rr := RandomNumberGenerator.new()
	rr.seed = 6
	for i in 22:
		var p := o + Vector2(rr.randf_range(80, W.CELL.x - 80), rr.randf_range(80, W.CELL.y - 80))
		draw_circle(p, rr.randf_range(40, 90), Color(0.45, 0.15, 0.55, 0.10))


func _building_of(r: Rect2) -> Dictionary:
	for b in W.BUILDINGS:
		if building_rect(b) == r:
			return b
	return {}


func _draw_wall(s: Rect2) -> void:
	draw_rect(Rect2(s.position + Vector2(6, 10), s.size), Color(0, 0, 0, 0.3))
	if s.size.x > s.size.y:
		# muro deitado: topo de pedra + face de tijolos virada para você
		var top := Rect2(s.position, Vector2(s.size.x, 10))
		tile("muro_topo", top)
		tile("muro", Rect2(s.position.x, s.position.y + 10, s.size.x, s.size.y - 10))
		var x := s.position.x + 4.0
		while x < s.end.x - 8.0:
			draw_rect(Rect2(x, s.position.y - 5, 8, 6), Color(0.47, 0.45, 0.42))
			draw_rect(Rect2(x, s.position.y - 5, 8, 6), Color(0.12, 0.1, 0.1), false, 1.0)
			x += 16.0
	else:
		tile("muro_topo", s)
	draw_rect(s, Color(0.1, 0.08, 0.08), false, 2.0)


## Prédio comum: telhado em cima, fachada com porta e janelas embaixo.
func _draw_house(b: Dictionary, night: bool) -> void:
	var r := building_rect(b)
	var st: Array = STYLE.get(b["id"], ["telhado_barro", "fachada_enxaimel", ""])
	var roof_h := roundf(r.size.y * 0.58)
	var face := Rect2(r.position.x, r.position.y + roof_h, r.size.x, r.size.y - roof_h)
	draw_rect(Rect2(r.position + Vector2(10, 14), r.size), Color(0, 0, 0, 0.35))
	# fachada
	tile(st[1], face)
	draw_rect(Rect2(face.position.x, face.end.y - 6, face.size.x, 6), Color(0.22, 0.2, 0.19))
	draw_rect(Rect2(face.position.x, face.position.y, face.size.x, 5), Color(0, 0, 0, 0.35))
	# janelas
	var dx := r.get_center().x
	var wy := face.position.y + 9.0
	if face.size.y >= 44.0:
		var x := r.position.x + 30.0
		while x < r.end.x - 20.0:
			if absf(x - dx) > 40.0:
				prop("janela_noite" if night else "janela", Vector2(x, wy + 22.0))
			x += 62.0
	# porta
	prop("porta", Vector2(dx, face.end.y))
	# telhado (com beiral sobrando dos lados)
	var roof := Rect2(r.position.x - 8, r.position.y - 6, r.size.x + 16, roof_h + 6)
	tile(st[0], roof)
	var ridge := roof.position.y + roof.size.y * 0.42
	draw_rect(Rect2(roof.position.x, roof.position.y, roof.size.x, ridge - roof.position.y), Color(1, 0.95, 0.85, 0.07))
	draw_rect(Rect2(roof.position.x, ridge, roof.size.x, roof.end.y - ridge), Color(0, 0, 0, 0.18))
	draw_rect(Rect2(roof.position.x, ridge - 2, roof.size.x, 4), Color(0, 0, 0, 0.35))
	draw_rect(Rect2(roof.position.x, ridge - 3, roof.size.x, 1), Color(1, 1, 1, 0.12))
	draw_rect(Rect2(roof.position.x, roof.end.y - 4, roof.size.x, 4), Color(0, 0, 0, 0.45))
	draw_rect(roof, Color(0.08, 0.06, 0.06), false, 2.0)
	draw_rect(face, Color(0.08, 0.06, 0.06), false, 2.0)
	# chaminé
	if b["id"] in ["forja", "taverna", "hospedaria", "enclave_anao", "boticario"]:
		var cx := roof.end.x - 40.0
		draw_rect(Rect2(cx, roof.position.y - 14, 18, 26), Color(0.32, 0.28, 0.26))
		draw_rect(Rect2(cx, roof.position.y - 14, 18, 4), Color(0.18, 0.15, 0.14))
		draw_rect(Rect2(cx, roof.position.y - 14, 18, 26), Color(0.08, 0.06, 0.06), false, 2.0)
	# ameias no palácio
	if b["id"] == "palacio":
		var x := roof.position.x
		while x < roof.end.x - 10.0:
			draw_rect(Rect2(x, roof.position.y - 10, 12, 10), Color(0.6, 0.57, 0.52))
			draw_rect(Rect2(x, roof.position.y - 10, 12, 10), Color(0.1, 0.08, 0.08), false, 1.5)
			x += 22.0
	# estandartes dos dois lados da porta
	if st[2] != "":
		prop(st[2], Vector2(dx - 56, face.position.y + 44))
		prop(st[2], Vector2(dx + 56, face.position.y + 44))
	if b["id"] == "enclave_fada":
		prop("arvore", Vector2(r.position.x - 10, r.end.y + 6), 1.2)
		prop("arvore", Vector2(r.end.x + 14, r.end.y + 2), 1.1)
	if b["id"] in BARRELS:
		prop("barril", Vector2(dx - 48, face.end.y + 18))
		prop("caixa", Vector2(dx - 72, face.end.y + 20))
		if b["id"] in ["forja", "armeiro"]:
			prop("barril", Vector2(r.end.x - 20, face.end.y + 18))


## Torre Arcana: torre redonda de pedra com telhado em cone.
func _draw_tower(b: Dictionary, night: bool) -> void:
	var r := building_rect(b)
	var rad := minf(r.size.x, r.size.y) * 0.42
	var c := Vector2(r.get_center().x, r.position.y + rad + 4)
	draw_rect(Rect2(c.x - rad + 10, c.y + 14, rad * 2.0, r.end.y - c.y), Color(0, 0, 0, 0.35))
	var body := Rect2(c.x - rad, c.y, rad * 2.0, r.end.y - c.y)
	tile("fachada_pedra", body)
	# sombra arredondada nas bordas do cilindro
	draw_rect(Rect2(body.position.x, body.position.y, 14, body.size.y), Color(0, 0, 0, 0.25))
	draw_rect(Rect2(body.end.x - 22, body.position.y, 22, body.size.y), Color(0, 0, 0, 0.35))
	draw_rect(Rect2(body.position.x, body.end.y - 6, body.size.x, 6), Color(0.22, 0.2, 0.19))
	draw_rect(body, Color(0.08, 0.06, 0.06), false, 2.0)
	prop("porta", Vector2(c.x, r.end.y))
	prop("janela_noite" if night else "janela", Vector2(c.x - rad * 0.55, c.y + 44))
	prop("janela_noite" if night else "janela", Vector2(c.x + rad * 0.55, c.y + 44))
	tile_poly("telhado_escuro", circle_pts(c, rad + 8.0, 40))
	for i in 12:
		var a := TAU * i / 12.0
		draw_line(c, c + Vector2.from_angle(a) * (rad + 8.0), Color(0, 0, 0, 0.3), 2.0)
	draw_circle(c + Vector2(-rad * 0.3, -rad * 0.3), rad * 0.45, Color(1, 1, 1, 0.06))
	draw_arc(c, rad + 8.0, 0, TAU, 40, Color(0.08, 0.06, 0.06), 2.5)
	draw_circle(c, 5.0, Color(0.55, 0.5, 0.75))
	draw_circle(c, 2.5, Color(0.85, 0.8, 1.0))


## Campo de Treino: pátio de terra cercado, com bonecos de palha.
func _draw_training_yard(b: Dictionary) -> void:
	var r := building_rect(b)
	tile("terra", r)
	draw_rect(r, Color(0, 0, 0, 0.1))
	var post := Color(0.3, 0.21, 0.14)
	for edge in [[r.position, Vector2(r.end.x, r.position.y)], [r.position, Vector2(r.position.x, r.end.y)],
			[Vector2(r.end.x, r.position.y), r.end]]:
		draw_line(edge[0], edge[1], post, 4.0)
		draw_line(edge[0] + Vector2(0, 8), edge[1] + Vector2(0, 8), post.darkened(0.2), 3.0)
	# cerca de baixo com abertura no meio (a entrada)
	var gx := r.get_center().x
	draw_line(Vector2(r.position.x, r.end.y), Vector2(gx - 36, r.end.y), post, 4.0)
	draw_line(Vector2(gx + 36, r.end.y), r.end, post, 4.0)
	var x := r.position.x
	while x <= r.end.x:
		if absf(x - gx) > 36.0:
			draw_rect(Rect2(x - 3, r.end.y - 14, 6, 16), post.darkened(0.1))
		draw_rect(Rect2(x - 3, r.position.y - 14, 6, 16), post.darkened(0.1))
		x += 40.0
	for i in 4:
		prop("boneco", Vector2(r.position.x + 60 + i * 66, r.position.y + 90 + (i % 2) * 24))
	prop("barril", Vector2(r.end.x - 30, r.position.y + 40))
	prop("caixa", Vector2(r.end.x - 52, r.position.y + 44))


## Acampamento Bárbaro: paliçada e tendas de couro.
func _draw_camp(b: Dictionary) -> void:
	var r := building_rect(b)
	tile("terra", r)
	var stake := Color(0.36, 0.25, 0.15)
	var x := r.position.x
	while x <= r.end.x:
		draw_colored_polygon(PackedVector2Array([Vector2(x - 5, r.position.y + 16), Vector2(x, r.position.y - 4), Vector2(x + 5, r.position.y + 16)]), stake)
		draw_line(Vector2(x, r.position.y - 4), Vector2(x, r.position.y + 16), stake.darkened(0.3), 1.0)
		x += 10.0
	prop("tenda", Vector2(r.position.x + 52, r.position.y + 100), 1.0)
	prop("tenda", Vector2(r.end.x - 52, r.position.y + 96), 1.0)
	# fogueira
	var f := Vector2(r.get_center().x, r.position.y + 96)
	draw_circle(f, 14.0, Color(0.25, 0.22, 0.2))
	draw_circle(f, 8.0, Color(0.9, 0.42, 0.1))
	draw_circle(f + Vector2(0, -3), 4.0, Color(1.0, 0.8, 0.35))
	draw_rect(r, Color(0.08, 0.06, 0.06), false, 2.0)


## Cemitério: grama escura, cerca de ferro, lápides.
func _draw_cemetery(b: Dictionary) -> void:
	var cr := building_rect(b)
	tile("grama_escura", cr)
	var rr := RandomNumberGenerator.new()
	rr.seed = 99
	for i in 18:
		var gp := cr.position + Vector2(40 + (i % 6) * 52 + rr.randf_range(-6, 6), 60 + int(i / 6.0) * 70 + rr.randf_range(-6, 6))
		prop("cruz" if rr.randf() < 0.35 else "lapide", gp)
	prop("arvore", Vector2(cr.end.x - 30, cr.position.y + 90), 1.1)
	var iron := Color(0.12, 0.11, 0.12)
	draw_rect(cr, iron, false, 3.0)
	var x := cr.position.x
	while x <= cr.end.x:
		draw_line(Vector2(x, cr.position.y - 8), Vector2(x, cr.position.y + 2), iron, 2.0)
		draw_line(Vector2(x, cr.end.y - 8), Vector2(x, cr.end.y + 2), iron, 2.0)
		x += 12.0


## Portão Sul: casa da guarda de pedra, com ameias e o portão trancado.
func _draw_gatehouse(b: Dictionary) -> void:
	var r := building_rect(b)
	draw_rect(Rect2(r.position + Vector2(10, 14), r.size), Color(0, 0, 0, 0.35))
	tile("muro_topo", Rect2(r.position, Vector2(r.size.x, 34)))
	tile("fachada_pedra", Rect2(r.position.x, r.position.y + 34, r.size.x, r.size.y - 34))
	var x := r.position.x
	while x < r.end.x - 10.0:
		draw_rect(Rect2(x, r.position.y - 10, 14, 10), Color(0.5, 0.48, 0.45))
		draw_rect(Rect2(x, r.position.y - 10, 14, 10), Color(0.1, 0.08, 0.08), false, 1.5)
		x += 24.0
	prop("porta", Vector2(r.get_center().x, r.end.y), 2.0)
	draw_rect(r, Color(0.08, 0.06, 0.06), false, 2.0)


## Árvores e objetos espalhados (só enfeite: não bloqueiam a passagem).
func _draw_scenery() -> void:
	var rr := RandomNumberGenerator.new()
	rr.seed = 17
	for d in W.DISTRICTS:
		var ground: String = GROUND.get(d["id"], "")
		if not ground.begins_with("grama"):
			continue
		for cell in d["cells"]:
			var o := cell_origin(cell)
			for i in 14:
				var p := o + Vector2(rr.randf_range(40, W.CELL.x - 40), rr.randf_range(60, W.CELL.y - 20))
				if _blocked_for_scenery(p):
					continue
				prop("arvore", p, rr.randf_range(0.9, 1.25))


func _blocked_for_scenery(p: Vector2) -> bool:
	var c := Vector2(int(p.x / W.CELL.x), int(p.y / W.CELL.y))
	var mid := Vector2(c.x * W.CELL.x, c.y * W.CELL.y) + W.CELL / 2.0
	if absf(p.y - mid.y) < 90.0 or absf(p.x - mid.x) < 90.0:
		return true    # perto das ruas
	if p.distance_to(gate_pos) < 300.0:
		return true
	for s in solids:
		if s.grow(70.0).has_point(p):
			return true
	for n in W.NPCS.values():
		if (cell_origin(n["cell"]) + n["pos"]).distance_to(p) < 80.0:
			return true
	return false


func _draw_sign(b: Dictionary, font: Font) -> void:
	var r := building_rect(b)
	var name_s: String = b["name"]
	var fs := 13
	var w := font.get_string_size(name_s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 20.0
	var dp := door_point(b)
	var y := r.end.y - 62.0
	if b["id"] in ["treino", "enclave_barbaro"]:
		y = r.end.y - 30.0
	var sr := Rect2(dp.x - w / 2.0, y, w, 20)
	var t := tx("placa")
	if t != null:
		draw_texture_rect(t, sr, false)
	else:
		draw_rect(sr, Color(0.35, 0.25, 0.16))
	draw_string(font, Vector2(sr.position.x, sr.position.y + 15), name_s, HORIZONTAL_ALIGNMENT_CENTER, w, fs, Color(0.95, 0.88, 0.7))


func _draw_lantern(b: Dictionary) -> void:
	var r := building_rect(b)
	var dp := door_point(b)
	var lp := Vector2(dp.x + 30, r.end.y - 28)
	draw_line(lp + Vector2(-6, -6), lp + Vector2(0, -6), Color(0.15, 0.13, 0.12), 2.0)
	draw_rect(Rect2(lp.x - 4, lp.y - 6, 8, 11), Color(0.18, 0.16, 0.14))
	draw_rect(Rect2(lp.x - 2, lp.y - 4, 4, 7), Color(1.0, 0.75, 0.35))


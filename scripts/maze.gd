extends RefCounted
## O Labirinto de verdade: corredores e paredes sorteados a cada andar,
## o caminho que monstros e companheiros seguem e as armadilhas.

const COLS := 11
const ROWS := 9
const CELL := 220.0
const WALL_T := 36.0
const TRAP_FROM_FLOOR := 3

var origin := Vector2.ZERO
var open := {}                 # Vector2i -> Array[Vector2i] (vizinhas sem parede)
var walls: Array[Rect2] = []
var traps: Array = []          # [{kind, pos, found, used, t}]
var start := Vector2i.ZERO
var rng: RandomNumberGenerator
var _dist := {}                # distância (em células) até _dist_target
var _dist_target := Vector2i(-1, -1)


static func size() -> Vector2:
	return Vector2(COLS * CELL, ROWS * CELL)


func build(r: RandomNumberGenerator, top_left: Vector2) -> void:
	rng = r
	origin = top_left
	open.clear()
	for x in COLS:
		for y in ROWS:
			open[Vector2i(x, y)] = []
	_carve()
	_braid(0.07)
	_open_heart()
	_make_walls()
	start = [Vector2i(0, 0), Vector2i(COLS - 1, 0), Vector2i(0, ROWS - 1), Vector2i(COLS - 1, ROWS - 1)][rng.randi() % 4]


func _neighbors(c: Vector2i) -> Array:
	var out := []
	for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var n: Vector2i = c + d
		if n.x >= 0 and n.x < COLS and n.y >= 0 and n.y < ROWS:
			out.append(n)
	return out


func _link(a: Vector2i, b: Vector2i) -> void:
	if not open[a].has(b):
		open[a].append(b)
		open[b].append(a)


## Escavação em profundidade: toda célula fica alcançável.
func _carve() -> void:
	var seen := {Vector2i.ZERO: true}
	var stack := [Vector2i.ZERO]
	while not stack.is_empty():
		var c: Vector2i = stack[-1]
		var free := _neighbors(c).filter(func(n): return not seen.has(n))
		if free.is_empty():
			stack.pop_back()
			continue
		var nxt: Vector2i = free[rng.randi() % free.size()]
		_link(c, nxt)
		seen[nxt] = true
		stack.append(nxt)


## Abre algumas paredes a mais, para haver voltas e não só becos.
func _braid(chance: float) -> void:
	for c in open.keys():
		for n in _neighbors(c):
			if (n.x > c.x or n.y > c.y) and rng.randf() < chance:
				_link(c, n)


## Salão no coração do Labirinto (Guardião e portal de saída).
func _open_heart() -> void:
	var mid := Vector2i(COLS / 2, ROWS / 2)
	for x in range(mid.x - 1, mid.x + 2):
		for y in range(mid.y - 1, mid.y + 2):
			if x < mid.x + 1:
				_link(Vector2i(x, y), Vector2i(x + 1, y))
			if y < mid.y + 1:
				_link(Vector2i(x, y), Vector2i(x, y + 1))


func _make_walls() -> void:
	walls.clear()
	var half := WALL_T / 2.0
	for x in COLS:
		for y in ROWS:
			var c := Vector2i(x, y)
			if x < COLS - 1 and not open[c].has(c + Vector2i.RIGHT):
				walls.append(Rect2(origin + Vector2((x + 1) * CELL - half, y * CELL - half), Vector2(WALL_T, CELL + WALL_T)))
			if y < ROWS - 1 and not open[c].has(c + Vector2i.DOWN):
				walls.append(Rect2(origin + Vector2(x * CELL - half, (y + 1) * CELL - half), Vector2(CELL + WALL_T, WALL_T)))


## O portal de saída fica no canto oposto ao começo.
func exit_point() -> Vector2:
	return center(Vector2i(COLS - 1 - start.x, ROWS - 1 - start.y))


func cell_of(p: Vector2) -> Vector2i:
	var l := (p - origin) / CELL
	return Vector2i(clampi(int(l.x), 0, COLS - 1), clampi(int(l.y), 0, ROWS - 1))


func center(c: Vector2i) -> Vector2:
	return origin + (Vector2(c) + Vector2(0.5, 0.5)) * CELL


func random_point(spread: float = 50.0) -> Vector2:
	var c := Vector2i(rng.randi() % COLS, rng.randi() % ROWS)
	return center(c) + Vector2(rng.randf_range(-spread, spread), rng.randf_range(-spread, spread))


## Becos sem saída longe do começo (onde estão os exploradores).
func dead_ends() -> Array:
	var mid := Vector2i(COLS / 2, ROWS / 2)
	var out := open.keys().filter(func(c): return open[c].size() == 1 and c != start and c != mid)
	if out.is_empty():
		out = open.keys().filter(func(c): return c != start and c != mid)
	return out


## Próximo ponto para andar de `from` até `to` seguindo os corredores.
func next_point(from: Vector2, to: Vector2) -> Vector2:
	var a := cell_of(from)
	var b := cell_of(to)
	if a == b:
		return to
	if b != _dist_target:
		_flood(b)
	var best: Vector2i = a
	var best_d: int = _dist.get(a, 9999)
	for n in open[a]:
		var d: int = _dist.get(n, 9999)
		if d < best_d:
			best_d = d
			best = n
	return center(best)


func _flood(target: Vector2i) -> void:
	_dist_target = target
	_dist = {target: 0}
	var queue := [target]
	var i := 0
	while i < queue.size():
		var c: Vector2i = queue[i]
		i += 1
		for n in open[c]:
			if not _dist.has(n):
				_dist[n] = int(_dist[c]) + 1
				queue.append(n)


# ---------------------------------------------------------------- armadilhas de sacanagem

func place_traps(floor_num: int) -> void:
	traps.clear()
	if floor_num < TRAP_FROM_FLOOR:
		return
	var mid := Vector2i(COLS / 2, ROWS / 2)
	var free := open.keys().filter(func(c): return c != start and c != mid and (c - start).length() > 1.5)
	var n := mini(3 + floor_num, 16)
	var kinds := ["espinhos", "espinhos", "alarme", "isca", "volta"]
	while n > 0 and not free.is_empty():
		var c: Vector2i = free.pop_at(rng.randi() % free.size())
		var kind: String = kinds[rng.randi() % kinds.size()]
		var off := Vector2(rng.randf_range(-45, 45), rng.randf_range(-45, 45))
		traps.append({"kind": kind, "pos": center(c) + off, "found": false, "used": false, "t": 0.0})
		n -= 1


func reveal_traps() -> void:
	for tr in traps:
		tr["found"] = true


func update_traps(delta: float, main: Node) -> void:
	var p = main.player
	for tr in traps:
		tr["t"] = maxf(0.0, float(tr["t"]) - delta)
		if bool(tr["used"]) or p.invuln > 0.0:
			continue          # a esquiva passa por cima
		if p.global_position.distance_to(tr["pos"]) > 30.0:
			continue
		tr["found"] = true
		var base: float = (10.0 + main.floor_num * 2.0) * float(main.diff["enemy_dmg"])
		main.shake(9.0)
		match String(tr["kind"]):
			"espinhos":
				if float(tr["t"]) > 0.0:
					continue
				tr["t"] = 1.4
				main.show_message("ESPINHOS!")
				p.take_damage(base, null)
			"alarme":
				tr["used"] = true
				main.show_message("Um estalo... e um sino. ARMADILHA DE ALARME!")
				for i in 4:
					main.spawn_enemy("rastejante", tr["pos"] + Vector2.from_angle(TAU * i / 4.0) * 80.0)
			"isca":
				tr["used"] = true
				main.show_message("As pedras eram iscas! BUM!")
				main.ring_fx(tr["pos"], 90.0, Color(1.0, 0.5, 0.15))
				p.take_damage(base * 1.3, null)
			"volta":
				tr["used"] = true
				main.show_message("O chão gira... você voltou pro começo. Sacanagem!")
				main.ring_fx(tr["pos"], 70.0, Color(0.6, 0.4, 1.0))
				p.global_position = center(start)
				main.camera.reset_smoothing()


func draw_traps(ci: CanvasItem) -> void:
	for tr in traps:
		var pos: Vector2 = tr["pos"]
		var found: bool = tr["found"]
		match String(tr["kind"]):
			"isca":
				# parece um montinho de pedras mágicas... até explodir
				if not bool(tr["used"]):
					for o in [Vector2(-7, 3), Vector2(6, -2), Vector2(1, 8)]:
						ci.draw_circle(pos + o, 5.0, Color(1.0, 0.75, 0.25))
					if found:
						ci.draw_arc(pos, 24.0, 0.0, TAU, 20, Color(1, 0.3, 0.2, 0.8), 2.0)
				else:
					ci.draw_circle(pos, 20.0, Color(0, 0, 0, 0.45))
			"espinhos":
				ci.draw_rect(Rect2(pos - Vector2(26, 26), Vector2(52, 52)), Color(0, 0, 0, 0.28 if found else 0.12))
				for x in [-14.0, 0.0, 14.0]:
					for y in [-14.0, 0.0, 14.0]:
						var q := pos + Vector2(x, y)
						if float(tr["t"]) > 0.9:
							ci.draw_colored_polygon(PackedVector2Array([q + Vector2(-4, 4), q + Vector2(0, -14), q + Vector2(4, 4)]), Color(0.8, 0.8, 0.85))
						else:
							ci.draw_circle(q, 2.0, Color(0.05, 0.04, 0.05, 0.9 if found else 0.5))
			"alarme":
				ci.draw_rect(Rect2(pos - Vector2(18, 18), Vector2(36, 36)), Color(0.45, 0.35, 0.3, 0.6 if found else 0.18), false, 2.0)
				if found:
					ci.draw_circle(pos, 4.0, Color(0.9, 0.3, 0.2))
			"volta":
				ci.draw_arc(pos, 20.0, 0.3, 5.0, 24, Color(0.6, 0.4, 1.0, 0.7 if found else 0.16), 2.5)

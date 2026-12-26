extends Control
## Interface mínima: só o que o próprio corpo sente (vida, fôlego, habilidades) e o que se vê (céu, bolsa).
## Não existe mapa nem barra de suspeita: o jogador não é um "jogador" aqui.

const Armas := preload("res://nucleo/armas.gd")

const VERMELHO := Color(0.78, 0.13, 0.13)
const COR := {"rubra": Color("ff5a4a"), "azul": Color("5aa0ff"), "verde": Color("6ae07a")}
const PAPEL := Color(0.95, 0.9, 0.8)
const OURO := Color(1, 0.82, 0.4)

var main: Node


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var vs := get_viewport_rect().size
	if main.state == "title":
		_draw_title(font, vs)
		return
	if main.state in ["config", "race"]:
		return
	if main.mode == "intro" or main.mode == "none":
		_fundo(vs)
		return
	var p = main.player
	if p == null:
		return
	if main.mode == "covil":
		if main.covil.ativo():
			_draw_luta(font, vs)
	else:
		_draw_corpo(font, p.hp / p.max_hp, p.hp / p.max_hp, 1.0, main.ficha.frascos, false)
		_draw_sky(font, vs)
		_draw_location(font, vs, p)
	if main.mode == "labyrinth":
		_draw_arrow(font, vs, main.chest, "BAÚ", Color(1.0, 0.85, 0.3))
		for portal in get_tree().get_nodes_in_group("portal"):
			_draw_arrow(font, vs, portal, "SAÍDA", Color(0.7, 0.75, 1.0))

	if main.state == "playing":
		_draw_dicas(font, vs)
	if main.message_t > 0.0 and main.state != "menu":
		var a := clampf(main.message_t / 0.5, 0.0, 1.0)
		_center(font, vs, vs.y * 0.24, main.message, 28, Color(1, 0.88, 0.5, a))
	if main.state == "dead":
		_draw_death(font, vs, p)


func _draw_dicas(font: Font, vs: Vector2) -> void:
	var il: String = main.interact_label()
	if il != "":
		_center(font, vs, vs.y - 70, il, 22, Color(1, 0.85, 0.4))
	var hint := ""
	match main.mode:
		"city":
			hint = "WASD andar  ·  E conversar / entrar  ·  N caderno  ·  H guia  ·  ESC pausa"
		"training":
			hint = "E no círculo: chamar uma ilusão  ·  ESC sair"
		"labyrinth":
			hint = "Ache os covis no fundo dos becos  ·  E entrar  ·  F Memória  ·  ESC pausa"
		"covil":
			if main.covil.c != null and main.covil.c.tempo < 9.0 and main.settings["tutorial"]:
				hint = "Clique bate (segure: pesado)  ·  Espaço esquiva  ·  Q / E  ·  C frasco"
	if main.touch_mode and hint != "":
		hint = "ATQ bate (segure: pesado)  ·  ESQ esquiva" if main.mode == "covil" else "Joystick à esquerda para andar  ·  botão E para agir"
	if hint != "":
		_center(font, vs, vs.y - (150 if main.mode == "covil" else 24), hint, 15, Color(0.88, 0.88, 0.88))


func _fundo(vs: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, vs), Color(0.03, 0.02, 0.04))
	var t := Time.get_ticks_msec() * 0.001
	for i in 40:
		var p := Vector2(fmod(i * 173.0 + t * 6.0 * (1 + i % 3), vs.x), fmod(i * 97.0 + t * 3.0, vs.y))
		draw_circle(p, 1.5 + (i % 3), Color(0.6, 0.4, 1.0, 0.12 + 0.08 * sin(t + i)))


## Vida (com a parte perdida encolhendo), fôlego e frascos. É tudo o que se lê no canto.
func _draw_corpo(font: Font, vida: float, rastro: float, folego: float, frascos: int, sem_ar: bool) -> void:
	_bar(Vector2(20, 20), Vector2(320, 22), rastro, Color(0.95, 0.75, 0.55), "", font)
	draw_rect(Rect2(Vector2(20, 20), Vector2(320 * clampf(vida, 0.0, 1.0), 22)), VERMELHO)
	var fc := Color(0.35, 0.72, 0.4)
	if sem_ar:
		fc = Color(0.95, 0.35, 0.25)
	_bar(Vector2(20, 48), Vector2(320, 14), maxf(folego, 1.0 if sem_ar else 0.0), fc, "", font)
	for i in mini(frascos, 10):
		var c := Vector2(30 + i * 24, 84)
		draw_rect(Rect2(c + Vector2(-3, -12), Vector2(6, 6)), PAPEL)
		draw_circle(c, 8.0, Color(0, 0, 0, 0.7))
		draw_circle(c, 6.5, Color("d8443a"))
	if frascos <= 0:
		draw_string(font, Vector2(20, 88), "sem frascos", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.7, 0.65, 0.6))


func _draw_luta(font: Font, vs: Vector2) -> void:
	var cv = main.covil
	var c = cv.c
	var h = c.h
	_perigo(vs, h.vida / h.vida_max, cv.borda, cv.borda_t)
	_draw_corpo(font, h.vida / h.vida_max, cv.vida_rastro, h.folego / h.folego_max, h.frascos, cv.sem_folego_t > 0.0)
	if h.escudo > 0.0:
		draw_rect(Rect2(20, 20, 320 * clampf(h.escudo / h.vida_max, 0.0, 1.0), 5), Color(0.6, 0.85, 1.0))

	# o monstro: nome, vida com as duas mudanças de fase, postura e partes
	var m = c.m
	var w := 560.0
	var o := Vector2(vs.x / 2 - w / 2, 44)
	_center(font, vs, 34, m.nome, 22, OURO if m.guardiao else PAPEL)
	var fr: float = m.vida / m.vida_max
	_bar(o, Vector2(w, 16), fr, Color(0.6, 0.15, 0.6) if m.guardiao else Color(0.72, 0.2, 0.14), "", font)
	for f in [0.6, 0.25]:
		draw_rect(Rect2(o + Vector2(w * f - 1, 0), Vector2(2, 16)), Color(1, 0.9, 0.7, 0.8 if fr > f else 0.25))
	_bar(o + Vector2(0, 21), Vector2(w, 6), 1.0 - clampf(m.postura / m.postura_max, 0.0, 1.0), Color(1.0, 0.82, 0.35), "", font)
	for i in m.partes.size():
		var q: Dictionary = m.partes[i]
		var pc := o + Vector2(w + 24 + i * 26, 12)
		var col: Color = COR[q["cor"]]
		draw_circle(pc, 10.0, Color(0, 0, 0, 0.7))
		draw_circle(pc, 7.5, Color(col, 0.25) if q["quebrada"] else col)
		if q["quebrada"]:
			draw_line(pc - Vector2(8, 8), pc + Vector2(8, 8), PAPEL, 2.5)
			draw_line(pc - Vector2(8, -8), pc + Vector2(8, -8), PAPEL, 2.5)

	_draw_poderes(font, vs, c)


func _draw_poderes(font: Font, vs: Vector2, c: RefCounted) -> void:
	if main.touch_mode:
		return     # no celular os próprios botões mostram a recarga
	var h = c.h
	var hb: Dictionary = Armas.HABILIDADES[h.raca]
	var y := vs.y - 74.0
	var lista: Array = c.poderes.lista
	var n := mini(3, lista.size())
	var x := vs.x / 2 - (n + 2) * 60.0
	_skill(Vector2(x, y), "Q", hb["q"]["nome"], pronto("q", c), PAPEL, font)
	var e_txt: String = hb["e"]["nome"]
	_skill(Vector2(x + 120, y), "E", e_txt, pronto("e", c), OURO, font)
	for i in n:
		var d: Dictionary = lista[i]
		_skill(Vector2(x + 240 + i * 120, y), str(i + 1), d["ativa"]["nome"], pronto(str(i), c), COR[d["cor"]], font)


## 0 a 1: quanto falta para o poder ficar pronto.
func pronto(qual: String, c: RefCounted) -> float:
	var h = c.h
	match qual:
		"q":
			var rec := float(Armas.HABILIDADES[h.raca]["q"].get("rec", 6.0))
			return minf(1.0 - clampf(h.q_rec / rec, 0.0, 1.0), clampf(h.res / maxf(h.q_custo, 0.01), 0.0, 1.0))
		"e":
			return h.res / 100.0
	var i := int(qual)
	if i >= c.poderes.lista.size():
		return 0.0
	var d: Dictionary = c.poderes.lista[i]
	if d.get("trancada", false):
		return 0.0
	return 1.0 - clampf(float(d["rec"]) / maxf(0.1, float(d["ativa"]["rec"])), 0.0, 1.0)


## Vida baixa escurece as bordas; um golpe acende o lado de onde ele veio.
func _perigo(vs: Vector2, vida: float, lado: Vector2, t: float) -> void:
	if vida < 0.3:
		var a := 0.55 * (1.0 - vida / 0.3) + 0.2
		var esc := Color(0.18, 0.0, 0.02, a)
		var nada := Color(0.18, 0.0, 0.02, 0.0)
		_faixa(Rect2(0, 0, vs.x, 110), esc, esc, nada, nada)
		_faixa(Rect2(0, vs.y - 110, vs.x, 110), nada, nada, esc, esc)
		_faixa(Rect2(0, 0, 150, vs.y), esc, nada, nada, esc)
		_faixa(Rect2(vs.x - 150, 0, 150, vs.y), nada, esc, esc, nada)
	if t <= 0.0 or lado == Vector2.ZERO:
		return
	var c := Color(0.9, 0.1, 0.08, 0.6 * t / 0.45)
	var z := Color(c, 0.0)
	if absf(lado.x) >= absf(lado.y):
		if lado.x < 0.0:
			_faixa(Rect2(0, 0, 90, vs.y), c, z, z, c)
		else:
			_faixa(Rect2(vs.x - 90, 0, 90, vs.y), z, c, c, z)
	elif lado.y < 0.0:
		_faixa(Rect2(0, 0, vs.x, 70), c, c, z, z)
	else:
		_faixa(Rect2(0, vs.y - 70, vs.x, 70), z, z, c, c)


func _faixa(r: Rect2, a: Color, b: Color, c: Color, d: Color) -> void:
	draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([a, b, c, d]))


## Céu: você sabe se é dia ou noite, não a hora exata.
func _draw_sky(font: Font, vs: Vector2) -> void:
	if main.mode == "labyrinth":
		return
	var c := Vector2(vs.x / 2, 30)
	var h: float = main.hour()
	var night: bool = h < 6.0 or h >= 19.0
	draw_arc(c + Vector2(0, 14), 46.0, PI, TAU, 24, Color(1, 1, 1, 0.18), 2.0)
	var frac := fmod(h - (6.0 if not night else 19.0) + 24.0, 24.0) / (13.0 if not night else 11.0)
	var ang := PI + PI * clampf(frac, 0.0, 1.0)
	var body := c + Vector2(0, 14) + Vector2.from_angle(ang) * 46.0
	if night:
		draw_circle(body, 8.0, Color(0.85, 0.88, 1.0))
		draw_circle(body + Vector2(3, -2), 7.0, Color(0.15, 0.17, 0.3))
	else:
		draw_circle(body, 12.0, Color(1.0, 0.85, 0.3, 0.3))
		draw_circle(body, 8.0, Color(1.0, 0.85, 0.3))
	var txt := "Dia %d  ·  %s" % [main.day_number(), main.period_name()]
	draw_string_outline(font, Vector2(c.x - 100, 62), txt, HORIZONTAL_ALIGNMENT_CENTER, 200, 14, 4, Color.BLACK)
	draw_string(font, Vector2(c.x - 100, 62), txt, HORIZONTAL_ALIGNMENT_CENTER, 200, 14, Color(0.95, 0.9, 0.8))
	if main.portal_open():
		draw_string_outline(font, Vector2(c.x - 150, 80), "os sinos tocam", HORIZONTAL_ALIGNMENT_CENTER, 300, 13, 4, Color.BLACK)
		draw_string(font, Vector2(c.x - 150, 80), "os sinos tocam", HORIZONTAL_ALIGNMENT_CENTER, 300, 13, Color(0.8, 0.7, 1.0, 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.006)))


func _draw_location(font: Font, vs: Vector2, p) -> void:
	var title := ""
	match main.mode:
		"labyrinth":
			title = ("FENDA - ANDAR %d" if main.is_boss_floor() else "ANDAR %d") % main.floor_num
		"training":
			title = "CAMPO DE TREINO"
	if title != "":
		draw_string_outline(font, Vector2(vs.x - 520, 40), title, HORIZONTAL_ALIGNMENT_RIGHT, 500, 26, 5, Color.BLACK)
		draw_string(font, Vector2(vs.x - 520, 40), title, HORIZONTAL_ALIGNMENT_RIGHT, 500, 26, Color(1, 0.82, 0.4))
	draw_string(font, Vector2(vs.x - 520, 64), "%s  ·  %s" % [main.char_name, p.rd["name"]], HORIZONTAL_ALIGNMENT_RIGHT, 500, 15, Color(0.85, 0.85, 0.9))
	draw_string(font, Vector2(vs.x - 520, 86), "Pedras mágicas na bolsa: %d" % p.stones, HORIZONTAL_ALIGNMENT_RIGHT, 500, 17, Color(1.0, 0.8, 0.3))
	if main.has_notebook:
		draw_string(font, Vector2(vs.x - 520, 106), "N: caderno", HORIZONTAL_ALIGNMENT_RIGHT, 500, 13, Color(0.8, 0.72, 0.55))


func _draw_arrow(font: Font, vs: Vector2, target, label: String, col: Color) -> void:
	if target == null or not is_instance_valid(target):
		return
	var sp: Vector2 = main.mundo.na_tela(target.global_position, 0.5)
	var rect := Rect2(Vector2(40, 40), vs - Vector2(80, 80))
	if rect.has_point(sp):
		return
	var c := vs / 2.0
	var d := (sp - c).normalized()
	var edge := Vector2(clampf(sp.x, 40, vs.x - 40), clampf(sp.y, 40, vs.y - 40))
	draw_colored_polygon(PackedVector2Array([edge + d * 16.0, edge + d.orthogonal() * 10.0, edge - d.orthogonal() * 10.0]), col)
	draw_string_outline(font, edge - d * 26.0 + Vector2(-40, 5), label, HORIZONTAL_ALIGNMENT_CENTER, 80, 14, 4, Color.BLACK)
	draw_string(font, edge - d * 26.0 + Vector2(-40, 5), label, HORIZONTAL_ALIGNMENT_CENTER, 80, 14, col)


func _draw_death(font: Font, vs: Vector2, p) -> void:
	draw_rect(Rect2(Vector2.ZERO, vs), Color(0.12, 0, 0, 0.82))
	var y := vs.y * 0.2
	var cm: Dictionary = main.causa_morte
	if main.death_cause == "cacadores":
		_center(font, vs, y, "CAPTURADO", 58, Color(1, 0.25, 0.2))
		_center(font, vs, y + 44, "O Ministério levou o espírito maligno para a guilhotina.", 18, Color(0.9, 0.8, 0.8))
	else:
		_center(font, vs, y, "VOCÊ MORREU", 58, Color(1, 0.25, 0.2))
		_center(font, vs, y + 44, "O espírito maligno se apagou junto com o corpo.", 18, Color(0.9, 0.8, 0.8))
	y += 104
	if not cm.is_empty():
		var quem := String(cm.get("quem", ""))
		var linha := String(cm.get("nome", ""))
		if quem != "":
			linha = "%s%s" % [quem, "  ·  " + linha if linha != "" else ""]
		_center(font, vs, y, linha, 26, OURO)
		for k in ["como", "dica"]:
			if String(cm.get(k, "")) != "":
				y += 8
				y = _bloco(font, vs, y + 22, cm[k], 18, PAPEL)
	y += 60
	_center(font, vs, y, "%s  ·  %s  ·  %s" % [main.char_name, p.rd["name"], main.difficulty_name()], 18, Color(0.9, 0.9, 0.9))
	_center(font, vs, y + 30, "Andar %d  ·  Monstros vencidos: %d  ·  Recorde: andar %d" % [main.floor_num, main.kills, main.best_floor], 18, Color.WHITE)
	_center(font, vs, y + 64, "O bestiário guarda o que você aprendeu.", 16, Color(0.6, 0.85, 1.0))
	if Time.get_ticks_msec() - main.death_time > 1200:
		_center(font, vs, y + 112, "[ Toque para tentar de novo ]" if main.touch_mode else "[ Clique ou ENTER para tentar de novo ]", 22, Color(0.95, 0.95, 0.95))


## Texto quebrado em linhas e centralizado; devolve o y da última linha.
func _bloco(font: Font, vs: Vector2, y: float, texto: String, size: int, col: Color) -> float:
	var larg := minf(820.0, vs.x - 80.0)
	var h := font.get_multiline_string_size(texto, HORIZONTAL_ALIGNMENT_CENTER, larg, size).y
	draw_multiline_string(font, Vector2(vs.x / 2 - larg / 2, y), texto, HORIZONTAL_ALIGNMENT_CENTER, larg, size, -1, col)
	return y + h - font.get_height(size)


func _draw_title(font: Font, vs: Vector2) -> void:
	_fundo(vs)
	var y := vs.y * 0.18
	_center(font, vs, y, "LABIRINTO DO BÁRBARO", 64, Color(1, 0.8, 0.35))
	y += 64
	var lines := [
		"Você jogou \"Abismo Eterno\" por anos. Ao abrir os olhos, estava dentro dele,",
		"no corpo de alguém deste mundo: bárbaro, homem-fera, fada, anão, dracônico ou humano.",
		"",
		"Quem vem de fora é chamado de espírito maligno e vai para a guilhotina.",
		"Descubra seu próprio nome sem levantar suspeitas, viva na cidade de Velgard,",
		"converse com quem quiser (cuidado com o que fala) e desça o Labirinto.",
	]
	for l in lines:
		_center(font, vs, y, l, 19, Color(0.88, 0.85, 0.82))
		y += 28
	y += 14
	_center(font, vs, y, "MORTE PERMANENTE: não existe segunda chance.", 20, Color(1, 0.35, 0.3))
	y += 40
	_center(font, vs, y, "Sem mapa, sem tela de status: pergunte às pessoas, leia livros e anote num caderno.", 16, Color(0.6, 0.85, 1.0))
	y += 26
	var a := 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.005)
	if main.touch_mode:
		_center(font, vs, y, "Joystick à esquerda para andar  ·  botões à direita para lutar", 16, Color(0.75, 0.75, 0.8))
		y += 46
		_center(font, vs, y, "[ Toque na tela para começar ]", 24, Color(1, 1, 1, a))
		_center(font, vs, y + 38, "Botão  ?  no canto: como jogar (guia completo)", 20, Color(0.6, 0.9, 0.6))
	else:
		_center(font, vs, y, "WASD mover  ·  Mouse mirar  ·  Clique atacar (segure: pesado)  ·  Espaço esquivar  ·  Q / E habilidades  ·  C frasco", 16, Color(0.75, 0.75, 0.8))
		y += 46
		_center(font, vs, y, "[ Clique ou ENTER para começar ]", 24, Color(1, 1, 1, a))
		_center(font, vs, y + 38, "[ H ]  Como jogar (guia completo)", 20, Color(0.6, 0.9, 0.6))
	_center(font, vs, vs.y - 30, "Recorde: andar %d" % main.best_floor, 16, Color(1, 0.82, 0.4))


func _center(font: Font, vs: Vector2, y: float, text: String, size: int, col: Color) -> void:
	draw_string_outline(font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, vs.x, size, 5, Color(0, 0, 0, col.a))
	draw_string(font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, vs.x, size, col)


func _bar(pos: Vector2, size: Vector2, frac: float, col: Color, label: String, font: Font) -> void:
	draw_rect(Rect2(pos - Vector2(2, 2), size + Vector2(4, 4)), Color(0, 0, 0, 0.7))
	draw_rect(Rect2(pos, size), Color(0.15, 0.12, 0.14))
	draw_rect(Rect2(pos, Vector2(size.x * clampf(frac, 0.0, 1.0), size.y)), col)
	if label != "":
		var fs := int(size.y * 0.65)
		draw_string_outline(font, Vector2(pos.x, pos.y + size.y * 0.5 + fs * 0.35), label, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, 3, Color.BLACK)
		draw_string(font, Vector2(pos.x, pos.y + size.y * 0.5 + fs * 0.35), label, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, Color.WHITE)


func _skill(pos: Vector2, key: String, label: String, frac: float, cor: Color, font: Font) -> void:
	var size := Vector2(112, 50)
	var ok := frac >= 1.0
	draw_rect(Rect2(pos, size), Color(0, 0, 0, 0.65))
	var alto := size.y * clampf(frac, 0.0, 1.0)
	draw_rect(Rect2(pos + Vector2(0, size.y - alto), Vector2(size.x, alto)), Color(cor, 0.4) if ok else Color(0.4, 0.4, 0.45, 0.45))
	draw_rect(Rect2(pos, size), cor if ok else Color(0.4, 0.4, 0.45), false, 2.0)
	draw_string(font, pos + Vector2(0, 20), key, HORIZONTAL_ALIGNMENT_CENTER, size.x, 17, Color.WHITE)
	var fs := 12
	while fs > 8 and font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > size.x - 6:
		fs -= 1
	draw_string(font, pos + Vector2(3, 40), label, HORIZONTAL_ALIGNMENT_CENTER, size.x - 6, fs, Color(0.95, 0.95, 0.95))

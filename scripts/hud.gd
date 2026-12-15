extends Control
## Interface mínima: só o que o próprio corpo sente (vida, fôlego, habilidades) e o que se vê (céu, bolsa).
## Não existe mapa, barra de suspeita, nível ou maestria em números: o jogador não é um "jogador" aqui.

const Data := preload("res://scripts/data.gd")
const W := preload("res://scripts/world_data.gd")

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
		draw_rect(Rect2(Vector2.ZERO, vs), Color(0.03, 0.02, 0.04))
		var t := Time.get_ticks_msec() * 0.001
		for i in 30:
			var p := Vector2(fmod(i * 173.0 + t * 8.0 * (1 + i % 3), vs.x), fmod(i * 97.0, vs.y))
			draw_circle(p, 1.5 + (i % 3), Color(0.6, 0.4, 1.0, 0.15 + 0.1 * sin(t + i)))
		return
	var p = main.player
	if p == null:
		return

	_draw_player_panel(font, vs, p)
	_draw_sky(font, vs)
	_draw_location(font, vs, p)

	if main.mode == "labyrinth":
		_draw_arrow(font, vs, main.chest, "BAÚ", Color(1.0, 0.85, 0.3))
		for portal in get_tree().get_nodes_in_group("portal"):
			_draw_arrow(font, vs, portal, "SAÍDA", Color(0.7, 0.75, 1.0))
		if main.boss != null and is_instance_valid(main.boss):
			var b = main.boss
			_bar(Vector2(vs.x / 2 - 300, vs.y - 60), Vector2(600, 20), b.hp / b.max_hp, Color(0.6, 0.15, 0.75), "GUARDIÃO DA FENDA", font)

	# dicas e interação
	var hint := ""
	if main.mode == "city" and main.state == "playing":
		var il: String = main.interact_label()
		if il != "":
			_center(font, vs, vs.y - 70, il, 22, Color(1, 0.85, 0.4))
		hint = "WASD andar  ·  E conversar / entrar  ·  N caderno  ·  H guia  ·  ESC pausa"
		if main.hunted:
			hint = "LUTE! Clique atacar  ·  Q %s  ·  E %s  ·  Espaço esquivar" % [p.rd["q"], p.rd["e"]]
	elif main.mode == "training":
		hint = "Combate simulado  ·  Clique atacar  ·  Q %s  ·  E %s  ·  ESC sair" % [p.rd["q"], p.rd["e"]]
	elif main.mode == "labyrinth" and main.kills < 6:
		hint = "Clique atacar  ·  Espaço esquivar  ·  Q %s  ·  E %s  ·  F Memória  ·  ESC pausa" % [p.rd["q"], p.rd["e"]]
	if main.touch_mode and hint != "":
		hint = "Joystick à esquerda para andar  ·  botão E para falar / entrar" if main.mode == "city" and not main.hunted \
			else "Joystick para andar  ·  ATQ ataca o inimigo mais perto"
	if hint != "" and main.state == "playing":
		_center(font, vs, vs.y - 24, hint, 15, Color(0.88, 0.88, 0.88))

	if main.message_t > 0.0 and main.state != "menu":
		var a := clampf(main.message_t / 0.5, 0.0, 1.0)
		draw_string_outline(font, Vector2(0, vs.y * 0.28), main.message, HORIZONTAL_ALIGNMENT_CENTER, vs.x, 30, 7, Color(0, 0, 0, a))
		draw_string(font, Vector2(0, vs.y * 0.28), main.message, HORIZONTAL_ALIGNMENT_CENTER, vs.x, 30, Color(1, 0.88, 0.5, a))

	match main.state:
		"paused":
			_draw_pause(font, vs, p)
		"dead":
			_draw_death(font, vs, p)


func _draw_pause(font: Font, vs: Vector2, p) -> void:
	draw_rect(Rect2(Vector2.ZERO, vs), Color(0, 0, 0, 0.7))
	var y := vs.y * 0.26
	_center(font, vs, y, "PAUSADO", 48, Color(1, 0.82, 0.4))
	y += 50
	_center(font, vs, y, "%s  ·  %s" % [main.char_name, p.rd["name"]], 20, Color(0.95, 0.95, 0.95))
	y += 44
	var lines := []
	if main.mode == "labyrinth":
		lines.append("Dentro do Labirinto. Lá fora, o tempo está parado.")
	else:
		lines.append("Dia %d, %s." % [main.day_number(), main.period_name()])
	lines.append(main.health_feel())
	lines.append(main.mastery_feel())
	lines.append(main.suspicion_feel())
	lines.append(main.story.reputation_feel())
	lines.append(main.party_text())
	for l in lines:
		_center(font, vs, y, l, 18, Color(0.85, 0.85, 0.9))
		y += 30
	y += 20
	_center(font, vs, y, "Dificuldade: %s" % main.difficulty_name(), 15, Color(0.6, 0.6, 0.65))
	y += 34
	_center(font, vs, y, "ESC ou clique para voltar  ·  H abre o guia Como Jogar", 18, Color(0.8, 0.8, 0.8))


func _draw_player_panel(font: Font, vs: Vector2, p) -> void:
	_bar(Vector2(20, 20), Vector2(320, 24), p.hp / p.max_hp, Color(0.78, 0.13, 0.13), "VIDA", font)
	var res_name: String = p.rd["resource"]
	if p.skill_t > 0.0 and p.skill_time > 0.0:
		_bar(Vector2(20, 52), Vector2(320, 16), p.skill_t / p.skill_time, Color(1.0, 0.3, 0.1), "%s ATIVA" % String(p.rd["e"]).to_upper(), font)
	else:
		var full: bool = p.res >= p.e_cost
		var rc := Color(0.95, 0.5, 0.1)
		if res_name in ["Mana", "Fé"]:
			rc = Color(0.3, 0.5, 1.0)
		if full:
			rc = rc.lerp(Color(1, 0.95, 0.5), 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012))
		_bar(Vector2(20, 52), Vector2(320, 16), p.res / p.max_res, rc, "%s  -  E pronto!" % res_name.to_upper() if full else res_name.to_upper(), font)
	var q_frac: float = minf(1.0, p.res / maxf(p.q_cost, 0.01))
	if p.q_cd > 0.0:
		q_frac = 1.0 - maxf(p.q_cd, 0.0) / p.q_cd_max
	_skill(Vector2(20, 76), "Q", p.rd["q"], q_frac, font)
	_skill(Vector2(100, 76), "E", p.rd["e"], 1.0 if p.skill_t > 0.0 else p.res / p.e_cost, font)
	_skill(Vector2(180, 76), "ESP", "Esquiva", 1.0 - maxf(p.dodge_cd, 0.0) / 0.65, font)
	if main.mode == "labyrinth":
		_skill(Vector2(260, 76), "F", "Memória", 1.0 if main.memory_charges > 0 else 0.0, font)

	# o que está gravado no corpo: essências e o crescimento da raça
	var y := 142.0
	if p.essences.size() > 0:
		draw_string(font, Vector2(20, y), "Essências no corpo", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.75, 0.75, 0.85))
		for id in p.essences:
			y += 19.0
			var e: Dictionary = Data.ESSENCES[id]
			draw_circle(Vector2(28, y - 5), 6.0, e["color"])
			draw_string(font, Vector2(40, y), e["name"].replace("Essência do ", "").replace("Essência da ", ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
	if p.growth.size() > 0:
		y += 26.0
		var info: Dictionary = p.growth_info()
		draw_string(font, Vector2(20, y), String(info["title"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.4, 0.65, 1.0))
		var common: Dictionary = W.GROWTH["humano"]["options"]
		for id in p.growth:
			y += 18.0
			var nm: String = info["options"][id]["name"] if info["options"].has(id) else common.get(id, {"name": id})["name"]
			draw_string(font, Vector2(28, y), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.7, 0.85, 1.0))
	if p.race == "draconico":
		y += 22.0
		var hc := "O Coração do Dragão pulsa forte." if p.heart_uses > 0 else "O Coração do Dragão está fraco."
		draw_string(font, Vector2(20, y), hc, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1.0, 0.55, 0.25))


## Céu: você sabe se é dia ou noite, não a hora exata.
func _draw_sky(font: Font, vs: Vector2) -> void:
	if main.hunted:
		var col := Color(1, 0.1, 0.1) if int(Time.get_ticks_msec() * 0.006) % 2 == 0 else Color(0.6, 0.0, 0.0)
		_center(font, vs, 34, "CAÇADO!", 26, col)
		return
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
	var sp: Vector2 = target.get_global_transform_with_canvas().origin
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
	draw_rect(Rect2(Vector2.ZERO, vs), Color(0.15, 0, 0, 0.8))
	if main.death_cause == "cacadores":
		_center(font, vs, vs.y * 0.32, "CAPTURADO", 60, Color(1, 0.25, 0.2))
		_center(font, vs, vs.y * 0.32 + 50, "O Ministério levou o espírito maligno para a guilhotina. Não existe segunda chance.", 18, Color(0.9, 0.8, 0.8))
	else:
		_center(font, vs, vs.y * 0.32, "VOCÊ MORREU", 60, Color(1, 0.25, 0.2))
		_center(font, vs, vs.y * 0.32 + 50, "Não existe segunda chance. O espírito maligno se apagou junto com o corpo.", 18, Color(0.9, 0.8, 0.8))
	_center(font, vs, vs.y * 0.32 + 96, "%s  ·  %s  ·  Dificuldade: %s" % [main.char_name, p.rd["name"], main.difficulty_name()], 18, Color(0.9, 0.9, 0.9))
	_center(font, vs, vs.y * 0.32 + 128, "Andar: %d     Nível: %d     Abates: %d     Maestria: %d%%" % [main.floor_num, p.level, main.kills, int(p.mastery)], 22, Color.WHITE)
	_center(font, vs, vs.y * 0.32 + 160, "Recorde: andar %d" % main.best_floor, 18, Color(1, 0.82, 0.4))
	if Time.get_ticks_msec() - main.death_time > 1200:
		_center(font, vs, vs.y * 0.32 + 214, "[ Clique ou ENTER para começar uma partida nova ]", 20, Color(0.9, 0.9, 0.9))


func _draw_title(font: Font, vs: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, vs), Color(0.03, 0.02, 0.04))
	var t := Time.get_ticks_msec() * 0.001
	for i in 40:
		var p := Vector2(fmod(i * 173.0 + t * 6.0 * (1 + i % 3), vs.x), fmod(i * 97.0 + t * 3.0, vs.y))
		draw_circle(p, 1.5 + (i % 3), Color(0.6, 0.4, 1.0, 0.12 + 0.08 * sin(t + i)))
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
		_center(font, vs, y, "WASD mover  ·  Mouse mirar  ·  Clique atacar  ·  Espaço esquivar  ·  Q / E habilidades  ·  F Memória  ·  N caderno", 16, Color(0.75, 0.75, 0.8))
		y += 46
		_center(font, vs, y, "[ Clique ou ENTER para começar ]", 24, Color(1, 1, 1, a))
		_center(font, vs, y + 38, "[ H ]  Como jogar (guia completo)", 20, Color(0.6, 0.9, 0.6))
	_center(font, vs, vs.y - 30, "Recorde: andar %d" % main.best_floor, 16, Color(1, 0.82, 0.4))


func _wrap(text: String, max_chars: int) -> Array:
	var lines := []
	var cur := ""
	for word in text.split(" ", false):
		if cur.length() + word.length() + 1 > max_chars and cur != "":
			lines.append(cur)
			cur = word
		else:
			cur = word if cur == "" else cur + " " + word
	if cur != "":
		lines.append(cur)
	return lines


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


func _skill(pos: Vector2, key: String, label: String, frac: float, font: Font) -> void:
	var size := Vector2(72, 44)
	var ready := frac >= 1.0
	draw_rect(Rect2(pos, size), Color(0, 0, 0, 0.65))
	draw_rect(Rect2(pos + Vector2(0, size.y * (1.0 - clampf(frac, 0.0, 1.0))), Vector2(size.x, size.y * clampf(frac, 0.0, 1.0))), Color(0.9, 0.6, 0.2, 0.55) if ready else Color(0.4, 0.4, 0.45, 0.5))
	draw_rect(Rect2(pos, size), Color(1, 0.8, 0.4) if ready else Color(0.4, 0.4, 0.45), false, 2.0)
	draw_string(font, pos + Vector2(0, 18), key, HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, Color.WHITE)
	draw_string(font, pos + Vector2(0, 36), label, HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, Color(0.9, 0.9, 0.9))

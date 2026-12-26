extends Control
## Controles de toque para celular: joystick à esquerda, botões de ação à direita
## e atalhos no topo (pausa, caderno, guia). Cada botão vira um InputEventAction,
## então o resto do jogo funciona igual ao teclado.

var main: Node

const JOY_R := 90.0          # raio da base do joystick
const JOY_DEAD := 0.18       # zona morta (fração do raio)

# botões: id -> {pos, r, action, label, sub}
var buttons := {}
var held := {}               # índice do dedo -> id do botão
var joy_finger := -1
var joy_origin := Vector2.ZERO
var joy_vec := Vector2.ZERO
var font: Font
var last_vs := Vector2.ZERO


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	font = ThemeDB.fallback_font
	_layout()


func _layout() -> void:
	var vs := get_viewport_rect().size
	buttons = {
		"attack": {"pos": vs + Vector2(-125, -120), "r": 72.0, "action": "attack", "label": "ATQ", "sub": "segure: pesado"},
		"dodge": {"pos": vs + Vector2(-285, -80), "r": 52.0, "action": "dodge", "label": "ESQ", "sub": ""},
		"frasco": {"pos": vs + Vector2(-400, -70), "r": 40.0, "action": "frasco", "label": "C", "sub": "Frasco"},
		"eco1": {"pos": vs + Vector2(-270, -215), "r": 44.0, "action": "eco1", "label": "1", "sub": ""},
		"eco2": {"pos": vs + Vector2(-155, -275), "r": 44.0, "action": "eco2", "label": "2", "sub": ""},
		"eco3": {"pos": vs + Vector2(-50, -290), "r": 44.0, "action": "eco3", "label": "3", "sub": ""},
		"skill_q": {"pos": vs + Vector2(-390, -185), "r": 42.0, "action": "skill_q", "label": "Q", "sub": ""},
		"skill_e": {"pos": vs + Vector2(-370, -300), "r": 42.0, "action": "skill_e", "label": "E", "sub": ""},
		"agir": {"pos": vs + Vector2(-125, -120), "r": 66.0, "action": "interact", "label": "E", "sub": "Agir"},
		"memory": {"pos": vs + Vector2(-270, -80), "r": 40.0, "action": "memory", "label": "F", "sub": "Memória"},
		"pause": {"pos": Vector2(vs.x - 40, 160), "r": 28.0, "key": KEY_ESCAPE, "label": "II", "sub": ""},
		"notebook": {"pos": Vector2(vs.x - 100, 160), "r": 28.0, "key": KEY_N, "label": "N", "sub": "Caderno"},
		"guide": {"pos": Vector2(vs.x - 160, 160), "r": 28.0, "key": KEY_H, "label": "?", "sub": "Guia"},
	}


## Quais botões aparecem agora (depende da tela e do modo do jogo).
func _visible_ids() -> Array:
	match main.state:
		"playing":
			if main.mode == "covil":
				var l := ["attack", "dodge", "frasco", "skill_q", "skill_e", "pause"]
				if main.covil.ativo():
					for i in mini(3, main.covil.c.poderes.lista.size()):
						l.append("eco%d" % (i + 1))
				return l
			var ids := ["agir", "pause", "guide", "notebook"]
			if main.mode == "labyrinth":
				ids.append("memory")
			return ids
		"title":
			return ["guide"]
	return []


func _portrait() -> bool:
	var ws := DisplayServer.window_get_size()
	return ws.y > ws.x


func _process(_d: float) -> void:
	if get_viewport_rect().size != last_vs:
		last_vs = get_viewport_rect().size
		_layout()
	# na capa o guia fica no canto, para não cobrir o título
	buttons["guide"]["pos"] = Vector2(last_vs.x - 44, 48) if main.state == "title" else Vector2(last_vs.x - 160, 160)
	visible = main.touch_mode and (main.state in ["playing", "title"] or _portrait())
	if not visible and (joy_finger >= 0 or held.size() > 0):
		_release_all()
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not main.touch_mode or not visible:
		return
	var t := event as InputEventScreenTouch
	var d := event as InputEventScreenDrag
	var ids := _visible_ids()
	if t != null:
		var p := _to_canvas(t.position)
		if t.pressed:
			var hit := _button_at(p, ids)
			if hit != "":
				held[t.index] = hit
				_press(hit, true)
				get_viewport().set_input_as_handled()
			elif main.state == "playing" and p.x < get_viewport_rect().size.x * 0.45 and joy_finger < 0:
				joy_finger = t.index
				joy_origin = p
				joy_vec = Vector2.ZERO
				get_viewport().set_input_as_handled()
		else:
			if held.has(t.index):
				_press(held[t.index], false)
				held.erase(t.index)
				get_viewport().set_input_as_handled()
			elif t.index == joy_finger:
				joy_finger = -1
				_set_joy(Vector2.ZERO)
				get_viewport().set_input_as_handled()
	elif d != null and d.index == joy_finger:
		var off := _to_canvas(d.position) - joy_origin
		if off.length() > JOY_R:
			# a base acompanha o dedo quando ele passa da borda
			joy_origin += off - off.normalized() * JOY_R
			off = off.normalized() * JOY_R
		_set_joy(off / JOY_R)
		get_viewport().set_input_as_handled()


## O Godot já entrega o toque nas coordenadas do jogo (altura 720; largura cresce em telas largas).
func _to_canvas(p: Vector2) -> Vector2:
	return p


func _button_at(p: Vector2, ids: Array) -> String:
	for id in ids:
		var b: Dictionary = buttons[id]
		if p.distance_to(b["pos"]) <= float(b["r"]) * 1.25:
			return id
	return ""


func _press(id: String, down: bool) -> void:
	var b: Dictionary = buttons[id]
	if b.has("action"):
		var ev := InputEventAction.new()
		ev.action = b["action"]
		ev.pressed = down
		ev.strength = 1.0 if down else 0.0
		Input.parse_input_event(ev)
	elif down:
		var k := InputEventKey.new()
		k.keycode = b["key"]
		k.physical_keycode = b["key"]
		k.pressed = true
		Input.parse_input_event(k)
		var up := k.duplicate()
		up.pressed = false
		Input.parse_input_event(up)


func _set_joy(v: Vector2) -> void:
	joy_vec = v
	var m := v if v.length() > JOY_DEAD else Vector2.ZERO
	_axis("move_left", maxf(-m.x, 0.0))
	_axis("move_right", maxf(m.x, 0.0))
	_axis("move_up", maxf(-m.y, 0.0))
	_axis("move_down", maxf(m.y, 0.0))


func _axis(action: String, s: float) -> void:
	if s > 0.0:
		Input.action_press(action, s)
	else:
		Input.action_release(action)


func _release_all() -> void:
	for i in held:
		_press(held[i], false)
	held.clear()
	joy_finger = -1
	_set_joy(Vector2.ZERO)


## Direção do joystick (o jogador mira para onde anda).
func aim() -> Vector2:
	return joy_vec if joy_vec.length() > JOY_DEAD else Vector2.ZERO


func _draw() -> void:
	if _portrait():
		# celular em pé: o jogo fica minúsculo; pede para deitar
		draw_rect(get_viewport_rect(), Color(0.04, 0.03, 0.05, 0.94))
		var msg := "Gire o celular (deitado) para jogar"
		var fs := 64
		var w := font.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, Vector2(get_viewport_rect().size.x / 2 - w / 2, 380), msg, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 0.82, 0.4))
		return
	var ids := _visible_ids()
	for id in ids:
		var b: Dictionary = buttons[id]
		var pos: Vector2 = b["pos"]
		var r: float = b["r"]
		var pressed := held.values().has(id)
		var ready := 1.0
		var label: String = b["label"]
		var sub: String = b["sub"]
		if main.mode == "covil" and main.covil.ativo():
			var c = main.covil.c
			var hud = main.hud
			match id:
				"skill_q", "skill_e":
					sub = hud.Armas.HABILIDADES[c.h.raca][id.right(1)]["nome"]
					ready = hud.pronto(id.right(1), c)
				"eco1", "eco2", "eco3":
					var i := int(id.right(1)) - 1
					if i < c.poderes.lista.size():
						sub = c.poderes.lista[i]["ativa"]["nome"]
						ready = hud.pronto(str(i), c)
				"frasco":
					label = str(c.h.frascos)
					ready = 1.0 if c.h.frascos > 0 else 0.0
		elif id == "memory":
			ready = 1.0 if main.memory_charges > 0 else 0.0
		elif id == "agir":
			ready = 1.0 if main.interact_target != null else 0.0
		var fill := Color(0.12, 0.09, 0.14, 0.55 if not pressed else 0.8)
		draw_circle(pos, r, fill)
		if ready < 1.0:
			draw_arc(pos, r - 4, -PI / 2, -PI / 2 + TAU * clampf(ready, 0.0, 1.0), 40, Color(0.85, 0.65, 0.3, 0.8), 5.0)
		draw_arc(pos, r, 0, TAU, 48, Color(0.85, 0.65, 0.3, 0.9 if pressed else 0.6), 2.5)
		var fs := int(r * 0.55)
		var tw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, pos + Vector2(-tw / 2, fs * 0.35), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 0.92, 0.75, 0.95))
		if sub != "":
			var ss := 13
			var sw := font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, ss).x
			draw_string(font, pos + Vector2(-sw / 2, r + 16), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, ss, Color(0.9, 0.88, 0.85, 0.8))
	# joystick
	if main.state == "playing":
		if joy_finger >= 0:
			draw_circle(joy_origin, JOY_R, Color(0.1, 0.08, 0.12, 0.35))
			draw_arc(joy_origin, JOY_R, 0, TAU, 48, Color(0.85, 0.65, 0.3, 0.5), 2.0)
			draw_circle(joy_origin + joy_vec * JOY_R, 38, Color(0.85, 0.65, 0.3, 0.55))
		else:
			# dica de onde fica o joystick
			var c := Vector2(190, 560)
			draw_arc(c, JOY_R, 0, TAU, 48, Color(0.85, 0.65, 0.3, 0.25), 2.0)
			draw_circle(c, 34, Color(0.85, 0.65, 0.3, 0.18))

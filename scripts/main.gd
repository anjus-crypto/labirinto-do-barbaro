extends Node2D
## Controla o jogo inteiro:
## título -> configuração -> raça -> despertar (adivinhar o nome) -> cidade -> treino / Labirinto.
## Morte permanente: ao morrer, tudo recomeça do zero.

const Data := preload("res://scripts/data.gd")
const W := preload("res://scripts/world_data.gd")
const PlayerScript := preload("res://scripts/player.gd")
const EnemyScript := preload("res://scripts/enemy.gd")
const ProjectileScript := preload("res://scripts/projectile.gd")
const PickupScript := preload("res://scripts/pickup.gd")
const PortalScript := preload("res://scripts/portal.gd")
const FxScript := preload("res://scripts/fx.gd")
const HudScript := preload("res://scripts/hud.gd")
const ScreensScript := preload("res://scripts/screens.gd")
const ChatScript := preload("res://scripts/chat.gd")
const DialogueScript := preload("res://scripts/dialogue.gd")
const CityScript := preload("res://scripts/city.gd")
const NpcScript := preload("res://scripts/npc.gd")
const NotebookScript := preload("res://scripts/notebook.gd")
const AllyScript := preload("res://scripts/ally.gd")
const DarknessScript := preload("res://scripts/darkness.gd")
const TouchScript := preload("res://scripts/touch.gd")
const UpdaterScript := preload("res://scripts/updater.gd")
const MazeScript := preload("res://scripts/maze.gd")
const StoryScript := preload("res://scripts/story.gd")

var maze: RefCounted = null     # só existe dentro do Labirinto
var story: RefCounted = StoryScript.new()

const TRAIN_W := 1300.0
const TRAIN_H := 860.0
const WALL := 48.0
const MAX_ENEMIES := 60
const BOSS_EVERY := 3
const SAVE_PATH := "user://recorde.cfg"
const CONFIG_PATH := "user://config.cfg"

static var skip_title := false
static var tut_seen := {}

var state := "title"   # title, config, race, playing, menu, chat, notebook, paused, dead
var mode := "none"     # none, intro, city, labyrinth, training
var player: CharacterBody2D
var world: Node2D
var camera: Camera2D
var hud: Control
var city: Node2D
var dialogue: Node
var chat: Control
var screens: Control
var ui_layer: CanvasLayer

var menu_layer: CanvasLayer
var menu_title: Label
var menu_text: Label
var menu_scroll: ScrollContainer
var menu_inner: VBoxContainer
var menu_btn_scroll: ScrollContainer
var menu_back: Button
var menu_back_index := -1
var menu_buttons: VBoxContainer
var current_options: Array = []

var settings := {"ai_mode": "local", "model": "claude-opus-5-5", "api_key": "", "remember_key": false, "tutorial": true}
var tut_queue: Array = []
var guide_page := 0
var guide_return := "title"
var diff := {}

# identidade
var char_name := ""
var char_first := ""
var name_known := false
var intro_actions := 0
var intro_clues: Array = []
var intro_used := {}
var intro_candidates: Array = []
var intro_wrong := 0
var intro_fam := ""

# labirinto
var floor_num := 1
var waves_total := 0
var waves_spawned := 0
var wave_timer := 0.0
var floor_cleared := false
var boss: Node = null
var kills := 0
var best_floor := 1
var church_cost := 40
var forge_cost := 50
var armor_cost := 50
var pillars: Array[Rect2] = []
var arena := Rect2()
var floor_seed := 0
var torches: Array[Vector2] = []     # tochas do andar (luz quente)
var darkness: CanvasLayer
var shake_amt := 0.0
var message := ""
var message_t := 0.0
var death_time := 0
var death_cause := ""
var rng := RandomNumberGenerator.new()
var train_timer := 0.0

# espírito maligno
var suspicion := 0.0
var hunted := false
var pending_hunt := false
var memory_charges := 1
var memory_bonus := 0
var chest: Node = null
var camps := 0
var camp_events: Array = []
var interro_questions: Array = []
var city_flags := {}

# NPCs
var npc_secret := {}
var npc_memory := {}
var chat_npc := ""
var interact_target = null    # Node (NPC) ou Dictionary (porta / portal)
var district_name := ""
var last_npc_line := ""

# tempo (1 s real = 1 min do jogo) e Portal
var clock := W.START_CLOCK
var next_open := W.FIRST_OPEN
var entry_clock := 0.0
var bells := {}                # avisos dos sinos já dados para a abertura atual
var canvas_mod: CanvasModulate
var touch: Control            # controles de toque (celular)
var touch_mode := false       # liga sozinho no primeiro toque na tela

# caderno e grupo
var has_notebook := false
var notebook_text := ""
var notebook: Control
var notebook_back := "playing"
var party: Array = []          # [{id, name, hp, max_hp, style, power, race, merc}]
var dead_npcs := {}

# teste automático
var demo := false
var demo_dir := ""
var demo_start := "full"
var demo_race := ""
var demo_autoplay := false
var demo_can_die := false
var demo_move := Vector2.ZERO
var demo_t := 0.0
var demo_step := 0
var demo_step_t := 0.0
var demo_menu_t := 0.0
var demo_shots := 0
var demo_last_menu := ""
var demo_memory_used := false


func _ready() -> void:
	rng.randomize()
	story.main = self
	_load_settings()
	_load_best()
	var args := OS.get_cmdline_user_args()
	var di := args.find("--demo")
	if di >= 0:
		demo = true
		if di + 1 < args.size() and not String(args[di + 1]).begins_with("--"):
			demo_dir = args[di + 1]
	var fi := args.find("--floor")
	if fi >= 0 and fi + 1 < args.size():
		floor_num = maxi(1, int(args[fi + 1]))
	var ri := args.find("--race")
	if ri >= 0 and ri + 1 < args.size():
		demo_race = args[ri + 1]
	var si := args.find("--start")
	if si >= 0 and si + 1 < args.size():
		demo_start = args[si + 1]
	if demo:
		settings["ai_mode"] = "local"
		settings["tutorial"] = args.has("--tips")
		demo_night = args.has("--night")
		if args.has("--claude-fake-key"):
			settings["ai_mode"] = "claude"
			settings["api_key"] = "sk-ant-chave-falsa-de-teste"

	_setup_input()

	city = CityScript.new()
	city.main = self
	city.visible = false
	add_child(city)

	world = Node2D.new()
	world.y_sort_enabled = true
	add_child(world)

	camera = Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 8.0
	add_child(camera)
	camera.make_current()

	darkness = DarknessScript.new()
	darkness.main = self
	add_child(darkness)
	darkness.build()

	var hud_layer := CanvasLayer.new()
	hud_layer.layer = 3
	add_child(hud_layer)
	hud = HudScript.new()
	hud.main = self
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(hud)

	var touch_layer := CanvasLayer.new()
	touch_layer.layer = 4
	add_child(touch_layer)
	touch = TouchScript.new()
	touch.main = self
	touch_layer.add_child(touch)
	if DisplayServer.is_touchscreen_available() and (OS.has_feature("web_android") or OS.has_feature("web_ios") or OS.has_feature("mobile")):
		set_touch_mode(true)
	if OS.get_cmdline_user_args().has("--touch"):
		set_touch_mode(true)

	_build_menu_ui()

	ui_layer = CanvasLayer.new()
	ui_layer.layer = 20
	add_child(ui_layer)
	chat = ChatScript.new()
	chat.main = self
	ui_layer.add_child(chat)
	chat.build()
	chat.sent.connect(_on_chat_sent)
	chat.closed.connect(close_chat)
	notebook = NotebookScript.new()
	notebook.main = self
	ui_layer.add_child(notebook)
	notebook.build()
	notebook.closed.connect(close_notebook)

	canvas_mod = CanvasModulate.new()
	canvas_mod.color = Color.WHITE
	add_child(canvas_mod)

	dialogue = DialogueScript.new()
	dialogue.main = self
	add_child(dialogue)
	dialogue.reply_ready.connect(_on_npc_reply)

	player = PlayerScript.new()
	player.main = self
	player.died.connect(_on_player_died)
	player.visible = false
	world.add_child(player)

	if not demo:
		var updater := UpdaterScript.new()
		updater.main = self
		add_child(updater)
		updater.start()

	if demo and demo_start != "full":
		_demo_quick_start()
	elif skip_title:
		skip_title = false
		_open_config()


# ---------------------------------------------------------------- configurações salvas

func _load_settings() -> void:
	diff = W.DIFF_PRESETS[W.DIFF_PRESETS.size() - 1].duplicate()
	diff.erase("name")
	var cfg := ConfigFile.new()
	if cfg.load(CONFIG_PATH) != OK:
		return
	for k in W.DIFF_KEYS:
		diff[k] = float(cfg.get_value("dificuldade", k, diff[k]))
	settings["ai_mode"] = cfg.get_value("ia", "modo", "local")
	settings["model"] = cfg.get_value("ia", "modelo", "claude-opus-5-5")
	settings["remember_key"] = bool(cfg.get_value("ia", "lembrar", false))
	settings["tutorial"] = bool(cfg.get_value("jogo", "tutorial", true))
	settings["api_key"] = cfg.get_value("ia", "chave", "") if settings["remember_key"] else ""


func _save_settings() -> void:
	if demo:
		return
	var cfg := ConfigFile.new()
	for k in W.DIFF_KEYS:
		cfg.set_value("dificuldade", k, diff[k])
	cfg.set_value("ia", "modo", settings["ai_mode"])
	cfg.set_value("ia", "modelo", settings["model"])
	cfg.set_value("ia", "lembrar", settings["remember_key"])
	cfg.set_value("jogo", "tutorial", settings["tutorial"])
	cfg.set_value("ia", "chave", settings["api_key"] if settings["remember_key"] else "")
	cfg.save(CONFIG_PATH)


func difficulty_name() -> String:
	for p in W.DIFF_PRESETS:
		var same := true
		for k in W.DIFF_KEYS:
			if absf(float(p[k]) - float(diff[k])) > 0.01:
				same = false
		if same:
			return p["name"]
	return "Personalizada"


# ---------------------------------------------------------------- entrada

func _setup_input() -> void:
	_add_keys("move_left", [KEY_A, KEY_LEFT])
	_add_keys("move_right", [KEY_D, KEY_RIGHT])
	_add_keys("move_up", [KEY_W, KEY_UP])
	_add_keys("move_down", [KEY_S, KEY_DOWN])
	_add_keys("dodge", [KEY_SPACE, KEY_SHIFT])
	_add_mouse("dodge", MOUSE_BUTTON_RIGHT)
	_add_keys("attack", [KEY_J])
	_add_mouse("attack", MOUSE_BUTTON_LEFT)
	_add_keys("skill_q", [KEY_Q])
	_add_keys("skill_e", [KEY_E])
	_add_keys("memory", [KEY_F])
	_add_keys("interact", [KEY_E])


## Liga/desliga o modo celular. Com toque, o clique "emulado" do dedo não pode
## virar ataque/esquiva (senão mexer no joystick atacaria), então tiramos o mouse dessas ações.
func set_touch_mode(on: bool) -> void:
	if touch_mode == on:
		return
	touch_mode = on
	for action in ["attack", "dodge"]:
		for ev in InputMap.action_get_events(action):
			if ev is InputEventMouseButton:
				InputMap.action_erase_event(action, ev)
	if not on:
		_add_mouse("dodge", MOUSE_BUTTON_RIGHT)
		_add_mouse("attack", MOUSE_BUTTON_LEFT)


func _add_keys(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)


func _add_mouse(action: String, button: MouseButton) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	InputMap.action_add_event(action, ev)


func _input(event: InputEvent) -> void:
	# primeiro toque na tela liga os controles de celular; teclado de verdade desliga
	if event is InputEventScreenTouch and not touch_mode:
		set_touch_mode(true)
	elif touch_mode and event is InputEventKey and event.pressed and not event.echo \
			and event.physical_keycode in [KEY_W, KEY_A, KEY_S, KEY_D] and state == "playing":
		set_touch_mode(false)
	# ESC fecha a conversa mesmo com o campo de texto focado.
	var key := event as InputEventKey
	if state == "chat" and key != null and key.pressed and key.keycode == KEY_ESCAPE:
		close_chat()
		get_viewport().set_input_as_handled()
	elif state == "notebook" and key != null and key.pressed and key.keycode == KEY_ESCAPE:
		close_notebook()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	var mouse := event as InputEventMouseButton
	var key_down := key != null and key.pressed and not key.echo
	var accept := (mouse != null and mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT) \
		or (key_down and (key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER))
	if touch_mode and mouse != null:
		accept = false   # no celular vale o toque (abaixo), não o clique emulado
	var tap := event as InputEventScreenTouch
	if tap != null and tap.pressed:
		accept = true
	var esc := key_down and key.keycode == KEY_ESCAPE

	match state:
		"title":
			if key_down and key.keycode == KEY_H:
				open_guide("title")
			elif accept:
				_open_config()
		"dead":
			if accept and Time.get_ticks_msec() - death_time > 1200:
				skip_title = true
				get_tree().reload_current_scene()
		"menu":
			if esc:
				_menu_go_back()
			elif key_down:
				var idx := int(key.keycode) - int(KEY_1)
				if idx >= 0 and idx < current_options.size():
					_pick_option(idx)
		"playing":
			if esc:
				if mode == "training":
					_training_menu()
				else:
					state = "paused"
			elif key_down and key.keycode == KEY_N and not hunted:
				open_notebook()
			elif key_down and key.keycode == KEY_H:
				open_guide("playing")
			elif event.is_action_pressed("interact") and mode in ["city", "labyrinth"] and (mode == "labyrinth" or not hunted):
				_interact()
		"paused":
			if key_down and key.keycode == KEY_H:
				open_guide("paused")
			elif esc or accept:
				state = "playing"


# ---------------------------------------------------------------- tutorial e guia

const TOUCH_CONTROLS := "Joystick (toque e arraste no lado esquerdo da tela): andar. Você mira para onde anda.\nATQ: atacar (vira sozinho para o inimigo mais perto)\nESQ: esquivar\nQ: habilidade 1  ·  E: habilidade 2 (barra cheia)\nF: Memória do Jogador (só no Labirinto)\n\nNa cidade:\nE: conversar / entrar em prédios\nN (canto de cima): abrir seu caderno (se tiver um)\nII (canto de cima): pausa (no treino: sair)\n? (canto de cima): este guia\nNos menus, toque na opção. Texto longo: arraste para rolar."

## No celular, troca as instruções de teclado pelas de toque.
const TOUCH_WORDS := [
	["Ande com WASD.", "Ande com o joystick (lado esquerdo da tela)."],
	["aperte E e DIGITE", "toque no botão E e DIGITE"],
	["aperte E", "toque no botão E"],
	["Digite o que quiser e aperte ENTER", "Toque no campo, digite o que quiser e toque em Falar"],
	["Aperte ESC para sair do treino.", "Toque no botão II para sair do treino."],
	["Clique para atacar, Espaço para esquivar, Q e E para as habilidades.", "ATQ ataca, ESQ esquiva, Q e E são as habilidades."],
	["ESC fecha a conversa.", "O botão Sair fecha a conversa."],
	["Lute (clique, Q, E)", "Lute (ATQ, Q, E)"],
	["F usa a Memória", "O botão F usa a Memória"],
	["Memória (F)", "Memória (botão F)"],
	["H abre o guia completo", "O botão ? abre o guia completo"],
	["Tecla de pausa (ESC)", "A pausa (botão II)"],
	["A pausa (ESC)", "A pausa (botão II)"],
	["(tecla N)", "(botão N)"],
]


func touch_text(text: String) -> String:
	if not touch_mode:
		return text
	for w in TOUCH_WORDS:
		text = text.replace(w[0], w[1])
	return text


## Mostra uma dica na primeira vez que algo acontece (se o tutorial estiver ligado).
func tip(id: String) -> void:
	if not settings["tutorial"] or tut_seen.has(id):
		return
	tut_seen[id] = true
	tut_queue.append(id)


func _show_tip(id: String) -> void:
	var t: Array = W.TIPS[id]
	var text: String = t[1]
	if text.find("%s") >= 0:
		text = text % _kit_text()
	else:
		text = text.replace("%%", "%")
	open_menu("DICA  ·  " + String(t[0]), touch_text(text), [["Entendi", close_menu], ["Desligar as dicas do tutorial", _tips_off]])


func _kit_text() -> String:
	var rd: Dictionary = player.rd
	return "Q %s (custa %d de %s)  ·  E %s (barra cheia)\n%s" % [rd["q"], int(player.q_cost), rd["resource"], rd["e"], String(rd["desc"]).split("\n")[0]]


func _tips_off() -> void:
	settings["tutorial"] = false
	tut_queue.clear()
	_save_settings()
	close_menu()
	show_message("Dicas desligadas (H abre o guia)")


func open_guide(back: String, page := 0) -> void:
	guide_return = back
	guide_page = clampi(page, 0, W.GUIDE.size() - 1)
	var g: Dictionary = W.GUIDE[guide_page]
	var last := guide_page >= W.GUIDE.size() - 1
	var gtext: String = g["text"]
	if touch_mode and String(g["title"]).ends_with("CONTROLES"):
		gtext = TOUCH_CONTROLS
	open_menu("COMO JOGAR  ·  %d/%d" % [guide_page + 1, W.GUIDE.size()], "%s\n\n%s" % [g["title"], touch_text(gtext)], [
		["Próxima página  »", func(): open_guide(guide_return, guide_page + 1), not last],
		["«  Página anterior", func(): open_guide(guide_return, guide_page - 1), guide_page > 0],
		["Fechar o guia", _close_guide],
	])


func _close_guide() -> void:
	menu_layer.visible = false
	current_options = []
	state = guide_return


# ---------------------------------------------------------------- sensações (no lugar de números)

## Ninguém vê a própria "barra de suspeita": você sente pelos olhares.
func suspicion_feel() -> String:
	if hunted:
		return "Estão te caçando."
	if suspicion < 15.0:
		return "Ninguém parece desconfiar de você."
	if suspicion < 35.0:
		return "Uma ou outra pessoa te olha de canto."
	if suspicion < 60.0:
		return "Você ouve cochichos quando passa."
	if suspicion < 80.0:
		return "As pessoas evitam seu olhar. Alguém parece te seguir."
	return "Você tem certeza de que está sendo vigiado. Os caçadores devem estar perto."


func mastery_feel() -> String:
	var m: float = player.mastery
	if m < 10.0:
		return "Você ainda estranha este corpo e esta arma."
	if m < 25.0:
		return "Seus golpes saem desajeitados, mas melhorando."
	if m < 45.0:
		return "Você já luta de um jeito razoável."
	if m < 50.0:
		return "Seus golpes estão firmes. O treino quase não te ensina mais."
	if m < 70.0:
		return "Você luta como alguém que já sangrou no Labirinto."
	if m < 90.0:
		return "Você luta como um veterano."
	return "A arma parece parte do seu corpo."


func health_feel() -> String:
	var f: float = player.hp / player.max_hp
	if f >= 0.95:
		return "Você está inteiro."
	if f >= 0.7:
		return "Alguns arranhões."
	if f >= 0.4:
		return "Você está machucado."
	if f >= 0.2:
		return "Você está muito ferido."
	return "Você mal se aguenta em pé."


# ---------------------------------------------------------------- relógio e Portal

func day_number() -> int:
	return int(clock / W.DAY_MIN) + 1


func hour() -> float:
	return fmod(clock, W.DAY_MIN) / 60.0


func period_name() -> String:
	var h := hour()
	if h < 5.0:
		return "madrugada"
	if h < 12.0:
		return "manhã"
	if h < 18.0:
		return "tarde"
	return "noite"


func clock_text(t: float) -> String:
	var m := fmod(t, W.DAY_MIN)
	return "%02d:%02d" % [int(m / 60.0), int(fmod(m, 60.0))]


func portal_open() -> bool:
	return clock >= next_open and clock < next_open + W.PORTAL_OPEN


## Frase de uma pessoa da cidade sobre a próxima abertura (o guarda sabe direitinho).
func portal_when_text(exact: bool) -> String:
	if portal_open():
		var left := int(next_open + W.PORTAL_OPEN - clock)
		return "O Portal está aberto agora! Fecha daqui a uns %d minutos." % maxi(1, left) if exact else "O Portal está aberto agora mesmo, os sinos tocaram!"
	var hours := (next_open - clock) / 60.0
	if exact:
		var day_diff := int(next_open / W.DAY_MIN) - int(clock / W.DAY_MIN)
		var when := "hoje" if day_diff == 0 else ("amanhã" if day_diff == 1 else "daqui a %d dias" % day_diff)
		return "O Portal abre de novo %s, às %s. Daqui a umas %d horas." % [when, clock_text(next_open), maxi(1, int(round(hours)))]
	if hours < 2.0:
		return "Acho que o Portal abre logo, logo. Fique de ouvido nos sinos."
	if hours < 10.0:
		return "O Portal? Deve abrir ainda hoje, umas %d horas. O guarda sabe certinho." % int(round(hours))
	return "Faz pouco tempo que o Portal fechou. Pergunte ao guarda dele quando abre de novo."


func _update_clock(delta: float) -> void:
	clock += delta * W.MIN_PER_SEC
	if clock >= next_open + W.PORTAL_OPEN:
		next_open += W.PORTAL_EVERY
		bells = {}
		if mode == "city":
			show_message("Os sinos param: o Portal se fechou")
	elif not bells.has("aviso") and next_open - clock <= 60.0 and next_open - clock > 0.0:
		bells["aviso"] = true
		if mode == "city":
			show_message("Um sino toca uma vez: o Portal abre daqui a uma hora")
	elif not bells.has("abriu") and portal_open():
		bells["abriu"] = true
		if mode == "city":
			show_message("OS SINOS TOCAM: O PORTAL DO LABIRINTO ABRIU!")
			tip("portal")


func _update_daylight() -> void:
	if mode != "city":
		canvas_mod.color = Color.WHITE
		return
	var h := hour()
	# a escuridão de verdade vem da camada de escuridão; aqui é só o tom do céu
	var night := Color(0.85, 0.88, 1.0)
	var dusk := Color(1.0, 0.82, 0.68)
	var col := Color.WHITE
	if h < 5.0 or h >= 20.0:
		col = night
	elif h < 7.0:
		col = night.lerp(dusk, (h - 5.0) / 2.0)
	elif h < 8.0:
		col = dusk.lerp(Color.WHITE, h - 7.0)
	elif h >= 18.0:
		col = Color.WHITE.lerp(dusk, clampf(h - 18.0, 0.0, 1.0)).lerp(night, clampf(h - 19.0, 0.0, 1.0))
	canvas_mod.color = col


## Luzes do lugar: [posição no mundo, raio]. Usadas pela camada de escuridão.
func light_sources() -> Array:
	var out: Array = []
	var t := Time.get_ticks_msec() * 0.001
	if mode == "labyrinth":
		for tp in torches:
			out.append([tp + Vector2(0, -8), 200.0 + sin(t * 9.0 + tp.x) * 7.0])
		for p in get_tree().get_nodes_in_group("portal"):
			out.append([p.global_position, 180.0])
		for k in get_tree().get_nodes_in_group("pickups"):
			out.append([k.global_position, 60.0, false])   # brilho fraco: não ofusca
	elif mode == "city" and city != null:
		for d in city.doors:
			var dp: Vector2 = d["pos"]
			out.append([dp + Vector2(30, -34), 150.0 + sin(t * 7.0 + dp.x) * 5.0])
		if portal_open():
			out.append([city.gate_pos, 280.0])
		for b in W.BUILDINGS:
			if b["id"] == "enclave_barbaro":
				var br: Rect2 = CityScript.building_rect(b)
				out.append([Vector2(br.get_center().x, br.position.y + 96), 170.0 + sin(t * 11.0) * 8.0])
	return out


# ---------------------------------------------------------------- caderno

func open_notebook() -> void:
	if not has_notebook:
		show_message("Você não tem onde anotar. Livros em branco são vendidos na Biblioteca.")
		return
	notebook_back = state
	state = "notebook"
	notebook.open()


func close_notebook() -> void:
	notebook.visible = false
	if state == "notebook":
		state = notebook_back if notebook_back != "notebook" else "playing"


func note(text: String) -> void:
	if not has_notebook:
		return
	if notebook_text != "" and not notebook_text.ends_with("\n"):
		notebook_text += "\n"
	notebook_text += "Dia %d, %s: %s\n" % [day_number(), period_name(), text]


func chat_take_note() -> void:
	if not has_notebook:
		chat.add_note("Você não tem onde anotar. Compre um livro em branco na Biblioteca.", "#aaaaaa")
		return
	if last_npc_line == "":
		chat.add_note("Ainda não há nada para anotar.", "#aaaaaa")
		return
	note("%s disse: \"%s\"" % [W.NPCS[chat_npc]["name"], last_npc_line])
	chat.add_note("(anotado no caderno)", "#c9b58a")


# ---------------------------------------------------------------- grupo

func npc_alive(id: String) -> bool:
	return not dead_npcs.has(id) and npc_secret.get(id, "") != "executado"


func in_party(id: String) -> bool:
	for c in party:
		if c["id"] == id:
			return true
	return false


func add_to_party(id: String) -> bool:
	if in_party(id) or party.size() >= W.PARTY_MAX:
		return false
	var c := {}
	if W.MERCENARIES.has(id):
		var m: Dictionary = W.MERCENARIES[id]
		c = {"id": id, "name": m["name"], "hp": m["hp"], "max_hp": m["hp"], "style": m["style"], "power": m["power"], "race": m["race"], "merc": true}
	else:
		var r: Dictionary = W.RECRUITS[id]
		c = {"id": id, "name": W.NPCS[id]["name"], "hp": r["hp"], "max_hp": r["hp"], "style": r["style"], "power": r["power"], "race": W.NPCS[id]["race"], "merc": false}
	party.append(c)
	if party.size() == 1:
		tip("grupo")
	return true


func leave_party(id: String) -> void:
	party = party.filter(func(c): return c["id"] != id)


func _spawn_companions() -> void:
	for i in party.size():
		var c: Dictionary = party[i]
		if float(c["hp"]) <= 0.0:
			continue
		var a = AllyScript.new()
		a.main = self
		a.owner_player = player
		a.kind = "companion"
		a.comp = c
		a.orbit = TAU * float(i) / maxf(1.0, party.size()) + 0.8
		a.position = player.global_position + Vector2.from_angle(a.orbit) * 60.0
		world.add_child(a)


func on_companion_died(c: Dictionary) -> void:
	party.erase(c)
	if not bool(c.get("merc", false)):
		dead_npcs[c["id"]] = true
	show_message("%s caiu. O Labirinto não devolve os mortos." % c["name"])
	note("%s morreu no Labirinto, no andar %d." % [c["name"], floor_num])


func party_text() -> String:
	if party.is_empty():
		return "Você está sozinho."
	var names := []
	for c in party:
		names.append("%s (%s)" % [c["name"], _comp_health(c)])
	return "Com você: " + ", ".join(names)


func _comp_health(c: Dictionary) -> String:
	var f: float = float(c["hp"]) / float(c["max_hp"])
	if f >= 0.9:
		return "bem"
	if f >= 0.5:
		return "machucado"
	return "muito ferido"


# ---------------------------------------------------------------- fluxo de telas

func _open_config() -> void:
	state = "config"
	_show_screen("config")


func _show_screen(kind: String) -> void:
	if screens != null:
		screens.queue_free()
	screens = ScreensScript.new()
	screens.main = self
	ui_layer.add_child(screens)
	if kind == "config":
		screens.build_config()
	else:
		screens.build_race()
	screens.finished.connect(_on_screen_finished)


func _on_screen_finished(kind: String, value: String) -> void:
	if kind == "config":
		if value == "back":
			screens.queue_free()
			screens = null
			state = "title"
			return
		_save_settings()
		state = "race"
		_show_screen("race")
	elif kind == "race":
		if value == "back":
			_open_config()
			return
		screens.queue_free()
		screens = null
		_new_game(value)
		_start_intro()


func _new_game(race_id: String) -> void:
	player.set_race(race_id)
	player.visible = false
	player.stones = 20
	suspicion = 0.0
	kills = 0
	clock = W.START_CLOCK
	next_open = W.FIRST_OPEN
	bells = {}
	has_notebook = false
	notebook_text = ""
	party = []
	dead_npcs = {}
	story = StoryScript.new()
	story.main = self
	_assign_secrets()


func _assign_secrets() -> void:
	npc_secret = {}
	npc_memory = {}
	for id in W.NPCS:
		npc_secret[id] = W.NPCS[id]["fixed"]
	var pool: Array = W.SECRET_POOL.duplicate()
	pool.shuffle()
	var hunters := 1 + (1 if diff["suspicion"] >= 1.7 else 0) + (1 if diff["suspicion"] >= 2.5 else 0)
	for i in 2:
		npc_secret[pool.pop_back()] = "espirito"
	for i in hunters:
		npc_secret[pool.pop_back()] = "cacador"


# ---------------------------------------------------------------- despertar (adivinhar o próprio nome)

func _awaken() -> Dictionary:
	return W.AWAKEN[player.base_race()]


func _start_intro() -> void:
	mode = "intro"
	_gen_names()
	intro_actions = 0
	intro_clues = []
	intro_used = {}
	intro_wrong = 0
	var a := _awaken()
	open_menu("DESPERTAR",
		"Sua última lembrança: a tela do computador às três da manhã, o chefe final de \"Abismo Eterno\"... e então, escuridão.\n\nVocê acorda em %s.\n%s\n\nVocê está DENTRO do jogo. Neste mundo, quem vem de fora é chamado de espírito maligno e acaba na guilhotina. Ninguém pode perceber que o dono deste corpo não está mais aqui." % [a["place"], a["body"]],
		[["Respirar fundo e se levantar", _intro_page2]])


func _intro_page2() -> void:
	var a := _awaken()
	open_menu("O PRIMEIRO PROBLEMA",
		"Você não sabe o próprio nome.\n\nLogo alguém vai te chamar, e um espírito maligno que não sabe o próprio nome é descoberto na hora. Investigue sem levantar suspeitas: você tem tempo para 3 ações antes que %s chegue.\n\n%s" % [a["elder"], a["taboo"]],
		[["Investigar", _intro_menu]])


func _gen_names() -> void:
	var base: String = player.base_race()
	var pool: Array = W.NAMES[base].duplicate()
	pool.shuffle()
	var t: String = pool[0]
	var fams: Array = W.FAMILIES[base].duplicate()
	fams.shuffle()
	intro_fam = fams[0]
	var other_fam: String = fams[1]
	var used := [t]
	var a := _find_name(pool, used, func(n): return n[0] == t[0] and n.length() != t.length() and n[1] != t[1])
	if a == "":
		a = t[0] + _other_vowel(t[1]) + t.substr(2) + "n"
	used.append(a)
	var b := _find_name(pool, used, func(n): return n[0] != t[0] and n.length() == t.length() and n[n.length() - 1] == t[t.length() - 1] and n[1] != t[1])
	if b == "":
		b = _other_cons(t[0]) + _other_vowel(t[1]) + t.substr(2)
	used.append(b)
	var c := t[0] + _other_vowel(t[1]) + t.substr(2)
	if used.has(c):
		c = t[0] + _other_vowel(_other_vowel(t[1])) + t.substr(2)
	used.append(c)
	var d := _find_name(pool, used, func(n): return n[0] != t[0])
	if d == "":
		d = "Ulric"
	intro_candidates = [
		{"first": t, "full": _full_name(t, intro_fam), "right": true},
		{"first": a, "full": _full_name(a, intro_fam), "right": false},
		{"first": b, "full": _full_name(b, intro_fam), "right": false},
		{"first": c, "full": _full_name(c, other_fam), "right": false},
		{"first": d, "full": _full_name(d, other_fam), "right": false},
	]
	intro_candidates.shuffle()
	char_first = t
	char_name = _full_name(t, intro_fam)
	name_known = false


func _find_name(pool: Array, used: Array, cond: Callable) -> String:
	for n in pool:
		if not used.has(n) and cond.call(n):
			return n
	return ""


func _other_vowel(ch: String) -> String:
	var vs := ["a", "e", "i", "o", "u", "y"]
	var i := vs.find(ch.to_lower())
	return vs[(i + 2) % vs.size()] if i >= 0 else "a"


func _other_cons(ch: String) -> String:
	var cs := ["B", "D", "G", "K", "M", "R", "S", "T", "V"]
	var i := cs.find(ch.to_upper())
	return cs[(i + 3) % cs.size()]


func _full_name(first: String, fam: String) -> String:
	match player.base_race():
		"barbaro":
			return "%s, %s" % [first, fam]
	return "%s %s" % [first, fam]


func _clue_text(key: String) -> String:
	var a := _awaken()
	var s: String = a[key]
	return s.format({"c": char_first[0], "c2": char_first[1], "n": char_first.length(),
		"last": char_first[char_first.length() - 1], "fam": intro_fam, "elder": a["elder"]})


func _intro_menu() -> void:
	var a := _awaken()
	var text := "Ações restantes antes de %s chegar: %d\n%s\n" % [a["elder"], 3 - intro_actions, suspicion_feel()]
	if intro_clues.is_empty():
		text += "\nVocê ainda não descobriu nada."
	else:
		text += "\nO que você descobriu:"
		for c in intro_clues:
			text += "\n• " + c
	var opts := [
		[a["belongings"], _intro_clue.bind("belongings"), not intro_used.has("belongings")],
		[a["body_act"], _intro_clue.bind("body_act"), not intro_used.has("body_act")],
		[a["listen"], _intro_clue.bind("listen"), not intro_used.has("listen")],
		[a["ask"] + "  (um pouco arriscado)", _intro_clue.bind("ask"), not intro_used.has("ask")],
		[a["direct"] + "  (muito suspeito!)", _intro_direct],
		["Já sei meu nome: responder", _intro_guess_menu],
	]
	open_menu("QUEM SOU EU?", text, opts)


func _intro_clue(key: String) -> void:
	intro_used[key] = true
	intro_actions += 1
	var keys := {"belongings": "belongings_clue", "body_act": "body_clue", "listen": "listen_clue", "ask": "ask_clue"}
	intro_clues.append(_clue_text(keys[key]))
	if key == "ask":
		add_suspicion(5.0, "")
	if intro_actions >= 3:
		var a := _awaken()
		open_menu("ALGUÉM SE APROXIMA",
			"%s\n\n%s se aproxima e olha bem nos seus olhos.\n\n— Acordou, finalmente. Vamos, diga seu nome completo. Quero ver se a pancada não te deixou tonto." % [intro_clues[intro_clues.size() - 1], a["elder"].capitalize()],
			[["Responder", _intro_guess_menu]])
	else:
		_intro_menu()


func _intro_direct() -> void:
	add_suspicion(35.0, "")
	_intro_success("— Que pergunta é essa?! Seu nome é %s! Você está muito estranho..." % char_name, true)


func _intro_guess_menu() -> void:
	var a := _awaken()
	var opts := []
	for c in intro_candidates:
		opts.append([c["full"], _intro_guess.bind(c)])
	var text := "%s espera sua resposta.\n" % a["elder"].capitalize()
	if not intro_clues.is_empty():
		text += "\nPistas:"
		for c in intro_clues:
			text += "\n• " + c
	# ainda dá para voltar e investigar, se o chefe não chegou
	if intro_actions < 3:
		opts.append(["Voltar e investigar mais", _intro_menu])
	open_menu("DIGA SEU NOME", text, opts)


func _intro_guess(c: Dictionary) -> void:
	var a := _awaken()
	if c["right"]:
		_intro_success("— Isso mesmo, %s. Por um momento achei que você tinha virado outra pessoa." % char_name, false)
		return
	intro_wrong += 1
	intro_candidates.erase(c)
	add_suspicion(20.0, "")
	if intro_wrong >= 3:
		add_suspicion(15.0, "")
		_intro_success("— CHEGA. Você é %s! Bateu a cabeça? Vou ficar de olho em você..." % char_name, true)
		return
	open_menu("ERRADO",
		"— \"%s\"? Que nome é esse? Você está brincando comigo?\n\n%s franze a testa. Você ri e disfarça: \"Brincadeira, brincadeira...\"\n\n%s" % [c["first"], a["elder"].capitalize(), suspicion_feel()],
		[["Tentar de novo", _intro_guess_menu]])


func _intro_success(line: String, bad: bool) -> void:
	name_known = true
	suspicion = minf(suspicion, 90.0)
	var text := line + "\n\nVocê é %s.\n" % char_name
	if bad:
		text += "\nVocê sobreviveu, mas as pessoas próximas já te olham torto. Comporte-se como um verdadeiro %s." % player.rd["name"].to_lower()
	else:
		text += "\nNinguém percebeu nada. Agora você precisa agir como o dono deste corpo agia."
	text += "\n\nNa bolsa do dono deste corpo há 20 pedras mágicas. Não há mapa nem ninguém para te explicar nada: pergunte às pessoas (sem parecer estranho) e procure livros. Cuidado: alguns são caçadores disfarçados... e outros talvez sejam espíritos malignos como você."
	open_menu("VOCÊ É %s" % char_first.to_upper(), text, [["Ir para a cidade de Velgard", _enter_city_start]])


# ---------------------------------------------------------------- mundo: limpeza e montagem

func _clear_world() -> void:
	for c in world.get_children():
		if c != player:
			c.queue_free()
	for c in get_children():
		if c is StaticBody2D:
			c.queue_free()
	pillars.clear()
	maze = null
	boss = null
	chest = null
	interact_target = null


func _set_camera_limits(r: Rect2) -> void:
	camera.limit_left = int(r.position.x)
	camera.limit_top = int(r.position.y)
	camera.limit_right = int(r.end.x)
	camera.limit_bottom = int(r.end.y)


func _place_player(pos: Vector2) -> void:
	player.global_position = pos
	player.velocity = Vector2.ZERO
	player.visible = true
	camera.global_position = pos
	camera.reset_smoothing()


func _enter_city_start() -> void:
	var br: String = player.base_race()
	var start: String = "hospedaria" if br == "humano" else "enclave_" + br
	var pos := Vector2(1350, 1200)
	for b in W.BUILDINGS:
		if b["id"] == start:
			pos = CityScript.door_point(b) + Vector2(0, 30)
	_enter_city(pos)
	show_message("VELGARD")


func _enter_city(pos := Vector2.ZERO) -> void:
	close_menu()
	_clear_world()
	mode = "city"
	city_flags = {}
	city.visible = true
	city.build()
	arena = Rect2(Vector2.ZERO, city.size)
	_set_camera_limits(arena.grow(city.GREAT_WALL))
	if pos == Vector2.ZERO:
		pos = city.gate_pos + Vector2(0, 130)
	_place_player(pos)
	for id in W.NPCS:
		if not npc_alive(id):
			continue
		var info: Dictionary = W.NPCS[id]
		var n = NpcScript.new()
		n.main = self
		n.npc_id = id
		n.position = CityScript.cell_origin(info["cell"]) + info["pos"]
		world.add_child(n)
	queue_redraw()
	state = "playing"
	tip("cidade")
	if pending_hunt:
		pending_hunt = false
		_trigger_hunt()


func _enter_labyrinth() -> void:
	close_menu()
	mode = "labyrinth"
	city.visible = false
	_build_floor()
	state = "playing"
	show_message("FENDA - ANDAR %d" % floor_num if is_boss_floor() else "ANDAR %d" % floor_num)
	tip("labirinto")
	if pending_hunt:
		pending_hunt = false
		_trigger_hunt()


func _enter_training() -> void:
	close_menu()
	_clear_world()
	mode = "training"
	city.visible = false
	arena = Rect2(WALL, WALL, TRAIN_W - WALL * 2.0, TRAIN_H - WALL * 2.0)
	_make_room_walls(TRAIN_W, TRAIN_H)
	_set_camera_limits(Rect2(0, 0, TRAIN_W, TRAIN_H))
	_place_player(Vector2(TRAIN_W, TRAIN_H) / 2.0)
	floor_seed = 99
	story.reset_rune()
	train_timer = 1.0
	queue_redraw()
	state = "playing"
	show_message("COMBATE SIMULADO")
	tip("treino")


func _leave_training() -> void:
	player.hp = player.max_hp
	var pos := Vector2.ZERO
	for b in W.BUILDINGS:
		if b["id"] == "treino":
			pos = CityScript.door_point(b) + Vector2(0, 30)
	_enter_city(pos)


func _training_menu() -> void:
	open_menu("CAMPO DE TREINO",
		"%s\n\nFenrik: \"O combate simulado te leva até a metade do caminho. O resto, só sangrando dentro do Portal!\"" % mastery_feel(),
		[["Continuar treinando", close_menu], ["Sair do treino", _leave_training]])


func _make_room_walls(w: float, h: float) -> void:
	_make_wall(Rect2(0, 0, w, WALL))
	_make_wall(Rect2(0, h - WALL, w, WALL))
	_make_wall(Rect2(0, 0, WALL, h))
	_make_wall(Rect2(w - WALL, 0, WALL, h))


func is_boss_floor() -> bool:
	return floor_num % BOSS_EVERY == 0 or floor_num == StoryScript.FINAL_FLOOR


func _build_floor() -> void:
	_clear_world()
	floor_seed = rng.randi()
	var full := MazeScript.size() + Vector2(WALL, WALL) * 2.0
	arena = Rect2(Vector2(WALL, WALL), MazeScript.size())
	_make_room_walls(full.x, full.y)
	_set_camera_limits(Rect2(Vector2.ZERO, full))

	maze = MazeScript.new()
	maze.build(rng, arena.position)
	for r in maze.walls:
		pillars.append(r)
		_make_wall(r)
	maze.place_traps(floor_num)

	# poucas tochas: o resto é escuro
	torches.clear()
	if floor_num == 1:
		# primeiro andar: tochas só no centro
		var c := arena.get_center()
		for off in [Vector2(-150, -150), Vector2(150, -150), Vector2(-150, 150), Vector2(150, 150), Vector2(0, -230), Vector2(0, 230)]:
			torches.append(c + off)
	else:
		for p in pillars:
			if p.size.x > p.size.y and rng.randf() < 0.3:
				torches.append(Vector2(p.get_center().x, p.end.y + 4))
		var tx := 200.0
		while tx < full.x - 100.0:
			torches.append(Vector2(tx, WALL - 6))
			tx += 480.0

	_place_player(maze.center(maze.start))
	_spawn_companions()
	story.spawn_explorers()
	player.new_floor()
	memory_charges = 1 + memory_bonus
	memory_bonus = 0
	floor_cleared = false
	waves_total = 1 if is_boss_floor() else 2 + int(floor_num / 3.0)
	waves_spawned = 0
	wave_timer = 1.5
	queue_redraw()


func _make_wall(r: Rect2) -> void:
	var sb := StaticBody2D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = r.size
	cs.shape = shape
	sb.add_child(cs)
	sb.position = r.get_center()
	add_child(sb)


func is_walkable(pos: Vector2) -> bool:
	if mode == "city":
		return city.is_walkable(pos)
	if not arena.has_point(pos):
		return false
	for r in pillars:
		if r.has_point(pos):
			return false
	return true


## Dá para ir reto de `a` até `b` (sem parede no meio) com um corpo de raio `r`?
func line_clear(a: Vector2, b: Vector2, r: float = 0.0) -> bool:
	var space := get_world_2d().direct_space_state
	var side := (b - a).normalized().orthogonal() * r
	for off in ([Vector2.ZERO] if r <= 0.0 else [side, -side]):
		if not space.intersect_ray(PhysicsRayQueryParameters2D.create(a + off, b + off, 1)).is_empty():
			return false
	return true


func restart() -> void:
	get_tree().reload_current_scene()


# ---------------------------------------------------------------- quadro a quadro

func _process(delta: float) -> void:
	if is_instance_valid(player) and player.visible:
		camera.global_position = player.global_position
	shake_amt = move_toward(shake_amt, 0.0, 30.0 * delta)
	camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake_amt
	message_t -= delta
	# o tempo da cidade só corre fora do Labirinto (e não durante menus)
	if mode in ["city", "training"] and state in ["playing", "chat", "notebook"]:
		_update_clock(delta)
	_update_daylight()
	if mode == "labyrinth":
		queue_redraw()   # as chamas das tochas tremulam
	if state == "playing" and not tut_queue.is_empty():
		_show_tip(tut_queue.pop_front())
	if state == "playing":
		match mode:
			"labyrinth":
				_update_floor(delta)
			"training":
				_update_training(delta)
			"city":
				_update_city()
	if demo:
		_update_demo(delta)
	hud.queue_redraw()


func _update_floor(delta: float) -> void:
	maze.update_traps(delta, self)
	interact_target = null
	for x in get_tree().get_nodes_in_group("explorers"):
		if not x.is_queued_for_deletion() and x.global_position.distance_to(player.global_position) < 70.0:
			interact_target = x
	var alive := get_tree().get_nodes_in_group("enemies").size()
	if waves_spawned < waves_total:
		wave_timer -= delta
		if wave_timer <= 0.0 or (waves_spawned > 0 and alive <= 1):
			_spawn_wave()
	elif alive == 0 and not floor_cleared:
		floor_cleared = true
		story.add_reputation(3)
		if hunted:
			hunted = false
			suspicion = 60.0
			show_message("Você sobreviveu aos caçadores... por enquanto")
		_spawn_portal()


func _update_training(delta: float) -> void:
	var alive := get_tree().get_nodes_in_group("enemies").size()
	train_timer -= delta
	if alive < 4 and train_timer <= 0.0:
		train_timer = 1.2
		var kinds := ["rastejante", "rastejante", "arqueiro", "brutamontes"]
		var lvl := 1 + int(player.mastery / 12.0)
		var e = spawn_enemy(kinds[rng.randi() % kinds.size()], _random_spawn_pos(30.0), lvl)
		if e != null:
			e.dmg *= 0.5
	story.update_rune(delta)
	queue_redraw()


func _update_city() -> void:
	var d: Dictionary = city.district_at(player.global_position)
	district_name = d["name"]
	if hunted:
		interact_target = null
		if get_tree().get_nodes_in_group("enemies").is_empty():
			hunted = false
			suspicion = 60.0
			show_message("Você despistou os caçadores... por enquanto")
		return
	var best = null
	var best_d := 70.0
	for n in get_tree().get_nodes_in_group("npcs"):
		var dd: float = n.global_position.distance_to(player.global_position)
		if dd < best_d:
			best_d = dd
			best = n
	if best == null:
		for door in city.doors:
			var dd: float = door["pos"].distance_to(player.global_position)
			if dd < 60.0 and dd < best_d:
				best_d = dd
				best = door
		if player.global_position.distance_to(city.gate_pos) < 110.0:
			best = {"gate": true}
	interact_target = best


func interact_label() -> String:
	if interact_target == null or mode != "city":
		return ""
	if interact_target is Dictionary:
		if interact_target.has("gate"):
			return "[E] Portal do Labirinto"
		return "[E] Entrar: " + String(interact_target["building"]["name"])
	return ""


func _interact() -> void:
	if interact_target == null or not is_instance_valid(interact_target) and not interact_target is Dictionary:
		return
	if mode == "labyrinth":
		story.talk(interact_target)
		return
	if interact_target is Dictionary:
		if interact_target.has("gate"):
			_building_action("gate")
		else:
			_building_action(interact_target["building"]["action"])
	elif is_instance_valid(interact_target):
		open_chat(interact_target.npc_id)


# ---------------------------------------------------------------- inimigos, ondas, itens

func _spawn_wave() -> void:
	waves_spawned += 1
	wave_timer = 22.0
	if is_boss_floor():
		boss = spawn_enemy("guardiao", _random_spawn_pos(60.0))
		for i in int(4 * diff["enemy_count"]):
			spawn_enemy("rastejante", _random_spawn_pos(20.0))
		show_message("FENDA! O Guardião desperta")
		tip("guardiao")
		return
	var n := int((4 + floor_num * 2 + waves_spawned) * diff["enemy_count"])
	for i in n:
		spawn_enemy(_pick_kind(), _random_spawn_pos(30.0))
	if waves_spawned > 1:
		show_message("Onda %d de %d" % [waves_spawned, waves_total])


func _pick_kind() -> String:
	var w := {
		"rastejante": 6.0,
		"arqueiro": 0.0 if floor_num < 2 else 2.0 + floor_num * 0.3,
		"brutamontes": 0.0 if floor_num < 2 else 1.0 + floor_num * 0.3,
	}
	var total := 0.0
	for k in w:
		total += w[k]
	var r := rng.randf() * total
	for k in w:
		r -= w[k]
		if r <= 0.0:
			return k
	return "rastejante"


func spawn_enemy(kind: String, pos: Vector2, lvl := -1) -> Node:
	if kind != "guardiao" and kind != "cacador" and get_tree().get_nodes_in_group("enemies").size() >= MAX_ENEMIES:
		return null
	var e = EnemyScript.new()
	e.main = self
	e.player = player
	e.setup(kind, floor_num if lvl < 0 else lvl)
	e.max_hp *= diff["enemy_hp"]
	e.hp = e.max_hp
	e.dmg *= diff["enemy_dmg"]
	e.position = Vector2(clampf(pos.x, arena.position.x + 30, arena.end.x - 30), clampf(pos.y, arena.position.y + 30, arena.end.y - 30))
	world.add_child(e)
	return e


func _random_spawn_pos(margin: float) -> Vector2:
	for i in 120:
		var p := Vector2(rng.randf_range(arena.position.x + 50, arena.end.x - 50), rng.randf_range(arena.position.y + 50, arena.end.y - 50))
		if maze != null:
			p = maze.random_point(50.0 if margin < 40.0 else 10.0)
		var dist := p.distance_to(player.global_position)
		if dist < 380.0 or (mode == "city" and dist > 700.0):
			continue
		if not is_walkable(p):
			continue
		var bad := false
		for r in pillars:
			if r.grow(margin + 10.0).has_point(p):
				bad = true
		if maze != null and dist > 1100.0 and i < 60:
			bad = true    # perto o bastante para chegar em você
		if mode == "city":
			for r in city.solids:
				if r.grow(margin + 10.0).has_point(p):
					bad = true
		if not bad:
			return p
	return player.global_position + Vector2(300, 0)


func spawn_projectile(pos: Vector2, vel: Vector2, dmg: float) -> void:
	var p = ProjectileScript.new()
	p.main = self
	p.vel = vel
	p.dmg = dmg
	p.position = pos
	world.add_child(p)


func _spawn_pickup(pos: Vector2, kind: String, value: int, essence_id := "") -> Node:
	var pk = PickupScript.new()
	pk.main = self
	pk.kind = kind
	pk.value = value
	pk.essence_id = essence_id
	pk.position = pos
	world.add_child(pk)
	return pk


func _spawn_portal() -> void:
	var portal = PortalScript.new()
	portal.main = self
	portal.position = maze.exit_point()
	world.add_child(portal)
	for p in get_tree().get_nodes_in_group("pickups"):
		if p.kind != "essence":
			p.force_magnet = true
	show_message("Andar limpo! Um portal se abriu num canto do Labirinto")


func on_enemy_killed(e: Node) -> void:
	player.on_kill()
	if mode == "training":
		return
	kills += 1
	var d: Dictionary = Data.ENEMIES[e.kind]
	player.gain_soul(d["soul"])
	var sr: Vector2i = d["stones"]
	var stones := int(rng.randi_range(sr.x, sr.y) * diff["drops"])
	if stones > 0:
		var pieces := 1 if stones < 6 else 5
		for i in pieces:
			_spawn_pickup(e.global_position, "stone", int(ceil(stones / float(pieces))))
	if rng.randf() < 0.06:
		_spawn_pickup(e.global_position, "heal", 15)
	var chance: float = d["essence_chance"] * diff["drops"] * (5.0 if demo else 1.0)
	if rng.randf() < chance and mode == "labyrinth":
		_spawn_pickup(e.global_position, "essence", 0, e.kind)
		float_text(e.global_position + Vector2(0, -40), "ESSÊNCIA!", Data.ESSENCES[e.kind]["color"], 26)
	shake(3.0)
	if e == boss:
		boss = null
		_spawn_pickup(e.global_position, "heal", 40)
		show_message("Guardião derrotado!")
		story.add_reputation(12)
		add_suspicion(10.0, "feito extraordinário")
		_offer_growth()


# ---------------------------------------------------------------- menus

func _build_menu_ui() -> void:
	menu_layer = CanvasLayer.new()
	menu_layer.layer = 10
	add_child(menu_layer)
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.65)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_layer.add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_layer.add_child(center)

	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.07, 0.11, 0.97)
	sb.border_color = Color(0.85, 0.65, 0.3)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size = Vector2(700, 0)
	center.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)

	menu_title = Label.new()
	menu_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_title.add_theme_font_size_override("font_size", 28)
	menu_title.add_theme_color_override("font_color", Color(1, 0.82, 0.4))
	v.add_child(menu_title)

	# o texto rola quando não cabe na tela (roda do mouse ou arrastando a barra);
	# as opções ficam sempre à vista logo abaixo (e rolam também se forem muitas)
	menu_scroll = ScrollContainer.new()
	menu_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	menu_scroll.custom_minimum_size = Vector2(656, 0)
	v.add_child(menu_scroll)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 12)
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_scroll.add_child(inner)
	menu_inner = inner

	menu_text = Label.new()
	menu_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_text.custom_minimum_size = Vector2(640, 0)
	menu_text.add_theme_font_size_override("font_size", 16)
	inner.add_child(menu_text)

	menu_btn_scroll = ScrollContainer.new()
	menu_btn_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(menu_btn_scroll)
	menu_buttons = VBoxContainer.new()
	menu_buttons.add_theme_constant_override("separation", 6)
	menu_buttons.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_btn_scroll.add_child(menu_buttons)

	# botão Voltar fixo embaixo (fora da rolagem), quando o menu tem um
	menu_back = Button.new()
	menu_back.custom_minimum_size = Vector2(0, 38)
	menu_back.add_theme_font_size_override("font_size", 16)
	menu_back.pressed.connect(_menu_go_back)
	_style_button(menu_back)
	v.add_child(menu_back)
	menu_layer.visible = false


const MENU_MAX_H := 520.0
const BACK_WORDS := ["Voltar", "Sair", "Fechar", "Pensar melhor", "«"]


## Ajusta a altura da área com rolagem: cresce com o conteúdo até o limite da tela.
func _fit_menu() -> void:
	var budget: float = MENU_MAX_H if menu_back.visible else MENU_MAX_H + 50.0
	var th: float = menu_inner.get_combined_minimum_size().y
	var bh: float = menu_buttons.get_combined_minimum_size().y
	if menu_buttons.get_child_count() == 0:
		bh = 0.0
	# as opções ganham o que sobra do texto, mas nunca menos que ~metade da área
	var bh_fit: float = minf(bh, maxf(budget - th, budget * 0.5))
	menu_btn_scroll.custom_minimum_size.y = bh_fit
	menu_btn_scroll.visible = bh > 0.0
	menu_scroll.custom_minimum_size.y = minf(th, budget - bh_fit)
	menu_scroll.scroll_vertical = 0
	menu_btn_scroll.scroll_vertical = 0


func _is_back_option(o: Array) -> bool:
	var t := String(o[0])
	for w in BACK_WORDS:
		if t.begins_with(w):
			return true
	return false


func _menu_go_back() -> void:
	if menu_back_index >= 0:
		_pick_option(menu_back_index)


## options: lista de [texto, Callable, habilitado(opcional)]
func open_menu(title: String, text: String, options: Array) -> void:
	state = "menu"
	menu_title.text = title
	menu_text.text = text
	for c in menu_buttons.get_children():
		menu_buttons.remove_child(c)   # sai já, para não contar na altura do menu novo
		c.queue_free()
	current_options = options
	# a última opção de "voltar/sair" vira o botão fixo Voltar (também no ESC)
	menu_back_index = -1
	for i in range(options.size() - 1, -1, -1):
		if _is_back_option(options[i]):
			menu_back_index = i
			break
	for i in options.size():
		if i == menu_back_index:
			continue
		var o: Array = options[i]
		var b := Button.new()
		b.text = "%d.  %s" % [i + 1, o[0]]
		var compact := options.size() > 6
		b.custom_minimum_size = Vector2(0, 30 if compact else 40)
		b.add_theme_font_size_override("font_size", 15 if compact else 16)
		b.disabled = o.size() > 2 and not o[2]
		b.pressed.connect(_pick_option.bind(i))
		_style_button(b)
		menu_buttons.add_child(b)
	menu_back.visible = menu_back_index >= 0
	if menu_back.visible:
		var bt := String(options[menu_back_index][0])
		menu_back.text = "%d.  %s   (ESC)" % [menu_back_index + 1, bt if bt.begins_with("«") else "«  " + bt]
	menu_layer.visible = true
	_fit_menu()
	_fit_menu.call_deferred()


func _style_button(b: Button) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.16, 0.12, 0.17)
	normal.border_color = Color(0.5, 0.4, 0.3)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(6)
	normal.set_content_margin_all(4)
	var hover := normal.duplicate()
	hover.bg_color = Color(0.3, 0.18, 0.2)
	hover.border_color = Color(1, 0.8, 0.4)
	var disabled := normal.duplicate()
	disabled.bg_color = Color(0.1, 0.09, 0.1)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	b.add_theme_stylebox_override("focus", hover)
	b.add_theme_stylebox_override("disabled", disabled)


func _pick_option(i: int) -> void:
	if state != "menu" or i >= current_options.size():
		return
	var o: Array = current_options[i]
	if o.size() > 2 and not o[2]:
		return
	var cb: Callable = o[1]
	cb.call()


func close_menu() -> void:
	menu_layer.visible = false
	current_options = []
	state = "playing"


func offer_essence(pk: Node) -> void:
	if state != "playing":
		return
	var id: String = pk.essence_id
	var e: Dictionary = Data.ESSENCES[id]
	var slots: int = player.essence_slots()
	var used: int = player.essences.size()
	var room := "Seu corpo ainda aguenta mais uma essência." if used < slots else "Seu corpo não aguenta mais nenhuma."
	var text := "%s  (Rank %d)\n\n%s\n\n%s" % [e["name"], e["rank"], e["desc"], room]
	var can := true
	if not player.can_absorb():
		text = "%s  (Rank %d)\n\nVocê sente a essência chamar, mas a %s do seu corpo a rejeita.\n%s não podem absorver essências." % [e["name"], e["rank"], "magia" if player.race == "humano_mago" else "fé", player.rd["name"]]
		can = false
	elif player.essences.has(id):
		text += "\n\nVocê já absorveu esta essência."
		can = false
	elif used >= slots:
		text += "\n\nSua alma precisa ficar mais forte, ou você precisa apagar\numa essência na Capela do Esquecimento."
		can = false
	if settings["tutorial"] and not tut_seen.has("essencia"):
		tut_seen["essencia"] = true
		text += "\n\n(DICA: essências dão força e poderes. O corpo aguenta poucas no começo, e mais conforme sua alma fica forte. Essências raras chamam atenção na cidade.)"
	open_menu("ESSÊNCIA ENCONTRADA", text, [
		["Absorver", _absorb.bind(pk), can],
		["Deixar no chão (some em alguns segundos)", close_menu],
	])


func _absorb(pk: Node) -> void:
	var id: String = pk.essence_id
	player.essences.append(id)
	player.recalc()
	ring_fx(player.global_position, 120.0, Data.ESSENCES[id]["color"])
	pk.queue_free()
	close_menu()
	show_message("Absorveu: %s" % Data.ESSENCES[id]["name"])
	if int(Data.ESSENCES[id]["rank"]) <= 6:
		add_suspicion(8.0, "essência rara")


func _offer_growth() -> void:
	var info: Dictionary = player.growth_info()
	if player.growth.size() >= int(info["max"]):
		return
	var pool: Array = info["options"].keys().filter(func(k): return not player.growth.has(k))
	if pool.is_empty():
		return
	pool.shuffle()
	var opts := []
	var text: String = info["intro"] + "\n"
	for i in mini(3, pool.size()):
		var id: String = pool[i]
		var m: Dictionary = info["options"][id]
		text += "\n%s: %s" % [m["name"], m["desc"]]
		opts.append([m["name"], _take_growth.bind(id)])
	text += "\n\n(%d de %d)" % [player.growth.size() + 1, int(info["max"])]
	open_menu(info["title"], text, opts)


func _take_growth(id: String) -> void:
	player.growth.append(id)
	player.recalc()
	ring_fx(player.global_position, 140.0, Color(0.3, 0.6, 1.0))
	close_menu()
	show_message("Novo poder: %s" % player.growth_info()["options"][id]["name"])


# ---------------------------------------------------------------- acampamento no Labirinto

func enter_portal() -> void:
	if state != "playing" or not floor_cleared:
		return
	for p in get_tree().get_nodes_in_group("pickups"):
		if p.kind == "stone":
			player.stones += p.value
		elif p.kind == "heal":
			player.heal(p.value, false)
		p.queue_free()
	if floor_num >= StoryScript.FINAL_FLOOR:
		story.ending("labirinto")
		return
	_start_camp_sequence()


func _open_camp() -> void:
	var p = player
	var potion_cost := 30 + floor_num * 8
	var text := "Você atravessou o portal e montou acampamento.\n\n%s   Pedras mágicas: %d\n%s" % [health_feel(), p.stones, party_text()]
	text += "\n%s\n%s" % [mastery_feel(), suspicion_feel()]
	if pending_hunt:
		text += "\n\nOS CAÇADORES SABEM QUEM VOCÊ É. Eles virão atrás de você, aqui ou na cidade."
	var opts := [
		["Poção de vida (preço do acampamento) - %d pedras" % potion_cost, _camp_potion.bind(potion_cost), p.stones >= potion_cost and p.hp < p.max_hp],
		["Descer para o andar %d" % (floor_num + 1), _descend],
		["Voltar para Velgard pelo portal de retorno", _return_to_city],
	]
	if settings["tutorial"] and not tut_seen.has("acampamento"):
		tut_seen["acampamento"] = true
		text += "\n\n(DICA: descer mais dá mais recompensa, mas a vida não se recupera sozinha. Ao voltar, você chega a Velgard na mesma hora em que entrou e o Portal se fecha atrás de você: a próxima descida só na próxima abertura.)"
	open_menu("ACAMPAMENTO", text, opts)


func _camp_potion(cost: int) -> void:
	player.stones -= cost
	player.hp = player.max_hp
	_open_camp()


func _descend() -> void:
	floor_num += 1
	if floor_num > best_floor:
		best_floor = floor_num
		_save_best()
	_enter_labyrinth()
	add_suspicion(3.0)


func _return_to_city() -> void:
	floor_num += 1
	if floor_num > best_floor:
		best_floor = floor_num
		_save_best()
	hunted = false
	# o tempo da cidade não passou: mesma hora em que você entrou; o Portal se fecha atrás de você
	clock = entry_clock
	if clock >= next_open:
		next_open += W.PORTAL_EVERY
		bells = {}
	var mercs := party.filter(func(c): return bool(c.get("merc", false)))
	for c in party:
		c["hp"] = c["max_hp"]
	for c in mercs:
		party.erase(c)
	_enter_city()
	show_message("De volta a Velgard. O sol está onde estava quando você entrou.")
	if not mercs.is_empty():
		note("Os mercenários receberam e foram embora.")


func _start_camp_sequence() -> void:
	camps += 1
	camp_events = []
	for c in party:
		c["hp"] = minf(float(c["max_hp"]), float(c["hp"]) + float(c["max_hp"]) * 0.25)
	if suspicion >= 30.0 and (suspicion >= 80.0 or rng.randf() < suspicion / 100.0):
		camp_events.append("interrogatorio")
	elif camps >= 2 and rng.randf() < 0.3:
		camp_events.append("mascarados")
	if demo and camps == 1:
		camp_events = ["interrogatorio", "mascarados"]
	_next_camp_event()


func _next_camp_event() -> void:
	if camp_events.is_empty():
		_open_camp()
		return
	var ev: String = camp_events.pop_front()
	match ev:
		"interrogatorio":
			_start_interrogation()
		"mascarados":
			_open_masked_meeting(_next_camp_event)


func _start_interrogation() -> void:
	var others := []
	for i in range(1, Data.QUESTIONS.size()):
		others.append(i)
	others.shuffle()
	interro_questions = [0, others[0], others[1]]
	open_menu("UM CAÇADOR DE ESPÍRITOS",
		"Um homem de capa cinza, com o símbolo do Ministério da Ordem, senta ao seu lado na fogueira.\n\n— Andei ouvindo falar de você, %s. Ficou forte rápido demais.\nResponda algumas perguntas." % char_first,
		[["(Manter a calma e responder)", _ask_next_question]])


func _ask_next_question() -> void:
	if interro_questions.is_empty():
		_end_interrogation()
		return
	var q: Dictionary = Data.QUESTIONS[interro_questions.pop_front()]
	var answers: Array = q["answers"].duplicate()
	answers.shuffle()
	var opts := []
	for a in answers:
		opts.append([a[0], _answer.bind(float(a[1]), bool(a[2]))])
	open_menu("INTERROGATÓRIO", q["q"], opts)


func _answer(delta_s: float, reveal: bool) -> void:
	if delta_s > 0.0:
		delta_s *= diff["suspicion"]
	suspicion = clampf(suspicion + delta_s, 0.0, 100.0)
	if reveal or suspicion >= 100.0:
		suspicion = 100.0
		pending_hunt = true
		open_menu("VOCÊ FOI DESCOBERTO!",
			"Os olhos do caçador se estreitam.\n\n— Eu sabia. Espírito maligno.\n\nEle some na escuridão. Os caçadores virão atrás de você.\nSobreviva a eles e talvez consiga despistá-los.",
			[["Preparar-se para a caçada", _open_camp]])
		return
	_ask_next_question()


func _end_interrogation() -> void:
	open_menu("O CAÇADOR VAI EMBORA",
		"— Hm. Só mais um %s cabeça-dura, afinal.\n\nEle se levanta e some entre as tendas. Por enquanto, você está a salvo." % player.rd["name"].to_lower(),
		[["Voltar ao acampamento", _next_camp_event]])


func _open_masked_meeting(after: Callable) -> void:
	open_menu("A REUNIÃO DOS MASCARADOS",
		"Você se vê numa mesa redonda cercada de figuras mascaradas.\nTodos ali são espíritos malignos como você, e ninguém revela o próprio nome.\n\n— Bem-vindo, irmão. O que você traz para a mesa?",
		[
			["Trocar informações (+1 uso de Memória no próximo andar)", _masked_choice.bind("info", after)],
			["Vender o nome de outro espírito aos caçadores (+60 pedras)", _masked_choice.bind("trair", after)],
			["Ficar em silêncio e ir embora", after],
		])


func _masked_choice(choice: String, after: Callable) -> void:
	var text := ""
	match choice:
		"info":
			memory_bonus += 1
			text = "Uma figura com máscara de corvo sussurra segredos sobre o Labirinto.\n\nVocê terá um uso extra de Memória no próximo andar."
		"trair":
			player.stones += 60
			if rng.randf() < 0.35:
				suspicion = clampf(suspicion + 35.0 * diff["suspicion"], 0.0, 100.0)
				text = "Você recebe as pedras... mas o comprador olhou fundo nos seus olhos.\nEle desconfia de você."
			else:
				suspicion = clampf(suspicion - 15.0, 0.0, 100.0)
				text = "Os caçadores ficam ocupados com outro alvo.\nAs atenções se afastam de você."
	open_menu("A REUNIÃO DOS MASCARADOS", text, [["Continuar", after]])


# ---------------------------------------------------------------- prédios da cidade

func _building_action(action: String) -> void:
	var p = player
	match action:
		"gate":
			if not portal_open():
				open_menu("PORTAL DO LABIRINTO",
					"O Portal está fechado: só uma pedra escura e fria no meio da praça.\n\nO guarda Ordin cruza os braços:\n— %s" % portal_when_text(true),
					[["Anotar no caderno", _note_portal, has_notebook], ["Voltar", close_menu]])
				return
			var tag := "  (dizem que há uma FENDA nesse andar)" if is_boss_floor() else ""
			open_menu("PORTAL DO LABIRINTO",
				"O Portal está aberto. O guarda confere seu registro.\n\nPróximo andar: %d%s\n%s\n%s\n\nLá dentro o tempo da cidade não passa. Você vai voltar na mesma hora em que entrar.\nLembre: morte permanente." % [floor_num, tag, health_feel(), party_text()],
				[["Entrar no Labirinto", _enter_from_gate], ["Voltar", close_menu]])
		"training":
			var opts := [["Treinar (combate simulado)", _enter_training]]
			if p.race == "humano":
				opts.append(["Pedir a Fenrik para te treinar como GUERREIRO", _confirm_profession.bind("humano_guerreiro")])
			opts.append(["Voltar", close_menu])
			open_menu("CAMPO DE TREINO",
				"Fenrik grita ordens para os novatos.\n\nCombate simulado contra criaturas de treino. Você não morre aqui, mas também não ganha pedras nem essências.\n\n%s" % mastery_feel(), opts)
		"tower":
			var opts := []
			var text := "Prateleiras de grimórios até o teto e cheiro de cera queimada.\nMestre Aldric te olha por cima dos óculos."
			if p.race == "humano":
				text += "\n\n— Quer estudar magia? Um aviso: quem se torna mago nunca mais consegue absorver essências."
				opts.append(["Estudar como MAGO", _confirm_profession.bind("humano_mago"), p.essences.is_empty()])
				if not p.essences.is_empty():
					text += "\n— E o seu corpo já carrega essências. Apague-as na Capela do Esquecimento antes."
			elif p.base_race() == "humano":
				text += "\n\n— Você já escolheu o seu caminho."
			else:
				text += "\n\n— A Torre ensina humanos. Seu povo tem os próprios caminhos."
			opts.append(["Voltar", close_menu])
			open_menu("TORRE ARCANA", text, opts)
		"palace":
			story.palace()
		"prison":
			story.prison()
		"library":
			var opts := []
			for b in W.BOOKS:
				opts.append(["Ler: %s" % b["title"], _read_book.bind(b)])
			opts.append(["Comprar um livro em branco para anotações - 15 pedras", _buy_notebook, not has_notebook and p.stones >= 15])
			if story.reputation >= StoryScript.NEED_ARCHIVE:
				opts.append(["Pedir para ver a estante trancada", story.archive])
			opts.append(["Voltar", close_menu])
			var text := "Silêncio, poeira e o estalar das páginas. Odélia, a bibliotecária, aponta as estantes.\n\n— Ler aqui dentro é de graça. Se quiser anotar, vendo livros em branco."
			if has_notebook:
				text += "\n\nVocê já tem o seu caderno (tecla N)."
			open_menu("BIBLIOTECA DE VELGARD", text, opts)
		"potion":
			var cost := 20 + floor_num * 5
			open_menu("BOTICÁRIO", "Frascos coloridos por todo lado.\n\n%s   Pedras: %d" % [health_feel(), p.stones],
				[["Poção de vida (cura tudo) - %d pedras" % cost, _shop_buy.bind("pocao", cost, action), p.stones >= cost and p.hp < p.max_hp], ["Voltar", close_menu]])
		"forge":
			open_menu("FORJA", "Brasas e marteladas.\n\nPedras: %d" % p.stones,
				[["Afiar sua arma - %d pedras" % forge_cost, _shop_buy.bind("forja", forge_cost, action), p.stones >= forge_cost], ["Voltar", close_menu]])
		"armor":
			open_menu("ARMEIRO", "Couraças penduradas nas paredes.\n\nPedras: %d" % p.stones,
				[["Reforçar armadura - %d pedras" % armor_cost, _shop_buy.bind("armadura", armor_cost, action), p.stones >= armor_cost], ["Voltar", close_menu]])
		"temple":
			var opts := [
				["Doar 40 pedras (as pessoas falam bem de quem doa)", _shop_buy.bind("doacao", 40, action), p.stones >= 40 and suspicion > 0.0],
				["Rezar (cura um pouco, uma vez por visita)", _city_once.bind("rezar", action), not city_flags.has("rezar")],
			]
			var text := "Velas e cânticos. Doações acalmam as línguas da cidade.\n\n%s   Pedras: %d" % [suspicion_feel(), p.stones]
			if p.race == "humano":
				opts.append(["Consagrar-se como CLÉRIGO", _confirm_profession.bind("humano_clerigo"), p.essences.is_empty()])
				text += "\n\nIrmã Celeste: \"A Aurora aceita servos. Mas a fé não divide o corpo com essências.\""
			opts.append(["Voltar", close_menu])
			open_menu("TEMPLO DA AURORA", text, opts)
		"chapel":
			var opts := []
			for i in p.essences.size():
				var id: String = p.essences[i]
				opts.append(["Apagar %s - %d pedras" % [Data.ESSENCES[id]["name"], church_cost], _erase_essence.bind(i), p.stones >= church_cost])
			opts.append(["Voltar", close_menu])
			open_menu("CAPELA DO ESQUECIMENTO", "Aqui as essências podem ser apagadas do corpo. O preço dobra a cada vez.\n\nPedras: %d" % p.stones, opts)
		"tavern":
			open_menu("TAVERNA CANECO QUEBRADO", "Cheiro de cerveja e histórias exageradas.\n\n%s" % suspicion_feel(),
				[["Beber e agir como um %s típico" % p.rd["name"].to_lower(), _city_once.bind("taverna", action), not city_flags.has("taverna") and suspicion > 0.0],
				["Passar umas horas ouvindo histórias (o tempo passa)", _pass_time.bind(180.0, action)],
				["Voltar", close_menu]])
		"inn":
			var opts := [
				["Dormir até de manhã (cura tudo) - 10 pedras", _sleep.bind("manha"), p.stones >= 10],
				["Dormir até o Portal abrir (cura tudo) - 10 pedras", _sleep.bind("portal"), p.stones >= 10 and not portal_open()],
				["Voltar", close_menu],
			]
			open_menu("HOSPEDARIA", "Uma cama de verdade. Pela janela, é %s.\n\n%s   Pedras: %d" % [period_name(), health_feel(), p.stones], opts)
		"blackmarket":
			open_menu("MERCADO NEGRO", "Ninguém faz perguntas aqui. Ninguém dá garantias também.\n\nPedras: %d" % p.stones,
				[["Pergaminho de memória (+1 Memória no próximo andar) - 60 pedras", _shop_buy.bind("pergaminho", 60, action), p.stones >= 60],
				["Essência sem procedência (aleatória) - 150 pedras", _shop_buy.bind("essencia", 150, action), p.stones >= 150 and p.can_absorb()],
				["Voltar", close_menu]])
		"masked":
			if city_flags.has("mascarados"):
				open_menu("PORÃO SEM NOME", "A porta está trancada. Volte depois de descer ao Labirinto.", [["Voltar", close_menu]])
			else:
				city_flags["mascarados"] = true
				_open_masked_meeting(close_menu)
		"guild":
			var text := "Lysandra abre seu registro.\n\n%s, %s. Andar mais fundo registrado: %d.\n%s\n%s" % [char_name, p.rd["name"], floor_num - 1, story.reputation_feel(), party_text()]
			text += "\n\n— Precisa de gente pra descer com você? Mercenários valem por uma expedição. Grupo de no máximo dois."
			var opts := []
			for id in W.MERCENARIES:
				var m: Dictionary = W.MERCENARIES[id]
				opts.append(["Contratar %s, %s - %d pedras" % [m["name"], m["title"], m["cost"]], _hire.bind(id), p.stones >= int(m["cost"]) and not in_party(id) and party.size() < W.PARTY_MAX])
			opts.append(["Voltar", close_menu])
			open_menu("GUILDA DOS EXPLORADORES", text, opts)
		"ministry":
			if not city_flags.has("ministerio"):
				city_flags["ministerio"] = true
				add_suspicion(4.0, "nervosismo")
			var revealed := npc_memory.keys().filter(func(k): return npc_memory[k]["revealed"] and npc_secret[k] == "espirito")
			var opts := []
			for k in revealed:
				opts.append(["Denunciar %s como espírito maligno (+100 pedras, -30 suspeita)" % W.NPCS[k]["name"], _denounce.bind(k)])
			opts.append(["Sair depressa", close_menu])
			open_menu("MINISTÉRIO DA ORDEM", "Corredores cinzentos. Retratos de espíritos malignos executados nas paredes.\nUm funcionário te encara: — Algo a declarar?", opts)
		_:
			if action.begins_with("home_"):
				var race := action.substr(5)
				if race == p.base_race():
					open_menu("SEU POVO", "Seu povo te recebe. Aqui você precisa parecer exatamente quem o dono deste corpo era.",
						[["Descansar com seu povo (cura tudo, -5 de suspeita, uma vez por visita)", _city_once.bind("lar", action), not city_flags.has("lar")], ["Voltar", close_menu]])
				else:
					open_menu("TERRITÓRIO DE OUTRO CLÃ", "Olhares desconfiados te seguem. Você não pertence a este lugar.", [["Voltar", close_menu]])


func _note_portal() -> void:
	note("Ordin, guarda do Portal: \"%s\"" % portal_when_text(true))
	close_menu()
	show_message("Anotado no caderno")


func _enter_from_gate() -> void:
	entry_clock = clock
	_enter_labyrinth()


func _confirm_profession(r: String) -> void:
	var info: Dictionary = W.PROFESSIONS[r]
	var d: Dictionary = W.RACES[r]
	var text := "%s pode te ensinar o caminho de %s.\n\n%s\n\nISSO NÃO TEM VOLTA." % [info["who"], d["name"].replace("Humano (", "").replace(")", "").to_lower(), d["desc"]]
	open_menu(String(d["name"]).to_upper(), text, [["Aceitar este caminho", _take_profession.bind(r)], ["Voltar e pensar melhor", _building_action.bind(String(info["action"]))]])


func _take_profession(r: String) -> void:
	player.change_profession(r)
	ring_fx(player.global_position, 140.0, Color(1.0, 0.9, 0.5))
	note("Virei %s. Q: %s, E: %s." % [W.RACES[r]["name"], W.RACES[r]["q"], W.RACES[r]["e"]])
	open_menu("UM NOVO CAMINHO", "Você agora é %s.\n\nQ: %s   ·   E: %s\n\n%s" % [W.RACES[r]["name"], W.RACES[r]["q"], W.RACES[r]["e"], W.RACES[r]["desc"]],
		[["Continuar", close_menu]])


func _read_book(b: Dictionary) -> void:
	open_menu(String(b["title"]).to_upper(), b["text"], [
		["Copiar para o caderno", _copy_book.bind(b), has_notebook],
		["Voltar às estantes", _building_action.bind("library")],
	])


func _copy_book(b: Dictionary) -> void:
	note("Copiado de \"%s\":\n%s" % [b["title"], b["text"]])
	show_message("Copiado para o caderno")
	_building_action("library")


func _buy_notebook() -> void:
	player.stones -= 15
	has_notebook = true
	notebook_text = "Caderno de %s.\n" % char_name
	open_menu("LIVRO EM BRANCO", "Odélia te entrega um livro de capa de couro, com as páginas em branco.\n\n— Escreva bem. A memória engana; o papel, não.\n\nAperte N para abrir o caderno a qualquer momento. Nas conversas, o botão \"Anotar\" guarda a última fala.",
		[["Voltar às estantes", _building_action.bind("library")], ["Voltar", close_menu]])


func _pass_time(minutes: float, action: String) -> void:
	_advance_clock(minutes)
	show_message("As horas passam...")
	_building_action(action)


func _sleep(until: String) -> void:
	player.stones -= 10
	var target := 0.0
	if until == "portal":
		target = next_open
	else:
		var day_start := floorf(clock / W.DAY_MIN) * W.DAY_MIN
		target = day_start + 360.0
		if target <= clock:
			target += W.DAY_MIN
	_advance_clock(target - clock)
	player.hp = player.max_hp
	for c in party:
		c["hp"] = c["max_hp"]
	city_flags = {}
	close_menu()
	show_message("Você acorda. É %s do dia %d." % [period_name(), day_number()])


## Avança o relógio de uma vez (dormir, esperar), atualizando o Portal e os sinos.
func _advance_clock(minutes: float) -> void:
	var step := 30.0
	var left := minutes
	while left > 0.0:
		var s := minf(step, left)
		var was_city := mode
		mode = "sleep"
		_update_clock(s)
		mode = was_city
		left -= s
	if portal_open():
		bells["aviso"] = true
		bells["abriu"] = true
		show_message("OS SINOS TOCAM: O PORTAL DO LABIRINTO ABRIU!")
		tip("portal")


func _hire(id: String) -> void:
	var m: Dictionary = W.MERCENARIES[id]
	player.stones -= int(m["cost"])
	add_to_party(id)
	note("Contratei %s, %s, para a próxima expedição." % [m["name"], m["title"]])
	_building_action("guild")


func _shop_buy(item: String, cost: int, action: String) -> void:
	player.stones -= cost
	match item:
		"pocao", "dormir":
			player.hp = player.max_hp
		"forja":
			player.camp_bonus["damage"] = player.camp_bonus.get("damage", 0.0) + 4.0
			forge_cost = int(forge_cost * 1.5)
		"armadura":
			player.camp_bonus["max_hp"] = player.camp_bonus.get("max_hp", 0.0) + 20.0
			armor_cost = int(armor_cost * 1.5)
		"doacao":
			suspicion = clampf(suspicion - 20.0, 0.0, 100.0)
			story.add_reputation(2)
		"pergaminho":
			memory_bonus += 1
		"essencia":
			var ids := ["rastejante", "arqueiro", "brutamontes", "guardiao"]
			close_menu()
			var pk := _spawn_pickup(player.global_position, "essence", 0, ids[rng.randi() % ids.size()])
			pk.vel = Vector2.ZERO
			player.recalc()
			return
	player.recalc()
	_building_action(action)


func _city_once(flag: String, action: String) -> void:
	city_flags[flag] = true
	match flag:
		"rezar":
			player.heal(player.max_hp * 0.4, true)
		"taverna":
			suspicion = clampf(suspicion - 12.0, 0.0, 100.0)
		"lar":
			player.hp = player.max_hp
			suspicion = clampf(suspicion - 5.0, 0.0, 100.0)
	_building_action(action)


func _erase_essence(i: int) -> void:
	player.stones -= church_cost
	church_cost *= 2
	player.essences.remove_at(i)
	player.recalc()
	_building_action("chapel")


func _denounce(npc_id: String) -> void:
	player.stones += 100
	suspicion = clampf(suspicion - 30.0, 0.0, 100.0)
	story.add_reputation(6)
	for n in get_tree().get_nodes_in_group("npcs"):
		if n.npc_id == npc_id:
			n.queue_free()
	npc_memory[npc_id]["revealed"] = false
	npc_secret[npc_id] = "executado"
	open_menu("DENÚNCIA",
		"O funcionário anota o nome sem levantar os olhos.\n\nNo dia seguinte, a guilhotina da praça do 1º Distrito trabalha mais uma vez.\n%s não existe mais." % W.NPCS[npc_id]["name"],
		[["Voltar", close_menu]])


# ---------------------------------------------------------------- NPCs e conversa

func npc_info(id: String) -> Dictionary:
	var d: Dictionary = W.NPCS[id].duplicate()
	d["secret"] = npc_secret.get(id, "")
	return d


func npc_mem(id: String) -> Dictionary:
	if not W.NPCS.has(id):
		push_warning("npc_mem: id desconhecido '%s'" % id)
		return {"rel": 0, "talks": 0, "knows_name": false, "revealed": false,
			"history": [], "used": [], "gift": false}
	if not npc_memory.has(id):
		var info: Dictionary = W.NPCS[id]
		var knew: bool = info["race"] == player.base_race() and String(info["role"]).find("anci") >= 0
		npc_memory[id] = {"rel": 5 if knew else 0, "talks": 0, "knows_name": knew, "revealed": false,
			"history": [], "used": [], "gift": false}
	return npc_memory[id]


func npcs_with_secret(kind: String) -> Array:
	return npc_secret.keys().filter(func(k): return npc_secret[k] == kind)


func open_chat(id: String) -> void:
	state = "chat"
	chat_npc = id
	var info := npc_info(id)
	var mem := npc_mem(id)
	last_npc_line = ""
	# você só sabe o nome de alguém depois de conversar com a pessoa
	var met: bool = int(mem["talks"]) > 0 or mem["knows_name"]
	var title := "%s  ·  %s" % [info["name"], info["role"]] if met else "Alguém (%s)" % _race_word(info["race"])
	var intro := "%s, %s." % [info["name"], info["role"]] if met else "Uma pessoa que você ainda não conhece. Talvez seja bom começar se apresentando."
	if mem["knows_name"]:
		intro += " Reconhece você na hora: \"%s!\"" % char_first
	if in_party(id):
		intro += " (Vai descer com você no próximo Portal.)"
	chat.open(title, intro)
	if settings["tutorial"] and not tut_seen.has("conversa"):
		tut_seen["conversa"] = true
		chat.add_note("DICA: " + String(W.TIPS["conversa"][1]).replace("\n\n", " ").replace("\n", " "), "#9fe0a0")
	_chat_footer()


func _chat_footer() -> void:
	if chat_npc == "":
		return
	var src := "IA local" if settings["ai_mode"] != "claude" or String(settings["api_key"]) == "" else "Claude (%s)" % settings["model"]
	chat.set_footer("ENTER fala  ·  ESC sai  ·  %s  ·  IA: %s" % ["Anotar guarda a última fala" if has_notebook else "sem caderno para anotar", src])
	chat.note_btn.disabled = not has_notebook


func _race_word(r: String) -> String:
	match r:
		"fera":
			return "um homem-fera"
		"fada":
			return "uma fada"
		"anao":
			return "um anão"
		"draconico":
			return "um dracônico"
		"barbaro":
			return "um bárbaro"
	return "um humano"


## Como a pessoa reage quando você fala algo estranho (sem mostrar números).
func _reaction_line(npc_id: String, sus: int) -> String:
	var nm: String = W.NPCS[npc_id]["name"] if int(npc_mem(npc_id)["talks"]) > 1 else "A pessoa"
	if sus >= 20:
		return "%s te encara por tempo demais. Isso não foi bom." % nm
	if sus >= 10:
		return "%s franze a testa e te olha de cima a baixo." % nm
	return "%s estranhou um pouco o que você disse." % nm


func close_chat() -> void:
	chat.visible = false
	chat_npc = ""
	if state == "chat":
		state = "playing"


func _on_chat_sent(text: String) -> void:
	if chat_npc == "":
		return
	chat.add_line("Você", text, "#9fd3ff")
	chat.set_busy(true)
	var mem := npc_mem(chat_npc)
	mem["talks"] = int(mem["talks"]) + 1
	dialogue.ask(chat_npc, text)


func _on_npc_reply(npc_id: String, r: Dictionary) -> void:
	var mem := npc_mem(npc_id)
	mem["rel"] = clampi(int(mem["rel"]) + int(r["rel"]), -50, 50)
	if demo:
		print("[NPC %s] (%s) sus+%d rel%+d -> %s" % [npc_id, r["source"], r["sus"], r["rel"], r["reply"]])
	if chat_npc != npc_id:
		return
	if r["error"] != "":
		chat.add_note("(Claude indisponível: %s. A IA local respondeu.)" % r["error"], "#aaaaaa")
	var who: String = W.NPCS[npc_id]["name"] if int(mem["talks"]) > 0 or mem["knows_name"] else "Alguém"
	chat.add_line(who, r["reply"], "#ffd27f")
	last_npc_line = r["reply"]
	if chat.header.text.begins_with("Alguém"):
		chat.header.text = "%s  ·  %s" % [W.NPCS[npc_id]["name"], W.NPCS[npc_id]["role"]]
	if int(r["sus"]) > 0:
		add_suspicion(float(r["sus"]), "")
		chat.add_note(_reaction_line(npc_id, int(r["sus"])))
	if bool(r.get("join", false)):
		if party.size() >= W.PARTY_MAX:
			chat.add_note("(Seu grupo já está cheio: no máximo %d companheiros.)" % W.PARTY_MAX, "#aaaaaa")
		elif add_to_party(npc_id):
			chat.add_note("%s vai descer com você no próximo Portal." % W.NPCS[npc_id]["name"], "#9fe0a0")
			note("%s aceitou descer comigo ao Labirinto." % W.NPCS[npc_id]["name"])
	if bool(r.get("leave", false)) and in_party(npc_id):
		leave_party(npc_id)
		chat.add_note("%s saiu do seu grupo." % W.NPCS[npc_id]["name"], "#aaaaaa")
	if r["reveal"] and not mem["revealed"]:
		mem["revealed"] = true
		if not mem["gift"]:
			mem["gift"] = true
			memory_bonus += 1
			chat.add_note("%s também é um espírito maligno! (+1 Memória no próximo andar)" % W.NPCS[npc_id]["name"], "#cc99ff")
	chat.set_busy(false)
	_chat_footer()
	if hunted:
		close_chat()


# ---------------------------------------------------------------- morte e recorde

func _on_player_died() -> void:
	state = "dead"
	close_chat()
	menu_layer.visible = false
	death_time = Time.get_ticks_msec()
	death_cause = "cacadores" if hunted else ""
	if floor_num > best_floor:
		best_floor = floor_num
	_save_best()


func _load_best() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		best_floor = int(cfg.get_value("recorde", "andar", 1))


func _save_best() -> void:
	if demo:
		return
	var cfg := ConfigFile.new()
	cfg.set_value("recorde", "andar", best_floor)
	cfg.save(SAVE_PATH)


# ---------------------------------------------------------------- espírito maligno

func add_suspicion(v: float, reason := "") -> void:
	if v > 0.0:
		v *= diff["suspicion"]
	suspicion = clampf(suspicion + v, 0.0, 100.0)
	if v > 0.0 and reason != "" and is_instance_valid(player) and player.visible:
		float_text(player.global_position + Vector2(0, -62), "olhares desconfiados (%s)" % reason, Color(1.0, 0.45, 0.35), 16)
	if suspicion >= 30.0 and mode in ["city", "labyrinth"]:
		tip("suspeita")
	if suspicion >= 100.0 and not hunted and mode in ["labyrinth", "city"] and state in ["playing", "chat"]:
		_trigger_hunt()


func _trigger_hunt() -> void:
	hunted = true
	suspicion = 100.0
	var n := 2 + int(floor_num / 3.0) + (1 if diff["suspicion"] >= 2.5 else 0)
	for i in n:
		spawn_enemy("cacador", _random_spawn_pos(30.0))
	floor_cleared = false
	shake(10.0)
	tip("cacadores")
	if mode == "city":
		show_message("O MINISTÉRIO DA ORDEM TE ENCONTROU! LUTE!")
		if state == "chat":
			close_chat()
	else:
		show_message("OS CAÇADORES DE ESPÍRITOS TE ENCONTRARAM!")


## Memória do Jogador: o que você lembra de ter jogado. Ajuda muito, mas levanta suspeita.
func use_memory() -> void:
	if state != "playing" or mode != "labyrinth":
		return
	if memory_charges <= 0:
		show_message("Sua memória não traz mais nada deste andar")
		return
	memory_charges -= 1
	ring_fx(player.global_position, 90.0, Color(0.6, 0.4, 1.0))
	maze.reveal_traps()
	# um caçador disfarçado no seu grupo vê você "sabendo demais"
	for c in party:
		if not bool(c.get("merc", false)) and npc_secret.get(c["id"], "") == "cacador":
			add_suspicion(20.0, "%s viu" % c["name"])
	if boss != null and is_instance_valid(boss) and not boss.weak:
		boss.weak = true
		show_message("MEMÓRIA: o ponto fraco do Guardião! (+60% de dano)")
		add_suspicion(25.0, "conhecimento proibido")
	else:
		chest = _spawn_pickup(_random_spawn_pos(40.0), "chest", 0)
		show_message("MEMÓRIA: havia um baú escondido neste andar...")
		add_suspicion(15.0, "conhecimento proibido")


func open_chest(pk: Node) -> void:
	var pos: Vector2 = pk.global_position
	pk.queue_free()
	chest = null
	var total := int((25 + floor_num * 6) * diff["drops"]) + 6
	for i in 6:
		_spawn_pickup(pos, "stone", int(ceil(total / 6.0)))
	_spawn_pickup(pos, "heal", 20)
	if rng.randf() < 0.15:
		var ids := ["rastejante", "arqueiro", "brutamontes"]
		_spawn_pickup(pos, "essence", 0, ids[rng.randi() % ids.size()])
	float_text(pos + Vector2(0, -30), "BAÚ ABERTO!", Color(1, 0.85, 0.3), 24)


# ---------------------------------------------------------------- efeitos

func shake(amount: float) -> void:
	shake_amt = maxf(shake_amt, amount)


func show_message(text: String) -> void:
	message = text
	message_t = 2.5


func float_text(pos: Vector2, text: String, col: Color, size: int) -> void:
	var f = FxScript.new()
	f.kind = "text"
	f.text = text
	f.color = col
	f.size = size
	f.position = pos
	world.add_child(f)


func ring_fx(pos: Vector2, radius: float, col: Color) -> void:
	var f = FxScript.new()
	f.kind = "ring"
	f.radius = radius
	f.color = col
	f.position = pos
	world.add_child(f)


func _draw() -> void:
	if mode != "labyrinth" and mode != "training":
		return
	var full := arena.size + Vector2(WALL, WALL) * 2.0
	var w := full.x
	var h := full.y
	var r := RandomNumberGenerator.new()
	r.seed = floor_seed
	var tile := 64.0
	var depth := clampf((floor_num - 1) / 12.0, 0.0, 1.0)
	var base := Color(0.16, 0.14, 0.17).lerp(Color(0.22, 0.11, 0.1), depth)
	if mode == "training":
		base = Color(0.3, 0.25, 0.18)
	for x in range(int(w / tile) + 1):
		for y in range(int(h / tile) + 1):
			var v := r.randf_range(-0.025, 0.025)
			draw_rect(Rect2(x * tile, y * tile, tile - 2, tile - 2), Color(base.r + v, base.g + v, base.b + v))
			if r.randf() < 0.06:
				var p := Vector2(x * tile + r.randf_range(10, 54), y * tile + r.randf_range(10, 54))
				draw_line(p, p + Vector2.from_angle(r.randf() * TAU) * r.randf_range(8, 20), base.darkened(0.4), 2.0)
	var wall_col := Color(0.27, 0.23, 0.26) if mode == "labyrinth" else Color(0.4, 0.3, 0.2)
	if maze != null:
		maze.draw_traps(self)
	draw_rect(Rect2(0, 0, w, WALL), wall_col)
	draw_rect(Rect2(0, h - WALL, w, WALL), wall_col)
	draw_rect(Rect2(0, 0, WALL, h), wall_col)
	draw_rect(Rect2(w - WALL, 0, WALL, h), wall_col)
	# sombras, depois o contorno de todas e só então o miolo (as emendas somem)
	for p in pillars:
		draw_rect(Rect2(p.position + Vector2(8, 12), p.size), Color(0, 0, 0, 0.35))
	for p in pillars:
		draw_rect(p.grow(3.0), Color(0.46, 0.4, 0.44))
	for p in pillars:
		draw_rect(p, wall_col)
	if mode == "labyrinth":
		for tp in torches:
			_draw_torch(tp)
	if mode == "training":
		story.draw_rune(self)
		var font := ThemeDB.fallback_font
		draw_string(font, Vector2(0, 130), "CAMPO DE TREINO  -  ESC para sair", HORIZONTAL_ALIGNMENT_CENTER, w, 26, Color(1, 0.9, 0.7, 0.35))


## Tocha de ferro presa na pedra (o brilho de verdade vem da camada de escuridão).
func _draw_torch(tp: Vector2) -> void:
	var tt := Time.get_ticks_msec() * 0.001 + tp.x * 0.01
	draw_rect(Rect2(tp.x - 3, tp.y - 2, 6, 14), Color(0.22, 0.2, 0.2))
	draw_rect(Rect2(tp.x - 6, tp.y - 6, 12, 5), Color(0.3, 0.27, 0.26))
	var fl := sin(tt * 13.0) * 1.5
	draw_circle(tp + Vector2(0, -10), 7.0 + fl * 0.5, Color(1.0, 0.45, 0.1, 0.9))
	draw_circle(tp + Vector2(fl * 0.4, -13), 4.0, Color(1.0, 0.8, 0.35))
	draw_circle(tp + Vector2(0, -6), 26.0, Color(1.0, 0.55, 0.2, 0.08))


# ---------------------------------------------------------------- teste automático

func _demo_quick_start() -> void:
	var race: String = demo_race if demo_race != "" else W.RACE_ORDER[rng.randi() % W.RACE_ORDER.size()]
	_new_game(race)
	match demo_start:
		"guide":
			open_guide("title")
		"intro":
			_start_intro()
		"city":
			_gen_names()
			name_known = true
			_enter_city_start()
			if demo_night:
				clock = 22.0 * 60.0
				next_open = clock + 600.0
		"training":
			_gen_names()
			name_known = true
			demo_autoplay = true
			_enter_training()
		_:
			_gen_names()
			name_known = true
			demo_autoplay = true
			player.stones = 300
			add_to_party("taren")
			add_to_party("merc_vess")
			entry_clock = clock
			_enter_labyrinth()


func _update_demo(delta: float) -> void:
	demo_t += delta
	demo_step_t += delta
	if mode == "labyrinth" and demo_t > 8.0 and not demo_memory_used and state == "playing":
		demo_memory_used = true
		use_memory()
	match state:
		"config", "race":
			if demo_step_t > 1.0:
				_shot("%s" % state)
				demo_step_t = 0.0
				if state == "config":
					screens._confirm_config()
				else:
					screens._select_race(demo_race if demo_race != "" else "fera")
					_shot("race_sel")
					screens.finished.emit("race", screens.race_pick)
		"title":
			if demo_t > 1.0:
				_shot("title")
				_open_config()
		"menu":
			demo_menu_t += delta
			if demo_menu_t > 0.7 and not demo_hold:
				demo_menu_t = 0.0
				if demo_shots < 40 and menu_title.text + menu_text.text != demo_last_menu:
					demo_last_menu = menu_title.text + menu_text.text
					_shot("menu_%02d" % demo_shots)
					demo_shots += 1
				for i in current_options.size():
					var o: Array = current_options[i]
					if o.size() <= 2 or o[2]:
						_pick_option(i)
						break
	if mode == "city" and (state in ["playing", "chat", "notebook"] or (state == "menu" and demo_hold)):
		_demo_city()
	if mode == "labyrinth" or mode == "training":
		demo_autoplay = true
		for m in [4.0, 12.0, 25.0, 40.0]:
			var key := "t%02d_%s" % [int(m), mode]
			if demo_t >= m and not demo_shot_done.has(key):
				demo_shot_done[key] = true
				_shot(key)
	if mode == "training" and demo_step_t > 12.0 and state == "playing":
		_shot("training_end")
		print("[DEMO] maestria apos treino: %.1f" % player.mastery)
		demo_step_t = 0.0
		_leave_training()
		demo_step = 99
	if demo_t > 95.0:
		print("[DEMO] fim. modo=%s andar=%d nivel=%d maestria=%.1f suspeita=%.0f" % [mode, floor_num, player.level, player.mastery, suspicion])
		get_tree().quit()


var demo_shot_done := {}
var demo_night := false
var demo_hold := false
var demo_lines: Array = []
const DEMO_GERDA := ["Olá! Quem é você?", "Onde fica a Biblioteca?", "Quando o portal abre?", "Você sabe o que é um celular?"]
const DEMO_TAREN := ["Oi! Meu nome é ninguém importante.", "Vem comigo pro Labirinto?"]


func _demo_talk_to(id: String, lines: Array) -> void:
	for n in get_tree().get_nodes_in_group("npcs"):
		if n.npc_id == id:
			_place_player(n.global_position + Vector2(40, 0))
	open_chat(id)
	demo_lines = lines.duplicate()


## Fala as linhas pendentes; devolve true quando acabou.
func _demo_say_next() -> bool:
	if demo_lines.is_empty():
		return true
	if not dialogue.busy and chat.input.editable:
		var line: String = demo_lines.pop_front()
		chat.input.text = line
		chat._submit(line)
	return false


func _demo_city() -> void:
	demo_autoplay = false
	demo_move = Vector2.ZERO
	if demo_step_t < 1.0:
		return
	match demo_step:
		0:
			_shot("city_start")
			_demo_talk_to("gerda", DEMO_GERDA)
			demo_step = 1
		1:
			if _demo_say_next():
				demo_step = 2
			demo_step_t = 0.0
		2:
			_shot("city_chat_gerda")
			close_chat()
			_demo_talk_to("taren", DEMO_TAREN)
			demo_step = 3
			demo_step_t = 0.0
		3:
			if _demo_say_next():
				demo_step = 4
			demo_step_t = 0.0
		4:
			_shot("city_chat_taren")
			close_chat()
			demo_hold = true
			player.stones = 300
			_building_action("library")
			demo_step = 5
			demo_step_t = 0.0
		5:
			_shot("library")
			_buy_notebook()
			demo_step = 6
			demo_step_t = 0.0
		6:
			_read_book(W.BOOKS[1])
			demo_step = 7
			demo_step_t = 0.0
		7:
			_shot("book")
			_copy_book(W.BOOKS[1])
			close_menu()
			open_notebook()
			demo_step = 8
			demo_step_t = 0.0
		8:
			_shot("notebook")
			close_notebook()
			_building_action("gate")
			demo_step = 9
			demo_step_t = 0.0
		9:
			_shot("gate_closed")
			close_menu()
			if player.race == "humano":
				_building_action("tower")
			demo_step = 10
			demo_step_t = 0.0
		10:
			if player.race == "humano":
				_shot("tower")
				_take_profession("humano_mago")
			demo_step = 11
			demo_step_t = 0.0
		11:
			close_menu()
			next_open = clock + 2.0
			_place_player(city.gate_pos + Vector2(0, 90))
			demo_step = 12
			demo_step_t = 0.0
		12:
			if state == "menu":
				_shot("tip_%s" % ("bells" if portal_open() else "outra"))
				close_menu()
			elif portal_open() and state == "playing":
				_shot("bells")
				demo_hold = false
				_building_action("gate")
				demo_step = 13


func _shot(shot_name: String) -> void:
	if demo_dir == "":
		return
	var img := get_viewport().get_texture().get_image()
	img.save_png(demo_dir.path_join(shot_name + ".png"))

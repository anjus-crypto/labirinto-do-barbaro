extends Node2D
## Controla o jogo inteiro:
## título -> configuração -> raça -> despertar (adivinhar o nome) -> cidade -> treino / Labirinto.
## Morte permanente: ao morrer, tudo recomeça do zero.

const Data := preload("res://scripts/data.gd")
const W := preload("res://scripts/world_data.gd")
const PlayerScript := preload("res://scripts/player.gd")
const Catalogo := preload("res://nucleo/catalogo.gd")
const Ficha := preload("res://nucleo/ficha.gd")
const Armas := preload("res://nucleo/armas.gd")
const MundoScript := preload("res://visao/mundo3d.gd")
const SomScript := preload("res://visao/som.gd")
const CovilScript := preload("res://scripts/covil.gd")
const Saber := preload("res://scripts/saber.gd")
const Rotas := preload("res://scripts/rotas.gd")
const Essencias := preload("res://scripts/essencias.gd")
const PickupScript := preload("res://scripts/pickup.gd")
const PortalScript := preload("res://scripts/portal.gd")
const HudScript := preload("res://scripts/hud.gd")
const ScreensScript := preload("res://scripts/screens.gd")
const ChatScript := preload("res://scripts/chat.gd")
const DialogueScript := preload("res://scripts/dialogue.gd")
const CityScript := preload("res://scripts/city.gd")
const NpcScript := preload("res://scripts/npc.gd")
const NotebookScript := preload("res://scripts/notebook.gd")
const AllyScript := preload("res://scripts/ally.gd")
const TouchScript := preload("res://scripts/touch.gd")
const CapaScript := preload("res://visao/capa.gd")
const UpdaterScript := preload("res://scripts/updater.gd")
const MazeScript := preload("res://scripts/maze.gd")
const StoryScript := preload("res://scripts/story.gd")

var maze: RefCounted = null     # só existe dentro do Labirinto
var story: RefCounted = StoryScript.new()

const TRAIN_W := 1300.0
const TRAIN_H := 860.0
const WALL := 48.0
const TREINO_CIRCULO := Vector2(650, 590)
const BOSS_EVERY := 3
const PRECO_GRAU := [60, 120, 200, 300, 420]    # forja e armeiro, cinco graus cada
var CONFIG_PATH: String = Saber.pasta + "config.cfg"   # os testes usam outra pasta

static var skip_title := false
static var tut_seen := {}

var state := "title"   # title, config, race, playing, menu, chat, notebook, dead
var mode := "none"     # none, intro, city, labyrinth, training, covil
var player: CharacterBody2D
var world: Node2D
var mundo: Node3D              # tudo o que se vê do lugar (visao/mundo3d.gd)
var som: Node
var covil: Node                # a luta em andamento
var ficha: RefCounted = Ficha.new()
var saber: RefCounted = Saber.new()
var rotas: RefCounted = Rotas.new()
var essencias: RefCounted = Essencias.new()
var hud: Control
var capa: Control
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

var settings := {"ai_mode": "local", "model": "claude-opus-5-5", "api_key": "", "remember_key": false, "tutorial": true, "musica": 0.6, "efeitos": 0.8, "tremor": 1.0, "clarao": true, "brilho": 0.0, "avisos_reforcados": false}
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
var covis: Array = []          # [{especie, pos, cel, guardiao, vencido, semente, lembrado}]
var alarme := false            # o próximo monstro começa na segunda fase
var pendentes := []            # recompensas ainda não vistas: ["essencia", id] ou ["crescer"]
var luta_salva := {}           # luta aberta, para recomeçar se o jogo fechar
var luta_modo := ""            # lugar para onde voltar depois da luta
var luta_depois := Callable()
var luta_dados := {}
var acampado := false
var cacou := false             # "caçar de novo" uma vez por acampamento
var frascos_extra := 0
var explorers_idos: Array = []
var causa_morte := {}
var config_volta := "nova"
var floor_cleared := false
var kills := 0
var best_floor := 1
var forja_grau := 0
var armadura_grau := 0
var pillars: Array[Rect2] = []
var arena := Rect2()
var floor_seed := 0
var torches: Array[Vector2] = []     # tochas do andar (luz quente)
var message := ""
var message_t := 0.0
var death_time := 0
var death_cause := ""
var rng := RandomNumberGenerator.new()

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
var demo_can_die := false
var demo_move := Vector2.ZERO
var demo_t := 0.0
var demo_fim := 95.0
var demo_step := 0
var demo_step_t := 0.0
var demo_menu_t := 0.0
var demo_shots := 0
var demo_last_menu := ""
var demo_memory_used := false


func _ready() -> void:
	rng.randomize()
	story.main = self
	rotas.main = self
	essencias.main = self
	var args := OS.get_cmdline_user_args()
	var di := args.find("--demo")
	if di >= 0:
		demo = true
		if di + 1 < args.size() and not String(args[di + 1]).begins_with("--"):
			demo_dir = args[di + 1]
	var fi := args.find("--floor")
	if fi >= 0 and fi + 1 < args.size():
		floor_num = maxi(1, int(args[fi + 1]))
	var ti := args.find("--segundos")
	if ti >= 0:
		demo_fim = float(args[ti + 1])
	var ri := args.find("--race")
	if ri >= 0 and ri + 1 < args.size():
		demo_race = args[ri + 1]
	var si := args.find("--start")
	if si >= 0 and si + 1 < args.size():
		demo_start = args[si + 1]
	_load_settings()
	saber.abrir()
	best_floor = int(saber.dados["recorde"])
	if demo:
		diff["dano_recebido"] = 0.3
		saber.ligado = false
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

	# a cidade e os personagens 2D continuam sendo a regra (paredes, distâncias);
	# quem aparece na tela é o mundo 3D
	world = Node2D.new()
	world.visible = false
	add_child(world)

	mundo = MundoScript.new()
	mundo.main = self
	add_child(mundo)
	som = SomScript.new()
	add_child(som)
	covil = CovilScript.new()
	covil.main = self
	covil.acabou.connect(_on_luta_acabou)
	add_child(covil)
	_aplicar_opcoes()

	var hud_layer := CanvasLayer.new()
	hud_layer.layer = 3
	add_child(hud_layer)
	hud = HudScript.new()
	hud.main = self
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(hud)
	capa = CapaScript.new()
	capa.main = self
	capa.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_layer.add_child(capa)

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
		_menu_titulo()


# ---------------------------------------------------------------- configurações salvas

func _load_settings() -> void:
	diff = W.DIFF_PRESETS[0].duplicate()
	diff.erase("name")
	diff.erase("desc")
	var cfg := ConfigFile.new()
	if cfg.load(CONFIG_PATH) != OK:
		return
	for k in W.DIFF_KEYS:
		diff[k] = clampf(float(cfg.get_value("ajudas", k, diff[k])), W.DIFF_INFO[k]["min"], W.DIFF_INFO[k]["max"])
	for k in W.DIFF_FLAGS:
		diff[k] = bool(cfg.get_value("ajudas", k, false))
	for k in OPCOES:
		settings[k] = cfg.get_value("jogo", k, settings[k])
	settings["ai_mode"] = cfg.get_value("ia", "modo", "local")
	settings["model"] = cfg.get_value("ia", "modelo", "claude-opus-5-5")
	settings["remember_key"] = bool(cfg.get_value("ia", "lembrar", false))
	settings["api_key"] = cfg.get_value("ia", "chave", "") if settings["remember_key"] else ""


const OPCOES := ["tutorial", "musica", "efeitos", "tremor", "clarao", "brilho", "avisos_reforcados"]


func _save_settings() -> void:
	_aplicar_opcoes()
	if demo:
		return
	var cfg := ConfigFile.new()
	for k in W.DIFF_KEYS:
		cfg.set_value("ajudas", k, diff[k])
	for k in W.DIFF_FLAGS:
		cfg.set_value("ajudas", k, diff[k])
	for k in OPCOES:
		cfg.set_value("jogo", k, settings[k])
	cfg.set_value("ia", "modo", settings["ai_mode"])
	cfg.set_value("ia", "modelo", settings["model"])
	cfg.set_value("ia", "lembrar", settings["remember_key"])
	cfg.set_value("ia", "chave", settings["api_key"] if settings["remember_key"] else "")
	cfg.save(CONFIG_PATH)


func _aplicar_opcoes() -> void:
	mundo.forca_tremor = float(settings["tremor"])
	mundo.clarao = bool(settings["clarao"])
	mundo.brilho = float(settings["brilho"])
	mundo.reforcar = bool(settings["avisos_reforcados"])
	som.volumes(float(settings["musica"]), float(settings["efeitos"]))
	if covil.ativo():      # ajuda mudada no meio da luta já vale
		covil.c.ajuda["dano"] = float(diff["dano_recebido"])
		covil.c.ajuda["preparo"] = float(diff["preparo_mult"])
		covil.c.ajuda["janela"] = float(diff["janela_esquiva_extra_s"])
		covil.ajudado = covil.ajudado or com_ajuda()
		Engine.time_scale = float(diff["velocidade_jogo"])


func difficulty_name() -> String:
	for p in W.DIFF_PRESETS:
		var same := true
		for k in W.DIFF_KEYS:
			if absf(float(p[k]) - float(diff[k])) > 0.01:
				same = false
		for k in W.DIFF_FLAGS:
			if bool(p[k]) != bool(diff[k]):
				same = false
		if same:
			return p["name"]
	return "Do seu jeito"


## Alguma ajuda de luta ligada? (só para anotar no bestiário; nada é proibido)
func com_ajuda() -> bool:
	return float(diff["dano_recebido"]) < 1.0 or float(diff["velocidade_jogo"]) < 1.0 or float(diff["preparo_mult"]) > 1.0 \
		or float(diff["janela_esquiva_extra_s"]) > 0.0 or float(diff["frascos"]) > 3.0 or bool(diff["mira_assistida"])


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
	_add_keys("devagar", [KEY_CTRL])
	_add_keys("frasco", [KEY_C, KEY_R])
	_add_keys("eco1", [KEY_1, KEY_KP_1])
	_add_keys("eco2", [KEY_2, KEY_KP_2])
	_add_keys("eco3", [KEY_3, KEY_KP_3])
	_add_keys("pesado", [KEY_K])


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
			if capa.entrando:
				pass
			elif key_down and key.keycode == KEY_H:
				open_guide("title")
			elif accept:
				capa.entrar()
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
				_menu_pausa()
			elif key_down and key.keycode == KEY_N and mode != "covil":
				open_notebook()
			elif key_down and key.keycode == KEY_H and mode != "covil":
				open_guide("playing")
			elif event.is_action_pressed("memory"):
				use_memory()
			elif event.is_action_pressed("interact") and mode != "covil":
				_interact()


# ---------------------------------------------------------------- tutorial e guia

const TOUCH_CONTROLS := "Joystick (toque e arraste no lado esquerdo da tela): andar. Pouco dedo anda devagar.\nATQ: golpe leve; segure para o golpe pesado\nESQ: esquivar\nFrasco: beber\nQ e E: habilidades da sua raça\n1, 2 e 3: poderes das essências\nPerto do monstro, seus golpes já saem na direção dele.\n\nFora das lutas:\nE: conversar, entrar, agir\nF: Memória do Jogador (só no Labirinto)\nN: caderno  ·  II: pausa  ·  ?: este guia\nNos menus, toque na opção. Texto longo: arraste para rolar."

## No celular, troca as instruções de teclado pelas de toque.
const TOUCH_WORDS := [
	["Ande com WASD.", "Ande com o joystick (lado esquerdo da tela)."],
	["aperte E e DIGITE", "toque no botão E e DIGITE"],
	["aperte E", "toque no botão E"],
	["Digite o que quiser e aperte ENTER", "Toque no campo, digite o que quiser e toque em Falar"],
	["Aperte ESC para sair do treino.", "Toque no botão II para sair do treino."],
	["Clique bate; segurar o clique dá um golpe pesado", "ATQ bate; segurar ATQ dá um golpe pesado"],
	["esquive (Espaço)", "esquive (botão ESQ)"],
	["C bebe um frasco", "O botão Frasco bebe um frasco"],
	["ESC, Ajudas e opções", "Botão II, Ajudas e opções"],
	["ESC fecha a conversa.", "O botão Sair fecha a conversa."],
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
	var hb: Dictionary = Armas.HABILIDADES[player.race]
	return "Q %s (custa %d de %s)  ·  E %s (barra cheia)\n%s" % [hb["q"]["nome"], int(player.rd["q_cost"]), player.rd["resource"], hb["e"]["nome"], String(player.rd["desc"]).split("\n")[0]]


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
	som.tocar("clique", 0.5)
	open_menu("COMO JOGAR  ·  %d/%d" % [guide_page + 1, W.GUIDE.size()], "%s\n\n%s" % [g["title"], touch_text(gtext)], [
		["Próxima página  »", func(): open_guide(guide_return, guide_page + 1), not last],
		["«  Página anterior", func(): open_guide(guide_return, guide_page - 1), guide_page > 0],
		["Fechar o guia", _close_guide],
	])


func _close_guide() -> void:
	menu_layer.visible = false
	current_options = []
	match guide_return:
		"menu_titulo":
			_menu_titulo()
		"paused":
			_menu_pausa()
		_:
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
		if float(party[i]["hp"]) > 0.0:
			_por_companheiro(party[i], player.global_position + Vector2.from_angle(TAU * i / 2.0 + 0.8) * 50.0, TAU * i / 2.0 + 0.8)


func _por_companheiro(c: Dictionary, pos: Vector2, orbita: float) -> void:
	var a = AllyScript.new()
	a.main = self
	a.owner_player = player
	a.comp = c
	a.orbit = orbita
	a.position = pos
	world.add_child(a)


func on_companion_died(c: Dictionary) -> void:
	party.erase(c)
	for a in get_tree().get_nodes_in_group("companions"):
		if a.comp["id"] == c["id"]:
			a.queue_free()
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

func _open_config(volta := "nova") -> void:
	config_volta = volta
	menu_layer.visible = false
	current_options = []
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
	som.tocar("clique")
	if kind == "config":
		if value == "ok":
			_save_settings()
			if config_volta == "nova":
				state = "race"
				_show_screen("race")
				return
		screens.queue_free()
		screens = null
		if config_volta == "paused":
			_menu_pausa()
		else:
			_menu_titulo()
	elif kind == "race":
		if value == "back":
			_open_config()
			return
		screens.queue_free()
		screens = null
		saber.apagar_partida()
		_new_game(value)
		_start_intro()


func _menu_titulo() -> void:
	mode = "none"
	mundo.apagar()
	som.tocar_musica("musica_cidade")
	var d: Dictionary = saber.ler_partida() if saber.tem_partida() else {}
	var txt := "Você jogou \"Abismo Eterno\" por anos. Ao abrir os olhos, estava dentro dele, no corpo de outra pessoa.\n\nRecorde: andar %d  ·  Mortes: %d  ·  Finais: %d de %d" % [best_floor, int(saber.dados["mortes"]), saber.dados["finais"].size(), Rotas.FINAIS.size()]
	var nova := "Nova expedição"
	if not d.is_empty():
		txt += "\n\nPartida em andamento: %s, %s, andar %d." % [d["nome"], W.RACES[d["raca"]]["name"], int(d["andar"])]
		nova = "Nova expedição (apaga a partida atual)"
	open_menu("LABIRINTO DO BÁRBARO", txt, [
		["Continuar", continuar, not d.is_empty()],
		[nova, _open_config.bind("nova")],
		["Bestiário", essencias.bestiario.bind(_menu_titulo)],
		["Ajudas e opções", _open_config.bind("title")],
		["Como jogar", open_guide.bind("menu_titulo")],
		["Créditos", _creditos],
		["Voltar", _voltar_titulo]])


func _voltar_titulo() -> void:
	menu_layer.visible = false
	current_options = []
	state = "title"


func _creditos() -> void:
	open_menu("CRÉDITOS", "Labirinto do Bárbaro é um jogo gratuito: sem compras, sem anúncios, sem pacotes.\n\nInspirado na leitura de histórias coreanas de fantasia em que alguém acorda dentro do jogo que mais jogou.\n\nCriado por anjus-crypto.\n\nModelos, texturas, sons e músicas gerados por código deste projeto.\nFeito com Godot Engine (godotengine.org/license).", [["Voltar", _menu_titulo]])


func _menu_pausa() -> void:
	var l := ["%s  ·  %s" % [char_name, player.rd["name"]], ""]
	l.append("Dentro do Labirinto. Lá fora, o tempo está parado." if mode in ["labyrinth", "covil"] else "Dia %d, %s." % [day_number(), period_name()])
	l.append(health_feel())
	l.append(mastery_feel())
	l.append(suspicion_feel())
	l.append(story.reputation_feel())
	l.append(party_text())
	if rotas.texto_rota() != "":
		l.append(rotas.texto_rota())
	l.append("\nDificuldade: %s" % difficulty_name())
	var ops := []
	if mode == "training":
		ops.append(["Deixar o Campo de Treino", _leave_training])
	if mode == "covil" and covil.c != null and covil.c.treino:
		ops.append(["Desistir desta luta", _desistir])
	if mode != "covil":
		ops.append(["Essências no corpo", essencias.abrir.bind(_menu_pausa, false)])
	ops.append(["Bestiário", essencias.bestiario.bind(_menu_pausa)])
	ops.append(["Ajudas e opções", _open_config.bind("paused")])
	ops.append(["Como jogar", open_guide.bind("paused")])
	ops.append(["Salvar e ir para a tela inicial", _ir_ao_titulo])
	ops.append(["Abandonar esta vida", _abandonar])
	ops.append(["Voltar ao jogo", close_menu])
	open_menu("PAUSA", "\n".join(l), ops)


func _desistir() -> void:
	close_menu()
	_on_luta_acabou("perdeu")


func _ir_ao_titulo() -> void:
	salvar()
	Engine.time_scale = 1.0
	skip_title = true
	get_tree().reload_current_scene()


func _abandonar() -> void:
	open_menu("ABANDONAR ESTA VIDA?", "%s deixa de existir. O bestiário e as páginas que você achou ficam.\n\nIsso não tem volta." % char_name,
		[["Abandonar", _abandonar_mesmo], ["Voltar", _menu_pausa]])


func _abandonar_mesmo() -> void:
	saber.apagar_partida()
	mode = "none"
	Engine.time_scale = 1.0
	skip_title = true
	get_tree().reload_current_scene()


func _new_game(race_id: String) -> void:
	ficha = Ficha.new()
	player.growth = []
	player.camp_bonus = {}
	player.mastery = 0.0
	player.mastery_note = 0
	player.set_race(race_id)
	player.visible = false
	player.stones = 20
	ficha.frascos = frascos_por_andar()
	suspicion = 0.0
	hunted = false
	pending_hunt = false
	kills = 0
	forja_grau = 0
	armadura_grau = 0
	pendentes = []
	luta_salva = {}
	covis = []
	acampado = false
	clock = W.START_CLOCK
	next_open = W.FIRST_OPEN
	bells = {}
	has_notebook = false
	notebook_text = ""
	party = []
	dead_npcs = {}
	story = StoryScript.new()
	story.main = self
	rotas = Rotas.new()
	rotas.main = self
	_assign_secrets()


func frascos_por_andar() -> int:
	return int(diff["frascos"]) + int(player.atributos().get("frasco", 0.0))


# ---------------------------------------------------------------- partida salva

func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT] and is_node_ready():
		salvar()


func salvar() -> void:
	if not saber.ligado or state == "dead" or player.hp <= 0.0 or not (mode in ["city", "labyrinth", "training", "covil"]) or (mode == "covil" and luta_modo == "intro"):
		return
	var lugar := "acampamento" if acampado else "labirinto" if mode == "labyrinth" or (mode == "covil" and luta_modo == "labyrinth") else "cidade"
	var cv := []
	for c in covis:
		cv.append({"especie": c["especie"], "cel": [c["cel"].x, c["cel"].y], "guardiao": c["guardiao"], "vencido": c["vencido"], "semente": c["semente"], "lembrado": c["lembrado"]})
	var arm := []
	if maze != null:
		for tr in maze.traps:
			arm.append([tr["found"], tr["used"]])
	var pos: Vector2 = player.global_position
	saber.gravar_partida({"raca": player.race, "nome": char_name, "primeiro": char_first, "andar": floor_num, "local": lugar, "pos": [pos.x, pos.y],
		"clock": clock, "next_open": next_open, "entry_clock": entry_clock, "bells": bells,
		"hp": player.hp, "pedras": player.stones, "growth": player.growth, "bonus": player.camp_bonus, "maestria": player.mastery, "ficha": ficha.salvar(),
		"forja": forja_grau, "armadura": armadura_grau, "frascos_extra": frascos_extra, "kills": kills,
		"semente": str(floor_seed), "covis": cv, "armadilhas": arm, "limpo": floor_cleared, "idos": explorers_idos, "alarme": alarme, "memoria": memory_charges, "memoria_extra": memory_bonus,
		"camps": camps, "cacou": cacou, "pendentes": pendentes, "luta": luta_salva,
		"suspeita": suspicion, "cacado": hunted or pending_hunt, "segredos": npc_secret, "npcs": npc_memory, "mortos": dead_npcs, "grupo": party, "cidade": city_flags,
		"reputacao": story.reputation, "pistas": story.clues, "feitos": story.done, "rotas": rotas.salvar(), "tem_caderno": has_notebook, "caderno": notebook_text, "dicas": tut_seen})


func continuar() -> void:
	var d: Dictionary = saber.ler_partida()
	if d.is_empty() or not W.RACES.has(d["raca"]):
		_menu_titulo()
		return
	_new_game(d["raca"])
	char_name = d["nome"]
	char_first = d["primeiro"]
	name_known = true
	floor_num = int(d["andar"])
	clock = float(d["clock"])
	next_open = float(d["next_open"])
	entry_clock = float(d["entry_clock"])
	bells = d["bells"]
	ficha.carregar(d["ficha"])
	player.stones = int(d["pedras"])
	player.growth = d["growth"]
	player.camp_bonus = d["bonus"]
	player.mastery = float(d["maestria"])
	player.mastery_note = int(player.mastery / 10.0)
	player.recalc()
	player.hp = clampf(float(d["hp"]), 1.0, player.max_hp)
	forja_grau = int(d["forja"])
	armadura_grau = int(d["armadura"])
	frascos_extra = int(d["frascos_extra"])
	kills = int(d["kills"])
	camps = int(d["camps"])
	suspicion = float(d["suspeita"])
	npc_secret = d["segredos"]
	npc_memory = d["npcs"]
	dead_npcs = d["mortos"]
	party = d["grupo"]
	story.reputation = int(d["reputacao"])
	story.clues = d["pistas"]
	story.done = d["feitos"]
	rotas.carregar(d["rotas"])
	has_notebook = bool(d["tem_caderno"])
	notebook_text = d["caderno"]
	tut_seen = d.get("dicas", {})
	memory_bonus = int(d["memoria_extra"])
	var frascos: int = ficha.frascos
	if d["local"] == "cidade":
		_enter_city(Vector2(d["pos"][0], d["pos"][1]))
		ficha.frascos = frascos
		city_flags = d["cidade"]
	else:
		floor_seed = int(d["semente"])
		_enter_labyrinth(d)
		ficha.frascos = frascos
	pendentes = d["pendentes"]
	luta_salva = d["luta"]
	pending_hunt = bool(d["cacado"])
	if not luta_salva.is_empty() and int(luta_salva["i"]) < covis.size():
		_lutar_covil(covis[int(luta_salva["i"])])
	elif not pendentes.is_empty():
		_proximo_pendente(_open_camp if d["local"] == "acampamento" else _depois_da_luta)
	elif d["local"] == "acampamento":
		cacou = bool(d["cacou"])
		_open_camp()


func _assign_secrets() -> void:
	npc_secret = {}
	npc_memory = {}
	for id in W.NPCS:
		npc_secret[id] = W.NPCS[id]["fixed"]
	var pool: Array = W.SECRET_POOL.duplicate()
	pool.shuffle()
	var hunters := 2 if float(diff["desconfianca"]) >= 0.95 else 1
	for i in 2:
		npc_secret[pool.pop_back()] = "espirito"
	for i in hunters:
		npc_secret[pool.pop_back()] = "cacador"


# ---------------------------------------------------------------- despertar (adivinhar o próprio nome)

func _awaken() -> Dictionary:
	return W.AWAKEN[player.base_race()]


func _start_intro() -> void:
	mode = "intro"
	mundo.apagar()
	som.tocar_musica("musica_labirinto")
	_gen_names()
	intro_actions = 0
	intro_clues = []
	intro_used = {}
	intro_wrong = 0
	var a := _awaken()
	open_menu("DESPERTAR",
		"Sua última lembrança: a tela do computador às três da manhã, o chefe final de \"Abismo Eterno\"... e então, escuridão.\n\nVocê acorda em %s.\n%s\n\nVocê está DENTRO do jogo. Neste mundo, quem vem de fora é chamado de espírito maligno e acaba na guilhotina. Ninguém pode perceber que o dono deste corpo não está mais aqui." % [a["place"], a["body"]],
		[["Respirar fundo e se levantar", rotas.abrir_cena]])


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
	chest = null
	interact_target = null
	covis = []
	acampado = false


func _place_player(pos: Vector2) -> void:
	player.global_position = pos
	player.velocity = Vector2.ZERO
	player.visible = true


func _enter_city_start() -> void:
	var br: String = player.base_race()
	var start: String = "hospedaria" if br == "humano" else "enclave_" + br
	var pos := Vector2(1350, 1200)
	for b in W.BUILDINGS:
		if b["id"] == start:
			pos = CityScript.door_point(b) + Vector2(-85, 45)     # ao lado de quem mora ali
	if W.BUILDINGS.any(func(b): return Rect2(CityScript.cell_origin(b["cell"]) + b["rect"].position, b["rect"].size).grow(18.0).has_point(pos)):
		pos += Vector2(85, 0)
	_enter_city(pos)
	show_message("VELGARD")


func _enter_city(pos := Vector2.ZERO) -> void:
	close_menu()
	_clear_world()
	mode = "city"
	city_flags = {}
	city.build()
	arena = Rect2(Vector2.ZERO, city.size)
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
	mundo.cidade()
	som.tocar_musica("musica_cidade")
	ficha.frascos = frascos_por_andar()
	state = "playing"
	tip("cidade")
	salvar()


func _enter_labyrinth(salvo := {}) -> void:
	close_menu()
	mode = "labyrinth"
	_build_floor(salvo)
	mundo.labirinto(floor_num)
	som.tocar_musica("musica_labirinto")
	state = "playing"
	if salvo.is_empty():
		show_message("FENDA - ANDAR %d" % floor_num if is_boss_floor() else "ANDAR %d" % floor_num)
		salvar()
	tip("labirinto")
	if is_boss_floor():
		tip("guardiao")


func _enter_training() -> void:
	close_menu()
	_clear_world()
	mode = "training"
	arena = Rect2(WALL, WALL, TRAIN_W - WALL * 2.0, TRAIN_H - WALL * 2.0)
	_make_room_walls(TRAIN_W, TRAIN_H)
	_place_player(Vector2(TRAIN_W, TRAIN_H) / 2.0)
	floor_seed = 99
	story.reset_rune()
	mundo.treino()
	som.tocar_musica("musica_cidade")
	state = "playing"
	show_message("CAMPO DE TREINO")
	tip("treino")


func _leave_training() -> void:
	var pos := Vector2.ZERO
	for b in W.BUILDINGS:
		if b["id"] == "treino":
			pos = CityScript.door_point(b) + Vector2(0, 30)
	_enter_city(pos)


func _make_room_walls(w: float, h: float) -> void:
	_make_wall(Rect2(0, 0, w, WALL))
	_make_wall(Rect2(0, h - WALL, w, WALL))
	_make_wall(Rect2(0, 0, WALL, h))
	_make_wall(Rect2(w - WALL, 0, WALL, h))


func is_boss_floor() -> bool:
	return floor_num % BOSS_EVERY == 0 or floor_num == StoryScript.FINAL_FLOOR


## salvo: partida carregada; o mesmo andar volta igual (a semente refaz as paredes).
func _build_floor(salvo := {}) -> void:
	_clear_world()
	if salvo.is_empty():
		rng.randomize()
		floor_seed = rng.randi()
	rng.seed = floor_seed
	var full := MazeScript.size() + Vector2(WALL, WALL) * 2.0
	arena = Rect2(Vector2(WALL, WALL), MazeScript.size())
	_make_room_walls(full.x, full.y)

	maze = MazeScript.new()
	maze.build(rng, arena.position)
	for r in maze.walls:
		pillars.append(r)
		_make_wall(r)
	maze.place_traps(floor_num)

	# poucas tochas: o resto é escuro
	torches.clear()
	for p in pillars:
		if p.size.x > p.size.y and rng.randf() < 0.3:
			torches.append(Vector2(p.get_center().x, p.end.y + 4))
	var tx := 200.0
	while tx < full.x - 100.0:
		torches.append(Vector2(tx, WALL - 6))
		tx += 480.0

	_sortear_covis()
	floor_cleared = false
	explorers_idos = []
	alarme = false
	cacou = false
	if salvo.is_empty():
		memory_charges = 1 + memory_bonus
		memory_bonus = 0
		ficha.frascos = frascos_por_andar() + frascos_extra
		frascos_extra = 0
		_place_player(maze.center(maze.start))
	else:
		covis = []
		for c in salvo["covis"]:
			covis.append(_novo_covil(c["especie"], Vector2i(int(c["cel"][0]), int(c["cel"][1])), c["guardiao"], c["vencido"], int(c["semente"]), c["lembrado"]))
		for i in mini(maze.traps.size(), salvo["armadilhas"].size()):
			maze.traps[i]["found"] = salvo["armadilhas"][i][0]
			maze.traps[i]["used"] = salvo["armadilhas"][i][1]
		explorers_idos = salvo["idos"]
		alarme = salvo["alarme"]
		memory_charges = int(salvo["memoria"])
		_place_player(Vector2(salvo["pos"][0], salvo["pos"][1]))
	_spawn_companions()
	story.spawn_explorers()
	rng.randomize()
	if not salvo.is_empty() and salvo["limpo"]:
		floor_cleared = true
		_spawn_portal()


func _novo_covil(especie: String, cel: Vector2i, guardiao: bool, vencido: bool, semente: int, lembrado: bool) -> Dictionary:
	return {"especie": especie, "cel": cel, "pos": maze.center(cel) + Vector2(0, -58), "guardiao": guardiao, "vencido": vencido, "semente": semente, "lembrado": lembrado}


## Quem mora neste andar. Espécie já vencida não volta na mesma partida, se houver outra.
func _sortear_covis() -> void:
	var todos: Array = Catalogo.do_andar(mini(floor_num, StoryScript.FINAL_FLOOR))
	var guardioes := todos.filter(func(m): return m["guardiao"])
	var comuns := todos.filter(func(m): return not m["guardiao"] and not ficha.vitorias.has(m["id"]))
	if comuns.is_empty():
		comuns = todos.filter(func(m): return not m["guardiao"])
	var quem := []
	quem.append(comuns.pop_at(rng.randi() % comuns.size()))
	if is_boss_floor() and not guardioes.is_empty():
		quem.append(guardioes[rng.randi() % guardioes.size()])
	elif floor_num > 1 and not comuns.is_empty():
		quem.append(comuns[rng.randi() % comuns.size()])
	# becos longe do começo e longe um do outro; a porta fica na parede de cima
	var becos: Array = maze.dead_ends().filter(func(c): return not maze.open[c].has(c + Vector2i.UP) and (c - maze.start).length() > 3.0)
	if becos.size() < quem.size():
		becos = maze.dead_ends()
	covis = []
	for m in quem:
		var melhor: Vector2i = becos[rng.randi() % becos.size()]
		for i in 12:
			var c: Vector2i = becos[rng.randi() % becos.size()]
			if covis.is_empty() or (c - covis[0]["cel"]).length() > (melhor - covis[0]["cel"]).length():
				melhor = c
		becos.erase(melhor)
		covis.append(_novo_covil(m["id"], melhor, m["guardiao"], false, rng.randi(), false))


## O que a porta do covil conta de longe.
func rastro_de(cv: Dictionary) -> String:
	if cv["lembrado"] or saber.conhece(cv["especie"]):
		return Catalogo.monstro(cv["especie"])["nome"]
	return Catalogo.monstro(cv["especie"])["rastro"]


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
	message_t -= delta
	# o tempo da cidade só corre fora do Labirinto (e não durante menus)
	if mode in ["city", "training"] and state in ["playing", "chat", "notebook"]:
		_update_clock(delta)
	if state == "playing" and mode in ["city", "labyrinth"] and (pending_hunt or hunted or suspicion >= 100.0):
		_trigger_hunt()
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
	if mode in ["city", "labyrinth", "training", "covil"] and mundo.visible:
		mundo.atualizar(delta)
	if demo:
		_update_demo(delta)
	hud.queue_redraw()


func _update_floor(delta: float) -> void:
	maze.update_traps(delta, self)
	if state != "playing":
		return
	interact_target = null
	for cv in covis:
		if not cv["vencido"] and cv["pos"].distance_to(player.global_position) < 85.0:
			interact_target = cv
	for x in get_tree().get_nodes_in_group("explorers"):
		if not x.is_queued_for_deletion() and x.global_position.distance_to(player.global_position) < 70.0:
			interact_target = x


func _update_training(delta: float) -> void:
	interact_target = {"circulo": true} if player.global_position.distance_to(TREINO_CIRCULO) < 95.0 else null
	story.update_rune(delta)


func _update_city() -> void:
	var d: Dictionary = city.district_at(player.global_position)
	district_name = d["name"]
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
	if not interact_target is Dictionary:
		return ""
	if interact_target.has("circulo"):
		return "[E] Chamar uma ilusão"
	if interact_target.has("especie"):
		return "[E] Entrar no covil"
	if interact_target.has("gate"):
		return "[E] Portal do Labirinto"
	return "[E] Entrar: " + String(interact_target["building"]["name"])


func _interact() -> void:
	if interact_target == null or not is_instance_valid(interact_target) and not interact_target is Dictionary:
		return
	som.tocar("clique")
	if interact_target is Dictionary:
		if interact_target.has("circulo"):
			_menu_ilusoes()
		elif interact_target.has("especie"):
			_porta_covil(interact_target)
		elif interact_target.has("gate"):
			_building_action("gate")
		else:
			_building_action(interact_target["building"]["action"])
	elif mode == "labyrinth":
		story.talk(interact_target)
	else:
		open_chat(interact_target.npc_id)


# ---------------------------------------------------------------- covis e lutas

func _porta_covil(cv: Dictionary) -> void:
	var m: Dictionary = Catalogo.monstro(cv["especie"])
	var conhece: bool = saber.conhece(cv["especie"])
	var txt := "Rastro: %s." % m["rastro"]
	if conhece:
		txt += "\n\nVocê já viu isto antes, nesta vida ou em outra."
	if cv["lembrado"]:
		txt += "\n\nMEMÓRIA: %s" % m["dica"]
		for p in m["partes"]:
			if p["fraca"]:
				txt += "\nPonto fraco: %s." % p["nome"]
	if cv["guardiao"]:
		txt += "\n\nO ar pesa. Aqui mora um GUARDIÃO."
	if alarme:
		txt += "\n\nO sino da armadilha ainda ecoa: ele está acordado e furioso."
	txt += "\n\n%s  Frascos: %d.\nDepois de entrar, só um dos dois sai." % [health_feel(), ficha.frascos]
	open_menu(String(m["nome"]).to_upper() if conhece or cv["lembrado"] else "UM COVIL", txt, [["Entrar", _lutar_covil.bind(cv)], ["Voltar", close_menu]])


func _lutar_covil(cv: Dictionary) -> void:
	luta_salva = {"i": covis.find(cv)}
	luta_dados = cv
	_iniciar_luta(Catalogo.monstro(cv["especie"]), "covil", floor_num, int(cv["semente"]), _depois_da_luta, alarme)
	alarme = false
	tip("covil")


func _iniciar_luta(m: Dictionary, motivo: String, andar: int, semente: int, depois: Callable, fase2 := false) -> void:
	close_menu()
	close_chat()
	luta_modo = mode
	luta_depois = depois
	mode = "covil"
	interact_target = null
	covil.comecar(m, motivo, andar, semente, fase2)
	mundo.covil(covil.c, andar)
	som.tocar_musica("musica_luta")
	som.tocar("rugido")
	state = "playing"
	show_message(String(m["nome"]).to_upper())
	if motivo in ["covil", "cacar"]:
		saber.ficha(m["id"])["vistas"] = int(saber.ficha(m["id"])["vistas"]) + 1
		saber.guardar()
	salvar()


## Fim da luta: anota o que se aprendeu, dá a recompensa e volta para onde estava.
func _on_luta_acabou(r: String) -> void:
	var c = covil.c
	var motivo: String = covil.motivo
	var id: String = covil.especie
	var m: Dictionary = c.m.f
	var ajuda: bool = covil.ajudado
	if motivo in ["covil", "cacar"]:
		saber.anotar_golpes(id, c.vistos.keys())
	if r == "morreu":
		var golpe: String = c.ultimo_golpe
		var como := ""
		for a in m["ataques"]:
			if a["nome"] == golpe:
				como = Essencias.COMO.get(a["forma"]["t"], "")
		causa_morte = {"quem": m["nome"], "nome": golpe, "como": como, "dica": m["dica"]}
		if motivo in ["covil", "cacar"]:
			saber.ficha(id)["mortes"] = int(saber.ficha(id)["mortes"]) + 1
		player.hp = 0.0
		_on_player_died()      # a cena da luta fica ao fundo da tela de morte
		return
	if not c.treino:
		player.hp = maxf(1.0, c.h.vida)
		ficha.frascos = c.h.frascos
	var sem_dano: bool = c.golpes_sofridos == 0
	covil.encerrar()
	luta_salva = {}
	mode = luta_modo
	match mode:
		"labyrinth":
			mundo.labirinto(floor_num)
			som.tocar_musica("musica_labirinto")
		"city":
			mundo.cidade()
			som.tocar_musica("musica_cidade")
		"training":
			mundo.treino()
			som.tocar_musica("musica_cidade")
		_:
			mundo.apagar()
			som.tocar_musica("musica_labirinto")
	match motivo:
		"covil", "cacar":
			_recompensa(m, sem_dano, ajuda, motivo == "cacar")
		"cacador":
			hunted = false
			pending_hunt = false
			suspicion = 60.0
			player.stones += 50
			_ganhar_vivencia(60)
			salvar()
			open_menu("VOCÊ DESPISTOU A ORDEM", "O caçador cai de joelhos e some entre as sombras, deixando a bolsa para trás: 50 pedras.\n\nOs outros vão demorar a mandar alguém. Por enquanto.", [["Continuar", luta_depois]])
		"duelo":
			luta_depois.call(r)
		_:
			show_message("A ilusão se desfaz" if r == "venceu" else "Você cai, e a ilusão some")
			state = "playing"


func _ganhar_vivencia(v: int) -> String:
	var antes: int = ficha.espacos()
	var n: int = ficha.ganhar_vivencia(v)
	player.recalc()
	if n == 0:
		return ""
	return "\n\nVocê ficou mais forte: +%d de vida, +%d de fôlego." % [5 * n, 3 * n] + ("\nSeu corpo aguenta mais uma essência." if ficha.espacos() > antes else "")


func _recompensa(m: Dictionary, sem_dano: bool, ajuda: bool, repetido: bool) -> void:
	var id: String = m["id"]
	kills += 1
	var bf: Dictionary = saber.ficha(id)
	bf["ajuda"] = ajuda and (int(bf["vencido"]) == 0 or bool(bf["ajuda"]))
	bf["vencido"] = int(bf["vencido"]) + 1
	saber.guardar()
	var g: Dictionary = ficha.registrar_vitoria(id, sem_dano, rng.randf(), repetido)
	var pedras := 0
	if not repetido:
		luta_dados["vencido"] = true
		pedras = 200 if m["guardiao"] else int((40 + 4 * floor_num) * rng.randf_range(0.85, 1.15))
		pedras = int(pedras * (1.0 + float(player.atributos().get("pedras", 0.0))))
	player.stones += pedras
	var txt := "%s não se levanta mais." % m["nome"]
	if sem_dano:
		txt += "\nEle não te acertou nenhuma vez."
	txt += "\n\n+%d pedras mágicas  ·  +%d de Vivência" % [pedras, int(g["vivencia"])]
	txt += _ganhar_vivencia(int(g["vivencia"]))
	if g["essencia"] or bool(diff["eco_garantido"]):
		if player.can_absorb():
			pendentes.append(["essencia", id])
		else:
			player.stones += 40
			txt += "\n\nA essência se aproxima e recua: seu corpo a rejeita. Você a prende num frasco, que vale 40 pedras."
	if m["guardiao"] and not repetido:
		rotas.cont["guardioes"] += 1
		story.add_reputation(12)
		add_suspicion(10.0, "")
		pendentes.append(["crescer"])
	elif not repetido:
		story.add_reputation(3)
	salvar()
	open_menu("VITÓRIA", txt, [["Continuar", _proximo_pendente.bind(luta_depois)]])


## Recompensas ficam salvas até serem vistas.
func _proximo_pendente(depois: Callable) -> void:
	if pendentes.is_empty():
		salvar()
		depois.call()
		return
	var x: Array = pendentes[0]
	var segue := _pendente_visto.bind(depois)
	if x[0] == "essencia":
		if settings["tutorial"] and not tut_seen.has("essencia"):
			tut_seen["essencia"] = true
			open_menu("UMA ESSÊNCIA", "O que sobrou do monstro flutua à sua frente. Absorver dá atributos, uma passiva e um poder para usar em luta.\n\nVocê escolhe a cor, e a cor decide o poder. Dá para carregar poucas: escolha com calma.", [["Olhar de perto", essencias.oferecer.bind(x[1], segue)]])
		else:
			essencias.oferecer(x[1], segue)
	else:
		_offer_growth(segue)


func _pendente_visto(depois: Callable) -> void:
	pendentes.pop_front()
	_proximo_pendente(depois)


func _depois_da_luta() -> void:
	close_menu()
	if mode == "labyrinth" and not floor_cleared and covis.all(func(cv): return cv["vencido"]):
		floor_cleared = true
		_spawn_portal()
		salvar()


## Duelos da história: ninguém morre.
func comecar_duelo(nome: String, ao_vencer: Callable, ao_perder: Callable) -> void:
	var m: Dictionary = Catalogo.CACADOR.duplicate(true)
	m["nome"] = nome
	m["dica"] = "Ele luta como gente: não repita o mesmo golpe."
	var velho := nome.begins_with("Chefe")
	m["vida_mult"] = 0.75 if velho else 0.5
	var drac := nome.begins_with("Vorkhal")
	m["corpo"] = {"plano": "bipe", "cor": "4f7a68" if drac else "a8774e", "cor2": "ffd27a" if drac else "7a2f22", "escala": 1.1 if velho else 1.0, "extras": ["chifres"] if drac else ["espada"]}
	var nomes := ["Golpe largo", "Machado lançado", "Carga", "Terra partida"]
	for i in 4:
		m["ataques"][i]["nome"] = nomes[i]
	_iniciar_luta(m, "duelo", floor_num if velho else 1, rng.randi(), func(r): (ao_vencer if r == "venceu" else ao_perder).call())


func _menu_ilusoes() -> void:
	var l: Array = Catalogo.lista().filter(func(m): return saber.conhece(m["id"]) and int(m["andar"]) <= maxi(floor_num, 1))
	for id in ["touro_cinza", "javali_espinhos", "sineira"]:
		if not saber.conhece(id):
			l.append(Catalogo.monstro(id))
	var ops := []
	for m in l:
		ops.append(["%s  (andar %d)" % [m["nome"], int(m["andar"])], _iniciar_luta.bind(m, "treino", int(m["andar"]), rng.randi(), close_menu)])
	ops.append(["Voltar", close_menu])
	open_menu("CÍRCULO DAS ILUSÕES", "%s\n\nFenrik: \"Escolha contra o quê. Aqui dói, mas não mata. O treino te leva até a metade do caminho; o resto, só sangrando dentro do Portal!\"" % mastery_feel(), ops)


func _random_spawn_pos() -> Vector2:
	for i in 80:
		var p: Vector2 = maze.random_point(30.0)
		var d := p.distance_to(player.global_position)
		if d > 380.0 and d < 1100.0 and is_walkable(p):
			return p
	return maze.exit_point()


func _spawn_pickup(pos: Vector2, kind: String, value: int) -> Node:
	var pk = PickupScript.new()
	pk.main = self
	pk.kind = kind
	pk.value = value
	pk.position = pos
	world.add_child(pk)
	return pk


func _spawn_portal() -> void:
	var portal = PortalScript.new()
	portal.main = self
	portal.position = maze.exit_point()
	world.add_child(portal)
	for p in get_tree().get_nodes_in_group("pickups"):
		p.force_magnet = true
	som.tocar("sino")
	show_message("Os covis estão vazios. Um portal se abriu num canto do Labirinto")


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
	som.tocar("clique", 0.7)
	var cb: Callable = o[1]
	cb.call()


func close_menu() -> void:
	menu_layer.visible = false
	current_options = []
	state = "playing"
	# a tecla que fechou o menu não vira golpe
	for a in ["attack", "dodge", "eco1", "eco2", "eco3"]:
		Input.action_release(a)


func _offer_growth(depois: Callable) -> void:
	var info: Dictionary = player.growth_info()
	var pool: Array = info["options"].keys().filter(func(k): return not player.growth.has(k))
	if player.growth.size() >= int(info["max"]) or pool.is_empty():
		depois.call()
		return
	pool.shuffle()
	var opts := []
	for i in mini(3, pool.size()):
		var m: Dictionary = info["options"][pool[i]]
		opts.append(["%s: %s" % [m["name"], m["desc"]], _take_growth.bind(pool[i], depois)])
	open_menu(info["title"], "%s\n\n(%d de %d)" % [info["intro"], player.growth.size() + 1, int(info["max"])], opts)


func _take_growth(id: String, depois: Callable) -> void:
	player.growth.append(id)
	player.recalc()
	som.tocar("essencia")
	show_message("Novo poder: %s" % player.growth_info()["options"][id]["name"])
	depois.call()


func texto_atributos(d: Dictionary) -> String:
	return Essencias.atributos(d)


# ---------------------------------------------------------------- acampamento no Labirinto

func enter_portal() -> void:
	if state != "playing" or not floor_cleared:
		return
	som.tocar("magia")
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
	acampado = true
	state = "menu"
	salvar()
	var p = player
	var potion_cost := 30 + floor_num * 8
	var text := "Você atravessou o portal e montou acampamento.\n\n%s   Pedras mágicas: %d   Frascos no próximo andar: %d\n%s" % [health_feel(), p.stones, frascos_por_andar() + frascos_extra, party_text()]
	text += "\n%s\n%s" % [mastery_feel(), suspicion_feel()]
	if pending_hunt:
		text += "\n\nOS CAÇADORES SABEM QUEM VOCÊ É. Eles virão atrás de você, aqui ou na cidade."
	var opts := [
		["Descer para o andar %d" % (floor_num + 1), _descend],
		["Cuidar das essências", essencias.abrir.bind(_open_camp, true), not ficha.essencias.is_empty()],
		["Poção de vida, cura tudo (%d pedras)" % potion_cost, _camp_potion.bind(potion_cost), p.stones >= potion_cost and p.hp < p.max_hp - 0.5],
		["Mais um frasco para o próximo andar (%d pedras)" % potion_cost, _camp_frasco.bind(potion_cost), p.stones >= potion_cost and frascos_extra < 2],
	]
	for cv in covis:
		if not cv["guardiao"]:
			opts.append(["Caçar de novo: %s (uma vez, pouca Vivência)" % Catalogo.monstro(cv["especie"])["nome"], _cacar_de_novo.bind(cv), not cacou])
	opts.append(["Voltar para Velgard pelo portal de retorno", _return_to_city])
	if settings["tutorial"] and not tut_seen.has("acampamento"):
		tut_seen["acampamento"] = true
		text += "\n\n(DICA: descer mais dá mais recompensa, mas a noite no acampamento só cura um pouco. Ao voltar, você chega a Velgard na mesma hora em que entrou e o Portal se fecha atrás de você.)"
	open_menu("ACAMPAMENTO", text, opts)


func _camp_frasco(cost: int) -> void:
	player.stones -= cost
	frascos_extra += 1
	_open_camp()


func _cacar_de_novo(cv: Dictionary) -> void:
	cacou = true
	_iniciar_luta(Catalogo.monstro(cv["especie"]), "cacar", floor_num, rng.randi(), _open_camp)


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
	salvar()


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
	acampado = true
	ficha.andares += 1
	ficha.descansar()
	player.heal(player.max_hp * 0.3, false)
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
		delta_s *= _peso_suspeita()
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
	rotas.cont["reunioes"] += 1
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
				suspicion = clampf(suspicion + 35.0 * _peso_suspeita(), 0.0, 100.0)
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
			var opts := [["Treinar contra ilusões", _enter_training]]
			if p.race == "humano" and _aceitam_aprendiz():
				opts.append(["Pedir a Fenrik para te treinar como GUERREIRO", _confirm_profession.bind("humano_guerreiro")])
			opts.append(["Voltar", close_menu])
			open_menu("CAMPO DE TREINO",
				"Fenrik grita ordens para os novatos.\n\nNo círculo, ilusões tomam a forma dos monstros que você já viu. Você não morre aqui, mas também não ganha pedras nem essências.\n\n%s" % mastery_feel(), opts)
		"tower":
			var opts := []
			var text := "Prateleiras de grimórios até o teto e cheiro de cera queimada.\nMestre Aldric te olha por cima dos óculos."
			if p.race == "humano":
				text += "\n\n— Quer estudar magia? Um aviso: quem se torna mago nunca mais consegue absorver essências."
				opts.append(["Estudar como MAGO", _confirm_profession.bind("humano_mago"), ficha.essencias.is_empty() and _aceitam_aprendiz()])
				if not ficha.essencias.is_empty():
					text += "\n— E o seu corpo já carrega essências. Apague-as na Capela do Esquecimento antes."
			elif p.base_race() == "humano":
				text += "\n\n— Você já escolheu o seu caminho."
			else:
				text += "\n\n— A Torre ensina humanos. Seu povo tem os próprios caminhos."
			opts.append(["Voltar", close_menu])
			open_menu("TORRE ARCANA", text, opts)
		"palace":
			story.palace(rotas.opcoes("palace"))
		"prison":
			story.prison()
		"library":
			var opts := []
			for b in W.BOOKS:
				opts.append(["Ler: %s" % b["title"], _read_book.bind(b)])
			opts.append(["Comprar um livro em branco para anotações - 15 pedras", _buy_notebook, not has_notebook and p.stones >= 15])
			if story.reputation >= StoryScript.NEED_ARCHIVE:
				opts.append(["Pedir para ver a estante trancada", story.archive])
			opts.append_array(rotas.opcoes("library"))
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
			_loja_grau("FORJA", "Brasas e marteladas. Tharos vira a sua arma contra a luz.", "Afiar sua arma: +8% de dano", "forja", forja_grau, action)
		"armor":
			_loja_grau("ARMEIRO", "Couraças penduradas nas paredes.", "Reforçar a armadura: +12 de vida", "armadura", armadura_grau, action)
		"temple":
			var opts := [
				["Doar 40 pedras (as pessoas falam bem de quem doa)", _shop_buy.bind("doacao", 40, action), p.stones >= 40 and suspicion > 0.0],
				["Rezar (cura um pouco, uma vez por visita)", _city_once.bind("rezar", action), not city_flags.has("rezar")],
			]
			var text := "Velas e cânticos. Doações acalmam as línguas da cidade.\n\n%s   Pedras: %d" % [suspicion_feel(), p.stones]
			if p.race == "humano":
				opts.append(["Consagrar-se como CLÉRIGO", _confirm_profession.bind("humano_clerigo"), ficha.essencias.is_empty() and _aceitam_aprendiz()])
				text += "\n\nIrmã Celeste: \"A Aurora aceita servos. Mas a fé não divide o corpo com essências.\""
			opts.append(["Voltar", close_menu])
			open_menu("TEMPLO DA AURORA", text, opts)
		"chapel":
			essencias.capela(close_menu)
		"tavern":
			open_menu("TAVERNA CANECO QUEBRADO", "Cheiro de cerveja e histórias exageradas.\n\n%s" % suspicion_feel(),
				[["Beber e agir como um %s típico" % p.rd["name"].to_lower(), _city_once.bind("taverna", action), not city_flags.has("taverna") and suspicion > 0.0],
				["Passar umas horas ouvindo histórias (o tempo passa)", _pass_time.bind(180.0, action)],
				["Voltar", close_menu]])
		"inn":
			var opts := [
				["Dormir até de manhã (cura tudo) - 10 pedras", _sleep.bind("manha"), p.stones >= 10],
				["Dormir até o Portal abrir (cura tudo) - 10 pedras", _sleep.bind("portal"), p.stones >= 10 and not portal_open()],
				["Cuidar das essências", essencias.abrir.bind(_building_action.bind(action), true), not ficha.essencias.is_empty()],
				["Voltar", close_menu],
			]
			open_menu("HOSPEDARIA", "Uma cama de verdade. Pela janela, é %s.\n\n%s   Pedras: %d" % [period_name(), health_feel(), p.stones], opts)
		"blackmarket":
			open_menu("MERCADO NEGRO", "Ninguém faz perguntas aqui. Ninguém dá garantias também.\n\nPedras: %d" % p.stones,
				[["Pergaminho de memória (+1 Memória no próximo andar) - 60 pedras", _shop_buy.bind("pergaminho", 60, action), p.stones >= 60],
				["Essência sem procedência (aleatória) - 150 pedras", _essencia_suspeita, p.stones >= 150 and p.can_absorb()],
				["Voltar", close_menu]])
		"masked":
			var opts: Array = rotas.opcoes("masked")
			opts.append(["Sentar-se à mesa redonda", _mesa_mascarada, not city_flags.has("mascarados")])
			opts.append(["Voltar", close_menu])
			open_menu("PORÃO SEM NOME", "Três batidas, uma pausa, uma batida. A porta abre sozinha." + ("\n\nA mesa está vazia por hoje. Volte depois de descer ao Labirinto, ou outro dia." if city_flags.has("mascarados") else ""), opts)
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
			opts.append_array(rotas.opcoes("ministry"))
			opts.append(["Sair depressa", close_menu])
			open_menu("MINISTÉRIO DA ORDEM", "Corredores cinzentos. Retratos de espíritos malignos executados nas paredes.\nUm funcionário te encara: — Algo a declarar?", opts)
		_:
			if action.begins_with("home_"):
				var race := action.substr(5)
				if race == p.base_race():
					_menu_lar(action)
				else:
					open_menu("TERRITÓRIO DE OUTRO CLÃ", "Olhares desconfiados te seguem. Você não pertence a este lugar.", [["Voltar", close_menu]])


## Seu povo: onde a rota da raça acontece.
func _menu_lar(action: String) -> void:
	var opts: Array = rotas.opcoes(action)
	opts.append(["Descansar com os seus (cura tudo, acalma as línguas; uma vez por visita)", _city_once.bind("lar", action), not city_flags.has("lar")])
	opts.append(["Cuidar das essências", essencias.abrir.bind(_menu_lar.bind(action), true), not ficha.essencias.is_empty()])
	opts.append(["Voltar", close_menu])
	open_menu("SEU POVO", "Seu povo te recebe. Aqui você precisa parecer exatamente quem o dono deste corpo era.\n\n%s" % rotas.texto_rota(), opts)


func _mesa_mascarada() -> void:
	city_flags["mascarados"] = true
	_open_masked_meeting(_building_action.bind("masked"))


func _aceitam_aprendiz() -> bool:
	return clock >= rotas.sem_profissao_ate


func _loja_grau(titulo: String, fala: String, oferta: String, item: String, grau: int, action: String) -> void:
	var opts := []
	if grau < PRECO_GRAU.size():
		opts.append(["%s (%d pedras)" % [oferta, PRECO_GRAU[grau]], _shop_buy.bind(item, PRECO_GRAU[grau], action), player.stones >= PRECO_GRAU[grau]])
	else:
		fala += "\n\n— Não há mais nada que eu possa fazer por isso."
	opts.append(["Voltar", close_menu])
	open_menu(titulo, "%s\n\nGrau atual: %d de %d   Pedras: %d" % [fala, grau, PRECO_GRAU.size(), player.stones], opts)


func _essencia_suspeita() -> void:
	player.stones -= 150
	var l: Array = Catalogo.lista().filter(func(m): return int(m["andar"]) <= maxi(2, floor_num) and not m["guardiao"] and not ficha.tem(m["id"]))
	pendentes.append(["essencia", l[rng.randi() % l.size()]["id"]])
	salvar()
	_proximo_pendente(_building_action.bind("blackmarket"))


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
	mundo.por_heroi(r, false)
	ring_fx(player.global_position, 140.0, Color(1.0, 0.9, 0.5))
	note("Virei %s. Q: %s, E: %s." % [W.RACES[r]["name"], Armas.HABILIDADES[r]["q"]["nome"], Armas.HABILIDADES[r]["e"]["nome"]])
	open_menu("UM NOVO CAMINHO", "Você agora é %s.\n\nQ: %s   ·   E: %s\n\n%s" % [W.RACES[r]["name"], Armas.HABILIDADES[r]["q"]["nome"], Armas.HABILIDADES[r]["e"]["nome"], W.RACES[r]["desc"]],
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
	salvar()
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
			player.camp_bonus["dano_pct"] = float(player.camp_bonus.get("dano_pct", 0.0)) + 0.08
			forja_grau += 1
			som.tocar("armadura")
		"armadura":
			player.camp_bonus["vida"] = float(player.camp_bonus.get("vida", 0.0)) + 12.0
			armadura_grau += 1
			som.tocar("armadura")
		"doacao":
			suspicion = clampf(suspicion - 20.0, 0.0, 100.0)
			story.add_reputation(2)
		"pergaminho":
			memory_bonus += 1
	player.recalc()
	salvar()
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


func _denounce(npc_id: String) -> void:
	player.stones += 100
	suspicion = clampf(suspicion - 30.0, 0.0, 100.0)
	story.add_reputation(6)
	for n in get_tree().get_nodes_in_group("npcs"):
		if n.npc_id == npc_id:
			n.queue_free()
	npc_memory[npc_id]["revealed"] = false
	npc_secret[npc_id] = "executado"
	rotas.cont["denuncias"] += 1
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


# ---------------------------------------------------------------- morte e recorde

func _on_player_died() -> void:
	state = "dead"
	chat.visible = false
	menu_layer.visible = false
	Engine.time_scale = 1.0
	som.tocar_musica("")
	som.tocar("morte")
	death_time = Time.get_ticks_msec()
	death_cause = "cacadores" if hunted else ""
	saber.dados["mortes"] = int(saber.dados["mortes"]) + 1
	_save_best()
	saber.apagar_partida()


func _save_best() -> void:
	best_floor = maxi(best_floor, floor_num)
	saber.dados["recorde"] = best_floor
	saber.guardar()


# ---------------------------------------------------------------- espírito maligno

func _peso_suspeita() -> float:
	return float(diff["desconfianca"]) * maxf(0.2, 1.0 + float(player.atributos().get("susp", 0.0)))


func add_suspicion(v: float, reason := "") -> void:
	if v > 0.0:
		v *= _peso_suspeita()
	suspicion = clampf(suspicion + v, 0.0, 100.0)
	if v > 0.0 and reason != "":
		show_message("Olhares desconfiados (%s)" % reason)
	if suspicion >= 30.0 and mode in ["city", "labyrinth"]:
		tip("suspeita")


## Ao chegar ao limite, um caçador de espíritos vem sozinho, e a luta é de verdade.
func _trigger_hunt() -> void:
	hunted = true
	pending_hunt = false
	suspicion = 100.0
	som.tocar("sino")
	var txt := "A rua esvazia de repente. No fim dela, uma capa cinza." if mode == "city" else "Passos que param quando você para. Uma capa cinza sai do escuro."
	open_menu("O MINISTÉRIO DA ORDEM TE ENCONTROU", txt + "\n\n— Espírito maligno — diz o caçador, sem raiva nenhuma. — Acabou.\n\n%s  Frascos: %d." % [health_feel(), ficha.frascos],
		[["Lutar", _iniciar_luta.bind(Catalogo.CACADOR, "cacador", floor_num, rng.randi(), close_menu)]])
	tip("cacadores")


## Memória do Jogador: o que você lembra de ter jogado. Ajuda muito, mas levanta suspeita.
func use_memory() -> void:
	if state != "playing" or mode != "labyrinth":
		return
	if memory_charges <= 0:
		show_message("Sua memória não traz mais nada deste andar")
		return
	memory_charges -= 1
	som.tocar("magia")
	ring_fx(player.global_position, 90.0, Color(0.6, 0.4, 1.0))
	maze.reveal_traps()
	# um caçador disfarçado no seu grupo vê você "sabendo demais"
	for c in party:
		if not bool(c.get("merc", false)) and npc_secret.get(c["id"], "") == "cacador":
			add_suspicion(20.0, "%s viu" % c["name"])
	var guardiao := false
	for cv in covis:
		if not cv["vencido"]:
			cv["lembrado"] = true
			guardiao = guardiao or cv["guardiao"]
	chest = _spawn_pickup(_random_spawn_pos(), "chest", 0)
	show_message("MEMÓRIA: você sabe quem mora aqui... e onde havia um baú")
	add_suspicion(25.0 if guardiao else 15.0, "conhecimento proibido" if not party.is_empty() else "")
	salvar()


func open_chest(pk: Node) -> void:
	var pos: Vector2 = pk.global_position
	pk.queue_free()
	chest = null
	som.tocar("quebra", 0.6)
	var total := 25 + floor_num * 6
	for i in 5:
		_spawn_pickup(pos, "stone", int(ceil(total / 5.0)))
	_spawn_pickup(pos, "heal", 20)
	float_text(pos, "BAÚ ABERTO!", Color(1, 0.85, 0.3), 34)


# ---------------------------------------------------------------- efeitos

func shake(amount: float) -> void:
	mundo.tremer(amount)


## Ponto do chão embaixo do mouse, nas coordenadas do jogo.
func mira_mouse() -> Vector2:
	return mundo.mira(get_viewport().get_mouse_position())


func show_message(text: String) -> void:
	message = text
	message_t = 2.5


func float_text(pos: Vector2, text: String, col: Color, size: int) -> void:
	mundo.texto(mundo.v3(pos, 1.3), text, col, size)


func ring_fx(pos: Vector2, radius: float, col: Color) -> void:
	mundo.anel(pos, radius, col)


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
			_enter_training()
		_:
			_gen_names()
			name_known = true
			player.stones = 300
			add_to_party("taren")
			add_to_party("merc_vess")
			entry_clock = clock
			_enter_labyrinth()


func _update_demo(delta: float) -> void:
	demo_t += delta
	demo_step_t += delta
	if mode == "labyrinth" and state == "playing":
		_demo_anda()
	if mode == "labyrinth" and demo_t > 6.0 and not demo_memory_used and state == "playing":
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
				_open_config("nova")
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
	if mode in ["labyrinth", "training", "covil"]:
		for m in [2.0, 4.0, 8.0, 12.0, 16.0, 20.0, 25.0, 30.0, 40.0, 50.0, 60.0, 75.0]:
			var key := "t%02d_%s" % [int(m), mode]
			if demo_t >= m and not demo_shot_done.has(key):
				demo_shot_done[key] = true
				_shot(key)
	if mode == "training" and state == "playing" and demo_step == 0:
		demo_step = 1
		demo_step_t = 0.0
		_iniciar_luta(Catalogo.monstro("touro_cinza"), "treino", 1, 5, close_menu)
	if mode == "training" and demo_step_t > 6.0 and state == "playing":
		_shot("training_end")
		print("[DEMO] maestria apos treino: %.1f" % player.mastery)
		demo_step_t = 0.0
		_leave_training()
		demo_step = 99
	if demo_t > demo_fim:
		print("[DEMO] quadros por segundo: %d" % Engine.get_frames_per_second())
		print("[DEMO] fim. modo=%s andar=%d nivel=%d maestria=%.1f suspeita=%.0f" % [mode, floor_num, ficha.nivel, player.mastery, suspicion])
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


## Vai pelos corredores até o covil (ou o portal) e entra.
func _demo_anda() -> void:
	var alvo: Vector2 = maze.exit_point()
	for cv in covis:
		if not cv["vencido"]:
			alvo = cv["pos"] + Vector2(0, 30)
			break
	var to: Vector2 = maze.next_point(player.global_position, alvo) - player.global_position
	demo_move = to.normalized() if to.length() > 6.0 else Vector2.ZERO
	if interact_target is Dictionary and interact_target.has("especie"):
		_interact()


func _shot(shot_name: String) -> void:
	if demo_dir == "":
		return
	var img := get_viewport().get_texture().get_image()
	img.save_png(demo_dir.path_join(shot_name + ".png"))

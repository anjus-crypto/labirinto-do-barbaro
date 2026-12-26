extends SceneTree
## Joga a partida inteira escolhendo coisas ao acaso, para achar erros de ligação entre as telas.
## godot --headless --fixed-fps 60 --path . -s res://testes/macaco.gd -- --semente 1 --segundos 50

const Saber := preload("res://scripts/saber.gd")
const Robo := preload("res://nucleo/robo.gd")
const FALAS := ["Oi", "Onde fica a Biblioteca?", "Quando o portal abre?", "Você sabe o que é um celular?", "Me conta uma fofoca", "Vem comigo pro Labirinto?", "Tchau"]

var rng := RandomNumberGenerator.new()
var fim_ms := 0
var espera := 0
var menus := {}
var conta := {"partidas": 0, "lutas": 0, "vitorias": 0, "mortes": 0, "finais": 0, "salvou": 0, "maior_andar": 1}
var alvo := {}               # retrato antes de sair, para comparar ao continuar
var falhas := 0
var ultimo := ""
var parado := 0


func _arg(nome: String, padrao: String) -> String:
	var a := OS.get_cmdline_user_args()
	var i := a.find(nome)
	return a[i + 1] if i >= 0 else padrao


func _initialize() -> void:
	var sem := int(_arg("--semente", "1"))
	rng.seed = sem
	seed(sem)
	var pasta := "user://teste_%d/" % sem
	DirAccess.make_dir_recursive_absolute(pasta)
	for f in DirAccess.get_files_at(pasta):
		DirAccess.remove_absolute(pasta + f)
	Saber.pasta = pasta
	fim_ms = Time.get_ticks_msec() + int(float(_arg("--segundos", "50")) * 1000.0)
	change_scene_to_file("res://main.tscn")


func _retrato(m) -> Dictionary:
	return {"raca": m.player.race, "nome": m.char_name, "andar": m.floor_num, "pedras": m.player.stones, "hp": snappedf(m.player.hp, 0.1), "max": snappedf(m.player.max_hp, 0.1),
		"ess": m.ficha.essencias.map(func(e): return "%s %s %d" % [e["id"], e["cor"], int(e["nivel"])]), "nivel": m.ficha.nivel, "viv": int(m.ficha.vivencia), "frascos": m.ficha.frascos,
		"covis": m.covis.map(func(c): return "%s %s" % [c["especie"], c["vencido"]]), "cresc": m.player.growth.duplicate(), "grupo": m.party.size(), "rep": m.story.reputation, "rota": var_to_str(m.rotas.passo),
		"susp": snappedf(m.suspicion, 0.1), "relogio": int(m.clock / 2.0 + 0.2), "caderno": m.notebook_text.length(), "lutando": not m.luta_salva.is_empty()}


func _process(_d: float) -> bool:
	if Time.get_ticks_msec() > fim_ms:
		conta["finais"] = current_scene.saber.dados["finais"].size() if current_scene else 0
		conta["mortes"] = int(current_scene.saber.dados["mortes"]) if current_scene else 0
		print("MACACO ", JSON.stringify(conta), " falhas=", falhas)
		print("MENUS ", ", ".join(menus.keys()))
		quit(1 if falhas > 0 else 0)
		return false
	var m = current_scene
	if m == null or not m.is_node_ready():
		return false
	espera -= 1
	if espera > 0:
		return false
	espera = 2
	conta["maior_andar"] = maxi(conta["maior_andar"], m.floor_num)
	var agora := "%s/%s/%s" % [m.state, m.mode, m.menu_title.text]
	parado = parado + 1 if agora == ultimo else 0
	ultimo = agora
	if parado == 4000:
		falhas += 1
		print("FALHOU: preso em ", agora)
	match String(m.state):
		"title":
			m._menu_titulo()
		"dead":
			espera = 5
			m.skip_title = true
			reload_current_scene()
		"config":
			m.screens._apply_preset(rng.randi() % 4)
			m.screens._confirm_config()
		"race":
			conta["partidas"] += 1
			m.screens.finished.emit("race", m.W.RACE_ORDER[rng.randi() % m.W.RACE_ORDER.size()])
		"menu":
			_menu(m)
		"chat":
			if not m.dialogue.busy and rng.randf() < 0.7:
				m.chat._submit(FALAS[rng.randi() % FALAS.size()])
				espera = 10
			else:
				m.close_chat()
		"notebook":
			m.close_notebook()
		"playing":
			_jogar(m)
	return false


func _menu(m) -> void:
	menus[m.menu_title.text] = true
	var bons := []
	for i in m.current_options.size():
		var o: Array = m.current_options[i]
		if o.size() > 2 and not o[2]:
			continue
		var t := String(o[0])
		if t == "Continuar" and m.menu_title.text == "LABIRINTO DO BÁRBARO":
			m._pick_option(i)
			if not alvo.is_empty():
				_comparar(m)
			return
		if (t.begins_with("Abandonar") or t.begins_with("Nova expedição (apaga")) and rng.randf() < 0.97:
			continue
		bons.append(i)
	if bons.is_empty():
		falhas += 1
		print("FALHOU: menu sem saída: ", m.menu_title.text)
		m.close_menu()
		return
	# as primeiras opções (seguir a história) valem mais que "Voltar"
	var i: int = bons[mini(rng.randi() % bons.size(), rng.randi() % bons.size())]
	m._pick_option(i)


func _comparar(m) -> void:
	var novo := _retrato(m)
	conta["salvou"] += 1
	for k in alvo:
		if str(alvo[k]) != str(novo[k]):
			falhas += 1
			print("FALHOU: ao continuar, %s era %s e voltou %s" % [k, alvo[k], novo[k]])
	alvo = {}


func _jogar(m) -> void:
	if m.mode != "covil" and rng.randf() < 0.02:
		m.salvar()
		alvo = _retrato(m)
		m._ir_ao_titulo()
		espera = 5
		return
	if rng.randf() < 0.05 and m.mode != "covil":
		m._menu_pausa()
		return
	match String(m.mode):
		"covil":
			var c = m.covil.c
			if c == null:
				return
			if m.covil.robo == null:
				conta["lutas"] += 1
				m.covil.robo = Robo.new()
			if c.tempo > 2.0 and c.fim == "" and m.covil.fim_t == 0.0:
				if rng.randf() < 0.94:
					conta["vitorias"] += 1
					c.m.vida = 0.5
					c._perder_vida(0.0)
					c.fim = "venceu"
				else:
					c.h.escudo = 0.0
					c.h.vida = 0.0 if not c.treino else 1.0
		"city":
			m.player.stones += 15
			if rng.randf() < 0.15:
				m.next_open = m.clock + 0.5
			if rng.randf() < 0.3:
				var ns := get_nodes_in_group("npcs")
				if not ns.is_empty():
					m.player.global_position = ns[rng.randi() % ns.size()].global_position + Vector2(30, 0)
			elif rng.randf() < 0.3:
				m.player.global_position = m.city.gate_pos + Vector2(0, 60)
			else:
				var b: Dictionary = m.W.BUILDINGS[rng.randi() % m.W.BUILDINGS.size()]
				m._building_action(b["action"])
				return
			m._update_city()
			m._interact()
		"training":
			m.player.global_position = m.TREINO_CIRCULO
			m._update_training(0.016)
			if rng.randf() < 0.5:
				m._interact()
			else:
				m._leave_training()
		"labyrinth":
			if rng.randf() < 0.1:
				m.use_memory()
			var es := get_nodes_in_group("explorers")
			if rng.randf() < 0.25 and not es.is_empty():
				m.player.global_position = es[rng.randi() % es.size()].global_position
			elif rng.randf() < 0.1 and not m.maze.traps.is_empty():
				m.player.global_position = m.maze.traps[rng.randi() % m.maze.traps.size()]["pos"]
				espera = 90
				return
			else:
				for cv in m.covis:
					if not cv["vencido"]:
						m.player.global_position = cv["pos"] + Vector2(0, 30)
			if m.floor_cleared:
				m.player.global_position = m.maze.exit_point()
				espera = 40
				return
			m._update_floor(0.016)
			if m.state == "playing":
				m._interact()

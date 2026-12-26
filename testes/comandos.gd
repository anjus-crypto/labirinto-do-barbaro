extends SceneTree
## Os comandos do jogador chegam à luta? Aperta cada ação como o teclado e o toque fazem.
## godot --headless --fixed-fps 60 --path . -s res://testes/comandos.gd

const Saber := preload("res://scripts/saber.gd")

var m = null
var n := 0
var certas := 0
var falhas := 0
var acao := ""
var viu := false
var casos := [["leve", "attack", func(c): return c.h.estado == "leve"], ["pesado (tecla)", "pesado", func(c): return c.h.estado == "pesado"],
	["segurar vira pesado", "attack", func(c): return c.h.estado == "pesado"], ["esquiva", "dodge", func(c): return c.h.estado == "esquiva"],
	["frasco", "frasco", func(c): return c.h.estado == "frasco" or c.h.frascos < 3], ["habilidade Q", "skill_q", func(c): return c.h.q_rec > 0.0],
	["poder E", "skill_e", func(c): return c.h.buff_t > 0.0], ["essência 1", "eco1", func(c): return float(c.poderes.lista[0]["rec"]) > 0.0],
	["andar", "move_right", func(c): return c.h.vel.x > 50.0]]
var i := -1


func _initialize() -> void:
	Saber.pasta = "user://teste_comandos/"
	DirAccess.make_dir_recursive_absolute(Saber.pasta)
	change_scene_to_file("res://main.tscn")


func _tecla(a: String, liga: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = a
	ev.pressed = liga
	ev.strength = 1.0 if liga else 0.0
	Input.parse_input_event(ev)


func _process(_d: float) -> bool:
	m = current_scene
	if m == null or not m.is_node_ready():
		return false
	if i >= 0 and m.covil.c != null and m.state == "playing":
		m.covil.c.m.pos = Vector2(1000, 700)      # longe: aqui só importam os comandos
		m.covil.c.m.estado = "atordoado"
		m.covil.c.m.t = 0.0
		viu = viu or casos[i][2].call(m.covil.c)
	n += 1
	if n % 50 != 0:
		if i >= 0 and n % 50 == 40:
			_tecla(casos[i][1], false)
		return false
	if i >= 0:
		certas += int(viu)
		falhas += int(not viu)
		if not viu:
			print("FALHOU: comando não chegou à luta: ", casos[i][0])
		m._on_luta_acabou("perdeu")
	i += 1
	if i == casos.size():
		print("%d comandos certos, %d falhas" % [certas, falhas])
		for f in DirAccess.get_files_at(Saber.pasta):
			DirAccess.remove_absolute(Saber.pasta + f)
		DirAccess.remove_absolute(Saber.pasta)
		quit(falhas)
		return false
	m._new_game("barbaro")
	m.settings["tutorial"] = false
	m._gen_names()
	m.ficha.absorver("touro_cinza", "rubra")
	m._enter_training()
	m.close_menu()
	m._iniciar_luta(m.Catalogo.monstro("touro_cinza"), "treino", 1, 3, m.close_menu)
	m.covil.c.h.vida = 60.0
	m.covil.c.h.res = 100.0
	viu = false
	_tecla(casos[i][1], true)
	return false

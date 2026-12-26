extends Node
## Uma luta em andamento: transforma teclado, mouse e toque em comandos, avança o
## combate em passos fixos e avisa cena, som e interface. O que a vitória ou a
## derrota significam fica com quem chamou (main.gd).

signal acabou(resultado: String)     # venceu, morreu ou perdeu (treino e duelos não matam)

const Combate := preload("res://nucleo/combate.gd")
const Formas := preload("res://nucleo/formas.gd")
const Robo := preload("res://nucleo/robo.gd")

const SONS := {"esquiva": ["esquiva", 0.7], "esquiva_perfeita": ["perfeita", 0.9], "aparou": ["armadura", 1.0], "parte_quebrou": ["quebra", 1.0],
	"postura": ["postura", 1.0], "heroi_ferido": ["ferido", 1.0], "escudo_segurou": ["armadura", 0.8], "onda": ["onda", 0.8], "ativa": ["magia", 0.8],
	"buff": ["rugido", 0.7], "bebeu": ["cura", 0.9], "fase": ["rugido", 1.0], "impacto": ["pedra", 0.6], "pilar": ["pedra", 1.0], "choque": ["onda", 0.9],
	"objeto_quebrou": ["quebra", 0.6], "objeto_atingido": ["pedra", 0.4], "desfez": ["quebra", 0.9], "remontou": ["pedra", 0.9], "surgiu": ["pedra", 0.8],
	"sumiu": ["pedra", 0.5], "refletiu": ["armadura", 0.8], "coracao": ["rugido", 1.0], "teimosia": ["postura", 0.8], "sem_folego": ["clique", 0.6],
	"negado": ["clique", 0.5], "armadura_caiu": ["quebra", 1.0], "escudo_quebrou": ["quebra", 1.0], "comeu": ["cura", 0.6], "tocha": ["magia", 0.4],
	"golpe_monstro": ["balanco_pesado", 0.7], "venceu": ["vitoria", 1.0], "morreu": ["morte", 1.0], "roubou": ["pedra", 0.7], "interrompeu": ["postura", 0.7]}
const TREMOR := {"parte_quebrou": 8.0, "postura": 6.0, "heroi_ferido": 6.0, "impacto": 3.0, "pilar": 7.0, "fase": 7.0, "venceu": 10.0, "onda": 4.0, "coracao": 9.0}

var main: Node
var c: RefCounted = null
var motivo := ""             # covil, cacador, treino, duelo
var especie := ""
var semente := 0
var robo: RefCounted = null
var fim_t := 0.0
var leve_t := 0.0
var vida_rastro := 1.0       # a parte clara da barra que encolhe
var sem_folego_t := 0.0
var borda := Vector2.ZERO    # lado de onde veio o golpe
var borda_t := 0.0
var coracao_t := 0.0
var grava_t := 0.0
var vida_ant := 0.0
var ajudado := false


func ativo() -> bool:
	return c != null


func comecar(ficha_monstro: Dictionary, por_que: String, andar: int, semente_luta: int, fase2 := false) -> void:
	motivo = por_que
	especie = ficha_monstro["id"]
	semente = semente_luta
	c = Combate.new()
	c.treino = motivo in ["treino", "duelo"]
	var d: Dictionary = main.diff
	ajudado = main.com_ajuda()
	c.iniciar(ficha_monstro, andar, main.player.para_luta(), main.ficha, semente, {"dano": float(d["dano_recebido"]), "preparo": float(d["preparo_mult"]),
		"janela": float(d["janela_esquiva_extra_s"])})
	c.toque_extra = 0.08 if main.touch_mode else 0.0
	if fase2:
		c.m.vida = c.m.vida_max * 0.59
		c.m.checar_vida()
	if not motivo in ["treino", "duelo"]:
		_por_companheiros()
	robo = Robo.new() if main.demo else null
	if robo != null:
		robo.habil = 0.95
	fim_t = 0.0
	vida_rastro = c.h.vida / c.h.vida_max
	vida_ant = c.h.vida
	borda_t = 0.0
	Engine.time_scale = float(d["velocidade_jogo"])


func encerrar() -> void:
	# combate, monstro e poderes apontam um para o outro: solta para liberar a memória
	if c != null:
		c.m.c = null
		c.poderes.c = null
	c = null
	robo = null
	Engine.time_scale = 1.0


func _exit_tree() -> void:
	encerrar()


func _por_companheiros() -> void:
	for i in main.party.size():
		var q: Dictionary = main.party[i]
		if float(q["hp"]) <= 0.0:
			continue
		c.aliados.append({"tipo": "companheiro", "id": q["id"], "pos": c.h.pos + Vector2(-50, -60 + 120 * i), "dir": Vector2.RIGHT, "t": 1e9, "rec": 1.0 + i * 0.6,
			"dano": 7.0 * float(q["power"]) * (1.0 + 0.1 * main.floor_num), "longe": q["style"] == "ranged", "vida": float(q["hp"]), "raca": q["race"], "bate": 0.0, "inv": 0.0})


# ---------------------------------------------------------------- comando

func _comando() -> Dictionary:
	if robo != null:
		return robo.comando(c)
	var cmd: Dictionary = Combate.COMANDO_VAZIO.duplicate()
	var h = c.h
	cmd["mover"] = Input.get_vector("move_left", "move_right", "move_up", "move_down") * (0.5 if Input.is_action_pressed("devagar") else 1.0)
	var alvo: Vector2 = c.m.pos - h.pos
	if main.touch_mode:
		var a: Vector2 = main.touch.aim()
		var agindo: bool = Input.is_action_pressed("attack") or h.estado in ["leve", "pesado"] or Input.is_action_pressed("skill_q") or Input.is_action_pressed("skill_e")
		cmd["mira"] = alvo if agindo and alvo.length() < 320.0 and c.m.alvo_valido() else a
	else:
		cmd["mira"] = main.mira_mouse() - h.pos
		if bool(main.diff["mira_assistida"]) and alvo.length() < 320.0 and c.m.alvo_valido():
			cmd["mira"] = alvo
	cmd["leve"] = Input.is_action_just_pressed("attack")
	cmd["segurar"] = Input.is_action_pressed("attack")
	cmd["pesado"] = Input.is_action_just_pressed("pesado")
	cmd["esquiva"] = Input.is_action_just_pressed("dodge")
	cmd["frasco"] = Input.is_action_just_pressed("frasco")
	for par in [["eco1", 0], ["eco2", 1], ["eco3", 2], ["skill_q", 10], ["skill_e", 11]]:
		if Input.is_action_just_pressed(par[0]):
			cmd["ativa"] = par[1]
	return cmd


# ---------------------------------------------------------------- passo a passo

func _physics_process(_delta: float) -> void:
	if c == null or main.state != "playing" or main.mode != "covil":
		return
	if fim_t > 0.0:
		_terminando()
		return
	c.passo(_comando())
	_eventos()
	if c == null:
		return
	var h = c.h
	vida_rastro = maxf(h.vida / h.vida_max, vida_rastro - Combate.PASSO * 0.6)
	sem_folego_t = maxf(0.0, sem_folego_t - Combate.PASSO)
	borda_t = maxf(0.0, borda_t - Combate.PASSO)
	coracao_t -= Combate.PASSO
	if h.vida < h.vida_max * 0.3 and coracao_t <= 0.0 and c.fim == "":
		coracao_t = 0.95
		main.som.tocar("passo", 0.8, 0.5)
	# quem fecha o jogo no meio da luta volta com a vida que tinha
	grava_t -= Combate.PASSO
	if grava_t <= 0.0 and absf(h.vida - vida_ant) > 0.5 and not c.treino:
		grava_t = 1.0
		vida_ant = h.vida
		main.player.hp = h.vida
		main.ficha.frascos = h.frascos
		main.salvar()
	var acabou_agora: bool = c.fim != "" or (c.treino and h.vida <= 1.0)
	if acabou_agora:
		fim_t = 0.001
		if c.fim == "venceu":
			Engine.time_scale = 0.6 * float(main.diff["velocidade_jogo"])
		main.som.tocar_musica("")


func _terminando() -> void:
	c.passo(Combate.COMANDO_VAZIO)
	fim_t += Combate.PASSO
	if fim_t < (1.3 if c.fim == "venceu" else 0.9):
		return
	var r: String = c.fim if c.fim != "" else "perdeu"
	acabou.emit(r)


func _eventos() -> void:
	var lista: Array = c.eventos.duplicate()
	c.eventos.clear()
	for e in lista:
		var t := String(e["ev"])
		main.mundo.evento(e)
		if SONS.has(t):
			main.som.tocar(SONS[t][0], SONS[t][1])
		if TREMOR.has(t):
			main.shake(TREMOR[t])
		match t:
			"balanco":
				main.som.tocar("balanco_pesado" if e["tipo"] == "pesado" else "balanco", 0.6)
			"acerto":
				if e["tipo"] == "sistema":
					continue
				main.som.tocar("armadura" if e["armadura"] else "critico" if e["crit"] else "acerto_pesado" if e["tipo"] == "pesado" else "acerto", 0.45 if e["tipo"] == "aliado" else 0.9)
				if e["tipo"] != "aliado":
					main.shake(1.0 if e["armadura"] else 5.0 if e["tipo"] == "pesado" else 2.0)
					main.player.gain_mastery(1.6 if e["tipo"] == "pesado" else 1.0, c.treino)
			"aviso":
				main.som.tocar("aviso", 0.8)
			"heroi_ferido":
				borda = (e["de"] - e["pos"]).normalized()
				borda_t = 0.45
				if main.touch_mode:
					Input.vibrate_handheld(40)
			"sem_folego":
				sem_folego_t = 0.5
			"golpe_monstro":
				_ferir_companheiros(c.m.forma_acerto(), c.m.pos, c.m.dir)
			"impacto":
				_ferir_companheiros(e["forma"], e["pos"], e["dir"])


## Companheiros não têm esquiva: quem está dentro da marca apanha, e pode morrer de verdade.
func _ferir_companheiros(forma: Dictionary, pos: Vector2, dir: Vector2) -> void:
	if forma.is_empty():
		return
	for a in c.aliados.duplicate():
		if a["tipo"] != "companheiro" or not Formas.pega(forma, pos, dir, a["pos"], 14.0):
			continue
		a["vida"] = float(a["vida"]) - 8.0 * (1.0 + 0.08 * (c.andar - 1))
		main.mundo.jorro(main.mundo.v3(a["pos"], 0.6), Color("d02a2a"), 8, 2.0)
		for q in main.party.duplicate():
			if q["id"] == a["id"]:
				q["hp"] = maxf(0.0, a["vida"])
				if q["hp"] <= 0.0:
					c.aliados.erase(a)
					main.on_companion_died(q)

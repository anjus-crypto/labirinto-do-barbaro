extends CharacterBody2D
## O corpo do jogador fora dos covis: anda, esquiva de armadilhas e guarda o que ele é
## (vida, raça, marcas, maestria). A luta em si acontece em nucleo/combate.gd.

signal died

const W := preload("res://scripts/world_data.gd")
const SIM_CAP := 50.0          # treino só leva a maestria até aqui
const ESQUIVA_T := 0.3

var main: Node
var race := "barbaro"
var rd: Dictionary = {}

var max_hp := 100.0
var hp := 100.0
var folego_max := 100.0
var speed := 230.0
var stones := 0
var growth: Array = []         # marcas, despertares, pactos, bênçãos, runas...
var camp_bonus := {}           # forja, armadura e o que a história deixou no corpo
var mastery := 0.0             # 0 a 100. Treino leva até 50; o resto só no Labirinto.
var mastery_note := 0

var facing := Vector2.RIGHT
var dodge_t := 0.0
var dodge_cd := 0.0
var dodge_dir := Vector2.ZERO
var invuln := 0.0
var hurt_flash := 0.0
var passo_t := 0.0


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	var cs := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 16.0
	cs.shape = circle
	add_child(cs)
	set_race(race)


func set_race(r: String) -> void:
	race = r
	rd = W.RACES[r]
	recalc()
	hp = max_hp


func base_race() -> String:
	return rd.get("base", race)


## Humanos escolhem a profissão dentro do jogo (Campo de Treino, Torre Arcana, Templo).
func change_profession(r: String) -> void:
	var frac := hp / maxf(max_hp, 1.0)
	set_race(r)
	hp = max_hp * frac


func can_absorb() -> bool:
	return bool(rd["essences"])


func growth_info() -> Dictionary:
	return W.GROWTH[race]


## Tudo o que o corpo soma, no formato que a luta entende.
func atributos() -> Dictionary:
	var s := {}
	if main != null and main.ficha != null:
		_somar(s, main.ficha.atributos())
	var g: Dictionary = W.GROWTH[race]["options"]
	var comum: Dictionary = W.GROWTH["humano"]["options"]
	for id in growth:
		if g.has(id):
			_somar(s, g[id]["stats"])
		elif base_race() == "humano" and comum.has(id):
			_somar(s, comum[id]["stats"])
	_somar(s, camp_bonus)
	s["vel_base"] = float(rd["speed"])
	s["maestria"] = mastery * 0.004
	s["res_golpe"] = 6.0 * (1.0 + float(s.get("res", 0.0)))
	return s


func _somar(t: Dictionary, d: Dictionary) -> void:
	for k in d:
		t[k] = float(t.get(k, 0.0)) + float(d[k])


## Ficar mais forte aumenta o limite de vida, mas NÃO cura.
func recalc() -> void:
	var s := atributos()
	var nivel: int = main.ficha.nivel if main != null and main.ficha != null else 1
	max_hp = maxf(40.0, 100.0 + (float(rd["hp"]) - 115.0) * 0.5 + (nivel - 1) * 5.0 + float(s.get("vida", 0.0)))
	folego_max = maxf(50.0, 100.0 + (nivel - 1) * 3.0 + float(s.get("folego", 0.0)))
	hp = minf(hp, max_hp)
	speed = float(rd["speed"]) * clampf(1.0 + float(s.get("vel", 0.0)), 0.6, 1.4)


## O que a luta precisa saber para começar.
func para_luta() -> Dictionary:
	recalc()
	var s := atributos()
	return {"raca": race, "vida": hp, "vida_max": max_hp, "folego_max": folego_max, "frascos": main.ficha.frascos, "atributos": s,
		"res": 0.0 if race == "barbaro" else 50.0, "res_regen": float(rd["res_regen"]) * (1.0 + float(s.get("res", 0.0))),
		"q_custo": float(rd["q_cost"]) * (0.5 if float(s.get("cheap_q", 0.0)) > 0.0 else 1.0),
		"coracoes": (1 + int(s.get("coracoes", 0.0))) if race == "draconico" else 0}


func _physics_process(delta: float) -> void:
	if main.state != "playing" or main.mode in ["covil", "intro", "none"]:
		velocity = Vector2.ZERO
		return
	dodge_cd -= delta
	invuln -= delta
	hurt_flash -= delta
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if main.demo:
		input = main.demo_move
	elif main.touch_mode:
		var a: Vector2 = main.touch.aim()
		if a != Vector2.ZERO:
			facing = a.normalized()
	else:
		var to_mouse: Vector2 = main.mira_mouse() - global_position
		if input != Vector2.ZERO and main.mode == "city":
			facing = input.normalized()
		elif to_mouse.length() > 1.0:
			facing = to_mouse.normalized()
	if main.demo and input != Vector2.ZERO:
		facing = input.normalized()
	if dodge_t > 0.0:
		dodge_t -= delta
		velocity = dodge_dir * 460.0
	else:
		velocity = input * speed * (0.5 if Input.is_action_pressed("devagar") else 1.0)
		if Input.is_action_just_pressed("dodge") and dodge_cd <= 0.0:
			dodge_dir = input.normalized() if input != Vector2.ZERO else facing
			dodge_t = ESQUIVA_T
			dodge_cd = 0.65
			invuln = maxf(invuln, 0.3)
			main.som.tocar("esquiva", 0.6)
	move_and_slide()
	passo_t -= delta * velocity.length() / 230.0
	if passo_t <= 0.0 and velocity.length() > 60.0 and dodge_t <= 0.0:
		passo_t = 0.34
		main.som.tocar("passo", 0.35)


func heal(amount: float, show: bool) -> void:
	hp = minf(max_hp, hp + amount)
	if show and amount >= 1.0:
		main.float_text(global_position, "+%d" % int(amount), Color(0.4, 1.0, 0.5), 30)


func gain_mastery(amount: float, treino: bool) -> void:
	if treino:
		if mastery >= SIM_CAP:
			return
		mastery = minf(SIM_CAP, mastery + amount * 0.3)
	else:
		mastery = minf(100.0, mastery + amount * (0.16 if mastery < SIM_CAP else 0.1) * (1.0 - mastery / 140.0))
	var step := int(mastery / 10.0)
	if step > mastery_note:
		mastery_note = step
		main.show_message("Seus golpes estão mais firmes")


## Armadilhas e tropeços fora dos covis.
func take_damage(amount: float, causa: String) -> void:
	if invuln > 0.0 or hp <= 0.0 or main.state != "playing":
		return
	amount *= (1.0 - clampf(float(atributos().get("red", 0.0)), -0.6, 0.6)) * float(main.diff["dano_recebido"])
	hp -= amount
	invuln = 0.6
	hurt_flash = 0.15
	main.shake(6.0)
	main.som.tocar("ferido")
	if main.demo and not main.demo_can_die:
		hp = maxf(hp, 1.0)
	if hp <= 0.0:
		hp = 0.0
		main.causa_morte = {"nome": causa, "quem": "uma armadilha do Labirinto", "dica": "Olhe o chão antes de correr. A esquiva passa por cima de armadilhas."}
		died.emit()

extends CharacterBody2D
## O jogador: um espírito maligno no corpo de alguém deste mundo. Cada raça tem seu kit.

signal died

const Data := preload("res://scripts/data.gd")
const W := preload("res://scripts/world_data.gd")
const ProjScript := preload("res://scripts/player_projectile.gd")
const AllyScript := preload("res://scripts/ally.gd")
const Sprites := preload("res://scripts/sprites.gd")

const SWING_TIME := 0.16
const DODGE_COOLDOWN := 0.65
const SIM_CAP := 50.0          # treino só leva a maestria até aqui

const Q_CD := {"barbaro": 3.0, "fera": 6.0, "fada": 6.0, "anao": 3.5, "draconico": 5.0, "humano": 2.5,
	"humano_guerreiro": 3.0, "humano_mago": 1.4, "humano_clerigo": 6.0}
const E_COST := {"barbaro": 100.0, "fera": 100.0, "fada": 80.0, "anao": 100.0, "draconico": 70.0, "humano": 100.0,
	"humano_guerreiro": 100.0, "humano_mago": 80.0, "humano_clerigo": 90.0}
const E_TIMED := {"barbaro": 7.0, "fera": 8.0, "anao": 10.0, "humano": 6.0, "humano_guerreiro": 10.0}
const RES_ON_HIT := {"barbaro": 7.0, "fera": 5.0, "fada": 1.5, "anao": 6.0, "draconico": 5.0, "humano": 5.0,
	"humano_guerreiro": 6.0, "humano_mago": 0.0, "humano_clerigo": 2.0}

var main: Node
var race := "barbaro"
var rd: Dictionary = {}

# Atributos calculados (ver recalc)
var max_hp := 130.0
var hp := 130.0
var speed := 230.0
var damage := 20.0
var attack_range := 95.0
var attack_arc := deg_to_rad(110.0)
var attack_cooldown := 0.45
var crit_chance := 0.05
var crit_mult := 2.0
var dmg_red := 0.0
var lifesteal := 0.0
var regen := 0.5
var res_mult := 1.0
var res_regen := 0.0
var q_cost := 35.0
var e_cost := 100.0
var poison := 0.0
var heal_on_kill := 0.0
var skill_time := 7.0
var st := {}   # soma bruta dos atributos (para efeitos especiais)

# Progressão
var level := 1
var soul := 0
var soul_next := 8
var stones := 0
var essences: Array = []
var growth: Array = []      # marcas, despertares, pactos, bênçãos, runas...
var camp_bonus := {}
var mastery := 0.0          # 0 a 100. Treino leva até 50; o resto só no Labirinto.
var mastery_note := 0

# Estado
var res := 0.0
var max_res := 100.0
var facing := Vector2.RIGHT
var atk_cd := 0.0
var swing_t := 0.0
var swing_dir := Vector2.RIGHT
var dodge_t := 0.0
var dodge_cd := 0.0
var dodge_dir := Vector2.ZERO
var dash_t := 0.0
var dash_hit := {}
var invuln := 0.0
var hurt_flash := 0.0
var q_cd := 0.0
var q_cd_max := 3.0
var skill_t := 0.0          # habilidade E com duração (fúria, incorporar, bênção, aura)
var aura_tick := 0.0
var breath_t := 0.0
var breath_dir := Vector2.RIGHT
var heart_uses := 0
var demo_q_t := 0.0


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	var cs := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 16.0
	cs.shape = circle
	add_child(cs)
	set_race(race)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func set_race(r: String) -> void:
	race = r
	rd = W.RACES[r]
	recalc()
	hp = max_hp
	res = 0.0 if race == "barbaro" else 50.0
	new_floor()


func base_race() -> String:
	return rd.get("base", race)


## Humanos escolhem a profissão dentro do jogo (Campo de Treino, Torre Arcana, Templo).
func change_profession(r: String) -> void:
	var frac := hp / maxf(max_hp, 1.0)
	race = r
	rd = W.RACES[r]
	recalc()
	hp = max_hp * frac
	res = 50.0
	skill_t = 0.0
	q_cd = 0.0


func has_profession() -> bool:
	return race != "humano" or base_race() != "humano"


func can_absorb() -> bool:
	return bool(rd["essences"])


func essence_slots() -> int:
	return level


func growth_info() -> Dictionary:
	return W.GROWTH[race]


func new_floor() -> void:
	heart_uses = 1 + int(st.get("extra_heart", 0.0)) if race == "draconico" else 0


## Recalcula atributos: base da raça + essências + crescimento + acampamento + dificuldade.
func recalc() -> void:
	var s := {}
	for k in Data.STAT_KEYS:
		s[k] = 0.0
	for id in essences:
		_add_stats(s, Data.ESSENCES[id]["stats"])
	var g: Dictionary = W.GROWTH[race]["options"]
	var g_common: Dictionary = W.GROWTH["humano"]["options"]
	for id in growth:
		if g.has(id):
			_add_stats(s, g[id]["stats"])
		elif base_race() == "humano" and g_common.has(id):
			_add_stats(s, g_common[id]["stats"])
	_add_stats(s, camp_bonus)
	s["max_hp"] += (level - 1) * 8.0
	st = s

	var diff_hp: float = main.diff["player_hp"] if main != null else 1.0
	# ficar mais forte aumenta o limite, mas NÃO cura
	max_hp = (float(rd["hp"]) + s["max_hp"]) * diff_hp
	hp = minf(hp, max_hp)
	damage = (float(rd["damage"]) + s["damage"]) * (1.0 + s["dmg_pct"])
	if race == "humano_mago":
		damage *= 1.0 + s["spell_power"]
	speed = float(rd["speed"]) * (1.0 + s["speed_pct"])
	attack_cooldown = float(rd["cooldown"]) / (1.0 + s["atk_speed_pct"])
	attack_range = float(rd["range"]) * (1.0 + s["range_pct"])
	attack_arc = deg_to_rad(float(rd["arc"]))
	crit_chance = 0.05 + s["crit"]
	crit_mult = 2.0 + s["crit_mult"]
	dmg_red = minf(0.75, s["dmg_red"])
	lifesteal = s["lifesteal"]
	regen = 0.5 + s["regen"]
	res_mult = 1.0 + s["res_mult"]
	res_regen = float(rd["res_regen"]) * res_mult
	q_cost = float(rd["q_cost"]) * (0.5 if s["cheap_q"] > 0.0 else 1.0)
	e_cost = E_COST[race]
	poison = s["poison"] + s["burn"]
	heal_on_kill = s["heal_on_kill"]
	skill_time = float(E_TIMED.get(race, 0.0)) + s["skill_time"]
	q_cd_max = Q_CD[race] * maxf(0.3, 1.0 - s["cd_red"])


func _add_stats(into: Dictionary, add: Dictionary) -> void:
	for k in add:
		into[k] = into.get(k, 0.0) + float(add[k])


func mastery_mult() -> float:
	return 1.0 + mastery * 0.004


func combat_allowed() -> bool:
	return main.mode != "city" or main.hunted


func _physics_process(delta: float) -> void:
	queue_redraw()
	if main.state != "playing":
		return
	atk_cd -= delta
	dodge_cd -= delta
	invuln -= delta
	hurt_flash -= delta
	q_cd -= delta * (2.0 if race == "anao" and skill_t > 0.0 else 1.0)
	swing_t -= delta
	breath_t -= delta
	if skill_t > 0.0:
		skill_t -= delta
		if race == "humano_guerreiro":
			_aura_tick(delta)
	if regen > 0.0:
		heal(regen * delta, false)
	if combat_allowed():
		res = minf(max_res, res + res_regen * delta)

	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var want_attack := Input.is_action_pressed("attack") and combat_allowed()
	var want_q := Input.is_action_just_pressed("skill_q")
	var want_e := Input.is_action_just_pressed("skill_e")
	if main.demo and main.demo_autoplay:
		var r := _demo_input(delta)
		input = r[0]
		want_attack = r[1]
		want_q = r[2]
		want_e = r[3]
	elif main.demo:
		input = main.demo_move
		want_attack = false
		want_q = false
		want_e = false
	elif main.touch_mode:
		# no celular: mira para onde anda; ao atacar, vira para o inimigo mais perto
		var a: Vector2 = main.touch.aim()
		if a != Vector2.ZERO:
			facing = a.normalized()
		if want_attack or want_q or want_e:
			var target = _nearest_enemy(320.0)
			if target != null:
				facing = (target.global_position - global_position).normalized()
	else:
		var to_mouse := get_global_mouse_position() - global_position
		if to_mouse.length() > 1.0:
			facing = to_mouse.normalized()

	if dash_t > 0.0:
		dash_t -= delta
		velocity = facing * 900.0
		_dash_hits()
	elif dodge_t > 0.0:
		dodge_t -= delta
		velocity = dodge_dir * 640.0
	else:
		velocity = input * speed * _speed_mult()
		if Input.is_action_just_pressed("dodge") and dodge_cd <= 0.0:
			dodge_dir = input.normalized() if input != Vector2.ZERO else facing
			dodge_t = 0.17
			dodge_cd = DODGE_COOLDOWN
			invuln = maxf(invuln, 0.25)
	move_and_slide()

	if combat_allowed():
		if want_attack and atk_cd <= 0.0 and dodge_t <= 0.0 and dash_t <= 0.0:
			_attack()
		if want_q:
			skill_q()
		if want_e and not (main.mode == "labyrinth" and main.interact_target != null):
			skill_e()
		if Input.is_action_just_pressed("memory"):
			main.use_memory()

	var blink := invuln > 0.0 and hurt_flash <= 0.0 and dodge_t <= 0.0 and int(Time.get_ticks_msec() * 0.014) % 2 == 0
	modulate.a = 0.45 if blink else 1.0


func _speed_mult() -> float:
	if skill_t > 0.0 and race in ["barbaro", "fera"]:
		return 1.35
	return 1.0


func _demo_input(delta: float) -> Array:
	var target = _nearest_enemy()
	var input := Vector2.from_angle(Time.get_ticks_msec() * 0.0008) * 0.7
	var keep := 300.0 if rd["ranged"] else 90.0
	if target != null:
		var tpos: Vector2 = target.global_position
		facing = (tpos - global_position).normalized()
		var d := global_position.distance_to(tpos)
		if d > keep:
			input = (input + facing).normalized()
		elif rd["ranged"] and d < 180.0:
			input = (input - facing).normalized()
	else:
		var goal = null
		for pk in get_tree().get_nodes_in_group("pickups"):
			if (pk.kind == "essence" and not pk.offered and not essences.has(pk.essence_id) and can_absorb()) or pk.kind == "chest":
				goal = pk
		if goal == null:
			var portals := get_tree().get_nodes_in_group("portal")
			if portals.size() > 0:
				goal = portals[0]
		if goal != null:
			input = (goal.global_position - global_position).normalized()
	demo_q_t -= delta
	var q := false
	if target != null and demo_q_t <= 0.0 and res >= q_cost and q_cd <= 0.0:
		demo_q_t = 1.5
		q = true
		if race == "humano_clerigo" and hp > max_hp * 0.6:
			q = false
	var e := target != null and res >= e_cost
	return [input, target != null, q, e]


func _nearest_enemy(max_d := INF):
	var best = null
	var best_d := max_d
	for e in get_tree().get_nodes_in_group("enemies"):
		var d: float = global_position.distance_to(e.global_position)
		if d < best_d:
			best_d = d
			best = e
	return best


# ---------------------------------------------------------------- ataque básico

func _attack() -> void:
	var cd := attack_cooldown
	if skill_t > 0.0 and race in ["barbaro", "fera"]:
		cd *= 0.62
	atk_cd = cd
	swing_dir = facing
	swing_t = SWING_TIME
	if rd["ranged"]:
		_shoot_basic()
		return
	var arc := attack_arc * (1.45 if race == "fera" and skill_t > 0.0 else 1.0)
	var hit_any := false
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.spawn_t > 0.0:
			continue
		var to: Vector2 = e.global_position - global_position
		if to.length() > attack_range + e.radius:
			continue
		if to.length() > e.radius and absf(swing_dir.angle_to(to)) > arc * 0.5:
			continue
		var dmg := current_damage()
		var crit := randf() < crit_chance
		if crit:
			dmg *= crit_mult
		var kb := 280.0 if race != "anao" else 420.0
		e.take_damage(dmg, to.normalized() * kb, crit)
		if race == "anao" and randf() < 0.18 * (1.0 + float(st.get("stun_power", 0.0))):
			e.stun(0.7)
		if poison > 0.0:
			e.apply_poison(poison, 3.0)
		_lifesteal(dmg)
		hit_any = true
	if hit_any:
		on_hit_landed()
		main.shake(4.0 if race != "anao" else 6.0)


func current_damage() -> float:
	var d := damage * mastery_mult()
	if skill_t > 0.0:
		match race:
			"barbaro":
				d *= 1.8
			"fera", "anao":
				d *= 1.3
			"humano_guerreiro", "humano":
				d *= 1.2
	return d


func _lifesteal(dmg: float) -> void:
	var steal := lifesteal
	if skill_t > 0.0 and race in ["barbaro", "fera"]:
		steal += 0.07
	if steal > 0.0:
		heal(dmg * steal, false)


func on_hit_landed() -> void:
	add_res(RES_ON_HIT[race])
	gain_mastery(1.0)


func on_projectile_hit(_e: Node, dmg: float) -> void:
	_lifesteal(dmg)
	add_res(RES_ON_HIT[race])
	gain_mastery(0.8)


func _shoot_basic() -> void:
	var dmg := current_damage()
	var crit := randf() < crit_chance
	if crit:
		dmg *= crit_mult
	if race == "fada":
		_proj(facing * 720.0, dmg, Color(0.75, 1.0, 0.75), 5.0, int(st.get("pierce", 0.0)), 0.0, crit, "arrow")
	else:
		_proj(facing * 540.0, dmg, Color(0.55, 0.65, 1.0), 8.0, int(st.get("pierce", 0.0)), 0.0, crit, "orb")


func _proj(vel: Vector2, dmg: float, col: Color, radius: float, pierce: int, explode: float, crit: bool, look: String) -> Node:
	var p = ProjScript.new()
	p.main = main
	p.vel = vel
	p.dmg = dmg
	p.color = col
	p.radius = radius
	p.pierce = pierce
	p.explode = explode
	p.crit = crit
	p.look = look
	p.burn = poison
	p.from_player = true
	p.position = global_position + vel.normalized() * 20.0
	main.world.add_child(p)
	return p


# ---------------------------------------------------------------- habilidades

func skill_q() -> void:
	if q_cd > 0.0 or dash_t > 0.0:
		return
	var cost := q_cost
	if race == "anao" and skill_t > 0.0:
		cost = 0.0
	if res < cost:
		return
	if race == "barbaro" and skill_t > 0.0:
		return
	res -= cost
	q_cd = q_cd_max
	match race:
		"barbaro":
			_shout()
		"fera":
			_summon("beast")
		"fada":
			_summon("elemental")
		"anao":
			_seismic()
		"draconico":
			_dragon_speech()
		"humano":
			_kick()
		"humano_guerreiro":
			dash_t = 0.22
			dash_hit = {}
			invuln = maxf(invuln, 0.3)
			main.ring_fx(global_position, 50.0, Color(1, 0.9, 0.6))
		"humano_mago":
			var p = _proj(facing * 460.0, current_damage() * 2.2, Color(1.0, 0.45, 0.15), 13.0, 0, 120.0, false, "fireball")
			p.stun = 0.4 * (1.0 + float(st.get("stun_power", 0.0)))
		"humano_clerigo":
			var amount := max_hp * 0.35 * (1.0 + float(st.get("heal_power", 0.0)))
			heal(amount, true)
			main.ring_fx(global_position, 80.0, Color(1.0, 0.95, 0.5))
	gain_mastery(0.5)


func skill_e() -> void:
	if res < e_cost or skill_t > 0.0:
		return
	res -= e_cost
	main.shake(10.0)
	match race:
		"barbaro":
			skill_t = skill_time
			main.show_message("FÚRIA!")
			main.ring_fx(global_position, 160.0, Color(1.0, 0.2, 0.1))
		"fera":
			skill_t = skill_time
			main.show_message("INCORPORAÇÃO!")
			main.ring_fx(global_position, 160.0, Color(0.9, 0.6, 0.2))
		"anao":
			skill_t = skill_time
			q_cd = 0.0
			main.show_message("BÊNÇÃO DAS ARMAS!")
			main.ring_fx(global_position, 160.0, Color(1.0, 0.75, 0.3))
		"humano":
			skill_t = skill_time
			heal(max_hp * 0.2, true)
			main.show_message("SEGUNDO FÔLEGO!")
			main.ring_fx(global_position, 110.0, Color(0.9, 0.9, 0.7))
		"humano_guerreiro":
			skill_t = skill_time
			main.show_message("AURA DE BATALHA!")
			main.ring_fx(global_position, 140.0, Color(0.5, 0.8, 1.0))
		"fada":
			_elemental_burst()
		"draconico":
			_breath()
		"humano_mago":
			var n := int(16 * (1.0 + float(st.get("skill_power", 0.0))))
			for i in n:
				var dir := Vector2.from_angle(TAU * float(i) / n)
				_proj(dir * 480.0, current_damage() * 1.1, Color(0.6, 0.5, 1.0), 8.0, 1, 0.0, false, "orb")
			main.ring_fx(global_position, 120.0, Color(0.6, 0.5, 1.0))
		"humano_clerigo":
			_holy_light()
	gain_mastery(0.8)


func _shout() -> void:
	var radius := 230.0
	main.shake(10.0)
	main.ring_fx(global_position, radius, Color(1.0, 0.85, 0.4))
	for e in get_tree().get_nodes_in_group("enemies"):
		var to: Vector2 = e.global_position - global_position
		if to.length() < radius + e.radius:
			e.stun(1.6)
			e.take_damage(current_damage() * 0.5, to.normalized() * 520.0, false)
	for p in get_tree().get_nodes_in_group("enemy_projectiles"):
		if p.global_position.distance_to(global_position) < radius:
			p.queue_free()


func _kick() -> void:
	swing_dir = facing
	swing_t = SWING_TIME
	main.ring_fx(global_position + facing * 40.0, 45.0, Color(0.95, 0.9, 0.75))
	for e in get_tree().get_nodes_in_group("enemies"):
		var to: Vector2 = e.global_position - global_position
		if to.length() < attack_range + 30.0 + e.radius and absf(facing.angle_to(to)) < deg_to_rad(60.0):
			e.stun(0.5)
			e.take_damage(current_damage() * 1.4, to.normalized() * 520.0, false)


func _summon(kind: String) -> void:
	for a in get_tree().get_nodes_in_group("allies"):
		a.queue_free()
	var count := 1 + int(st.get("ally_count", 0.0))
	for i in count:
		var a = AllyScript.new()
		a.main = main
		a.owner_player = self
		a.kind = kind
		a.power = 1.0 + float(st.get("ally_power", 0.0))
		a.element = _fada_element()
		a.position = global_position + Vector2.from_angle(TAU * i / count) * 40.0
		main.world.add_child(a)
	main.ring_fx(global_position, 90.0, Color(0.9, 0.7, 0.3) if kind == "beast" else _element_color())
	main.show_message("Espírito-fera invocado!" if kind == "beast" else "Espírito elemental invocado!")


func _fada_element() -> String:
	for id in growth:
		if String(id).begins_with("pacto_"):
			return String(id).substr(6)
	return "vento"


func _element_color() -> Color:
	match _fada_element():
		"fogo":
			return Color(1.0, 0.45, 0.2)
		"agua":
			return Color(0.35, 0.6, 1.0)
		"terra":
			return Color(0.7, 0.55, 0.3)
		"raio":
			return Color(1.0, 1.0, 0.4)
		"espirito":
			return Color(0.85, 0.6, 1.0)
	return Color(0.6, 1.0, 0.8)


func _seismic() -> void:
	var radius := 200.0 * (1.0 + float(st.get("range_pct", 0.0)))
	main.shake(12.0)
	main.ring_fx(global_position, radius, Color(0.9, 0.7, 0.4))
	for e in get_tree().get_nodes_in_group("enemies"):
		var to: Vector2 = e.global_position - global_position
		if to.length() < radius + e.radius:
			e.stun(1.2 * (1.0 + float(st.get("stun_power", 0.0))))
			e.take_damage(current_damage() * 1.4, to.normalized() * 380.0, false)


func _dragon_speech() -> void:
	main.show_message("\"KHAAR!\"")
	main.ring_fx(global_position, 120.0, Color(1.0, 0.5, 0.2))
	for e in get_tree().get_nodes_in_group("enemies"):
		var to: Vector2 = e.global_position - global_position
		if to.length() < 320.0 + e.radius and absf(facing.angle_to(to)) < deg_to_rad(45.0):
			e.stun(1.8 * (1.0 + float(st.get("stun_power", 0.0))))
			e.take_damage(current_damage() * 0.6, to.normalized() * 300.0, false)


func _breath() -> void:
	breath_t = 0.45
	breath_dir = facing
	main.show_message("SOPRO DO DRAGÃO!")
	for e in get_tree().get_nodes_in_group("enemies"):
		var to: Vector2 = e.global_position - global_position
		if to.length() < 280.0 + e.radius and absf(facing.angle_to(to)) < deg_to_rad(32.0):
			e.take_damage(current_damage() * 2.5, to.normalized() * 260.0, false)
			e.apply_poison(8.0 + poison, 3.0)


func _elemental_burst() -> void:
	var target = _nearest_enemy(560.0)
	var pos: Vector2 = target.global_position if target != null else global_position + facing * 200.0
	var col := _element_color()
	main.ring_fx(pos, 160.0, col)
	main.shake(10.0)
	for e in get_tree().get_nodes_in_group("enemies"):
		var to: Vector2 = e.global_position - pos
		if to.length() < 160.0 + e.radius:
			e.take_damage(current_damage() * 3.0, to.normalized() * 350.0, false)
			if _fada_element() == "fogo":
				e.apply_poison(10.0, 3.0)
			else:
				e.stun(0.8)
	if _fada_element() == "agua":
		heal(max_hp * 0.15, true)


func _holy_light() -> void:
	var radius := 260.0
	var power := 1.0 + float(st.get("skill_power", 0.0))
	main.ring_fx(global_position, radius, Color(1.0, 0.95, 0.6))
	main.show_message("LUZ SAGRADA!")
	for e in get_tree().get_nodes_in_group("enemies"):
		var to: Vector2 = e.global_position - global_position
		if to.length() < radius + e.radius:
			var mult := 3.0 if e.kind == "cacador" else 1.0
			e.stun(2.0 * (1.0 + float(st.get("stun_power", 0.0))))
			e.take_damage(current_damage() * 2.0 * power * mult, to.normalized() * 400.0, false)


func _aura_tick(delta: float) -> void:
	aura_tick -= delta
	if aura_tick > 0.0:
		return
	aura_tick = 0.5
	var dmg := (6.0 + float(st.get("aura_dmg", 0.0)) + damage * 0.25) * mastery_mult()
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.global_position.distance_to(global_position) < 130.0 + e.radius:
			e.take_damage(dmg, Vector2.ZERO, false)


func _dash_hits() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		if dash_hit.has(e) or e.spawn_t > 0.0:
			continue
		if e.global_position.distance_to(global_position) < 50.0 + e.radius:
			dash_hit[e] = true
			e.take_damage(current_damage() * 1.6, facing.orthogonal() * 300.0, false)
			gain_mastery(0.5)


# ---------------------------------------------------------------- recursos e vida

func add_res(amount: float) -> void:
	if race in ["barbaro", "fera"] and skill_t > 0.0:
		return
	res = minf(max_res, res + amount * res_mult)


func heal(amount: float, show: bool) -> void:
	if hp <= 0.0:
		return
	hp = minf(max_hp, hp + amount)
	if show:
		main.float_text(global_position + Vector2(0, -34), "+%d" % int(amount), Color(0.4, 1.0, 0.4), 20)


## Maestria: combate simulado (treino) só leva até 50%. Os outros 50% só lutando de verdade.
func gain_mastery(amount: float) -> void:
	if main.mode == "training":
		if mastery >= SIM_CAP:
			return
		mastery = minf(SIM_CAP, mastery + amount * 0.3)
	elif main.mode == "labyrinth":
		var rate := 0.07 if mastery < SIM_CAP else 0.045
		mastery = minf(100.0, mastery + amount * rate * (1.0 - mastery / 140.0))
	else:
		return
	var step := int(mastery / 10.0)
	if step > mastery_note:
		mastery_note = step
		main.float_text(global_position + Vector2(0, -70), "Seus golpes estão mais firmes", Color(0.5, 0.9, 1.0), 18)
		if main.mode == "training" and mastery >= SIM_CAP:
			main.show_message("Fenrik: \"Boneco nenhum te ensina mais nada. Agora só o Labirinto!\"")


func gain_soul(v: int) -> void:
	soul += v
	while soul >= soul_next:
		soul -= soul_next
		level += 1
		soul_next = 8 + level * 6
		recalc()
		if can_absorb():
			main.show_message("Sua alma ficou mais forte. Cabe mais uma essência.")
		else:
			main.show_message("Sua alma ficou mais forte.")


func on_kill() -> void:
	if heal_on_kill > 0.0:
		heal(heal_on_kill, false)
	gain_mastery(2.0)


func take_damage(amount: float, _from: Node) -> void:
	if invuln > 0.0 or hp <= 0.0 or main.state != "playing" or dash_t > 0.0:
		return
	amount *= 1.0 - dmg_red
	if skill_t > 0.0 and race == "barbaro":
		amount *= 0.6
	hp -= amount
	invuln = 0.4
	hurt_flash = 0.15
	if race == "barbaro":
		add_res(amount * 0.8)
	main.shake(8.0)
	main.float_text(global_position + Vector2(0, -34), str(int(ceil(amount))), Color(1.0, 0.3, 0.3), 20)
	if main.mode == "training" or (main.demo and not main.demo_can_die):
		hp = maxf(hp, 1.0)
	if hp <= 0.0 and heart_uses > 0:
		heart_uses -= 1
		hp = max_hp * 0.3
		invuln = 2.0
		res = max_res
		main.show_message("CORAÇÃO DO DRAGÃO! Você se recusa a morrer.")
		main.ring_fx(global_position, 200.0, Color(1.0, 0.4, 0.1))
		return
	if hp <= 0.0:
		hp = 0.0
		died.emit()


# ---------------------------------------------------------------- desenho

func _draw() -> void:
	var f := facing
	var t := Time.get_ticks_msec() * 0.001
	var active := skill_t > 0.0

	if active:
		var ac := Color(1.0, 0.15, 0.05, 0.25)
		match race:
			"fera":
				ac = Color(0.95, 0.6, 0.2, 0.25)
			"anao":
				ac = Color(1.0, 0.8, 0.3, 0.25)
			"humano_guerreiro":
				ac = Color(0.5, 0.8, 1.0, 0.2)
		var r := 34.0 + sin(t * 20.0) * 3.0
		if race == "humano_guerreiro":
			r = 130.0
		draw_set_transform(Vector2(0, 14), 0.0, Vector2(1.0, 0.5))
		draw_circle(Vector2.ZERO, r, ac)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	draw_set_transform(Vector2(0, 14), 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 20.0, Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	var mod := Color.WHITE
	if active:
		match base_race():
			"barbaro":
				mod = Color(1.25, 0.8, 0.75)
			"fera":
				mod = Color(1.2, 1.0, 0.75)
			"anao":
				mod = Color(1.2, 1.1, 0.8)
	if hurt_flash > 0.0:
		mod = Color(1.6, 0.55, 0.5)
	var moving := velocity.length() > 20.0
	# a arma fica atrás do corpo quando você está de costas
	var weapon_behind := f.y < -0.5 and absf(f.x) < absf(f.y) * 0.9
	if weapon_behind:
		_draw_weapon_at_hand()
	Sprites.draw(self, race, f, moving, t, Vector2(0, 14), mod)
	if not weapon_behind:
		_draw_weapon_at_hand()
	if race == "draconico" and heart_uses > 0 and f.y >= 0.0:
		draw_circle(Vector2(0, -24), 2.5, Color(1.0, 0.45, 0.1, 0.5 + 0.3 * sin(t * 4.0)))

	if breath_t > 0.0:
		var a := breath_dir.angle()
		for i in 4:
			var rr := 70.0 + i * 55.0
			draw_arc(Vector2.ZERO, rr, a - 0.55, a + 0.55, 12, Color(1.0, 0.5 - i * 0.08, 0.1, breath_t * 1.6), 26.0)


## A arma nas mãos do sprite (as mãos ficam um pouco acima do centro do corpo).
func _draw_weapon_at_hand() -> void:
	draw_set_transform(Vector2(0, -8), 0.0, Vector2.ONE)
	_draw_weapon()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_weapon() -> void:
	var axe_dir := facing
	if swing_t > 0.0 and not rd["ranged"]:
		var prog := 1.0 - swing_t / SWING_TIME
		axe_dir = swing_dir.rotated(lerpf(-attack_arc * 0.55, attack_arc * 0.55, prog))
	var n := axe_dir.orthogonal()
	var hand := axe_dir * 14.0 + n * 10.0
	match race:
		"barbaro":
			var tip := hand + axe_dir * 36.0
			draw_line(hand, tip, Color(0.42, 0.27, 0.13), 4.0)
			draw_colored_polygon(PackedVector2Array([tip - axe_dir * 13.0 + n * 2.0, tip - axe_dir * 17.0 + n * 15.0,
				tip + axe_dir * 5.0 + n * 15.0, tip + axe_dir * 1.0 + n * 2.0]), Color(0.82, 0.84, 0.9))
		"fera":
			for i in 3:
				var b := hand + n * (i - 1) * 4.0
				draw_line(b, b + axe_dir * 14.0, Color(0.95, 0.95, 0.9), 2.0)
		"anao":
			var tip := hand + axe_dir * 30.0
			draw_line(hand, tip, Color(0.42, 0.27, 0.13), 5.0)
			draw_rect(Rect2(tip - Vector2(9, 9), Vector2(18, 18)), Color(0.6, 0.6, 0.65))
			draw_rect(Rect2(tip - Vector2(9, 9), Vector2(18, 18)), Color(0.9, 0.75, 0.4), false, 2.0)
		"draconico":
			var tip := hand + axe_dir * 52.0
			draw_line(hand - axe_dir * 14.0, tip, Color(0.35, 0.25, 0.18), 3.0)
			draw_colored_polygon(PackedVector2Array([tip + n * 4.0, tip + axe_dir * 14.0, tip - n * 4.0]), Color(0.85, 0.85, 0.95))
		"humano_guerreiro":
			var tip := hand + axe_dir * 38.0
			draw_line(hand, tip, Color(0.85, 0.87, 0.92), 4.0)
			draw_line(hand + n * 6.0, hand - n * 6.0, Color(0.7, 0.6, 0.3), 3.0)
		"humano":
			var tip := hand + axe_dir * 26.0
			draw_line(hand, tip, Color(0.75, 0.75, 0.78), 3.0)
			draw_line(hand + n * 4.0, hand - n * 4.0, Color(0.45, 0.32, 0.2), 3.0)
		"humano_clerigo":
			var tip := hand + axe_dir * 28.0
			draw_line(hand, tip, Color(0.5, 0.4, 0.3), 4.0)
			draw_circle(tip, 7.0, Color(0.95, 0.85, 0.4))
		"fada":
			draw_arc(hand, 16.0, axe_dir.angle() - 1.2, axe_dir.angle() + 1.2, 10, Color(0.6, 0.45, 0.25), 3.0)
			draw_line(hand + Vector2.from_angle(axe_dir.angle() - 1.2) * 16.0, hand + Vector2.from_angle(axe_dir.angle() + 1.2) * 16.0, Color(0.9, 0.9, 0.9, 0.7), 1.0)
		"humano_mago":
			var tip := hand + axe_dir * 34.0
			draw_line(hand - axe_dir * 8.0, tip, Color(0.45, 0.3, 0.2), 3.0)
			draw_circle(tip, 6.0, Color(0.6, 0.6, 1.0))
	if swing_t > 0.0 and not rd["ranged"]:
		var a := swing_dir.angle()
		var alpha := swing_t / SWING_TIME
		var arc := attack_arc * (1.45 if race == "fera" and skill_t > 0.0 else 1.0)
		var col := Color(1.0, 0.5, 0.3, alpha * 0.8) if skill_t > 0.0 else Color(1, 1, 1, alpha * 0.7)
		draw_arc(Vector2.ZERO, attack_range * 0.75, a - arc * 0.5, a + arc * 0.5, 20, col, 12.0)

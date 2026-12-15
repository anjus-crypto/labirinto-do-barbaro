extends CharacterBody2D
## Monstros do Labirinto.

const Data := preload("res://scripts/data.gd")
const Sprites := preload("res://scripts/sprites.gd")

var main: Node
var player: Node2D
var kind := "rastejante"
var max_hp := 30.0
var hp := 30.0
var speed := 150.0
var dmg := 8.0
var radius := 13.0
var color := Color.WHITE
var is_boss := false

var spawn_t := 0.7
var stun_t := 0.0
var flash := 0.0
var atk_cd := 1.0
var state_t := 2.5
var mode := "chase"
var charge_dir := Vector2.RIGHT
var charge_hit := false
var strafe := 1.0
var knock := Vector2.ZERO
var enraged := false
var poison_dps := 0.0
var poison_t := 0.0
var poison_tick := 0.0
var weak := false   # ponto fraco revelado pela Memória do Jogador


func setup(k: String, floor_num: int) -> void:
	kind = k
	var d: Dictionary = Data.ENEMIES[k]
	is_boss = k == "guardiao"
	var hp_scale := 1.0 + (floor_num - 1) * 0.22
	var dmg_scale := 1.0 + (floor_num - 1) * 0.10
	max_hp = d["hp"] * hp_scale
	hp = max_hp
	speed = d["speed"]
	dmg = d["dmg"] * dmg_scale
	radius = d["radius"]
	color = d["color"]
	strafe = 1.0 if randf() < 0.5 else -1.0
	if k == "arqueiro":
		atk_cd = randf_range(1.0, 2.0)


func _ready() -> void:
	add_to_group("enemies")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	collision_layer = 4
	collision_mask = 1 | 4
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = radius
	cs.shape = c
	add_child(cs)


func _physics_process(delta: float) -> void:
	queue_redraw()
	if main.state != "playing" or not is_instance_valid(player):
		return
	if spawn_t > 0.0:
		spawn_t -= delta
		return
	flash -= delta
	atk_cd -= delta

	if poison_t > 0.0:
		poison_t -= delta
		poison_tick -= delta
		if poison_tick <= 0.0:
			poison_tick = 1.0
			_hurt(poison_dps, Color(0.5, 1.0, 0.3), false)
			if hp <= 0.0:
				return

	var to: Vector2 = player.global_position - global_position
	var dist := to.length()
	var dir := to / maxf(dist, 0.001)
	var move := Vector2.ZERO

	# com uma parede no meio, segue pelos corredores em vez de ir reto
	var blind: bool = main.maze != null and mode == "chase" and not main.line_clear(global_position, player.global_position, radius * 0.8)

	if stun_t > 0.0:
		stun_t -= delta
	elif blind:
		var goal: Vector2 = main.maze.next_point(global_position, player.global_position)
		move = (goal - global_position).normalized() * speed
	else:
		match kind:
			"rastejante":
				move = dir * speed
				_contact(dist, 0.8)
			"arqueiro":
				if dist > 380.0:
					move = dir * speed
				elif dist < 240.0:
					move = -dir * speed
				else:
					move = dir.orthogonal() * speed * 0.5 * strafe
				if atk_cd <= 0.0 and dist < 560.0:
					atk_cd = randf_range(1.6, 2.4)
					main.spawn_projectile(global_position + dir * radius, dir * 300.0, dmg)
			"brutamontes":
				move = _charger(delta, dir, dist, 280.0, 0.6, 0.45, 560.0, 2.2, 1.3)
			"cacador":
				move = _charger(delta, dir, dist, 230.0, 0.35, 0.25, 720.0, 1.4, 1.0)
			"guardiao":
				move = _boss(delta, dir, dist)

	knock = knock.move_toward(Vector2.ZERO, 1400.0 * delta)
	velocity = move + knock
	move_and_slide()


func _contact(dist: float, cd: float) -> void:
	if dist < radius + 20.0 and atk_cd <= 0.0:
		player.take_damage(dmg, self)
		atk_cd = cd


## Persegue e, quando perto, prepara uma investida (brutamontes e caçadores).
func _charger(delta: float, dir: Vector2, dist: float, trigger: float, windup: float,
		charge_time: float, charge_speed: float, cooldown: float, dmg_mult: float) -> Vector2:
	match mode:
		"chase":
			_contact(dist, 1.0)
			if dist < trigger and atk_cd <= 0.0:
				mode = "windup"
				state_t = windup
				charge_dir = dir
			return dir * speed
		"windup":
			state_t -= delta
			if state_t <= 0.0:
				mode = "charge"
				state_t = charge_time
				charge_hit = false
			return Vector2.ZERO
		"charge":
			state_t -= delta
			if not charge_hit and dist < radius + 22.0:
				player.take_damage(dmg * dmg_mult, self)
				charge_hit = true
			if state_t <= 0.0:
				mode = "chase"
				atk_cd = cooldown
			return charge_dir * charge_speed
	return Vector2.ZERO


func _boss(delta: float, dir: Vector2, dist: float) -> Vector2:
	if not enraged and hp < max_hp * 0.5:
		enraged = true
		speed *= 1.35
		main.show_message("O Guardião está enfurecido!")
	match mode:
		"chase":
			_contact(dist, 1.0)
			state_t -= delta
			if state_t <= 0.0:
				var r := randi() % 3
				if r == 0:
					mode = "slam"
					state_t = 0.9
				elif r == 1:
					_volley()
					state_t = 2.2 if enraged else 2.8
				else:
					for i in 3:
						main.spawn_enemy("rastejante", global_position + Vector2.from_angle(randf() * TAU) * (radius + 50.0))
					state_t = 3.0
			return dir * speed
		"slam":
			state_t -= delta
			if state_t <= 0.0:
				if dist < 180.0 + 16.0:
					player.take_damage(dmg * 1.4, self)
				main.shake(14.0)
				main.ring_fx(global_position, 180.0, Color(1.0, 0.3, 0.2))
				mode = "chase"
				state_t = 2.0 if enraged else 2.6
			return Vector2.ZERO
	return Vector2.ZERO


func _volley() -> void:
	var n := 16 if enraged else 12
	var off := randf() * TAU
	for i in n:
		var a := off + TAU * float(i) / float(n)
		main.spawn_projectile(global_position + Vector2.from_angle(a) * radius, Vector2.from_angle(a) * 230.0, dmg * 0.6)


func apply_poison(dps: float, t: float) -> void:
	poison_dps = maxf(poison_dps, dps)
	if poison_t <= 0.0:
		poison_tick = 1.0
	poison_t = t


func stun(t: float) -> void:
	stun_t = t * (0.3 if is_boss else 1.0)
	if kind == "brutamontes" or kind == "cacador":
		mode = "chase"


func take_damage(amount: float, kb: Vector2, crit: bool) -> void:
	if hp <= 0.0 or spawn_t > 0.0:
		return
	if weak:
		amount *= 1.6
	var kb_mult := 0.2 if is_boss else (0.5 if kind == "brutamontes" or kind == "cacador" else 1.0)
	knock += kb * kb_mult
	_hurt(amount, Color(1, 0.9, 0.2) if crit else Color.WHITE, crit)


func _hurt(amount: float, col: Color, big: bool) -> void:
	hp -= amount
	flash = 0.1
	var label := str(int(ceil(amount))) + ("!" if big else "")
	main.float_text(global_position + Vector2(randf_range(-10, 10), -radius - 10), label, col, 24 if big else 17)
	if hp <= 0.0:
		remove_from_group("enemies")
		main.on_enemy_killed(self)
		queue_free()


func _draw() -> void:
	if spawn_t > 0.0:
		var k := 1.0 - spawn_t / 0.7
		draw_circle(Vector2.ZERO, radius * 1.6 * k, Color(0.3, 0.0, 0.4, 0.6))
		draw_arc(Vector2.ZERO, radius * 1.6, 0.0, TAU, 24, Color(0.7, 0.3, 1.0, 0.8), 2.0)
		return
	var mod := Color.WHITE
	if flash > 0.0:
		mod = Color(3.0, 3.0, 3.0)
	elif poison_t > 0.0:
		mod = Color(0.75, 1.3, 0.65)
	elif enraged:
		mod = Color(1.35, 0.8, 0.8)
	var face := Vector2.RIGHT
	if is_instance_valid(player):
		face = (player.global_position - global_position).normalized()
	var feet := Vector2(0, radius * 0.7)

	draw_set_transform(feet, 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, radius, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	Sprites.draw(self, kind, face, velocity.length() > 10.0, Time.get_ticks_msec() * 0.001 + float(get_instance_id() % 7), feet, mod)
	var top := feet.y - Sprites.height(kind)
	if kind == "cacador" or kind == "arqueiro":
		# a arma na mão
		var hand := Vector2(0, -6) + face * 10.0 + face.orthogonal() * 8.0
		if kind == "arqueiro":
			draw_arc(hand + face * 4.0, 13.0, face.angle() - 1.1, face.angle() + 1.1, 8, Color(0.4, 0.3, 0.2), 2.5)
		else:
			draw_line(hand, hand + face * 28.0, Color(0.78, 0.8, 0.84), 3.0)

	# ponto fraco
	if weak:
		var tw := Time.get_ticks_msec() * 0.004
		draw_arc(Vector2.ZERO, radius + 10.0, tw, tw + PI * 0.6, 12, Color(1, 0.9, 0.3), 3.0)
		draw_arc(Vector2.ZERO, radius + 10.0, tw + PI, tw + PI * 1.6, 12, Color(1, 0.9, 0.3), 3.0)

	# avisos de ataque
	if (kind == "brutamontes" or kind == "cacador") and mode == "windup":
		draw_line(Vector2.ZERO, charge_dir * 260.0, Color(1, 0.2, 0.2, 0.45), radius * 1.4)
	if kind == "guardiao" and mode == "slam":
		draw_circle(Vector2.ZERO, 180.0, Color(1, 0, 0, 0.12))
		draw_circle(Vector2.ZERO, 180.0 * (1.0 - state_t / 0.9), Color(1, 0, 0, 0.22))
		draw_arc(Vector2.ZERO, 180.0, 0.0, TAU, 40, Color(1, 0.2, 0.2, 0.7), 3.0)

	# atordoado
	if stun_t > 0.0:
		var tt := Time.get_ticks_msec() * 0.008
		for i in 3:
			var p := Vector2(0, top - 6) + Vector2.from_angle(tt + i * TAU / 3.0) * Vector2(14, 5)
			draw_circle(p, 3.0, Color(1, 0.95, 0.3))

	# barra de vida
	if not is_boss and hp < max_hp:
		var w := radius * 2.2
		draw_rect(Rect2(-w / 2.0, top - 8, w, 4), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(-w / 2.0, top - 8, w * maxf(hp, 0.0) / max_hp, 4), Color(0.9, 0.2, 0.2))

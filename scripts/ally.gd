extends Node2D
## Aliados invocados: espírito-fera (homem-fera) e espírito elemental (fada).

const ProjScript := preload("res://scripts/player_projectile.gd")

var main: Node
var owner_player: Node2D
var kind := "beast"       # beast ou elemental
var element := "vento"
var power := 1.0
var life := 15.0
var atk_cd := 0.5
var t := 0.0
var target: Node = null
var orbit := randf() * TAU
var comp: Dictionary = {}     # companheiro recrutado: {id, name, hp, max_hp, style, power, race}
var hurt_t := 0.0
var walk_dir := Vector2.ZERO

const Sprites := preload("res://scripts/sprites.gd")


func _ready() -> void:
	if kind == "companion":
		add_to_group("companions")
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	else:
		add_to_group("allies")


func _physics_process(delta: float) -> void:
	queue_redraw()
	if main.state != "playing" or not is_instance_valid(owner_player):
		return
	t += delta
	atk_cd -= delta
	if kind == "companion":
		_companion(delta)
		return
	life -= delta
	if life <= 0.0:
		main.ring_fx(global_position, 30.0, _color())
		queue_free()
		return
	if target == null or not is_instance_valid(target) or target.global_position.distance_to(owner_player.global_position) > 520.0:
		target = _find_target()
	if kind == "beast":
		_beast(delta)
	else:
		_elemental(delta)


## Companheiro: segue você, luta e pode morrer de verdade.
func _companion(delta: float) -> void:
	hurt_t -= delta
	if target == null or not is_instance_valid(target) or target.global_position.distance_to(owner_player.global_position) > 560.0:
		target = _find_target()
	var ranged: bool = comp["style"] == "ranged"
	var goal: Vector2 = owner_player.global_position + Vector2.from_angle(orbit) * 70.0
	if target != null:
		var tp: Vector2 = target.global_position
		goal = tp + (global_position - tp).normalized() * (260.0 if ranged else 26.0 + target.radius)
	var sees: bool = main.maze == null or main.line_clear(global_position, goal, 12.0)
	if not sees:
		goal = main.maze.next_point(global_position, goal)
	var to := goal - global_position
	walk_dir = Vector2.ZERO
	if to.length() > 8.0:
		var step := to.normalized() * minf(250.0 * delta, to.length())
		# bateu na parede: desliza por um dos eixos
		for s in [step, Vector2(step.x, 0), Vector2(0, step.y)]:
			if s != Vector2.ZERO and main.is_walkable(global_position + s):
				global_position += s
				walk_dir = to.normalized()
				break
	if global_position.distance_to(owner_player.global_position) > 700.0:
		var back: Vector2 = owner_player.global_position + Vector2.from_angle(orbit) * 40.0
		global_position = back if main.is_walkable(back) else owner_player.global_position
	var dmg: float = owner_player.damage * 0.6 * float(comp["power"])
	if target != null and atk_cd <= 0.0:
		var d: float = target.global_position.distance_to(global_position)
		if ranged and d < 520.0 and (main.maze == null or main.line_clear(global_position, target.global_position)):
			atk_cd = 0.9
			var p = ProjScript.new()
			p.main = main
			p.vel = (target.global_position - global_position).normalized() * 600.0
			p.dmg = dmg
			p.color = Color(0.8, 1.0, 0.7)
			p.radius = 5.0
			p.look = "arrow"
			p.position = global_position
			main.world.add_child(p)
		elif not ranged and d < 40.0 + target.radius:
			atk_cd = 0.7
			target.take_damage(dmg, (target.global_position - global_position).normalized() * 200.0, false)
	# monstros encostados machucam o companheiro
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.spawn_t > 0.0:
			continue
		if e.global_position.distance_to(global_position) < 24.0 + e.radius and hurt_t <= 0.0:
			hurt_t = 0.8
			comp["hp"] = float(comp["hp"]) - float(e.dmg) * 0.4
			main.float_text(global_position + Vector2(0, -30), str(int(e.dmg * 0.4)), Color(1.0, 0.6, 0.4), 14)
	if float(comp["hp"]) <= 0.0:
		comp["hp"] = 0.0
		main.on_companion_died(comp)
		main.ring_fx(global_position, 50.0, Color(0.6, 0.1, 0.1))
		queue_free()


func _find_target() -> Node:
	var best: Node = null
	var best_d := 480.0
	for e in get_tree().get_nodes_in_group("enemies"):
		var d: float = e.global_position.distance_to(owner_player.global_position)
		if d < best_d:
			best_d = d
			best = e
	return best


func _beast(delta: float) -> void:
	var goal: Vector2 = owner_player.global_position + Vector2.from_angle(orbit) * 50.0
	if target != null:
		goal = target.global_position
	var to := goal - global_position
	var spd := 330.0
	if to.length() > 6.0:
		global_position += to.normalized() * minf(spd * delta, to.length())
	if target != null and to.length() < 30.0 + target.radius and atk_cd <= 0.0:
		atk_cd = 0.6
		target.take_damage(owner_player.damage * 0.55 * power, to.normalized() * 160.0, false)


func _elemental(delta: float) -> void:
	orbit += delta * 1.6
	var goal: Vector2 = owner_player.global_position + Vector2.from_angle(orbit) * 55.0
	global_position = global_position.lerp(goal, minf(1.0, delta * 6.0))
	if target != null and atk_cd <= 0.0:
		atk_cd = 0.85
		var p = ProjScript.new()
		p.main = main
		p.vel = (target.global_position - global_position).normalized() * 520.0
		p.dmg = owner_player.damage * 0.5 * power
		p.color = _color()
		p.radius = 6.0
		p.burn = 5.0 if element == "fogo" else 0.0
		p.stun = 0.3 if element in ["terra", "raio"] else 0.0
		p.position = global_position
		main.world.add_child(p)
		if element == "agua":
			owner_player.heal(1.5 * power, false)


func _color() -> Color:
	if kind == "beast":
		return Color(0.9, 0.7, 0.35)
	match element:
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


func _draw() -> void:
	if kind == "companion":
		_draw_companion()
		return
	var c := _color()
	var fade := clampf(life / 2.0, 0.3, 1.0)
	if kind == "beast":
		var d := Vector2.RIGHT
		if target != null and is_instance_valid(target):
			d = (target.global_position - global_position).normalized()
		draw_circle(Vector2.ZERO, 22.0, Color(c, 0.18 * fade))
		draw_set_transform(Vector2.ZERO, d.angle(), Vector2(1.4, 0.9))
		draw_circle(Vector2.ZERO, 11.0, Color(c, 0.75 * fade))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_circle(d * 14.0, 7.0, Color(c.lightened(0.2), 0.85 * fade))
		draw_circle(d * 17.0 + d.orthogonal() * 3.0, 1.5, Color(1, 0.3, 0.1, fade))
		draw_circle(d * 17.0 - d.orthogonal() * 3.0, 1.5, Color(1, 0.3, 0.1, fade))
	else:
		var r := 8.0 + sin(t * 8.0) * 1.5
		draw_circle(Vector2.ZERO, r * 2.2, Color(c, 0.2 * fade))
		draw_circle(Vector2.ZERO, r, Color(c, 0.85 * fade))
		draw_circle(Vector2.ZERO, r * 0.4, Color(1, 1, 1, fade))


func _draw_companion() -> void:
	var f := Vector2.DOWN
	if target != null and is_instance_valid(target):
		f = (target.global_position - global_position).normalized()
	elif walk_dir.length() > 0.1:
		f = walk_dir
	draw_set_transform(Vector2(0, 14), 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 16.0, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var sheet := Sprites.npc_sheet(String(comp["id"]), String(comp.get("race", "humano")))
	var mod := Color(1.6, 0.55, 0.5) if hurt_t > 0.4 else Color.WHITE
	var behind := f.y < -0.5 and absf(f.x) < absf(f.y) * 0.9
	if behind:
		_draw_comp_weapon(f)
	Sprites.draw(self, sheet, f, walk_dir.length() > 0.1, t, Vector2(0, 14), mod)
	if not behind:
		_draw_comp_weapon(f)
	var top := 14.0 - Sprites.height(sheet)
	var frac := clampf(float(comp["hp"]) / float(comp["max_hp"]), 0.0, 1.0)
	draw_rect(Rect2(-22, top - 8, 44, 5), Color(0, 0, 0, 0.7))
	draw_rect(Rect2(-22, top - 8, 44 * frac, 5), Color(0.3, 0.85, 0.4))
	var font := ThemeDB.fallback_font
	draw_string_outline(font, Vector2(-70, top - 12), String(comp["name"]), HORIZONTAL_ALIGNMENT_CENTER, 140, 12, 3, Color.BLACK)
	draw_string(font, Vector2(-70, top - 12), String(comp["name"]), HORIZONTAL_ALIGNMENT_CENTER, 140, 12, Color(0.75, 1.0, 0.8))


func _draw_comp_weapon(f: Vector2) -> void:
	var hand := Vector2(0, -8) + f * 10.0 + f.orthogonal() * 8.0
	if comp["style"] == "ranged":
		draw_arc(hand + f * 6.0, 12.0, f.angle() - 1.1, f.angle() + 1.1, 8, Color(0.42, 0.3, 0.18), 2.5)
		draw_line(hand + f * 6.0 + Vector2.from_angle(f.angle() - 1.1) * 12.0, hand + f * 6.0 + Vector2.from_angle(f.angle() + 1.1) * 12.0, Color(0.8, 0.8, 0.75, 0.6), 1.0)
	else:
		draw_line(hand, hand + f * 26.0, Color(0.72, 0.72, 0.74), 3.0)
		draw_line(hand - f.orthogonal() * 5.0, hand + f.orthogonal() * 5.0, Color(0.4, 0.3, 0.2), 3.0)

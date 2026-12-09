extends Node2D
## Projéteis do jogador e dos aliados: flechas, orbes mágicos e bolas de fogo.

var main: Node
var vel := Vector2.ZERO
var dmg := 10.0
var color := Color.WHITE
var radius := 6.0
var pierce := 0
var explode := 0.0
var burn := 0.0
var stun := 0.0
var crit := false
var look := "orb"
var from_player := false
var life := 1.6
var hit := {}


func _physics_process(delta: float) -> void:
	queue_redraw()
	if main.state != "playing":
		return
	life -= delta
	position += vel * delta
	if life <= 0.0 or not main.is_walkable(global_position):
		_finish()
		return
	for e in get_tree().get_nodes_in_group("enemies"):
		if hit.has(e) or e.spawn_t > 0.0:
			continue
		if e.global_position.distance_to(global_position) < radius + e.radius:
			hit[e] = true
			if explode > 0.0:
				_finish()
				return
			_damage(e, dmg)
			if pierce <= 0:
				queue_free()
				return
			pierce -= 1


func _damage(e: Node, amount: float) -> void:
	e.take_damage(amount, vel.normalized() * 200.0, crit)
	if burn > 0.0:
		e.apply_poison(burn, 3.0)
	if stun > 0.0:
		e.stun(stun)
	if from_player and is_instance_valid(main.player):
		main.player.on_projectile_hit(e, amount)


func _finish() -> void:
	if explode > 0.0:
		main.ring_fx(global_position, explode, color)
		main.shake(6.0)
		for e in get_tree().get_nodes_in_group("enemies"):
			if e.global_position.distance_to(global_position) < explode + e.radius:
				_damage(e, dmg)
	queue_free()


func _draw() -> void:
	match look:
		"arrow":
			var d := vel.normalized()
			draw_line(-d * 16.0, d * 6.0, Color(0.8, 0.7, 0.5), 2.0)
			draw_colored_polygon(PackedVector2Array([d * 10.0, d * 2.0 + d.orthogonal() * 4.0, d * 2.0 - d.orthogonal() * 4.0]), color)
		"fireball":
			draw_circle(Vector2.ZERO, radius * 1.8, Color(color, 0.3))
			draw_circle(Vector2.ZERO, radius, color)
			draw_circle(Vector2.ZERO, radius * 0.5, Color(1, 1, 0.7))
		_:
			draw_circle(Vector2.ZERO, radius * 1.6, Color(color, 0.25))
			draw_circle(Vector2.ZERO, radius, color)

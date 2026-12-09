extends Node2D
## Projétil inimigo (flechas de osso e rajadas do guardião).

var main: Node
var vel := Vector2.ZERO
var dmg := 8.0
var life := 4.0


func _ready() -> void:
	add_to_group("enemy_projectiles")
	rotation = vel.angle()


func _physics_process(delta: float) -> void:
	if main.state != "playing":
		return
	position += vel * delta
	life -= delta
	if life <= 0.0 or not main.is_walkable(global_position):
		queue_free()
		return
	var p = main.player
	if p != null and p.invuln <= 0.0 and global_position.distance_to(p.global_position) < 20.0:
		p.take_damage(dmg, null)
		queue_free()


func _draw() -> void:
	draw_line(Vector2(-12, 0), Vector2(4, 0), Color(0.75, 0.9, 1.0, 0.5), 4.0)
	draw_circle(Vector2(4, 0), 5.0, Color(0.7, 0.9, 1.0))
	draw_circle(Vector2(4, 0), 2.5, Color.WHITE)

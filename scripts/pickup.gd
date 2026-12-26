extends Node2D
## Itens no chão do Labirinto: pedras mágicas, orbes de vida e o baú da Memória.

var main: Node
var kind := "stone"     # stone, heal, chest
var value := 1
var vel := Vector2.ZERO
var t := 0.0
var force_magnet := false


func _ready() -> void:
	add_to_group("pickups")
	vel = Vector2.from_angle(randf() * TAU) * randf_range(60.0, 160.0)


func _physics_process(delta: float) -> void:
	if main.state != "playing" or main.mode != "labyrinth":
		return
	t += delta
	var p = main.player
	vel = vel.move_toward(Vector2.ZERO, 300.0 * delta)
	var to: Vector2 = p.global_position - global_position
	var d := to.length()
	if kind == "chest":
		if d < 40.0:
			main.open_chest(self)
		return
	if (d < 110.0 or force_magnet) and t > 0.3:
		vel = to.normalized() * maxf(380.0, 900.0 - d)
	position += vel * delta
	if d < 22.0:
		if kind == "stone":
			p.stones += value
			main.som.tocar("clique", 0.5, 1.4)
		else:
			p.heal(value, true)
			main.som.tocar("cura", 0.6)
		queue_free()

extends Node2D
## Companheiro do grupo nos corredores do Labirinto: só acompanha você.
## Dentro do covil quem luta é o aliado do combate (nucleo/combate.gd).

var main: Node
var owner_player: Node2D
var comp: Dictionary = {}     # {id, name, hp, max_hp, style, power, race}
var orbit := 0.0
var walk_dir := Vector2.ZERO


func _ready() -> void:
	add_to_group("companions")


func _physics_process(delta: float) -> void:
	walk_dir = Vector2.ZERO
	if main.state != "playing" or main.mode != "labyrinth" or main.maze == null:
		return
	var longe := global_position.distance_to(owner_player.global_position)
	if longe > 700.0:
		global_position = owner_player.global_position
		return
	var goal: Vector2 = owner_player.global_position + Vector2.from_angle(orbit) * 70.0
	if not main.line_clear(global_position, goal, 12.0):
		goal = main.maze.next_point(global_position, owner_player.global_position)
	var to := goal - global_position
	if to.length() < 10.0:
		return
	var step := to.normalized() * minf(250.0 * delta, to.length())
	# bateu na parede: desliza por um dos eixos
	for s in [step, Vector2(step.x, 0), Vector2(0, step.y)]:
		if s != Vector2.ZERO and main.is_walkable(global_position + s):
			global_position += s
			walk_dir = to.normalized()
			return

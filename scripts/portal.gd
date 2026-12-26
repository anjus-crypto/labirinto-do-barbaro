extends Node2D
## Portal que leva para o acampamento e depois ao próximo andar.

var main: Node
var t := 0.0


func _ready() -> void:
	add_to_group("portal")


func _process(delta: float) -> void:
	t += delta
	if is_queued_for_deletion() or main.state != "playing" or main.mode != "labyrinth":
		return
	if t > 0.5 and main.player.global_position.distance_to(global_position) < 40.0:
		main.enter_portal()

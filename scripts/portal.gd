extends Node2D
## Portal que leva para o acampamento e depois ao próximo andar.

var main: Node
var t := 0.0


func _ready() -> void:
	add_to_group("portal")


func _process(delta: float) -> void:
	t += delta
	queue_redraw()
	if is_queued_for_deletion():
		return
	if main.state == "playing" and t > 0.5 and main.player.global_position.distance_to(global_position) < 40.0:
		main.enter_portal()


func _draw() -> void:
	for i in 5:
		var r := 52.0 - i * 9.0 + sin(t * 3.0 + i) * 3.0
		draw_circle(Vector2.ZERO, r, Color(0.45, 0.2, 0.9, 0.16 + i * 0.1))
	for i in 3:
		var a := t * (2.0 + i) + i * 2.0
		draw_arc(Vector2.ZERO, 30.0 + i * 8.0, a, a + 2.2, 16, Color(0.85, 0.7, 1.0, 0.8), 2.0)
	var font := ThemeDB.fallback_font
	draw_string_outline(font, Vector2(-80, -66), "PORTAL", HORIZONTAL_ALIGNMENT_CENTER, 160, 18, 4, Color.BLACK)
	draw_string(font, Vector2(-80, -66), "PORTAL", HORIZONTAL_ALIGNMENT_CENTER, 160, 18, Color(0.9, 0.8, 1.0))

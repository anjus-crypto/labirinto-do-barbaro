extends Node2D
## Efeitos visuais simples: texto flutuante e anel de impacto.

var kind := "text"   # text, ring
var text := ""
var color := Color.WHITE
var size := 18
var radius := 100.0
var t := 0.0
var duration := 0.8


func _ready() -> void:
	z_index = 50
	if kind == "ring":
		duration = 0.4


func _process(delta: float) -> void:
	t += delta
	if kind == "text":
		position.y -= 40.0 * delta
	if t >= duration:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var k := t / duration
	if kind == "text":
		var font := ThemeDB.fallback_font
		var a := clampf(1.0 - (k - 0.5) * 2.0, 0.0, 1.0)
		draw_string_outline(font, Vector2(-100, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 200, size, 4, Color(0, 0, 0, a))
		draw_string(font, Vector2(-100, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 200, size, Color(color, a))
	else:
		draw_arc(Vector2.ZERO, radius * (0.3 + 0.7 * k), 0.0, TAU, 48, Color(color, 1.0 - k), 8.0 * (1.0 - k) + 1.0)

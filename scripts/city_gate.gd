extends Node2D
## O Portal do Labirinto, no centro da Praça: um anel de pedra antiga com runas.
## Fechado, o centro é um poço escuro e as runas estão apagadas; aberto, gira em roxo.

var t := 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _ring(r0: float, r1: float, col: Color) -> void:
	draw_arc(Vector2.ZERO, (r0 + r1) / 2.0, 0, TAU, 64, col, r1 - r0)


func _draw() -> void:
	var main = get_parent().main
	var open: bool = main != null and main.portal_open()
	# sombra e anel de pedra em blocos
	draw_circle(Vector2(6, 10), 96.0, Color(0, 0, 0, 0.35))
	_ring(70.0, 94.0, Color(0.42, 0.4, 0.38))
	for i in 16:
		var a := TAU * i / 16.0
		draw_line(Vector2.from_angle(a) * 70.0, Vector2.from_angle(a) * 94.0, Color(0.18, 0.16, 0.16), 2.0)
		var mid := Vector2.from_angle(a + TAU / 32.0)
		# runas: apagadas quando fechado, acesas quando aberto
		var rc := Color(0.75, 0.55, 1.0, 0.6 + 0.4 * sin(t * 3.0 + i)) if open else Color(0.25, 0.23, 0.24)
		var p := mid * 82.0
		draw_line(p - mid.orthogonal() * 4.0, p + mid.orthogonal() * 4.0, rc, 2.0)
		draw_line(p, p + mid * 4.0, rc, 2.0)
	draw_arc(Vector2.ZERO, 94.0, 0, TAU, 48, Color(0.1, 0.08, 0.08), 3.0)
	draw_arc(Vector2.ZERO, 91.0, PI * 1.05, PI * 1.6, 16, Color(1, 1, 1, 0.12), 3.0)
	draw_arc(Vector2.ZERO, 70.0, 0, TAU, 48, Color(0.1, 0.08, 0.08), 3.0)
	if open:
		draw_circle(Vector2.ZERO, 70.0, Color(0.08, 0.03, 0.14))
		for i in 5:
			var r := 66.0 - i * 12.0 + sin(t * 3.0 + i) * 3.0
			draw_circle(Vector2.ZERO, r, Color(0.45, 0.2, 0.9, 0.12 + i * 0.09))
		for i in 3:
			var a := t * (1.5 + i) + i * 2.0
			draw_arc(Vector2.ZERO, 30.0 + i * 12.0, a, a + 2.4, 16, Color(0.85, 0.7, 1.0, 0.8), 2.0)
	else:
		draw_circle(Vector2.ZERO, 70.0, Color(0.06, 0.05, 0.06))
		draw_circle(Vector2(-14, -14), 40.0, Color(0.1, 0.09, 0.1))
		for i in 6:
			var a := float(i) * TAU / 6.0
			draw_line(Vector2.from_angle(a) * 16.0, Vector2.from_angle(a + 0.3) * 66.0, Color(0.16, 0.14, 0.16), 2.0)
	var font := ThemeDB.fallback_font
	draw_string_outline(font, Vector2(-120, -108), "PORTAL DO LABIRINTO", HORIZONTAL_ALIGNMENT_CENTER, 240, 16, 5, Color.BLACK)
	draw_string(font, Vector2(-120, -108), "PORTAL DO LABIRINTO", HORIZONTAL_ALIGNMENT_CENTER, 240, 16, Color(0.9, 0.8, 1.0) if open else Color(0.62, 0.6, 0.6))

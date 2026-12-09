extends Node2D
## Itens no chão: pedras mágicas, orbes de vida e essências.

const Data := preload("res://scripts/data.gd")
const ESSENCE_LIFETIME := 30.0

var main: Node
var kind := "stone"     # stone, heal, essence
var value := 1          # pedras ou vida
var essence_id := ""
var vel := Vector2.ZERO
var t := 0.0
var force_magnet := false
var offered := false


func _ready() -> void:
	add_to_group("pickups")
	vel = Vector2.from_angle(randf() * TAU) * randf_range(60.0, 160.0)


func _physics_process(delta: float) -> void:
	queue_redraw()
	if main.state != "playing":
		return
	t += delta
	var p = main.player
	vel = vel.move_toward(Vector2.ZERO, 300.0 * delta)
	var to: Vector2 = p.global_position - global_position
	var d := to.length()

	if kind == "chest":
		position += vel * delta
		if d < 34.0:
			main.open_chest(self)
		return

	if kind == "essence":
		# Essências não são atraídas: o jogador decide se quer pegá-las.
		if t > ESSENCE_LIFETIME:
			main.float_text(global_position, "a essência se dissipou", Color(0.7, 0.7, 0.8), 16)
			queue_free()
			return
		position += vel * delta
		if d < 28.0 and t > 0.6 and not offered:
			offered = true
			main.offer_essence(self)
		elif d > 60.0:
			offered = false
		return

	if (d < 110.0 or force_magnet) and t > 0.3:
		vel = to.normalized() * maxf(380.0, 900.0 - d)
	position += vel * delta
	if d < 22.0:
		if kind == "stone":
			p.stones += value
		else:
			p.heal(value, true)
		queue_free()


func _draw() -> void:
	var pulse := 1.0 + sin(t * 6.0) * 0.15
	match kind:
		"chest":
			draw_circle(Vector2.ZERO, 30.0 * pulse, Color(1.0, 0.85, 0.3, 0.12))
			draw_rect(Rect2(-16, -10, 32, 22), Color(0.45, 0.28, 0.12))
			draw_rect(Rect2(-17, -14, 34, 8), Color(0.55, 0.35, 0.15))
			draw_rect(Rect2(-16, -10, 32, 22), Color(0.85, 0.7, 0.3), false, 2.0)
			draw_rect(Rect2(-3, -8, 6, 7), Color(1.0, 0.85, 0.3))
		"stone":
			var s := 4.0 + minf(value, 10) * 0.6
			draw_circle(Vector2.ZERO, s * 1.8 * pulse, Color(1.0, 0.8, 0.2, 0.2))
			draw_colored_polygon(PackedVector2Array([Vector2(0, -s), Vector2(s * 0.8, 0), Vector2(0, s), Vector2(-s * 0.8, 0)]), Color(1.0, 0.78, 0.25))
			draw_line(Vector2(0, -s), Vector2(0, s), Color(1, 1, 0.8, 0.8), 1.0)
		"heal":
			draw_circle(Vector2.ZERO, 14.0 * pulse, Color(1.0, 0.2, 0.3, 0.2))
			draw_circle(Vector2(-4, -2), 5.0, Color(1, 0.25, 0.3))
			draw_circle(Vector2(4, -2), 5.0, Color(1, 0.25, 0.3))
			draw_colored_polygon(PackedVector2Array([Vector2(-9, 0), Vector2(9, 0), Vector2(0, 10)]), Color(1, 0.25, 0.3))
		"essence":
			var c: Color = Data.ESSENCES[essence_id]["color"]
			var left := ESSENCE_LIFETIME - t
			if left < 8.0 and int(t * 6.0) % 2 == 0:
				c.a = 0.35
			draw_circle(Vector2.ZERO, 26.0 * pulse, Color(c, 0.15 * c.a))
			draw_circle(Vector2.ZERO, 16.0 * pulse, Color(c, 0.3 * c.a))
			for i in 4:
				var a := t * 2.0 + TAU * float(i) / 4.0
				draw_circle(Vector2.from_angle(a) * 20.0, 2.5, c)
			draw_circle(Vector2.ZERO, 9.0, c)
			draw_circle(Vector2.ZERO, 4.0, Color(1, 1, 1, c.a))
			var font := ThemeDB.fallback_font
			draw_string(font, Vector2(-40, -30), "Rank %d" % Data.ESSENCES[essence_id]["rank"], HORIZONTAL_ALIGNMENT_CENTER, 80, 14, Color(1, 1, 1, c.a))

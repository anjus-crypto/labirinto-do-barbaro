extends Node2D
## Outros exploradores perdidos dentro do Labirinto.

const Sprites := preload("res://scripts/sprites.gd")

var main: Node
var kind := "ferido"      # ferido, mercador, parceiro, andarilho
var who := ""
var race := "humano"
var t := 0.0


func _ready() -> void:
	add_to_group("explorers")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2(0, 14), 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 17.0, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var sheet := Sprites.npc_sheet("expl_" + who, race)
	var face := Vector2.DOWN
	if is_instance_valid(main.player):
		face = (main.player.global_position - global_position).normalized()
	Sprites.draw(self, sheet, face, false, t, Vector2(0, 14))
	var top := 14.0 - Sprites.height(sheet)
	var font := ThemeDB.fallback_font
	var label := who
	if kind == "ferido":
		label += " (ferido)"
	draw_string_outline(font, Vector2(-90, top - 4), label, HORIZONTAL_ALIGNMENT_CENTER, 180, 13, 4, Color.BLACK)
	draw_string(font, Vector2(-90, top - 4), label, HORIZONTAL_ALIGNMENT_CENTER, 180, 13, Color(0.8, 0.95, 1.0))
	var it = main.interact_target
	if it is Node and it == self:
		var txt := "[E] Falar"
		draw_string_outline(font, Vector2(-90, top - 20), txt, HORIZONTAL_ALIGNMENT_CENTER, 180, 14, 4, Color.BLACK)
		draw_string(font, Vector2(-90, top - 20), txt, HORIZONTAL_ALIGNMENT_CENTER, 180, 14, Color(1, 0.85, 0.4))

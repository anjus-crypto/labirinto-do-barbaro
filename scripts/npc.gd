extends Node2D
## NPC da cidade: anda perto de casa, olha para o jogador e pode conversar.

var main: Node
var npc_id := ""
var home := Vector2.ZERO
var goal := Vector2.ZERO
var wait := 0.0
var facing := Vector2.DOWN
var t := 0.0
var moving := false

const Sprites := preload("res://scripts/sprites.gd")


func _ready() -> void:
	add_to_group("npcs")
	home = position
	goal = position
	t = randf() * 10.0
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _physics_process(delta: float) -> void:
	queue_redraw()
	if main.state != "playing" and main.state != "chat":
		return
	t += delta
	var p = main.player
	moving = false
	var near: bool = p.global_position.distance_to(global_position) < 110.0
	if near or (main.state == "chat" and main.chat_npc == npc_id):
		facing = (p.global_position - global_position).normalized()
		return
	wait -= delta
	var to := goal - position
	if to.length() < 4.0:
		if wait <= 0.0:
			goal = home + Vector2(randf_range(-60, 60), randf_range(-40, 40))
			if not main.is_walkable(goal):
				goal = home
			wait = randf_range(1.5, 4.0)
	else:
		var step := to.normalized() * 45.0 * delta
		position += step
		moving = true
		facing = to.normalized()


func _draw() -> void:
	var info: Dictionary = main.npc_info(npc_id)
	var mem: Dictionary = main.npc_mem(npc_id)
	var race: String = info["race"]
	draw_set_transform(Vector2(0, 14), 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 17.0, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var sheet := Sprites.npc_sheet(npc_id, race)
	Sprites.draw(self, sheet, facing, moving, t, Vector2(0, 14))
	var top := 14.0 - Sprites.height(sheet)

	var font := ThemeDB.fallback_font
	# o nome só aparece depois que vocês conversaram
	var met: bool = int(mem["talks"]) > 0 or mem["knows_name"]
	var label: String = info["name"] if met else ""
	var col := Color(1, 1, 1, 0.9)
	if mem["revealed"]:
		col = Color(0.8, 0.6, 1.0)
		label += " (espírito)"
	if main.in_party(npc_id):
		col = Color(0.7, 1.0, 0.75)
		label += " (grupo)"
	if label != "":
		draw_string_outline(font, Vector2(-90, top - 4), label, HORIZONTAL_ALIGNMENT_CENTER, 180, 13, 4, Color.BLACK)
		draw_string(font, Vector2(-90, top - 4), label, HORIZONTAL_ALIGNMENT_CENTER, 180, 13, col)
	var it = main.interact_target
	if it is Node and it == self:
		var a := 0.6 + 0.4 * sin(t * 6.0)
		draw_string_outline(font, Vector2(-90, top - 20), "[E] Conversar", HORIZONTAL_ALIGNMENT_CENTER, 180, 14, 4, Color(0, 0, 0, a))
		draw_string(font, Vector2(-90, top - 20), "[E] Conversar", HORIZONTAL_ALIGNMENT_CENTER, 180, 14, Color(1, 0.85, 0.4, a))

extends Node3D
## Vitrine dos modelos: godot --path . testes/vitrine.tscn -- <pasta> [racas|monstros]
const Humano := preload("res://visao/humano3d.gd")
const Mon := preload("res://visao/monstro3d.gd")
const Cat := preload("res://nucleo/catalogo.gd")
const Arte := preload("res://visao/arte.gd")

class Falso:
	var estado := "andar"
	var t := 0.0
	var golpe := {}
	var movendo := true
	func tempo_preparo(): return 0.8
	func tempo_recup(): return 0.8

var itens: Array = []
var falso := Falso.new()

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var pasta: String = a[0]
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.rotation_degrees = Vector3(-45, 0, 0)
	add_child(cam)
	cam.current = true
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("20222c")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("8a90a8")
	env.environment.ambient_light_energy = 0.7
	add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, 35, 0)
	sol.light_energy = 1.1
	add_child(sol)
	if a[1] == "racas":
		cam.size = 8.0
		cam.position = Vector3(0, 14, 14)
		var estados := [["livre", "", 0.0, 0.0], ["livre", "", 0.0, 2.3], ["leve", "preparo", 1.0, 0.0], ["leve", "ativo", 0.5, 0.0], ["pesado", "preparo", 1.0, 0.0], ["pesado", "ativo", 0.6, 0.0], ["esquiva", "", 0.4, 0.0]]
		var racas := Humano.APARENCIA.keys()
		for i in racas.size():
			for j in estados.size():
				var h := Humano.new()
				add_child(h)
				h.montar(racas[i])
				h.position = Vector3((i - 4) * 1.55, 0, (j - 3) * 1.55 )
				h.rotation.y = 0.5
				itens.append([h, estados[j]])
	else:
		cam.size = 14.5
		cam.position = Vector3(0, 14, 14)
		var l: Array = Cat.lista()
		var ini := int(a[1]) * 22
		for n in 22:
			var i := ini + n
			if i >= l.size(): break
			var m := Mon.new()
			add_child(m)
			m.montar(l[i])
			m.position = Vector3((n % 6 - 2.5) * 3.9, 0, (n / 6 - 1.5) * 4.6)
			m.rotation.y = 0.55
			if n % 4 == 1: m.endurecer(true)
			var t := Label3D.new()
			t.text = "%d %s" % [i + 1, l[i]["nome"]]
			t.font_size = 40
			t.pixel_size = 0.008
			t.rotation_degrees.x = -45
			t.position = m.position + Vector3(0, 0.02, 1.35)
			add_child(t)
			itens.append([m, null])
	for q in 50:
		for it in itens:
			if it[1] == null:
				it[0].posar(falso, 0.016)
			else:
				var e: Array = it[1]
				it[0].posar({"estado": e[0], "fase": e[1], "p": e[2], "vel": e[3], "combo": 1, "graus": 110}, 0.016)
	await get_tree().create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta + "/vitrine_%s.png" % a[1])
	get_tree().quit()

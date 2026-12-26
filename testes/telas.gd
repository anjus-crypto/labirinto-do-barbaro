extends SceneTree
## Fotografa as telas que o teste automático não mostra. Precisa de janela.
## godot --path . -s res://testes/telas.gd -- --pasta DIR [--toque]

const Saber := preload("res://scripts/saber.gd")

var dir := ""
var passo := 0
var espera := 40
var m = null
var passos: Array = []


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	dir = a[a.find("--pasta") + 1]
	Saber.pasta = "user://teste_telas/"
	DirAccess.make_dir_recursive_absolute(Saber.pasta)
	for f in DirAccess.get_files_at(Saber.pasta):
		DirAccess.remove_absolute(Saber.pasta + f)
	change_scene_to_file("res://main.tscn")
	passos = [
		["01_titulo", func(): pass],
		["02_menu", func(): m._menu_titulo()],
		["03_ajudas", func(): m._open_config("nova")],
		["04_raca", func(): m.screens._confirm_config()],
		["05_cena", _cena],
		["06_cidade", func(): m._gen_names(); m._enter_city_start(); m.close_menu()],
		["07_povo", func(): m._building_action("home_barbaro")],
		["08_mascarados", func(): m._building_action("masked")],
		["09_labirinto", func(): m.floor_num = 3; m._enter_labyrinth(); m.close_menu()],
		["10_essencia", func(): m.essencias.oferecer("roi_pedra", m.close_menu)],
		["11_no_corpo", _corpo],
		["12_alimentar", func(): m.essencias.ver(0, m.close_menu, true)],
		["13_acampamento", func(): m._open_camp()],
		["14_bestiario", _bestiario],
		["15_criatura", func(): m.essencias.criatura("touro_cinza", m.close_menu, 0)],
		["16_pausa", func(): m._menu_pausa()],
		["17_luta", func(): m.close_menu(); m._lutar_covil(m.covis[0]); m.close_menu()],
		["18_vida_baixa", func(): m.covil.c.h.vida = 14.0; m.covil.borda = Vector2.LEFT; m.covil.borda_t = 0.45],
		["19_morte", func(): m.covil.c.ultimo_golpe = m.covil.c.m.f["ataques"][0]["nome"]; m._on_luta_acabou("morreu")],
	]


func _cena() -> void:
	m.screens._select_race("barbaro")
	m.screens.finished.emit("race", "barbaro")
	m.rotas.abrir_cena()


func _corpo() -> void:
	m.ficha.nivel = 5
	for x in [["roi_pedra", "rubra"], ["touro_cinza", "verde"], ["sineira", "azul"]]:
		m.ficha.absorver(x[0], x[1])
	m.player.recalc()
	m.player.stones = 500
	m.essencias.abrir(m.close_menu, true)


func _bestiario() -> void:
	var f: Dictionary = m.saber.ficha("touro_cinza")
	f["vistas"] = 3
	f["vencido"] = 1
	m.saber.anotar_golpes("touro_cinza", ["investida", "chifrada"])
	m.essencias.bestiario(m.close_menu)


func _process(_d: float) -> bool:
	m = current_scene
	if m == null or not m.is_node_ready():
		return false
	if OS.get_cmdline_user_args().has("--toque") and not m.touch_mode:
		m.set_touch_mode(true)
	espera -= 1
	if espera == 1 and passo > 0:
		root.get_viewport().get_texture().get_image().save_png(dir.path_join(passos[passo - 1][0] + ".png"))
		if passo == passos.size():
			quit()
	if espera <= 0 and passo < passos.size():
		passos[passo][1].call()
		passo += 1
		espera = 45
	return false

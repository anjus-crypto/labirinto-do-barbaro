extends RefCounted
## Folhas de sprites medievais (feitas no Besprited por art/gerar_sprites.js).
## Cada folha tem 3 colunas (parado, passo A, passo B) e 3 linhas
## (de frente, de costas, de lado olhando para a direita).

const SCALE := 2.0
const SPECIAL_NPC := {
	"ordin": "npc_guarda", "vaskor": "npc_guarda",
	"aldric": "humano_mago", "celeste": "humano_clerigo",
}

static var _cache := {}


static func sheet(sheet_name: String) -> Texture2D:
	if _cache.has(sheet_name):
		return _cache[sheet_name]
	var tex: Texture2D = null
	var res_path := "res://sprites/%s.png" % sheet_name
	if ResourceLoader.exists(res_path):
		# versão exportada (navegador): a imagem já vem importada no pacote
		tex = load(res_path)
	else:
		# rodando direto da pasta: lê o PNG do disco
		var path := ProjectSettings.globalize_path(res_path)
		if FileAccess.file_exists(path):
			var img := Image.load_from_file(path)
			if img != null:
				tex = ImageTexture.create_from_image(img)
	_cache[sheet_name] = tex
	return tex


## Folha de um morador (ou companheiro): roupa escolhida pelo id.
static func npc_sheet(id: String, race: String) -> String:
	if SPECIAL_NPC.has(id):
		return SPECIAL_NPC[id]
	var r := race if race in ["humano", "barbaro", "fera", "fada", "anao", "draconico"] else "humano"
	return "npc_%s_%d" % [r, absi(id.hash()) % 2]


static func frame_size(sheet_name: String) -> Vector2:
	var tex := sheet(sheet_name)
	if tex == null:
		return Vector2(32, 48)
	return Vector2(tex.get_width() / 3.0, tex.get_height() / 3.0)


## Altura (em pixels do jogo) do topo do desenho acima dos pés.
static func height(sheet_name: String) -> float:
	return (frame_size(sheet_name).y - 4.0) * SCALE


## Desenha o quadro certo em `ci`, com os pés em `feet`.
static func draw(ci: CanvasItem, sheet_name: String, facing: Vector2, moving: bool, t: float,
		feet: Vector2 = Vector2.ZERO, mod: Color = Color.WHITE) -> void:
	var tex := sheet(sheet_name)
	if tex == null:
		return
	var fs := frame_size(sheet_name)
	var row := 0
	var flip := false
	if absf(facing.x) > absf(facing.y) * 0.9:
		row = 2
		flip = facing.x < 0.0
	elif facing.y < 0.0:
		row = 1
	var col := 0
	if moving:
		col = [1, 0, 2, 0][int(t * 8.0) % 4]
	var src := Rect2(col * fs.x, row * fs.y, fs.x, fs.y)
	var size := fs * SCALE
	var y := feet.y - (fs.y - 2.0) * SCALE
	if flip:
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1, 1))
		ci.draw_texture_rect_region(tex, Rect2(-feet.x - size.x / 2.0, y, size.x, size.y), src, mod)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		ci.draw_texture_rect_region(tex, Rect2(feet.x - size.x / 2.0, y, size.x, size.y), src, mod)

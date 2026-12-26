extends Control
## Capa animada da tela inicial. Surge do escuro, fica viva (brasas, tochas, portal, olhos)
## e, quando o jogador entra, mergulha pelo portal até o menu.

const ARTE := preload("res://texturas/capa.jpg")

# posições medidas na ilustração (1920 x 1080)
const SEGURO := Rect2(300, 60, 1320, 1005)   # o que nunca pode ser cortado: título e frase
const PORTAL := Vector2(960, 495)
const TOCHAS := [Vector2(203, 430), Vector2(572, 460), Vector2(650, 466), Vector2(1444, 450), Vector2(1565, 440)]
const OLHOS := [Vector2(718, 556), Vector2(743, 556), Vector2(861, 566), Vector2(879, 566),
	Vector2(1041, 536), Vector2(1058, 536), Vector2(1245, 516), Vector2(1275, 516)]
const BOTAO := Vector2(960, 912)

const SURGIR := 1.6      # segundos da abertura
const MERGULHO := 1.2    # segundos para atravessar o portal
const ESCURO := Color(0.03, 0.02, 0.04)

var main: Node
var entrando := false
var t := 0.0
var _mergulho := 0.0
var _brilho: GradientTexture2D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	clip_contents = true
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
	_brilho = GradientTexture2D.new()
	_brilho.gradient = g
	_brilho.fill = GradientTexture2D.FILL_RADIAL
	_brilho.fill_from = Vector2(0.5, 0.5)
	_brilho.fill_to = Vector2(1.0, 0.5)
	_brilho.width = 128
	_brilho.height = 128
	visible = false


## O jogador tocou, clicou ou apertou ENTER.
func entrar() -> void:
	if entrando:
		return
	entrando = true
	_mergulho = 0.0
	main.som.tocar("magia")


func _process(dt: float) -> void:
	var na_capa: bool = main.state == "title"
	if na_capa != visible:
		visible = na_capa
		t = 0.0
		entrando = false
	if not visible:
		return
	t += dt
	if entrando:
		_mergulho += dt / MERGULHO
		if _mergulho >= 1.0:
			entrando = false
			visible = false
			main._menu_titulo()
			return
	queue_redraw()


func _draw() -> void:
	var vs := size
	var abre := ease(clampf(t / SURGIR, 0.0, 1.0), 0.4)
	var m := clampf(_mergulho, 0.0, 1.0) if entrando else 0.0

	# enquadramento: cobre a tela sem nunca cortar o título
	var cobre := maxf(vs.x / 1920.0, vs.y / 1080.0)
	var e := minf(cobre, minf(vs.x / SEGURO.size.x, vs.y / SEGURO.size.y))
	var o := vs * 0.5 - SEGURO.get_center() * e
	o.x = _encosta(o.x, vs.x, 1920.0 * e)
	o.y = _encosta(o.y, vs.y, 1080.0 * e)

	# fundo para sobras em telas muito largas ou altas
	draw_rect(Rect2(Vector2.ZERO, vs), ESCURO)
	var f := Vector2(1920, 1080) * cobre
	draw_texture_rect(ARTE, Rect2((vs - f) * 0.5, f), false, Color(0.25, 0.22, 0.3))

	# câmera: aproxima na abertura, respira parada e avança no mergulho
	var zoom := (1.0 + 0.1 * (1.0 - abre) + 0.006 * (1.0 + sin(t * 0.8))) * (1.0 + 7.0 * m * m * m)
	var alvo := (o + PORTAL * e).lerp(vs * 0.5, ease(m, -2.0))
	var escala := e * zoom
	var origem := alvo - PORTAL * escala
	draw_set_transform(origem, 0.0, Vector2.ONE * escala)
	draw_texture_rect(ARTE, Rect2(0, 0, 1920, 1080), false)
	_efeitos(m)
	draw_set_transform(Vector2.ZERO)

	_brasas(vs, m)
	_textos(vs, o, e, abre * clampf(1.0 - m * 4.0, 0.0, 1.0))

	# clarão do portal e, no fim, o escuro do menu
	if m > 0.0:
		var raio := vs.length() * 2.0 * m * m
		_luz(vs * 0.5, raio, Color(0.82, 0.74, 1.0, smoothstep(0.25, 0.7, m)))
		draw_rect(Rect2(Vector2.ZERO, vs), Color(ESCURO, smoothstep(0.72, 1.0, m)))
	if abre < 1.0:
		draw_rect(Rect2(Vector2.ZERO, vs), Color(ESCURO, 1.0 - abre))


## Centraliza a sobra ou impede que apareça borda quando a imagem é maior que a tela.
static func _encosta(pos: float, tela: float, imagem: float) -> float:
	return clampf(pos, tela - imagem, 0.0) if imagem >= tela else (tela - imagem) * 0.5


func _luz(c: Vector2, raio: float, cor: Color) -> void:
	draw_texture_rect(_brilho, Rect2(c - Vector2.ONE * raio, Vector2.ONE * raio * 2.0), false, cor)


func _efeitos(m: float) -> void:
	# portal pulsando, com pontos de luz girando
	var pulso := 0.5 + 0.5 * sin(t * 2.0)
	_luz(PORTAL, 190.0 + 30.0 * pulso + 200.0 * m, Color(0.6, 0.45, 1.0, 0.22 + 0.14 * pulso + 0.4 * m))
	for i in 18:
		var an := TAU * i / 18.0 + t * (0.5 + 2.5 * m)
		var r := 150.0 + 14.0 * sin(t * 1.7 + i)
		_luz(PORTAL + Vector2(cos(an), sin(an)) * r, 9.0, Color(0.85, 0.75, 1.0, 0.35 + 0.3 * sin(t * 3.0 + i * 2.0)))
	# tochas tremendo
	for i in TOCHAS.size():
		var treme := 0.5 + 0.25 * sin(t * 11.0 + i * 2.3) + 0.25 * sin(t * 17.0 + i * 5.1)
		_luz(TOCHAS[i], 80.0 + 28.0 * treme, Color(1.0, 0.55, 0.15, 0.16 + 0.14 * treme))
	# olhos no escuro: brilham e piscam
	for i in OLHOS.size():
		var par := i / 2
		if fmod(t + par * 1.37, 3.1 + par * 0.7) < 0.16:
			draw_circle(OLHOS[i], 5.5, Color(0.17, 0.12, 0.3))
		else:
			_luz(OLHOS[i], 17.0, Color(1.0, 0.2, 0.15, 0.3 + 0.25 * sin(t * 2.3 + par)))


func _brasas(vs: Vector2, m: float) -> void:
	for i in 46:
		var sobe := 24.0 + (i % 7) * 11.0
		var y := vs.y - fposmod(t * sobe + i * 131.0, vs.y + 40.0) + 20.0
		var x := fposmod(i * 211.0 + sin(t * 0.7 + i) * 26.0, vs.x)
		var a := clampf(y / vs.y, 0.0, 1.0) * (0.5 + 0.4 * sin(t * 4.0 + i)) * (1.0 - m)
		_luz(Vector2(x, y), 3.0 + (i % 3) * 2.0, Color(1.0, 0.62, 0.2, a))


func _textos(vs: Vector2, o: Vector2, e: float, a: float) -> void:
	if a <= 0.0:
		return
	var font := ThemeDB.fallback_font
	var toque: bool = main.touch_mode

	# botão pulsando, depois que a capa surgiu
	var ab := a * smoothstep(1.0, 1.8, t)
	var texto := "TOQUE PARA ENTRAR" if toque else "CLIQUE PARA ENTRAR"
	var tam := maxi(18, int(34 * e))
	var larg := font.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var c := o + BOTAO * e
	var pulso := 0.5 + 0.5 * sin(t * 3.2)
	var caixa := Rect2(c - Vector2(larg * 0.5 + 34, tam), Vector2(larg + 68, tam * 2.0)).grow(3.0 * pulso)
	_luz(c, larg * 0.75, Color(1.0, 0.6, 0.2, (0.18 + 0.2 * pulso) * ab))
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.09, 0.04, 0.03, 0.85 * ab)
	estilo.border_color = Color(1.0, 0.78, 0.35, (0.65 + 0.35 * pulso) * ab)
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(int(caixa.size.y * 0.5))
	draw_style_box(estilo, caixa)
	draw_string(font, c + Vector2(-larg * 0.5, tam * 0.36), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(1, 0.93, 0.78, ab))

	# cantos
	var peq := maxi(13, int(vs.y * 0.022))
	_canto(font, Vector2(18, vs.y - 18), "Como jogar: botão ?" if toque else "[ H ]  Como jogar", peq, Color(0.65, 0.92, 0.65, a))
	_canto(font, Vector2(18, vs.y - 24 - peq), "Morte permanente", peq, Color(1.0, 0.45, 0.4, a))
	var rec := "Recorde: andar %d" % main.best_floor
	var lr := font.get_string_size(rec, HORIZONTAL_ALIGNMENT_LEFT, -1, peq).x
	_canto(font, Vector2(vs.x - lr - 18, vs.y - 18), rec, peq, Color(1, 0.82, 0.4, a))


func _canto(font: Font, pos: Vector2, texto: String, tam: int, cor: Color) -> void:
	draw_string_outline(font, pos, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 5, Color(0, 0, 0, 0.8 * cor.a))
	draw_string(font, pos, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)

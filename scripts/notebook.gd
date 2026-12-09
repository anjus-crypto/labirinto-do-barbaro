extends Control
## O caderno do personagem: um livro em branco comprado na Biblioteca.
## O jogador escreve o que quiser; conversas e livros também podem ser copiados para cá.

signal closed

var main: Node
var title: Label
var page: TextEdit


func build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.93, 0.88, 0.76)
	sb.border_color = Color(0.45, 0.3, 0.18)
	sb.set_border_width_all(6)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", sb)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -430
	panel.offset_right = 430
	panel.offset_top = -310
	panel.offset_bottom = 310
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	title = Label.new()
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.3, 0.18, 0.1))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var hint := Label.new()
	hint.text = "Escreva o que quiser: nomes, caminhos, horários do Portal, quem parece suspeito..."
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color(0.4, 0.3, 0.22))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(hint)
	page = TextEdit.new()
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	page.add_theme_font_size_override("font_size", 16)
	page.add_theme_color_override("font_color", Color(0.15, 0.1, 0.08))
	page.add_theme_color_override("caret_color", Color(0.2, 0.1, 0.05))
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.98, 0.95, 0.86)
	psb.set_content_margin_all(10)
	page.add_theme_stylebox_override("normal", psb)
	page.add_theme_stylebox_override("focus", psb)
	page.text_changed.connect(func(): main.notebook_text = page.text)
	v.add_child(page)
	var close := Button.new()
	close.text = "Fechar o caderno (ESC)"
	close.custom_minimum_size = Vector2(0, 36)
	close.pressed.connect(func(): closed.emit())
	main._style_button(close)
	v.add_child(close)
	visible = false


func open() -> void:
	title.text = "Caderno de %s" % main.char_first if main.char_first != "" else "Caderno"
	page.text = main.notebook_text
	visible = true
	page.grab_focus()
	page.set_caret_line(page.get_line_count() - 1)
	page.set_caret_column(page.get_line(page.get_line_count() - 1).length())

extends Control
## Janela de conversa livre com NPCs.

signal sent(text: String)
signal closed

var main: Node
var header: Label
var log_box: RichTextLabel
var input: LineEdit
var send_btn: Button
var note_btn: Button
var footer: Label


func build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.06, 0.09, 0.96)
	sb.border_color = Color(0.85, 0.65, 0.3)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", sb)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -470
	panel.offset_right = 470
	panel.offset_top = -380
	panel.offset_bottom = -20
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	header = Label.new()
	header.add_theme_font_size_override("font_size", 20)
	header.add_theme_color_override("font_color", Color(1, 0.82, 0.4))
	v.add_child(header)
	log_box = RichTextLabel.new()
	log_box.bbcode_enabled = true
	log_box.scroll_following = true
	log_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_box.add_theme_font_size_override("normal_font_size", 16)
	v.add_child(log_box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	input = LineEdit.new()
	input.placeholder_text = "Digite o que você quer dizer..."
	input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	input.custom_minimum_size = Vector2(0, 36)
	input.add_theme_font_size_override("font_size", 16)
	input.max_length = 300
	input.text_submitted.connect(_submit)
	row.add_child(input)
	send_btn = Button.new()
	send_btn.text = "Falar"
	send_btn.custom_minimum_size = Vector2(90, 36)
	send_btn.pressed.connect(func(): _submit(input.text))
	main._style_button(send_btn)
	row.add_child(send_btn)
	note_btn = Button.new()
	note_btn.text = "Anotar"
	note_btn.tooltip_text = "Guarda a última fala no seu caderno"
	note_btn.custom_minimum_size = Vector2(90, 36)
	note_btn.pressed.connect(func(): main.chat_take_note())
	main._style_button(note_btn)
	row.add_child(note_btn)
	var close := Button.new()
	close.text = "Sair (ESC)"
	close.custom_minimum_size = Vector2(110, 36)
	close.pressed.connect(func(): closed.emit())
	main._style_button(close)
	row.add_child(close)
	footer = Label.new()
	footer.add_theme_font_size_override("font_size", 13)
	footer.add_theme_color_override("font_color", Color(0.7, 0.7, 0.75))
	v.add_child(footer)
	visible = false


func open(title: String, intro: String) -> void:
	header.text = title
	log_box.clear()
	if intro != "":
		log_box.append_text("[color=#bbbbbb][i]%s[/i][/color]\n" % intro)
	input.text = ""
	visible = true
	input.grab_focus()


func add_line(who: String, text: String, col: String) -> void:
	log_box.append_text("[color=%s][b]%s:[/b][/color] %s\n" % [col, who, text.replace("[", "(").replace("]", ")")])


func add_note(text: String, col := "#ff8877") -> void:
	log_box.append_text("[color=%s][i]%s[/i][/color]\n" % [col, text])


func set_busy(b: bool) -> void:
	input.editable = not b
	send_btn.disabled = b
	if not b:
		input.grab_focus()


func set_footer(text: String) -> void:
	footer.text = text


func _submit(text: String) -> void:
	text = text.strip_edges()
	if text == "" or not input.editable:
		return
	input.text = ""
	sent.emit(text)

extends Control
## Telas antes do jogo: configuração (dificuldade e IA) e escolha de raça.

const W := preload("res://scripts/world_data.gd")

signal finished(kind: String, value: String)

var main: Node
var kind := ""
var sliders := {}
var value_labels := {}
var preset_label: Label
var ai_mode: OptionButton
var ai_model: OptionButton
var api_key: LineEdit
var remember: CheckBox
var tutorial_box: CheckBox
var race_desc: Label
var race_title: Label
var race_pick := "barbaro"
var race_buttons := {}


func _panel(min_size: Vector2) -> VBoxContainer:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.03, 0.05, 0.96)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.07, 0.11)
	sb.border_color = Color(0.85, 0.65, 0.3)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(20)
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size = min_size
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	return v


func _label(text: String, size: int, col := Color(0.9, 0.88, 0.85)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 36)
	b.add_theme_font_size_override("font_size", 16)
	b.pressed.connect(cb)
	main._style_button(b)
	return b


# ---------------------------------------------------------------- configuração

func build_config() -> void:
	kind = "config"
	var v := _panel(Vector2(860, 0))
	var title := _label("CONFIGURAÇÃO DA PARTIDA", 30, Color(1, 0.82, 0.4))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)

	var presets := HBoxContainer.new()
	presets.add_theme_constant_override("separation", 6)
	v.add_child(presets)
	for i in W.DIFF_PRESETS.size():
		var b := _button(W.DIFF_PRESETS[i]["name"], _apply_preset.bind(i))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 14)
		presets.add_child(b)
	preset_label = _label("", 15, Color(1, 0.6, 0.5))
	preset_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(preset_label)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 14)
	v.add_child(grid)
	for k in W.DIFF_KEYS:
		var info: Dictionary = W.DIFF_INFO[k]
		var l := _label(info["label"], 16)
		l.custom_minimum_size = Vector2(250, 0)
		grid.add_child(l)
		var s := HSlider.new()
		s.min_value = info["min"]
		s.max_value = info["max"]
		s.step = info["step"]
		s.value = main.diff[k]
		s.custom_minimum_size = Vector2(420, 24)
		s.value_changed.connect(_on_slider.bind(k))
		grid.add_child(s)
		sliders[k] = s
		var vl := _label("", 16, Color(1, 0.85, 0.5))
		vl.custom_minimum_size = Vector2(70, 0)
		grid.add_child(vl)
		value_labels[k] = vl
	_refresh_values()

	var trow := HBoxContainer.new()
	trow.add_theme_constant_override("separation", 20)
	v.add_child(trow)
	var death_l := _label("Morte permanente: sempre ativa.", 15, Color(1, 0.4, 0.35))
	death_l.autowrap_mode = TextServer.AUTOWRAP_OFF   # dentro de uma linha, quebrar deixava uma letra por linha
	trow.add_child(death_l)
	tutorial_box = CheckBox.new()
	tutorial_box.text = "Mostrar dicas do tutorial durante o jogo"
	tutorial_box.button_pressed = main.settings["tutorial"]
	trow.add_child(tutorial_box)
	v.add_child(HSeparator.new())
	v.add_child(_label("INTELIGÊNCIA DOS NPCs", 20, Color(1, 0.82, 0.4)))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	ai_mode = OptionButton.new()
	ai_mode.add_item("IA local (grátis, sem internet)")
	ai_mode.add_item("Claude (conversa livre, usa sua chave da API)")
	ai_mode.selected = 1 if main.settings["ai_mode"] == "claude" else 0
	ai_mode.custom_minimum_size = Vector2(380, 32)
	row.add_child(ai_mode)
	ai_model = OptionButton.new()
	for m in W.AI_MODELS:
		ai_model.add_item(m[1])
	for i in W.AI_MODELS.size():
		if W.AI_MODELS[i][0] == main.settings["model"]:
			ai_model.selected = i
	ai_model.custom_minimum_size = Vector2(380, 32)
	row.add_child(ai_model)
	api_key = LineEdit.new()
	api_key.secret = true
	api_key.placeholder_text = "Chave da API da Anthropic (sk-ant-...). Só é necessária no modo Claude."
	api_key.text = main.settings["api_key"]
	api_key.custom_minimum_size = Vector2(0, 32)
	v.add_child(api_key)
	remember = CheckBox.new()
	remember.text = "Lembrar a chave neste computador"
	remember.button_pressed = main.settings["remember_key"]
	v.add_child(remember)
	v.add_child(_label("No modo Claude, cada fala é enviada à API da Anthropic e cobrada na sua conta. Se a conexão falhar, a IA local responde no lugar.", 13, Color(0.7, 0.7, 0.75)))

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	v.add_child(buttons)
	var back := _button("Voltar", func(): finished.emit("config", "back"))
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(back)
	var go := _button("Continuar  »", _confirm_config)
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(go)


func _apply_preset(i: int) -> void:
	for k in W.DIFF_KEYS:
		sliders[k].set_value_no_signal(W.DIFF_PRESETS[i][k])
		main.diff[k] = W.DIFF_PRESETS[i][k]
	_refresh_values()


func _on_slider(value: float, k: String) -> void:
	main.diff[k] = value
	_refresh_values()


func _refresh_values() -> void:
	for k in W.DIFF_KEYS:
		value_labels[k].text = "x%.2f" % main.diff[k]
	preset_label.text = "Dificuldade: " + main.difficulty_name()


func _confirm_config() -> void:
	main.settings["ai_mode"] = "claude" if ai_mode.selected == 1 else "local"
	main.settings["model"] = W.AI_MODELS[ai_model.selected][0]
	main.settings["api_key"] = api_key.text.strip_edges()
	main.settings["remember_key"] = remember.button_pressed
	if tutorial_box.button_pressed and not main.settings["tutorial"]:
		main.tut_seen.clear()
	main.settings["tutorial"] = tutorial_box.button_pressed
	finished.emit("config", "ok")


# ---------------------------------------------------------------- escolha de raça

func build_race() -> void:
	kind = "race"
	var v := _panel(Vector2(980, 560))
	var title := _label("EM QUE CORPO VOCÊ ACORDOU?", 30, Color(1, 0.82, 0.4))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var sub := _label("Você é um espírito maligno. Escolha a raça do corpo que você possuiu.", 16)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(h)
	var list := VBoxContainer.new()
	list.custom_minimum_size = Vector2(300, 0)
	list.add_theme_constant_override("separation", 6)
	h.add_child(list)
	for r in W.RACE_ORDER:
		var b := _button(W.RACES[r]["name"], _select_race.bind(r))
		list.add_child(b)
		race_buttons[r] = b
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	h.add_child(right)
	race_title = _label("", 26, Color(1, 0.85, 0.5))
	right.add_child(race_title)
	var desc_scroll := ScrollContainer.new()
	desc_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	desc_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desc_scroll.custom_minimum_size = Vector2(0, 360)
	right.add_child(desc_scroll)
	race_desc = _label("", 17)
	race_desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desc_scroll.add_child(race_desc)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	right.add_child(row)
	var back := _button("«  Voltar", func(): finished.emit("race", "back"))
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(back)
	var go := _button("Despertar neste corpo  »", func(): finished.emit("race", race_pick))
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(go)
	_select_race("barbaro")


func _select_race(r: String) -> void:
	race_pick = r
	var d: Dictionary = W.RACES[r]
	race_title.text = d["name"]
	var txt: String = d["desc"]
	txt += "\n\nVida %d  ·  Dano %d  ·  Velocidade %d  ·  Arma: %s" % [int(d["hp"]), int(d["damage"]), int(d["speed"]), d["weapon"]]
	txt += "\nRecurso: %s  ·  Q %s  ·  E %s" % [d["resource"], d["q"], d["e"]]
	if not d["essences"]:
		txt += "\n\nAtenção: não pode absorver essências."
	race_desc.text = txt
	for k in race_buttons:
		race_buttons[k].modulate = Color(1, 0.9, 0.5) if k == r else Color.WHITE

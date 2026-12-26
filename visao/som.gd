extends Node
## Efeitos e música. Tudo gerado por art/gerar_sons.py: nada comprado nem baixado.

const VOZES := 14
const PRIORIDADE := ["aviso", "ferido", "quebra", "postura"]   # estes nunca são cortados

var vozes: Array = []
var musica: AudioStreamPlayer
var atual := ""
var vol_musica := 0.6
var vol_efeitos := 0.8
var _cache := {}
var _ultimo := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for nome in ["Musica", "Efeitos"]:
		if AudioServer.get_bus_index(nome) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, nome)
	for i in VOZES:
		var v := AudioStreamPlayer.new()
		v.bus = "Efeitos"
		add_child(v)
		vozes.append(v)
	musica = AudioStreamPlayer.new()
	musica.bus = "Musica"
	add_child(musica)
	volumes(vol_musica, vol_efeitos)


func volumes(m: float, e: float) -> void:
	vol_musica = clampf(m, 0.0, 1.0)
	vol_efeitos = clampf(e, 0.0, 1.0)
	for par in [["Musica", vol_musica], ["Efeitos", vol_efeitos]]:
		var i := AudioServer.get_bus_index(par[0])
		AudioServer.set_bus_mute(i, float(par[1]) <= 0.01)
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(0.01, float(par[1]))))


func _som(nome: String) -> AudioStream:
	if not _cache.has(nome):
		var p := "res://sons/%s.wav" % nome
		_cache[nome] = load(p) if ResourceLoader.exists(p) else null
	return _cache[nome]


## forca: 0 a 1. O mesmo som não repete antes de 40 ms, para não estourar.
func tocar(nome: String, forca := 1.0, tom := 1.0) -> void:
	var s := _som(nome)
	var agora := Time.get_ticks_msec()
	if s == null or forca < 0.03 or agora - int(_ultimo.get(nome, -999)) < 40:
		return
	_ultimo[nome] = agora
	var livre: AudioStreamPlayer = null
	for v in vozes:
		if not v.playing:
			livre = v
			break
	if livre == null:
		for v in vozes:
			if not v.has_meta("nome") or not String(v.get_meta("nome")) in PRIORIDADE:
				livre = v
				break
	if livre == null:
		return
	livre.set_meta("nome", nome)
	livre.stream = s
	livre.volume_db = linear_to_db(clampf(forca, 0.03, 1.0))
	livre.pitch_scale = tom * randf_range(0.95, 1.05)
	livre.play()


func tocar_musica(nome: String) -> void:
	if atual == nome:
		return
	atual = nome
	if nome == "":
		musica.stop()
		return
	var s := _som(nome)
	if s is AudioStreamWAV:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = int(s.get_length() * s.mix_rate) - 1
	musica.stream = s
	musica.play()

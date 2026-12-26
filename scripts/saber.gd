extends RefCounted
## O que fica gravado no aparelho.
##   run.json (+ .bak): a partida atual. Some quando você morre ou chega a um final.
##   conhecimento.json: bestiário, recorde, mortes, cenas vistas e páginas. Nunca some.

static var pasta := "user://"      # os testes gravam em outra pasta
var RUN := pasta + "run.json"
var CONHECE := pasta + "conhecimento.json"
const VERSAO := 1

var ligado := true             # desligado no teste automático
var dados := {"versao": 1, "recorde": 1, "mortes": 0, "finais": {}, "monstros": {}, "cenas": {}, "paginas": []}


func abrir() -> void:
	var d := _ler(CONHECE)
	for k in dados:
		if d.has(k) and typeof(d[k]) in [typeof(dados[k]), TYPE_FLOAT]:
			dados[k] = d[k]
	# recorde da versão antiga do jogo
	var cfg := ConfigFile.new()
	if d.is_empty() and cfg.load(pasta + "recorde.cfg") == OK:
		dados["recorde"] = int(cfg.get_value("recorde", "andar", 1))


func guardar() -> void:
	if ligado:
		_gravar(CONHECE, dados)


# ---------------------------------------------------------------- bestiário

func ficha(id: String) -> Dictionary:
	if not dados["monstros"].has(id):
		dados["monstros"][id] = {"vistas": 0, "vencido": 0, "mortes": 0, "golpes": [], "ajuda": false}
	return dados["monstros"][id]


func conhece(id: String) -> bool:
	return dados["monstros"].has(id) and int(dados["monstros"][id]["vistas"]) > 0


func anotar_golpes(id: String, nomes: Array) -> void:
	var f := ficha(id)
	for n in nomes:
		if not f["golpes"].has(n):
			f["golpes"].append(n)


func nova_pagina(id: String) -> bool:
	if dados["paginas"].has(id):
		return false
	dados["paginas"].append(id)
	guardar()
	return true


# ---------------------------------------------------------------- partida

func tem_partida() -> bool:
	return ligado and not ler_partida().is_empty()


func ler_partida() -> Dictionary:
	var d := _ler(RUN)
	return d if int(d.get("versao", 0)) == VERSAO else {}


func gravar_partida(d: Dictionary) -> void:
	if ligado:
		d["versao"] = VERSAO
		_gravar(RUN, d)


func apagar_partida() -> void:
	if not ligado:
		return
	for p in [RUN, RUN + ".bak", RUN + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


# ---------------------------------------------------------------- arquivo

func _ler(caminho: String) -> Dictionary:
	for p in [caminho, caminho + ".bak"]:
		if not FileAccess.file_exists(p):
			continue
		var j := JSON.new()
		if j.parse(FileAccess.get_file_as_string(p)) == OK and j.data is Dictionary:
			return j.data
		push_warning("Arquivo salvo ilegível: " + p)
	return {}


## Escreve ao lado e só então troca: se faltar luz no meio, o anterior continua inteiro.
func _gravar(caminho: String, d: Dictionary) -> void:
	var f := FileAccess.open(caminho + ".tmp", FileAccess.WRITE)
	if f == null:
		push_warning("Não consegui salvar em " + caminho)
		return
	f.store_string(JSON.stringify(d))
	f.close()
	if FileAccess.file_exists(caminho):
		if FileAccess.file_exists(caminho + ".bak"):
			DirAccess.remove_absolute(caminho + ".bak")
		DirAccess.rename_absolute(caminho, caminho + ".bak")
	DirAccess.rename_absolute(caminho + ".tmp", caminho)

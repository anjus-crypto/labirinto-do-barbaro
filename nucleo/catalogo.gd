extends RefCounted
## Lê dados/monstros.json (gerado por art/gerar_catalogo.py) uma única vez.

const CAMINHO := "res://dados/monstros.json"
const CORES := ["rubra", "azul", "verde"]
const NOME_MARCA := {"brasa": "Brasa", "geada": "Geada", "sangue": "Sangue", "som": "Som", "pedra": "Pedra", "breu": "Breu"}
const EFEITO_MARCA := {
	"brasa": ["golpe pesado queima", "a queimadura explode ao quebrar a postura"],
	"geada": ["golpes deixam lento", "alvo já lento congela por 1,5 s"],
	"sangue": ["+3% de roubo de vida", "abaixo de 30% de vida: +30% de dano"],
	"som": ["ativas empurram e tiram mais postura", "cada 3ª ativa se repete"],
	"pedra": ["+15% de dano de postura", "parado, você não é interrompido"],
	"breu": ["a esquiva confunde o monstro", "primeiro golpe depois de esquivar é crítico"],
}

static var _lista: Array = []
static var _por_id := {}


static func lista() -> Array:
	if _lista.is_empty():
		var f := FileAccess.open(CAMINHO, FileAccess.READ)
		if f == null:
			push_error("Catálogo não encontrado: " + CAMINHO)
			return []
		var lido = JSON.parse_string(f.get_as_text())
		if not lido is Array:
			push_error("Catálogo com formato inválido: " + CAMINHO)
			return []
		_lista = lido
		for m in _lista:
			_por_id[m["id"]] = m
	return _lista


static func monstro(id: String) -> Dictionary:
	lista()
	if id == "cacador":
		return CACADOR
	return _por_id.get(id, {})


static func essencia(id: String) -> Dictionary:
	return monstro(id).get("essencia", {})


static func do_andar(andar: int) -> Array:
	return lista().filter(func(m): return int(m["andar"]) == andar)


## Quem caça espíritos malignos luta sozinho, como um chefe. Não deixa essência.
const CACADOR := {
	"num": 0, "id": "cacador", "nome": "Caçador de Espíritos", "andar": 0, "guardiao": false, "marcas": [],
	"vida_mult": 0.9, "postura": 110, "raio": 26, "velocidade": 135, "regra": {"t": "repete", "max": 3},
	"ataques": [
		{"id": "a0", "nome": "Estocada da Ordem", "preparo": 0.55, "ativo": 0.2, "recup": 0.7, "dano": 20, "forma": {"t": "cone", "raio": 150, "graus": 40}, "dist_min": 0, "dist_max": 165, "peso": 3, "fase": 1},
		{"id": "a1", "nome": "Corrente", "preparo": 0.8, "ativo": 0.1, "recup": 0.8, "dano": 16, "forma": {"t": "proj", "n": 1, "leque": 0, "vel": 430}, "dist_min": 160, "dist_max": 700, "peso": 3, "fase": 1, "st": "lento"},
		{"id": "a2", "nome": "Avanço", "preparo": 0.9, "ativo": 0.5, "recup": 1.2, "dano": 30, "forma": {"t": "investida", "comp": 380, "larg": 60}, "dist_min": 150, "dist_max": 600, "peso": 2, "fase": 1},
		{"id": "a3", "nome": "Selo da Ordem", "preparo": 1.2, "ativo": 0.1, "recup": 0.9, "dano": 22, "forma": {"t": "minas", "n": 4, "raio": 75, "atraso": 1.4}, "dist_min": 0, "dist_max": 700, "peso": 1, "fase": 2},
	],
	"partes": [{"nome": "Lâmina", "cor": "rubra", "fraca": false, "vida_frac": 0.15}, {"nome": "Máscara", "cor": "azul", "fraca": true, "vida_frac": 0.2}, {"nome": "Botas", "cor": "verde", "fraca": false, "vida_frac": 0.15}],
	"corpo": {"plano": "bipe", "cor": "5a5e68", "cor2": "c0c8d8", "escala": 1.0, "extras": ["mascara", "espada", "capuz"]},
	"dica": "Ele estudou espíritos malignos: repetiu o golpe, ele apara.", "rastro": "passos que param quando você para",
}

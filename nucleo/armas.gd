extends RefCounted
## Golpes de cada raça e profissão. Tempos em segundos: [preparo, ativo, recuperação].
## "forma" cone: raio e graus. "proj": tiro à distância.

const ARMAS := {
	"barbaro": {"nome": "machado", "leve": [0.15, 0.10, 0.25, 20, 10, {"t": "cone", "raio": 98, "graus": 115}], "pesado": [0.45, 0.15, 0.50, 45, 35, {"t": "cone", "raio": 112, "graus": 80}]},
	"fera": {"nome": "garras", "leve": [0.09, 0.08, 0.15, 13, 6, {"t": "cone", "raio": 80, "graus": 120}], "pesado": [0.35, 0.15, 0.40, 36, 28, {"t": "cone", "raio": 100, "graus": 100}]},
	"fada": {"nome": "arco", "leve": [0.16, 0.05, 0.27, 13, 5, {"t": "proj", "vel": 760, "raio": 6}], "pesado": [0.55, 0.05, 0.45, 40, 26, {"t": "proj", "vel": 980, "raio": 9}]},
	"anao": {"nome": "martelo", "leve": [0.22, 0.10, 0.33, 27, 16, {"t": "cone", "raio": 90, "graus": 130}], "pesado": [0.55, 0.15, 0.58, 56, 50, {"t": "cone", "raio": 105, "graus": 110}]},
	"draconico": {"nome": "lanca", "leve": [0.15, 0.10, 0.26, 19, 9, {"t": "cone", "raio": 132, "graus": 42}], "pesado": [0.45, 0.15, 0.50, 43, 32, {"t": "cone", "raio": 155, "graus": 34}]},
	"humano": {"nome": "espada", "leve": [0.14, 0.10, 0.24, 18, 9, {"t": "cone", "raio": 94, "graus": 105}], "pesado": [0.42, 0.15, 0.48, 40, 32, {"t": "cone", "raio": 105, "graus": 80}]},
	"humano_guerreiro": {"nome": "espada_escudo", "leve": [0.14, 0.10, 0.23, 20, 10, {"t": "cone", "raio": 98, "graus": 110}], "pesado": [0.42, 0.15, 0.46, 44, 36, {"t": "cone", "raio": 110, "graus": 85}]},
	"humano_mago": {"nome": "cajado", "leve": [0.20, 0.05, 0.30, 16, 5, {"t": "proj", "vel": 560, "raio": 10}], "pesado": [0.60, 0.05, 0.50, 46, 28, {"t": "proj", "vel": 520, "raio": 18}]},
	"humano_clerigo": {"nome": "maca", "leve": [0.17, 0.10, 0.27, 19, 12, {"t": "cone", "raio": 90, "graus": 115}], "pesado": [0.48, 0.15, 0.50, 42, 40, {"t": "cone", "raio": 104, "graus": 90}]},
}

const HABILIDADES := {
	"barbaro": {"q": {"t": "circ", "raio": 200, "dano": 12, "post": 45, "nome": "Grito de Guerra", "rec": 6.0},
		"e": {"t": "buff", "s": 7.0, "dano": 0.6, "vel": 0.2, "red": 0.3, "roubo": 0.06, "nome": "Fúria"}},
	"fera": {"q": {"t": "invoca", "n": 1, "s": 18.0, "dano": 9, "nome": "Espírito-fera", "rec": 12.0},
		"e": {"t": "buff", "s": 8.0, "dano": 0.3, "vel": 0.35, "red": 0.1, "roubo": 0.06, "nome": "Incorporar"}},
	"fada": {"q": {"t": "invoca", "n": 1, "s": 18.0, "dano": 8, "longe": 1, "nome": "Espírito elemental", "rec": 12.0},
		"e": {"t": "circ", "raio": 170, "dano": 62, "post": 40, "no_alvo": 1, "nome": "Explosão elemental"}},
	"anao": {"q": {"t": "circ", "raio": 185, "dano": 30, "post": 40, "nome": "Golpe Sísmico", "rec": 7.0},
		"e": {"t": "buff", "s": 10.0, "dano": 0.35, "vel": 0.0, "red": 0.15, "roubo": 0.0, "nome": "Bênção das Armas"}},
	"draconico": {"q": {"t": "golpe", "raio": 300, "graus": 85, "dano": 14, "post": 60, "nome": "Fala do Dragão", "rec": 8.0},
		"e": {"t": "golpe", "raio": 270, "graus": 64, "dano": 62, "post": 30, "st": "queima", "nome": "Sopro de fogo"}},
	"humano": {"q": {"t": "golpe", "raio": 105, "graus": 110, "dano": 24, "post": 40, "nome": "Chute", "rec": 5.0},
		"e": {"t": "buff", "s": 6.0, "dano": 0.25, "vel": 0.1, "red": 0.1, "roubo": 0.0, "cura": 0.2, "nome": "Segundo Fôlego"}},
	"humano_guerreiro": {"q": {"t": "avanco", "dist": 230, "dano": 34, "post": 32, "nome": "Investida", "rec": 6.0},
		"e": {"t": "buff", "s": 10.0, "dano": 0.25, "vel": 0.0, "red": 0.15, "roubo": 0.0, "aura": 9.0, "nome": "Aura de Batalha"}},
	"humano_mago": {"q": {"t": "proj", "n": 1, "leque": 0, "dano": 46, "post": 24, "st": "queima", "nome": "Bola de fogo", "rec": 4.0},
		"e": {"t": "proj", "n": 14, "leque": 360, "dano": 17, "post": 6, "nome": "Tempestade Arcana"}},
	"humano_clerigo": {"q": {"t": "cura", "pct": 0.28, "nome": "Cura", "rec": 14.0},
		"e": {"t": "circ", "raio": 240, "dano": 48, "post": 55, "nome": "Luz Sagrada"}},
}


static func golpe(raca: String, qual: String) -> Dictionary:
	var g: Array = ARMAS[raca][qual]
	return {"preparo": g[0], "ativo": g[1], "recup": g[2], "dano": float(g[3]), "post": float(g[4]), "forma": g[5]}

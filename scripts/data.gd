extends RefCounted
## Dados do jogo: essências, marcas tribais e itens do acampamento.
## Chaves de atributo usadas em "stats":
##   max_hp, damage, dmg_pct, speed_pct, atk_speed_pct, crit, crit_mult,
##   dmg_red, lifesteal, regen, range_pct, rage_mult, poison, heal_on_kill,
##   fury_time, shout_cheap

const STAT_KEYS := [
	"max_hp", "damage", "dmg_pct", "speed_pct", "atk_speed_pct", "crit", "crit_mult",
	"dmg_red", "lifesteal", "regen", "range_pct", "res_mult", "poison",
	"heal_on_kill", "skill_time", "cheap_q", "ally_power", "ally_count", "burn",
	"cd_red", "aura_dmg", "spell_power", "heal_power", "skill_power", "stun_power",
	"pierce", "extra_heart",
]

## Inimigos: atributos base e chance de deixar essência.
const ENEMIES := {
	"rastejante": {
		"name": "Rastejante", "hp": 26.0, "speed": 165.0, "dmg": 8.0, "radius": 13.0,
		"color": Color(0.42, 0.68, 0.3), "soul": 1, "stones": Vector2i(1, 2), "essence_chance": 0.008,
	},
	"arqueiro": {
		"name": "Arqueiro de Osso", "hp": 32.0, "speed": 110.0, "dmg": 9.0, "radius": 14.0,
		"color": Color(0.86, 0.85, 0.74), "soul": 2, "stones": Vector2i(2, 3), "essence_chance": 0.012,
	},
	"brutamontes": {
		"name": "Brutamontes", "hp": 100.0, "speed": 85.0, "dmg": 20.0, "radius": 24.0,
		"color": Color(0.6, 0.33, 0.28), "soul": 4, "stones": Vector2i(4, 7), "essence_chance": 0.025,
	},
	"guardiao": {
		"name": "Guardião da Fenda", "hp": 900.0, "speed": 95.0, "dmg": 26.0, "radius": 46.0,
		"color": Color(0.45, 0.2, 0.58), "soul": 25, "stones": Vector2i(30, 45), "essence_chance": 0.3,
	},
	"cacador": {
		"name": "Caçador de Espíritos", "hp": 140.0, "speed": 185.0, "dmg": 15.0, "radius": 16.0,
		"color": Color(0.55, 0.57, 0.65), "soul": 6, "stones": Vector2i(8, 12), "essence_chance": 0.0,
	},
}

## Perguntas do interrogatório. Respostas: [texto, variação de suspeita, revela?]
## A pergunta 0 (palavra-tabu) sempre vem primeiro.
const QUESTIONS := [
	{
		"q": "— Já ouviu falar de \"Abismo Eterno\"?",
		"answers": [
			["Abismo... é um tipo de cerveja? Tem aí?", -5, false],
			["N-nunca ouvi falar. Por quê?", 15, false],
			["Como você conhece esse jogo?!", 0, true],
		],
	},
	{
		"q": "— Rápido: quanto é 17 vezes 23?",
		"answers": [
			["391.", 25, false],
			["Muito. A gente conta até dez, depois é \"muito\".", -5, false],
			["Isso é um desafio? Pegue sua arma!", 0, false],
		],
	},
	{
		"q": "— Qual é o juramento mais sagrado do seu povo?",
		"answers": [
			["O juramento sobre o sangue dos ancestrais. Vale mais que a vida.", -5, false],
			["Juramento? Tipo os termos de uso?", 0, true],
			["Não sei, cresci longe da tribo.", 15, false],
		],
	},
	{
		"q": "— O que você faz quando um companheiro te trai no Labirinto?",
		"answers": [
			["Racho a cabeça dele. Traição se paga com sangue.", -5, false],
			["Carrego o último save e evito ele.", 0, true],
			["Converso com ele sobre o que sente.", 15, false],
		],
	},
	{
		"q": "— Onde você aprendeu a lutar desse jeito?",
		"answers": [
			["Com os guerreiros do meu povo, desde criança.", -5, false],
			["Vendo vídeos de speedrun.", 0, true],
			["Aprendi sozinho. Do nada.", 15, false],
		],
	},
]

## Essências: deixadas pelos monstros. Ocupam espaços limitados pelo nível.
const ESSENCES := {
	"rastejante": {
		"name": "Essência do Rastejante", "rank": 9, "color": Color(0.45, 0.9, 0.35),
		"stats": {"max_hp": 10.0, "speed_pct": 0.05, "poison": 4.0},
		"desc": "+10 vida · +5% velocidade\nPassiva - Garras Venenosas:\ngolpes envenenam (4 de dano/s).",
	},
	"arqueiro": {
		"name": "Essência do Arqueiro de Osso", "rank": 8, "color": Color(0.95, 0.95, 0.8),
		"stats": {"crit": 0.08, "crit_mult": 0.5},
		"desc": "+8% de crítico\nPassiva - Olho Morto:\ncríticos causam 2,5x de dano.",
	},
	"brutamontes": {
		"name": "Essência do Brutamontes", "rank": 7, "color": Color(0.95, 0.5, 0.35),
		"stats": {"max_hp": 30.0, "damage": 4.0, "dmg_red": 0.15},
		"desc": "+30 vida · +4 de dano\nPassiva - Pele de Ferro:\n-15% de dano recebido.",
	},
	"guardiao": {
		"name": "Essência do Guardião da Fenda", "rank": 5, "color": Color(0.75, 0.4, 1.0),
		"stats": {"max_hp": 40.0, "damage": 8.0, "atk_speed_pct": 0.12, "heal_on_kill": 3.0},
		"desc": "+40 vida · +8 de dano · +12% vel. de ataque\nPassiva - Coração Voraz:\ncura 3 de vida a cada abate.",
	},
}


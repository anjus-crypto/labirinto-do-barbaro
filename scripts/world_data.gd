extends RefCounted
## Dados do mundo: raças, dificuldade, nomes, cidade (distritos, prédios) e NPCs.

# ---------------------------------------------------------------- dificuldade

const DIFF_KEYS := ["enemy_hp", "enemy_dmg", "enemy_count", "suspicion", "drops", "player_hp"]

const DIFF_INFO := {
	"enemy_hp": {"label": "Vida dos monstros", "min": 0.5, "max": 5.0, "step": 0.1},
	"enemy_dmg": {"label": "Dano dos monstros", "min": 0.5, "max": 5.0, "step": 0.1},
	"enemy_count": {"label": "Quantidade de monstros", "min": 0.5, "max": 2.5, "step": 0.1},
	"suspicion": {"label": "Desconfiança das pessoas", "min": 0.25, "max": 4.0, "step": 0.05},
	"drops": {"label": "Pedras e essências", "min": 0.2, "max": 2.0, "step": 0.05},
	"player_hp": {"label": "Sua vida", "min": 0.3, "max": 2.0, "step": 0.05},
}

const DIFF_PRESETS := [
	{"name": "Muito fácil", "enemy_hp": 0.5, "enemy_dmg": 0.5, "enemy_count": 0.5, "suspicion": 0.25, "drops": 2.0, "player_hp": 2.0},
	{"name": "Fácil", "enemy_hp": 0.55, "enemy_dmg": 0.5, "enemy_count": 0.6, "suspicion": 0.3, "drops": 1.8, "player_hp": 1.8},
	{"name": "Tranquilo", "enemy_hp": 0.6, "enemy_dmg": 0.5, "enemy_count": 0.7, "suspicion": 0.4, "drops": 1.6, "player_hp": 1.6},
	{"name": "Passeio", "enemy_hp": 0.7, "enemy_dmg": 0.5, "enemy_count": 0.8, "suspicion": 0.5, "drops": 1.4, "player_hp": 1.4},
	{"name": "Normal", "enemy_hp": 5.0, "enemy_dmg": 5.0, "enemy_count": 2.5, "suspicion": 4.0, "drops": 0.2, "player_hp": 0.3},
]

const AI_MODELS := [
	["claude-opus-5-5", "Claude Opus 5.5 (mais inteligente)"],
	["claude-sonnet-5-5", "Claude Sonnet 5.5 (equilibrado)"],
	["claude-haiku-5-5", "Claude Haiku 5.5 (mais rápido)"],
]

# ---------------------------------------------------------------- raças
## "base" agrupa os caminhos do humano. "ranged" = ataque à distância.

## Só as raças aparecem na escolha. As profissões humanas são escolhidas DENTRO do jogo.
const RACE_ORDER := ["barbaro", "fera", "fada", "anao", "draconico", "humano"]

## Onde cada profissão humana é aprendida: ação do prédio -> raça/profissão.
const PROFESSIONS := {
	"humano_guerreiro": {"where": "Campo de Treino", "who": "Fenrik", "action": "training"},
	"humano_mago": {"where": "Torre Arcana", "who": "Mestre Aldric", "action": "tower"},
	"humano_clerigo": {"where": "Templo da Aurora", "who": "Irmã Celeste", "action": "temple"},
}

const RACES := {
	"humano": {
		"name": "Humano", "base": "humano", "people": "humanos",
		"hp": 110.0, "speed": 232.0, "damage": 15.0, "range": 90.0, "arc": 100.0, "cooldown": 0.42, "ranged": false,
		"resource": "Fôlego", "res_regen": 2.0, "q": "Chute", "e": "Fôlego", "q_cost": 25.0, "weapon": "Espada curta",
		"essences": true, "color": Color(0.9, 0.72, 0.58),
		"desc": "Um humano comum da cidade, ainda sem profissão.\nQ Chute: empurra e atordoa quem está na sua frente.\nE Segundo Fôlego: recupera um pouco de vida e luta melhor por alguns segundos.\nA profissão (guerreiro, mago ou clérigo) é escolhida DENTRO do jogo. Pergunte por aí onde cada uma é ensinada.",
	},
	"barbaro": {
		"name": "Bárbaro", "base": "barbaro", "people": "bárbaros",
		"hp": 130.0, "speed": 230.0, "damage": 20.0, "range": 95.0, "arc": 110.0, "cooldown": 0.45, "ranged": false,
		"resource": "Fúria", "res_regen": 0.0, "q": "Grito", "e": "Fúria", "q_cost": 35.0, "weapon": "Machado",
		"essences": true, "color": Color(0.86, 0.6, 0.42),
		"desc": "Guerreiro tribal. Mais vida e força bruta.\nQ Grito de Guerra: atordoa e empurra.\nE Fúria: dano, velocidade e roubo de vida.\nCresce com MARCAS tribais gravadas na pele.",
	},
	"fera": {
		"name": "Homem-fera", "base": "fera", "people": "homens-fera",
		"hp": 115.0, "speed": 255.0, "damage": 14.0, "range": 72.0, "arc": 120.0, "cooldown": 0.28, "ranged": false,
		"resource": "Instinto", "res_regen": 1.5, "q": "Invocar", "e": "Incorporar", "q_cost": 50.0, "weapon": "Garras",
		"essences": true, "color": Color(0.72, 0.52, 0.32),
		"desc": "Rápido, ataca com garras.\nQ Invocar: chama o espírito-fera do seu clã para lutar ao lado.\nE Incorporar: o espírito entra no seu corpo (velocidade e fúria).\nCresce com DESPERTARES do espírito-fera.",
	},
	"fada": {
		"name": "Fada", "base": "fada", "people": "fadas",
		"hp": 85.0, "speed": 240.0, "damage": 13.0, "range": 520.0, "arc": 0.0, "cooldown": 0.38, "ranged": true,
		"resource": "Mana", "res_regen": 6.0, "q": "Espírito", "e": "Explosão", "q_cost": 40.0, "weapon": "Arco élfico",
		"essences": true, "color": Color(0.92, 0.85, 0.75),
		"desc": "Frágil, mas ataca de longe com flechas.\nQ Espírito elemental: invoca o espírito do seu pacto.\nE Explosão elemental na área.\nCresce com PACTOS elementais (fogo, vento, água, terra).",
	},
	"anao": {
		"name": "Anão", "base": "anao", "people": "anões",
		"hp": 155.0, "speed": 200.0, "damage": 27.0, "range": 85.0, "arc": 140.0, "cooldown": 0.62, "ranged": false,
		"resource": "Vigor", "res_regen": 2.0, "q": "Sísmico", "e": "Bênção", "q_cost": 30.0, "weapon": "Martelo",
		"essences": true, "color": Color(0.85, 0.62, 0.48),
		"desc": "Lento e resistente, martelo pesado.\nQ Golpe Sísmico: onda de choque que atordoa.\nE Bênção das Armas: recargas pela metade e mais dano.\nCresce com BÊNÇÃOS da forja.",
	},
	"draconico": {
		"name": "Dracônico", "base": "draconico", "people": "dracônicos",
		"hp": 120.0, "speed": 225.0, "damage": 19.0, "range": 125.0, "arc": 60.0, "cooldown": 0.42, "ranged": false,
		"resource": "Chama", "res_regen": 1.0, "q": "Fala", "e": "Sopro", "q_cost": 40.0, "weapon": "Lança",
		"essences": true, "color": Color(0.45, 0.62, 0.55),
		"desc": "Lança longa e escamas.\nQ Fala do Dragão: uma palavra antiga que paralisa de medo.\nE Sopro de fogo em cone.\nPassiva Coração do Dragão: sobrevive a um golpe fatal por andar.\nCresce com até 3 RUNAS.",
	},
	"humano_guerreiro": {
		"name": "Humano (Guerreiro)", "base": "humano", "people": "humanos",
		"hp": 120.0, "speed": 235.0, "damage": 18.0, "range": 100.0, "arc": 100.0, "cooldown": 0.40, "ranged": false,
		"resource": "Aura", "res_regen": 1.0, "q": "Investida", "e": "Aura", "q_cost": 30.0, "weapon": "Espada",
		"essences": true, "color": Color(0.9, 0.72, 0.58),
		"desc": "Equilibrado, espada e escudo.\nQ Investida: avança cortando tudo no caminho.\nE Aura de Batalha: queima quem chega perto.\nPode absorver essências. Cresce com AURAS.",
	},
	"humano_mago": {
		"name": "Humano (Mago)", "base": "humano", "people": "humanos",
		"hp": 90.0, "speed": 225.0, "damage": 22.0, "range": 560.0, "arc": 0.0, "cooldown": 0.55, "ranged": true,
		"resource": "Mana", "res_regen": 8.0, "q": "Bola de fogo", "e": "Tempestade", "q_cost": 30.0, "weapon": "Cajado",
		"essences": false, "color": Color(0.9, 0.72, 0.58),
		"desc": "Magia poderosa à distância.\nQ Bola de fogo que explode.\nE Tempestade Arcana: rajada para todos os lados.\nNÃO PODE absorver essências (a magia rejeita).\nCresce com GRIMÓRIOS.",
	},
	"humano_clerigo": {
		"name": "Humano (Clérigo)", "base": "humano", "people": "humanos",
		"hp": 125.0, "speed": 225.0, "damage": 16.0, "range": 90.0, "arc": 120.0, "cooldown": 0.48, "ranged": false,
		"resource": "Fé", "res_regen": 5.0, "q": "Cura", "e": "Luz", "q_cost": 35.0, "weapon": "Maça",
		"essences": false, "color": Color(0.9, 0.72, 0.58),
		"desc": "Resistente, se cura sozinho.\nQ Cura: recupera 35% da vida.\nE Luz Sagrada: explosão que atordoa (forte contra caçadores).\nNÃO PODE absorver essências.\nCresce com BÊNÇÃOS divinas.",
	},
}

## Crescimento próprio de cada raça (oferecido ao derrotar um Guardião).
const GROWTH := {
	"barbaro": {"title": "MARCA TRIBAL", "intro": "O espírito do Guardião pode ser gravado na sua pele.", "max": 7, "options": {
		"touro": {"name": "Marca do Touro", "stats": {"dmg_pct": 0.25}, "desc": "+25% de dano"},
		"montanha": {"name": "Marca da Montanha", "stats": {"max_hp": 40.0, "dmg_red": 0.10}, "desc": "+40 de vida, -10% de dano recebido"},
		"lobo": {"name": "Marca do Lobo", "stats": {"speed_pct": 0.15, "atk_speed_pct": 0.15}, "desc": "+15% de velocidade e de vel. de ataque"},
		"sangue": {"name": "Marca do Sangue", "stats": {"lifesteal": 0.06}, "desc": "+6% de roubo de vida"},
		"trovao": {"name": "Marca do Trovão", "stats": {"cheap_q": 1.0}, "desc": "Grito custa metade"},
		"chama": {"name": "Marca da Chama Eterna", "stats": {"skill_time": 4.0, "res_mult": 0.3}, "desc": "Fúria dura +4s, +30% de fúria"},
		"raiz": {"name": "Marca da Raiz Antiga", "stats": {"regen": 2.0}, "desc": "+2 de vida por segundo"},
	}},
	"fera": {"title": "DESPERTAR", "intro": "O espírito-fera do seu clã sente o sangue do Guardião e desperta.", "max": 6, "options": {
		"despertar_presa": {"name": "Despertar da Presa", "stats": {"ally_power": 0.5, "damage": 4.0}, "desc": "Espírito-fera +50% mais forte, +4 de dano"},
		"despertar_alcateia": {"name": "Despertar da Alcateia", "stats": {"ally_count": 1.0}, "desc": "Invoca +1 espírito-fera"},
		"despertar_pele": {"name": "Despertar da Pele", "stats": {"max_hp": 35.0, "dmg_red": 0.08}, "desc": "+35 de vida, -8% de dano recebido"},
		"despertar_caca": {"name": "Despertar da Caça", "stats": {"skill_time": 3.0, "speed_pct": 0.1}, "desc": "Incorporação dura +3s, +10% velocidade"},
		"despertar_sangue": {"name": "Despertar do Sangue", "stats": {"lifesteal": 0.05, "crit": 0.06}, "desc": "+5% roubo de vida, +6% crítico"},
		"despertar_uivo": {"name": "Despertar do Uivo", "stats": {"cheap_q": 1.0, "res_mult": 0.3}, "desc": "Invocar custa metade, +30% instinto"},
	}},
	"fada": {"title": "PACTO ELEMENTAL", "intro": "Os espíritos elementais ouvem seu chamado. Com qual você faz um pacto?", "max": 6, "options": {
		"pacto_fogo": {"name": "Pacto do Fogo", "stats": {"burn": 6.0, "dmg_pct": 0.1}, "desc": "Flechas queimam (6/s), +10% de dano"},
		"pacto_vento": {"name": "Pacto do Vento", "stats": {"speed_pct": 0.15, "atk_speed_pct": 0.2}, "desc": "+15% velocidade, +20% vel. de ataque"},
		"pacto_agua": {"name": "Pacto da Água", "stats": {"regen": 2.5, "max_hp": 20.0}, "desc": "+2,5 vida/s, +20 de vida"},
		"pacto_terra": {"name": "Pacto da Terra", "stats": {"dmg_red": 0.15, "max_hp": 30.0}, "desc": "-15% de dano recebido, +30 de vida"},
		"pacto_raio": {"name": "Pacto do Raio", "stats": {"pierce": 2.0, "crit": 0.05}, "desc": "Flechas atravessam +2 inimigos, +5% crítico"},
		"pacto_espirito": {"name": "Pacto Espiritual", "stats": {"ally_power": 0.6, "ally_count": 1.0}, "desc": "+1 espírito elemental, +60% de força"},
	}},
	"anao": {"title": "BÊNÇÃO DA FORJA", "intro": "O núcleo do Guardião serve de metal raro. Que bênção você forja?", "max": 6, "options": {
		"forja_runica": {"name": "Martelo Rúnico", "stats": {"damage": 10.0}, "desc": "+10 de dano"},
		"forja_bigorna": {"name": "Armadura de Bigorna", "stats": {"max_hp": 50.0, "dmg_red": 0.10}, "desc": "+50 de vida, -10% de dano recebido"},
		"forja_engrenagem": {"name": "Engrenagem Ancestral", "stats": {"cd_red": 0.25}, "desc": "-25% de recarga das habilidades"},
		"forja_tremor": {"name": "Tremor Profundo", "stats": {"range_pct": 0.3, "stun_power": 0.6}, "desc": "+30% de alcance, atordoamentos +60%"},
		"forja_brasa": {"name": "Brasa da Forja", "stats": {"burn": 5.0, "atk_speed_pct": 0.15}, "desc": "Golpes queimam, +15% vel. de ataque"},
		"forja_barril": {"name": "Barril de Hidromel", "stats": {"regen": 2.0, "heal_on_kill": 2.0}, "desc": "+2 vida/s, cura 2 por abate"},
	}},
	"draconico": {"title": "RUNA DRACÔNICA", "intro": "Você pode gravar uma runa nas suas escamas. Só existem 3 espaços para runas.", "max": 3, "options": {
		"runa_chama": {"name": "Runa da Chama", "stats": {"burn": 7.0, "dmg_pct": 0.15}, "desc": "Golpes queimam (7/s), +15% de dano"},
		"runa_escama": {"name": "Runa da Escama", "stats": {"dmg_red": 0.18, "max_hp": 30.0}, "desc": "-18% de dano recebido, +30 de vida"},
		"runa_asa": {"name": "Runa da Asa", "stats": {"speed_pct": 0.2, "atk_speed_pct": 0.1}, "desc": "+20% velocidade, +10% vel. de ataque"},
		"runa_coracao": {"name": "Runa do Coração", "stats": {"extra_heart": 1.0, "max_hp": 20.0}, "desc": "Coração do Dragão: +1 uso por andar"},
		"runa_voz": {"name": "Runa da Voz", "stats": {"stun_power": 0.8, "cheap_q": 1.0}, "desc": "Fala do Dragão custa metade e paralisa mais"},
		"runa_garra": {"name": "Runa da Garra", "stats": {"crit": 0.12, "crit_mult": 0.5}, "desc": "+12% crítico, críticos 2,5x"},
	}},
	"humano": {"title": "CALOS DE BATALHA", "intro": "Você sobreviveu ao Guardião. O corpo aprende com a dor.", "max": 6, "options": {
		"calo_couro": {"name": "Pele Curtida", "stats": {"max_hp": 30.0, "dmg_red": 0.06}, "desc": "+30 de vida, -6% de dano recebido"},
		"calo_braco": {"name": "Braço Firme", "stats": {"damage": 5.0}, "desc": "+5 de dano"},
		"calo_pernas": {"name": "Pernas de Corredor", "stats": {"speed_pct": 0.12}, "desc": "+12% de velocidade"},
		"calo_reflexo": {"name": "Reflexos", "stats": {"atk_speed_pct": 0.15, "crit": 0.05}, "desc": "+15% vel. de ataque, +5% crítico"},
		"calo_folego": {"name": "Fôlego Longo", "stats": {"res_mult": 0.4, "regen": 1.0}, "desc": "+40% de fôlego, +1 vida/s"},
		"calo_teimosia": {"name": "Teimosia", "stats": {"heal_on_kill": 3.0}, "desc": "Cura 3 por abate"},
	}},
	"humano_guerreiro": {"title": "AURA", "intro": "Você sente sua aura se expandir depois da batalha.", "max": 6, "options": {
		"aura_ferro": {"name": "Aura de Ferro", "stats": {"dmg_red": 0.15}, "desc": "-15% de dano recebido"},
		"aura_lamina": {"name": "Aura da Lâmina", "stats": {"dmg_pct": 0.2, "aura_dmg": 6.0}, "desc": "+20% de dano, aura queima mais"},
		"aura_vento": {"name": "Aura do Vento", "stats": {"speed_pct": 0.15, "cd_red": 0.15}, "desc": "+15% velocidade, -15% recargas"},
		"aura_vida": {"name": "Aura Vital", "stats": {"regen": 2.0, "max_hp": 25.0}, "desc": "+2 vida/s, +25 de vida"},
		"aura_comando": {"name": "Aura de Comando", "stats": {"skill_time": 4.0, "res_mult": 0.3}, "desc": "Aura dura +4s, +30% de aura"},
		"aura_precisao": {"name": "Aura da Precisão", "stats": {"crit": 0.1}, "desc": "+10% crítico"},
	}},
	"humano_mago": {"title": "GRIMÓRIO", "intro": "Entre os restos do Guardião, páginas de um grimório antigo.", "max": 6, "options": {
		"grim_fogo": {"name": "Grimório das Chamas", "stats": {"spell_power": 0.35, "burn": 5.0}, "desc": "+35% de poder mágico, magias queimam"},
		"grim_gelo": {"name": "Grimório do Gelo", "stats": {"stun_power": 0.5, "dmg_red": 0.1}, "desc": "Magias congelam mais, -10% de dano recebido"},
		"grim_arcano": {"name": "Grimório Arcano", "stats": {"pierce": 2.0, "atk_speed_pct": 0.2}, "desc": "Projéteis atravessam +2, +20% vel. de ataque"},
		"grim_mana": {"name": "Grimório da Mana", "stats": {"res_mult": 0.5, "cd_red": 0.2}, "desc": "+50% de mana, -20% recargas"},
		"grim_escudo": {"name": "Grimório da Barreira", "stats": {"max_hp": 40.0, "regen": 1.5}, "desc": "+40 de vida, +1,5 vida/s"},
		"grim_tempestade": {"name": "Grimório da Tempestade", "stats": {"skill_power": 0.6}, "desc": "Tempestade dispara 60% mais projéteis"},
	}},
	"humano_clerigo": {"title": "BÊNÇÃO DIVINA", "intro": "Uma luz desce sobre você depois da vitória.", "max": 6, "options": {
		"fe_cura": {"name": "Mãos Curadoras", "stats": {"heal_power": 0.5}, "desc": "Cura 50% mais forte"},
		"fe_escudo": {"name": "Escudo da Fé", "stats": {"dmg_red": 0.18}, "desc": "-18% de dano recebido"},
		"fe_martelo": {"name": "Martelo Sagrado", "stats": {"damage": 8.0, "dmg_pct": 0.1}, "desc": "+8 de dano, +10% de dano"},
		"fe_luz": {"name": "Luz Purificadora", "stats": {"skill_power": 0.6, "stun_power": 0.4}, "desc": "Luz Sagrada 60% mais forte"},
		"fe_vigilia": {"name": "Vigília", "stats": {"regen": 3.0}, "desc": "+3 vida/s"},
		"fe_zelo": {"name": "Zelo", "stats": {"atk_speed_pct": 0.2, "res_mult": 0.3}, "desc": "+20% vel. de ataque, +30% de fé"},
	}},
}

# ---------------------------------------------------------------- nomes (despertar)

const NAMES := {
	"barbaro": ["Torvak", "Hrolden", "Skarde", "Brannoc", "Ulfrik", "Vigmar", "Kjeld", "Haldor", "Torsten", "Ketil", "Gunvar", "Ormald", "Sigvar", "Tarvok", "Hrafen", "Brandr", "Torvin", "Ulmar", "Skalde", "Kalder"],
	"fera": ["Kael", "Ruska", "Varn", "Tesh", "Morak", "Kirra", "Fenn", "Grisk", "Talo", "Wrenna", "Ashka", "Korvo", "Ravik", "Tekka", "Murra", "Kaelo", "Vesh", "Ruvik", "Garra", "Tasko"],
	"fada": ["Liriel", "Aelis", "Sylwen", "Faelan", "Thalia", "Ilvar", "Mirael", "Elowen", "Caelir", "Naelis", "Saevel", "Ithriel", "Lirael", "Aerin", "Selwen", "Faenor", "Myrrae", "Elvaris", "Lyssa", "Caelan"],
	"anao": ["Dorvik", "Haldrun", "Brokmar", "Kazrik", "Thordak", "Belgar", "Murdin", "Orvik", "Rurik", "Galdur", "Brannik", "Dorgan", "Kazmir", "Bolgrim", "Hargun", "Durnok", "Morgran", "Tholdin", "Grimba", "Ulfdar"],
	"draconico": ["Vazreth", "Kyrrax", "Szarith", "Draxen", "Ithrax", "Zorvath", "Raskil", "Nyxara", "Thessar", "Vorkhal", "Kaelix", "Syrrah", "Vexith", "Zarkon", "Ruvex", "Krython", "Szyrra", "Daxor", "Vaelix", "Torrax"],
	"humano": ["Tomas", "Elena", "Marcus", "Livia", "Adrian", "Clara", "Victor", "Helena", "Lucas", "Marta", "Tiago", "Beatriz", "Felipe", "Teodor", "Lorena", "Matias", "Celia", "Rodrigo", "Ines", "Otavio"],
}

const FAMILIES := {
	"barbaro": ["filho de Hrolf", "filho de Grimvald", "filho de Sten", "filho de Arnulf", "filho de Ottar"],
	"fera": ["do clã Presa Cinzenta", "do clã Garra Rubra", "do clã Uivo Longo", "do clã Pelagem Negra", "do clã Cauda de Fogo"],
	"fada": ["da Árvore Prateada", "do Lago Silente", "da Clareira de Orvalho", "do Vento Alto", "da Raiz Antiga"],
	"anao": ["da Forja Rubra", "da Bigorna Fria", "do Salão de Pedra", "da Mina Funda", "do Martelo Cinzento"],
	"draconico": ["da Escama Negra", "da Linhagem Rubra", "da Asa Partida", "do Ovo de Brasa", "da Garra Azul"],
	"humano": ["Varela", "Monteiro", "Castelo", "Albuquerque", "Siqueira"],
}

## Textos do despertar por raça. Marcadores: {c} inicial, {n} letras, {last} última letra,
## {c2} segunda letra, {fam} família/clã, {elder} quem pergunta seu nome.
const AWAKEN := {
	"barbaro": {
		"place": "uma tenda de couro no Acampamento Bárbaro, cheirando a fumaça e cerveja",
		"body": "Seu corpo é enorme. As mãos são calejadas e há tatuagens azuis nos braços.",
		"elder": "o Chefe Grimhald",
		"belongings": "Examinar seu machado",
		"belongings_clue": "Gravada no cabo do machado, uma única runa: a letra \"{c}\".",
		"body_act": "Olhar as tatuagens no braço",
		"body_clue": "Uma faixa de runas tribais no antebraço forma uma palavra de {n} letras. A última runa é \"{last}\".",
		"listen": "Ouvir os guerreiros na fogueira",
		"listen_clue": "Um guerreiro bêbado ri: \"...aquele lá, o {fam}, apanhou feio no treino!\" Ele aponta pra você.",
		"ask": "Perguntar ao xamã sobre seu \"nome de sangue\"",
		"ask_clue": "O xamã resmunga: \"Seu nome de sangue começa forte, como o meu: {c}{c2}... Por que pergunta isso?\"",
		"direct": "Perguntar a um guerreiro: \"Qual é o meu nome?\"",
		"taboo": "Bárbaros respeitam os ancestrais e resolvem tudo na força. Hesitar demais é estranho.",
	},
	"fera": {
		"place": "uma toca forrada de peles no Bairro dos Clãs, onde o ar cheira a terra molhada",
		"body": "Você tem orelhas pontudas de lobo, garras e um olfato absurdo.",
		"elder": "a Matriarca Ysolda",
		"belongings": "Examinar a coleira de couro do clã",
		"belongings_clue": "Na coleira de couro, a marca de garra forma a letra \"{c}\".",
		"body_act": "Cheirar as próprias roupas",
		"body_clue": "Seu cheiro está num cobertor marcado com {n} riscos de garra. O último risco forma \"{last}\".",
		"listen": "Ouvir os filhotes brincando lá fora",
		"listen_clue": "Um filhote grita: \"O filhote {fam} acordou! Dormiu três dias!\"",
		"ask": "Perguntar ao curandeiro como foi o seu batismo",
		"ask_clue": "O curandeiro fareja o ar: \"Seu nome uivou na lua cheia... começava com {c}{c2}. Você bateu a cabeça?\"",
		"direct": "Perguntar a um filhote: \"Qual é o meu nome?\"",
		"taboo": "Homens-fera confiam no faro e nos instintos. Pensar demais antes de agir é estranho.",
	},
	"fada": {
		"place": "uma casa dentro de uma árvore no Bosque das Fadas, com luzes flutuando no ar",
		"body": "Você é leve, de orelhas longas, e sente espíritos sussurrando ao redor.",
		"elder": "a Anciã Ellisandre",
		"belongings": "Examinar seu arco",
		"belongings_clue": "No arco, uma folha prateada encantada brilha com a letra \"{c}\".",
		"body_act": "Escutar os espíritos ao seu redor",
		"body_clue": "Os espíritos sussurram seu nome em {n} notas. A última soa como \"{last}\".",
		"listen": "Ouvir as fadas conversando na varanda",
		"listen_clue": "Uma fada comenta baixinho: \"Coitada da família {fam}, a criança voltou estranha do bosque...\"",
		"ask": "Perguntar à anciã sobre seu pacto de nascimento",
		"ask_clue": "\"No seu pacto, o vento cantou {c}{c2}... Você não se lembra do próprio pacto, criança?\"",
		"direct": "Perguntar a uma fada: \"Qual é o meu nome?\"",
		"taboo": "Fadas são orgulhosas e falam de forma elegante. Grosseria e pressa são estranhas.",
	},
	"anao": {
		"place": "um salão de pedra no Bairro dos Clãs, aquecido por uma fornalha",
		"body": "Você é baixo, largo, com uma barba trançada e braços de ferreiro.",
		"elder": "o Mestre-forja Balgrun",
		"belongings": "Examinar seu martelo",
		"belongings_clue": "Seu martelo tem a marca do ferreiro: a runa \"{c}\".",
		"body_act": "Olhar as tranças da barba",
		"body_clue": "As contas de metal na sua barba têm {n} runas gravadas. A última é \"{last}\".",
		"listen": "Ouvir os anões na bigorna",
		"listen_clue": "Um anão resmunga: \"Esse aí, o {fam}, bebeu demais e esqueceu até de martelar!\"",
		"ask": "Perguntar ao mestre-forja quem forjou seu martelo",
		"ask_clue": "\"Fui eu que forjei, ora! Gravei seu nome: {c}{c2}... O hidromel derreteu seu cérebro?\"",
		"direct": "Perguntar a um anão: \"Qual é o meu nome?\"",
		"taboo": "Anões valorizam o trabalho, a cerveja e a palavra dada. Desprezar a forja é estranho.",
	},
	"draconico": {
		"place": "um ninho de pedra quente no Bairro dos Clãs, sob o olhar de estátuas de dragões",
		"body": "Você tem escamas, olhos de pupila fina e uma chama no peito.",
		"elder": "o Ancião Szarvek",
		"belongings": "Examinar sua lança",
		"belongings_clue": "A ponta da lança tem uma runa dracônica gravada: \"{c}\".",
		"body_act": "Examinar as runas nas escamas",
		"body_clue": "As escamas do seu pulso formam {n} runas. A última brilha como \"{last}\".",
		"listen": "Ouvir os dracônicos no ninho",
		"listen_clue": "Alguém sibila: \"O herdeiro {fam} acordou fraco. Que vergonha para a linhagem.\"",
		"ask": "Perguntar ao ancião sobre a Fala do seu nome",
		"ask_clue": "\"Seu nome na Fala do Dragão começa assim: {c}{c2}... Um dracônico que esquece a Fala?\"",
		"direct": "Perguntar a um dracônico: \"Qual é o meu nome?\"",
		"taboo": "Dracônicos são orgulhosos e falam pouco. Parecer fraco ou confuso é vergonhoso.",
	},
	"humano": {
		"place": "um quarto alugado no 6º Distrito, com o barulho da rua entrando pela janela",
		"body": "Você é um humano comum, sem profissão. Há uma insígnia de aprendiz no seu casaco.",
		"elder": "a Senhoria Dona Rosálba",
		"belongings": "Examinar a bolsa e os documentos",
		"belongings_clue": "Um documento de cidadão rasgado. Só dá pra ler a inicial: \"{c}.\"",
		"body_act": "Olhar a insígnia no casaco",
		"body_clue": "A insígnia tem um nome bordado de {n} letras, mas só a última está inteira: \"{last}\".",
		"listen": "Ouvir os vizinhos no corredor",
		"listen_clue": "Uma vizinha fofoca: \"...o aluguel do {fam} do terceiro andar está atrasado de novo!\"",
		"ask": "Perguntar à senhoria se há cartas para você",
		"ask_clue": "\"Chegou uma carta... está escrito '{c}{c2}...' e o resto borrou. Você está pálido.\"",
		"direct": "Perguntar à vizinha: \"Qual é o meu nome?\"",
		"taboo": "Humanos da cidade são desconfiados com quem não sabe coisas básicas do dia a dia.",
	},
}

# ---------------------------------------------------------------- cidade
## A cidade de Velgard é cercada por uma grande muralha e dividida em 6 distritos,
## com a Praça do Portal no centro. Grade 3x3; um distrito pode ocupar duas células.

const CELL := Vector2(900, 620)

const DISTRICTS := [
	{"id": "d1", "name": "1º Distrito - Coroa", "cells": [Vector2i(0, 0)], "color": Color(0.32, 0.27, 0.38),
		"desc": "Palácio Real, os nobres, a Torre Arcana dos magos e a sede do Ministério da Ordem (os caçadores de espíritos)."},
	{"id": "d2", "name": "2º Distrito - Templos", "cells": [Vector2i(1, 0)], "color": Color(0.36, 0.34, 0.3),
		"desc": "Templo da Aurora, Capela do Esquecimento (apagar essências) e a Biblioteca de Velgard."},
	{"id": "d3", "name": "3º Distrito - Mercado e Exploradores", "cells": [Vector2i(2, 0), Vector2i(2, 1)], "color": Color(0.38, 0.3, 0.24),
		"desc": "Boticário, forja, armeiro, a Guilda dos Exploradores e o Campo de Treino."},
	{"id": "d4", "name": "4º Distrito - Bairro Baixo", "cells": [Vector2i(0, 1), Vector2i(0, 2)], "color": Color(0.24, 0.23, 0.22),
		"desc": "Taverna Caneco Quebrado, hospedaria, cemitério, becos, mercado negro e o porão onde os mascarados se reúnem."},
	{"id": "praca", "name": "Praça do Portal", "cells": [Vector2i(1, 1)], "color": Color(0.3, 0.3, 0.34),
		"desc": "O Portal do Labirinto. Exploradores entram por aqui."},
	{"id": "d5", "name": "5º Distrito - Bairro dos Clãs", "cells": [Vector2i(1, 2)], "color": Color(0.27, 0.3, 0.3),
		"desc": "Onde vivem os clãs: bárbaros, homens-fera, fadas, anões e dracônicos."},
	{"id": "d6", "name": "6º Distrito - Contaminado (Prisão)", "cells": [Vector2i(2, 2)], "color": Color(0.27, 0.22, 0.3),
		"desc": "A parte contaminada pela maldição. Hoje é a prisão da cidade, isolada por muros sem passagem."},
]

## Prédios: célula, retângulo local (dentro da célula), ação ao interagir.
const BUILDINGS := [
	{"id": "ministerio", "name": "Ministério da Ordem", "cell": Vector2i(0, 0), "rect": Rect2(120, 120, 300, 200), "action": "ministry", "color": Color(0.35, 0.35, 0.42)},
	{"id": "palacio", "name": "Palácio Real", "cell": Vector2i(0, 0), "rect": Rect2(500, 90, 300, 230), "action": "palace","color": Color(0.5, 0.42, 0.3)},
	{"id": "torre", "name": "Torre Arcana", "cell": Vector2i(0, 0), "rect": Rect2(580, 410, 210, 150), "action": "tower", "color": Color(0.3, 0.25, 0.45)},
	{"id": "templo", "name": "Templo da Aurora", "cell": Vector2i(1, 0), "rect": Rect2(120, 110, 280, 220), "action": "temple", "color": Color(0.7, 0.66, 0.55)},
	{"id": "capela", "name": "Capela do Esquecimento", "cell": Vector2i(1, 0), "rect": Rect2(540, 140, 220, 180), "action": "chapel", "color": Color(0.45, 0.4, 0.5)},
	{"id": "biblioteca", "name": "Biblioteca de Velgard", "cell": Vector2i(1, 0), "rect": Rect2(90, 420, 270, 140), "action": "library", "color": Color(0.42, 0.33, 0.25)},
	{"id": "boticario", "name": "Boticário", "cell": Vector2i(2, 0), "rect": Rect2(90, 130, 200, 170), "action": "potion", "color": Color(0.35, 0.5, 0.35)},
	{"id": "forja", "name": "Forja", "cell": Vector2i(2, 0), "rect": Rect2(350, 130, 200, 170), "action": "forge", "color": Color(0.5, 0.3, 0.2)},
	{"id": "armeiro", "name": "Armeiro", "cell": Vector2i(2, 0), "rect": Rect2(610, 130, 200, 170), "action": "armor", "color": Color(0.4, 0.4, 0.45)},
	{"id": "mercado_negro", "name": "Mercado Negro", "cell": Vector2i(0, 1), "rect": Rect2(110, 150, 230, 160), "action": "blackmarket", "color": Color(0.2, 0.17, 0.22)},
	{"id": "porao", "name": "Porão sem Nome", "cell": Vector2i(0, 1), "rect": Rect2(470, 360, 200, 140), "action": "masked", "color": Color(0.17, 0.14, 0.16)},
	{"id": "guilda", "name": "Guilda dos Exploradores", "cell": Vector2i(2, 1), "rect": Rect2(110, 110, 290, 200), "action": "guild", "color": Color(0.45, 0.38, 0.25)},
	{"id": "treino", "name": "Campo de Treino", "cell": Vector2i(2, 1), "rect": Rect2(480, 300, 320, 220), "action": "training", "color": Color(0.38, 0.32, 0.22)},
	{"id": "taverna", "name": "Taverna Caneco Quebrado", "cell": Vector2i(0, 2), "rect": Rect2(110, 110, 260, 190), "action": "tavern", "color": Color(0.48, 0.32, 0.2)},
	{"id": "hospedaria", "name": "Hospedaria", "cell": Vector2i(0, 2), "rect": Rect2(500, 300, 260, 190), "action": "inn", "color": Color(0.42, 0.36, 0.3)},
	{"id": "enclave_barbaro", "name": "Acampamento Bárbaro", "cell": Vector2i(1, 2), "rect": Rect2(60, 80, 230, 150), "action": "home_barbaro", "color": Color(0.45, 0.3, 0.18)},
	{"id": "enclave_fera", "name": "Toca dos Clãs-Fera", "cell": Vector2i(1, 2), "rect": Rect2(60, 400, 230, 150), "action": "home_fera", "color": Color(0.38, 0.3, 0.2)},
	{"id": "enclave_fada", "name": "Bosque das Fadas", "cell": Vector2i(1, 2), "rect": Rect2(610, 80, 230, 150), "action": "home_fada", "color": Color(0.25, 0.45, 0.3)},
	{"id": "enclave_anao", "name": "Salão de Pedra", "cell": Vector2i(1, 2), "rect": Rect2(330, 430, 240, 140), "action": "home_anao", "color": Color(0.4, 0.38, 0.36)},
	{"id": "enclave_draconico", "name": "Ninho Dracônico", "cell": Vector2i(1, 2), "rect": Rect2(610, 400, 230, 150), "action": "home_draconico", "color": Color(0.3, 0.38, 0.35)},
	{"id": "cemiterio", "name": "Cemitério", "cell": Vector2i(0, 2), "rect": Rect2(80, 380, 330, 220), "action": "", "color": Color(0.22, 0.25, 0.22)},
	{"id": "cadeia", "name": "Cadeia Velha", "cell": Vector2i(2, 2), "rect": Rect2(180, 130, 320, 210), "action": "", "color": Color(0.3, 0.28, 0.32)},
	{"id": "celas", "name": "Celas", "cell": Vector2i(2, 2), "rect": Rect2(560, 360, 260, 160), "action": "", "color": Color(0.3, 0.28, 0.32)},
]

# ---------------------------------------------------------------- NPCs
## secret_pool: NPCs que podem, secretamente, ser espíritos malignos ou caçadores disfarçados.

const NPCS := {
	"ordin": {"name": "Ordin", "race": "humano", "role": "guarda do Portal do Labirinto", "cell": Vector2i(1, 1), "pos": Vector2(330, 220),
		"personality": "sério, cansado, cumpre regras à risca", "knows": "horários do portal, perigos do primeiro andar, regras da guarda", "fixed": ""},
	"taren": {"name": "Taren", "race": "humano", "role": "explorador novato", "cell": Vector2i(1, 1), "pos": Vector2(620, 420),
		"personality": "animado, fala demais, quer fazer grupo", "knows": "boatos de exploradores, monstros fáceis, a Guilda", "fixed": ""},
	"vaskor": {"name": "Inspetor Vaskor", "race": "humano", "role": "inspetor do Ministério da Ordem", "cell": Vector2i(0, 0), "pos": Vector2(270, 380),
		"personality": "frio, educado, faz perguntas com segundas intenções", "knows": "leis, execuções de espíritos malignos, sinais de que alguém é de outro mundo", "fixed": "cacador"},
	"aldric": {"name": "Mestre Aldric", "race": "humano", "role": "arquimago da Torre Arcana", "cell": Vector2i(0, 0), "pos": Vector2(520, 380),
		"personality": "distraído, pedante, adora alunos curiosos", "knows": "magia, a Torre Arcana, que magos perdem a capacidade de absorver essências", "fixed": ""},
	"odelia": {"name": "Odélia", "race": "fada", "role": "bibliotecária da Biblioteca de Velgard", "cell": Vector2i(1, 0), "pos": Vector2(620, 470),
		"personality": "calma, exigente com silêncio, ama quem lê", "knows": "livros sobre a cidade, o Portal, monstros, essências e a história dos espíritos malignos", "fixed": ""},
	"tharos": {"name": "Lorde Tharos", "race": "humano", "role": "nobre entediado", "cell": Vector2i(0, 0), "pos": Vector2(440, 480),
		"personality": "arrogante, curioso por fofocas, gosta de bajulação", "knows": "política, a família real, quem tem dinheiro", "fixed": ""},
	"celeste": {"name": "Irmã Celeste", "race": "humano", "role": "sacerdotisa do Templo da Aurora", "cell": Vector2i(1, 0), "pos": Vector2(260, 368),
		"personality": "gentil, devota, um pouco ingênua", "knows": "deuses, cura, doações, a Capela do Esquecimento", "fixed": ""},
	"elian": {"name": "Elian", "race": "fada", "role": "boticário", "cell": Vector2i(2, 0), "pos": Vector2(190, 360),
		"personality": "meticuloso, elegante, adora ervas raras", "knows": "poções, ervas, espíritos elementais", "fixed": ""},
	"brakka": {"name": "Brakka", "race": "anao", "role": "ferreira", "cell": Vector2i(2, 0), "pos": Vector2(450, 360),
		"personality": "direta, barulhenta, ri alto, odeia armas mal cuidadas", "knows": "armas, armaduras, metais do Labirinto", "fixed": ""},
	"rook": {"name": "Rook", "race": "fera", "role": "informante do Bairro Baixo", "cell": Vector2i(0, 1), "pos": Vector2(400, 250),
		"personality": "desconfiado, sarcástico, vende informação", "knows": "segredos da cidade, quem está sendo vigiado, o mercado negro", "fixed": ""},
	"noxa": {"name": "Madame Noxa", "race": "draconico", "role": "dona do mercado negro", "cell": Vector2i(0, 1), "pos": Vector2(230, 360),
		"personality": "misteriosa, gananciosa, fala por enigmas", "knows": "itens proibidos, essências raras, os mascarados", "fixed": ""},
	"fenrik": {"name": "Fenrik", "race": "barbaro", "role": "instrutor do Campo de Treino", "cell": Vector2i(2, 1), "pos": Vector2(640, 250),
		"personality": "durão, grita, mas se importa com os alunos", "knows": "combate, maestria, que treino só leva até a metade do caminho", "fixed": ""},
	"lysandra": {"name": "Lysandra", "race": "humano", "role": "recepcionista da Guilda dos Exploradores", "cell": Vector2i(2, 1), "pos": Vector2(250, 370),
		"personality": "eficiente, simpática, observadora", "knows": "registros de exploradores, recompensas, andares do Labirinto", "fixed": ""},
	"gerda": {"name": "Gerda", "race": "anao", "role": "taverneira do Caneco Quebrado", "cell": Vector2i(0, 2), "pos": Vector2(240, 360),
		"personality": "maternal, fofoqueira, serve cerveja sem parar", "knows": "boatos de todos os distritos, quem brigou com quem", "fixed": ""},
	"kiri": {"name": "Kiri", "race": "fera", "role": "órfã que vive nas ruas", "cell": Vector2i(0, 2), "pos": Vector2(650, 200),
		"personality": "esperta, pede moedas, vê coisas que adultos não veem", "knows": "atalhos, gente estranha andando à noite", "fixed": ""},
	"hilda": {"name": "Hilda Garra-de-Urso", "race": "barbaro", "role": "anciã do Acampamento Bárbaro", "cell": Vector2i(1, 2), "pos": Vector2(175, 270),
		"personality": "sábia, rude, valoriza honra acima de tudo", "knows": "tradições bárbaras, marcas tribais, juramentos", "fixed": ""},
	"amyra": {"name": "Amyra", "race": "fada", "role": "guardiã do Bosque das Fadas", "cell": Vector2i(1, 2), "pos": Vector2(725, 270),
		"personality": "serena, enigmática, fala com os espíritos", "knows": "pactos elementais, a floresta, o passado das fadas", "fixed": ""},
	"szarvek": {"name": "Ancião Szarvek", "race": "draconico", "role": "ancião do Ninho Dracônico", "cell": Vector2i(1, 2), "pos": Vector2(725, 585),
		"personality": "lento, solene, testa a força de quem fala com ele", "knows": "runas, a Fala do Dragão, o Coração do Dragão", "fixed": ""},
	"mott": {"name": "Velho Mott", "race": "humano", "role": "coveiro", "cell": Vector2i(0, 2), "pos": Vector2(460, 540),
		"personality": "mórbido, bem-humorado, já enterrou muita gente", "knows": "mortos do Labirinto, espíritos malignos executados", "fixed": ""},
	"ilse": {"name": "Princesa Ilse", "race": "humano", "role": "princesa de Velgard", "cell": Vector2i(0, 0), "pos": Vector2(650, 365),
		"personality": "curiosa, entediada da corte, sonha em ver o que há fora dos muros mas acredita na maldição", "knows": "a família real, festas da corte, histórias proibidas que ouviu pelas portas", "fixed": ""},
	"morvane": {"name": "Duquesa Morvane", "race": "humano", "role": "duquesa da corte", "cell": Vector2i(0, 0), "pos": Vector2(160, 450),
		"personality": "elegante, calculista, fala pouco e observa muito", "knows": "nobres, intrigas, quem manda de verdade", "fixed": ""},
	"edric": {"name": "Barão Edric", "race": "humano", "role": "barão que financia expedições", "cell": Vector2i(0, 0), "pos": Vector2(330, 540),
		"personality": "falastrão, ganancioso, trata explorador como mercadoria", "knows": "preço das pedras mágicas, impostos, o Palácio", "fixed": ""},
}

## NPCs que podem receber um segredo aleatório em cada partida.
const SECRET_POOL := ["taren", "tharos", "elian", "brakka", "rook", "fenrik", "lysandra", "gerda", "kiri", "mott", "noxa"]


# ---------------------------------------------------------------- tempo e Portal
## 1 segundo real = 1 minuto do jogo. Um dia inteiro dura 24 minutos reais.
## O Portal abre a cada 30 minutos reais (30 horas do jogo) e fica aberto 2 horas do jogo.
## Lá dentro o tempo da cidade não passa: você sai na mesma hora em que entrou.

const MIN_PER_SEC := 1.0
const DAY_MIN := 1440.0
const PORTAL_EVERY := 1800.0
const PORTAL_OPEN := 120.0
const START_CLOCK := 480.0     # dia 1, 08:00
const FIRST_OPEN := 840.0      # dia 1, 14:00


# ---------------------------------------------------------------- grupo (recrutar)
## NPCs que aceitam descer ao Labirinto com você, se confiarem o bastante (relação mínima).
const RECRUITS := {
	"taren": {"style": "melee", "power": 0.8, "hp": 90.0, "min_rel": 0},
	"brakka": {"style": "melee", "power": 1.2, "hp": 140.0, "min_rel": 10},
	"rook": {"style": "ranged", "power": 0.9, "hp": 80.0, "min_rel": 8},
	"amyra": {"style": "ranged", "power": 1.1, "hp": 85.0, "min_rel": 14},
	"fenrik": {"style": "melee", "power": 1.25, "hp": 145.0, "min_rel": 16},
	"hilda": {"style": "melee", "power": 1.3, "hp": 150.0, "min_rel": 18},
}

## Mercenários contratados na Guilda: valem por uma única expedição.
const MERCENARIES := {
	"merc_gorm": {"name": "Gorm", "title": "mercenário bárbaro", "race": "barbaro", "style": "melee", "power": 1.0, "hp": 130.0, "cost": 60},
	"merc_vess": {"name": "Vess", "title": "arqueira de aluguel", "race": "fada", "style": "ranged", "power": 0.9, "hp": 80.0, "cost": 50},
}

const PARTY_MAX := 2


# ---------------------------------------------------------------- livros da Biblioteca
## Não existe mapa nem tela de status: tudo o que você quer saber está nos livros ou na boca das pessoas.

const BOOKS := [
	{"id": "ruas", "title": "Guia das Ruas de Velgard", "text": "Velgard é cercada pela Grande Muralha e dividida em seis distritos. No centro fica a Praça do Portal.\n\nA NOROESTE: o 1º Distrito, a Coroa (Palácio Real, Ministério da Ordem e Torre Arcana).\nAo NORTE: o 2º Distrito, dos Templos (Templo da Aurora, Capela do Esquecimento e esta Biblioteca).\nA NORDESTE e a LESTE: o 3º Distrito, Mercado e Exploradores (Boticário, Forja, Armeiro, Guilda e Campo de Treino).\nA OESTE e a SUDOESTE: o 4º Distrito, o Bairro Baixo (Mercado Negro, um porão sem nome, Taverna Caneco Quebrado, Hospedaria e o cemitério).\nAo SUL: o 5º Distrito, o Bairro dos Clãs (o lar de bárbaros, homens-fera, fadas, anões e dracônicos).\nA SUDESTE: o 6º Distrito, contaminado pela maldição. Virou a prisão. A única entrada é um portão pelo Bairro dos Clãs.\n\nFora da Muralha, dizem, não há nada além da maldição da bruxa."},
	{"id": "portal", "title": "Tratado sobre o Portal", "text": "O Portal do Labirinto abre a cada trinta horas e fica aberto por duas. Os sinos da cidade tocam quando ele se abre. O guarda do Portal sabe sempre quando será a próxima abertura.\n\nLá dentro, o tempo da cidade não corre: não importa quantos dias o explorador passe no Labirinto, ele volta à praça na mesma hora em que entrou, e o Portal se fecha atrás dele.\n\nUm dia em Velgard tem vinte e quatro horas. Quem perde a abertura espera a próxima, de preferência dormindo na Hospedaria."},
	{"id": "bestiario", "title": "Bestiário do Labirinto", "text": "RASTEJANTES: fracos, mas vêm em bando.\nARQUEIROS ESQUELETO: atiram de longe. Aparecem a partir do segundo andar.\nBRUTAMONTES: lentos, golpe pesado. Não fique parado na frente deles.\nGUARDIÕES: a cada três andares o Labirinto abre uma FENDA, e um Guardião espera lá dentro. Quando ele brilha, vai investir: saia do caminho.\n\nDerrotar um Guardião desperta no corpo um poder próprio da sua raça."},
	{"id": "essencias", "title": "Tratado das Essências", "text": "Monstros às vezes deixam essências. Absorvê-las dá força e poderes ao corpo.\n\nO corpo só aguenta um certo número delas, e esse limite cresce conforme a alma fica mais forte, de tanto lutar. Para trocar uma essência é preciso apagá-la na Capela do Esquecimento, e o preço dobra a cada vez.\n\nEssências raras chamam atenção: quem fica forte rápido demais vira assunto na cidade.\n\nMagos e clérigos NÃO conseguem absorver essências. A magia e a fé rejeitam."},
	{"id": "racas", "title": "Os Povos de Velgard", "text": "BÁRBAROS: fortes e resistentes. Crescem gravando marcas tribais na pele.\nHOMENS-FERA: rápidos, unidos ao espírito-fera do clã.\nFADAS: frágeis, mas certeiras com o arco. Fazem pactos com espíritos elementais.\nANÕES: lentos e duros como pedra. Abençoam as próprias armas.\nDRACÔNICOS: orgulhosos. Gravam até três runas nas escamas.\n\nHUMANOS nascem sem caminho definido e escolhem uma PROFISSÃO:\n• Guerreiro: aprendido com o instrutor do Campo de Treino.\n• Mago: estudado na Torre Arcana, com o arquimago.\n• Clérigo: consagrado no Templo da Aurora.\nMagos e clérigos não absorvem essências."},
	{"id": "combate", "title": "Manual do Combatente", "text": "Todo explorador precisa de MAESTRIA: dominar a arma e o próprio corpo.\n\nO combate simulado do Campo de Treino ensina até a metade do caminho. Depois disso, boneco nenhum ensina mais nada: o resto só se aprende lutando de verdade, dentro do Labirinto.\n\nNa luta: esquive (por um instante nada te acerta), não lute cercado e volte para a cidade antes que seja tarde."},
	{"id": "grupos", "title": "Código dos Exploradores", "text": "Ninguém deveria descer sozinho.\n\nA Guilda dos Exploradores aluga mercenários para uma expedição.\nAmigos também podem te acompanhar, se confiarem em você: converse, ganhe a confiança deles e chame para descer com você (no máximo dois companheiros).\n\nO Labirinto não devolve os mortos. Um companheiro que cai lá dentro não volta mais."},
	{"id": "espiritos", "title": "Crônica dos Espíritos Malignos", "text": "Espíritos malignos são almas de outro mundo que tomam corpos daqui.\n\nComo o Ministério da Ordem os reconhece:\n• falam palavras que ninguém conhece;\n• não sabem coisas que até criança sabe, às vezes nem o próprio nome;\n• ficam fortes rápido demais;\n• sabem segredos do Labirinto que ninguém contou.\n\nO Ministério tem caçadores disfarçados entre o povo. Dizem também que os espíritos se reúnem mascarados, num porão do Bairro Baixo, e que lá ninguém diz o próprio nome."},
]


# ---------------------------------------------------------------- guia "Como jogar"

const GUIDE := [
	{"title": "1. A HISTÓRIA", "text": "Você jogou \"Abismo Eterno\" por anos. Uma noite, ao vencer o chefe final, apagou... e acordou DENTRO do jogo, no corpo de outra pessoa.\n\nNeste mundo, quem vem de fora é chamado de ESPÍRITO MALIGNO. Se descobrirem, o Ministério da Ordem te leva para a guilhotina.\n\nSeu objetivo: fingir ser o dono do corpo, ficar forte e zerar o jogo. O DÉCIMO ANDAR é o último... pelo menos é o que você lembra.\n\nMORTE PERMANENTE: se morrer, essa história acabou de vez. Só resta começar uma partida nova do zero."},
	{"title": "2. VOCÊ NÃO É UM JOGADOR AQUI", "text": "Não existe mapa, tela de status, barra de suspeita nem números de nível. Você é só uma pessoa neste mundo.\n\nQuer saber onde fica algo? PERGUNTE às pessoas ou leia na BIBLIOTECA.\nQuer lembrar do que ouviu? Compre um LIVRO EM BRANCO e anote (tecla N).\nQuer saber se desconfiam de você? Repare em como as pessoas te olham.\n\nNo começo, pergunte a alguém onde fica a Biblioteca."},
	{"title": "3. COMO É UMA PARTIDA", "text": "1) Configuração: dificuldade (até Praticamente Impossível) e IA dos NPCs.\n2) Raça: em que corpo você acordou.\n3) Despertar: descubra seu próprio nome sem levantar suspeitas.\n4) Cidade de Velgard: converse, leia, anote, compre, treine, faça amigos.\n5) Portal do Labirinto: abre só de tempos em tempos. Os sinos avisam.\n6) Labirinto: corredores e becos. A saída abre num canto do Labirinto, longe de onde você começa, quando os monstros caem. A cada 3 andares (e no décimo), uma FENDA com um Guardião. Do 3º andar em diante há ARMADILHAS. Há outros exploradores perdidos lá dentro.\n7) Acampamento: depois de cada andar, desça mais ou volte para a cidade.\n\nSua REPUTAÇÃO cresce com o que você faz, e há portas que só abrem para quem tem nome."},
	{"title": "4. O TEMPO E O PORTAL", "text": "Um dia em Velgard dura 24 minutos de verdade (1 minuto = 1 hora do jogo). À noite a cidade fica escura: as lanternas das portas iluminam a rua, e longe delas seus olhos precisam se acostumar.\n\nNO ESCURO (noite e Labirinto): no começo você quase não enxerga. Aos poucos os olhos se acostumam e você vê em volta, sem cores, num tom azulado. Tochas e lanternas mostram tudo, mas ofuscam: ao sair da luz, leva um tempo para enxergar de novo. Anões se acostumam mais rápido; humanos, mais devagar.\n\nO Portal abre a cada 30 minutos de verdade e fica aberto um pouco (2 horas do jogo). Os sinos tocam quando ele abre. O guarda do Portal sabe quando será a próxima abertura.\n\nLá dentro o tempo da cidade NÃO passa: você volta na mesma hora em que entrou, e o Portal se fecha atrás de você.\n\nPerdeu a abertura? Durma na Hospedaria até ela."},
	{"title": "5. CONTROLES", "text": "WASD ou setas: andar\nMouse: mirar\nClique esquerdo (ou J): atacar\nEspaço / Shift / clique direito: esquivar\nQ: habilidade 1  ·  E: habilidade 2 (barra cheia)\nF: Memória do Jogador (só no Labirinto)\n\nNa cidade:\nE: conversar / entrar em prédios\nN: abrir seu caderno (se tiver um)\nESC: pausa (no treino: sair)\nTeclas 1 a 9: opções nos menus\nH: este guia"},
	{"title": "6. A SUSPEITA", "text": "Não há barra: você percebe pelos olhares, cochichos e pelo que as pessoas dizem. Tecla de pausa (ESC) mostra como você se sente.\n\nA desconfiança SOBE quando você: erra o próprio nome, fala palavras do nosso mundo (celular, internet, jogo...), pergunta coisas que todo mundo sabe, usa a Memória, absorve essências raras ou fica forte rápido demais.\n\nDESCE com doações no Templo, bebendo na Taverna ou descansando com seu povo.\n\nSe passar do limite, os CAÇADORES aparecem."},
	{"title": "7. CONVERSANDO E RECRUTANDO", "text": "Chegue perto de alguém, aperte E e DIGITE o que quiser. Cada pessoa tem personalidade e memória. Você só sabe o nome de alguém depois de falar com ela.\n\nPergunte onde ficam os lugares, quando o Portal abre, boatos...\nCom o caderno, o botão \"Anotar\" guarda a última fala.\n\nGRUPO: amigos que confiam em você aceitam descer ao Labirinto (\"vem comigo para o Labirinto?\"). A Guilda aluga mercenários. Máximo de 2. Quem morre lá dentro não volta.\n\nSEGREDOS: há espíritos malignos escondidos e caçadores disfarçados."},
	{"title": "8. RAÇAS E PROFISSÕES", "text": "BÁRBARO: muita vida, Grito e Fúria. Marcas tribais.\nHOMEM-FERA: rápido, invoca ou incorpora o espírito-fera.\nFADA: flechas de longe, espírito e explosão elemental.\nANÃO: martelo pesado, Golpe Sísmico, Bênção das Armas.\nDRACÔNICO: lança, Fala do Dragão, Sopro. Coração do Dragão.\n\nHUMANO: começa sem profissão (Chute e Segundo Fôlego). Dentro do jogo pode virar Guerreiro, Mago ou Clérigo. Descubra onde cada uma é ensinada. Magos e clérigos não absorvem essências."},
	{"title": "9. ESSÊNCIAS E MAESTRIA", "text": "Monstros às vezes deixam ESSÊNCIAS. Elas dão força e poderes. O corpo aguenta poucas no começo, e mais conforme sua alma fica forte.\nPara trocar, apague uma na Capela do Esquecimento.\n\nMAESTRIA: o quanto você domina a arma. O treino simulado ensina até a METADE. O resto, só lutando de verdade dentro do Portal. A pausa (ESC) mostra como estão seus golpes.\n\nPEDRAS MÁGICAS são o dinheiro.\n\nEvoluir deixa o corpo mais forte, mas NÃO cura."},
	{"title": "10. DICAS PARA SOBREVIVER", "text": "• No despertar, investigue 3 pistas antes de responder seu nome.\n• Primeira coisa na cidade: pergunte onde fica a Biblioteca. Compre o livro em branco.\n• Pergunte ao guarda do Portal quando ele abre.\n• Use a esquiva.\n• Não fale do seu mundo perto de estranhos.\n• Leve companheiros, mas lembre: quem morre não volta.\n• Volte para a cidade com a vida baixa. Não existe segunda chance."},
]

## Dicas que aparecem na primeira vez que algo acontece.
const TIPS := {
	"cidade": ["BEM-VINDO A VELGARD", "Ande com WASD. Chegue perto de uma pessoa ou de uma porta e aperte E.\n\nAqui não existe mapa: você é só mais uma pessoa da cidade.\nPergunte às pessoas onde ficam as coisas, ou procure a BIBLIOTECA: lá há livros sobre a cidade, o Portal e muito mais, e você pode comprar um livro em branco para anotar (tecla N).\n\nO Portal do Labirinto não fica aberto o tempo todo. Os sinos avisam quando ele abre.\n\nH abre o guia completo a qualquer momento."],
	"conversa": ["COMO CONVERSAR", "Digite o que quiser e aperte ENTER. A pessoa responde de acordo com a personalidade dela e lembra do que vocês falaram.\n\nPergunte onde ficam os lugares, quando o Portal abre, boatos... Se tiver um caderno, \"Anotar\" guarda a última fala.\nAmigos podem descer com você ao Labirinto, se confiarem em você.\n\nCuidado: palavras do nosso mundo ou perguntas que todo mundo sabe responder deixam as pessoas desconfiadas.\n\nESC fecha a conversa."],
	"treino": ["COMBATE SIMULADO", "Aqui você não morre e os monstros batem mais fraco. Não há pedras nem essências.\n\nA pedra ao norte tem uma runa... escrita na língua do SEU mundo. Ninguém daqui consegue ler. Cuidado para não verem você lendo.\n\nCada golpe certo melhora sua MAESTRIA, mas o treino só ensina até a metade. O resto só vem do Labirinto.\n\nClique para atacar, Espaço para esquivar, Q e E para as habilidades.\nAperte ESC para sair do treino."],
	"labirinto": ["O LABIRINTO", "Derrote todas as ondas de monstros. Quando o andar estiver limpo, um PORTAL aparece no centro: entre nele para acampar.\n\nAqui é ESCURO. Espere alguns segundos: os olhos se acostumam e você passa a ver em volta, em tons azulados. Tochas mostram tudo, mas a luz forte desfaz a adaptação. Olhos brilhando no escuro são monstros.\n\nAqui dentro o tempo da cidade não passa.\n\nSuas habilidades:\n%s\n\nF usa a Memória do Jogador: revela um segredo do andar, mas é coisa que só um espírito maligno saberia."],
	"suspeita": ["CUIDADO", "Você ouve cochichos quando passa. As pessoas começaram a desconfiar de você.\n\nSe continuar assim, os caçadores do Ministério virão te buscar.\n\nDizem que doações no Templo, uma noite de bebida na Taverna ou um descanso com o seu povo fazem as línguas sossegarem."],
	"guardiao": ["FENDA!", "Um GUARDIÃO apareceu. Ele é muito mais forte que os outros monstros: fica longe quando ele brilhar e esquive das investidas.\n\nUsar a Memória (F) revela o ponto fraco dele, mas é conhecimento proibido.\n\nDerrotá-lo te dá um poder especial da sua raça."],
	"cacadores": ["CAÇADORES!", "Os caçadores de espíritos te encontraram. Eles são rápidos e dão investidas.\n\nLute (clique, Q, E) e use a esquiva. Se derrotar todos, você os despista por um tempo.\nSe morrer, é o fim: não existe segunda chance."],
	"portal": ["OS SINOS!", "Os sinos da cidade estão tocando: o PORTAL DO LABIRINTO abriu.\n\nEle fica aberto só por um tempo (umas 2 horas do jogo, 2 minutos de verdade). Se perder, a próxima abertura demora.\n\nNão sabe onde fica o Portal? Pergunte a alguém."],
	"grupo": ["COMPANHEIROS", "Seus companheiros lutam ao seu lado no Labirinto e têm a própria vida (barra acima da cabeça).\n\nSe um deles morrer, não volta mais. Volte para a cidade para que se recuperem."],
}

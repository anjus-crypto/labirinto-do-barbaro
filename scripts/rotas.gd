extends RefCounted
## Despertares e rotas. Cada raça tem 3 cenas de abertura sorteadas; a primeira
## decisão deixa uma MARCA que muda falas, preços e caminhos mais tarde.
## As rotas (uma por raça e as comuns) usam todas o mesmo motor: uma lista de passos.
##
## Opção: {t: botão, r: o que acontece, ef: efeitos, duelo?, fim?}
## Efeitos: susp, rep, pedras, mem, atr {atributo: valor}, marca, fecha (dias sem profissão)

const CENAS := {
	"barbaro": [
		{"id": "rito", "tit": "O RITO DE MAIORIDADE", "txt": "Você acorda em pé, no meio de uma fila. À frente, o Chefe Grimhald entrega machados e grita nomes para o vento. Cada nome gritado é um jovem que avança.\n\nEle grita um nome que parece com... você não faz ideia. Ninguém se mexe. Alguns olhares se viram na sua direção.", "ops": [
			{"t": "Avançar como se fosse seu", "r": "Você agarra o machado. Pesa bem na mão. Só então vê um rapaz de cabelo ruivo, parado, com a mão ainda estendida.\n\nO machado era dele. Ele não diz nada. Ele só decora o seu rosto.", "ef": {"marca": "machado_alheio", "atr": {"dano": 2}, "susp": 6}},
			{"t": "Esperar parado", "r": "O silêncio dura demais. Um rapaz ruivo avança e pega o machado, e só então chamam você, por último, com um machado menor.\n\n— Pensei que ia fugir — alguém ri. O apelido de medroso já nasceu.", "ef": {"marca": "medroso", "rep": -3}},
		]},
		{"id": "ressaca", "tit": "A RESSACA DO BANQUETE", "txt": "Você acorda com a cara no chão de terra e gosto de hidromel azedo. Um guerreiro enorme cutuca suas costelas com a bota.\n\n— De pé. Ontem você jurou, diante de todos, que me derrubava antes do sol subir. O sol está subindo.\n\nEm volta, a tribo já fez a roda.", "ops": [
			{"t": "Pegar o machado e lutar", "r": "Você se levanta. A roda bate os pés no chão.", "ef": {}, "duelo": {"nome": "Sten, o Largo",
				"venceu": {"r": "Sten cai sentado, olha para você e gargalha até perder o ar.\n\n— Então era verdade!\n\nA tribo repete a história o dia inteiro.", "ef": {"marca": "duelo_honrado", "rep": 8, "susp": -5}},
				"perdeu": {"r": "Você come terra. Mas levantou, lutou e não correu. Sten te puxa pelo braço.\n\n— Perdeu como homem. Beba.", "ef": {"marca": "duelo_honrado", "rep": 4}}}},
			{"t": "Fingir dor na barriga", "r": "Você se dobra e geme. A roda se desfaz aos resmungos.\n\n— Desde quando ele foge de promessa? — pergunta alguém, baixinho, mas não o suficiente.", "ef": {"marca": "fujao", "susp": 10}},
		]},
		{"id": "luto", "tit": "O LUTO", "txt": "Há um corpo coberto por peles ao lado da sua cama de palha. Uma mulher de tranças grisalhas segura sua mão com força.\n\n— Meu filho morreu no seu lugar. Ninguém mais viu. Me conte como foi.\n\nVocê não sabe nem o nome dele.", "ops": [
			{"t": "Inventar uma morte heroica", "r": "Você fala de um monstro enorme, de um grito, de um golpe que salvou os dois. Ela chora e sorri.\n\nNo canto, o xamã inclina a cabeça: a ferida do morto era nas costas.", "ef": {"marca": "mentira_luto", "rep": 4, "susp": 4}},
			{"t": "Baixar a cabeça e calar", "r": "Você não diz nada. Ela aperta sua mão mais uma vez e solta.\n\nO xamã acende uma erva e fica sentado perto de você, sem dizer por quê, até a noite.", "ef": {"marca": "xama_vigia", "susp": 6, "atr": {"vida": 5}}},
		]},
	],
	"fera": [
		{"id": "rosnado", "tit": "O ESPÍRITO ROSNA", "txt": "Antes de abrir os olhos você já ouve: um rosnado, dentro do peito, que não é seu.\n\nO espírito-fera deste corpo anda em círculos na sua frente, translúcido, os pelos em pé. Ele conhece cada osso desse corpo. E sabe que quem está dentro mudou.", "ops": [
			{"t": "Encarar o espírito", "r": "Você não desvia. O rosnado sobe, sobe... e para. Ele encosta o focinho frio na sua testa, como quem aceita uma briga longa.", "ef": {"marca": "vinculo_feroz", "atr": {"aliado_f": 0.25, "vida": -5}}},
			{"t": "Oferecer carne seca", "r": "Ele cheira, come e se deita longe, de costas para você. Não confia. Mas também não vai te denunciar.", "ef": {"marca": "vinculo_manso", "atr": {"folego": 8}}},
		]},
		{"id": "cacada", "tit": "A CAÇADA NOTURNA", "txt": "Você acorda correndo. As pernas sabem o caminho; você, não. A mata passa em borrões, e ao redor correm outros do clã.\n\nA Matriarca Ysolda para de repente.\n\n— Você tem o melhor faro. Para onde?", "ops": [
			{"t": "Fechar os olhos e seguir o cheiro", "r": "Folha molhada, ferro, medo. Você aponta. Cinquenta passos depois, a caça está lá.\n\nO corpo ainda lembra o que você nunca aprendeu.", "ef": {"marca": "faro", "atr": {"visao": 0.2}, "rep": 4}},
			{"t": "Seguir o resto do grupo", "r": "Você deixa outro decidir. Um filhote de orelha rasgada olha para você, depois para o próprio nariz, depois para você de novo.\n\n— Você não farejou.", "ef": {"marca": "filhote_viu", "susp": 7}},
		]},
		{"id": "irmao", "tit": "IRMÃO DE NINHADA", "txt": "— Lembra quando a gente caiu no rio e você me puxou pelo rabo?\n\nQuem fala tem os seus olhos e uma cicatriz no focinho. Ele sorri com a boca, não com os olhos. Alguma coisa nessa história está errada de propósito.", "ops": [
			{"t": "“Foi você que me puxou.”", "r": "O sorriso dele demora um segundo a mais.\n\n— Foi. Foi, sim.\n\nVocê acertou no chute. Ele parece aliviado... e um pouco triste.", "ef": {"marca": "irmao_convencido", "susp": 3, "rep": 2}},
			{"t": "Rir e mudar de assunto", "r": "Você ri alto e joga um osso nele. Ele ri também. Mas naquela noite ele não dorme: fica sentado na entrada da toca, olhando.", "ef": {"marca": "irmao_em_duvida", "susp": 5}},
		]},
	],
	"fada": [
		{"id": "pacto", "tit": "O PACTO PENDENTE", "txt": "Uma chama do tamanho de um punho flutua sobre o seu travesseiro.\n\n— Ontem você prometeu — ela diz, com voz de lenha estalando. — Amanhã, você disse. Hoje é amanhã.\n\nVocê não sabe o que o antigo dono deste corpo prometeu.", "ops": [
			{"t": "“Eu cumpro o que prometi.”", "r": "A chama entra pela palma da sua mão. Dói e aquece. O poder é seu.\n\nA dívida também.", "ef": {"marca": "divida_fogo", "atr": {"queima": 3, "ativa": 0.08}}},
			{"t": "“Não lembro de promessa nenhuma.”", "r": "A chama encolhe até virar brasa.\n\n— Então você mudou.\n\nAntes do meio-dia, todos os espíritos do bosque já sabem.", "ef": {"marca": "espirito_magoado", "susp": 9}},
		]},
		{"id": "flecha", "tit": "A FLECHA NO ESCURO", "txt": "O arco ainda vibra na sua mão. O bosque está em silêncio. A trinta passos, alguém geme, com uma flecha no ombro.\n\nA flecha é sua. As penas são da mesma cor das que estão na sua aljava.", "ops": [
			{"t": "Socorrer a pessoa ferida", "r": "É um jovem explorador. Você estanca o sangue com musgo.\n\n— Você... atirou em mim? — E depois, mais baixo: — Mas voltou.\n\nEle vai contar essa história do jeito dele.", "ef": {"marca": "salvou_alvo", "rep": 7, "susp": 4}},
			{"t": "Fugir antes que te vejam", "r": "Você corre até o bosque virar rua. Atrás, alguém grita.\n\nNo dia seguinte, um homem de capa cinza compara penas de flecha na entrada do bosque.", "ef": {"marca": "flecha_impune", "susp": 14}},
		]},
		{"id": "cha", "tit": "O CHÁ DAS ANCIÃS", "txt": "Três anciãs, três xícaras, e uma quarta à sua frente.\n\n— O orvalho sobe — diz a primeira.\n— A raiz escuta — diz a segunda.\n— A lua não volta pelo mesmo ramo — diz a terceira.\n\nE as três olham para você. Falta o seu verso.", "ops": [
			{"t": "“E o vento guarda o que a folha esquece.”", "r": "Silêncio. A Anciã Ellisandre pousa a xícara.\n\n— Bonito. Não é o verso da sua família... mas é bonito.", "ef": {"marca": "verso_novo", "rep": 5, "susp": 4}},
			{"t": "Beber o chá sem dizer nada", "r": "Você bebe devagar, de queixo erguido. As anciãs se entreolham.\n\n— Orgulho — diz uma. — Pelo menos isso não mudou.", "ef": {"marca": "orgulhosa", "susp": -3, "rep": -2}},
		]},
	],
	"anao": [
		{"id": "obra", "tit": "A OBRA INACABADA", "txt": "Há uma peça pela metade na bigorna: uma haste estranha, com dentes de um lado só. O salão inteiro espera.\n\n— Só você sabia como isso terminava — diz o Mestre-forja Balgrun. — Então termine.", "ops": [
			{"t": "Pegar o martelo e tentar", "r": "Sai torta. Muito torta. Mas, ao esfriar, a peça assobia baixinho quando você a aproxima da parede da Grande Muralha.\n\nBalgrun finge que não ouviu.", "ef": {"marca": "peca_torta", "susp": 5, "atr": {"dano": 1}}},
			{"t": "Pedir ajuda ao mestre", "r": "— Pedir ajuda! — Balgrun ri até tossir. — Isso é novo. Vai te custar um barril.\n\nA peça fica pronta, reta e muda. E você deve um barril de cerveja.", "ef": {"marca": "divida_cerveja", "pedras": -10, "rep": 3}},
		]},
		{"id": "divida", "tit": "A DÍVIDA DE JOGO", "txt": "Dois anões de colete preto batem um contrato na mesa.\n\n— Vinte pedras. Assinado por você. Com testemunha.\n\nA assinatura é um rabisco com a mesma mão que você está usando agora.", "ops": [
			{"t": "Pagar tudo", "r": "Você esvazia a bolsa. Eles contam duas vezes e saem assobiando.\n\n— Homem de palavra — resmunga Balgrun, e isso, aqui, vale mais do que vinte pedras.", "ef": {"marca": "homem_de_palavra", "pedras": -20, "rep": 7, "susp": -4}},
			{"t": "Contestar e ler o contrato em voz alta", "r": "Você lê cada linha. Na última há um nome riscado: o de quem ficou com o dinheiro. Não foi você.\n\nOs cobradores saem calados. Alguém na cidade acaba de ganhar um motivo para te odiar.", "ef": {"marca": "contrato_lido", "susp": 6}},
		]},
		{"id": "canto", "tit": "O MARTELO CALADO", "txt": "A fornalha ruge. Ninguém bate. Todos olham para você.\n\n— O canto — diz Balgrun. — Ninguém martela antes do canto. É a sua vez de puxar.", "ops": [
			{"t": "Inventar um canto", "r": "Você bate no ritmo de uma música do seu mundo e grita qualquer coisa sobre ferro.\n\nSilêncio. Depois, um anão no fundo repete o refrão. Depois outro. No fim do dia, o salão inteiro canta errado com você.", "ef": {"marca": "canto_novo", "rep": 5, "susp": 6, "atr": {"folego": 6}}},
			{"t": "Mostrar a mão e dizer que está ferido", "r": "— Então amanhã — diz Balgrun, desconfiado, enfaixando uma mão que não tem nada.\n\nVocê ganhou um dia. Passa a noite ouvindo os outros cantarem, para decorar.", "ef": {"marca": "mao_enfaixada", "susp": 3, "atr": {"vida": 5}}},
		]},
	],
	"draconico": [
		{"id": "fala", "tit": "A FALA PERDIDA", "txt": "Um círculo de pedra quente. O Ancião Szarvek ergue a garra e todos se calam.\n\n— A palavra — ele pede.\n\nUma palavra antiga, a primeira que um dracônico aprende. Você não aprendeu nenhuma.", "ops": [
			{"t": "Sussurrar o som que você ouviu ao acordar", "r": "A palavra sai torta e sai VIVA. Um pilar racha. Um acólito leva a mão ao rosto, sangrando.\n\nSzarvek não parece zangado. Parece com medo.", "ef": {"marca": "fala_errada", "susp": 9, "atr": {"post": 0.12}}},
			{"t": "Cuspir fogo no lugar da palavra", "r": "O jato sobe até o teto. Escândalo entre os velhos, urros entre os jovens.\n\n— Falta de respeito — diz Szarvek. E, mais baixo: — Bom fogo.", "ef": {"marca": "fogo_escandalo", "rep": 6, "susp": 2, "atr": {"queima": 2}}},
		]},
		{"id": "herdeiro", "tit": "O HERDEIRO CONTESTADO", "txt": "— Ele acordou fraco. A lança devia ser minha.\n\nSeu primo Vorkhal fala para o ninho inteiro ouvir. A lança da linhagem está na sua mão, e você nem sabe segurá-la direito.", "ops": [
			{"t": "Aceitar o duelo", "r": "Vorkhal abre um sorriso cheio de dentes.", "ef": {}, "duelo": {"nome": "Vorkhal, o Primo",
				"venceu": {"r": "Vorkhal baixa a lança primeiro. O ninho bate as garras na pedra.\n\n— Desta vez — ele diz.", "ef": {"marca": "herdeiro_firme", "rep": 8, "atr": {"dano": 2}}},
				"perdeu": {"r": "Você cai, mas não larga a lança. Vorkhal puxa. Você não larga. Szarvek encerra ali.\n\n— Quem não solta, herda.", "ef": {"marca": "herdeiro_firme", "rep": 3}}}},
			{"t": "Entregar a lança", "r": "O ninho fica mudo. Vorkhal pega a lança e, sem saber o que fazer com aquilo, te devolve uma velha, de treino.\n\n— Ninguém toca nele — ele avisa. — Só eu.", "ef": {"marca": "protegido_do_primo", "atr": {"dano": -2, "red": 0.05}, "susp": -4}},
		]},
		{"id": "sonho", "tit": "O SONHO DO DRAGÃO", "txt": "— Você dormiu três dias no ninho do Primeiro — diz Szarvek. — Quem dorme ali, sonha. O que o dragão te disse?\n\nVocê só lembra de uma tela, uma barra de vida e a palavra CONTINUAR piscando.", "ops": [
			{"t": "Contar a tela, sem dizer que era uma tela", "r": "— Uma janela escura, com luz dentro. Uma linha vermelha que diminuía. E uma palavra que me mandava voltar.\n\nO ancião demora a responder.\n\n— Um dos nossos sonhou isso. Há quarenta anos.", "ef": {"marca": "sonho_contado", "susp": 5, "mem": 1}},
			{"t": "Inventar um sonho com fogo e montanhas", "r": "— Hm. Todos sonham isso — diz Szarvek, decepcionado, e vai embora.", "ef": {"marca": "sonho_mentido"}},
		]},
	],
	"humano": [
		{"id": "aluguel", "tit": "O ALUGUEL ATRASADO", "txt": "Batidas na porta. Dona Rosálba entra sem esperar resposta.\n\n— Três semanas. Três! Até hoje à noite, ou suas coisas vão para a rua. E você vai junto.\n\nSuas coisas são: um casaco, uma bolsa e a insígnia de aprendiz costurada nele.", "ops": [
			{"t": "Prometer pagar com pedras do Labirinto", "r": "— Labirinto? Você? — Ela ri. Depois para de rir. — Vá logo, então. E volte, que morto não paga.\n\nEla te empresta uma faca de cozinha e um pedaço de pão.", "ef": {"marca": "promessa_rosalba", "atr": {"vida": 6}, "pedras": -5}},
			{"t": "Penhorar a insígnia de aprendiz", "r": "O dono da casa de penhores paga bem. Bem demais.\n\nSem a insígnia, nenhum mestre da cidade vai te receber como aprendiz por uns dias.", "ef": {"marca": "sem_insignia", "pedras": 45, "fecha": 3}},
		]},
		{"id": "batida", "tit": "A BATIDA DA ORDEM", "txt": "Botas na escada. Portas abrindo, uma por uma.\n\n— Ministério da Ordem! Há um espírito maligno neste prédio!\n\nO quarto ao lado já está sendo revistado. O seu é o próximo.", "ops": [
			{"t": "Abrir a porta e responder", "r": "Um caçador te olha dos pés à cabeça. Pergunta seu nome. Você tosse, aponta a garganta e mostra a insígnia. Ele anota alguma coisa e segue para a porta seguinte.\n\nAnotou o quê?", "ef": {"marca": "nome_anotado", "susp": 8, "rep": 2}},
			{"t": "Sair pela janela", "r": "Telha, calha, beco. Você cai de joelhos numa poça. Lá em cima, alguém grita que o quarto está vazio e a cama ainda está quente.", "ef": {"marca": "fugiu_janela", "susp": 15, "atr": {"vel": 0.04}}},
		]},
		{"id": "carta", "tit": "A CARTA SEM ASSINATURA", "txt": "Há uma carta debaixo da porta. Papel caro, letra pequena.\n\n“Eu sei que você não é ele.\nPorão sem nome, no Bairro Baixo. Quando quiser.”\n\nNenhuma assinatura.", "ops": [
			{"t": "Guardar a carta e ir ao porão um dia", "r": "Você dobra o papel e o esconde na bota.\n\nAlguém nesta cidade sabe. E, em vez de te entregar, escreveu uma carta.", "ef": {"marca": "carta_guardada", "mem": 1}},
			{"t": "Queimar a carta", "r": "O papel vira cinza no pires. Quando você olha pela janela, há alguém parado do outro lado da rua.\n\nNo segundo seguinte, não há mais.", "ef": {"marca": "carta_queimada", "susp": 4, "atr": {"visao": 0.1}}},
		]},
	],
}

const ROTAS := {
	"sangue": {"nome": "Sangue do Chefe", "raca": "barbaro", "onde": "home_barbaro", "passos": [
		{"tit": "A RODA", "precisa": {"vitorias": 1}, "txt": "Hilda Garra-de-Urso ouve você contar do Labirinto e cospe no fogo.\n\n— Contar é fácil. Quem quer voz nesta tribo entra na roda.",
			"extra": {"machado_alheio": "O rapaz ruivo do rito já está lá dentro, esperando. O machado que você carrega era dele.", "medroso": "— O medroso? — alguém ri. Hilda não ri.", "duelo_honrado": "Sten te dá um tapa nas costas que quase te derruba. — Mostra pra eles!"},
			"ops": [{"t": "Entrar na roda", "r": "Os escudos batem no chão, no mesmo ritmo.", "duelo": {"nome": "Ulmar, o Ruivo",
				"venceu": {"r": "Ulmar fica no chão, olhando o céu.\n\n— Fica com o machado — ele diz. — Agora é seu.", "ef": {"rep": 8, "atr": {"dano": 2}}, "avanca": true},
				"perdeu": {"r": "— De novo quando sarar — diz Hilda. A roda não se fecha para quem volta.", "ef": {}}}}, {"t": "Voltar outro dia", "volta": true}]},
		{"tit": "O GRUPO DE CAÇA", "precisa": {"andar": 4, "guardioes": 1}, "txt": "O Chefe Grimhald está velho e não esconde mais. Cinco caçadores esperam ordens, e nenhum olha para ele: olham para você.\n\n— Leve-os — diz Grimhald. — Quero ver quem você protege primeiro.",
			"extra": {"mentira_luto": "Entre os cinco está a mãe do guerreiro morto. Ela sabe da mentira. Ela veio mesmo assim.", "xama_vigia": "O xamã vai junto. Ainda não disse por quê."},
			"ops": [{"t": "Pôr os mais fracos no meio", "r": "Voltam os cinco. Lentos, com pouca carne, mas voltam os cinco.\n\n— Assim se conta um grupo — diz Hilda. — Na volta.", "ef": {"marca": "chefe_protetor", "rep": 8, "atr": {"vida": 12}}, "avanca": true},
				{"t": "Ir na frente e deixar que acompanhem", "r": "Voltam quatro, com a maior caça do ano. O quinto volta dois dias depois, mancando, e não fala com você.", "ef": {"marca": "chefe_feroz", "rep": 5, "atr": {"dano": 3}}, "avanca": true}]},
		{"tit": "A CHEFIA", "precisa": {"andar": 7, "guardioes": 2}, "txt": "Grimhald crava o próprio machado no chão, no centro do acampamento.\n\n— Eu devia ter morrido em luta, não de velhice. Me dê isso.\n\nÉ um pedido, não uma ameaça.",
			"extra": {"chefe_protetor": "Os cinco caçadores se põem atrás de você.", "chefe_feroz": "Um dos cinco se põe atrás de Grimhald."},
			"ops": [{"t": "Dar a ele a luta que pediu", "r": "Ele sorri como um rapaz.", "duelo": {"nome": "Chefe Grimhald",
				"venceu": {"r": "Grimhald cai em pé, apoiado no machado, e não se mexe mais. Ninguém chora. Todos cantam.\n\nO machado do chefe é seu.", "ef": {"marca": "chefe", "rep": 15, "atr": {"dano": 3, "vida": 10}}, "avanca": true},
				"perdeu": {"r": "— Ainda não — diz o velho, ofegante e feliz. — Volte. Me canse direito.", "ef": {}}}}, {"t": "Ainda não", "volta": true}]},
		{"tit": "PARA ONDE VAI A TRIBO", "precisa": {"andar": 9}, "txt": "A tribo inteira espera em volta do fogo. Pela primeira vez, o silêncio é seu para quebrar.\n\nAtrás do acampamento está a Grande Muralha. Ninguém da sua gente jamais viu o outro lado.",
			"ops": [{"t": "Derrubar o portão e levar todos para fora", "fim": "tribo_livre"}, {"t": "Ficar e reinar no Bairro dos Clãs", "fim": "tribo_reina"}, {"t": "Pensar mais um pouco", "volta": true}]},
	]},
	"espirito": {"nome": "O Espírito que Sabe", "raca": "fera", "onde": "home_fera", "passos": [
		{"tit": "O ROSNADO", "precisa": {"vitorias": 2}, "txt": "Na toca, à noite, o espírito-fera rosna de novo. Desta vez você presta atenção: não é ameaça. São sempre as mesmas três notas, como quem repete um nome.",
			"extra": {"vinculo_feroz": "Ele te encara, e você já não sente medo.", "vinculo_manso": "Ele ainda dorme de costas. Mas hoje se virou.", "irmao_em_duvida": "Da entrada da toca, seu irmão de ninhada escuta também."},
			"ops": [{"t": "Repetir as três notas de volta", "r": "O espírito para. Senta. E pela primeira vez se deixa tocar.\n\nEle estava chamando o dono do corpo. Todas as noites.", "ef": {"atr": {"aliado_f": 0.2}}, "avanca": true}, {"t": "Virar para o lado e dormir", "volta": true}]},
		{"tit": "A CONFISSÃO", "precisa": {"guardioes": 1, "andar": 5}, "txt": "O espírito traz algo na boca e deixa aos seus pés: um dente de leite, pendurado num cordão. Do dono do corpo.\n\nEle espera.",
			"ops": [{"t": "Dizer a verdade: “Eu não sou ele.”", "r": "Ele já sabia. Só precisava ouvir.\n\nDeita a cabeça no seu joelho e, no escuro, mostra um caminho: um cheiro que desce, desce, muito abaixo do sétimo andar.", "ef": {"marca": "confessou", "atr": {"aliado_n": 1}}, "avanca": true},
				{"t": "Mentir: “Sou eu. Só estou doente.”", "r": "Ele pega o dente de volta. Naquela noite, dorme lá fora.\n\nMas de manhã ele voltou, e aponta o focinho para o Portal. Quer que você procure.", "ef": {"marca": "mentiu_espirito", "susp": -5}, "avanca": true}]},
		{"tit": "QUEM MORAVA AQUI", "precisa": {"andar": 8}, "txt": "Num sonho, você se senta diante de alguém com o seu rosto. Ele está cansado. Passou esse tempo todo preso no fundo do próprio peito, ouvindo você viver.\n\n— Você cuidou bem dele — diz, coçando as orelhas do espírito. — E agora?",
			"extra": {"confessou": "O espírito olha para os dois com a mesma ternura.", "mentiu_espirito": "O espírito se senta exatamente no meio. Não vai escolher por você."},
			"ops": [{"t": "Dividir o corpo com ele", "fim": "dois_num"}, {"t": "Devolver o corpo e ir embora", "fim": "devolve"}, {"t": "Acordar sem responder", "volta": true}]},
	]},
	"elementos": {"nome": "Dívida dos Elementos", "raca": "fada", "onde": "home_fada", "passos": [
		{"tit": "OS COBRADORES", "precisa": {"vitorias": 2}, "txt": "Fogo, água, vento e pedra flutuam na clareira. Amyra lê uma lista escrita numa folha que não acaba.\n\n— Sua família pede poder há sete gerações — ela diz. — Nunca pagou.",
			"extra": {"divida_fogo": "A chama que mora na sua mão arde: ela é a primeira da lista.", "espirito_magoado": "A brasa que você magoou está lá, no fim da fila, sem olhar para você."},
			"ops": [{"t": "Pagar com pedras (60)", "custa": 60, "r": "As pedras se desfazem no ar, e quatro nomes somem da folha. Restam cento e doze.", "ef": {"marca": "pagou_pedra", "atr": {"folego": 10}}, "avanca": true},
				{"t": "Pagar com sangue (perde 10 de vida máxima)", "r": "Cada um bebe uma gota. A folha encurta um palmo.\n\n— Ninguém oferecia o próprio há muito tempo — diz Amyra.", "ef": {"marca": "pagou_sangue", "atr": {"vida": -10, "ativa": 0.12}}, "avanca": true}, {"t": "Voltar depois", "volta": true}]},
		{"tit": "AS PENAS DA FLECHA", "precisa": {"andar": 5, "guardioes": 1}, "txt": "Alguém atirou numa anciã, com flechas iguais às suas. A família da Árvore mais alta diz que foi você. Amyra te entrega a flecha.\n\nA pena foi colada, não amarrada. Trabalho de quem tem pressa.",
			"extra": {"salvou_alvo": "O explorador que você socorreu aparece para testemunhar a seu favor.", "flecha_impune": "Um homem de capa cinza assiste, com as penas da primeira noite na mão."},
			"ops": [{"t": "Mostrar a cola diante de todas", "r": "A família mais alta empalidece. Queriam o trono vazio e um culpado pronto.", "ef": {"marca": "verdade_flecha", "rep": 9, "susp": -6}, "avanca": true},
				{"t": "Guardar o segredo e cobrar depois", "r": "Você fecha a mão sobre a pena. Uma dívida, desta vez, a seu favor.", "ef": {"marca": "chantagem", "pedras": 90, "susp": 5}, "avanca": true}]},
		{"tit": "O BOSQUE ANTIGO", "precisa": {"andar": 8, "guardioes": 2}, "txt": "Sob a raiz mais velha há uma porta que só abre para quem deve. Do outro lado, todos os espíritos que a sua gente prendeu em pactos, em sete gerações, respiram ao mesmo tempo.\n\nNo centro, um trono de galhos.",
			"ops": [{"t": "Rasgar a folha e libertar todos", "fim": "espiritos_livres"}, {"t": "Sentar no trono", "fim": "trono_galhos"}, {"t": "Fechar a porta por hoje", "volta": true}]},
	]},
	"forja": {"nome": "A Última Forja", "raca": "anao", "onde": "home_anao", "passos": [
		{"tit": "A PEÇA", "precisa": {"vitorias": 2}, "txt": "Balgrun espera o salão esvaziar e põe a haste dentada na bigorna.\n\n— Não é arma. Nunca foi. Seu pai começou, você continuou. É uma chave.",
			"extra": {"peca_torta": "A sua, torta, assobia mais alto do que qualquer uma das tentativas dele.", "divida_cerveja": "— E você ainda me deve um barril.", "contrato_lido": "O nome riscado no contrato era de quem queria comprar esta peça."},
			"ops": [{"t": "“Chave de quê?”", "r": "Ele aponta com o queixo, por cima dos telhados, para a Grande Muralha.\n\n— Falta metal de verdade. Do fundo.", "ef": {"atr": {"red": 0.03}, "rep": 4}, "avanca": true}, {"t": "Mudar de assunto", "volta": true}]},
		{"tit": "O CONTRATO", "precisa": {"andar": 5, "guardioes": 1}, "txt": "No fundo falso do cofre de Balgrun há um contrato com o selo da Coroa: os anões construíram a Muralha. E a cláusula final diz de que lado fica a fechadura.\n\nDo lado de dentro.",
			"extra": {"homem_de_palavra": "— Um homem de palavra devia ler isto — diz Balgrun.", "canto_novo": "Lá em cima, o salão ainda canta o seu canto errado."},
			"ops": [{"t": "Copiar o contrato", "r": "Duas cópias. Uma no seu bolso, outra dentro de um barril.\n\nQuem tranca por dentro não está se protegendo de fora.", "ef": {"marca": "contrato_copiado", "susp": 6, "mem": 1}, "avanca": true},
				{"t": "Queimar o contrato", "r": "O papel some na fornalha. Balgrun respira, aliviado. Agora só vocês dois sabem.", "ef": {"marca": "contrato_queimado", "susp": -8}, "avanca": true}]},
		{"tit": "O ÚLTIMO CALOR", "precisa": {"andar": 9}, "txt": "O metal do nono andar não esquenta: canta. O salão inteiro bate junto, e a chave sai da bigorna sem uma rebarba.\n\nNa porta, um emissário da Coroa abre um baú. Está cheio.",
			"ops": [{"t": "Girar a chave na Muralha", "fim": "chave_gira"}, {"t": "Vender a chave à Coroa", "fim": "chave_vendida"}, {"t": "Esperar o metal esfriar", "volta": true}]},
	]},
	"fala": {"nome": "Fala Verdadeira", "raca": "draconico", "onde": "home_draconico", "passos": [
		{"tit": "A PRIMEIRA PALAVRA", "precisa": {"guardioes": 1}, "txt": "— O Guardião falou antes de morrer — diz Szarvek. — Você ouviu. Repita.\n\nVocê ouviu, sim. Uma palavra curta, funda, que ainda vibra nos dentes.",
			"extra": {"fala_errada": "O acólito que você feriu está na primeira fila. Ele veio ouvir a certa.", "fogo_escandalo": "Os velhos cruzam os braços: desta vez, sem fogo."},
			"ops": [{"t": "Dizer: “ABRE.”", "r": "As tochas se inclinam para você.\n\n— Uma — conta o ancião.", "ef": {"atr": {"post": 0.1}, "rep": 5}, "avanca": true}, {"t": "Dizer que não ouviu nada", "volta": true}]},
		{"tit": "O PRIMO", "precisa": {"andar": 5}, "txt": "Vorkhal bloqueia a saída do ninho.\n\n— Você fala como os antigos. Mas não anda como a gente. Quem é você?",
			"extra": {"herdeiro_firme": "Ele já conhece o peso da sua lança.", "protegido_do_primo": "— Eu te protegi. Me deve a verdade."},
			"ops": [{"t": "Responder com a lança", "r": "— Que seja.", "duelo": {"nome": "Vorkhal, o Primo",
				"venceu": {"r": "Ele ajoelha, não por medo.\n\n— Seja quem for — diz —, a linhagem está de pé.", "ef": {"marca": "primo_ajoelha", "rep": 8, "atr": {"dano": 3}}, "avanca": true},
				"perdeu": {"r": "— Fraco — ele diz. Mas não te denuncia. Espera você voltar.", "ef": {}}}},
				{"t": "Contar a verdade", "r": "Ele escuta tudo. Depois ri, sem alegria.\n\n— O último que sonhou com a janela escura também disse isso. Ele era meu avô.", "ef": {"marca": "primo_sabe", "susp": 4, "mem": 1}, "avanca": true}]},
		{"tit": "O NOME", "precisa": {"guardioes": 3, "andar": 9}, "txt": "Três Guardiões, três palavras: ABRE. LEMBRA. VOLTA.\n\nSzarvek fecha os olhos.\n\n— Juntas, são um nome. O nome de quem fez este lugar. Quem disser em voz alta será ouvido.",
			"extra": {"sonho_contado": "— Você já o ouviu — ele completa. — No sonho.", "primo_sabe": "Vorkhal segura o seu ombro."},
			"ops": [{"t": "Dizer o nome", "fim": "nome_dito"}, {"t": "Guardar o nome e reinar no ninho", "fim": "ninho_reina"}, {"t": "Ainda não", "volta": true}]},
	]},
	"semnome": {"nome": "Sem Nome", "raca": "humano", "onde": "home_humano", "passos": [
		{"tit": "UM LUGAR NA CIDADE", "precisa": {"profissao": 1, "vitorias": 1}, "txt": "Dona Rosálba deixa um prato na sua porta. Ela nunca fez isso.\n\n— Agora que você é alguém — ela diz —, chegou outra carta. A mesma letra.\n\n“Bom começo. Suba.”",
			"extra": {"promessa_rosalba": "— E o aluguel está em dia — ela acrescenta, quase sorrindo.", "carta_guardada": "A letra é idêntica à da carta na sua bota.", "carta_queimada": "— Esta você não vai queimar, vai?", "fugiu_janela": "A calha que você quebrou ainda está no chão."},
			"ops": [{"t": "Procurar de onde vem o papel", "r": "Papel do 1º Distrito. Usado em três lugares: o Palácio, a Torre... e o Ministério da Ordem.", "ef": {"marca": "papel_caro", "rep": 4}, "avanca": true}, {"t": "Deixar para depois", "volta": true}]},
		{"tit": "SUBIR DE DISTRITO", "precisa": {"andar": 5, "guardioes": 1}, "txt": "Com o que você ganhou no Labirinto, dá para um quarto com janela no alto da cidade. O novo vizinho usa capa cinza e cumprimenta você pelo nome.\n\nDebaixo da porta dele, você vê: papel caro, letra pequena.",
			"ops": [{"t": "Bater na porta dele", "r": "— Demorou — diz o Inspetor Vaskor, e te serve chá. — Sente. Eu também não sou quem dizem.", "ef": {"marca": "vaskor_revelado", "mem": 1}, "avanca": true},
				{"t": "Seguir o vizinho à noite", "r": "Ele desce ao Bairro Baixo, põe uma máscara de corvo e entra no porão sem nome.\n\nO inspetor que caça espíritos malignos é um deles.", "ef": {"marca": "corvo_visto", "susp": -5}, "avanca": true}]},
		{"tit": "QUEM VOCÊ É", "precisa": {"andar": 8}, "txt": "Vaskor põe duas coisas na mesa: um broche da Ordem e uma máscara branca.\n\n— Eu envelheci fazendo os dois papéis. Alguém tem que continuar. Ou... — ele olha para a sua porta aberta — nenhum dos dois.",
			"ops": [{"t": "Pegar o broche", "fim": "ordem"}, {"t": "Pegar a máscara", "fim": "mascarados"}, {"t": "Sair pela porta aberta", "fim": "sem_nome"}, {"t": "Pedir mais tempo", "volta": true}]},
	]},
	# ---------------------------------------------------------------- comuns
	"mascarados": {"nome": "Os Mascarados", "raca": "", "onde": "masked", "passos": [
		{"tit": "UM APELIDO", "precisa": {"reunioes": 2}, "txt": "A figura de máscara de corvo empurra uma máscara em branco pela mesa.\n\n— Quem volta duas vezes ganha um nome. Não o seu. Nunca o seu.",
			"ops": [{"t": "“Continue.”", "r": "Alguém ri. Todos entenderam a piada: é a palavra que piscava na tela.\n\n— Bem-vindo, Continue.", "ef": {"marca": "apelido", "mem": 1}, "avanca": true}, {"t": "“Ninguém.”", "r": "— Já temos três Ninguém — diz a coruja. — Serve.", "ef": {"marca": "apelido", "susp": -6}, "avanca": true}]},
		{"tit": "A CONTA", "precisa": {"reunioes": 4, "andar": 6}, "txt": "O corvo abre um mapa do Labirinto que ninguém deveria ter.\n\n— No décimo andar há uma saída. Para o nosso mundo. Mas a porta pesa: para cada um que passa, um dono de corpo não volta mais.\n\nNinguém à mesa parece surpreso.",
			"ops": [{"t": "Perguntar se há outro jeito", "r": "— Há quarenta anos procuramos — diz a coruja. — Procure você também.", "ef": {"marca": "outro_jeito", "rep": 3}, "avanca": true}, {"t": "Perguntar quando partem", "r": "— Quando você abrir a porta — diz o corvo.", "ef": {"marca": "aceita_conta", "mem": 1}, "avanca": true}]},
		{"tit": "A PORTA QUE PESA", "precisa": {"andar": 10}, "txt": "Falta um andar. As máscaras estão todas de pé.\n\n— Amanhã — diz o corvo. — Com você, ou sem ninguém.",
			"ops": [{"t": "Abrir a porta para todos", "fim": "mascarados"}, {"t": "Quebrar a porta para sempre", "fim": "porta_quebrada"}, {"t": "Ainda não decidir", "volta": true}]},
	]},
	"ordem": {"nome": "A Ordem", "raca": "", "onde": "ministry", "passos": [
		{"tit": "UM OLHO BOM", "precisa": {"denuncias": 1}, "txt": "O funcionário não pergunta como você sabia. Só empurra um broche pela mesa.\n\n— O Ministério paga bem quem reconhece espíritos malignos.\n\nVocê os reconhece porque é um.",
			"ops": [{"t": "Aceitar o broche", "r": "O broche é frio. Na rua, as pessoas abrem caminho.", "ef": {"marca": "broche", "susp": -25, "rep": 4}, "avanca": true}, {"t": "Recusar", "volta": true}]},
		{"tit": "O PRIMEIRO CASO", "precisa": {"andar": 5}, "txt": "A denúncia é contra uma criança que “fala de luzes dentro de caixas”. Os pais choram no corredor.\n\nO relatório está em branco. Você segura a pena.",
			"ops": [{"t": "Escrever “febre”", "r": "A família vai embora sem entender. No corredor, um caçador mais velho lê o relatório, olha para você... e carimba.", "ef": {"marca": "protegeu", "rep": 8}, "avanca": true}, {"t": "Escrever a verdade", "r": "Levam a criança. Aumentam o seu salário.\n\nNaquela noite você não dorme.", "ef": {"marca": "entregou", "pedras": 150, "rep": -8}, "avanca": true}]},
		{"tit": "INVESTIGADOR-MOR", "precisa": {"andar": 8, "rep": 30}, "txt": "A cadeira do Investigador-mor está vazia. Atrás dela, um armário com todos os nomes já executados.\n\n— É sua — diz Vaskor. — Se conseguir sentar.",
			"extra": {"protegeu": "Entre os papéis há um desenho de criança: você, de capa, sorrindo.", "entregou": "O último nome da lista tem oito anos."},
			"ops": [{"t": "Sentar", "fim": "ordem"}, {"t": "Queimar o armário", "fim": "arquivo_queimado"}, {"t": "Ficar de pé, por enquanto", "volta": true}]},
	]},
	"nobreza": {"nome": "A Nobreza", "raca": "", "onde": "palace", "passos": [
		{"tit": "O CONVITE", "precisa": {"rep": 25}, "txt": "A Princesa Ilse te puxa para trás de uma cortina.\n\n— Me conte do Labirinto. Mas a verdade, não a versão do salão. E eu te conto o que ouço atrás das portas.",
			"ops": [{"t": "Contar a verdade", "r": "Ela não pisca.\n\n— Meu pai recebe carroças de madrugada — diz, em troca. — De fora. De FORA.", "ef": {"marca": "ilse_amiga", "rep": 4}, "avanca": true}, {"t": "Contar vantagem", "r": "Ela suspira.\n\n— Igual aos outros.\n\nMas repete a sua história no jantar, e o salão inteiro passa a te cumprimentar.", "ef": {"marca": "ilse_entediada", "rep": 8}, "avanca": true}]},
		{"tit": "A VERSÃO OFICIAL", "precisa": {"rep": 40, "andar": 6}, "txt": "O Rei Aldemar te recebe sem coroa.\n\n— Você vai descobrir de qualquer jeito, então ouça de mim: a maldição acabou. Se eu disser isso amanhã, à noite não haverá cidade. Só gente correndo para um mundo que ninguém sabe cultivar.\n\nEle parece acreditar.",
			"ops": [{"t": "“O senhor tem medo, só isso.”", "r": "— Todos os dias — ele responde.", "ef": {"marca": "rei_confessou", "susp": 5}, "avanca": true}, {"t": "“Entendo, Majestade.”", "r": "Ele aperta a sua mão com as duas dele. Estão geladas.", "ef": {"marca": "rei_confiou", "pedras": 120}, "avanca": true}]},
		{"tit": "O CONSELHO", "precisa": {"rep": 50, "andar": 9}, "txt": "Há uma cadeira para você no Conselho. O decreto sobre a mesa mantém a Muralha fechada por mais cem anos. Falta uma assinatura.",
			"extra": {"ilse_amiga": "A princesa, no fundo da sala, balança a cabeça: não."},
			"ops": [{"t": "Assinar", "fim": "conselho"}, {"t": "Ler o decreto em voz alta, da sacada", "fim": "sacada"}, {"t": "Pedir para ler com calma", "volta": true}]},
	]},
	"secreta": {"nome": "Páginas Soltas", "raca": "", "onde": "library", "passos": [
		{"tit": "PÁGINAS QUE NÃO SÃO DAQUI", "precisa": {"paginas": 3}, "txt": "Odélia fecha a porta da Biblioteca.\n\n— Isto apareceu entre os livros. Uma página de cada vez. A letra é sempre a mesma. E, veja, a tinta... — ela passa o dedo — não é tinta.\n\nSão pontinhos. Pixels.",
			"ops": [{"t": "Juntar as páginas", "r": "Juntas, formam um bilhete:\n\n“Fiz um lugar para onde ir quando o meu acabasse. Depois não consegui mais fechar a porta. Se alguém ler isto: no fundo há um coração. Ele sou eu.”", "ef": {"marca": "paginas_juntas", "mem": 1}, "avanca": true}, {"t": "Devolver a Odélia", "volta": true}]},
		{"tit": "O AUTOR", "precisa": {"andar": 10, "paginas": 3}, "txt": "A última página está em branco. Quando você a segura contra a vela, aparece um cursor piscando, à espera.\n\nVocê pode escrever.",
			"ops": [{"t": "Escrever: “Pode descansar.”", "fim": "verdadeiro"}, {"t": "Escrever: “Continuar.”", "fim": "continuar"}, {"t": "Não escrever nada ainda", "volta": true}]},
	]},
}

const FINAIS := {
	"labirinto": ["FIM  -  O ÚLTIMO ANDAR", "O Coração para de bater. No silêncio abre-se uma porta que você conhece: a tela de vitória de \"Abismo Eterno\".\n\nVocê zerou o jogo. De novo. Só que desta vez com cicatrizes.\n\nVocê conquistou o Labirinto, {nome}."],
	"verdade": ["FIM  -  A VERDADE", "O portão enferrujado cede. Do outro lado não há névoa, nem maldição, nem morte.\n\nHá um campo aberto, vento e um céu enorme.\n\nAtrás de você, os muros de Velgard continuam guardando uma mentira. À sua frente, um mundo inteiro que ninguém deste jogo tinha visto.\n\nVocê descobriu a verdade e fugiu, {nome}."],
	"tribo_livre": ["FIM  -  SANGUE DO CHEFE", "O portão velho não foi feito para aguentar cinquenta machados cantando no mesmo ritmo.\n\nDo outro lado há grama. As crianças são as primeiras a correr. Hilda se senta no chão, passa a mão na terra e fica ali um bom tempo.\n\n— Chefe {nome} — ela diz, enfim. — Para que lado?"],
	"tribo_reina": ["FIM  -  O MACHADO E O TRONO", "Você fica. O Bairro dos Clãs cresce, e na cidade já não se fala \"os bárbaros\": fala-se o seu nome, em voz baixa.\n\nÀs vezes, à noite, você encosta a mão na Muralha. Ela é quente do lado do sol. Você nunca conta a ninguém, {nome}."],
	"dois_num": ["FIM  -  DOIS NUM SÓ", "De manhã, você acorda rindo de uma piada que não conhecia.\n\nEle gosta de peixe; você, não. Ele lembra do rio; você lembra do cinema. O espírito-fera anda na frente, de rabo erguido, orgulhoso dos seus dois filhotes.\n\nVocês são {nome}. Os dois."],
	"devolve": ["FIM  -  O CAMINHO DE VOLTA", "Você solta as mãos dele devagar, como quem devolve um casaco emprestado.\n\nA última coisa que sente é um focinho frio na testa. A última que ouve é um uivo de três notas.\n\nDesta vez, o nome chamado é o seu."],
	"espiritos_livres": ["FIM  -  A FOLHA RASGADA", "Sete gerações de fogo, água, vento e pedra passam por você como uma manada.\n\nQuando acaba, seu arco é só madeira, e a sua mão está fria. Nenhuma fada fará magia de novo.\n\nUma brasa pequena volta e pousa no seu ombro. Não por dívida. Porque quis."],
	"trono_galhos": ["FIM  -  O TRONO DE GALHOS", "Os galhos se fecham em volta de você como dedos.\n\nO bosque inteiro se curva. Amyra também, por último, com os olhos cheios de água.\n\nA folha da dívida cresce mais uma linha, com a sua letra: {nome}."],
	"chave_gira": ["FIM  -  A ÚLTIMA FORJA", "A fechadura estava ali o tempo todo, atrás de uma pedra que todos os anões sabiam não tocar.\n\nA Muralha não cai: se abre, com um gemido de trezentos anos. O vento entra e apaga a fornalha.\n\nBalgrun acende de novo. — Precisamos de outra porta — diz ele, limpando os olhos. — Uma que abra dos dois lados."],
	"chave_vendida": ["FIM  -  O PREÇO DO METAL", "O emissário conta cada moeda. O salão ganha teto novo, barris novos, um forno que ruge como dragão.\n\nNinguém canta o seu canto. A bigorna em que a chave nasceu nunca mais assobiou.\n\nVocê é o anão mais rico de Velgard, {nome}."],
	"nome_dito": ["FIM  -  A FALA VERDADEIRA", "Você diz o nome.\n\nO Labirinto prende a respiração. Lá embaixo, muito embaixo, alguma coisa que dormia vira a cabeça na sua direção, e as paredes da cidade tremem de leve, como uma imagem mal sintonizada.\n\n— ...quem está aí? — pergunta uma voz cansada, na língua do SEU mundo."],
	"ninho_reina": ["FIM  -  O NOME GUARDADO", "Você engole o nome, e ele queima até o fundo.\n\nO ninho te segue. Vorkhal treina os filhotes. Szarvek morre em paz, certo de que a Fala não se perdeu.\n\nTodas as noites, a palavra bate nos seus dentes, querendo sair."],
	"sem_nome": ["FIM  -  SEM NOME", "Você sai com o casaco, a bolsa e mais nada.\n\nNo Bairro Baixo, Dona Rosálba guarda o seu quarto por um mês. Depois por dois. Na porta, alguém escreveu com letra pequena: “Aqui morou alguém.”\n\nEm outra rua, em outro distrito, perguntam como você se chama. Você sorri, e escolhe."],
	"mascarados": ["FIM  -  A PORTA QUE PESA", "As máscaras passam uma a uma. Você é a última.\n\nA luz do outro lado é azulada, de monitor. São três da manhã. Sua cadeira ainda está quente.\n\nNo canto da tela, a lista de personagens: cada um deles, um rosto que você conheceu, e ao lado, em cinza: OFFLINE."],
	"porta_quebrada": ["FIM  -  NINGUÉM PASSA", "Você quebra a porta. O corvo não grita. Só tira a máscara e se senta no chão.\n\nEle é velho. Tem o rosto de alguém que esperou quarenta anos.\n\nDepois de muito tempo, outra máscara cai. E outra. Pela primeira vez, vocês dizem os próprios nomes."],
	"ordem": ["FIM  -  O CAÇADOR", "A capa cinza serve bem demais.\n\nVocê caça espíritos malignos e é um deles. Alguns você deixa escapar, com um aviso; outros, não. Nenhum colega entende o seu critério.\n\nNo espelho, de manhã, você ensaia o seu nome: {nome}. {nome}. {nome}."],
	"arquivo_queimado": ["FIM  -  CINZAS DA ORDEM", "O fogo pega rápido em papel velho. Quarenta anos de nomes sobem pela chaminé.\n\nSem listas, os caçadores não sabem quem procurar. Uma semana depois, também não sabem por quê.\n\nNa praça, alguém pendura flores na guilhotina. Ela nunca mais desce."],
	"conselho": ["FIM  -  MAIS CEM ANOS", "A pena é leve. O decreto, não.\n\nVocê janta fruta fresca todas as noites. Quando perguntam de onde vem, responde o que o Rei respondia.\n\nPela janela, a cidade acende as lamparinas, segura, pequena, inteira."],
	"sacada": ["FIM  -  A SACADA", "Sua voz falha na primeira linha. Na segunda, a praça já se calou.\n\nNinguém corre. É a Princesa Ilse quem desce primeiro, a pé, e atravessa a multidão até o portão. Ela olha para trás, para você.\n\nE a cidade inteira começa a andar."],
	"verdadeiro": ["FIM VERDADEIRO  -  O AUTOR", "“Pode descansar.”\n\nO cursor para de piscar.\n\nO Coração do Labirinto bate mais uma vez, devagar, e a escuridão de todos os andares clareia como manhã. Os monstros se deitam. As portas ficam abertas.\n\nNa última página, a tinta aparece sozinha: “Obrigado por jogar até o fim, {nome}.”"],
	"continuar": ["FIM  -  CONTINUAR", "O cursor pisca. Uma vez. Duas.\n\nA vela se apaga, e quando você abre os olhos está deitado, sem saber o próprio nome.\n\nAlguém se aproxima. Você sorri: desta vez, você sabe o que perguntar."],
}

const PAGINAS := {
	"tribo_livre": "“...os que correm na grama eu nunca escrevi...”", "tribo_reina": "“...todo chefe encosta a mão na parede...”", "dois_num": "“...eu não previ que coubessem dois...”", "devolve": "“...um deles devolveu. Chorei...”",
	"espiritos_livres": "“...a folha rasgou e o fogo voltou sozinho...”", "trono_galhos": "“...o trono sempre acha alguém...”", "chave_gira": "“...deixei a fechadura do lado de dentro, por medo...”", "chave_vendida": "“...venderam a chave. Tudo bem. Há outras...”",
	"nome_dito": "“...disseram o meu nome...”", "ninho_reina": "“...ele sabe o meu nome e não diz...”", "sem_nome": "“...o que escolheu o próprio nome...”", "mascarados": "“...levam a conta, mas não olham o preço...”",
	"porta_quebrada": "“...quarenta anos, e enfim tiraram as máscaras...”", "ordem": "“...um caçador que ensaia no espelho...”", "arquivo_queimado": "“...as listas eu escrevi. Que bom que queimaram...”", "conselho": "“...cem anos passam num salvamento...”",
	"sacada": "“...ela andou primeiro. Isso não estava no roteiro...”", "labirinto": "“...chegaram ao fundo e bateram em mim...”", "verdade": "“...lá fora eu só desenhei grama e vento...”", "sonho": "“...um deles me viu dormindo...”",
}

const NOME_FINAL := {"home_barbaro": "Falar com a tribo", "home_fera": "Ouvir o espírito-fera", "home_fada": "Ouvir os espíritos do bosque", "home_anao": "Falar a sós com Balgrun", "home_draconico": "Procurar o Ancião Szarvek", "home_humano": "Falar com Dona Rosálba",
	"masked": "Sentar-se com o corvo", "ministry": "Falar com o Inspetor Vaskor", "palace": "Atender ao chamado da corte", "library": "Perguntar a Odélia sobre as páginas"}

var main: Node
var cena := ""                 # cena de despertar desta partida
var marcas := {}
var passo := {}                # rota -> passo atual
var cont := {"reunioes": 0, "denuncias": 0, "guardioes": 0}
var sem_profissao_ate := 0.0   # relógio do jogo


func salvar() -> Dictionary:
	return {"cena": cena, "marcas": marcas, "passo": passo, "cont": cont, "sem_prof": sem_profissao_ate}


func carregar(d: Dictionary) -> void:
	cena = d.get("cena", "")
	marcas = d.get("marcas", {})
	passo = d.get("passo", {})
	for k in passo:            # o arquivo devolve todo número com vírgula
		passo[k] = int(passo[k])
	for k in cont:
		cont[k] = int(d.get("cont", {}).get(k, 0))
	sem_profissao_ate = float(d.get("sem_prof", 0.0))


# ---------------------------------------------------------------- despertar

## Sorteia uma cena da raça, sem repetir a da última partida com ela.
func sortear(raca: String) -> Dictionary:
	var l: Array = CENAS[raca]
	var ultima: String = main.saber.dados["cenas"].get(raca, "")
	var livres := l.filter(func(x): return x["id"] != ultima)
	var e: Dictionary = livres[main.rng.randi() % livres.size()]
	return e


func abrir_cena(forcar := "") -> void:
	var raca: String = main.player.base_race()
	var e := sortear(raca)
	for x in CENAS[raca]:
		if x["id"] == forcar:
			e = x
	cena = e["id"]
	main.saber.dados["cenas"][raca] = cena
	main.saber.guardar()
	var ops := []
	for o in e["ops"]:
		ops.append([o["t"], _escolher.bind(o, main._intro_page2, "")])
	main.open_menu(e["tit"], e["txt"], ops)


# ---------------------------------------------------------------- efeitos

func aplicar(ef: Dictionary) -> void:
	var p = main.player
	for k in ef:
		match String(k):
			"susp":
				main.add_suspicion(float(ef[k]), "")
			"rep":
				main.story.add_reputation(int(ef[k]))
			"pedras":
				p.stones = maxi(0, p.stones + int(ef[k]))
			"mem":
				main.memory_bonus += int(ef[k])
			"marca":
				marcas[ef[k]] = true
				if ef[k] == "sonho_contado":
					main.saber.nova_pagina("sonho")
			"fecha":
				sem_profissao_ate = main.clock + float(ef[k]) * main.W.DAY_MIN
			"atr":
				p._somar(p.camp_bonus, ef[k])
				p.recalc()


## O que mudou, em palavras, para o jogador não ficar no escuro sobre o corpo.
func resumo(ef: Dictionary) -> String:
	var l := []
	if ef.has("atr"):
		l.append("No corpo: " + main.texto_atributos(ef["atr"]))
	if int(ef.get("pedras", 0)) != 0:
		l.append("%+d pedras mágicas" % int(ef["pedras"]))
	if int(ef.get("mem", 0)) > 0:
		l.append("+1 uso de Memória no próximo andar")
	if ef.has("fecha"):
		l.append("nenhum mestre te aceita por %d dias" % int(ef["fecha"]))
	return "" if l.is_empty() else "\n\n(" + "  ·  ".join(l) + ")"


func _escolher(o: Dictionary, depois: Callable, rota: String) -> void:
	if o.get("volta", false):
		main.close_menu()
		return
	if o.has("fim"):
		main.story.ending(o["fim"])
		return
	if o.has("custa"):
		main.player.stones -= int(o["custa"])
	if o.has("duelo"):
		var d: Dictionary = o["duelo"]
		main.open_menu(String(d["nome"]).to_upper(), "%s\n\n(Duelo: ninguém morre. Se sua vida acabar, você perde.)" % o["r"],
			[["Lutar", main.comecar_duelo.bind(d["nome"], _fim_duelo.bind(d["venceu"], depois, rota), _fim_duelo.bind(d["perdeu"], depois, rota))]])
		return
	_resolver(o, depois, rota)


func _fim_duelo(r: Dictionary, depois: Callable, rota: String) -> void:
	_resolver(r, depois, rota)


func _resolver(o: Dictionary, depois: Callable, rota: String) -> void:
	var ef: Dictionary = o.get("ef", {})
	aplicar(ef)
	if rota != "" and o.get("avanca", false):
		passo[rota] = int(passo.get(rota, 0)) + 1
		main.note("%s: %s" % [ROTAS[rota]["nome"], String(o["r"]).split("\n")[0]])
	main.open_menu("O QUE ACONTECEU", String(o["r"]) + resumo(ef), [["Continuar", depois]])
	if rota != "":
		main.salvar()


# ---------------------------------------------------------------- rotas

func _aberta(id: String) -> bool:
	var r: Dictionary = ROTAS[id]
	return (r["raca"] == "" or r["raca"] == main.player.base_race()) and int(passo.get(id, 0)) < r["passos"].size()


## O que falta para o passo, em palavras. "" quando já dá.
func falta(prec: Dictionary) -> String:
	for k in prec:
		var n := int(prec[k])
		match String(k):
			"vitorias":
				if main.ficha.vitorias.size() < n:
					return "vencer %d monstro%s diferente%s" % [n, "s" if n > 1 else "", "s" if n > 1 else ""]
			"andar":
				if main.floor_num < n:
					return "chegar ao andar %d" % n
			"guardioes":
				if int(cont["guardioes"]) < n:
					return "derrubar %d Guardi%s" % [n, "ões" if n > 1 else "ão"]
			"rep":
				if main.story.reputation < n:
					return "ser mais conhecido na cidade"
			"profissao":
				if main.player.race == "humano":
					return "ter uma profissão"
			"reunioes":
				if int(cont["reunioes"]) < n:
					return "voltar outras vezes a este porão"
			"denuncias":
				if int(cont["denuncias"]) < n:
					return "ter algo a declarar ao Ministério"
			"paginas":
				if main.saber.dados["paginas"].size() < n:
					return "encontrar mais páginas, em outras vidas"
	return ""


## Entradas de rota para o menu de um lugar da cidade.
func opcoes(onde: String) -> Array:
	var out := []
	for id in ROTAS:
		var r: Dictionary = ROTAS[id]
		if r["onde"] != onde or not _aberta(id):
			continue
		var p: Dictionary = r["passos"][int(passo.get(id, 0))]
		var f := falta(p["precisa"])
		if f != "" and int(passo.get(id, 0)) == 0 and r["raca"] == "":
			continue          # rotas comuns só aparecem quando começam
		out.append([NOME_FINAL[onde] + ("" if f == "" else "  (falta %s)" % f), abrir_passo.bind(id), f == ""])
	return out


func abrir_passo(id: String) -> void:
	var p: Dictionary = ROTAS[id]["passos"][int(passo.get(id, 0))]
	var txt: String = p["txt"]
	for m in p.get("extra", {}):
		if marcas.has(m):
			txt += "\n\n" + String(p["extra"][m])
	var ops := []
	for o in p["ops"]:
		ops.append([o["t"], _escolher.bind(o, main.close_menu, id), not o.has("custa") or main.player.stones >= int(o["custa"])])
	main.open_menu(p["tit"], txt, ops)


func texto_rota() -> String:
	for id in ROTAS:
		if ROTAS[id]["raca"] == main.player.base_race():
			var n := int(passo.get(id, 0))
			if n == 0:
				return ""
			if n >= ROTAS[id]["passos"].size():
				return "%s: completo" % ROTAS[id]["nome"]
			var f := falta(ROTAS[id]["passos"][n]["precisa"])
			return "%s: %s" % [ROTAS[id]["nome"], "seu povo te espera" if f == "" else "falta " + f]
	return ""

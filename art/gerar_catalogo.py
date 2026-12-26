"""Gera dados/monstros.json a partir da tabela abaixo (uma ficha por monstro).

Uso:  python art/gerar_catalogo.py
Cada linha: num | id | nome | andar | marcas | regra | ataques | partes (* = fraqueza) | corpo |
            passiva | ativas (rubra ; azul ; verde) | atributos | sistema | dica | rastro
"""
import json, os, re

BLOCOS = {
    # preparo, ativo, recuperação, dano, forma, distância mín./máx., peso
    "GOL": (0.55, 0.20, 0.70, 20, {"t": "cone", "raio": 115, "graus": 75}, 0, 135, 3),
    "VAR": (0.80, 0.25, 0.90, 25, {"t": "cone", "raio": 135, "graus": 180}, 0, 150, 2),
    "INV": (1.00, 0.70, 1.30, 35, {"t": "investida", "comp": 420, "larg": 70}, 150, 620, 3),
    "SAL": (0.90, 0.15, 1.00, 30, {"t": "salto", "raio": 105}, 90, 460, 2),
    "PRO": (0.65, 0.10, 0.70, 15, {"t": "proj", "n": 3, "leque": 36, "vel": 330}, 160, 650, 3),
    "ZON": (0.80, 0.20, 0.80, 8, {"t": "zona", "raio": 80, "dur": 4.0}, 60, 480, 2),
    "AGA": (0.85, 0.20, 1.20, 35, {"t": "cone", "raio": 120, "graus": 45}, 0, 140, 1),
    "ANE": (1.40, 0.30, 1.80, 50, {"t": "anel", "ri": 95, "re": 270}, 0, 420, 1),
    "CRI": (1.20, 0.10, 0.90, 24, {"t": "minas", "n": 3, "raio": 75, "atraso": 1.6}, 0, 600, 1),
    "CUR": (0.60, 2.00, 0.80, 0, {"t": "cura", "frac": 0.08}, 180, 900, 1),
    "OCU": (0.80, 1.60, 0.80, 26, {"t": "oculto", "raio": 100}, 0, 700, 1),
    "ROU": (0.90, 0.20, 1.00, 10, {"t": "cone", "raio": 125, "graus": 60, "rouba": True}, 0, 145, 1),
    "CEN": (1.20, 0.30, 0.90, 24, {"t": "chuva", "n": 6, "raio": 65}, 0, 700, 2),
}

TABELA = r"""
1|touro_cinza|Touro de Cinza|1|brasa,pedra|armadura:v=0.7,dur=8|GOL Chifrada(d=25,p=0.6,r=0.8);INV Investida(d=40);GOL Coice(p=0.5,r=0.6,tras=1);SAL Pisão(d=30);ZON Sopro de Cinzas(f=2);ANE Estouro(d=55,f=3,p=1.4,r=2.0)|Chifre/Costas/Pata*|quad 6f6660 e0702a 1.15 chifres,brasas|Pele de Cinza=parado_escudo:s=1,v=25,cd=10|Arremetida=avanco:dist=220,dano=30,post=50;Carapaça=reduz:v=0.6,s=3;Pisão=circ:raio=130,dano=20,empurra=300|vida=25,dano=3,vel=-0.05|carga:ev=parado,n=6,ef=escudo,v=20|A pele dele é uma armadura. Faça-o bater num pilar ou pisar na água.|cinza morna e marcas de casco
2|roi_pedra|Rói-Pedra|1|pedra|devora:n=4,v=0.05|GOL Mordida;SAL Bote de Barriga;PRO Cuspe de Cascalho;CEN Desabar o Teto(f=2)|Mandíbula/Dorso/Barriga*|quad 7c7468 d8b25a 1.0 casco,cristais|Ventre Sem Fundo=stat:post=0.05|Mordida=golpe:raio=110,graus=80,dano=38,post=30;Cuspe de Cascalho=proj:n=5,leque=40,dano=10;Cavar=salto:dist=200|vida=15,folego=10,vel=-0.03|alimentar:max=10,custo=20,ganho=4,residuo=0.25|Ele come os montes de pedra e cresce. Quebre os montes antes dele.|paredes mastigadas
3|sineira|Sineira|1|som|som:raio=230|VAR Badalada;SAL Queda do Sino;ANE Dobre de Finados(d=45);GOL Tranco(f=2)|Sino*/Véu/Pés|bipe 8d8798 c9a14a 1.05 sino,capuz|Ouvido Fino=stat:visao=0.25|Badalada=circ:raio=150,dano=26,post=35;Silêncio=para:s=2.5;Chamariz=oculto:s=2.5|folego=10,vida=-5|carga:ev=esquiva,n=3,ef=dano,v=0.4|É cega. Andar devagar a engana; correr e atacar a atraem.|um sino distante
4|javali_espinhos|Javali de Espinhos|1|sangue|espinhos:v=0.35|INV Arrancada;GOL Presada;ANE Eriçar(d=40);GOL Cabeçada(f=2,p=0.5)|Presas/Lombo/Flanco*|quad 5c4433 c8bfa6 1.0 espinhos,presas|Couro Farpado=devolve:v=0.15|Rolar=avanco:dist=200,dano=28,post=30;Eriçar=reduz:v=0.4,s=4;Saltar=salto:dist=210|vida=20,vel=-0.04|contador:ev=golpe_sofrido,cada=10,stat=devolve,v=0.01,max=10|Bater de frente fere você. Vá pelo flanco.|espinhos cravados no chão
5|ra_tambor|Rã de Tambor|1|som|papo:v=2.0,fora=0.65|SAL Pulo Surdo;PRO Cusparada;ANE Coaxo(d=38);GOL Linguada(raio=170,graus=30)|Língua/Papo*/Pernas|quad 4f7a4a d8c98a 0.95 papo|Fôlego Elástico=stat:esq=-8|Linguada=puxa:raio=300,dano=18;Coaxo=circ:raio=140,dano=12,post=60;Pulo Longo=salto:dist=260|folego=15,dano=-2|ritmo:ev=esquiva,v=0.08,max=3|Bata quando o papo estiver cheio, logo depois do ataque.|batidas em compasso
6|gralha_talheres|Gralha dos Talheres|1|breu|ladrao:n=1|PRO Garfos;SAL Rasante;ROU Surrupiar;GOL Bicada(p=0.5)|Bico/Asas*/Garras|ave 2d2f3d cfd2da 0.95 talheres|Olho Ladrão=stat:pedras=0.15|Bicada Dupla=golpe:raio=100,graus=60,dano=34,post=15;Espelhinho=para:s=2;Surrupiar=salto:dist=180|crit=0.05,vida=-10|contador:ev=pedras,cada=100,stat=dano,v=1,max=8|Ela leva o que rouba para o ninho. Quebre o ninho para recuperar tudo.|colheres penduradas
7|lesma_ferrugem|Lesma de Ferrugem|1|pedra|rastro:st=ferrugem|ZON Poça Ácida;GOL Chicotada;PRO Jato Ácido;CUR Recolher|Olhos*/Casco/Pé|verme 7a5a3a b5542a 1.0 casco,antenas|Ferrugem=corroi:v=0.03,max=5|Jato Ácido=proj:n=1,dano=30,st=veneno;Recolher no Casco=reduz:v=0.7,s=2;Deslizar no Muco=salto:dist=190|red=0.04,vel=-0.05|desgaste:usos=20,stat=dano,v=4|O rastro enferruja sua arma. A água limpa.|um rastro alaranjado
8|fiandeira_breu|Fiandeira de Breu|2|breu|luz:v=0.8|GOL Ferroada(st=veneno);SAL Queda do Fio;ZON Teia(st=lento);CEN Apagar Tochas(apaga=1)|Ferrão/Abdômen*/Patas|inseto 2a2433 8a4fc0 1.1 patas8,ferrao|Olhos da Noite=stat:visao=0.5|Ferrão=golpe:raio=110,graus=50,dano=24,st=veneno;Teia=zona:raio=100,dps=3,s=5,st=lento;Balanço no Fio=salto:dist=260|crit=0.05,vida=-8|vinculo:marca=breu,stat=dano_pct,v=0.08|Só se machuca perto da luz. Bata nas tochas apagadas para acendê-las.|fios grudados nas tochas
9|carcaca_andarilha|Carcaça Andarilha|2|sangue|remonta:vezes=2,frac=0.35|GOL Costelada;VAR Braçada;CUR Juntar Ossos;PRO Chuva de Falanges(f=2)|Crânio/Costelas*/Bacia|bipe cfc7ac 6b2f2f 1.1 osso|Teimosia=teimosia:|Costelada=golpe:raio=120,graus=100,dano=32,post=25;Muralha de Ossos=escudo:v=35,s=6;Desmontar=salto:dist=220|vida=20,folego=-10|desgaste:usos=1,stat=vida,v=10|Quando cair, quebre o núcleo exposto antes que ela se monte.|ossos arrumados em fila
10|enguia_poca|Enguia de Poça|2|som|eletrica:n=3|INV Relâmpago Rasteiro;ZON Descarga;PRO Faíscas;GOL Chicote de Cauda|Cabeça*/Dorso/Cauda|verme 2f5a6a 7fe0ff 1.0 raios|Condutor=stat:dano_pct=0.06|Choque=circ:raio=130,dano=28,post=30;Criar Poça=zona:raio=95,dps=7,s=5;Deslize=salto:dist=230|folego=12,vida=-5|carga:ev=acerto,n=5,ef=area,v=22|A água vira armadilha quando ela brilha.|poças que estalam
11|vigia_cera|Vigia de Cera|2|brasa|formas:s=9|GOL Punho Mole;VAR Braço Derretido;PRO Pingos Ferventes(st=queima);SAL Desabar|Olho*/Tronco/Base|bipe e0cfa0 e07a30 1.1 pavio|Moldável=stat:vida=5,folego=5,dano=1|Pingo Fervente=proj:n=3,leque=25,dano=12,st=queima;Casca=escudo:v=30,s=5;Escorrer=salto:dist=190|vida=10,dano=2,red=-0.03|escolha:a=vida+15,b=dano+4,c=folego+15|Mole resiste a golpe leve; duro resiste a golpe pesado. Olhe a cor.|pegadas de cera
12|toupeira_sapadora|Toupeira Sapadora|2|pedra|some:s=9|OCU Mergulho;SAL Erupção;CEN Desmoronar;GOL Garras|Garras/Focinho*/Cauda|quad 4a3a30 d98a8a 1.0 garras|Faro de Fenda=stat:visao=0.15,post=0.05|Erupção=circ:raio=140,dano=34,post=30;Trincheira=reduz:v=0.5,s=3;Túnel Curto=salto:dist=250|post=0.10,vel=-0.03|contador:ev=armadilha,cada=5,stat=dano,v=2,max=5|A terra treme onde ela vai sair. Ande em arco.|montes de terra fresca
13|gato_sombras|Gato de Duas Sombras|2|breu|sombras:n=2|SAL Bote;GOL Patada(p=0.45);OCU Dissolver;GOL Mordida na Nuca(f=2)|Presas/Sombra*/Patas|quad 1d1b26 b04fe0 0.9 orelhas,cauda|Passo Macio=costas:v=0.4|Bote=avanco:dist=240,dano=28,post=20;Sombra Falsa=oculto:s=3;Salto Lateral=salto:dist=200|vel=0.06,vida=-15|vinculo:marca=breu,stat=esq,v=-5|Só um deles é real. O falso não faz poeira quando anda.|duas sombras e um miado
14|jardineiro|Jardineiro de Espinheiros|2|sangue|objetos_cura:obj=sebe,n=4,v=0.004|CEN Plantar Espinhos(st=sangra);VAR Poda;CUR Regar;GOL Tesourada|Tesoura/Regador*/Chapéu|bipe 3f5a34 b03a3a 1.05 chapeu,tesoura|Enxerto=cura_parte:v=8|Poda=golpe:raio=130,graus=140,dano=30,st=sangra;Cerca Viva=zona:raio=100,dps=6,s=5,st=sangra;Raiz=puxa:raio=280,dano=14|vida=15,dano=-1|estacoes:s=12,a=regen+1,b=dano_pct+0.1|As sebes o curam. Corte-as primeiro.|galhos podados
15|colecionador|Colecionador|3|breu|ladrao:n=2|ROU Mão Leve;PRO Arremessar Tralha;AGA Abraço do Saco;VAR Rodar o Saco(f=2)|Braço*/Saco/Pernas|bipe 5a4a3a c9a94a 1.15 saco|Mãos Leves=stat:atk_vel=0.10|Arremesso=proj:n=1,dano=40;Desarme=circ:raio=110,dano=10,post=55;Gancho=puxa:raio=320,dano=16|dano=3,red=-0.03|contador:ev=especie,cada=1,stat=vida,v=2,max=20|O que ele rouba fica nos baús. Quebre-os.|bolsos vazios pelo chão
16|cao_corrente|Cão da Corrente Longa|3|pedra|corrente:raio=360|INV Disparo;VAR Corrente em Arco(raio=190);AGA Abocanhar;GOL Latido de Ferro|Focinho/Coleira*/Elo|quad 3c3a40 9aa0aa 1.1 corrente,orelhas|Ancorado=stat:red=0.03,post=0.05|Laçada=golpe:raio=190,graus=90,dano=28,post=25;Elos no Braço=reduz:v=0.5,s=3;Puxar-se=salto:dist=270|red=0.06,vel=-0.06|carga:ev=parado,n=3,ef=postura,v=30|Fora do alcance da corrente ele não chega. Atraia-o para enrolar no pilar.|arranhões em círculo
17|apicultor_cinzas|Apicultor de Cinzas|3|brasa|escudo_vivo:v=90,s=14|PRO Ferrões;ZON Fumaça;CRI Soltar Colmeias;VAR Fumegador(st=queima)|Máscara*/Colmeia/Fumegador|bipe a08a50 e0b030 1.05 mascara,colmeia|Ferroada=crit_marca:|Enxame=proj:n=6,leque=60,dano=8;Fumaça=oculto:s=3;Mel=cura:v=20|vida=10,crit=0.03,folego=-8|carga:ev=critico,n=3,ef=cura,v=12|O enxame é a armadura dele. Golpe pesado o espalha.|zumbido e fumaça doce
18|garca_vidro|Garça de Vidro|3|som|refletor:v=1|GOL Estocada(raio=165,graus=25,p=0.6);INV Voo Rasante;ANE Canto que Trinca;PRO Penas de Vidro|Bico/Asa*/Pernas|ave a8d8e0 ffffff 1.1 vidro|Fio de Cristal=crit_esquiva:v=0.3|Estocada=golpe:raio=170,graus=25,dano=42;Leque=reduz:v=0.6,s=2.5;Voo Rasante=avanco:dist=280,dano=22|crit=0.08,vida=-20|aposta:dano=0.15,sofre=0.15|Projéteis voltam. Espere ela pousar e bata de lado.|cacos que tocam sozinhos
19|duelista_descalco|Duelista Descalço|3|sangue|repete:max=2|GOL Corte;VAR Meia-Lua;INV Passo Longo;GOL Finta(p=0.75,d=30)|Lâmina/Guarda/Calcanhar*|bipe 8a5a4a d0d4dc 0.95 espada,faixa|Contratempo=apos_esquiva:v=0.25|Riposta=golpe:raio=130,graus=50,dano=44,post=25;Aparar=reduz:v=0.9,s=1;Finta=salto:dist=160|dano=4,vida=-12|ritmo:ev=esquiva_perfeita,v=0.05,max=3|Repetiu o mesmo golpe, ele apara. Varie leve e pesado.|pegadas de pés descalços
20|mae_cogumelo|Mãe-Cogumelo|3|sangue|objetos_cura:obj=canteiro,n=5,v=0.005|ZON Nuvem de Esporos(st=veneno);CRI Brotar;ANE Sacudir o Chapéu;VAR Raiz Rasteira;CUR Micélio(f=2)|Chapéu/Saia*/Raízes|cogumelo c05a4a e8d8b0 1.5 pintas|Micélio=parado_regen:s=2,v=1|Esporo Ácido=proj:n=3,leque=30,dano=14,st=veneno;Nuvem=zona:raio=130,dps=7,s=5,st=veneno;Brotar Apoio=cura:v=22|vida=40,dano=4,vel=-0.06|contador:ev=andar,cada=1,stat=vida,v=3,max=10|Os canteiros a curam. Destrua todos.|esporos dançando no ar|G
21|cervo_relicario|Cervo Relicário|3|pedra,som|objetos_armadura:obj=vela,n=4,v=0.8,s=22|INV Carga Sagrada;VAR Galhada;ANE Badalo;CEN Queda de Cera(st=queima)|Galhada*/Relicário/Cascos|quad b8a888 f0d070 1.5 galhada,velas|Vigília=stat:dano_pct=0.08|Galhada=golpe:raio=150,graus=120,dano=36,post=40;Redoma=escudo:v=45,s=6;Salto Santo=salto:dist=280|vida=35,folego=20,dano=-3|escolha:a=vida+20,b=dano+5,c=folego+20|Enquanto houver vela acesa, ele quase não se fere.|cera fresca no chão|G
22|ferreiro_oco|Ferreiro Oco|4|brasa|objetos_armadura:obj=bigorna,n=1,v=0.5,s=16|GOL Martelada(d=26);VAR Tenaz em Brasa(st=queima);PRO Pregos Quentes;CEN Fagulhas|Martelo/Avental*/Bigorna|bipe 4a4648 ff7a2a 1.2 martelo,brasas|Têmpera=stat:dano_pct=0.06|Martelada=golpe:raio=120,graus=70,dano=44,post=45;Bigorna-Escudo=reduz:v=0.6,s=3;Arremessar Martelo=proj:n=1,dano=36,post=30|dano=3,post=0.10,vel=-0.04|carga:ev=acerto,n=8,ef=dano,v=0.5|Quebre a bigorna: sem ela, as armas dele esfriam.|marteladas sem ferreiro
23|gemeos_balanca|Gêmeos da Balança|4|pedra|formas:s=7|GOL Prato Rubro;SAL Prato Azul;AGA Pesar a Alma;VAR Desequilíbrio(f=2)|Prato Rubro/Prato Azul/Fiel*|bipe b04a40 4a70b0 1.1 balanca|Contrapeso=vida_baixa:v=0.15,lim=0.5|Puxão=puxa:raio=300,dano=20;Troca de Dano=escudo:v=32,s=5;Trocar de Lugar=salto:dist=300|vida=15,folego=10,crit=-0.03|estacoes:s=10,a=dano_pct+0.12,b=red+0.1|Rubro teme golpe pesado; azul teme golpe leve.|dois passos iguais
24|escriba_sem_rosto|Escriba Sem Rosto|4|breu|sela:s=12|PRO Pena Afiada;ZON Tinta(st=lento);CEN Linhas Proibidas;GOL Riscar|Pena*/Tinteiro/Pergaminho|flutua 3a3644 e8e0c8 1.05 pena,capuz|Caligrafia=ativa_alterna:v=0.2|Risco=golpe:raio=180,graus=30,dano=32;Selo=para:s=2.5;Página=salto:dist=240|folego=15,dano=-2|ritmo:ev=ativa,v=0.10,max=3|Ele proíbe uma habilidade por vez. Alterne.|páginas com o seu nome
25|sanguessuga_coroada|Sanguessuga Coroada|4|sangue|suga:v=2.0|INV Bote;AGA Sugar(st=sangra);ZON Poça de Sangue(st=sangra);GOL Cuspir|Coroa/Corpo*/Ventosa|verme 6a1f2a e0c050 1.25 coroa|Sede=stat:roubo=0.03|Dreno=golpe:raio=110,graus=80,dano=28,roubo=0.5;Coágulo=escudo:v=30,s=6;Bote=avanco:dist=230,dano=26|vida=20,folego=-10|carga:ev=critico,n=2,ef=escudo,v=20|Tudo que ela tira de você vira vida dela. Não se deixe tocar.|gotas que sobem a parede
26|harpa_enforcada|Harpa Enforcada|4|som|compasso:s=1.6|VAR Corda Grave;PRO Notas Cortantes;ANE Acorde;GOL Corda Aguda(p=0.5)|Cordas*/Moldura/Forca|flutua 6a4a30 e8d8a0 1.2 harpa|Compasso=stat:esq=-6|Corda Cortante=golpe:raio=190,graus=40,dano=30;Nota-Barreira=escudo:v=28,s=5;Puxar-se=salto:dist=280|folego=10,rec=-0.05,vida=-10|ritmo:ev=esquiva,v=0.07,max=4|Ela sempre ataca no compasso. Conte.|uma corda que ainda vibra
27|titereiro_ossos|Titereiro de Ossos|4|breu|sombras:n=2|GOL Marionete;CRI Bonecos de Pavio;OCU Trocar de Boneco;PRO Agulhas|Cruzeta*/Boneco/Fios|flutua 4a3a4a d8d0b8 1.1 fios,mascara|Fio Solto=atordoa_parte:s=1|Marionete=proj:n=2,leque=20,dano=20;Fios que Seguram=escudo:v=25,s=4;Puxar Fio=puxa:raio=300,dano=16|post=0.15,vida=-15|desgaste:usos=3,stat=red,v=0.06|O corpo que você vê pode ser um boneco. Siga os fios.|bonecos sentados
28|porteira_fechaduras|Porteira das Mil Fechaduras|4|pedra|sela:s=10|ROU Confiscar;GOL Molho de Chaves;CEN Portas Batendo;VAR Trinco|Molho/Fechadura*/Dobradiça|bipe 6a5a40 c0a050 1.15 chaves|Gazua=anti:st=sela|Trancar=para:s=3;Porta-Escudo=reduz:v=0.7,s=2.5;Passagem=salto:dist=280|red=0.05,dano=-2|escolha:a=dano_pct+0.12,b=red+0.08,c=folego+15|Ela tranca suas habilidades. Bata na fechadura.|chaves que não servem
29|fornalha_ambulante|Fornalha Ambulante|5|brasa|calor:s=22|GOL Grelha(st=queima);ZON Vazar Brasa(st=queima);ANE Válvula;INV Rolar|Chaminé/Grelha*/Roda|bipe 4a3a38 ff6020 1.35 chamine,brasas|Calor Guardado=apos_dano:v=0.3|Jorro=golpe:raio=170,graus=50,dano=34,st=queima;Vapor=oculto:s=2.5;Propulsão=avanco:dist=260,dano=24|vida=25,red=0.04,vel=-0.07|carga:ev=golpe_sofrido,n=4,ef=area,v=30|Vai explodir se esquentar demais. A água a resfria.|chão quente
30|coveiro_paciente|Coveiro Paciente|5|breu,pedra|eco:s=2.2|VAR Pá;AGA Enterrar;CEN Covas Abertas;GOL Lampião|Pá/Lampião*/Costas|bipe 3a4038 d8b860 1.2 pa,lampiao,chapeu|Luto=especie:v=0.5,max=12|Pá=golpe:raio=140,graus=120,dano=34,post=30;Cova=zona:raio=100,dps=5,s=5,st=lento;Sair da Terra=salto:dist=250|vida=20,vel=-0.04|contador:ev=especie,cada=1,stat=dano,v=1,max=12|Onde ele bateu, a terra se abre de novo.|uma cova com a sua altura
31|matilha_de_um|Matilha de Um|5|sangue|sombras:n=3|SAL Bote Triplo;GOL Mordida(st=sangra,p=0.45);CRI Chamar os Outros;INV Caçada|Focinho/Marca Alfa*/Cauda|quad 55525a c03030 1.05 orelhas,cauda|Faro=stat:visao=0.2,crit=0.03|Presas=golpe:raio=110,graus=80,dano=30,st=sangra;Uivo=circ:raio=200,dano=8,st=medo;Sombra-Isca=oculto:s=2.5|vel=0.05,dano=2,vida=-18|vinculo:marca=sangue,stat=dano_pct,v=0.15|O alfa tem a marca vermelha no peito. O resto é sombra.|uivos do mesmo lobo
32|bispo_fuligem|Bispo de Fuligem|5|brasa,breu|some:s=11|VAR Turíbulo(st=queima);ZON Fumaça Negra;OCU Desvanecer;PRO Brasas Bentas|Mitra/Turíbulo*/Manto|flutua 2c2a2e e08040 1.25 mitra,turibulo|Pulmão de Cinza=anti:st=veneno|Turíbulo=circ:raio=150,dano=30,st=queima;Manto de Fumaça=oculto:s=3;Passo na Fuligem=salto:dist=240|folego=20,vida=-10|estacoes:s=9,a=dano_pct+0.1,b=vel+0.08|A brasa do turíbulo aparece através da fumaça.|incenso queimado
33|alquimista_fervido|Alquimista Fervido|5|brasa|formas:s=8|PRO Frascos(st=veneno);ZON Derramar(st=queima);SAL Explosão Calculada;GOL Bengala|Alambique*/Máscara/Cinto|bipe 5a7a50 e050a0 1.05 mascara,frascos|Mistura=status:st=queima,ch=0.2|Frasco=zona:raio=90,dps=9,s=4,st=queima;Antídoto=limpa:v=10;Fumaça=oculto:s=2.5|folego=10,vida=5,dano=-2|escolha:a=dano_pct+0.08,b=crit+0.06,c=vida+18|A cor do líquido diz qual golpe funciona.|cheiro de ovo e ferro
34|soprador_vidro|Soprador de Vidro|5|brasa|escudo_vivo:v=110,s=13|PRO Estilhaços(n=5);CEN Paredes de Vidro;ANE Estouro de Vidro;GOL Cano|Cano*/Fole/Luvas|bipe 8a4a30 a0e0f0 1.15 cano|Vidro Temperado=primeiro_dano:v=0.5|Estilhaços=proj:n=5,leque=50,dano=12;Vitral=escudo:v=34,s=6;Cano-Impulso=salto:dist=230|crit=0.06,red=-0.05|desgaste:usos=1,stat=red,v=0.05|O vidro protege, mas estoura com golpe pesado.|bolhas de vidro no chão
35|besouro_polvora|Besouro de Pólvora|5|brasa,pedra|casca:v=0.75|PRO Bolas de Pólvora;INV Rolamento;CRI Plantar Pavios;GOL Pinças|Antenas/Carapaça/Glândula*|inseto 3a2f28 ffa030 1.15 patas6,casco|Pavio=pavio:v=25|Bomba=zona:raio=110,dps=14,s=2;Cavar Trincheira=reduz:v=0.5,s=3;Explosão-Salto=salto:dist=270|dano=4,vida=-10|carga:ev=esquiva,n=3,ef=area,v=28|A carapaça aguenta tudo pela frente. Vá por trás.|rastros de pólvora
36|caranguejo_sinos|Caranguejo de Sinos|6|som,pedra|casca:v=0.85|GOL Pinça(d=28);VAR Varrer de Lado;INV Corrida Lateral;ANE Toque dos Sinos|Pinça/Sino/Barriga*|inseto 8a4038 d8b050 1.3 patas6,pincas,sino|Casco Sonoro=casco_onda:v=40,dano=25|Pinça=golpe:raio=120,graus=70,dano=40,post=30;Toque Protetor=escudo:v=36,s=6;Andar de Lado=salto:dist=200|red=0.08,vel=-0.08|carga:ev=golpe_sofrido,n=5,ef=area,v=26|Quebre a postura para virá-lo de barriga.|sininhos na areia
37|noiva_arame|Noiva de Arame|6|sangue|encolhe:n=4|AGA Abraço de Arame(st=sangra);VAR Véu Cortante;CEN Fios Cruzados(st=sangra);PRO Agulhas do Buquê|Buquê/Véu/Âncora*|flutua d8d8e0 a03040 1.2 veu,fios|Tensão=stat:crit=0.04,post=0.05|Laço=puxa:raio=320,dano=20,st=sangra;Trama=zona:raio=120,dps=5,s=5,st=lento;Recolher=salto:dist=240|crit=0.07,vida=-20|carga:ev=acerto,n=6,ef=area,v=24|Os fios fecham a sala. Quebre as âncoras.|arame trançado em laços
38|verme_cartografo|Verme Cartógrafo|6|pedra|chuva:s=7,n=5|INV Túnel;SAL Emergir;CEN Refazer o Mapa;GOL Triturar|Presas/Anéis*/Mapa|verme 9a8a6a 5a4030 1.4 presas|Mapa Vivo=stat:visao=0.3|Desabar=circ:raio=180,dano=32,post=30;Parede=escudo:v=34,s=6;Túnel=salto:dist=300|vida=20,vel=-0.04|contador:ev=andar,cada=1,stat=folego,v=2,max=10|O chão desenha onde vai cair. Leia o mapa.|corredores que mudaram
39|polvo_tinta|Polvo da Tinta Lenta|6|breu|some:s=10|VAR Tentáculos;ZON Mancha(st=lento);OCU Tinta;AGA Enrolar|Olho*/Bolsa/Tentáculo|inseto 5a3a6a 1a1420 1.25 tentaculos|Borrão=nuvem:st=lento,dps=0|Chicote=golpe:raio=170,graus=60,dano=30;Mancha=para:s=2.5;Jato de Recuo=salto:dist=230|folego=15,dano=-2|carga:ev=golpe_sofrido,n=3,ef=escudo,v=18|A tinta esconde o aviso no chão. Escute.|tinta que não seca
40|arqueiro_si|Arqueiro de Si Mesmo|6|breu,som|eco:s=1.8|PRO Flecha de Volta(n=1,d=28);PRO Leque(n=5);SAL Trocar com a Flecha;ZON Chuva Marcada|Arco/Aljava/Nuca*|bipe 4a5a4a d0c080 1.0 arco,capuz|Retorno=stat:ativa=0.08|Flecha Longa=proj:n=1,dano=44;Parar no Ar=reduz:v=0.8,s=1.5;Trocar com a Flecha=salto:dist=320|crit=0.06,red=-0.04|ritmo:ev=esquiva_perfeita,v=0.05,max=3|Toda flecha volta. Saia do caminho dela duas vezes.|flechas com o mesmo entalhe
41|guardiao_chaves|Guardião das Chaves|6|pedra|objetos_armadura:obj=cadeado,n=3,v=0.75,s=20|VAR Corrente;INV Aríete;AGA Algemar;CEN Grades;GOL Chave-Mestra|Chaveiro*/Peitoral/Joelho|bipe 5a6068 d0b050 1.55 chaves,armadura|Chaveiro=stat:pedras=0.2|Corrente=golpe:raio=200,graus=80,dano=34,post=35;Grade=reduz:v=0.7,s=3;Puxar até a Porta=puxa:raio=340,dano=20|vida=40,red=0.06,vel=-0.08|contador:ev=andar,cada=1,stat=vida,v=3,max=10|Abra os cadeados da sala para soltar a armadura.|portas trancadas por dentro|G
42|espelho_faminto|Espelho Faminto|6|breu|refletor:v=1|GOL Reflexo;PRO Cacos(n=5);ROU Engolir Imagem;OCU Trocar de Moldura;ANE Estilhaço Total|Moldura/Face*/Pedestal|flutua 7a7f90 e0f0ff 1.5 espelho|Reflexo=reflexo:cd=8|Cópia=golpe:raio=150,graus=100,dano=40;Duplo-Isca=oculto:s=3;Trocar de Lugar=salto:dist=300|dano=5,folego=15,vida=-25|ritmo:ev=ativa,v=0.12,max=3|Ele devolve o que você lança. Chegue perto.|seu reflexo atrasado|G
43|lanterneiro_afogado|Lanterneiro Afogado|7|geada,breu|luz:v=0.75|PRO Anzóis;AGA Fisgar;ZON Água Parada(st=lento);VAR Balançar a Lanterna|Lanterna*/Anzol/Botas|bipe 2f4a50 a0ffc0 1.2 lanterna,capuz|Candeia=anti:st=medo|Clarão=circ:raio=170,dano=26,st=medo;Véu=oculto:s=3;Isca=puxa:raio=340,dano=18|vida=15,folego=10,vel=-0.04|estacoes:s=12,a=dano_pct+0.1,b=crit+0.08|Longe da luz ele não se machuca. Acenda as tochas.|uma luz onde não há ninguém
44|morsa_gelo|Morsa de Gelo Negro|7|geada,pedra|gelo:v=0.9|INV Deslizar;SAL Rachar o Gelo;CEN Placas Soltas;GOL Presada|Presa/Gordura/Nadadeira*|quad 2a3440 b0d8f0 1.35 presas|Pé Firme=anti:st=lento|Presada=golpe:raio=120,graus=60,dano=40,post=35;Muro de Gelo=escudo:v=38,s=6;Deslizar=avanco:dist=300,dano=24|vida=35,vel=-0.07|desgaste:usos=1,stat=vida,v=12|O chão escorrega para os dois. Faça-a bater.|gelo preto rachado
45|viuva_mare|Viúva da Maré|7|geada|mare:s=9|VAR Leque;ZON Poça Salgada;AGA Afogar;PRO Conchas|Leque/Concha*/Saia|flutua 3a5a80 d0e8f0 1.2 leque,veu|Maré=estado:s=8,dano=0.12,red=0.10|Onda=circ:raio=190,dano=28,empurra=320;Bolha=escudo:v=34,s=6;Corrente=salto:dist=260|folego=20,dano=-2|estacoes:s=15,a=dano_pct+0.15,b=red+0.12|Quando a maré sobe, só o centro é seguro.|sal nas paredes
46|geada_errante|Geada Errante|7|geada|luz:v=0.9|PRO Lanças de Gelo(st=lento);OCU Névoa;ANE Frio Absoluto;GOL Toque Gelado(st=lento)|Núcleo*/Capuz/Rastro|flutua 90c0e0 ffffff 1.15 capuz,cristais|Frio Interno=status:st=lento,ch=0.35|Lança de Gelo=proj:n=1,dano=34,st=lento;Nevasca=zona:raio=130,dps=6,s=5,st=lento;Virar Névoa=salto:dist=260|crit=0.05,vida=-20|aposta:dano=0.15,sofre=0.12|É só vento até chegar perto do fogo.|geada em forma de mão
47|urso_neve|Urso da Neve Antiga|7|geada,sangue|eco:s=2.5|GOL Patada(d=30);AGA Abraço;SAL Desabar;VAR Fúria Branca(f=2)|Patas/Cicatriz*/Dentes|quad d0dce4 8a3030 1.45 garras,orelhas|Memória do Frio=stat:red=0.05|Abraço=golpe:raio=100,graus=70,dano=46,post=35;Hibernar=cura:v=28;Trilha de Gelo=zona:raio=110,dps=5,s=5,st=lento|vida=40,vel=-0.06|contador:ev=golpe_sofrido,cada=15,stat=red,v=0.01,max=6|As pegadas repetem o golpe dele. Não fique onde ele bateu.|pegadas antigas e fundas
48|patinadora_laminas|Patinadora de Lâminas|7|geada|gelo:v=0.94|INV Arranque(p=0.8);VAR Pirueta;GOL Lâmina(p=0.45);PRO Lascas|Lâmina/Laço/Tornozelo*|bipe b0d0f0 e04070 1.0 laminas,faixa|Embalo=embalo:s=2,v=0.25|Pirueta=circ:raio=140,dano=34,post=20;Arco de Gelo=golpe:raio=190,graus=70,dano=26,st=lento;Arranque=avanco:dist=320,dano=22|vel=0.08,vida=-18|ritmo:ev=acerto,v=0.03,max=6|Ela não sabe frear. Fique atrás de um pilar.|riscos em espiral
49|mariposa_geada|Mariposa de Geada|7|geada,breu|luz:v=0.8|ZON Pó Branco(st=lento);PRO Escamas(n=5);OCU Voo Cego;SAL Mergulho|Antenas/Asas*/Pó|ave c0d8e8 6a5a90 1.2 antenas,asas|Pó Branco=nuvem:st=lento,dps=3|Rajada=golpe:raio=180,graus=80,dano=26,st=lento;Casulo=escudo:v=36,s=5;Voo Cego=salto:dist=280|folego=12,red=-0.04|carga:ev=esquiva,n=4,ef=area,v=24|Ela apaga as tochas. Cada uma reacesa a machuca.|asas presas no gelo
50|coral_cantor|Coral Cantor|8|som,geada|objetos_armadura:obj=coral,n=3,v=0.7,s=18|ANE Coro;PRO Agudos;CEN Crescer;GOL Galhos|Boca*/Galhos/Base|cogumelo e07a80 a0e0e0 1.3 corais|Ressonância=stat:ativa=0.15|Estouro=circ:raio=170,dano=34,post=30;Recife=escudo:v=38,s=6;Saltar entre Pilares=salto:dist=300|rec=-0.08,vida=-10|vinculo:marca=som,stat=ativa,v=0.15|Os corais amplificam o canto. Quebre-os.|canto dentro da pedra
51|falcoeiro_surdo|Falcoeiro Surdo|8|som|marca:s=8|PRO Tiro Marcado(n=1,d=30);SAL Mergulho da Ave;ZON Sombra da Ave;GOL Luva de Ferro|Luva/Ave*/Arco|bipe 6a5a4a e0e0e0 1.1 arco,ave|Companheiro-Ave=aliado:s=6,d=14|Mergulho=proj:n=1,dano=38,st=marca;Vigília=reduz:v=0.5,s=3;Voo Curto=salto:dist=260|crit=0.06,vida=-12|desgaste:usos=3,stat=crit,v=0.05|A ave marca, ele atira. Pare de correr em linha reta.|penas cortadas
52|penitente|Penitente|8|sangue|furia:v=0.6|VAR Chicote;SAL Joelhos no Chão;ANE Expiação;GOL Açoite(st=sangra)|Chicote/Cilício/Venda*|bipe 7a6a60 a02020 1.2 chicote,faixa|Dívida=apos_dano:v=0.5|Cobrar=golpe:raio=130,graus=90,dano=50,post=30;Suportar=reduz:v=0.7,s=3;Trocar Vida por Fôlego=limpa:v=0,folego=60|vida=30,dano=-4|divida:guarda=0.5,max=60|Quanto mais apanha, mais bate. Escolha quando acabar.|marcas de joelho
53|relojoeira|Relojoeira|8|som|eco:s=2.0|GOL Ponteiro;VAR Meia-Hora;PRO Engrenagens;OCU Voltar no Tempo(f=2)|Ponteiro/Mostrador*/Corda|bipe 9a7a40 f0e0b0 1.1 relogio|Atraso=atraso:v=0.3|Ponteiro=golpe:raio=170,graus=35,dano=40;Parar=para:s=2;Voltar=cura:v=24|folego=15,rec=-0.06,vida=-10|divida:guarda=0.3,max=40|Tudo que ela faz acontece de novo dois segundos depois.|tique-taque no escuro
54|colosso_sal|Colosso de Sal|8|pedra|objetos_armadura:obj=cristal,n=3,v=0.75,s=22|GOL Punho(d=32);SAL Pisada;ANE Quebra-Mar;CEN Chuva de Sal|Punho/Peito/Cristal*|bipe d8d0c8 f0b0a0 1.7 cristais|Cristal=stat:red=0.04|Punho=golpe:raio=130,graus=70,dano=48,post=50;Estátua=reduz:v=0.9,s=2;Impulso=avanco:dist=240,dano=30|vida=45,vel=-0.10|alimentar:max=5,custo=50,ganho=5,residuo=0|Os cristais da sala o sustentam.|sal onde havia água
55|maestro_mudo|Maestro Mudo|8|som|compasso:s=1.3|PRO Crescendo(n=5);CRI Naipe de Percussão;CEN Partitura;VAR Batuta|Batuta*/Fraque/Estante|bipe 1f1f28 f0f0f0 1.1 batuta,fraque|Regência=stat:rec=-0.08|Crescendo=proj:n=7,leque=70,dano=11;Pausa=para:s=3;Da Capo=recarrega:|rec=-0.10,dano=-3|ritmo:ev=ativa,v=0.12,max=4|Siga a batuta: os golpes vêm no pulso.|partituras em branco
56|camaleao_salina|Camaleão de Salina|8|pedra,breu|some:s=8|OCU Virar Chão;AGA Língua(raio=200,graus=30);PRO Cuspe de Sal;GOL Rabada|Língua/Crista*/Cauda|quad c0b8a0 60b080 1.1 crista,cauda|Disfarce=parado_escudo:s=1.5,v=18,cd=8|Língua=puxa:raio=340,dano=24;Pele de Chão=oculto:s=4;Rastejo=salto:dist=220|crit=0.08,vida=-15|escolha:a=crit+0.08,b=vel+0.08,c=red+0.06|A poeira se mexe onde ele está.|um olho na parede
57|ninhada_cega|Ninhada Cega|9|sangue|objetos_cura:obj=ovo,n=5,v=0.004|CRI Pôr Ovos;ZON Muco(st=lento);SAL Pular em Bando;GOL Ferrões|Ferrão/Ovos*/Ventre|inseto b08a80 e8c0b0 1.3 patas8|Choco=aliado:s=10,d=26|Enxame=proj:n=6,leque=60,dano=11;Ovo-Escudo=escudo:v=36,s=6;Carona=salto:dist=260|vida=20,dano=-2|carga:ev=acerto,n=7,ef=dano,v=0.6|Os ovos dão o ritmo dela. Quebre-os fora de hora.|cascas vazias
58|astronomo_caido|Astrônomo Caído|9|brasa|chuva:s=6,n=6|PRO Meteoros;ZON Cratera(st=queima);SAL Cadente;ANE Eclipse|Luneta/Astrolábio*/Manto|flutua 2a2a50 f0d080 1.25 luneta,capuz|Presságio=presagio:v=0.12|Meteoro=zona:raio=130,dps=18,s=2,st=queima;Órbita=escudo:v=36,s=6;Salto=salto:dist=300|folego=20,crit=0.04,vida=-20|escolha:a=dano_pct+0.1,b=red+0.08,c=crit+0.08|As estrelas do chão marcam onde o fogo cai.|um céu pintado no teto
59|sombra_explorador|Sombra do Explorador|9|breu|jogador:frascos=1|GOL Golpe Lembrado;INV Arremetida Lembrada;ROU Tomar de Volta;VAR Giro Lembrado|Arma/Máscara*/Passos|bipe 1a1820 8060c0 1.05 espada,capuz|Memória Alheia=stat:ativa=0.1,dano=2|Golpe Lembrado=golpe:raio=140,graus=110,dano=42,post=30;Aparar=reduz:v=0.9,s=1.2;Passo Lembrado=salto:dist=260|vida=15,dano=3,folego=-10|ritmo:ev=esquiva_perfeita,v=0.06,max=3|Ela esquiva e bebe frascos, como você.|as suas próprias pegadas
60|devorador_nomes|Devorador de Nomes|9|breu,som|sela:s=8|AGA Morder o Nome;OCU Esquecimento;ROU Lamber Memória;PRO Sílabas|Boca*/Gola/Mãos|flutua 282030 e04060 1.35 boca|Anônimo=stat:susp=-0.5|Mordida Muda=golpe:raio=130,graus=70,dano=46,st=sela;Esquecer=limpa:v=18;Sumir=oculto:s=4|dano=4,vida=-15|vinculo:marca=breu,stat=dano_pct,v=0.12|Ele apaga suas habilidades. Bata na boca.|placas com nomes riscados
61|juiz_areia|Juiz de Areia|9|pedra|mare:s=7|VAR Martelo;CEN Sentença;ANE Veredito;GOL Ordem|Martelo/Ampulheta*/Toga|bipe c0a070 503828 1.4 martelo,toga|Sentença=pausa:s=4,v=0.5|Veredito=golpe:raio=140,graus=80,dano=54,post=40;Recurso=escudo:v=45,s=5;Areia Movediça=zona:raio=130,dps=5,s=6,st=lento|post=0.20,vel=-0.06|divida:guarda=0.4,max=60|A ampulheta muda o lado seguro da sala.|areia subindo
62|carrasco_gentil|Carrasco Gentil|9|sangue|cepo:v=1|GOL Cutelo(d=40,p=0.9);VAR Varrida Cortês;AGA Pescoço no Cepo;ANE Execução(p=2.0,d=65);INV Aproximar-se|Cutelo/Capuz*/Joelho|bipe 5a2a2a c8ccd4 1.6 cutelo,capuz|Misericórdia=executa:v=0.10|Cutelo=golpe:raio=140,graus=60,dano=60,post=50;Sentença=para:s=2.5;Aproximar=avanco:dist=260,dano=20|dano=8,vida=20,folego=-20|aposta:dano=0.25,sofre=0.25|O golpe final dele é lento. Esconda-se atrás de um cepo.|um cepo bem limpo|G
63|porteiro_antigo|Porteiro Antigo|9|pedra,som|armadura:v=0.75,dur=9|INV Aríete(d=45);SAL Batente;CEN Portas do Mundo;ANE Bater à Porta;GOL Empurrar|Aríete/Visor*/Batente|bipe 70685c 80c0e0 1.75 ariete,armadura|Limiar=primeiro_dano:v=0.6|Aríete=avanco:dist=280,dano=44,post=60;Batente=reduz:v=0.8,s=2.5;Portal Curto=salto:dist=340|vida=50,red=0.05,vel=-0.10|carga:ev=parado,n=5,ef=escudo,v=30|Só o próprio peso o quebra. Use os pilares.|portas sem parede|G
64|arquiteto|Arquiteto Sem Mãos|10|pedra,breu|chuva:s=5,n=7|CEN Prensa;PRO Esquadros;ZON Alçapão;VAR Compasso;OCU Atrás da Planta|Compasso/Planta*/Esquadro|flutua 5a5a68 e0d8b0 1.35 compasso,capuz|Engenho=stat:ativa=0.15|Prensa=circ:raio=180,dano=40,post=40;Andaime=escudo:v=40,s=6;Alçapão=salto:dist=320|folego=20,dano=-2|contador:ev=armadilha,cada=3,stat=dano,v=2,max=8|Ele constrói as armadilhas que você já viu.|riscos de giz no chão
65|primeiro_descer|O Primeiro a Descer|10|sangue,brasa|jogador:frascos=3|GOL Golpe Antigo;VAR Machadada em Roda;INV Arremetida;CUR Beber Frasco;SAL Salto do Machado|Machado/Bolsa*/Elmo|bipe 8a5a3a d0d0d8 1.15 machado,elmo|Veterano=stat:frasco=1|Golpe Antigo=golpe:raio=140,graus=120,dano=52,post=45;Guarda=reduz:v=0.85,s=2;Rolamento Longo=salto:dist=280|vida=20,dano=5,rec=0.10|desgaste:usos=1,stat=vida,v=15|Ele luta como você. Castigue quando ele beber.|um acampamento de cem anos
66|coracao_labirinto|O Coração do Labirinto|10|brasa,geada,sangue,som,pedra,breu|coracao:|ANE Sístole;CEN Artérias;PRO Sangue Antigo(n=7);ZON Coágulo(st=sangra);CRI Válvulas;VAR Diástole|Válvula Rubra/Válvula Azul/Núcleo*|coracao a02030 ff6060 2.0 veias|Batimento=pulso:s=10|Sístole=circ:raio=220,dano=50,post=50;Diástole=puxa:raio=400,dano=30;Pulso=cura:v=30|vida=30,dano=6,red=-0.10|estacoes:s=10,a=dano_pct+0.2,b=red+0.15|Ele se lembra de cada regra que você já aprendeu.|a parede pulsa|G
"""

DESC_ST = {"queima": "queima", "lento": "deixa lento", "sangra": "faz sangrar", "veneno": "envenena", "medo": "dá medo",
           "marca": "marca o alvo", "sela": "interrompe", "ferrugem": "enferruja"}


def num(v):
    try:
        f = float(v)
        return int(f) if f == int(f) and "." not in v else f
    except ValueError:
        return v


def pares(s):
    out = {}
    for p in filter(None, s.split(",")):
        k, v = p.split("=")
        out[k.strip()] = num(v.strip())
    return out


def codigo(s):
    t, _, resto = s.partition(":")
    d = pares(resto)
    d["t"] = t.strip()
    return d


NOME_ATTR = {"vida": "de vida", "folego": "de fôlego", "dano": "de dano", "dano_pct": "de dano", "vel": "de velocidade",
             "red": "de redução de dano", "crit": "de crítico", "post": "de dano de postura", "rec": "de tempo de recarga",
             "esq": "no custo da esquiva", "visao": "de visão no escuro", "pedras": "de pedras mágicas", "roubo": "de roubo de vida",
             "regen": "de vida por segundo", "ativa": "de força das ativas", "atk_vel": "de velocidade de ataque",
             "frasco": "frasco", "susp": "de desconfiança", "devolve": "do dano devolvido"}
PCT = {"dano_pct", "vel", "red", "crit", "post", "rec", "visao", "pedras", "roubo", "ativa", "atk_vel", "susp", "devolve"}


def attr(k, v):
    if k in PCT:
        return f"{v * 100:+.0f}% {NOME_ATTR[k]}"
    return f"{v:+g} {NOME_ATTR[k]}"


def attrs(d):
    return ", ".join(attr(k, v) for k, v in d.items())


def desc_passiva(p):
    t = p["t"]
    g = lambda k, d=0: p.get(k, d)
    pc = lambda k: f"{g(k) * 100:.0f}%"
    return {
        "stat": lambda: "Sempre: " + attrs({k: v for k, v in p.items() if k in NOME_ATTR}),
        "parado_escudo": lambda: f"Parado por {g('s')} s: escudo de {g('v')} (a cada {g('cd')} s)",
        "parado_regen": lambda: f"Parado por {g('s')} s: recupera {g('v')} de vida por segundo",
        "devolve": lambda: f"Devolve {pc('v')} do dano sofrido de perto",
        "corroi": lambda: f"Cada acerto aumenta seu dano contra o alvo em {pc('v')} (até {g('max')} vezes)",
        "apos_esquiva": lambda: f"Esquiva perfeita: +{pc('v')} no próximo golpe",
        "crit_esquiva": lambda: f"Depois de esquivar: +{pc('v')} de crítico no próximo golpe",
        "costas": lambda: f"Golpe pelas costas: +{pc('v')} de dano",
        "teimosia": lambda: "Uma vez por andar, sobrevive com 1 de vida",
        "cura_parte": lambda: f"Quebrar uma parte cura {g('v')}",
        "status": lambda: f"Golpes têm {pc('ch')} de chance: {DESC_ST[p['st']]}",
        "crit_marca": lambda: "Críticos marcam o alvo (+15% de dano)",
        "nuvem": lambda: "Esquivar deixa uma nuvem que atrapalha o monstro",
        "vida_baixa": lambda: f"Abaixo de {pc('lim')} de vida: +{pc('v')} de dano",
        "primeiro_dano": lambda: f"O primeiro golpe sofrido em cada luta dói {pc('v')} menos",
        "apos_dano": lambda: f"Depois de apanhar: +{pc('v')} no próximo golpe",
        "ativa_alterna": lambda: f"Usar uma ativa diferente da última: +{pc('v')} de força",
        "atordoa_parte": lambda: f"Quebrar uma parte atordoa por {g('s')} s",
        "especie": lambda: f"+{g('v')} de dano por espécie vencida (até +{g('max')})",
        "reflexo": lambda: f"Anula um projétil a cada {g('cd')} s",
        "anti": lambda: f"Imune a: {p['st']}",
        "pavio": lambda: f"Golpe pesado em alvo queimando explode (+{g('v')})",
        "pulso": lambda: f"A cada {g('s')} s a próxima ativa é grátis",
        "pausa": lambda: f"Depois de {g('s')} s sem atacar: +{pc('v')} no próximo golpe",
        "executa": lambda: f"Derruba de vez monstro comum abaixo de {pc('v')} de vida",
        "casco_onda": lambda: f"A cada {g('v')} de dano sofrido solta uma onda de {g('dano')}",
        "atraso": lambda: f"{pc('v')} do dano chega 3 s depois; uma cura nesse tempo o apaga",
        "embalo": lambda: f"Correr {g('s')} s: +{pc('v')} no próximo golpe",
        "presagio": lambda: f"Os avisos dos monstros duram {pc('v')} a mais",
        "aliado": lambda: f"Um aliado fere o alvo a cada {g('s')} s ({g('d')} de dano)",
        "estado": lambda: f"Alterna a cada {g('s')} s: +{pc('dano')} de dano / -{pc('red')} de dano sofrido",
    }[t]()


def desc_ativa(a):
    t = a["t"]
    g = lambda k, d=0: a.get(k, d)
    st = f"; {DESC_ST[a['st']]}" if "st" in a else ""
    base = {
        "golpe": lambda: f"Golpe de {g('dano')} de dano à frente",
        "avanco": lambda: f"Avança e causa {g('dano')} de dano",
        "circ": lambda: f"Onda ao redor: {g('dano')} de dano",
        "proj": lambda: f"Lança {g('n')} projétil(eis) de {g('dano')}",
        "escudo": lambda: f"Escudo de {g('v')} por {g('s')} s",
        "reduz": lambda: f"-{g('v') * 100:.0f}% de dano sofrido por {g('s')} s",
        "cura": lambda: f"Cura {g('v')}",
        "zona": lambda: f"Área que fere {g('dps')} por segundo por {g('s')} s",
        "salto": lambda: "Deslocamento rápido sem sofrer dano",
        "puxa": lambda: f"Puxa o alvo e causa {g('dano')} de dano",
        "limpa": lambda: "Remove efeitos ruins" + (f" e cura {g('v')}" if g('v') else "") + (f" e dá {g('folego')} de fôlego" if g('folego') else ""),
        "oculto": lambda: f"Some por {g('s')} s; o próximo golpe é crítico",
        "para": lambda: f"Segura o monstro por {g('s')} s (menos em Guardiões)",
        "recarrega": lambda: "Zera a recarga das outras ativas",
    }[t]()
    return base + st


EVENTO = {"parado": "ficar parado 1 s", "esquiva": "esquivar", "esquiva_perfeita": "esquivar no último instante", "acerto": "acertar",
          "critico": "acertar crítico", "golpe_sofrido": "sofrer golpe", "ativa": "usar ativa", "pedras": "ganhar pedras",
          "armadilha": "ver armadilha", "especie": "vencer espécie nova", "andar": "descer um andar"}


def desc_sistema(s):
    t = s["t"]
    g = lambda k, d=0: s.get(k, d)
    op = lambda x: attr(x[0], x[1])
    if t == "alimentar":
        r = f"ao remover, {g('residuo') * 100:.0f}% do que ganhou fica no corpo" if g("residuo") else "nada fica ao remover"
        return f"EVOLUI: alimente com pedras no acampamento (nível n custa {g('custo')} × n, até {g('max')}). Cada nível: +{g('ganho')} no atributo que escolher; {r}"
    if t == "contador":
        return f"CONTADOR: a cada {g('cada')} vez(es) de {EVENTO[s['ev']]}, {attr(s['stat'], s['v'])} (até {g('max')} vezes)"
    if t == "carga":
        ef = {"escudo": f"escudo de {g('v')}", "area": f"explosão de {g('v')}", "cura": f"cura {g('v')}",
              "dano": f"+{g('v') * 100:.0f}% no próximo golpe", "postura": f"+{g('v')} de postura no próximo golpe"}[s["ef"]]
        return f"CARGA: {EVENTO[s['ev']]} {g('n')} vezes dá {ef}"
    if t == "ritmo":
        return f"RITMO: cada {EVENTO[s['ev']]} soma +{g('v') * 100:.0f}% de dano (até {g('max')}); apanhar zera"
    if t == "estacoes":
        return f"ESTAÇÕES: a cada {g('s')} s alterna entre {op(s['a'])} e {op(s['b'])}"
    if t == "escolha":
        return "ESCOLHA: no acampamento, troque entre " + ", ".join(op(s[k]) for k in "abc")
    if t == "aposta":
        return f"APOSTA: ligada no acampamento, +{g('dano') * 100:.0f}% de dano e +{g('sofre') * 100:.0f}% de dano sofrido"
    if t == "divida":
        return f"DÍVIDA: {g('guarda') * 100:.0f}% do dano sofrido é guardado (até {g('max')}) e sai no próximo golpe pesado"
    if t == "desgaste":
        return f"DESGASTE: {attr(s['stat'], s['v'])} por {g('usos')} golpe(s) sofrido(s); volta no acampamento"
    if t == "vinculo":
        return f"VÍNCULO: com outra essência de {s['marca'].upper()}, {attr(s['stat'], s['v'])}"


def sistema(s):
    d = codigo(s)
    for k in ("a", "b", "c"):
        if k in d:
            m = re.match(r"([a-z_]+)\+([\d.]+)", str(d[k]))
            d[k] = [m.group(1), num(m.group(2))]
    d["desc"] = desc_sistema(d)
    return d


def ataques(s, andar):
    out = []
    for i, a in enumerate(s.split(";")):
        m = re.match(r"([A-Z]{3}) ([^(]+)(?:\((.*)\))?$", a.strip())
        b, nome, par = m.group(1), m.group(2).strip(), pares(m.group(3) or "")
        p, at, r, dano, forma, dmin, dmax, peso = BLOCOS[b]
        forma = dict(forma)
        for k in ("raio", "graus", "n", "comp", "larg", "leque", "rouba"):
            if k in par:
                forma[k] = par[k]
        if par.get("tras"):
            forma["tras"] = True
        if "raio" in par and b in ("GOL", "VAR", "AGA"):
            dmax = par["raio"] + 15
        x = {"id": f"a{i}", "nome": nome, "bloco": b, "preparo": par.get("p", p), "ativo": at, "recup": par.get("r", r),
             "dano": par.get("d", dano), "forma": forma, "dist_min": dmin, "dist_max": dmax, "peso": peso, "fase": par.get("f", 1)}
        if "st" in par:
            x["st"] = par["st"]
        if par.get("apaga"):
            x["apaga"] = True
        out.append(x)
    # todo monstro precisa ter resposta para perto e para longe já na primeira fase
    return out


def ficha(linha):
    c = linha.split("|")
    guard = len(c) > 15 and c[15] == "G"
    n, id_, nome, andar, marcas, regra, atq, partes, corpo, passiva, ativas, atr, sis, dica, rastro = c[:15]
    andar = int(andar)
    plano, cor, cor2, escala, extras = corpo.split(" ")
    escala = float(escala)
    ps = []
    for i, p in enumerate(partes.split("/")):
        ps.append({"nome": p.strip("*"), "cor": ["rubra", "azul", "verde"][i], "fraca": p.endswith("*"), "vida_frac": [0.15, 0.20, 0.15][i]})
    pnome, pcod = passiva.split("=", 1)
    pas = codigo(pcod)
    pas["nome"] = pnome
    pas["desc"] = desc_passiva(pas)
    ats = {}
    for cor_a, a in zip(("rubra", "azul", "verde"), ativas.split(";")):
        an, ac = a.split("=", 1)
        d = codigo(ac)
        d["nome"] = an
        d["custo"], d["rec"] = {"rubra": (30, 10.0), "azul": (20, 14.0), "verde": (15, 8.0)}[cor_a]
        d["desc"] = desc_ativa(d)
        ats[cor_a] = d
    at = pares(atr)
    vm = 1.8 if guard else {"quad": 1.0, "bipe": 1.0, "inseto": 1.05, "verme": 0.95, "ave": 0.82, "flutua": 0.85, "cogumelo": 1.1}.get(plano, 1.0)
    vel = {"quad": 125, "bipe": 105, "inseto": 115, "verme": 100, "ave": 135, "flutua": 110, "cogumelo": 45, "coracao": 0}[plano]
    return {
        "num": int(n), "id": id_, "nome": nome, "andar": andar, "guardiao": guard, "marcas": marcas.split(","),
        "vida_mult": vm, "postura": 220 if guard else 120, "raio": round(30 * escala), "velocidade": vel,
        "regra": codigo(regra), "ataques": ataques(atq, andar), "partes": ps,
        "corpo": {"plano": plano, "cor": cor, "cor2": cor2, "escala": escala, "extras": extras.split(",")},
        "dica": dica, "rastro": rastro,
        "essencia": {"nome": "Essência: " + nome, "atributos": at, "atributos_desc": attrs(at), "passiva": pas, "ativas": ats, "sistema": sistema(sis),
                     "rank": max(1, 10 - andar - (1 if guard else 0))},
    }


fichas = [ficha(l) for l in TABELA.strip().splitlines()]
assert len(fichas) == 66 and len({f["id"] for f in fichas}) == 66
destino = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "dados", "monstros.json")
with open(destino, "w", encoding="utf-8", newline="\n") as fp:
    json.dump(fichas, fp, ensure_ascii=False, indent=1)
regras = sorted({f["regra"]["t"] for f in fichas})
print(len(fichas), "monstros;", sum(len(f["ataques"]) for f in fichas), "ataques;", len(regras), "regras:", ", ".join(regras))
print("passivas:", sorted({f["essencia"]["passiva"]["t"] for f in fichas}))
print("ativas:", sorted({a["t"] for f in fichas for a in f["essencia"]["ativas"].values()}))
print("extras:", sorted({e for f in fichas for e in f["corpo"]["extras"]}))

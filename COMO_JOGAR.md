# Labirinto do Bárbaro: como jogar

## O jogo em uma frase (para explicar a alguém)

Você é um jogador que acordou **dentro do seu jogo favorito**, no corpo de outra pessoa. Precisa **fingir que é daqui** enquanto fica mais forte descendo um labirinto de monstros. Se descobrirem quem você é, os caçadores vêm atrás de você. Se morrer, **acabou de vez**.

É um jogo de ação vista de cima (estilo roguelite) misturado com um jogo de **disfarce social**: lutar bem não basta, você também precisa saber o que falar.

## Você não é um "jogador" aqui

Não existe mapa, tela de status, barra de suspeita nem número de nível. Você é só uma pessoa da cidade:

- **Quer saber onde fica algo?** Pergunte às pessoas ou leia o *Guia das Ruas* na **Biblioteca**.
- **Quer lembrar do que ouviu?** Compre um **livro em branco** na Biblioteca (15 pedras) e anote. A tecla **N** abre o caderno. Nas conversas, o botão **Anotar** guarda a última fala.
- **Quer saber se desconfiam de você?** Repare nos olhares e no que as pessoas dizem. A pausa (ESC) mostra como você se sente.
- **Só sabe o nome de alguém depois de falar com a pessoa.**

Dica para o começo: pergunte a alguém **"Onde fica a Biblioteca?"**.

## Como abrir

Dê dois cliques em `jogar.bat`, nesta pasta. O jogo precisa do Godot, que já está na pasta Downloads deste computador.

**No navegador:** também existe uma versão web na pasta `web/`. Para jogar, rode `servidor_web.ps1` com o PowerShell e abra http://localhost:8060. Ao mudar o jogo, ela precisa ser exportada de novo pelo Godot (predefinição "Web").

**No celular (app):** veja `PUBLICAR_NO_CELULAR.md`. O jogo é publicado pelo GitHub e instalado no celular como app; as atualizações chegam sozinhas e seus dados ficam no aparelho.

Na tela inicial:
- **Clique** ou aperte **ENTER** para começar.
- Aperte **H** para abrir o guia completo dentro do jogo.

## Como é uma partida

1. **Configuração**: escolha a dificuldade, de Muito fácil até **Normal** (o Normal é o modo mais difícil de todos e vem marcado de início), e a IA dos NPCs: local (grátis) ou Claude (com a sua chave da API).
2. **Raça**: escolha em que corpo você acordou.
3. **Despertar**: descubra o próprio nome com 3 pistas e escolha entre 5 nomes parecidos. Errar deixa as pessoas desconfiadas.
4. **Cidade de Velgard**: converse, leia, anote, compre, treine, faça amigos.
5. **Portal do Labirinto**: só abre de tempos em tempos (veja abaixo).
6. **Labirinto**: corredores, paredes e becos. Derrote as ondas de monstros andar por andar; a saída (o portal) abre num canto, e o Guardião fica no coração. Paredes bloqueiam a sua visão: o que está atrás delas você não enxerga. No 1º andar só há tochas no centro. A cada 3 andares (e no décimo) surge uma **Fenda com um Guardião**.
7. **Acampamento**: depois de cada andar, desça mais ou volte para a cidade.

**Para zerar:** vença o **10º andar**. Dizem que quem presta atenção demais na cidade encontra outro caminho...

## Dentro do Labirinto

- **Outros exploradores** andam perdidos pelos becos: tem ferido, mercador, gente querendo companhia e gente que sabe coisas. Chegue perto e aperte **E**.
- **Armadilhas** a partir do 3º andar: espinhos, alarme que chama monstros, pedras que são isca e um chão que te manda de volta ao começo. A esquiva passa por cima, e a Memória (F) mostra onde elas estão.

## Reputação, nobres e a cidade

- A cidade é cercada pela **Grande Muralha** e dividida em **6 distritos**. O 6º é a área contaminada, hoje a prisão.
- Sua **reputação** cresce ao limpar andares, derrotar Guardiões e ajudar pessoas. Sem nome, o **Palácio Real**, os nobres e certas portas não te recebem.

## A runa do treino

No Campo de Treino há uma runa escrita na língua do **seu** mundo, com o recorde mundial, e ela muda sozinha. Ninguém daqui consegue ler: **se te virem parado tempo demais olhando para ela, já era**.

## O tempo e o Portal

- **Um dia dura 24 minutos de verdade** (1 minuto = 1 hora do jogo). A cidade escurece à noite.
- **O Portal abre a cada 30 minutos de verdade** e fica aberto por pouco tempo (2 horas do jogo, ou seja, 2 minutos de verdade). **Os sinos tocam** quando ele abre. Uma hora antes, um sino toca uma vez.
- **O guarda Ordin sabe a hora certa da próxima abertura.** Os outros só sabem por alto.
- **Lá dentro o tempo da cidade não passa**: não importa quanto tempo você fique, volta na mesma hora em que entrou. O Portal se fecha atrás de você.
- Perdeu a abertura? Na **Hospedaria** dá para dormir até o Portal abrir (ou até de manhã).

## O escuro

O Labirinto é sempre escuro, e a cidade também fica escura à noite.

- **No começo você quase não enxerga**: só um pouquinho em volta.
- **Espere alguns segundos**: os olhos se acostumam e abre-se um círculo ao seu redor onde dá para ver, mas **sem cores, num tom azulado**.
- **Tochas e lanternas** mostram tudo com cor. Mas a luz forte **ofusca**: ao sair dela, você leva um tempo para enxergar de novo.
- **Olhos brilhando no escuro** são monstros que você ainda não consegue ver.
- Cada raça se acostuma num ritmo: anão (o mais rápido), homem-fera, fada, dracônico, bárbaro e humano (o mais lento).

## Controles

| Tecla | Ação |
|---|---|
| WASD / setas | andar |
| Mouse | mirar |
| Clique esquerdo / J | atacar |
| Espaço / Shift / clique direito | esquivar (invulnerável por um instante) |
| Q | habilidade 1 |
| E | habilidade 2 (barra cheia). Na cidade: conversar e entrar em prédios |
| F | Memória do Jogador (só no Labirinto) |
| N | caderno de anotações (precisa comprar o livro em branco) |
| H | guia Como Jogar |
| ESC | pausa (no treino: sair) |
| 1 a 9 | escolher opções nos menus |

### No celular

Os controles de toque aparecem sozinhos no primeiro toque na tela:

- **Joystick:** toque e arraste no lado esquerdo da tela. Você mira para onde anda.
- **ATQ:** atacar (vira sozinho para o inimigo mais perto). **ESQ:** esquivar. **Q / E:** habilidades. **F:** Memória.
- **Na cidade, E:** conversar / entrar.
- **Canto de cima:** **?** guia, **N** caderno, **II** pausa.
- Nos menus, toque na opção; texto longo rola arrastando o dedo. Na conversa, toque no campo para abrir o teclado.
- Jogue com o celular deitado.

## Raças e profissões

| Raça | Estilo | Cresce com |
|---|---|---|
| Bárbaro | muita vida, Grito e Fúria | Marcas tribais |
| Homem-fera | rápido, invoca ou incorpora o espírito-fera | Despertares |
| Fada | flechas de longe, espírito e explosão elemental | Pactos elementais |
| Anão | martelo pesado, Golpe Sísmico, Bênção das Armas | Bênçãos da forja |
| Dracônico | lança, Fala do Dragão, Sopro. Coração do Dragão salva da morte 1x por andar | até 3 Runas |
| Humano | começa **sem profissão**: Chute e Segundo Fôlego | Calos de batalha |

**O humano escolhe a profissão dentro do jogo** (não tem volta):
- **Guerreiro**: com o instrutor do Campo de Treino.
- **Mago**: na Torre Arcana. Não absorve mais essências.
- **Clérigo**: no Templo da Aurora. Não absorve mais essências.

Onde ficam esses lugares? Pergunte por aí, ou leia *Os Povos de Velgard* e o *Guia das Ruas* na Biblioteca.

## Companheiros

- **Amigos podem descer com você.** Ganhe a confiança da pessoa e chame: *"Vem comigo para o Labirinto?"*. Nem todo mundo luta, e quem luta só aceita se confiar em você.
- **A Guilda dos Exploradores aluga mercenários** para uma única expedição.
- Máximo de **2 companheiros**. Eles têm a própria vida (barra acima da cabeça) e se recuperam na cidade.
- **Quem morre no Labirinto não volta mais.**
- Cuidado: se um caçador disfarçado estiver no seu grupo, ele vê quando você usa a Memória.

## A desconfiança

- **Aumenta quando você:**
  - erra o próprio nome;
  - fala palavras do nosso mundo (celular, internet, jogo...);
  - pergunta coisas que todo mundo sabe;
  - usa a Memória;
  - absorve essências raras;
  - fica forte rápido demais.
- **Perguntar onde fica um lugar ou quando o Portal abre é normal.**
- **Diminui com:** doação no Templo, bebida na Taverna, descanso com seu povo.
- **Se passar do limite:** os caçadores aparecem. Sobreviva e eles te deixam em paz por um tempo.

## Essências e maestria

- **Essências**: monstros deixam essências, mas é **raro**. Evoluir deixa o corpo mais forte, mas **não recupera a vida**. O corpo aguenta poucas no começo, e mais conforme sua alma fica forte. Para trocar, apague uma na Capela do Esquecimento.
- **Pedras mágicas**: o dinheiro do jogo. Você começa com 20 na bolsa.
- **Maestria**: o quanto você domina a arma. O treino simulado ensina **até a metade**; o resto, só lutando de verdade dentro do Portal.

## Dicas

- Investigue 3 pistas diferentes antes de dizer seu nome.
- Primeiro dia: pergunte onde fica a Biblioteca, compre o livro em branco e leia o *Tratado sobre o Portal*.
- Pergunte ao guarda do Portal quando ele abre, e anote.
- A esquiva salva vidas.
- Não fale do seu mundo perto de estranhos.
- Volte para a cidade com a vida baixa: **não existe segunda chance**.

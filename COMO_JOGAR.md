# Labirinto do Bárbaro: como jogar

## O jogo em uma frase (para explicar a alguém)

Você é um jogador que acordou **dentro do seu jogo favorito**, no corpo de outra pessoa. Precisa **fingir que é daqui** enquanto fica mais forte descendo um labirinto de monstros. Se descobrirem quem você é, os caçadores vêm atrás de você. Se morrer, **acabou de vez**.

É um jogo de ação em 3D visto de cima, com poucos monstros e cada luta diferente da outra, misturado com um jogo de **disfarce social**: lutar bem não basta, você também precisa saber o que falar.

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

1. **Ajudas e opções**: a dificuldade **Original** já vem marcada. "Menos cruel", "Tranquilo" e "História" facilitam, e cada ajuda também pode ser mexida sozinha, a qualquer momento, na pausa.
2. **Raça**: escolha em que corpo você acordou.
3. **Despertar**: cada raça tem **três cenas de abertura**. O que você faz ali deixa uma marca na história. Depois, descubra o próprio nome com 3 pistas.
4. **Cidade de Velgard**: converse, leia, anote, compre, treine, faça amigos, siga uma rota.
5. **Portal do Labirinto**: só abre de tempos em tempos (veja abaixo).
6. **Labirinto**: ache os **covis** no fundo dos becos. Em cada um mora **um único monstro**. Vencidos os covis do andar (um no 1º, dois do 2º ao 9º), o portal de saída se abre num canto. Nos andares 3, 6 e 9 e no fim há um **Guardião**.
7. **Acampamento**: cuide das essências, compre frascos, desça mais ou volte para a cidade.

**A partida é salva sozinha.** Se o jogo fechar no meio de uma luta, a luta recomeça com a vida que você tinha.

**Para zerar:** vença o **10º andar**, ou chegue ao fim de uma das **rotas**. São 21 finais.

## A luta

- **Olhe o chão.** A marca laranja mostra onde o golpe vai cair e enche até ele sair. Saia de cima, ou esquive no último instante (esquiva **perfeita**).
- **Fôlego** (barra verde): golpe, golpe pesado e esquiva gastam. Guarde sempre para uma esquiva.
- **Golpe pesado** (segure o ataque): quebra a **postura** (barra amarela). Monstro sem postura fica aberto.
- **Partes:** todo monstro tem três. Quebrar uma enfraquece um golpe dele. Uma delas é o ponto fraco.
- **Cada monstro tem um truque.** Um só se fere perto da luz, outro ouve em vez de ver, outro apara golpe repetido. O **rastro** na porta do covil dá a pista.
- **O lugar ajuda:** pilares param investidas, água apaga fogo, tochas afastam o breu.
- **Frasco:** leva um instante para beber. Beba longe.
- **Morreu?** A tela diz quem foi, com qual golpe e como responder. O **bestiário** guarda tudo o que você aprendeu, mesmo entre partidas.

## Rotas

Cada raça tem a sua: procure o seu povo em Velgard. Outras rotas começam no Porão sem Nome, no Ministério da Ordem, no Palácio e na Biblioteca, para qualquer raça. A cada passo há uma escolha.

## Dentro do Labirinto

- **Outros exploradores** andam perdidos pelos becos: tem ferido, mercador, gente querendo companhia e gente que sabe coisas. Chegue perto e aperte **E**.
- **Armadilhas** a partir do 3º andar: espinhos, alarme que deixa o próximo monstro furioso, pedras que são isca e um chão que te manda de volta ao começo. A esquiva passa por cima, e a Memória (F) mostra onde elas estão.

## Reputação, nobres e a cidade

- A cidade é cercada pela **Grande Muralha** e dividida em **6 distritos**. O 6º é a área contaminada, hoje a prisão.
- Sua **reputação** cresce ao vencer monstros, derrotar Guardiões e ajudar pessoas. Sem nome, o **Palácio Real**, os nobres e certas portas não te recebem.

## A runa do treino

No Campo de Treino há uma runa escrita na língua do **seu** mundo, com o recorde mundial, e ela muda sozinha. Ninguém daqui consegue ler: **se te virem parado tempo demais olhando para ela, já era**.

## O tempo e o Portal

- **Um dia dura 24 minutos de verdade** (1 minuto = 1 hora do jogo). A cidade escurece à noite.
- **O Portal abre a cada 30 minutos de verdade** e fica aberto por pouco tempo (2 horas do jogo, ou seja, 2 minutos de verdade). **Os sinos tocam** quando ele abre. Uma hora antes, um sino toca uma vez.
- **O guarda Ordin sabe a hora certa da próxima abertura.** Os outros só sabem por alto.
- **Lá dentro o tempo da cidade não passa**: não importa quanto tempo você fique, volta na mesma hora em que entrou. O Portal se fecha atrás de você.
- Perdeu a abertura? Na **Hospedaria** dá para dormir até o Portal abrir (ou até de manhã).

## O escuro

O Labirinto é escuro, e a cidade também escurece à noite. No começo você enxerga pouco: espere alguns segundos e os olhos se acostumam. Tochas mostram tudo, mas a luz forte desfaz a adaptação. Se estiver escuro demais na sua tela, use "Clarear o escuro" nas opções.

## Controles

| Tecla | Ação |
|---|---|
| WASD / setas | andar |
| Mouse | mirar |
| Clique esquerdo / J | golpe leve; **segurar**: golpe pesado (ou K) |
| Espaço / Shift / clique direito | esquivar |
| Q | habilidade da raça |
| E | poder da raça (barra cheia). Fora da luta: conversar, entrar, agir |
| 1, 2, 3 | poderes das essências (na luta) |
| C / R | beber um frasco |
| Ctrl | andar devagar, sem barulho |
| F | Memória do Jogador (só no Labirinto) |
| N | caderno de anotações (precisa comprar o livro em branco) |
| H | guia Como Jogar |
| ESC | pausa, bestiário, ajudas |
| 1 a 9 | escolher opções nos menus |

### No celular

Os controles de toque aparecem sozinhos no primeiro toque na tela:

- **Joystick:** toque e arraste no lado esquerdo da tela. Você mira para onde anda.
- **Na luta:** **ATQ** bate (segure: golpe pesado; perto do monstro, mira sozinho), **ESQ** esquiva, **C** bebe o frasco, **Q / E** são da raça e **1 / 2 / 3** das essências.
- **Fora da luta:** **E** conversa, entra e age. **F** é a Memória.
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
| Dracônico | lança, Fala do Dragão, Sopro. Coração do Dragão salva da morte 1x por luta | até 3 Runas |
| Humano | começa **sem profissão**: Chute e Segundo Fôlego | Calos de batalha |

**O humano escolhe a profissão dentro do jogo** (não tem volta):
- **Guerreiro**: com o instrutor do Campo de Treino.
- **Mago**: na Torre Arcana. Não absorve mais essências.
- **Clérigo**: no Templo da Aurora. Não absorve mais essências.

Onde ficam esses lugares? Pergunte por aí, ou leia *Os Povos de Velgard* e o *Guia das Ruas* na Biblioteca.

## Companheiros

- **Amigos podem descer com você.** Ganhe a confiança da pessoa e chame: *"Vem comigo para o Labirinto?"*. Nem todo mundo luta, e quem luta só aceita se confiar em você.
- **A Guilda dos Exploradores aluga mercenários** para uma única expedição.
- Máximo de **2 companheiros**. Eles entram nos covis com você, têm a própria vida e se recuperam na cidade.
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
- **Se passar do limite:** um caçador de espíritos vem atrás de você, sozinho, e apara golpe repetido. Vença e a Ordem te deixa em paz por um tempo.

## Essências e maestria

- **Essências**: um monstro vencido às vezes deixa a dele; se ele não te acertou nenhuma vez, deixa sempre. Ela dá atributos (bons e ruins), uma passiva e um poder.
- **A cor decide o poder:** rubra ataca, azul protege, verde move. O corpo aguenta de 1 a 5, e as três primeiras da lista vão para as teclas 1, 2 e 3.
- **Marcas** (Brasa, Geada, Sangue, Som, Pedra, Breu): duas ou três iguais despertam efeitos.
- **Cada uma cresce de um jeito.** O **Rói-Pedra** come pedras mágicas e evolui, e **25% do que ganhou fica no corpo** mesmo depois de apagada na Capela do Esquecimento.
- **Vivência**: monstro novo ensina muito, repetido ensina pouco. Ficar mais forte **não cura**.
- **Pedras mágicas**: o dinheiro do jogo. Não existe compra com dinheiro de verdade.
- **Maestria**: o quanto você domina a arma. As ilusões do Campo de Treino ensinam **até a metade**.

## Dicas

- Investigue 3 pistas diferentes antes de dizer seu nome.
- Primeiro dia: pergunte onde fica a Biblioteca, compre o livro em branco e leia o *Tratado sobre o Portal*.
- Pergunte ao guarda do Portal quando ele abre, e anote.
- Na luta, olhe primeiro e bata depois.
- Difícil demais? As ajudas estão na pausa. Não há vergonha nisso.
- Não fale do seu mundo perto de estranhos.
- Volte para a cidade com a vida baixa: **não existe segunda chance**.

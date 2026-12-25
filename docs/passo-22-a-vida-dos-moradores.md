# Passo 22: a vida dos moradores

Até aqui, a vila parava quando o doutor não olhava. Agora ela vive: os moradores trabalham na rua, conversam, brigam, namoram, casam, têm filhos, engordam, emagrecem, envelhecem, morrem e vão embora. As casas vazias recebem gente de fora, com outro sotaque e outra religião.

## O que você vê no jogo

| Onde | O que acontece |
|---|---|
| Na rua, de manhã e de tarde | Até oito pessoas trabalham (quatro no celular): Firmino martela, Rita lava, Bastião cava, Belmira vende, Luzia ensina. Quem está ali muda de um dia para o outro. |
| Perto de duas pessoas paradas | Elas conversam em voz alta, uma fala de cada vez, com legenda. Concordar aproxima as duas. Discordar afasta. |
| Na conversa com qualquer morador | "Perguntar o que anda doendo", uma vez por dia. A resposta muda se a pessoa está de luto, grávida, recém-casada ou brigada. |
| Na praça | Um bate-boca, que você pode apartar, tomar partido ou deixar. |
| Na capela | Um casamento. |
| No cemitério | Um velório, e depois a cruz com o nome. |
| Na saída da vila | Alguém com a trouxa pronta, que você pode convencer a ficar. |
| Na porta de uma casa que estava vazia | Um morador novo. |
| Ao lado da capela | O livro da vila: novidades, quem mora aqui e quem já se foi. |

## Os dez que podem chegar

| Quem | De onde | O que traz |
|---|---|---|
| Beppe Rossi | Calábria, na Itália | católico, devoto de São Francisco de Paula; põe manjericão em tudo e canta enquanto trabalha |
| Dona Chiquinha do Serro | Serro, em Minas Gerais | católica, da irmandade do Rosário; faz queijo e só fecha negócio depois do café |
| Mestre Bilal | Salvador, na Bahia, filho de malês | muçulmano, reza cinco vezes por dia; veste branco na sexta-feira e não come porco nem bebe cachaça |
| Dona Ifigênia | Cachoeira, no Recôncavo da Bahia | do candomblé, filha de Oxum; usa branco na sexta-feira e nunca começa um tabuleiro sem pedir licença |
| Seu Jacó Benchimol | Tânger, no Marrocos, pelo Pará | judeu, guarda o sábado; acende duas velas na sexta e não negocia no sábado |
| Dona Genoveva Prates | Bagé, no Rio Grande do Sul | espírita, lê Allan Kardec; toma mate quente ao meio-dia, debaixo de sol |
| Mister Reed | Cardiff, no País de Gales | protestante, lê a Bíblia em voz alta; mede tudo e toma chá às cinco, com quarenta graus |
| Dona Jaci Kariri | serra dos Kariri, no Ceará | da ciência da Jurema e dos encantados; fuma cachimbo para limpar a casa e só tira barro na lua certa |
| Seu Manuel Padeiro | Trás-os-Montes, em Portugal | não vai à missa, é livre-pensador; acende o forno às três da manhã e discute política com a massa |
| Dona Zoraide | de toda parte, do povo calon | devota de Nossa Senhora; não dorme sem ver o céu e tem sempre uma cadeira a mais na mesa |

O sotaque está na gravação. O programa de voz transforma o texto em símbolos de som, e uma lista em `ferramentas/vozes.json` troca alguns. No de Portugal, o "s" do fim da palavra vira "ʃ" (o som de "x" em "xícara"). É uma aproximação feita por computador, e não a fala de uma pessoa de lá.

## Onde está cada coisa

| Arquivo | O que faz |
|---|---|
| `regras/vida.gd` | As contas. Não desenha nada, por isso dá para testar sem abrir o jogo. |
| `vila/vida.gd` | O que se vê: bonecos, ferramentas, encontros e o livro. |
| `textos/vida.json` | Quem é cada um, as opiniões, a dor e as falas. |
| `Partida.povo` | O que mudou nesta partida. Vai junto quando o jogo é salvo. |

## O tempo: uma noite vale uma quinzena

Uma gravidez de nove meses levaria 270 noites. Ninguém veria o fim. Por isso cada noite dormida conta como 15 dias de vida:

```
9 meses = 18 quinzenas = 18 noites
1 ano   = 24 quinzenas
```

A idade é a exceção: ela segue a folhinha do jogo, e é o ano de agora menos o ano em que a pessoa nasceu. Quando a história pula de 1880 para 1885, passam todas as quinzenas desse intervalo de uma vez.

```gdscript
var quinzenas := maxi(1, floori((p.data - int(povo.ate)) / float(DIAS_POR_QUINZENA)))
```

1. `p.data` é o dia de hoje, contado em número. `povo.ate` é o dia até onde a vida já foi calculada. A diferença são os dias que passaram.
2. `/ float(...)` divide por 15 com casas decimais. Sem o `float`, a divisão de dois inteiros já jogaria a sobra fora.
3. `floori` arredonda para baixo: 47 dias são 3 quinzenas completas.
4. `maxi(1, ...)` fica com o maior dos dois. De uma noite para outra passa 1 dia, e 1 ÷ 15 daria zero. Assim, vale no mínimo uma.

## Morrer: a lei de Gompertz

Em 1825, Benjamin Gompertz notou que o risco de morrer de um adulto **se multiplica** pelo mesmo número a cada ano, em vez de somar. Crescimento assim se chama exponencial, o mesmo dos juros compostos:

```
risco por ano = 0,004 × e^(0,075 × (idade − 30))
```

- `0,004` é o risco aos 30 anos: 4 em cada mil.
- `e` é um número fixo, perto de 2,718. Elevar `e` a 0,075 dá 1,078. Ou seja, o risco cresce 7,8% a cada aniversário.
- `idade − 30` são os anos de "juros" que já correram.

| Idade | Conta | Risco no ano |
|---|---|---|
| 30 | 0,004 × e^0 = 0,004 × 1 | 0,4% |
| 50 | 0,004 × e^1,5 = 0,004 × 4,48 | 1,8% |
| 70 | 0,004 × e^3 = 0,004 × 20,09 | 8,0% |

**Em quantos anos o risco dobra?** Queremos `e^(0,075 × t) = 2`. O logaritmo natural (`ln`) desfaz o `e`: `0,075 × t = ln 2 = 0,693`. Então `t = 0,693 ÷ 0,075 ≈ 9,2` anos.

Os números 0,004 e 0,075 foram escolhidos para o jogo. A forma da curva é a de Gompertz, mas ela não foi ajustada a dados do Ceará daquela época.

### Do ano para a quinzena

O jogo sorteia por quinzena. Parece que bastaria dividir por 24, mas não: para chegar vivo ao fim do ano, é preciso escapar 24 vezes **seguidas**. Chances seguidas se multiplicam:

```
(chance de escapar da quinzena)^24 = chance de escapar do ano
```

Para isolar a quinzena, tira-se a raiz de grau 24, que é o mesmo que elevar a 1/24:

```gdscript
return 1.0 - pow(1.0 - risco_por_ano(anos), 1.0 / QUINZENAS_POR_ANO)
```

1. `1.0 - risco_por_ano(anos)`: a chance de escapar do ano. Aos 70, 1 − 0,080 = 0,920.
2. `pow(..., 1.0 / 24)`: a raiz de grau 24. Dá 0,99652, a chance de escapar de uma quinzena.
3. `1.0 - ...`: o contrário de escapar. Dá 0,0035, ou 3,5 em mil.

Quem a história ainda precisa não morre nem vai embora, e quem está doente, na fila ou com um favor pendente também espera.

## Gostar um do outro: o cosseno

Cada morador tem três opiniões, de −2 (contra) a 2 (a favor): sobre a igreja, o coronel e a ciência. Três números juntos são uma flecha no espaço. Se duas flechas apontam para o mesmo lado, as pessoas combinam.

O **cosseno** do ângulo entre elas mede isso: 1 é o mesmo lado, 0 é sem relação e −1 é o lado contrário.

```
cosseno = (u · v) ÷ (tamanho de u × tamanho de v)
```

Com Rita (1, −2, 1) e Juca (1, −1, 1):

1. `u · v` é o produto escalar: multiplica posição com posição e soma. 1×1 + (−2)×(−1) + 1×1 = 1 + 2 + 1 = **4**.
2. O tamanho vem de Pitágoras. Rita: √(1 + 4 + 1) = √6 ≈ 2,449. Juca: √(1 + 1 + 1) = √3 ≈ 1,732.
3. 4 ÷ (2,449 × 1,732) = 4 ÷ 4,243 ≈ **0,943**.
4. O jogo multiplica por 60, o teto: laço ≈ **57**. Acima de 40, dois solteiros podem começar a namorar.

Com Luzia (−1, −2, 2) e Quitéria (2, 0, −2) dá −6 ÷ (3 × 2,828) ≈ −0,707, e laço −42. Abaixo de −35, os dois podem brigar na rua.

É a mesma conta que sistemas de busca e de recomendação usam para dizer se dois textos ou dois clientes são parecidos.

## Peso e laços: puxar de volta e tropeçar

O peso muda um pouco a cada quinzena:

```gdscript
dela.peso + VOLTA_DO_PESO * (peso_pedido(p, id) - dela.peso) + dado.randfn(0.0, BALANCO_DO_PESO)
```

1. `peso_pedido - dela.peso` é a distância entre o corpo de hoje e o corpo que a vida pede. Seca e luto pedem menos. Casamento e anos de chuva pedem mais.
2. `VOLTA_DO_PESO * ...`: anda 8% dessa distância. Sobram 92%. Depois de duas quinzenas sobram 0,92 × 0,92 ≈ 85%. A metade se vai em cerca de 8.
3. `randfn(0.0, 0.012)`: um tropeço ao acaso, da curva do sino (a distribuição normal), com média 0 e desvio padrão 0,012. Dois terços dos tropeços ficam entre −0,012 e 0,012.

Em estatística isto é um processo autorregressivo de ordem 1, o AR(1). Ele nunca foge para o infinito, porque a puxada cresce com a distância. O balanço típico em torno do alvo é `0,012 ÷ √(1 − 0,92²) ≈ 0,031`. Modelos de taxa de juros usam a mesma ideia, com o nome de reversão à média.

Os laços fazem igual: andam 10% do caminho até a afinidade de ideias, com tropeços de desvio 5.

### Dois limites em vez de um

Se "brigaram" fosse notícia sempre que o laço cruzasse −35, um laço que treme entre −34 e −36 seria notícia toda noite. Por isso a rixa **começa** em −35 e só **acaba** quando volta a 0. Essa técnica se chama histerese, e é a mesma do termostato da geladeira.

## Como os braços se mexem

Cada trabalho é uma linha na tabela `POSES`, e o movimento é um seno:

```gdscript
dele.fase += delta * float(pose.ritmo)
var onda := sin(dele.fase)
```

1. `delta` são os segundos desde o último quadro. Multiplicar por ele deixa o gesto na mesma velocidade em computador rápido ou lento.
2. `sin` transforma um número que só cresce num vaivém entre −1 e 1.
3. O ombro fica em `ângulo parado + balanço × onda`. Se o balanço é 34 graus, o martelo sobe e desce 34 para cada lado.
4. O outro braço recebe `-onda`: um vai enquanto o outro volta.

A mais de 48 metros, ninguém se mexe, e no celular trabalham quatro pessoas por vez em vez de oito. O jogo não gasta conta com o que você não vê.

## Conferir você mesmo

```
godot --headless --path . --script res://testes/testar.gd
godot --headless --path . --fixed-fps 60 --script res://testes/jogar_vida.gd
```

O primeiro refaz as contas deste texto e vive dez vilas diferentes por 160 noites cada uma, com pulos de ano. Depois de cada noite ele procura o que nunca pode acontecer: casa com dois donos, alguém casado com quem já morreu, fila do consultório com quem foi embora, ou a história sem um personagem de que precisa.

O segundo joga: encontra cada trabalhador, ouve uma conversa, aparta brigas, vai ao casamento e ao velório, recebe os dez moradores novos e folheia o livro.

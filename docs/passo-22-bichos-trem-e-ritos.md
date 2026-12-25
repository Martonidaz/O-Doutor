# Passo 22: bichos, trem e ritos, linha a linha

Cada animal agora tem dono, fome, gênio e lembrança do que você fez. Há bichos que atacam, um carro de boi, uma jangada, um trem, e as casas de fé se reúnem em dia e hora certos.

## O que há de novo e onde achar

| O quê | Onde ou como |
|---|---|
| Dono de cada animal | chegue perto do animal e aperte E: dá para pedir, alugar, comprar ou vender |
| Cuidar do que é seu | E ao lado do animal: comida, carinho, escova |
| Carinho nos outros | E perto de cachorro, gato, bode, ovelha ou porco: ele aceita, recusa ou morde |
| Corisco, o cavalo bravo | no curral. Pede montaria nível 3, ou nível 2 com animais nível 3 |
| Onças | nas duas pontas do mato entre Serra Dourada e o rio. Avançam a 7 metros |
| Cobras, caititus, raposas, tatus e veados | pelo mato, da estrada de Pedra Branca em diante |
| Carro de boi | Serra Dourada, de Seu Crispim |
| Jangada | na praia de Fortaleza, de Mestre Libânio |
| Trem | estações em Barra das Almas e Fortaleza; em 1882 a linha chega a Serra Dourada |
| Trilhos e estações no mapa | tecla Tab |

### Quando cada casa se reúne

| Rito | Dia | Horas |
|---|---|---|
| Missa na capela e missa da Sé | domingo | até as 14 h |
| Culto na casa dos crentes | domingo | o dia todo |
| Sessão da mesa | terça | a partir das 17h30 |
| Oração na casa do alufá | sexta | até as 14 h |
| Velas | sexta | a partir das 14 h |
| Toque no terreiro e toré na aldeia | sábado | a partir das 17h30 |

Quem chega bêbado dá vexame e perde honra e fama. No terreiro, uma noite em cada cinco a polícia aparece.

## O que é verdade e o que é do jogo

A Estrada de Ferro de Baturité existiu, e a estação de Baturité foi inaugurada em 2 de fevereiro de 1882. A cartilha da Secretaria da Cultura do Ceará diz que a ferrovia foi feita com a força de trabalho de retirantes, em condições de exploração ([fonte](https://www.secult.ce.gov.br/wp-content/uploads/sites/43/2026/01/Colecao-Historias-Ferroviarias-Cartilha-Estacao-de-Baturite.pdf)). As cidades do jogo, o traçado, o preço e o chefe da estação são inventados. Os ritos são retratos curtos, escritos com respeito e sem fonte conferida um por um: não use como descrição de nenhuma religião.

## A matemática, do zero

### 1. Dois sorteios em seguida

Chance é um número de 0 a 100. O computador sorteia um número nessa faixa e, se ele for menor que a chance, aconteceu.

O carinho tem **dois** sorteios. Primeiro: ele deixa?

`100 − arisco + 15 × (nível − 1) + amizade ÷ 2`

Só se ele não deixar vem o segundo: ele avança?

`bravo − 10 × (nível − 1) − amizade ÷ 2`

Corisco tem arisco 60 e bravo 55. Veja o mesmo carinho em dois momentos:

| | Nível 1, amizade 0 | Nível 3, amizade 30 |
|---|---|---|
| aceita | 100 − 60 = **40%** | 100 − 60 + 30 + 15 = **85%** |
| não aceita | 60% | 15% |
| avança, se não aceitou | 55% | 55 − 20 − 15 = 20% |
| **coice no total** | 0,60 × 0,55 = **33%** | 0,15 × 0,20 = **3%** |
| só vira a cara | 0,60 × 0,45 = 27% | 0,15 × 0,80 = 12% |

Para saber a chance de duas coisas acontecerem **em seguida**, multiplica-se. Os 55% só valem dentro dos 60% em que ele recusou: isso é **probabilidade condicional**. Para conferir, some os três fins possíveis: 40 + 33 + 27 = 100. Se não der 100, faltou um caso.

É a mesma conta de risco de crédito: chance de atrasar × chance de não pagar **depois de** atrasar.

### 2. A polícia no terreiro: contar pelo contrário

A chance de batida é 20% por noite. Qual a de haver **pelo menos uma** em cinco sábados? Não é 20 × 5 = 100%. O caminho fácil é calcular o contrário:

1. uma noite sem polícia: 1 − 0,20 = 0,80;
2. cinco noites seguidas sem polícia: 0,80 × 0,80 × 0,80 × 0,80 × 0,80 = 0,328;
3. pelo menos uma batida: 1 − 0,328 = **0,672**, ou 67%.

### 3. Fome: uma soma com teto

A fome vai de 0 (satisfeito) a 100. O cavalo começa em 20 e soma 20 por noite:

| Noites sem comida | Fome | O que acontece |
|---|---|---|
| 0 | 20 | nada |
| 2 | 60 | passou de 50: ele pede comida |
| 3 | 80 | enfraquece e anda a 0,7 da velocidade |
| 4 | 100 | perde 15 de amizade, e mais 15 a cada noite |

Depois da quarta noite a fome não passa de 100: `mini(100, fome + cresce)` escolhe o menor dos dois. Isso é um **teto**. O `maxi(0, fome − 60)` da comida é o contrário, um **piso**.

Com a amizade em −45, o animal comprado foge. De 0, são três noites de barriga vazia (−15, −30, −45). O Alazão se magoa, mas nunca vai embora. Depois da seca, em 1880, há capim, e a fome cresce a metade.

### 4. A roda e o chão

Quando uma roda anda sem escorregar, o pedaço de borda que encosta no chão é igual ao caminho andado. Medido em **radianos**, o ângulo é:

`ângulo = distância ÷ raio`

Um radiano é o ângulo em que o pedaço de borda tem o tamanho do raio. A volta inteira tem 2π ≈ 6,28 radianos, ou 360 graus, então 1 radiano ≈ 57,3 graus.

A roda do carro de boi tem raio de 0,68 m. Andando 1 metro:

1. 1 ÷ 0,68 = 1,47 radiano;
2. 1,47 × 57,3 = **84 graus**, quase um quarto de volta.

A volta inteira anda 6,28 × 0,68 = 4,27 metros.

### 5. O trem que arranca e freia: 3t² − 2t³

Se o trem andasse sempre igual, sairia e pararia de supetão. Primeiro se transforma o tempo num número **t** de 0 (saída) a 1 (chegada). Depois a curva diz que parte do caminho já foi:

| t | 3t² | 2t³ | caminho feito |
|---|---|---|---|
| 0 | 0 | 0 | 0% |
| 0,1 | 0,03 | 0,002 | 2,8% |
| 0,25 | 0,1875 | 0,03125 | 15,6% |
| 0,5 | 0,75 | 0,25 | 50% |
| 0,9 | 2,43 | 1,458 | 97,2% |
| 1 | 3 | 2 | 100% |

No primeiro décimo do tempo ele anda só 2,8% do caminho. A velocidade é a **derivada**, que mede o quanto o caminho muda a cada instante: 6t − 6t². Confira nas pontas e no meio:

- t = 0: 0 − 0 = 0, parado;
- t = 0,5: 3 − 1,5 = **1,5**, uma vez e meia a média;
- t = 1: 6 − 6 = 0, parado de novo.

Como o meio é 1,5 vez a média, a média é a velocidade do meio dividida por 1,5, ou seja, dois terços dela. De Barra das Almas (z = 398) a Fortaleza (z = 521) são 123 metros. Com 14 m/s no meio, a média é 9,33 m/s, e a viagem dura 123 ÷ 9,33 ≈ **13 segundos**.

### 6. A dança em roda: seno e cosseno

Num círculo de raio 1, para cada ângulo, o seno diz o quanto você está para o lado e o cosseno, o quanto está para a frente. Vezes o raio, dá o lugar no chão:

`lado = seno(ângulo) × raio` e `frente = cosseno(ângulo) × raio`

São 9 lugares, 8 pessoas e você, então cada um fica a 360 ÷ 9 = **40 graus** do vizinho. O segundo lugar, com raio de 2,6 m:

- lado: seno de 40° = 0,643; × 2,6 = 1,67 m;
- frente: cosseno de 40° = 0,766; × 2,6 = 1,99 m.

Pitágoras confere: 1,67² + 1,99² = 2,79 + 3,96 = 6,75, e a raiz é 2,6, o raio.

Para a roda girar, soma-se ao ângulo um pedaço que cresce com o tempo: uma volta a cada 14 segundos. Cada pessoa anda 6,28 × 2,6 ÷ 14 ≈ 1,17 metro por segundo, um passo tranquilo.

## O código

### `regras/bichos.gd`

| Linha | O que faz |
|---|---|
| `const JEITO` | uma linha por espécie: arisco, bravo, dano, fome, custo da comida e quanto cada agrado vale |
| `const GENIO` | o que é só de um bicho, como Corisco |
| `JEITO.get(tipo, {...}).merged(GENIO.get(nome, {}), true)` | junta as duas fichas; o `true` manda a segunda valer quando as duas dizem coisas diferentes |
| `if not partida.bichos.has(nome)` | a ficha só nasce quando você mexe com o bicho, e a partida guardada fica pequena |
| `if not ja in partida.feito_hoje` | cada agrado conta uma vez por dia: repetir não compra amizade |
| `partida.corpo.randf() * 100 < chance` | o sorteio da seção 1 |

### `regras/posse.gd`

| Linha | O que faz |
|---|---|
| `const LISTA` | os oito que têm dono: preço, aluguel, nível que exige e pasto |
| `pode_usar(id, partida)` | é seu **ou** está emprestado |
| `a_venda`, `comprar`, `vender`, `meus` | as quatro portas que a loja usa, sem conhecer o resto |
| `if "pediu:" + id in partida.feito_hoje` | um pedido por dia para cada animal |
| `partida.emprestados.clear()` | de noite, tudo volta para o dono |
| `partida.posses.duplicate()` | percorre uma cópia, porque o laço pode apagar itens da lista de verdade |

### `regras/trem.gd` e `vila/trem.gd`

| Linha | O que faz |
|---|---|
| `lerpf(de, para, t * t * (3.0 - 2.0 * t))` | a curva da seção 5; pôr t² em evidência poupa multiplicações |
| `clampf(t, 0.0, 1.0)` | prende t entre 0 e 1 e o trem não passa da estação |
| `ESTACOES[i].cidade < partida.cidades_abertas` | o trem não serve de atalho para cidade fechada |
| `eixo.rotation.x += passo / raio` | a conta da seção 4, com o passo de um quadro |
| `bufo.pitch_scale` | o som acelera junto com o trem |

### `regras/ritos.gd` e `vila/ritos.gd`

| Linha | O que faz |
|---|---|
| `const LISTA` | casa, dia, horas e efeito de cada rito |
| `e_agora(id, data, hora)` | três condições ao mesmo tempo: o dia, já começou, ainda não acabou |
| `como_foi(...)` | decide entre "bem", "vexame" e "batida"; recebe o sorteio pronto, e por isso o teste escolhe o número |
| `sin(angulo)`, `cos(angulo)` | a roda da seção 6 |

### `vila/carro.gd`

O carro de boi e a jangada **herdam** do cavalo (`extends`): montar, apear e carregar já vêm prontos, e o arquivo só diz o que é diferente, que são as rodas, a vela e o som.

## Os testes

```
godot --headless --path . --script res://testes/testar.gd
godot --headless --path . --fixed-fps 60 --script res://testes/jogar_animais.gd
```

O segundo pede, aluga, compra e alimenta os animais, leva mordida, viaja de trem e participa dos ritos. Com `-- trem` no fim, joga só aquela parte. As outras são `donos`, `bichos` e `ritos`.

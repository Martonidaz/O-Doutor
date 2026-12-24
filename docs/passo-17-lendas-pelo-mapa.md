# Passo 17: lendas pelo mapa inteiro, linha a linha

As oito primeiras lendas ficavam em Olho d'Água. Agora há mais sete, uma em cada canto do mapa, da primeira porteira até Serra Dourada. Este passo continua o [passo 15](passo-15-as-lendas.md).

> **Aviso:** a tabela abaixo entrega as surpresas. Para descobrir jogando, converse com quem está na estrada e leia o caderno das lendas. A última página dele diz quantas faltam e onde perguntar.

## Quem conta, quando aparece e o que rende

| Ser | Quem conta | Onde e quando aparece | Item raro e o que ele faz |
|---|---|---|---|
| Moça da estrada | Seu Zeferino, tropeiro, depois da primeira porteira | na estrada antes de Pedra Branca, de noite, se você levar o cavalo | xale: a pé, 1,1 vez mais rápido |
| Papa-Figo | Donana, rendeira, em Pedra Branca | na rua de Pedra Branca, de noite, sem chuva | saco: cada preparo de doses rende 1 a mais |
| Mãe-da-lua | Mestre Quirino, no lajedo | no lajedo, noite de lua clara, sem chuva | pena: 16% de chance de milagre, e não 8% |
| Cabra Cabriola | Seu Anselmo, no arraial | nas quatro portas do arraial, de noite | chocalho: cada conversa rende 1 ponto a mais de oratória |
| Corpo-seco | Zabelê, vaqueiro, depois da segunda porteira | no mato a oeste da estrada, das 16h30 em diante e de noite | terra: uma mentira descoberta tira um terço da fama, e não metade |
| Mãe do ouro | Tia Bernarda, na mina | na mina, noite de lua fraca, sem chuva | peso: cada paciente curado paga 1 moeda a mais |
| Labatut | Mestra Amália, em Serra Dourada | no mato a oeste de Serra Dourada, de noite | botão: a suspeita sobe um quarto a menos |

1. Quirino, Anselmo e Bernarda contam a lenda depois da conversa do dia. Os outros quatro contam na hora, e só ficam na rua de dia.
2. O minimapa mostra um ponto azul-claro em quem ainda tem causo para contar, ou quer saber como foi.
3. Alguns seres têm um jeito próprio de chegar perto. O Labatut investe contra quem corre. O corpo-seco anda quando a câmera não o vê. A mãe-da-lua só abre os olhos para quem fica parado.
4. Na Cabriola e no Labatut, a escolha que dá o item depende de convencer. Se falhar, dá para tentar na noite seguinte.

## Onde está cada parte

| Arquivo | O que mudou |
|---|---|
| `regras/folclore.gd` | As sete condições novas, a luz da lua e o voo da mãe do ouro. |
| `regras/lugares.gd` | Onde ficam os quatro contadores, e o mato aberto em cada encontro. |
| `regras/partida.gd` e `vila/jogador.gd` | Os itens novos, um em cada conta. |
| `vila/seres.gd` | O corpo e o jeito dos sete. |
| `vila/folclore.gd` | Os contadores, a segunda prateleira e a viagem com a moça. |
| `textos/folclore.json` | Falas, escolhas e pistas. |

## A matemática, do zero

### 1. Quanto da lua está aceso?

A mãe-da-lua quer noite clara, e a mãe do ouro quer noite escura. Para isso não basta saber se a lua é cheia. É preciso um número entre 0 (nova) e 1 (cheia).

```gdscript
static func luz_da_lua(data: int) -> float:
	return (1.0 - cos(TAU * idade_da_lua(data) / MES_DA_LUA)) / 2.0

static func lua_clara(data: int) -> bool:
	return luz_da_lua(data) >= 0.5
```

1. `idade_da_lua(data) / MES_DA_LUA` diz que parte do ciclo já passou: 0 na lua nova, 0,5 na cheia.
2. `TAU` é uma volta completa em radianos, 2π, o mesmo que 360 graus. A multiplicação transforma a parte do ciclo em ângulo.
3. `cos` é o cosseno. Ele vale 1 em 0 grau, 0 em 90 graus e −1 em 180 graus.
4. `1.0 - cos(...)` vira isso ao contrário: 0 na nova e 2 na cheia.
5. Dividir por 2 encolhe o resultado para caber entre 0 e 1.
6. `>= 0.5` é meia-lua ou mais.

| Noite | Idade da lua | Ângulo | Cosseno | Luz |
|---|---|---|---|---|
| 3 de abril de 1878 | 1,26 dia | 15 graus | 0,96 | (1 − 0,96) ÷ 2 = **0,02** |
| quarto crescente | 7,38 dias | 90 graus | 0 | (1 − 0) ÷ 2 = **0,50** |
| 17 de abril de 1878 | 15,26 dias | 186 graus | −0,99 | (1 + 0,99) ÷ 2 = **1,00** |

O cosseno passa metade da volta abaixo de zero e metade acima. Então metade das noites é de uma, e metade é da outra. O teste conta 3.000 noites seguidas e confere que a parte clara fica entre 49% e 51%.

### 2. Como a mãe do ouro voa?

```gdscript
static func voo(de: Vector3, para: Vector3, parte: float, altura: float) -> Vector3:
	return de.lerp(para, parte) + Vector3.UP * altura * 4.0 * parte * (1.0 - parte)
```

1. `parte` vai de 0 (saiu do chão) a 1 (chegou ao outro pouso).
2. `de.lerp(para, parte)` é o ponto do caminho reto entre os dois lugares. Com 0,5, é o meio.
3. `parte * (1.0 - parte)` vale 0 nas duas pontas, porque um dos números é zero.
4. No meio, 0,5 × 0,5 = 0,25. É o maior valor possível, e por isso a conta multiplica por 4: 4 × 0,25 = 1.
5. `altura` diz quantos metros é esse 1. Aqui são 9.

| parte | 4 × parte × (1 − parte) | altura em metros |
|---|---|---|
| 0 | 0 | 0 |
| 0,25 | 4 × 0,25 × 0,75 = 0,75 | 6,75 |
| 0,5 | 1 | 9 |
| 1 | 0 | 0 |

Essa curva se chama **parábola**. É também o caminho de uma pedra jogada para cima e para o lado.

### 3. Como o corpo-seco sabe que você não está olhando?

A câmera só enxerga o que cabe dentro de uma pirâmide deitada, com a ponta no olho dela. Em inglês, essa forma se chama *frustum*.

```gdscript
if camera.is_position_in_frustum(global_position + Vector3.UP) or camera.is_position_in_frustum(global_position + Vector3.UP * 2.0):
	return
```

1. `is_position_in_frustum` confere se um ponto está do lado de dentro das seis faces da pirâmide.
2. O jogo testa dois pontos, a 1 e a 2 metros do chão: a barriga e a cabeça.
3. Se um deles aparece, `return` sai da função, e ele não anda.
4. Uma parede no meio não conta: a pirâmide atravessa tudo.

### 4. Quantas noites até convencer o Labatut?

Com 55% de chance por noite, a chance de falhar é 45%. Para falhar duas noites seguidas, as chances se multiplicam: 0,45 × 0,45 = 0,20.

| Noites tentadas | Chance de ainda não ter conseguido | Chance de já ter conseguido |
|---|---|---|
| 1 | 0,45 | 55% |
| 2 | 0,45² = 0,20 | 80% |
| 3 | 0,45³ = 0,09 | 91% |

Em média, são 1 ÷ 0,55 = **1,8 noite**. Contar tentativas até o primeiro acerto é a **distribuição geométrica**.

### 5. A pena funciona mesmo, ou foi sorte?

O teste sorteia 1.000 casos perdidos, com e sem a pena.

1. O esperado é a chance vezes os casos: 1.000 × 0,08 = 80 sem ela, e 1.000 × 0,16 = 160 com ela.
2. O resultado nunca cai exatamente no esperado. O **desvio padrão** diz quanto ele costuma se afastar: √(n × p × (1 − p)).
3. Sem a pena: √(1.000 × 0,08 × 0,92) = √73,6 ≈ 8,6.
4. Com a pena: √(1.000 × 0,16 × 0,84) = √134,4 ≈ 11,6.
5. O teste aceita 80 ± 30 e 160 ± 40, mais de três desvios para cada lado. Uma conta certa quase nunca reprova, e as duas faixas (50 a 110 e 120 a 200) não se tocam.

## Por que os seres de longe não pesam no celular

Um ser só ganha corpo quando você está a menos de 110 metros do lugar dele, e só some depois de 140. Se os dois números fossem iguais, ele piscaria quando você ficasse na divisa. Essa folga se chama **histerese**, a mesma ideia de um termostato.

Medi seis lugares, em duas direções, no modo celular, à noite, com e sem os quinze seres. O pior caso ficou em 771 desenhos por quadro, abaixo do limite de 1.000 do jogo. O maior acréscimo foi de 65 desenhos, em Pedra Branca. A medida é do número de desenhos, e não foi feita num celular de verdade.

## O que vem da tradição e o que é do jogo

| Ser | Da tradição | Inventado para o jogo |
|---|---|---|
| Moça da estrada | a moça de branco que pede carona e some | o médico que não veio, o cavalo e o xale |
| Papa-Figo | o velho do saco, e a crença de que fígado de criança curava a doença dele | ele ser só um doente expulso, a sineta e a boneca |
| Mãe-da-lua | o urutau, pássaro de olhos amarelos que parece um toco e canta triste, ligado a uma moça que perdeu o amor | o noivo da pedreira |
| Cabra Cabriola | imita a voz da mãe para entrar nas casas. O registro é de Pernambuco e estados vizinhos | ela rouca, procurando um médico |
| Corpo-seco | o morto que nem Deus, nem o diabo, nem a terra aceitam | os quarenta retirantes, e ele só andar sem ser visto |
| Mãe do ouro | a bola de fogo, ou mulher de cabelo dourado, que mostra onde há ouro | a balança e o peso |
| Labatut | o gigante de um olho só, do Ceará e do Rio Grande do Norte | ele escutar só quem corre, e ainda esperar ordens |

1. Pedro Labatut existiu. Era um general francês, e esteve no Ceará entre 1832 e 1833, contra a revolta de Pinto Madeira. A memória da violência dele virou monstro.
2. "Mal de lázaro" era o nome popular da hanseníase. Em 1878 não havia cura. O médico norueguês Hansen tinha visto a bactéria em 1873. Hoje a doença tem cura, e o tratamento é gratuito no SUS.

Fontes: [Labatut](https://www.portalsaofrancisco.com.br/folclore/labatut), [moça de branco](https://www.portalsaofrancisco.com.br/folclore/moca-vestida-de-branco), [Papa-Figo](https://www.todamateria.com.br/papa-figo/), [corpo-seco](https://www.todamateria.com.br/corpo-seco/), [mãe do ouro](https://www.todamateria.com.br/mae-de-ouro/) e [Cabra Cabriola](https://en.wikipedia.org/wiki/Cabra_cabriola). As datas da hanseníase são de conhecimento geral, sem uma página conferida para este passo.

## Como testar

```
godot --headless --path . --script res://testes/testar.gd
godot --headless --path . --fixed-fps 60 --script res://testes/jogar_folclore.gd
```

O primeiro confere as contas e os textos. O segundo vive os quinze encontros. Para viver um só, use a variável `SO`, por exemplo `SO=labatut`.

## Para experimentar

1. Em `vila/seres.gd`, mude `INVESTIDA` de 5,2 para 6,5. Bento corre a 6. O que acontece quando você foge do Labatut?
2. Em `regras/folclore.gd`, troque `>= 0.5` por `>= 0.9`. Quantas noites por mês sobram para a mãe-da-lua? Conte antes na mão, com a fórmula.
3. Em `voo`, troque o `4.0` por `2.0`. Até que altura ela sobe agora, e por quê?

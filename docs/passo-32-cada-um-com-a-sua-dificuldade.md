# Passo 32: cada um com a sua dificuldade

Antes, quase todo mundo brigava com os mesmos números, e convencer o coronel era tão fácil quanto convencer o barbeiro. Agora cada pessoa e cada bicho tem uma **ficha**. Ela diz como ele luta, o quanto resiste a cada conversa e o que sai do bolso ou do couro.

| Arquivo | O que faz |
|---|---|
| `regras/dificuldade.gd` | as fichas das pessoas, os onze estilos de luta e as contas |
| `regras/feras.gd` | os bichos que atacam, o porte e a conversa com eles |
| `regras/despojos.gd` | o que cada bicho deixa, agora também pelo porte |
| `regras/partida.gd` | as chances escritas nos botões descontam a resistência da pessoa |
| `vila/gente.gd`, `vila/briga.gd` | usam a ficha durante a briga e deixam revirar os bolsos |
| `vila/bicho.gd`, `vila/feras.gd` | usam o porte e abrem a conversa com o bicho |
| `testes/testar_dificuldade.gd` | confere as contas e mostra os mais fáceis e os mais difíceis |
| `testes/jogar_dificuldade.gd` | briga, revira bolso e conversa com bicho, com a vila aberta |

## 1. A ficha de uma pessoa

```gdscript
"Firmino": {"luta": "touro", "forca": 3, "persuadir": 14, "convencer": 18,
	"mentir": 10, "intimidar": 20, "bolso": Vector2i(2, 7)},
```

- **`"Firmino"`**: a chave. É por ela que o jogo acha a ficha.
- **`"luta": "touro"`**: o estilo de luta, explicado na parte 2.
- **`"forca": 3`**: soma 3 na vida e aumenta o dano em três décimos.
- **`"persuadir"`, `"convencer"`, `"mentir"`, `"intimidar"`**: pontos que saem da sua chance. Persuadir vale no meio de uma briga, e convencer, numa conversa.
- **`"bolso": Vector2i(2, 7)`**: de 2 a 7 moedas, sorteadas na hora. `Vector2i` é um par de números inteiros.

Algumas fichas têm também `"leva"`, com coisas que vão para a despensa. Dona Cicuta, por exemplo, leva três ervas.

Um número negativo deixa a pessoa **mais fácil**. Florêncio, o barbeiro, tem `"convencer": -12`, porque concorda com o último que falou.

### A conta da chance

No primeiro dia a sua chance comum de convencer é 45%. A conta é uma subtração:

| Pessoa | Resistência | Conta | Chance |
|---|---|---|---|
| Florêncio | -12 | 45 - (-12) = 45 + 12 | 57% |
| uma pessoa neutra | 0 | 45 - 0 | 45% |
| Hermengarda | 18 | 45 - 18 | 27% |

Tirar um número negativo é o mesmo que somar. O código é este:

```gdscript
return maxi(5, chance - Dificuldade.resiste(Dificuldade.de(quem), "convencer"))
```

- **`Dificuldade.de(quem)`**: acha a ficha da pessoa.
- **`resiste(..., "convencer")`**: lê só o número de convencer.
- **`chance - ...`**: desconta da sua chance.
- **`maxi(5, ...)`**: fica com o maior dos dois. Assim a chance nunca cai abaixo de 5%.

O número do botão já traz o desconto. O que você lê é o que o dado usa.

## 2. Os onze estilos de luta

O estilo muda o que você precisa fazer para ganhar.

| Estilo | Vida | Dano | Aviso do golpe | Espera entre golpes | Jeito |
|---|---|---|---|---|---|
| murro | 0 | × 1,00 | 0,55 s | × 1,00 | o comum |
| touro | +2 | × 1,35 | 0,70 s | × 1,30 | lento e pesado |
| galo | -1 | × 0,80 | 0,45 s | × 0,75 | muitos golpes fracos |
| gato | -1 | × 0,90 | 0,45 s | × 0,90 | rápido e difícil de acertar |
| capoeira | 0 | × 1,10 | 0,48 s | × 0,90 | um golpe puxa o outro |
| encolhido | -1 | × 0,70 | 0,65 s | × 1,50 | vive de guarda fechada |
| faca | 0 | × 1,25 | 0,50 s | × 1,00 | golpe que dói |
| bengala | -1 | × 1,00 | 0,65 s | × 1,25 | anda devagar |
| matuto | +1 | × 1,10 | 0,62 s | × 1,10 | firme |
| manso | 0 | × 0,60 | 0,68 s | × 1,60 | bate pouco |
| moleque | -1 | × 0,70 | 0,42 s | × 0,70 | depressa e sem guarda |

O **aviso** é o tempo entre ele armar o golpe e bater. É nesse tempo que você se defende. No começo da briga, uma frase diz como ele luta.

### A conta da briga

```gdscript
"vida": int(estilo.vida) + int(ficha.forca) - roundi(2.0 * fraqueza),
"dano": float(estilo.dano) * (1.0 + POR_FORCA * int(ficha.forca)) * (1.0 - 0.4 * fraqueza),
```

- **`estilo.vida + ficha.forca`**: soma a vida do estilo com a força da pessoa.
- **`POR_FORCA`** vale 0,1: cada ponto de força muda o dano em um décimo.
- **`fraqueza`** vai de 0, com saúde, a 1, muito doente. `2.0 * fraqueza` tira até 2 de vida, e `1.0 - 0.4 * fraqueza` tira até 40% do dano.

Numa briga que dá 4 de vida a uma pessoa comum:

| | Firmino: touro, força 3 | Belarmino: encolhido, força -1 |
|---|---|---|
| Vida | 4 + 2 + 3 = **9** | 4 - 1 - 1 = **2** |
| Dano | 1,35 × (1 + 0,3) = **1,755** | 0,70 × (1 - 0,1) = **0,63** |

Firmino aguenta 4,5 vezes mais e bate quase três vezes mais forte (1,755 ÷ 0,63 ≈ 2,8).

A fraqueza dos doentes já está na conta, mas nenhum doente a traz ainda. Ela começa a valer quando o corpo dos personagens guardar esse número.

## 3. Quem não está na lista

Passantes e valentões sem nome também ganham uma ficha, **sempre a mesma** para a mesma pessoa. Quem a faz é um gerador de números:

```gdscript
static func sorteio(semente: int, qual: int) -> int:
	var n := absi(semente) % 2147483646 + 1
	for volta in qual + 4:
		n = n * 48271 % 2147483647
	return n
```

- **`semente`**: um número que vem da pessoa.
- **`absi(semente)`**: tira o sinal de menos.
- **`% 2147483646 + 1`**: `%` é o resto da divisão. O resto mais 1 fica entre 1 e 2147483646, e nunca dá zero. Zero não serve, porque zero vezes qualquer número é zero.
- **`for volta in qual + 4`**: repete a conta. Cada número da ficha usa uma quantidade diferente de voltas.
- **`n * 48271 % 2147483647`**: multiplica, divide e fica com o resto.

Com números pequenos dá para ver a ideia. Comece em 1, multiplique por 3 e fique com o resto da divisão por 7:

```
1 × 3 =  3, resto 3
3 × 3 =  9, resto 2
2 × 3 =  6, resto 6
6 × 3 = 18, resto 4
4 × 3 = 12, resto 5
5 × 3 = 15, resto 1
```

Saiu 3, 2, 6, 4, 5, 1: todos os números de 1 a 6, sem repetir e fora de ordem. Com os números grandes acontece o mesmo, só que a volta passa por mais de dois bilhões de números.

A primeira versão usava a função pronta `hash`. Medindo mil estranhos, saíram só 230 fichas diferentes. Com esta conta saíram mil.

## 4. Revirar os bolsos

Quem perde a briga e espera a sua decisão ganhou uma opção nova: **Revirar os bolsos dele**. Saem as moedas e as coisas da ficha. É roubo: custa honra, e quem vê pode contar. Quem foi roubado há pouco tempo está de bolso vazio por dez dias.

## 5. Os bichos que atacam

Dois bichos da mesma espécie não são mais iguais. De cada seis nomes sorteados, três são de porte comum, dois são mirrados e um é grande.

| Porte | Vida | Dano | Tamanho | Conversa |
|---|---|---|---|---|
| mirrado | -1 | × 0,75 | × 0,84 | 10 pontos mais fácil |
| comum | 0 | × 1,00 | × 1,00 | igual |
| grande | +2 | × 1,25 | × 1,18 | 12 pontos mais difícil |

O porte muda também o que ele deixa. Um caititu comum dá um couro e duas carnes; o grande dá quatro carnes, e o mirrado, uma.

### Conversar com bicho

Perto de um bicho bravo, a tecla **E** abre três jeitos de sair sem luta. Estes números são para o primeiro nível:

| Bicho | Espantar | Acalmar | Distrair com carne |
|---|---|---|---|
| Cascavel | não entende | 70% | não quer |
| Teiú | 70% | 25% | 55% |
| Caititu | 45% | 15% | 40% |
| Jacaré | 10% | 20% | 60% |
| Onça-parda | 50% | 10% | 55% |
| Onça-pintada | 20% | 5% | 45% |

- **Espantar** melhora com intimidação e com uma arma na mão.
- **Acalmar** e **distrair** melhoram com a habilidade de lidar com bichos. Distrair gasta uma carne da despensa, mesmo quando falha.
- Um bicho com metade da vida ou menos dá 20 pontos a mais.
- Se falhar, ele arma o bote na hora, e aquele jeito não serve de novo com o mesmo bicho.

Exemplo: espantar uma onça-parda grande, no primeiro nível e sem arma, dá 50 - 12 = **38%**. A mirrada dá 50 + 10 = **60%**. A grande ferida dá 38 + 20 = **58%**.

## 6. Mudar ou acrescentar

- **Pessoa nova**: uma linha em `GENTE`, em `regras/dificuldade.gd`. Sem a linha, ela ganha uma ficha de estranho.
- **Bicho novo que ataca**: uma linha em `LISTA` e uma em `CONVERSA`, em `regras/feras.gd`, e uma em `DEIXA`, em `regras/despojos.gd`.
- Para conferir: `ferramentas/rodar_testes.sh testar_dificuldade jogar_dificuldade`.

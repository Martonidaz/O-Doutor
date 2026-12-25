# Passo 20: casa, consultório, impostos, escambo e veículos, linha a linha

O doutor agora tem o que comprar, o que fazer, o que vender e o que dever.
Os preços e as taxas foram inventados para o jogo. Não são os impostos do Império nem os de hoje.

## Onde fica cada coisa

Três casas novas ficam no sul de Olho d'Água, antes da primeira porteira.

| Lugar | Quem atende | Para quê |
|---|---|---|
| Marcenaria | Mestre Jurandir | móveis, reformas do consultório, tintas, mudar móvel de canto |
| Coletoria | Seu Epaminondas | pagar imposto e comprar a escritura da casa |
| Engenho | Seu Inocêncio | insumos para bebidas e produtos, e quem compra o que você fez |

Também mudou o que já existia:

- **Todas as lojas** têm "Vender ou trocar o que é seu".
- **Selaria:** vende carroça, velocípede e charrete. Os animais aparecem ali quando a parte do mapa trouxer o arquivo `regras/posse.gd`.
- **Ferraria, botica, ourives e drogaria:** vendem lupa, martelo de reflexo, pinças, lampião de exame e microscópio. **Nesta versão eles ainda não mudam a consulta.** Quem dá o uso é o trabalho das doenças.
- **Bancada de casa:** "Fazer bebidas e produtos" e "Abrir a despensa".
- **Baú:** 3 roupas, 2 chapéus, um lenço, 2 lembranças e um lugar novo, o cabelo, com 5 jeitos.

## As regras em uma tabela

| Coisa | Conta |
|---|---|
| Conforto da casa | cada ponto é 1 de vida a mais ao acordar |
| Capricho do consultório | cada 10 pontos dão 1 de fama por manhã |
| Imposto | 10% do que entrou na semana, no mínimo 2, mais 3 se a casa é sua |
| Prazo | 4 dias |
| Atraso | multa de 10%, uma vez, e juros de 5% por dia |
| 5 dias de atraso | nome na porta: −4 honra, −4 fama, +15 suspeita |
| 10 dias de atraso | penhora: levam o dinheiro, depois os bens. Se faltar, +40 suspeita |
| Pagar em dia | +2 honra, +1 fama, −5 suspeita |
| Vender o que é seu | 50% do preço |
| Trocar o que é seu | vale 70% do preço |
| Vender o que você fez | cada unidade igual, no mesmo dia, vale 85% da anterior |

## A matemática, do zero

### 1. Porcentagem é multiplicação

10% quer dizer 10 de cada 100, ou 10 ÷ 100 = 0,1. Então 10% de 50 é 50 × 0,1 = **5**.

Aumentar 10% é ficar com o que havia (1 inteiro) mais 0,1. Por isso se multiplica por **1,1**. Uma conta de 100 com multa vira 100 × 1,1 = 110.

Diminuir 15% é ficar com 1 − 0,15 = **0,85**.

### 2. Juros simples e juros compostos

Suponha 110 moedas e 5% ao dia.

- **Simples:** os 5% são sempre sobre os 110 do começo, ou seja, 5,50 por dia. Depois de n dias: 110 + 5,50 × n.
- **Compostos:** os 5% são sobre o que se deve *naquele dia*. Cada dia multiplica por 1,05.

| Dia de atraso | Simples | Composto | Conta do composto |
|---:|---:|---:|---|
| 1 | 115,50 | 115,50 | 110 × 1,05 |
| 2 | 121,00 | 121,28 | 110 × 1,05 × 1,05 |
| 3 | 126,50 | 127,34 | 110 × 1,05 × 1,05 × 1,05 |
| 10 | 165,00 | 179,18 | 110 × 1,05 multiplicado 10 vezes |

Multiplicar o mesmo número várias vezes é **potência**. Em vez de escrever 1,05 dez vezes, escreve-se 1,05¹⁰. A fórmula do jogo é:

    dívida = valor × 1,10 × 1,05ⁿ        (n = dias de atraso)

No primeiro dia os dois são iguais. A diferença nasce do juro cobrado sobre o juro, e cresce cada vez mais. É a mesma conta do cartão de crédito e, do outro lado, do investimento que rende sobre o rendimento.

### 3. Soma que diminui: por que não dá para inundar o mercado

O licor vale 5. A segunda garrafa do dia vale 5 × 0,85 = 4,25. A terceira, 4,25 × 0,85 = 3,61. Isso é uma **progressão geométrica**: cada número é o anterior vezes o mesmo fator.

Somando infinitas garrafas, o total não vira infinito. Ele se aproxima de:

    5 ÷ (1 − 0,85) = 5 ÷ 0,15 = 33,33

De onde vem? Chame a soma de S. S é a primeira garrafa mais todas as outras. "Todas as outras" é a mesma lista, multiplicada por 0,85. Logo S = 5 + 0,85 × S. Passando para o mesmo lado: S − 0,85 × S = 5, ou 0,15 × S = 5. Daí S = 33,33.

No jogo a moeda é inteira e o preço mínimo é 1, então o total passa um pouco disso. A ideia vale: é melhor vender um pouco de cada coisa por dia.

### 4. Vale a pena mentir para o fisco? Valor esperado

Conta de 20 moedas. Declarando a metade, você paga 10 e esconde 10. Há 30% de chance de ser pego, e quem é pego paga o triplo do que escondeu, 30.

**Valor esperado** é a média do que aconteceria se você repetisse a escolha muitas vezes. Multiplica-se cada resultado pela chance dele e soma-se:

    custo médio = 10 + 0,30 × 30 + 0,70 × 0 = 10 + 9 = 19

19 é menor que 20. Em dinheiro, mentir ganha **uma** moeda em média. Mas quem é pego perde honra e fama e ganha 20 de suspeita, e quem paga em dia ganha honra. O jogo deixa a tentação quase empatada de propósito.

Média não é garantia: em uma única semana você paga 10 ou paga 40, nunca 19.

### 5. Como testar um sorteio

O teste esconde a renda 400 vezes. Espera-se 400 × 0,30 = **120** pegos. Mas sorteio varia. O tamanho normal dessa variação se chama **desvio-padrão**, e para sorteios de sim ou não é:

    √(n × p × (1 − p)) = √(400 × 0,3 × 0,7) = √84 ≈ 9,2

Quase sempre (99,7% das vezes) o resultado fica a até 3 desvios da média, entre 92 e 148. O teste aceita de 91 a 149. Se desse 200, o erro estaria no código, e não na sorte.

### 6. Vender ou trocar?

Uma cartola custou 20. Vendida, rende 10. Na troca vale 14. Quem quer uma rede de 16:

- vende a cartola (10) e completa com 6 moedas;
- ou troca a cartola (14) e completa com **2** moedas.

A troca é melhor, desde que a loja tenha o que você quer. O que passa do preço não volta: oferecer 14 por uma boina de 6 perde 8.

Nenhuma compra seguida de venda dá lucro, e um teste confere isso com honra e fama no máximo e com pechincha.

### 7. A roda da charrete

Uma roda que não escorrega gira o quanto o chão andou. Em **radianos**, o ângulo é a distância dividida pelo raio. A roda grande do velocípede tem 0,72 m: a 6 m/s ela gira 6 ÷ 0,72 ≈ 8,3 radianos por segundo. Uma volta são 2π ≈ 6,28 radianos, então dá 1,3 volta por segundo. A roda pequena, de 0,24 m, gira 3 vezes mais depressa, porque o raio é 3 vezes menor.

## O código, linha a linha

### A dívida de hoje (`regras/impostos.gd`)

```gdscript
static func hoje(conta: Dictionary, dia: int) -> int:
	var dias := atraso(conta, dia)
	if dias == 0:
		return conta.valor
	return ceili(conta.valor * (1.0 + MULTA) * pow(1.0 + JUROS, dias) - 0.0001)
```

- **Linha 1:** `static` quer dizer que a função não depende de nenhum objeto. Recebe a conta e o dia, e devolve um inteiro. Com as mesmas entradas dá sempre a mesma resposta, e por isso é fácil de testar.
- **Linha 2:** quantos dias passaram do vencimento. `atraso` nunca devolve negativo.
- **Linhas 3 e 4:** no prazo, devolve o valor sem mexer.
- **Linha 5:** a fórmula da seção 2. `pow(a, n)` é a potência aⁿ. `ceili` arredonda para cima e devolve inteiro. O `- 0.0001` corrige um defeito do computador: ele guarda 1,1 como um número quase igual a 1,1, então 10 × 1,1 pode dar 11,000000000000002, e arredondar para cima daria 12.

### A renda que se anota sozinha (`regras/partida.gd`)

```gdscript
var dinheiro: int:
	set(novo):
		fisco.renda += maxi(0, novo - dinheiro)
		dinheiro = novo
```

- **Linhas 1 e 2:** `set` é um porteiro. Toda vez que alguém escreve em `dinheiro`, esta função roda antes.
- **Linha 3:** `novo - dinheiro` é quanto mudou. Se foi gasto, a conta dá negativo, e `maxi(0, ...)` troca por zero. Só o que entra é renda.
- **Linha 4:** agora sim o valor é guardado.

Há dezenas de lugares no jogo que pagam o doutor. Sem o porteiro, seria preciso lembrar do imposto em cada um deles. O cuidado é o carregamento: abrir uma partida com 500 moedas também "escreve" 500 e pareceria renda. Por isso `fisco` é o último campo lido, e ele apaga essa conta falsa.

### A troca (`regras/escambo.gd`)

```gdscript
static func falta(item: String, oferta: Array) -> int:
	return maxi(0, Comercio.ITENS[item].preco - soma(oferta))
```

- `soma(oferta)` junta 70% do preço de cada coisa que está no balcão.
- O preço menos a soma é o que falta. Se a oferta passou, daria negativo, e o `maxi` devolve 0.

### O que descansa no tacho (`regras/oficio.gd`)

```gdscript
partida.descansando.append({"produto": produto, "dia": partida.dia + regra.dias})
```

Não há relógio contando. Guarda-se o **dia em que fica pronto**, e toda manhã o jogo pergunta: esse dia já chegou? É o mesmo jeito de guardar o vencimento da conta. Datas marcadas são mais seguras que contadores, porque nada precisa ser atualizado enquanto o tempo passa.

### Um veículo que finge ser cavalo (`vila/veiculo.gd`)

O jogador sabe montar em qualquer coisa que tenha `corpo`, `fator()`, `altura_da_sela()` e `animar()`. A charrete tem os quatro, então nada mudou em `jogador.gd`. Isso se chama **duck typing**: se anda como cavalo e responde como cavalo, serve de cavalo.

## Como mexer

- **Móvel novo:** uma linha em `MOVEIS`, de `regras/casa.gd`, o nome em `textos/propriedade.json` e o desenho em `vila/reforma.gd`.
- **Bebida nova:** uma linha em `PRODUTOS`, de `regras/oficio.gd`, e o nome em `textos/propriedade.json`.
- **Imposto mais leve:** mude `ALIQUOTA`, `MULTA` e `JUROS` no começo de `regras/impostos.gd`. O teste das contas vai reclamar, e deve: ele guarda os números de hoje.

## Como testar

```
godot --headless --path . --script res://testes/testar_posses.gd
godot --headless --path . --fixed-fps 60 --script res://testes/jogar_posses.gd
```

O primeiro confere as contas. O segundo entra na vila e aperta os botões. Para rodar só uma parte: `-- moveis`, `-- fisco`, `-- trocas`, `-- rodas` ou `-- roupas`.

## Exercício

Você deve uma conta de 50 e atrasou 4 dias. Quanto paga? Faça na mão e confira.

<details><summary>Resposta</summary>

50 × 1,1 = 55. Depois 55 × 1,05⁴. Como 1,05² = 1,1025, 1,05⁴ = 1,1025 × 1,1025 = 1,21550625. Então 55 × 1,2155 = 66,85, e arredondando para cima são **67 moedas**.

</details>

## Depois: a selaria vende os animais do mapa

`regras/posse.gd` diz de quem é cada animal. A selaria só pergunta a ele o que está à venda, cobra e muda o dono.

- `de_posse("animal", ...)` percorre `a_venda(partida)`, que devolve uma linha por bem: `{id, nome, preco, especie}`.
- `if bem.especie != especie: continue` pula o que não é da espécie pedida. Por isso o carro de boi e a jangada aparecem na lista de veículos, e não na de animais.
- `com_desconto(bem.preco, ...)` aplica o carisma, a reputação e a pechincha, como em qualquer loja.
- `mudou_de_dono()` leva o animal vendido de volta para o `pasto` do dono na mesma hora.
- `nome_curto(id)` agora conhece os animais. Sem isso, a notícia da penhora mostraria `carro_de_boi`, que é o nome usado no código.

### A matemática, do zero

Vender paga metade do preço cheio, arredondada para baixo. A Mansinha custa 25: 25 × 0,5 = 12,5, e `floori` corta a parte quebrada e dá 12.
Na troca vale 70%. A Canela custa 12: 12 × 0,7 = 8,4, que vira 8. Um poncho custa 14, então faltam 14 − 8 = 6 moedas.

O teste `testar_posses.gd` compra cada animal pelo menor preço possível, com todos os descontos somados, e confere que a venda nunca passa do que se pagou. Se passasse, daria para comprar e vender sem parar e ficar rico sem trabalhar.

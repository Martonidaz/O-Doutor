# Passo 17: lojas, jogos de mesa e festa junina, linha a linha

Este passo põe na rua oito lojas novas, cinco mesas de jogo e uma festa junina com cinco atrações.
Outras três lojas já estão escritas e abrem sozinhas quando o mapa ganhar Barra das Almas e a capital.

## Onde está cada coisa

| Lugar | Cidade | O que há |
|---|---|---|
| Bodega de Mocinha | Olho d'Água, ao sul da rua principal | comida, café, cajuína e rede |
| Ferraria de Laurindo | Olho d'Água, ao norte | almofariz, balança e enxada |
| Feira da Maroca | Olho d'Água, barraca do meio da feira | fruta, queijo, mel e ervas |
| Selaria do Gerôncio | Olho d'Água, perto do curral | botas |
| Botica de Teodoro | Pedra Branca | doses, unguento, caderneta e livros. Ele também compra ervas |
| Armarinho Eulália | Pedra Branca | camisa xadrez, gravata, cartola e agasalhos |
| Ourives Abdala | Serra Dourada | relógio, aliança e um baralho suspeito |
| Livros de Lindalva | Serra Dourada | retórica, livro de xadrez e cartilhas |

| Mesa | Jogo | Rival | Dificuldade |
|---|---|---|---|
| Praça de Olho d'Água | xadrez | Mestre Aristides | fácil |
| Ao lado da bodega | bisca | Tonico Sete-Dedos | fácil |
| Feira | dominó | Compadre Zuza | fácil |
| Pedra Branca | bisca | Dona Candinha | difícil |
| Serra Dourada | xadrez | Comendador Rosalvo | difícil |

A festa acontece no terreiro ao sul de Olho d'Água, de noite, depois do último paciente.
Em junho, do dia 12 ao 29, é toda noite. No resto do ano, é de seis em seis dias. A notícia da manhã avisa.

## A matemática, do zero

### O preço com desconto

Pechinchar com sucesso tira 20%. Tirar 20% é ficar com 80%, ou seja, multiplicar por `1 − 0,2 = 0,8`:

```
carne de sol: 5 × 0,8 = 4,0  → 4 moedas
café:         1 × 0,8 = 0,8  → 0 moedas?
```

Moeda não se parte, então `floori` corta a parte depois da vírgula. Só que 0,8 cortado é 0, e o café sairia de graça.
Por isso a última linha da função é `maxi(1, moedas)`: o maior número entre 1 e o preço. É o **piso** do preço.

### Vale a pena apostar? O valor esperado

O **valor esperado** é quanto você ganha *em média* por partida, se jogar muitas vezes.
Multiplique cada resultado pela chance dele e some. Com aposta de 10 moedas e 60% de chance de ganhar:

```
0,60 × (+10)  +  0,40 × (−10)  =  6 − 4  =  +2 moedas por partida
```

Agora com o baralho marcado. Em 25 de cada 100 vezes alguém percebe, e aí você paga a aposta.
Nas outras 75, vale a sua chance de ganhar, que chamamos de `g`:

```
0,75 × (g × 10 − (1 − g) × 10)  −  0,25 × 10
```

Para isso empatar com as 2 moedas do jogo honesto, `g` precisa ser 0,80. Conferindo:

```
0,75 × (8 − 2) − 2,5  =  4,5 − 2,5  =  2
```

Ou seja: trapacear só compensa se levar a sua chance de 60% para mais de 80%. E isto sem contar a honra (−2 sempre, −6 se for pego),
a fama (−4) e a suspeita (+10). Quem faz conta joga limpo.

### O pau de sebo: a chance de conseguir em *alguma* tentativa

A primeira subida tem 12% de chance, e cada queda soma 9: 12%, 21%, 30%, 39%...
Para saber a chance de conseguir em até quatro tentativas, é mais fácil calcular a de **falhar em todas**:

```
falhar em todas = 0,88 × 0,79 × 0,70 × 0,61 = 0,297
conseguir       = 1 − 0,297 = 0,703
```

São 70%. Cada tombo custa 4 de vida, então as quatro tentativas custam no máximo 16.
Somar 12 + 21 + 30 + 39 daria 102%, o que não existe. **Chances de tentativas separadas se multiplicam, não se somam.**

### A pescaria: por que a linha corre no meio

A linha vai e volta com `0,5 + 0,5 × sen(volta)`. O seno vai de −1 a 1, então a conta vai de 0 a 1, que são as duas margens.
Ele muda depressa perto do zero e devagar perto de −1 e 1. Por isso a linha passa voando pelo meio e quase para nas pontas, como um pêndulo.

Aqui apareceu um erro que os testes pegaram. A primeira versão fazia `sen(tempo × velocidade)`, e a velocidade aumentava a cada puxada.
Com `tempo = 10`, mudar a velocidade de 1,5 para 1,85 muda o produto de 15 para 18,5: a linha **pulava** de lugar na hora de fisgar.
O certo é somar aos poucos: a cada quadro, `volta += delta × velocidade`. Mudar a velocidade agora só muda o que vem depois.
É a diferença entre guardar o saldo e recalcular o extrato inteiro com a taxa nova.

### O xadrez: como o rival pensa

**1. Dar nota a uma posição.** Peão vale 100, cavalo 320, bispo 330, torre 500 e dama 900. A nota é a soma das minhas peças menos a soma das suas,
com um bônus pequeno por estar no centro.

**2. Olhar adiante.** Imagine dois lances possíveis, A e B, e as respostas do outro com a nota *para mim*:

| Meu lance | Respostas dele | O que ele escolhe |
|---|---|---|
| A | 3 ou 5 | a pior para mim: **3** |
| B | 2 ou 9 | a pior para mim: **2** |

Escolho A, porque 3 é maior que 2. Eu procuro o maior dos menores: é o **minimax**.

**3. Uma função só.** O que é bom para mim é ruim para ele na mesma medida. Então, em vez de uma função que procura o maior e outra que procura o menor,
basta trocar o sinal a cada lance: `nota = -depois.procurar(...)`. Isso se chama **negamax**.

**4. Parar de olhar cedo.** Volte à tabela. Depois de A valer 3, começo a olhar B e vejo a resposta 2. Já basta: B vale no máximo 2, e não preciso ver o 9.
Isso é a **poda alfa-beta**. `alfa` é o melhor que eu já garanti, e `beta` é o máximo que o outro vai deixar.

Quanto isso poupa? Com uns 30 lances por vez e 3 lances de profundidade:

```
sem poda:              30 × 30 × 30     = 27.000 posições
com a melhor ordem:    30² + 30¹ − 1    =    929 posições
```

O segundo número é o melhor caso, quando o lance mais forte é olhado primeiro. É por isso que existe a função `ordenar`: tomar peça cara com peça barata vem antes.

**5. Errar de propósito.** Um rival perfeito é chato. Com 30% de chance (`descuido`), Mestre Aristides joga qualquer lance.
Cada vitória sua tira 3 pontos desse descuido: quem perde presta mais atenção na próxima.

## O código, linha a linha

### `regras/comercio.gd`: a compra

```gdscript
static func comprar(item: String, loja: String, partida: Object) -> bool:
	if not pode(item, loja, partida):
		return false
	partida.dinheiro -= preco(item, loja, partida)
	match ITENS[item].vez:
		"uma":
			partida.itens.append(item)
		"dia":
			partida.feito_hoje.append("comprou_" + item)
	sentir(ITENS[item].get("efeito", {}), partida)
	return true
```

1. `static func`: não precisa de um objeto criado. É uma função pura de regra: recebe a partida, mexe nela e responde.
2. `if not pode(...)`: confere de novo o dinheiro e se já foi comprado, mesmo com o botão apagado. A regra não confia na tela, como um banco de dados não confia no formulário.
3. `partida.dinheiro -= preco(...)`: tira o preço já com desconto.
4. `match`: escolhe pelo tipo. `"uma"` fica com você para sempre, `"dia"` só volta amanhã, e `"sempre"` não cai em nenhum caso, porque não deixa marca.
5. `ITENS[item].get("efeito", {})`: nem todo item faz algo na hora. O `{}` é o que vem quando não há efeito, e assim a linha não quebra.
6. `return true`: a tela só toca o som da moeda se a compra valeu.

Para criar uma mercadoria, bastam uma linha em `ITENS`, o nome em `textos/comercio.json` e o id na lista de uma loja. Os testes reclamam se faltar um dos três.

### `regras/mesas.gd`: fechar a conta

```gdscript
	if aposta > 0:
		partida.feito_hoje.append("aposta_" + mesa)
	if marcado:
		if partida.dado.randi_range(1, 100) <= APANHADO:
			...
			return "apanhado"
```

1. `feito_hoje` é a lista do que já aconteceu hoje, e se esvazia ao dormir. Contar quantas vezes `"aposta_praca"` aparece diz quantas apostas já houve: o limite é 2 por mesa.
2. `randi_range(1, 100)`: um número inteiro de 1 a 100, os dois incluídos. `<= 25` é verdade em 25 dos 100 casos.
3. `return "apanhado"`: sai antes de pagar. Quem é pego não leva nada, nem se ganhou.

O teste faz isso 4.000 vezes e espera umas 1.000 descobertas. Aceita até 110 de diferença, que são 4 desvios padrão:
`√(4000 × 0,25 × 0,75) = √750 ≈ 27`, e `4 × 27 ≈ 110`. Com a folga de 4 desvios, um teste certo quase nunca falha por azar.

### `telas/xadrez.gd`: pensar sem travar a tela

```gdscript
	tarefa = WorkerThreadPool.add_task(func() -> void: guardado.append(posicao.pensar(quanto, erro, dado)))
	await esperar(demora)
	while not WorkerThreadPool.is_task_completed(tarefa):
		await get_tree().process_frame
```

1. `WorkerThreadPool.add_task(...)`: manda a conta para outro núcleo do processador. Sem isso, o jogo congelaria enquanto o rival pensa.
2. `posicao` é uma **cópia** do tabuleiro. Dois núcleos mexendo na mesma coisa ao mesmo tempo dão resultados imprevisíveis.
3. `await esperar(demora)`: espera pelo menos meio segundo. Resposta instantânea parece máquina.
4. O `while` olha uma vez por quadro se a conta acabou, e a tela continua viva enquanto isso.

### `vila/festa.gd`: armar e desarmar

```gdscript
func e_hoje() -> bool:
	var cena: Dictionary = vila.cena.cena
	var peste: bool = String(cena.get("id", "")).begins_with("peste")
	var ocupado: bool = vila.cena.espera_na_rua() and cena.lugar in ["venda", "estrada"]
	return not ocupado and Festa.e_noite(Partida.dia, Partida.data, vila.tempo_de_hoje(), peste)
```

1. A história vem primeiro. Durante a peste ninguém festeja, e se uma cena espera naquele terreiro, a festa não ocupa o lugar dela.
2. A decisão do calendário fica em `regras/festa.gd`, que não sabe nada de 3D e por isso é fácil de testar.
3. Tudo o que a festa constrói fica dentro de um nó só, `arraial`. Desarmar é apagar esse nó, e nada sobra no terreiro.

## Como testar

```
godot --headless --path . --script res://testes/testar_jogos.gd
godot --headless --path . --fixed-fps 60 --script res://testes/jogar_comercio.gd
```

O primeiro confere as regras. No xadrez, ele conta todas as partidas possíveis de 1, 2 e 3 lances (20, 400 e 8.902) e compara com os totais conhecidos no mundo do xadrez.
Um lance proibido que passasse, ou um permitido que faltasse, mudaria a conta.

O segundo entra em cada loja, joga em cada mesa e passa uma noite inteira na festa, apertando os botões.

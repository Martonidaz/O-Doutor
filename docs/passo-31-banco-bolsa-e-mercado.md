# Passo 31: banco, bolsa e mercado

Agora o dinheiro do doutor pode trabalhar, e os preços mudam de um dia para o outro. Três lugares cuidam disso:

| Lugar | Onde fica | O que se faz |
|---|---|---|
| Caixa Econômica | na coletoria da vila, com Seu Epaminondas | depositar e retirar, com garantia do governo |
| Casa Comissária | na vila, com Seu Fortunato | comprar e vender lotes e títulos com comissão de 3%, e deixar dinheiro em conta |
| Praça do Comércio | na capital, com Seu Evaristo | comprar e vender com comissão de 1% |

E estes são os arquivos:

| Arquivo | O que faz |
|---|---|
| `regras/mercado.gd` | o preço de cada coisa em cada dia, e as notícias |
| `regras/bolsa.gd` | o que o jogador tem: caderneta, conta, lotes e títulos |
| `regras/dinheiro.gd` | escreve 1250 como 1:250$000 |
| `vila/bolsa.gd` | os painéis |
| `textos/mercado.json` | os nomes, as notícias e as falas |
| `testes/testar_bolsa.gd` | confere as contas |
| `testes/jogar_bolsa.gd` | faz tudo isso com a vila aberta |

Por dentro, o dinheiro continua um número inteiro. **Um é mil-réis.**

## 1. A conta do preço

```
preço = base × tendência × (1 + oscilação + notícia)
```

- **base**: o preço de um lote em 1878. O de café é 60.
- **tendência**: para onde o preço foi ao longo dos anos. Vale 1 em 1878.
- **oscilação**: o sobe e desce de todo dia.
- **notícia**: o empurrão de um acontecimento, como uma crise.

Um exemplo inteiro: base 60, tendência 1, oscilação −0,12 e nenhuma notícia. Fica `60 × 1 × (1 − 0,12) = 60 × 0,88 = 52,8`, que arredondado dá **53**.

Por que somar 1? Porque a oscilação é uma parte do preço, e não um preço. "Caiu 12%" quer dizer "ficou com 88%", e 88% é `1 − 0,12`.

## 2. A oscilação: o preço tem memória

Se cada dia fosse um sorteio solto, o café valeria 80 hoje, 45 amanhã e 75 depois. Preço de verdade não é assim: o de hoje parece com o de ontem. A conta que faz isso cabe numa linha:

```
oscilação de hoje = 0,92 × oscilação de ontem + empurrão de hoje
```

Em estatística ela se chama **processo autorregressivo de ordem 1**, ou AR(1). "Auto" porque a coisa depende dela mesma, "regressivo" porque olha para trás, e "1" porque olha um dia só. É um dos primeiros modelos que se aprende para séries de tempo, e serve também para juros, temperatura e volume de negócios.

O número 0,92 é a **memória**:

- com 0, não há memória: cada dia é um sorteio solto;
- com 1, nada se esquece: o preço pode ir embora e nunca mais voltar. É o **passeio aleatório**;
- entre 0 e 1, o preço se afasta, mas é puxado de volta. Chama-se **reversão à média**.

Um caso real, tirado do jogo com a semente 7. No dia 19, a oscilação do café era −0,1650. No dia 20, o sorteio deu 0,4652, e o café mexe no máximo 0,06 por dia:

```
0,92 × (−0,1650) + 0,4652 × 0,06
= −0,1518 + 0,0279
= −0,1239
```

O jogo deu −0,1225. A diferença de 0,0014 vem de a conta do jogo parar em 40 dias, como se vê agora.

### O código, linha a linha

```gdscript
static func oscilacao(qual: String, partida: Object, dia: int) -> float:
	var sal := 100 + LISTA.keys().find(qual)
	var soma := 0.0
	var peso := 1.0
	for ha in JANELA:
		soma += peso * sorte(partida, dia - ha, sal)
		peso *= MEMORIA
	return soma * LISTA[qual].mexe
```

- **`qual`** é a mercadoria, como `"cafe"`.
- **`sal`** é um número diferente para cada mercadoria. Sem ele, café e açúcar teriam o mesmo sorteio e subiriam sempre juntos.
- **`soma`** começa em zero e vai juntar os empurrões.
- **`peso`** é quanto ainda sobra de um empurrão. O de hoje vale inteiro, por isso começa em 1.
- **`for ha in JANELA`** repete 40 vezes, com `ha` valendo 0, 1, 2 até 39. Leia "há quantos dias".
- **`sorte(partida, dia - ha, sal)`** é o sorteio daquele dia, de −1 a 1.
- **`peso *= MEMORIA`** faz o peso virar 92% dele. Um empurrão de ontem vale 0,92, o de anteontem 0,92 × 0,92 = 0,8464, e assim por diante.
- **`return soma * LISTA[qual].mexe`** põe a soma no tamanho da mercadoria. A apólice do governo mexe 0,008 e a borracha, 0,1.

Por que somar 40 dias em vez de guardar a oscilação de ontem? É a mesma conta, aberta. Se hoje é `0,92 × ontem + empurrão`, e ontem era `0,92 × anteontem + empurrão`, trocar uma na outra dá uma soma de empurrões com pesos 1, 0,92, 0,92²... Depois de 40 dias o peso é 0,92⁴⁰ = 0,036, menos de 4%, e a conta pode parar.

A vantagem é **não guardar nada**. O preço sai da semente da partida e do dia. Por isso fechar e abrir o jogo não muda a sorte, e dois jogadores na mesma vila veem o mesmo mercado.

### Quanto o preço costuma se afastar

A medida disso é o **desvio padrão**: a distância típica até a média. Dá para achá-lo sem rodar o jogo, em três passos.

1. Um sorteio de −1 a 1, com todos os valores igualmente prováveis, tem variância `1/3`. A variância é a média dos quadrados das distâncias.
2. Multiplicar por um peso multiplica a variância pelo quadrado do peso, e variâncias de sorteios independentes se somam. Então a variância da soma é `1/3 × (1 + 0,92² + 0,92⁴ + ...)`.
3. Essa soma é uma **progressão geométrica** infinita, que vale `1 / (1 − 0,92²) = 1 / 0,1536 = 6,51`. A variância é `6,51 / 3 = 2,17`, e o desvio padrão é a raiz: **1,473**.

Medi 6.000 preços no próprio jogo, e o desvio deu **1,466**. A correlação entre um dia e o seguinte deu **0,923**, perto dos 0,92 esperados. A teoria e o jogo batem.

Para o café, que mexe 0,06, o desvio é `1,473 × 0,06 = 8,8%`. Na maior parte dos dias ele fica entre uns 55 e 65 mil-réis. Para a apólice é 1,2%. Isso é o que um corretor chama de **volatilidade**, e é a medida mais comum de risco.

## 3. A tendência dos anos

```gdscript
"cafe": [[1878.0, 1.0], [1880.0, 1.05], [1882.0, 0.75], ...
```

Cada par é um ano e quantas vezes o preço de 1878. Entre dois pares o jogo anda em linha reta, o que se chama **interpolação linear**:

```gdscript
var parte: float = (ano - pontos[i - 1][0]) / (pontos[i][0] - pontos[i - 1][0])
return lerpf(pontos[i - 1][1], pontos[i][1], parte)
```

- **`parte`** é que pedaço do caminho já andou. Em 1881, entre 1880 e 1882: `(1881 − 1880) / (1882 − 1880) = 0,5`.
- **`lerpf(a, b, parte)`** faz `a + (b − a) × parte`. Aqui, `1,05 + (0,75 − 1,05) × 0,5 = 0,90`.

## 4. As notícias

De 12 em 12 dias pode sair uma notícia, com 75% de chance. São quatorze, como "a ferrugem ataca o café na Ásia" e "o câmbio caiu". Ela aparece de manhã, e a força muda com os dias:

| Dias depois | 0 | 1 | 2 | 3 | 5 | 8 | 12 | 13 |
|---|---|---|---|---|---|---|---|---|
| Força | 0,33 | 0,67 | 1 | 0,91 | 0,73 | 0,45 | 0,09 | 0 |

No primeiro dia só um terço entrou no preço. **Quem lê cedo ainda compra antes dos outros.** E quem compra no terceiro dia compra no alto, e só vê cair.

O câmbio mostra outra coisa: quando o mil-réis perde valor, o café rende mais mil-réis lá fora, e o microscópio importado fica mais caro. A mesma notícia ajuda uns e atrapalha outros.

## 5. Como isso chega às lojas

```gdscript
return moedas * (1.0 + PESA[coisa][1] * (fator(PESA[coisa][0], partida, partida.dia) - 1.0))
```

- **`PESA["rede"]`** é `["algodao", 0.6]`: 60% do preço da rede é algodão, e o resto é trabalho.
- **`fator(...) - 1.0`** é quanto o algodão mudou. Se está 20% acima, dá 0,2.
- **`0.6 * 0.2 = 0,12`**: a rede sobe 12%, e não 20%.

Uma rede de 16 mil-réis vai a `16 × 1,12 = 17,92`, que vira 18. O que você vende da roça, da caça e da bancada segue a mesma conta. Quando algo está 10% acima ou abaixo do costume, o lojista comenta.

Venda e troca também usam o preço do dia. Se não usassem, daria para comprar a rede na baixa e revender na hora pelo preço de 1878. Um teste compra e revende cada mercadoria em 399 dias, com o maior desconto possível, e confere que nunca há lucro.

## 6. A Caixa Econômica

As regras são as do **decreto 5.594, de 18 de abril de 1874**: no máximo 50$000 por semana, juro de até 6% ao ano, que para de contar acima de 4:000$000, e aviso antes de retirar mais de 100$000. No decreto o aviso é de oito dias, e no jogo, de uma noite.

O juro é pago por semestre, e no jogo um semestre passa em **7 noites**. Seis por cento ao ano são três por semestre:

```gdscript
cofre.rende.caixa += mini(cofre.caixa, RENDE_ATE) * JURO_DA_CAIXA / SEMESTRE
```

- **`mini(cofre.caixa, RENDE_ATE)`** é o menor entre o que há e 4000: o que passa não rende.
- **`* JURO_DA_CAIXA`** é vezes 0,03.
- **`/ SEMESTRE`** divide por 7, a parte de uma noite. Assim não adianta depositar na véspera e tirar no dia seguinte.

**Juro composto** é juro que rende juro. Com 1000 na caderneta:

- depois de um semestre: `1000 × 1,03 = 1030`;
- depois de dois: `1030 × 1,03 = 1060,90`, e não 1060. Os 90 centésimos são o juro do juro.

De forma geral, `valor = 1000 × 1,03ⁿ`, com n semestres.

## 7. A conta com o comissário

O comissário era quem vendia a safra do fazendeiro, adiantava dinheiro e guardava o que sobrava. Seu Fortunato paga 4% por semestre, mais do que a Caixa, porque nada garante que ele pague.

Dois dias depois da notícia de uma crise na praça, a casa dele tem uma chance em três de fechar as portas, e quem tinha conta perde metade. O jogo dá dois dias para você correr. Não é azar sem aviso.

Dá para medir esse risco com o **valor esperado**, que é cada resultado vezes a chance dele. Se você ficar parado com 1000 na conta numa crise: `1/3 × 500 + 2/3 × 1000 = 833`. Ficar custa, em média, 167. É o prêmio de risco: 1% a mais por semestre parece bom até você pôr a crise na conta.

## 8. Os lotes e os títulos

| | Paga por semestre | Risco |
|---|---|---|
| Café, açúcar, algodão, borracha, fumo, couro | nada: só se ganha na venda | médio e alto |
| Apólice do governo | 3$000 | muito baixo |
| Estrada do Recife ao São Francisco | 2$450 | baixo, e segue o açúcar |
| Ações do banco | 3$200 | alto na crise |
| Navegação | 2$500 | alto, e segue o algodão |

```gdscript
static func para_comprar(qual: String, n: int, casa: String, partida: Object) -> int:
	return ceili(Mercado.preco(qual, partida, partida.dia) * n * (1.0 + COMISSAO[casa]) - 0.0001)
```

- **`preco × n`** é o valor dos lotes.
- **`1.0 + COMISSAO[casa]`** soma a comissão: 1,03 na vila e 1,01 na capital.
- **`ceili`** arredonda para cima. Na venda é `floori`, para baixo. O arredondamento é sempre da casa.
- **`- 0.0001`** existe porque o computador guarda quase todo número quebrado com um erro minúsculo. Uma conta que deveria dar 101 pode dar 101,00000000000001, e arredondar isso para cima cobraria 102.

Comprar e vender no mesmo dia, na vila, custa uns 6%: 3% na ida e 3% na volta. Só vale a pena comprar se você acha que o preço sobe mais do que isso. Na capital são 2%, e por isso a viagem pode compensar.

O que volta para a sua mão não é renda nova. O coletor só cobra imposto do **lucro**:

```gdscript
partida.fisco.renda -= mini(era_dele, total)
```

## 9. O que é história e o que é do jogo

**É da história**, com a fonte:

- as regras da Caixa: [decreto 5.594, de 1874](https://www2.camara.leg.br/legin/fed/decret/1824-1899/decreto-5594-18-abril-1874-550201-publicacaooriginal-65862-pe.html). Ele também permite que coletorias sirvam de agência;
- o peso de cada produto na exportação de 1871 a 1880: café 56,6%, açúcar 11,8%, algodão 9,5%, couros 5,6%, borracha 5,5% e fumo 3,4% ([Embrapa](https://www.alice.cnptia.embrapa.br/bitstream/doc/1122598/1/Cap02-BreveHistoriaAgropecBR.pdf));
- a queda do café em 1880, do açúcar em 1881 e do algodão em 1882 ([Revista Brasileira de Economia](https://periodicos.fgv.br/rbe/article/download/67/6249/15766));
- o açúcar de beterraba tomando o mercado, a ferrugem do café na Ásia e a seca cortando o algodão ([Abreu e Lago, PUC-Rio](https://www.econ.puc-rio.br/api/uploads/adm/trabalhos/files/td584.pdf));
- a garantia de 7% ao ano para estradas de ferro, de 1873 ([Revista de História](https://scielo.br/j/rh/a/v4ZHZJvjrywVbVqtk8cNQPh/?lang=en)).

**É escolha do jogo**, e não deve ser citado como dado de época: o preço de cada lote, o tamanho das mudanças, as comissões, o juro e a quebra do comissário, o dia de cada notícia, os lucros do banco e da navegação, e um semestre caber em sete noites. Não achei cotações de 1878 para cada produto.

Quem plantava e colhia boa parte desse açúcar, café e algodão eram pessoas escravizadas. O mercado do jogo só negocia mercadoria e título: ninguém é posto à venda, e gente não serve de garantia.

## Para mudar

- **Uma mercadoria nova na praça**: uma linha em `LISTA`, em `regras/mercado.gd`, e o nome em `textos/mercado.json`.
- **Uma notícia nova**: uma linha em `NOTICIAS` e o texto com a mesma chave.
- **Uma loja que siga o mercado**: uma linha em `PESA`.
- Um mercado mais calmo ou mais bravo: o `mexe` de cada linha. Um preço que demora mais a voltar: `MEMORIA`.

Para conferir:

```
ferramentas/rodar_testes.sh testar_bolsa jogar_bolsa testar_posses
```

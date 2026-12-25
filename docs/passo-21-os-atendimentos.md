# Passo 21: os atendimentos, linha a linha

Até aqui todo paciente era igual: febre, quatro perguntas, um remédio. Agora são sete tipos de atendimento, o doente lembra de você, a doença anda e nem todos se salvam.
Os números e os tratamentos foram inventados para o jogo e não servem como informação médica.

## O que mudou ao jogar

| Tipo | A partir do dia | O que é diferente |
|---|---:|---|
| Doente de todo dia | 1 | As cinco doenças de sempre |
| Mal demorado | 3 | Amarelão, barriga-d'água, beribéri e dois raros: mal de Lázaro e mal de engasgo |
| Nervos | 2 | Luto, susto, falta de sono, vozes. O tratamento quase sempre é ouvir, descansar ou ter companhia. Mandar para o asilo custa 8 de honra |
| Bebedeira | 2 | Pode ser só cachaça, ou fome, pancada na cabeça e tremor de quem parou |
| Bicho | 2 | Cabra, jumento ou cachorro. Quem dá as perguntas é a habilidade de lidar com animais |
| Ferida | 2 | Corte, queimadura, osso quebrado, cobra e tiro. Não se adivinha: se cuida, em até quatro passos |
| Pedido | 3 | Ninguém está doente. Querem veneno, garrafada de amor, papel assinado... São sete histórias |

- **Prontuário:** no alto da consulta aparece quantas vezes a pessoa já veio e como acabou a última.
- **O doente lembra:** quem saiu bom paga 20% a mais. Quem saiu mal paga 20% a menos, quem foi enganado paga 40% a menos, e os dois pedem desconto com mais frequência.
- **Pechincha:** dá para aceitar a metade, segurar o preço ou trocar por duas ervas.
- **A doença anda:** sem o remédio certo, um mal grave passa da fase 1 para a 2 e para a 3. A pessoa volta na frente da fila, e o que não serviu sai do caderno.
- **Morte:** acontece quando a fase 3 fica sem o remédio certo, quando um ferido não aguenta a estrada até a cidade e, às vezes, numa fase avançada mesmo com o remédio certo. Bicho também morre, mas não deixa a casa de luto. A casa fica de luto, e a família abre a porta de preto. Nove pacientes que têm papel na história ou na feira não morrem: são levados para a capital.

### Os itens de exame

| Item | O que abre |
|---|---|
| Lupa | Procurar manchas na pele (ou examinar no nível 2) |
| Martelo de reflexo | Bater no joelho |
| Microscópio | Procurar ovos de verme |
| Lampião de exame | Olhar as pupilas (ou examinar no nível 3) |
| Pinças | +10 pontos ao procurar a bala |
| Maca | +5 pontos em toda ferida |
| Biombo | Uma pergunta a mais nos nervos |

## A matemática, do zero

### 1. Riscar uma doença

Você deu soro, que cura disenteria, e não serviu. Então não era disenteria: a chance dela vira **zero**. As outras precisam voltar a somar 100%.

| Doença | Antes | Depois de riscar | Dividido por 82 |
|---|---:|---:|---:|
| Resfriado | 35 | 35 | 43% |
| Maleita | 25 | 25 | 30% |
| Disenteria | 18 | 0 | 0% |
| Pneumonia | 12 | 12 | 15% |
| Escorbuto | 10 | 10 | 12% |
| **Total** | 100 | **82** | **100%** |

É a **probabilidade condicional**: a chance de cada uma *sabendo que* não é disenteria. Errar custou caro, mas também informou.

### 2. A chance de um tiro

```
chance = base + soma dos passos + 10 × (nível de examinar − 1)
```

A base do tiro é −20. Apertar vale 15, tirar a bala 25, lavar 15 e costurar 5:

```
nível 1:  −20 + 15 + 25 + 15 + 5 + 10 × 0 = 40%
nível 5:  −20 + 15 + 25 + 15 + 5 + 10 × 4 = 80%
```

Costurar antes de lavar tira 15 pontos: `40 − 15 = 25%`. A ordem importa. O resultado nunca sai de 5 a 95.

### 3. Por que o tiro é raro no começo

Cada ferida tem um **peso**. A chance é o peso dividido pela soma de todos. O peso do tiro é `4 × nível`, e os outros somam 92:

```
nível 1:   4 ÷ (92 +  4) =  4%
nível 5:  20 ÷ (92 + 20) = 18%
```

O peso ficou cinco vezes maior, mas a chance não: `18 ÷ 4 = 4,5`. O total também cresceu.

### 4. Tratar ou mandar para a cidade?

Com um tiro, 65% chegam vivos à cidade. Você, no nível 1, salva 40%. No nível 3, `40 + 20 = 60%`; no nível 4, `70%`. Só a partir daí a sua mão é melhor que a estrada. Saber quando **não** fazer também é medicina.

### 5. Somar chances ou multiplicar?

Um doente na fase 2 tem 80% de se salvar **com o remédio certo**. Se o caderno dá 60% para a doença que você escolheu, as duas coisas precisam acontecer, e "e" vira multiplicação:

```
0,60 × 0,80 = 0,48      48%
```

## O código, linha a linha

### `regras/casos.gd`

Só tabelas e contas, como `doencas.gd`. `TIPOS` guarda cada tipo com as suas doenças, sinais, perguntas, exames e remédios. A tela lê a tabela, então uma doença nova é uma linha nova ali e os textos em `textos/atendimentos.json`.

```gdscript
static func sortear_por_peso(pesos: Dictionary, sorte: float) -> String:
	var total := 0.0
	for nome: String in pesos:
		total += pesos[nome]
	var resto := sorte * total
	for nome: String in pesos:
		resto -= pesos[nome]
		if resto < 0:
			return nome
	return pesos.keys()[-1]
```

1. `pesos` é algo como `{"corte": 36, "bala": 4}`, e `sorte` é um número de 0 a 1.
2. O primeiro laço soma tudo: 40.
3. `resto` é um ponto numa régua de 0 a 40. Com `sorte = 0,95`, o ponto é 38.
4. O segundo laço anda na régua. Tira 36 do corte: sobram 2, ainda não é negativo. Tira 4 da bala: −2, passou. É a bala.
5. A última linha é uma segurança para `sorte = 1`, quando o resto termina em zero.

```gdscript
static func depois(caso: Dictionary, sorte: float) -> String:
```

Diz o que acontece com o doente: `""` acabou ali, `"piora"` ou `"morre"`. A sorte vem **de fora**. Por isso o teste passa 0,79 e 0,81 e confere os dois lados dos 80%, sem depender de acaso.

### `regras/doencas.gd`

```gdscript
static func chances(respostas, chove := false, doencas := DOENCAS, tabela := SINAIS, riscadas := []):
	...
		var peso: float = 0.0 if doenca in riscadas else pesos[doenca]
```

1. O `:=` nos parâmetros dá um valor padrão. Quem chamava com um só continua funcionando.
2. A mesma conta de Bayes agora serve a qualquer tabela: gente, bicho ou nervos.
3. A linha do `riscadas` é a seção 1. O zero multiplica tudo o que vier depois, e zero vezes qualquer coisa é zero.

### `regras/partida.gd`

| Código | O que faz |
|---|---|
| `atendimento()` | O tipo de quem espera. Sorteia uma vez e guarda em `da_vez`: fechar o jogo não troca o paciente. |
| `operar(ferida, passos, fase)` | Joga a sorte com a mesma chance que a tela mostrou. |
| `evoluir(caso)` | De noite, decide se a doença parou, piorou ou matou, e anota no prontuário. |
| `chamar_quem_piorou()` | Põe quem piorou na frente da fila. |
| `enterrar(caso)` | Tira a pessoa da fila, dos inimigos e dos devotos. |
| `pechinchar(quem, como)` | Fecha o preço: `"metade"`, `"firme"` ou `"ervas"`. |

Para o resto do jogo perguntar o que houve com alguém:

| Pergunta | Resposta |
|---|---|
| `Partida.vivo("Rita")` | Verdade ou falso |
| `Partida.resultado_de("Rita")` | `"certo"`, `"errado"`, `"milagre"`, `"morreu"`... ou `""` se ainda não se sabe |
| `Partida.lembranca_de("Rita")` | `"boa"`, `"ma"`, `"franca"`, `"enganado"` ou `""` |
| `Partida.prontuario["Rita"].casos` | Todas as consultas: dia, tipo, doença, ação, remédio, fase e desfecho |
| `Partida.prontuario["Rita"].pedidos` | O que ela pediu e o que você respondeu |
| `Partida.noticias` | O que venceu esta noite. `evoluiu` diz `"piora"`, `"morre"`, `"levado"` ou `""` |

### Os outros arquivos

| Arquivo | O que mudou |
|---|---|
| `telas/consulta.gd` | Cada tipo tem a sua tela, a partir da mesma: perguntas, passos da ferida ou respostas do pedido. |
| `vila/encenacao.gd` | Três cenas novas (operar, ouvir e cuidar do bicho), os gestos durante o exame e o corpo de quem espera: braço no pano, balanço de quem bebeu, bicho na corda. |
| `vila/bicho.gd` | A cabra. |
| `vila/vila.gd` | O aviso da rua, as notícias de cada tipo e a casa de luto. |

## Conferir você mesmo

```
godot --headless --path . --script res://testes/testar.gd
godot --headless --path . --fixed-fps 60 --script res://testes/jogar_atendimentos.gd
```

## Para experimentar

1. No papel: risque o resfriado, em vez da disenteria. Com quanto fica a maleita? Deve dar 38%.
2. Um corte tem base 30. Aperte, lave e costure no nível 2. Confira a chance na tela com a sua conta: 90%.
3. Mude `"bala": 4 * medicina` para `4 + medicina` e refaça a seção 3. No nível 5, o tiro ainda chega a 18%?

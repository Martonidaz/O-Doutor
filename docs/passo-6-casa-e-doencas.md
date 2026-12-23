# Passo 6: casa, compras, conversas e cinco doenças, linha a linha

Agora dá para entrar na casa do Bento, preparar tônicos, gastar moedas, conversar e atender vinte pacientes com cinco doenças.
Os números foram inventados para o jogo e não servem como informação médica.

## O que mudou ao jogar

- **Casa do Bento:** aperte **E** na porta, ao lado do consultório. Dentro há a bancada e a cama.
- **Bancada:** as mesmas ervas viram remédio barato ou tônico mais caro. A ferramenta é neutra, e você decide.
- **Garrafas acabam:** você começa com duas. Sem garrafa, não há tônico para vender.
- **Banca de Nicolau:** fica na rua, e cada compra muda uma coisa no jogo (tabela abaixo).
- **Conversas:** Seu Juca, Dona Zefa, Inácia, Padre Elias e Coronel Honório têm três conversas cada, uma por dia. Inácia aparece na rua a partir do segundo dia.
- **Doenças:** maleita, resfriado, disenteria, pneumonia e escorbuto. Cada uma tem um remédio.
- **Os dias não acabam mais.** A semana de cinco dias dos passos 3 e 5 não existe mais.

Fechar o jogo ainda apaga a partida. As decisões continuam gravadas em `consultas.jsonl`.

| Compra | Preço | O que faz |
|---|---:|---|
| Livro de medicina | 20 | 10 pontos em medicina, que é o nível 2 |
| Estetoscópio | 25 | Um exame novo: ouvir o pulmão |
| Paletó novo | 20 | 10 pontos a mais na chance de convencer |
| Alambique | 40 | Uma unidade a mais em cada preparo |
| Comida para os retirantes | 10 | 4 de honra e 1 de fama, uma vez por dia |

Medicina também aumenta as perguntas por consulta: duas no nível 1, três no nível 2 e quatro no nível 3.

## A matemática, do zero

### Bayes com cinco doenças

Imagine 100 pessoas na fila, e pergunte dos calafrios a todas. Multiplique quantas têm a doença pela parte delas que tem calafrio:

| Doença | De cada 100 | Têm calafrio | Com a doença e com calafrio |
|---|---:|---:|---:|
| Maleita | 25 | 90% | 25 × 0,90 = 22,5 |
| Resfriado | 35 | 20% | 35 × 0,20 = 7,0 |
| Disenteria | 18 | 15% | 18 × 0,15 = 2,7 |
| Pneumonia | 12 | 35% | 12 × 0,35 = 4,2 |
| Escorbuto | 10 | 5% | 10 × 0,05 = 0,5 |
| **Total** | 100 | | **36,9** |

Se a pessoa disse "tenho calafrio", ela é uma dessas 36,9. Então a chance de maleita é:

```
22,5 ÷ 36,9 = 0,61      61%
```

Dividir pelo total faz as cinco chances somarem 100%. O nome disso é **normalizar**.

Para a segunda pista, repita com a última coluna. O baço incha em 70% de quem tem maleita:

```
maleita       22,5 × 0,70 = 15,750
resfriado      7,0 × 0,05 =  0,350
disenteria     2,7 × 0,10 =  0,270
pneumonia      4,2 × 0,05 =  0,210
escorbuto      0,5 × 0,05 =  0,025
total                       16,605

15,75 ÷ 16,605 = 0,95      95%
```

Um "não" também informa. Se 90% dos doentes têm calafrio, 10% não têm. Por isso o "não" multiplica por `1 − 0,90 = 0,10`.

Multiplicar as pistas assim só vale porque o jogo sorteia cada sinal separadamente dentro da mesma doença.
Em estatística, o método se chama **Bayes ingênuo**. "Ingênuo" porque, na vida real, os sinais costumam vir juntos.

### Convencer alguém

```
chance = 35 + 10 × (oratória − 1) + 0,2 × fama      (+ 10 com o paletó)
```

No começo, com oratória 1 e fama 50: `35 + 0 + 10 = 45%`.
A chance aparece ao lado da resposta. O jogo sorteia um número de 0 a 100, e abaixo de 45 você convence.

### Quando o alambique se paga?

Ele custa 40 moedas e dá uma garrafa a mais por preparo. Uma garrafa simples vende por 12:

```
40 ÷ 12 = 3,3      então ele se paga no quarto preparo
```

### Honesto ou vigarista?

Simulei 300 partidas de dez dias para cada jeito de jogar, sem compras, conversas nem ervas:

| Jeito de jogar | Moedas no fim | Honra | Fama |
|---|---:|---:|---:|
| Pergunta e trata a doença mais provável | 98 | 79 | 87 |
| Vende tônico a todo mundo | 226 | −100 | 49 |

O honesto acertou 65% dos remédios. Enganar rende mais que o dobro, e o preço aparece na honra. É esse o dilema do jogo.

## `regras/doencas.gd`

Este arquivo substitui `regras/consulta.gd`.

| Código | O que faz |
|---|---|
| `const DOENCAS := {...}` | Uma linha por doença: nome, chance antes de qualquer pergunta e remédio certo. |
| `const SINAIS := {...}` | Para cada sinal, a parte dos doentes de cada doença que o apresenta. |
| `var sorteio := dado.randf()` | Um número de 0 a 1. |
| `sorteio -= DOENCAS[candidata].chance` | Desconta a chance de cada doença, em ordem. |
| `if sorteio < 0: break` | A doença que faz o número ficar negativo é a sorteada. Quem tem chance maior ocupa um pedaço maior. |
| `dado.randf() < SINAIS[sinal][doenca]` | Verdadeiro em 90% das vezes quando o valor é 0,90. |
| `peso *= parte if respostas[sinal] else 1.0 - parte` | A multiplicação da tabela: usa a parte no "sim" e o que falta para 1 no "não". |
| `pesos[doenca] /= total` | Normaliza: as cinco passam a somar 1. |

## `regras/partida.gd`

| Código | O que faz |
|---|---|
| `var mala: Dictionary` | Quantas ervas, garrafas, especiais e doses caseiras você tem. |
| `const RECEITAS := {...}` | O que cada preparo gasta e em que lugar da mala guarda o resultado. |
| `mala[RECEITAS[receita].rende] += rendimento()` | `rende` guarda o nome do item, e o nome abre o lugar certo da mala. |
| `mini(nivel("alquimia"), 3) + ...` | O nível de alquimia, até 3, e mais 1 se houver alambique. |
| `func pode_usar(remedio)` | Sem moeda e sem dose caseira, o botão do remédio fica desligado. Descanso é sempre de graça. |
| `if resposta.has("falha")` | Só as respostas que podem dar errado passam pelo sorteio. |
| `dado.randf() * 100 >= chance_de_convencer()` | Falhou: troca o efeito pelo de `falha`. |
| `fila.pop_front()` | Tira da fila quem foi atendido. O próximo passa a ser o primeiro. |
| `func embaralhar(numeros)` | Vai do fim ao começo trocando cada posição com outra sorteada antes dela. Cada ordem tem a mesma chance. |

O jogo embaralha as vinte fichas e só repete alguém depois que todas saíram.

## `telas/painel.gd`

Um painel só serve para a conversa, a bancada e a banca.

| Código | O que faz |
|---|---|
| `func mostrar(titulo, texto, opcoes)` | Cada opção é um dicionário com o texto, a função do botão e se ele está ligado. |
| `%Modelo.duplicate()` | Copia um botão escondido, para todos terem a mesma aparência. |
| `botao.pressed.connect(opcao.acao)` | Liga o clique à função recebida. O painel não sabe o que ela faz. |

## `vila/vila.gd`

| Código | O que faz |
|---|---|
| `func alvos()` | A lista de tudo com que dá para mexer: onde está, a dica e a função da tecla **E**. |
| `func alvo_perto()` | Passa pela lista e guarda o mais próximo dentro de 2,6 metros. |
| `conversar.bind(quem)` | Guarda a função já com o nome dentro, para chamar depois. |
| `levar_para(lugar, giro)` | Escurece, muda o médico de lugar e clareia. A casa fica na mesma cena, a 80 metros da rua. |

## O diário

Cada linha nova de `consultas.jsonl` ganha `doenca` e `remedio`. As linhas antigas continuam valendo: ao ler as duas juntas, o DuckDB põe `NULL` onde o campo falta.
A tabela silver ainda não usa esses campos.

## Onde mudar os textos

- `textos/consulta.json`: pacientes, sinais, remédios e notícias.
- `textos/conversas.json`: conversas. `honra`, `fama`, `dinheiro` e `ervas` são opcionais em cada resposta.
- `textos/vila.json`: nomes, painéis e cumprimentos.

## Para experimentar

1. No papel: faça a tabela para "tem tosse". Deve dar cerca de 60% de resfriado e 31% de pneumonia.
2. Escreva uma quarta conversa para Seu Juca em `conversas.json`. O jogo a encontra sozinho.
3. Em `partida.gd`, mude o preço do alambique para 20. Em quantos preparos ele se paga?

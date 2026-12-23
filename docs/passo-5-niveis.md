# Passo 5: subir de nível muda o jogo, linha a linha

> **Atualização:** desde o [passo 6](passo-6-casa-e-doencas.md), `regras/consulta.gd` virou `regras/doencas.gd`, os dias não acabam mais e o exame do baço usa cinco doenças. Os números abaixo são da versão com duas.

Medicina ensina um exame novo. Plantas muda os preços. Os dois servem para curar melhor **e** para enganar melhor.
Os números foram inventados para o jogo e não servem como informação médica.

## O que mudou ao jogar

- **Dois pacientes por dia**, dez na semana. O segundo aparece no alpendre quando o primeiro vai embora.
- **Visitas:** quando chega uma notícia, aparece uma placa na porta da pessoa. Vá até lá e aperte **E**. Vale 3 pontos na habilidade que você usou com ela.
- **Ervas:** há três moitas na rua. Colher (**E**) vale 2 pontos em plantas, e elas voltam no dia seguinte.
- **Exame do baço:** com medicina 2, a consulta ganha o botão "Apalpar o baço antes de decidir".

| Nível de plantas | Uma dose de quinino custa | O tônico vende por |
|---:|---:|---:|
| 1 | 4 | 12 |
| 2 | 2 | 14 |
| 3 ou mais | 1 | 16, e mais 2 por nível |

O tônico mais caro é uma escolha minha para manter a neutralidade: quem conhece ervas também sabe dar a ele cor e gosto de remédio.
Medicina também tem os dois lados: o exame mostra quem deve sarar sozinho, e é a esse que um charlatão vende sem medo.

Medicina 3 em diante ainda não traz nada novo.

## A matemática, do zero

### Bayes duas vezes

Sem exame, o calafrio leva a chance de maleita de 30% para 66%: são 27 doentes entre 41 pessoas ([passo 1](passo-1-consulta.md)).
O baço incha em 70% de quem tem maleita e em 10% dos outros. Separe as **mesmas 41 pessoas** outra vez:

| | Baço inchado | Baço normal |
|---|---:|---:|
| 27 com maleita | 27 × 0,70 = 18,9 | 27 × 0,30 = 8,1 |
| 14 com outra febre | 14 × 0,10 = 1,4 | 14 × 0,90 = 12,6 |
| Total | 20,3 | 20,7 |
| Chance de maleita | 18,9 ÷ 20,3 = **93%** | 8,1 ÷ 20,7 = **39%** |

Pessoas quebradas, como 18,9, são normais: é a média esperada, não gente de verdade.

A regra é: **a resposta da primeira conta vira o ponto de partida da segunda.** Com 66% de partida e baço inchado:

```
0,6585 × 0,70 = 0,461      doentes com a pista
0,3415 × 0,10 = 0,034      outros com a pista
0,461 ÷ (0,461 + 0,034) = 0,93
```

Isso só vale porque, no jogo, o baço e o calafrio são sorteados separadamente para cada tipo de doença.
Se uma pista já trouxesse a outra junto, contar as duas seria contar a mesma informação duas vezes.

As quatro combinações:

| | Baço inchado | Baço normal |
|---|---:|---:|
| **Com calafrio** | 93% | 39% |
| **Sem calafrio** | 27% | 2% |

Com o quinino a 4 moedas, tratar rende em média mais honra que admitir acima de 53%. Então o exame **muda a decisão** de quem tem calafrio: com baço normal, a chance cai para 39%, e admitir passa a ser melhor.

### Quanto vale o quinino barato

De cada 100 febris, 41 têm calafrio e 27 deles têm maleita. Tratando só esses 41:

```
27 × 10 − 41 × 4 = 270 − 164 = 106      plantas 1
27 × 10 − 41 × 2 = 270 −  82 = 188      plantas 2
27 × 10 − 41 × 1 = 270 −  41 = 229      plantas 3
```

Divida por 10 para ter a semana de dez pacientes: **10,6**, **18,8** e **22,9** moedas.

## `regras/consulta.gd`

| Código | O que faz |
|---|---|
| `atualizar(chance, sinal_se_doente, sinal_se_outra)` | O Bayes geral: recebe a chance que você já tinha e devolve a nova. |
| `BACO_SE_DOENTE if inchado else 1.0 - BACO_SE_DOENTE` | Se está inchado usa 0,70. Se não está, usa o que falta para 1: 0,30. |
| `CUSTO_DO_QUININO[plantas - 1]` | A lista começa em 0, então o nível 1 fica na posição 0. |
| `PRECO_DO_TONICO + TONICO_POR_NIVEL * (plantas - 1)` | 12 mais 2 por nível acima do primeiro. |
| `func resolver(acao, doente, plantas := 1)` | `:= 1` é um valor padrão: quem não informar o nível recebe os preços do passo 1. |

## `regras/partida.gd`

| Código | O que faz |
|---|---|
| `EFEITOS[acao].agora.duplicate()` | Copia a linha da tabela. Sem a cópia, mudar o preço mudaria a tabela original. |
| `if examinou and efeito.habilidade != "medicina"` | Examinar também é praticar medicina, mas cada habilidade conta uma vez por paciente. |
| `if caso.visitado: return` | A segunda visita à mesma pessoa não ensina de novo. |
| `(dia - 1) * PACIENTES_POR_DIA + atendidos_hoje` | A posição na lista da semana. No dia 3, já tendo atendido um: 2 × 2 + 1 = 5. |

## `telas/consulta.gd`

| Código | O que faz |
|---|---|
| `%Examinar.visible = Partida.nivel("medicina") >= 2` | A comparação dá verdadeiro ou falso, e isso decide se o botão aparece. |
| `examinou = true` | Lembra que houve exame, para a `Partida` contar a prática. |
| `caderno.text = texto_do_exame(...)` | Troca o texto do caderno pela segunda conta. |

## `vila/vila.gd`

| Código | O que faz |
|---|---|
| `mini(Partida.noticias.size(), portas.size())` | O menor dos dois números. São seis portas, e a noite traz no máximo seis notícias: dois pacientes em cada um dos três dias anteriores. |
| `visitas.append({"caso": ..., "ficha": ..., "porta": ...})` | Guarda juntos o que aconteceu, quem é a pessoa e onde ela mora. |
| `Vector2(ate_ele.x, ate_ele.z).length()` | Mede só no chão. A placa fica no alto, e a altura não deve contar. |
| `if pode_falar(): ... elif visita: ... elif erva_perto():` | Se houver mais de uma coisa por perto, vale esta ordem. |

## Para experimentar

1. No papel: faça a conta de "sem calafrio e baço inchado" partindo de 3 doentes e 56 outros. Deve dar 27%.
2. Mude `BACO_SE_OUTRA_FEBRE` para `0.70`, igual aos doentes. O que o exame passa a dizer? Pense antes de rodar.
3. Jogue uma semana colhendo todas as ervas. Em que dia plantas chega ao nível 2?

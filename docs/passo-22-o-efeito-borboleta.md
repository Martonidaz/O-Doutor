# Passo 22: o efeito borboleta, linha a linha

O que você faz, ou deixa de fazer, volta dias depois em outro lugar. Curar o ferreiro hoje faz uma casa queimada ficar
pronta mais cedo na semana que vem.

## O que mudou ao jogar

- **Consequências:** 58 "ondas" mudam a sua honra, a sua fama, as pessoas, o mapa e o fim da história. Não visitar quem piorou também conta.
- **O que você mudou:** no menu (Esc), este botão mostra cada causa e o seu efeito: "Dia 5. Você curou Mestre Firmino. Por isso, no dia 8...".
- **Obras:** uma casa destruída volta em etapas: esteios, varas, barro, caibros e telhas. Os vizinhos martelam na sua frente.
- **Ajudar:** você pode martelar, pagar mais mãos ou convencer quem desistiu.
- **Pedras:** jogue uma pedra numa casa. A resposta depende de quem mora ali, da hora e da amizade entre vocês.
- **Cacos:** o que quebra fica no chão. Varra, ou espere um vizinho varrer.
- **Fogo e água:** uma lamparina arremessada põe fogo em casa, loja, caixote e barril. A água do poço apaga, e o que está molhado não queima.
- **Acasos:** há 12, como o boi solto, o retratista, os gafanhotos e o incêndio. Passar reto também é uma escolha.

## As três peças

1. **A crônica** é uma lista do que aconteceu: dia, o quê e com quem.
2. **A onda** é uma regra em `textos/borboleta.json`: quando acontecer isto, daqui a tantos dias acontece aquilo.
3. **A noite** é quando tudo é conferido, em `Borboleta.passar_a_noite`.

O caminho é sempre o mesmo:

```
ação  →  anotar  →  a onda combina?  →  espera alguns dias  →  muda a vila  →  notícia de manhã
```

### Anotar, linha a linha

Qualquer parte do jogo chama `Partida.anotar("curou", "Firmino")`. Por dentro:

```gdscript
p.cronica.append({"dia": p.dia, "o_que": o_que, "quem": quem})
if p.cronica.size() > LEMBRA:
	p.cronica.pop_front()
for onda: Dictionary in textos().ondas:
	if onda.quando == o_que and onda.get("quem", quem) == quem and serve(p, onda, quem):
		var demora: Array = onda.get("demora", [1, 2])
		p.ondas.append({"dia": p.dia + p.acaso.randi_range(int(demora[0]), int(demora[1])), ...})
```

- `append` põe o fato no fim da lista.
- `LEMBRA` vale 300. Se a lista passa disso, `pop_front` tira o mais antigo. Assim, a partida guardada não cresce para sempre.
- O `for` olha cada onda, uma por uma.
- `onda.quando == o_que`: a onda esperava este acontecimento?
- `onda.get("quem", quem) == quem`: se a onda não diz de quem é, vale o próprio `quem`, e a comparação dá sempre certo. É o jeito de dizer "serve para qualquer pessoa".
- `serve` confere o resto: se já passou, se falta repetir mais vezes e se a sorte deixou.
- `randi_range(2, 3)` sorteia um inteiro, com as duas pontas incluídas. Somado ao dia de hoje, dá o dia da chegada.

### Escrever uma onda nova

Não é preciso mexer no código. Esta é uma onda inteira:

```json
{"id": "ferramentas", "quando": "curou", "quem": "Firmino", "demora": [2, 3],
 "efeito": {"muda": ["ferramentas"], "desfaz": ["forja_fria"]},
 "causa": "Você curou Mestre Firmino.",
 "noticia": "Mestre Firmino voltou à forja..."}
```

| Campo | O que faz |
|---|---|
| `quando`, `quem` | O acontecimento e, se quiser, a pessoa |
| `vezes`, `dias` | Só passa depois de tantas vezes, nos últimos tantos dias |
| `demora` | O mínimo e o máximo de dias até chegar |
| `chance` | De 0 a 1. Sem ela, é certo |
| `se`, `se_nao` | Uma marca da história, ou uma mudança da vila, que precisa haver ou faltar |
| `efeito` | `honra`, `fama`, `dinheiro`, `sente`, `muda`, `desfaz`, `estraga`, `constroi`, `marca` e `anota` |

`anota` faz uma onda levantar outra. É assim que uma cura pequena vai longe.

## A matemática, do zero

### Uma obra é uma divisão

```
dias que faltam = (total − feito) ÷ ritmo,  arredondado para cima
```

Uma janela leva 1 dia, uma loja 6 e uma casa 8. O ritmo normal é 1 dia de obra por dia.

| Situação | Ritmo | Conta para a casa | Dias |
|---|---:|---|---:|
| Normal | 1,0 | 8 ÷ 1,0 | 8 |
| Com as ferramentas do ferreiro | 1,5 | 8 ÷ 1,5 = 5,33 | 6 |
| Sem o ferreiro | 0,7 | 8 ÷ 0,7 = 11,4 | 12 |

Arredonda-se para cima (`ceili`) porque 5,33 dias quer dizer que, no quinto dia, ainda falta um pedaço.
Se chove, o ritmo cai 0,4: barro molhado não seca.

Uma casa meio queimada (dano 0,5) já começa com `8 × (1 − 0,5) = 4` dias feitos.

### De um número para um desenho

A obra é um número `t`, de 0 a 1. O barro ocupa o trecho de 0,30 a 0,68. Quantas peças de barro aparecem?

```
fração da etapa = (t − começo) ÷ (fim − começo),  presa entre 0 e 1
peças = total × fração
```

Com `t = 0,49`: `(0,49 − 0,30) ÷ (0,68 − 0,30) = 0,19 ÷ 0,38 = 0,5`. Metade do barro.

Essa conta se chama **interpolação linear inversa**: transforma uma posição num trecho em "quanto do trecho já andei".
`clampf` prende o resultado: antes da etapa dá 0, depois dá 1.

Todas as peças de uma etapa são uma `MultiMesh`: o mesmo cubo repetido, desenhado de uma vez. Mudar `visible_instance_count`
custa quase nada, e o celular agradece.

### O fogo: uma soma dentro de outra

A força do fogo cresce 0,016 por segundo e começa em 0,3. O dano soma a força a cada instante:

```
força(t) = 0,3 + 0,016 t
dano a cada segundo = 0,011 × força
```

A força chega a 1 em `(1 − 0,3) ÷ 0,016 = 43,75` segundos. O dano até ali é a **área embaixo da reta** da força.
A reta vai de 0,3 a 1, e a área é a média vezes o tempo:

```
média = (0,3 + 1) ÷ 2 = 0,65
dano  = 0,011 × 0,65 × 43,75 = 0,31
```

Daí em diante, a força é 1 e o dano cresce 0,011 por segundo. Isso dá os prazos de quem quer salvar a casa:

| Dano | Quando, sem água | O que acontece |
|---:|---:|---|
| 0,15 | 27 s | Deixa de ser só susto |
| 0,60 | 70 s | A família perdeu tudo |
| 1,00 | 106 s | Não sobrou nada |

Cada balde seu tira 0,34 da força. No fogo mais forte, são 3 baldes: `3 × 0,34 = 1,02`. O de um vizinho tira um terço disso.
Somar uma taxa muitas vezes para achar o total é o que a faculdade chama de **integral**. O jogo faz essa soma 60 vezes por segundo.

### Recomeçar ou não

Quem perdeu tudo pode desistir. A chance de recomeçar é:

```
0,65 + honra ÷ 400 + intimidade ÷ 400    (+ 0,15 com ferramentas), presa entre 0,25 e 0,95
```

- Honra 0 e ninguém próximo: 65%.
- Honra 100 e intimidade 40: `0,65 + 0,25 + 0,10 = 1,00`, presa em 95%.
- Honra −100: `0,65 − 0,25 = 40%`.

O preso existe para nada ser impossível nem garantido.

Uma obra parada ainda tem 7% de chance por noite de recomeçar sozinha. Depois de `n` noites, a chance de continuar parada é
`0,93` multiplicado por si mesmo `n` vezes:

```
0,93 elevado a 10 = 0,48
```

Em 10 noites, metade delas já voltou. Em média, são `1 ÷ 0,07 = 14` noites. A média é maior que a metade porque umas poucas
demoram demais e puxam a conta. Essa é a **distribuição geométrica**: quantas tentativas até dar certo.

### A sorte que não muda se você recarregar

```gdscript
acaso.seed = hash([semente, dia])
```

- `semente` é sorteada uma vez, quando a partida começa, e fica guardada.
- `hash` mistura a semente com o dia e devolve um número. A mesma entrada dá sempre a mesma saída.
- `seed` é o ponto de partida do sorteio. Do mesmo ponto saem os mesmos números.

Abrir a partida de novo não troca o acaso de amanhã. E dá para testar: a mesma semente produz os mesmos 38 dias.

### A pedra na janela

A pedra bate num ponto do mundo. `to_local` traduz o ponto para as medidas da casa: x para o lado, y para cima, z para a frente.
Aí a pergunta fica simples:

```gdscript
if ponto.z < 1.7 or absf(ponto.y - 1.65) > 0.75 or absf(absf(ponto.x) - 1.6) > 0.7:
	return ""
```

- `ponto.z < 1.7`: bateu do lado ou atrás.
- `absf(ponto.y - 1.65)` é a distância até a altura do meio da janela. `absf` tira o sinal.
- `absf(ponto.x)` dobra a casa ao meio: as duas janelas, em −1,6 e +1,6, viram uma só. Uma conta serve para as duas.

## A mesma pedra, quatro respostas

`resposta_da_casa` lê as perguntas de cima para baixo e para na primeira que serve.

| Quem mora | De tarde | De noite | De madrugada |
|---|---|---|---|
| Pessoa comum | reclama | chama o soldado | chama o soldado |
| Quem gosta de briga | reclama | sai para brigar | atira para o alto |
| Amigo seu, primeira pedra | ri | ri | ri |
| Quem reza, primeira pedra | reza | reza | reza |

A ordem das perguntas importa. O brigão vem antes do amigo: um amigo brigão, de madrugada, ainda atira.

## Onde está cada coisa

| Arquivo | O que faz |
|---|---|
| `regras/borboleta.gd` | Só contas: crônica, ondas, obras, pedrada e acaso. Não desenha nada |
| `textos/borboleta.json` | Ondas, acasos, boatos e falas |
| `vila/borboleta.gd` | O que se vê: pedras, cacos, baldes, vizinhos e visitantes |
| `vila/obra.gd` | A casa subindo e os trabalhadores |
| `vila/incendio.gd` | O fogo |

Separar a conta do desenho deixa testar um mês de consequências em menos de um segundo, sem abrir janela.

## Conferir

```
godot --headless --fixed-fps 60 --path . -s testes/testar.gd
godot --headless --fixed-fps 60 --path . -s testes/jogar_borboleta.gd
```

## Para treinar

1. Quantos dias leva a casa, do zero, com ferramentas e chuva todo dia? (Ritmo: `1 + 0,5 − 0,4`.)
2. Escreva uma onda para `"quando": "varreu"`, com `"vezes": 5`. O que a vila diria de um doutor que varre?
3. Se cada noite tivesse 20% de chance de recomeçar, em quantas noites metade das obras voltaria? Multiplique 0,8 por si mesmo até passar de 0,5.

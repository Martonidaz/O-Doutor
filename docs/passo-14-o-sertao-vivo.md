# Passo 14: o sertão vivo, linha a linha

Plantas de verdade, bichos novos, nado no açude, chuva fora da história e lugares próprios nas outras cidades.

## O que há de novo e onde achar

| O quê | Onde |
|---|---|
| Aroeira | a leste, depois da feira |
| Cumaru | a oeste, perto da olaria |
| Mamona | na trilha do açude |
| Trombeta | ao lado do cemitério |
| Mestre Quirino e o lajedo | Pedra Branca |
| Tia Bernarda e a mina | Serra Dourada |
| Seu Anselmo e o arraial | entre as duas cidades, a leste da estrada |
| Nadar | no açude, em dia de chuva ou a partir de 1880 |

No minimapa, as plantas são pontos amarelos. Cada encontro vale uma vez por dia e tem três caminhos.

## O que é verdade e o que é do jogo

O jogo não ensina preparo nem quantidade de nenhuma planta. Isso é de propósito: **não use nada daqui como remédio.**

| Planta | O que a fonte diz | Fonte lida |
|---|---|---|
| Aroeira-do-sertão | A casca é usada no Nordeste contra inflamação e ferida. A árvore está ameaçada pela exploração. | [UFC](https://periodicos.ufc.br/medicinaeplantae/article/download/95329/251575/371709) |
| Cumaru, ou umburana-de-cheiro | Usado em asma, bronquite e resfriado. O principal componente da casca é a cumarina. Também está em perigo. | [Embrapa, Documentos 208](https://www.infoteca.cnptia.embrapa.br/infoteca/bitstream/doc/159204/1/SDC208.pdf) |
| Mamona | A semente tem ricina, um veneno. O óleo não tem. | [Embrapa, Documentos 134](https://www.infoteca.cnptia.embrapa.br/infoteca/bitstream/doc/273864/1/DOC134.pdf) e [Manual MSD](https://www.msdmanuals.com/pt/profissional/lesões-intoxicação/intoxicação/intoxicação-por-plantas) |
| Trombeta | Causa delírio e alucinação. | [WikEM](https://wikem.org/wiki/Jimson_weed/pt) |

- **O que Tia Bernarda conta tem base:** a [Lei 2.040, de 28 de setembro de 1871](https://www.planalto.gov.br/ccivil_03/leis/lim/lim2040.htm), trata do pecúlio, que é o dinheiro guardado pela pessoa escravizada. Os personagens e a mina são inventados.
- **A pergunta de Seu Anselmo é antiga:** é o navio de Teseu, dos gregos. Se todas as peças foram trocadas, ainda é o mesmo navio? Aqui o navio virou rabeca.
- **A asa-branca que some na seca** é tradição popular. Não achei um estudo que confirme.
- **O mastruz ficou de fora**, porque a página da fonte não abriu.

## A matemática, do zero

### 1. A chuva muda o ponto de partida de Bayes

No [passo 6](passo-6-casa-e-doencas.md), antes de qualquer pergunta, 25 de cada 100 doentes têm maleita. Isso se chama **chance de saída**.
Na chuva, o jogo dá à maleita o dobro do peso. O número 2 é inventado para o jogo.

| Doença | Peso normal | Peso na chuva | Peso ÷ 1,25 |
|---|---|---|---|
| maleita | 0,25 | 0,50 | **0,40** |
| resfriado | 0,35 | 0,35 | 0,28 |
| disenteria | 0,18 | 0,18 | 0,144 |
| pneumonia | 0,12 | 0,12 | 0,096 |
| escorbuto | 0,10 | 0,10 | 0,08 |
| **soma** | **1,00** | **1,25** | **1,00** |

Chances precisam somar 1, e a soma virou 1,25. Por isso cada peso é dividido por 1,25. Esse ajuste se chama **normalizar**.

A lição vale fora do jogo: o mesmo sinal, no mesmo paciente, pode dar outra conclusão se o ponto de partida mudou. É o que acontece quando um modelo treinado num mês calmo é usado num mês agitado.

O código, em `regras/doencas.gd`:

```gdscript
static func de_saida(chove := false) -> Dictionary:
	var pesos := {}
	var total := 0.0
	for doenca: String in DOENCAS:
		pesos[doenca] = DOENCAS[doenca].chance * (2.0 if chove and doenca == "maleita" else 1.0)
		total += pesos[doenca]
	for doenca: String in pesos:
		pesos[doenca] /= total
	return pesos
```

1. `chove := false` é um valor de reserva: quem não informar nada recebe a conta de sempre.
2. `pesos` é a tabela que vamos devolver, e `total` é a soma, que começa em zero.
3. O primeiro `for` passa por cada doença. O peso é a chance vezes 2, se chove e a doença é a maleita, ou vezes 1 nos outros casos.
4. `total += ...` acumula a soma.
5. O segundo `for` só pode vir depois, porque precisa do total pronto. `/=` quer dizer "divida e guarde no mesmo lugar".

O teste sorteia 4 mil doentes na chuva e confere que perto de 40% têm maleita.

### 2. Quantos metros de água há aqui?

O açude é um círculo, e o fundo desce como uma rampa: 40 centímetros para cada metro que você anda para dentro.

```
fundura = (raio − distância até o meio) × 0,4        no máximo 1,30 m
```

Com raio 8,4: a 7 metros do meio, `(8,4 − 7) × 0,4 = 0,56 m`. A 5 metros, `3,4 × 0,4 = 1,36`, que vira 1,30.

A distância até o meio vem de Pitágoras: `√(x² + z²)`. É o que `Vector2(x, z).length()` faz.

Na seca a água é uma poça achatada. Dividir x e z pelo tamanho da poça desfaz o achatado, e a mesma conta serve para a poça e para o açude cheio.

### 3. O chão não mudou: quem desce é o boneco

Cavar um buraco no mapa daria trabalho para a física e para o celular. O truque é outro:

- o corpo que esbarra nas coisas continua andando no chão plano;
- o boneco, que é só o desenho, desce tantos metros quanto a fundura;
- a água não é transparente, e esconde o que ficou embaixo dela.

### 4. A folga que evita o pisca-pisca

Ele começa a nadar com **0,95 m** de água e só volta a pisar com **0,80 m**.
Se os dois números fossem iguais, quem parasse bem na linha trocaria de nado para passo 60 vezes por segundo.
Essa folga se chama **histerese**. O termostato da geladeira usa a mesma ideia.

```gdscript
if (agua > (FUNDO - 0.15 if nadando else FUNDO)) != nadando and cavalo == null:
	mergulhar(not nadando)
```

1. O número comparado depende de como ele está: 0,80 se já nada, 0,95 se não.
2. A comparação diz se ele *deveria* estar nadando.
3. `!= nadando` quer dizer "e não é assim que ele está". Só então ele troca.
4. A cavalo ninguém nada.

### 5. O voo do urubu

Um ponto que gira num círculo tem `x = cos(ângulo) × raio` e `z = sen(ângulo) × raio`.
O ângulo cresce com o tempo. Uma volta inteira é `TAU` (6,28 radianos) e dura 11 segundos, então `ângulo = tempo × TAU ÷ 11`.

## A chuva

- De 1878 a 1879 chove **um dia em cada sete** (dias 6, 13, 20...). O resto dividido por 7 decide: `dia % 7 == 6`. O dia seguinte ainda tem folhas, e depois a seca volta.
- A partir de 1880, continua como era: um dia de chuva em cada três.
- Quando chove, aparecem poças, o açude sobe, a asa-branca volta e a maleita pesa mais.

## Os bichos

Todos usam a mesma máquina de estados de `vila/bicho.gd`: parado, andando, fugindo. O que muda é a linha de cada um na tabela `JEITOS`. Para mudar o medo da galinha, mude um número.

| Bicho | O que faz |
|---|---|
| Galinha | cisca o chão e corre de quem chega perto |
| Jumento | fica no canto dele e aceita carinho |
| Caititu | vive no mato, em dupla, e foge de longe |
| Asa-branca | voa quando você chega, e some na seca |
| Urubu | gira em cima do cemitério |

`cercado` é até onde cada um pode ir. `limit_length(cercado)` encurta a seta que vai do centro ao bicho quando ela passa do tamanho permitido.

## Como acrescentar um encontro seu

1. Em `regras/lugares.gd`, ponha o nome e o ponto em `ACHADOS`.
2. Em `textos/sertao.json`, copie um bloco e troque os textos. Se tiver `veste`, é gente. Se não tiver, é planta.
3. Se for planta, desenhe a forma em `vila/plantas.gd`.
4. Rode os testes. Eles reclamam se faltar algum pedaço.

## Celular

Medido no modo celular com `testes/medir.gd`, seco e com chuva, em seis lugares. O limite é de 1.000 desenhos e 500 mil triângulos por imagem.

| | Pior caso |
|---|---|
| Desenhos | 951, na estrada |
| Triângulos | 388 mil, na praça com chuva |

A estrada já passava do limite antes desta mudança: eram 1.042 desenhos. Agora mãos, sapatos e olhos de bicho somem mais perto, com a regra que o mapa já usava. Isso conta desenhos, e não quadros por segundo: a velocidade no seu celular ninguém mediu ainda.

## Como testar

```
godot --headless --path . --script res://testes/testar.gd
godot --headless --path . --fixed-fps 60 --script res://testes/jogar_sertao.gd
```

As falas novas têm gravação. Como elas são feitas está em [passo-10-as-vozes.md](passo-10-as-vozes.md).

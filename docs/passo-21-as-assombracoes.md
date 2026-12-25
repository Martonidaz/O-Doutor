# Passo 21: as assombrações, linha a linha

Há seis coisas estranhas para encontrar de noite, da capela de Olho d'Água até a praia de Fortaleza. Você decide se vive cada uma, se procura a causa ou se vai embora.

> **Aviso:** a tabela abaixo entrega as surpresas. Para descobrir jogando, ande de noite e repare nos avisos pequenos no alto da tela.

## O que há, e onde

| Assombração | Onde | Se você acredita | Se você procura a causa |
|---|---|---|---|
| O sino da capela | Olho d'Água, ao lado da porta da capela | toca junto com quem não se vê | uma coruja presa na corda |
| A procissão das almas | Olho d'Água, na rua, até a capela | guarda a vela, que amanhece osso | uma beata de lençol, e duas almas a mais na conta |
| O poço que responde | Pedra Branca | conta a verdade ao poço | um menino fugido, escondido nas pedras |
| O cavaleiro que não chega | na estrada, antes de Serra Dourada | dá passagem | o ar frio da noite, que traz o som de longe |
| Os homens da rede | no mato a oeste de Barra das Almas | ajuda a carregar | farinha roubada de quem roubava |
| Pegadas de luz | na praia, a oeste do trapiche | fica parado ao lado delas | bichinhos do mar que brilham |

1. Elas só aparecem de noite, sem chuva, e com você por perto.
2. Cada escolha deixa um recado na manhã seguinte e uma folha no caderno das lendas.
3. Depois das seis, Bento escreve o que pensa. Há três finais, conforme você acreditou mais, explicou mais ou ficou no meio.

## Como não viver nada disso

| Jeito | O que acontece |
|---|---|
| Passar direto | Nada. O sinal não abre janela nem prende você. |
| **Ir embora. Hoje não** | Não muda honra, fama nem vida. Ela não volta nesta noite, mas pode voltar em outra. |
| Pausa, Opções, página Textos, **Assombrações de noite** | Desliga as seis. O que você já viveu continua no caderno. |

As lendas dos passos 15 e 17 não entram nessa opção.

## Onde está cada parte

| Arquivo | O que faz |
|---|---|
| `regras/assombros.gd` | A chance de cada noite, o sorteio e as contas do eco e da corda. |
| `textos/assombros.json` | Tudo o que se lê, com as duas escolhas e o recado da manhã. |
| `vila/assombros.gd` | Monta, move, toca os sons e abre a conversa. |
| `testes/jogar_assombros.gd` | Vive as seis, foge de uma, explica outra e desliga todas. |

## A matemática, do zero

### 1. Qual é a chance desta noite?

```gdscript
static func chance(marcas: Array, bebado: bool, fraco: bool) -> int:
	return clampi(BASE + (COM_CACHACA if bebado else 0) + (COM_FRAQUEZA if fraco else 0)
		+ POR_ESCOLHA * (quantos(marcas, VIVEU) - quantos(marcas, EXPLICOU)), 10, 90)
```

1. `BASE` é 40: em cada cem noites, uma assombração aparece em mais ou menos 40.
2. `COM_CACHACA if bebado else 0` soma 20 se você bebeu, e zero se não bebeu.
3. `COM_FRAQUEZA` soma 15 se você está fraco.
4. `POR_ESCOLHA` é 5. Cada uma que você viveu soma 5, e cada uma que explicou tira 5.
5. `clampi(valor, 10, 90)` segura o resultado entre 10 e 90. Nunca é certeza, para nenhum lado.

| Situação | Conta | Chance |
|---|---|---|
| sóbrio e forte | 40 | 40% |
| bebeu | 40 + 20 | 60% |
| bebeu e está fraco | 40 + 20 + 15 | 75% |
| sóbrio, viveu 3 | 40 + 5 × 3 | 55% |
| sóbrio, explicou 3 | 40 − 5 × 3 | 25% |

### 2. Por que fechar e abrir o jogo não muda a sorte?

```gdscript
static func sorte(id: String, data: int) -> int:
	var dado := RandomNumberGenerator.new()
	dado.seed = hash("%s em %d" % [id, data])
	return dado.randi_range(0, 99)
```

1. O computador não sorteia de verdade. Ele faz uma conta que começa num número, a **semente**, e o resultado parece sorteio.
2. A mesma semente dá sempre o mesmo resultado.
3. `"%s em %d" % [id, data]` junta o nome e o dia num texto, como `poco em 7`.
4. `hash` transforma esse texto num número, que vira a semente. Outro dia dá outro texto, e outra semente.
5. `randi_range(0, 99)` devolve um inteiro de 0 a 99. São cem valores.
6. A assombração aparece se `sorte < chance`. Com chance 40, servem os valores de 0 a 39, que são 40 dos cem.

Então a noite já está decidida quando começa. O que muda no meio dela é você: quem bebe passa de 40 para 60, e um número 52, que não servia, passa a servir.

### 3. Quanto tempo até encontrar uma?

Com chance de 40%, a chance de **não** aparecer numa noite é 1 − 0,40 = 0,60. Para falhar várias noites seguidas, multiplica-se.

| Noites no mesmo lugar | Não apareceu nenhuma vez | Já apareceu |
|---|---|---|
| 1 | 0,60 | 40% |
| 2 | 0,60² = 0,36 | 64% |
| 3 | 0,60³ ≈ 0,22 | 78% |
| 5 | 0,60⁵ ≈ 0,08 | 92% |

Em média são 1 ÷ 0,40 = **2,5 noites**. A procissão demora mais, porque dá lugar ao sino. Ela só aparece quando o sino não aparece: 0,40 × 0,60 = 0,24, ou 24% das noites, enquanto o sino não estiver resolvido.

### 4. O eco do poço está atrasado?

```gdscript
static func eco(metros: float) -> float:
	return 2.0 * metros / 340.0
```

1. O som anda uns 340 metros por segundo no ar.
2. Tempo é distância dividida por velocidade.
3. A voz desce e volta. Por isso a distância conta duas vezes: `2.0 * metros`.
4. Num poço de 12 metros: 2 × 12 ÷ 340 = 24 ÷ 340 ≈ **0,07 segundo**.

O ouvido nem separa a voz de um eco tão rápido. No jogo, a resposta leva três segundos. Para o eco demorar isso, o poço teria de ter 340 × 3 ÷ 2 = **510 metros**. É assim que Bento percebe que aquilo não é eco.

### 5. A que ritmo a corda balança?

```gdscript
static func vaivem(comprimento: float) -> float:
	return TAU * sqrt(comprimento / 9.8)
```

1. Uma corda com um peso na ponta é um **pêndulo**.
2. `9.8` é a gravidade: a cada segundo de queda, a velocidade cresce 9,8 metros por segundo.
3. `sqrt` é a raiz quadrada, o número que, vezes ele mesmo, dá o que está dentro.
4. `TAU` é 2π, uns 6,28.
5. Com 2,4 metros: 2,4 ÷ 9,8 ≈ 0,245. A raiz é uns 0,495. Vezes 6,28, dá **3,1 segundos** para ir e voltar.
6. O sino toca a cada três balanços, uns 9,3 segundos.

Por causa da raiz, uma corda quatro vezes mais comprida demora só o dobro. A fórmula vale para balanços pequenos, como este.

### 6. O sorteio é honesto?

O teste olha 4.000 noites para cada assombração, com chance de 40%.

1. O esperado é 0,40 × 4.000 = 1.600 noites.
2. O **desvio padrão** da proporção diz quanto ela costuma se afastar: √(p × (1 − p) ÷ n).
3. √(0,40 × 0,60 ÷ 4.000) = √0,00006 ≈ 0,0077, ou uns 0,8 ponto.
4. O teste aceita 3 pontos para cada lado, de 37% a 43%. São quase quatro desvios, e um sorteio certo quase nunca reprova.

## O peso no celular

Medi os seis lugares à noite, em quatro direções, com as configurações de celular, em 640x360.

| Lugar | Pior vista com ela | Pior vista sem ela | Maior acréscimo numa vista |
|---|---|---|---|
| sino | 978 | 978 | 3 |
| procissão | 857 | 851 | 6 |
| poço | 701 | 701 | 1 |
| tropel | 711 | 712 | 1 |
| rede | 544 | 511 | 84 |
| pegadas | 413 | 412 | 1 |

1. O número conta desenhos por quadro, e o limite do jogo é 1.000.
2. As nove almas da procissão saem em poucos desenhos, porque a mesma peça é desenhada nove vezes de uma vez só (`MultiMesh`).
3. A rede custa mais porque leva dois homens de corpo inteiro. Fica num lugar vazio, com folga.
4. Perto da capela já eram 978 antes. Uma construção nova ali passaria do limite.
5. No tropel, uma pessoa que entra ou sai da vista entre as duas medidas explica a diferença de 1.
6. A medida é do computador. Não foi feita num celular de verdade.

## O que vem da tradição e o que é do jogo

| Assombração | O que existe fora do jogo | Inventado para o jogo |
|---|---|---|
| Procissão das almas | em Mariana, Minas Gerais, conta-se da mulher que espiava pela janela e guardou uma vela, que virou osso | a beata, e a conta que não fecha |
| Os homens da rede | levar o morto numa rede, costume do sertão | a farinha e a sombra que falta |
| Pegadas de luz | seres microscópicos do mar brilham quando a água é agitada | as pegadas pequenas |
| O cavaleiro que não chega | de noite, com o chão frio e o ar de cima mais quente, o som se curva para baixo e vai mais longe | a poeira e o recado |
| O sino | a coruja rasga-mortalha, tida como aviso de morte | a corda curta demais |
| O poço | a conta do eco | a voz e o menino |

1. A história da vela que vira osso é de Minas. O jogo a levou para o sertão.
2. O enterro em rede e a crença na rasga-mortalha são de conhecimento geral, sem uma página conferida para este passo.
3. "Homens que levavam gente para a estrada" e a "comissão" são da história do jogo. Nenhum nome ali é de uma pessoa real.

Fontes: [procissão em Mariana](https://www.jb.com.br/cultura/noticias/2016/03/26/procissao-cultural-encena-lendas-do-folclore-popular-nas-ruas-de-mariana.html), [a vela e o osso](https://www.diariodolitoral.com.br/variedades/cultura/quaresma-por-que-nao-se-deve-espiar-por-frestas-de-janelas-as-sextas/), [o mar que brilha](https://www.correiobraziliense.com.br/cbradar/poucos-sabem-qual-e-a-explicacao-para-o-mar-brilhar-a-noite-em-algumas-praias/) e [o som à noite](https://www.comsol.com/blogs/why-sounds-travel-farther-at-night).

## Como testar

```
godot --headless --path . --fixed-fps 60 --script res://testes/testar.gd
godot --headless --path . --fixed-fps 60 --script res://testes/jogar_assombros.gd
```

O primeiro confere as contas, os textos e as vozes. O segundo joga as seis.

Para ver jogando: atenda até acabar a fila e espere a noite. Em Olho d'Água, olhe para a capela e para a rua. Se não houver nada, durma e tente na noite seguinte.

## Para experimentar

1. Em `regras/assombros.gd`, mude `BASE` de 40 para 80. Quantas noites, em média, até encontrar uma? Faça a conta antes: 1 ÷ 0,80.
2. Mude `CORDA` de 2,4 para 1,2 em `vila/assombros.gd`. O balanço vai demorar a metade? Confira com a raiz.
3. Com que profundidade o eco do poço levaria um segundo? Use 340 × t ÷ 2.

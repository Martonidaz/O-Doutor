# Passo 16: cada um do seu jeito, linha a linha

Antes, todo mundo era o mesmo boneco com outra cor de roupa. Agora cada pessoa tem altura, peso, tom de pele,
rosto, cabelo, chapéu, roupa e jeito de andar. O Bento não mudou: quem o veste é o [guarda-roupa](passo-14-o-guarda-roupa.md).

## Quem é quem

| Quem | De onde vem a aparência |
|---|---|
| Quem tem nome (70 fichas) | escrita à mão em `textos/aparencias.json` |
| Parente de um paciente | sorteado, com o tom de pele perto do tom do paciente se for do mesmo sangue |
| Soldado, devoto, capanga, cangaceiro | corpo sorteado, roupa do papel |
| Quem passa na rua e os vizinhos sem história | tudo sorteado |

## Para mudar um personagem

Edite `textos/aparencias.json`. Não precisa mexer em código. Exemplo, com alguns campos do Mestre Quirino:

```json
"Mestre Quirino": {"altura": 1.64, "porte": 0.8, "cor_pele": "7d4d34", "cabelo": "raspado",
  "barba": "por_fazer", "chapeu": "palha", "pe": "descalco", "pecas": ["camisa", "lenco"], "andar": "arrastado"}
```

| Campo | O que é | Valores |
|---|---|---|
| `altura` | em metros | 1,00 (criança) a 1,90 |
| `porte` | largura do corpo | 0,76 (magro) a 1,45 (gordo); 1 é o meio |
| `cor_...` | cor em hexadecimal | duas letras ou números para vermelho, duas para verde, duas para azul |
| `cabelo` | corte | careca, calvo, raspado, curto, topete, crespo, cacheado, liso, ondulado, coque, coque_alto, rabo, trancas, tranca, nago |
| `barba` | barba | limpa, por_fazer, bigode, bigodao, cavanhaque, cheia, comprida, costeletas |
| `chapeu` | só aparece com `usa_chapeu` ligado | feltro, panama, palha, couro, coco, cartola, quepe, gorro |
| `pe` | calçado | descalco, alpercata, sapato, bota |
| `andar` | jeito de andar | os 13 da tabela no fim |

Se você errar uma palavra (`"bigodde"`), o jogo não quebra, só fica sem o bigode. Por isso o teste `testar_fichas`
confere todas as palavras.

Para ver todo mundo lado a lado, sem jogar, rode com a variável `FOTOS` apontando para uma pasta:
`godot --path . --script res://testes/desfile.gd`.

## O sorteio: a estatística, do zero

### A semente: o vizinho de ontem é o vizinho de hoje

```gdscript
	var dado := RandomNumberGenerator.new()
	dado.seed = hash("corpo %d" % semente)
```

- **Linha 1:** cria um dado. O computador não sorteia de verdade: ele faz uma conta em cima do número anterior.
- **Linha 2:** escolhe o número de partida. A mesma partida dá sempre a mesma sequência, então a pessoa 7 é sempre
  igual. `hash` transforma um texto num número.

Depois do corpo, a semente vira `hash("roupa %d %d" % [semente, dia])`. Como o dia entra na conta, **a roupa muda
de um dia para o outro, e o corpo não**.

### A altura: a curva do sino

```gdscript
clampf(dado.randfn(1.56, 0.06) if dela else dado.randfn(1.67, 0.07), 1.40, 1.90)
```

- `randfn(média, desvio)` sorteia pela **distribuição normal**: muita gente perto da média, pouca nas pontas.
- O **desvio padrão** mede o espalhamento. Com média 1,67 e desvio 0,07:

| Faixa | Conta | Quantos homens caem nela |
|---|---|---|
| 1 desvio | 1,60 a 1,74 | 68% |
| 2 desvios | 1,53 a 1,81 | 95% |
| 3 desvios | 1,46 a 1,88 | 99,7% |

- `clampf(x, 1.40, 1.90)` segura os casos raríssimos dentro do limite.

As médias foram escolhidas para o jogo. Não são de um censo da época.

**Como o teste confere um sorteio?** Ele sorteia 2.000 homens e tira a média. Os velhos (23%) perdem 4 cm, então
esperamos `1,67 − 0,23 × 0,04 = 1,661`. A média de muitos erra menos que um só: o erro é `desvio ÷ raiz(n)`, ou
`7 ÷ raiz(2000) = 7 ÷ 44,7 = 0,16 cm`. O teste aceita até 1 cm, uma folga de seis erros.

### O tom de pele: um baralho em vez de um dado

São dez tons, do mais claro ao mais escuro. Com um dado de dez lados, dez vizinhos teriam os dez tons com chance
`10! ÷ 10¹⁰ = 0,036%`. Quase sempre algum repetiria e outro faltaria. Um **baralho** só repete depois que as dez
cartas saíram:

```gdscript
var tom := 9.0 - absf(9.0 - absf(BARALHO[posmod(semente, BARALHO.size())] + dado.randf_range(-0.45, 0.45)))
```

De dentro para fora:

1. `posmod(semente, 10)` é o resto da divisão por 10: a pessoa 27 pega a carta 7.
2. `randf_range(-0.45, 0.45)` afasta um pouco, para a pessoa 7 e a 27 não serem iguais. Como 0,45 é menos que
   meio, ninguém passa para a carta vizinha.
3. `absf` tira o sinal: −0,2 vira 0,2. A outra conta faz o mesmo na outra ponta: 9,2 vira `9 − |9 − 9,2| = 8,8`.
   A primeira versão cortava em 0 e em 9, e o teste achou dois passantes com exatamente a mesma cor.

Depois vem a mistura (**interpolação**): o tom 2,3 é 70% do tom 2 e 30% do tom 3.

```gdscript
Color(PELES[de]).lerp(Color(PELES[mini(de + 1, PELES.size() - 1)]), tom - de)
```

`lerp(a, b, t)` faz `a + (b − a) × t` no vermelho, no verde e no azul.

### O cabelo: chance que depende de outra coisa

```gdscript
var claro := clampf(1.0 - tom / 5.0, 0.0, 1.0)
var cor := peso(dado, {"preto": 0.6 - 0.35 * claro, "castanho": 0.32, "claro": 0.04 + 0.5 * claro})
```

- **Linha 1:** `claro` vale 1 no tom mais claro e 0 do meio em diante.
- **Linha 2:** os pesos mudam com ele. É a **probabilidade condicional**, a mesma ideia da consulta: a chance de
  uma coisa, sabendo de outra. No tom 0, a chance de cabelo claro é `0,54 ÷ (0,25 + 0,32 + 0,54) = 49%`. No tom 7,
  é `0,04 ÷ 0,96 = 4%`. Pequena, mas nunca zero.

`peso` escolhe assim: sorteia um ponto numa régua do tamanho da soma e vai descontando cada pedaço até chegar a zero.

## O corpo: um torno e um desenho só

### Por que não ficou mais pesado

Cada peça com seu material é um pedido à placa de vídeo. Se o bigode, os botões e a fita do chapéu fossem peças,
a rua travaria no celular. Em vez disso, `corpo.gd` monta **uma malha por parte do corpo**, com a cor guardada em
cada ponto. O bigode vai dentro da cabeça e não custa nenhum pedido a mais.

| Doze vistas, modo celular, 1280 x 720 | Antes | Agora | Mudança |
|---|---|---|---|
| Desenhos | 7.181 | 6.460 | −10% |
| Triângulos | 3,44 milhões | 3,42 milhões | −1% |
| Memória de vídeo | 45 MB | 49 MB | +4 MB |

O preço é a memória, porque cada pessoa tem as suas malhas, e cerca de 5,5 ms para montar cada uma, uma vez só.
Isso foi medido num computador sem placa de vídeo. Num celular ainda não foi medido.

### O torno

Tronco, saia, calça, manga e chapéu são feitos como num torno de madeira: uma lista de anéis, ligados um ao outro.

```gdscript
lugares.append(eixo + Vector3(direcao.x * largo, 0, direcao.y * fundo))
```

- `direcao` é `(sen a, cos a)`, um ponto de um círculo de raio 1.
- Multiplicar por larguras diferentes para o lado e para o fundo achata o círculo: vira uma **elipse**. É por isso
  que o tronco é mais largo que fundo, como o de gente.

A **normal** é a seta que sai da superfície, e a luz depende dela. Na elipse ela não aponta para fora do centro:
onde a posição multiplica pelo raio, a normal divide.

### A barriga

```gdscript
f.get("barriga", 0.0) * exp(-pow((y - 0.13) / 0.15, 2.0))
```

É a curva do sino de novo, agora como forma: máxima a 13 cm do quadril, quase nada a 40 cm. Em `y = 0,13`, `exp(0) = 1`,
a barriga inteira. Em `y = 0,28`, `exp(−1) = 0,37`, pouco mais de um terço.

## O jeito de andar

### O pé não pode escorregar

A perna é um **compasso**. Aberta `a` para a frente e `a` para trás, cada metade é um triângulo retângulo com a
perna `L` na ponta inclinada. O seno dá o lado do chão: `L × sen(a)`. O passo inteiro são os dois lados:

```
passo = 2 × L × sen(a)        L = 0,82 m, a = 0,40 rad:  2 × 0,82 × 0,389 = 0,64 m
```

Uma volta completa (`TAU`, ou 6,28 radianos) tem dois passos. Daí a função de `regras/passada.gd`:

```gdscript
return TAU / (4.0 * perna * sin(maxf(a, 0.08)))
```

- `4 × perna × sen(a)` são os metros de uma volta. Dividir `TAU` por isso dá quantos radianos andar por metro.
- `maxf(a, 0.08)` evita dividir por zero quando a pessoa está parada.
- Perna menor, divisão maior: **a criança dá mais passos que o adulto para andar o mesmo tanto**, sem regra especial.

O quadril também desce quando as pernas abrem, porque a perna inclinada alcança menos altura: `L × (1 − cos a)`.
Com os números de cima, `0,82 × (1 − 0,921) = 6,5 cm`.

### Os treze jeitos

| Jeito | O que muda |
|---|---|
| comum | o ponto de partida |
| firme | passo longo, braços soltos, sem gingar |
| altivo | peito para trás, braços quase parados |
| pesado | o tronco pende para a perna de apoio |
| miudo | passos curtos |
| arrastado | passos mínimos, corpo para a frente |
| manco | a perna direita abre 45% menos e o corpo cai para esse lado |
| gingado | os ombros giram contra o quadril |
| apressado | inclinado para a frente |
| saltitante | sobe 7 cm entre um passo e outro |
| vaqueiro | pernas arqueadas de tanto cavalo |
| leve | ginga pouca e ombros macios |
| bebado | balança fora do ritmo dos passos |

Os números de cada um estão em `JEITOS`, em `regras/passada.gd`, com o significado de cada campo em cima.

## Onde está cada coisa

| Arquivo | O que faz |
|---|---|
| `textos/aparencias.json` | as fichas |
| `vila/aparencia.gd` | descobre quem é a pessoa, ou sorteia |
| `vila/corpo.gd` | transforma a ficha em malhas |
| `vila/malha.gd` | as formas: bola, torno, cano, caixa |
| `regras/passada.gd` | a matemática do andar |
| `testes/desfile.gd` | fotografa todo mundo |

Numa cena da história, o corpo vem da ficha e a roupa vem da cena. A mesma pessoa pode ter mais de uma idade:
`por_cena`, no arquivo das fichas, diz que o Ismael de 1878 é menino.

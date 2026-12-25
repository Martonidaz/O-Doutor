# Passo 26: o incêndio com gente dentro, linha a linha

Antes, uma casa pegava fogo e a casa era o problema. Agora há gente nela. Quem percebe a tempo sai correndo, quem demora fica preso, e quem ninguém busca morre. O doutor também queima, também sufoca, e também pode salvar. No dia seguinte, a cinza e os donos contam como começou.

## O que há de novo e onde achar

| O quê | Como é no jogo |
|---|---|
| Fugir | A pessoa sai aos gritos. Se demorou, sai com a roupa em chamas e rola no chão |
| Ficar preso | A fumaça fecha a porta. A voz pede socorro lá de dentro |
| Salvar | Na porta, **E** entra na casa em chamas. Lá dentro, **E** ergue a pessoa e **E** na saída a leva para a rua |
| Queimar | Encostar na parede em chamas pega na roupa. Role com **Espaço** três vezes, use o balde ou corra para a água |
| Sufocar | Dentro da casa, o ar acaba em cerca de 26 segundos |
| Morrer | O telhado cai com 60% de estrago. A vila faz o velório no dia seguinte |
| A causa | Vela, candeeiro, fogão, gato, palha, forja, cachimbo ou querosene |
| Conversar | Os donos contam o que houve, e cada um reage do seu jeito |
| As lojas | Se o dono morre, um herdeiro assume o balcão |

Quem a história ainda precisa não morre: um vizinho arromba a porta e tira a pessoa ferida.

## 1. Quanto tempo a pessoa leva para sair

```gdscript
static func demora(periodo: String, sorte: float, bebe := false) -> float:
	return -media(periodo, bebe) * log(maxf(1.0 - sorte, 0.0001))
```

- `sorte` é um número sorteado entre 0 e 1, com todos os valores igualmente prováveis.
- `media(periodo, bebe)` é o tempo médio para perceber o fogo: 12 segundos de dia, 20 de noite e 45 de madrugada. Quem bebe multiplica por 1,6.
- `log` é o logaritmo natural, a operação que desfaz a potência de `e` (2,718...).
- `maxf(..., 0.0001)` evita `log(0)`, que é menos infinito.
- O sinal de menos existe porque o logaritmo de um número entre 0 e 1 é negativo, e tempo é positivo.

### De onde vem a fórmula

Suponha que, a cada segundo, a chance de perceber o fogo seja a mesma, não importa quanto tempo já passou. Esperas assim seguem a **distribuição exponencial**. A chance de ainda estar esperando depois de `t` segundos é:

```
S(t) = e^(−t / média)
```

Para sortear um tempo, igualamos essa chance a `1 − sorte` e isolamos `t`:

```
e^(−t / média) = 1 − sorte
−t / média     = log(1 − sorte)
t              = −média × log(1 − sorte)
```

É a linha de código acima. O nome disso é **método da transformada inversa**, e serve para sortear de qualquer distribuição cuja curva você saiba inverter. Em dados, a exponencial aparece no tempo entre pedidos num servidor ou entre negócios na bolsa.

Um cuidado: a média não é o caso típico. A **mediana** da exponencial é `média × log(2)`, cerca de 69% da média. De madrugada, metade das pessoas percebe em 31 segundos, e uma minoria demorada puxa a média para 45.

## 2. Quando a porta fecha

O fogo começa com força 0,3, e a força cresce 0,016 por segundo. O estrago soma `0,011 × força` a cada segundo. Somar uma quantidade que muda é integrar:

```
estrago(t) = 0,011 × (0,3 × t + 0,016 × t² / 2)
```

O `0,3 × t` é um retângulo, a força inicial durante todo o tempo. O `0,016 × t² / 2` é o triângulo que cresceu em cima dele. A fórmula vale até a força chegar a 1, aos 44 segundos; dali em diante o estrago cresce em linha reta.

| Estrago | Segundos | O que acontece |
|---|---|---|
| 0,06 | 13 | quem sair agora sai com a roupa em chamas |
| 0,15 | 27 | a fumaça fecha a porta |
| 0,45 | 56 | um vizinho busca quem a história precisa |
| 0,60 | 70 | o telhado cai |

Juntando com a seção 1, a chance de alguém ficar preso é `e^(−26,6 / média)`:

| Quando | Sai ileso | Sai queimando | Fica preso |
|---|---|---|---|
| De dia | 67% | 22% | 11% |
| De noite | 49% | 25% | 26% |
| De madrugada | 26% | 19% | 55% |
| De madrugada, com cachaça | 17% | 14% | 69% |

Isso supõe que ninguém jogou água. Cada balde tira 0,34 da força e atrasa tudo. Baldes compram segundos, e segundos são gente.

## 3. Por que pegou fogo

```gdscript
static func causa(chances: Dictionary, sorte: float) -> String:
	var ponto: float = sorte * chances.values().reduce(func(soma: float, x: float) -> float: return soma + x, 0.0)
	for qual: String in chances:
		ponto -= chances[qual]
		if ponto < 0:
			return qual
	return chances.keys().back()
```

- `reduce` passa pela lista acumulando a soma dos pesos. É o comprimento de uma régua.
- `sorte * soma` marca um ponto nessa régua.
- Cada causa ocupa um pedaço do tamanho do seu peso. O laço desconta um pedaço por vez.
- Quando `ponto` fica negativo, ele caiu dentro do pedaço atual: essa é a causa.
- A última linha protege do arredondamento, quando `sorte` é 1 e sobra um resto.

Exemplo: de noite, numa casa com santo, os pesos são candeeiro 5, fogão 2, gato 1 e vela 4. A soma é 12. A chance da vela é 4/12, ou 33%.

A função `pesos` só oferece o que é possível: sem santo não há vela, sem ferro não há forja, e a palha só pega em dia de seca. É uma **probabilidade condicional**: a chance de cada causa, dado o que se sabe da casa, da hora e do tempo.

Se foi o doutor quem pôs o fogo, não há sorteio. Se alguém viu, a vila acusa. Se ninguém viu, os donos falam em querosene, olham para as mãos de todo mundo, e o doutor pode confessar ou calar.

## 4. O ar

```gdscript
static func respirar(ar: float, forca: float, delta: float) -> float:
	return clampf(ar - (0.35 + 0.65 * forca) * delta / RESPIRA, 0.0, 1.0)
```

- `ar` vai de 1 (pulmão cheio) a 0.
- `delta` é a duração do quadro. Multiplicar por ele faz o ar acabar no mesmo tempo em 30 ou em 60 quadros por segundo.
- `0.35 + 0.65 * forca` é uma reta: com o fogo quase apagado gasta 35% do ritmo, com o fogo no máximo gasta 100%.
- `/ RESPIRA` divide por 26: no ritmo máximo, o ar dura 26 segundos.
- `clampf` prende o resultado entre 0 e 1.

Sem ar, a vida cai 9 por segundo. Com alguém nas costas, o doutor anda a 62% da velocidade: a volta demora mais do que a ida, e convém guardar ar para ela.

## 5. A distância até a parede

```gdscript
static func distancia_da_parede(ponto: Vector3, tamanho: Vector3) -> float:
	return Vector2(maxf(absf(ponto.x) - tamanho.x / 2, 0.0), maxf(absf(ponto.z) - tamanho.z / 2, 0.0)).length()
```

- `ponto` está medido a partir do centro da casa.
- `absf` tira o sinal: pela simetria, os quatro cantos viram um só.
- `absf(ponto.x) - tamanho.x / 2` é quanto o ponto passou da parede. Negativo quer dizer que não passou, e `maxf(..., 0)` troca por zero.
- `length()` é Pitágoras com as duas sobras.

Medir até o centro daria errado: numa casa comprida, quem encosta na ponta está longe do centro e queimaria menos do que quem encosta na frente.

A menos de 0,55 metro, o calor sobe 0,8 por segundo, e a roupa pega em 1,25 segundo. Longe, ele desce 0,5 por segundo. Passar correndo assusta. Ficar parado queima.

## 6. A vida em pedacinhos

```gdscript
func perder_vida(quanto: float, de: String) -> void:
	resto += quanto
	var pontos := floori(resto)
	resto -= pontos
	if pontos > 0:
		ferir(pontos, de)
```

A vida é um número inteiro. A 5 por segundo e 60 quadros, cada quadro tira 0,083. Arredondar isso daria sempre zero, e o fogo não machucaria. `resto` guarda a fração até ela completar um ponto. É o mesmo cuidado de quem soma centavos: arredonde no fim, não a cada parcela.

## 7. Rolar no chão

```gdscript
pessoa.basis = Basis(Vector3.UP, rumo) * Basis(Vector3.RIGHT, -PI / 2) * Basis(Vector3.UP, rolo) * Basis.from_scale(tamanho)
```

Um `Basis` é uma matriz 3×3 que gira e estica. Multiplicar matrizes aplica as transformações **da direita para a esquerda**:

1. `from_scale(tamanho)`: a altura da pessoa.
2. `Basis(UP, rolo)`: gira em pé, sobre o próprio comprimento.
3. `Basis(RIGHT, -PI / 2)`: deita. `PI / 2` radianos são 90 graus.
4. `Basis(UP, rumo)`: aponta para onde ela corria.

A ordem importa, porque `A × B` não é `B × A` para matrizes. Se deitasse antes de girar, a pessoa rodaria como ponteiro de relógio em vez de rolar como tronco.

Cada rolada do doutor apaga 0,4 do fogo. Como `3 × 0,4 = 1,2`, bastam três.

## 8. O que cada um sente

Cada pessoa tem um de quatro jeitos, e a frase muda com o tempo que passou.

| Jeito | Logo depois do fogo |
|---|---|
| Triste | "Tinha uma colcha que a minha mãe fez. Eu fico procurando a colcha, doutor, como se fogo devolvesse." |
| Resiliente | "Queimou. Agora é varrer, e depois é barro, e depois é telha. Chorar eu choro no domingo, que tem hora." |
| Otimista | "Perdi tudo, doutor, até as goteiras. Olhe pelo lado bom: as goteiras eram muitas." |
| Pessimista | "Eu sabia. Quando uma coisa vai bem três dias seguidos, eu já deixo os sapatos perto da porta." |

```gdscript
static func fase(p: Object, id: String, ele: Dictionary) -> String:
	if not ele.mortos.is_empty():
		return "luto"
	if p.dia - ele.dia <= 1:
		return "logo"
	return "obra" if p.obras.has(ele.lugar) else "erguida"
```

A ordem das perguntas é a ordem de importância. Quem perdeu alguém fala disso, mesmo com a casa nova em pé. Depois vem o susto, depois a obra, depois a casa erguida.

O jeito também muda o corpo de quem olha a casa queimar. Quem não teve ânimo de recomeçar fica de luto na porta, e consolar essa pessoa tem 40% de chance de fazer a obra recomeçar.

## Onde está cada coisa

| Arquivo | O que faz |
|---|---|
| `regras/fogo.gd` | Só contas: tempos, causas, ar, fases e consequências |
| `textos/incendio.json` | Causas, pistas, gritos, falas de cada jeito e herdeiros |
| `vila/socorro.gd` | Quem corre, quem fica preso, o resgate e o doutor em chamas |
| `vila/chamas.gd` | As chamas da roupa e da sala |
| `vila/veu.gdshader` | A fumaça e a brasa por cima da tela |

## O que é verdade e o que é do jogo

Os tempos foram escolhidos para dar tensão, não medidos. Num incêndio de verdade, não entre: chame os bombeiros (193). Parar, deitar e rolar é o conselho real para roupa em chamas.

## Conferir

```
godot --headless --fixed-fps 60 --path . -s testes/testar.gd
godot --headless --fixed-fps 60 --path . -s testes/jogar_incendio.gd
```

## Para treinar

1. De noite, em quanto tempo metade das pessoas percebe o fogo? Use `20 × log(2)`.
2. Numa casa com ferro, de manhã e sem seca, qual é a chance da forja? Os pesos são candeeiro 0,5, fogão 4, gato 1 e forja 5.
3. Se `PASSAGEM` subir para 0,25, quantos segundos a porta fica aberta? Resolva a equação do segundo grau da seção 2.
4. Escreva uma causa nova em `incendio.json`, com pista e duas falas, e dê a ela um peso em `pesos`.

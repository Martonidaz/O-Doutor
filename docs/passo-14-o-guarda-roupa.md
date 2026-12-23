# Passo 14: o guarda-roupa do Bento, linha a linha

O baú da casa do Bento agora abre. Dentro dele há roupa, chapéu, barba, coisas de pescoço e lembranças.
Você começa com quase nada, e a história enche o baú conforme as suas escolhas.
**A tabela abaixo conta partes da história.** Para jogar sem saber, pule para "Como se joga".

## De onde vem cada peça

| Peça | O que traz |
|---|---|
| Paletó e chapéu do doutor Anselmo, sua camisa de antes, sem chapéu, rosto limpo | Já estão com você |
| Paletó de linho | A banca de Nicolau (é o "Paletó novo", que antes não aparecia no corpo) |
| Guarda-pó fervido | Cuidar dos doentes da bexiga |
| Gibão de couro | Salvar Capitão Sereno |
| Casaca de cerimônia | Aceitar a cadeira do coronel |
| Chapéu do delegado, mordido | Dizer a verdade sobre o bode |
| Chapéu de palha | Acolher os retirantes |
| Chapéu de couro | Salvar Damião |
| Bigode, cavanhaque, barba cheia | O tempo: dias 4, 7 e 10 |
| Barba comprida, com fios brancos | Chegar a 1885 |
| Rabiola da pipa | Defender Cravina ou subir no telhado |
| Lenço bordado com um B | Dizer o seu nome a Cravina |
| Saquinho de cânfora | Vender os saquinhos na bexiga |
| Rosário | Fazer-se de santo |
| Estrela de lata | Ajudar os meninos da olaria sem cobrar |
| Corrente de ouro | Aceitar o dinheiro do coronel |
| Fita de luto | A noite da dose. Esta vem para todo mundo |
| Óculos do doutor Anselmo | Contar a Clara a verdade, ou que o irmão morreu como herói |

As escolhas ruins também dão presente. É de propósito: a corrente é bonita, e você sabe de onde ela veio.

## Como se joga

- Entre em casa, chegue perto do baú e aperte **E**. No celular, o botão aparece sozinho.
- Cada troca aparece no corpo na hora. O texto ao lado conta de onde veio a peça.
- Quando chega peça nova, a notícia da manhã avisa.
- No dia em que você estreia uma roupa, quem tem opinião fala dela, uma vez só, com voz gravada.
- **Roupa não muda conta nenhuma.** Ninguém precisa usar o que acha feio para jogar bem. O Paletó novo já
  ajudava a convencer desde o passo 6, e continua ajudando mesmo dentro do baú.
- Em cinco cenas alguém fala do paletó do doutor Anselmo. Nelas Bento vai com ele, e depois volta a roupa que você escolheu.

## A matemática, do zero

### Quantos Bentos diferentes existem?

São cinco lugares do corpo, e a escolha de um não atrapalha a do outro. Nesse caso, multiplica. É o **princípio da contagem**:

```
no primeiro dia:   2 roupas × 2 chapéus × 1 barba × 1 pescoço × 1 lembrança  =     4
com tudo:          6 roupas × 5 chapéus × 5 barbas × 5 pescoços × 5 lembranças = 3.750
```

Por que multiplicar e não somar? Para **cada** uma das 6 roupas há 5 chapéus possíveis: 5 + 5 + 5 + 5 + 5 + 5, que é 6 × 5 = 30.
Para cada um desses 30 pares há 5 barbas, e assim por diante.

Numa partida só não dá para ter tudo, porque algumas escolhas fecham outras: quem vendeu o saquinho não ganhou o guarda-pó.

### Uma estrela de cinco pontas

Um círculo inteiro mede `TAU` radianos, que é 2 × 3,14 = 6,28. A estrela tem 10 cantos: 5 pontas para fora e 5 para dentro.
Então cada canto fica a `6,28 ÷ 10 = 0,628` radiano do anterior, que são 36 graus.

```gdscript
for i in 10:
	pontas.append(Vector2.from_angle(PI / 2 + TAU * i / 10.0) * (0.045 if i % 2 == 0 else 0.019))
```

- **Linha 1:** `i` vale 0, 1, 2, até 9: um valor para cada canto.
- **Linha 2, `PI / 2 + TAU * i / 10.0`:** o ângulo do canto. `PI / 2` são 90 graus, para a primeira ponta ficar para cima.
- **Linha 2, `Vector2.from_angle(...)`:** a seta de tamanho 1 naquele ângulo. O x dela é o cosseno, e o y é o seno.
- **Linha 2, `i % 2 == 0`:** o resto da divisão por 2. Dá zero nos pares, que são as pontas (4,5 cm), e 1 nos ímpares, que são os vãos (1,9 cm).

O chapéu mordido usa a mesma ideia com 40 cantos: em sete deles o raio é menor, e ali falta um pedaço da aba.

### A corrente é uma parábola

```gdscript
var t := i / 4.0 - 1.0
Vector3(0.065 + 0.062 * t, 0.2 + 0.05 * t * t, ...)
```

- **Linha 1:** com `i` de 0 a 8, `t` vai de −1 a 1. O elo do meio, `i = 4`, tem `t = 0`.
- **Linha 2, x:** anda para o lado por igual, 6,2 cm para cada lado.
- **Linha 2, y:** `t × t` dá 1 nas duas pontas e 0 no meio, porque menos vezes menos dá mais. Então as pontas ficam 5 cm acima do meio.

Uma corrente de verdade faz uma curva chamada **catenária**. Numa corrente curta, a parábola é tão parecida que o olho não separa as duas.

### De frente para a câmera

O painel cobre a direita da tela, então a câmera anda para esse lado: 48 cm a cada metro de distância.
Se Bento olhasse reto, pareceria olhar para fora da tela. Quanto ele precisa virar?

```
tangente do ângulo = lado ÷ frente = 0,48 ÷ 1 = 0,48
ângulo             = atan(0,48)    = 0,45 radiano, uns 26 graus
```

`atan` faz a pergunta ao contrário da tangente: "que ângulo tem esta divisão?"

## `regras/guarda_roupa.gd`: o que você já ganhou

| Código | O que faz |
|---|---|
| `const PECAS := {...}` | Todas as peças. Cada uma tem uma regra: `{}` vale desde o começo, `"marcas"` pede uma escolha, `"dia"` e `"ano"` pedem tempo, e `"item"` pede uma compra. |
| `if partida.dia < regra.get("dia", 1)` | `get` procura `"dia"` na regra. Se não houver, usa 1, e todo dia serve. |
| `regra.marcas.any(func(marca) ...)` | `any` responde "pelo menos uma?". Damião deixa o chapéu nos dois caminhos em que ele vive. |
| `PECAS[lugar].keys().filter(...)` | Pega os nomes das peças e fica só com as que passam na regra. |
| `if not peca in no_bau(...)` | Não veste o que não ganhou, nem se outra parte do jogo pedir por engano. |
| `partida.feito_hoje.append("vestiu_" + peca)` | A lista do dia se apaga ao dormir. Por isso a vila só comenta no dia da estreia. |
| `if PECAS[lugar][peca] and ...` | Uma regra vazia conta como falso: o que já era seu não vira notícia. |
| `aparencia.merged({"roupa": "anselmo"}, true)` | Faz uma **cópia** com a roupa trocada. O original, que é a sua escolha, não muda. |

O baú não guarda uma lista do que você tem. Ele pergunta de novo, toda vez, o que as suas marcas permitem.
É como uma *view* num banco de dados: o resultado é calculado dos dados de origem, então nunca fica diferente deles.
Também por isso quem já tem partida guardada encontra no baú tudo o que já viveu.

## `vila/figurino.gd`: a roupa no corpo

| Código | O que faz |
|---|---|
| `for velha in boneco.get_meta("figurino", [])` | O boneco carrega a lista das peças que está usando. Antes de vestir, tira todas. |
| `por(boneco, "%Tronco", forma, material, lugar)` | Cria a peça **dentro** do tronco. Quando ele se curva, a gravata vai junto. |
| `forma.get_aabb().size.length() < 0.4` | Mede a diagonal da caixa em volta da peça. Com menos de 40 cm, não faz sombra: a do corpo cobre. |
| `leque(contorno)` | Uma chapa de qualquer contorno: um triângulo do centro até cada par de pontos vizinhos. |
| `CULL_DISABLED` | A placa de vídeo só desenha a frente de cada triângulo. Uma chapa fina precisa dos dois lados. |

## `vila/bau.gd`: a tela do baú

| Código | O que faz |
|---|---|
| `mostrar_tudo()` | Um botão para cada lugar do corpo. |
| `mostrar(lugar)` | As peças daquele lugar. A câmera chega a 1,7 m, porque bigode de longe não se vê. |
| `"acao": mostrar.bind(lugar)` | Guarda a função já com o valor dentro, para o botão chamar depois. |
| `focar(qual)` | Devolve o teclado ao botão em que você estava. |
| `avisar_a_vila()` | Entrega a cada morador o comentário dele, se houver. |

## O que mudou nos outros arquivos

| Arquivo | Mudança |
|---|---|
| `regras/partida.gd` | Guarda dois campos novos: `aparencia` e `pecas_vistas`. Uma partida antiga, sem eles, começa com a roupa do doutor. |
| `vila/cena.gd` | Põe o paletó nas cinco cenas e devolve a sua roupa no fim. |
| `vila/morador.gd` | `novidade`: uma frase que passa na frente do cumprimento e se apaga depois de dita. |
| `vila/ceu.gd` | Dois consertos. A chuva caía dentro de casa. E a poeira aparecia como um ponto preto sobre a cabeça do Bento nos primeiros segundos da manhã. |
| `ferramentas/gerar_vozes.py` | Grava também os comentários sobre a roupa: 25 falas. |

## Quanto custa no celular

Medido na praça, em computador: a roupa mais enfeitada pede 28 desenhos a mais, em 995. São 2,8%, e só um boneco usa.
Vestir assim a vila inteira custaria caro: 30 pessoas × 28 = 840, quase outra vila.

## Como conferir

```
godot --headless --path . --script res://testes/testar.gd
godot --headless --path . --fixed-fps 60 --script res://testes/jogar_consertos.gd
```

O primeiro confere se toda marca do baú existe mesmo na história: uma letra trocada criaria uma peça que ninguém ganha.
O segundo abre o baú, troca de roupa pelos botões e entra na cena de Damião para ver o paletó.

## Para experimentar

1. No papel: com 3 roupas, 2 chapéus e 4 barbas, quantos Bentos existem?
2. Em `textos/guarda_roupa.json`, escreva um comentário de Nicolau sobre o chapéu de palha. Sem gravação, ele fala em sílabas.
3. Em `regras/guarda_roupa.gd`, mude o dia do bigode para 1 e comece uma partida nova.

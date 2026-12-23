# Passo 10: a vila aberta, o que some de longe e o mapa com ícones

A vila tinha 72 metros de largura e agora tem 116. Em volta das ruas há cinco lugares abertos: açude, roça, cemitério, feira e curral. Chegue perto e aperte **E** para olhar. Depois da seca, o açude enche, a roça fica verde e as frases mudam.

## A matemática, do zero

### Quando dá para parar de desenhar uma peça

Uma coisa longe parece pequena. Se ela dobra de distância, fica com metade do tamanho na tela:

```
tamanho na tela = tamanho de verdade × 565 ÷ distância
```

O 565 vem da câmera. Ela abre 65 graus de cima a baixo e a tela tem 720 linhas de pontos.
A 1 metro de distância, a câmera enxerga `2 × tan(32,5°) = 1,27 metro` de altura. Então cada metro ocupa `720 ÷ 1,27 = 565 pontos`.
(A tangente de um ângulo diz quanto você sobe para cada metro que anda para a frente.)

Com menos de 4 pontos, ninguém percebe a peça. Trocando "tamanho na tela" por 4 e isolando a distância:

```
4 = tamanho × 565 ÷ distância
distância = tamanho × 565 ÷ 4
```

| Peça | Tamanho | A conta dá | O jogo usa |
|---|---:|---:|---:|
| Botão ou olho | 0,05 m | 7 m | 20 m (o mínimo) |
| Mala | 0,5 m | 71 m | 71 m |
| Casa | 8 m | 1.130 m | 110 m (a névoa já esconde) |

### O que mudou na medida

"Desenhos" são os pedidos que o jogo faz à placa de vídeo em cada quadro. No celular, eles pesam muito.

| Olhando de | Desenhos antes | Desenhos agora | Triângulos antes | Triângulos agora |
|---|---:|---:|---:|---:|
| Rua principal, para o sul | 2.403 | 1.643 | 1,47 milhão | 0,77 milhão |
| Rua principal, para o norte | 2.345 | 1.655 | 0,66 milhão | 0,47 milhão |
| Estrada, para o norte | 1.956 | 1.496 | 0,86 milhão | 0,76 milhão |
| Estrada, para o sul | 852 | 692 | 1,36 milhão | 1,43 milhão |
| Lado oeste, onde não havia nada | 326 | 503 | 0,38 milhão | 0,48 milhão |

A primeira linha caiu `(2403 − 1643) ÷ 2403 = 0,32`, ou 32%. O lado oeste subiu porque antes estava vazio.
Na estrada para o sul, os triângulos são quase todos das plantas, que são tratadas em outra parte do trabalho.
A medida foi feita sem placa de vídeo. Ela conta os pedidos, mas não diz quantos quadros por segundo o seu celular vai fazer.

## Por que não carregar o mapa em pedaços

Jogos enormes apagam da memória o que ficou para trás e carregam o que vem à frente. O nosso mapa inteiro monta em cerca de meio segundo, então isso só traria engasgos na estrada.
O Godot já traz pronto o que precisamos: `visibility_range_end`, a distância em que cada peça some.

## `regras/lugares.gd`

| Código | O que faz |
|---|---|
| `LISTA` | O centro e o raio de cada lugar. O mapa, o minimapa e o mato leem a mesma lista. |
| `livre(ponto)` | Responde se uma planta pode nascer ali: fora dos lugares, das trilhas e das travessas. |
| `absf(absf(ponto.x) - TRILHA) > 2.2` | `absf` tira o sinal de menos. Assim uma conta só serve para a trilha da esquerda e a da direita. |

Para criar um lugar novo: uma linha em `LISTA`, uma função com o mesmo nome em `arredores.gd`, as frases em `textos/vila.json` e um ícone.

## `vila/arredores.gd`

| Código | O que faz |
|---|---|
| `call(id, lugar)` | Chama a função que tem o nome do lugar: `"feira"` chama `feira(lugar)`. |
| `Vector3(sin(angulo) * 7.5, 0, -cos(angulo) * 7.5)` | Põe cada barraca sobre um círculo de 7,5 metros. Mudar o ângulo anda pelo círculo. |
| `MultiMesh` na roça | 128 pés de milho em um desenho só. |
| `lerpf(0.28, 1.0, verde)` | O tamanho da água. Com `verde = 0`, 28%. Com `verde = 1`, 100%. No meio, o meio do caminho. |

## `vila/mapa.gd`

| Código | O que faz |
|---|---|
| `find_children("*", "GeometryInstance3D", true, false)` | Lista tudo o que se desenha dentro de uma parte da vila. |
| `clampf(565 × tamanho ÷ 4, 20, 110)` | A conta de cima, presa entre 20 e 110 metros. |
| `+ tamanho / 2` | O Godot mede até o meio da peça. Somar metade faz valer a partir da beira. |
| `if tamanho < 0.5: ... SHADOW_CASTING_SETTING_OFF` | Peça miúda não faz sombra. Cada sombra é mais um desenho. |

## `vila/minimapa.gd` e `vila/icones.svg`

Os 16 ícones moram em uma imagem só, em 4 linhas de 4. Cada quadrado tem 64 pontos. Para achar o ícone número `i`:

```
coluna = resto de i ÷ 4      linha = parte inteira de i ÷ 4
o 9 (curral):  9 ÷ 4 = 2, resto 1   →   coluna 1, linha 2   →   ponto (64, 128)
```

| Ícone | O que é |
|---|---|
| Laranja com **!** | Uma cena da história |
| Amarelo com pessoa | O paciente que espera |
| Azul-claro com caixa | A encomenda para entregar |
| Azul com casa | A sua casa |
| Marrom com ferradura | O cavalo |
| Vermelho com cruz | O consultório |

Os outros são lugares: igreja, poço, loja, porteira, fogueira do forró e os cinco novos. O que importa agora fica preso na borda quando está longe, e serve de bússola: vire até ele ficar em cima e ande.

## Um conserto nos testes

Dois testes falhavam às vezes, por causa do milagre, que acontece 8 vezes em 100. Um deles agora usa um sorteio fixo. O outro responde quando a família pergunta a quem agradecer.

# Passo 4: a cena de cada escolha, linha a linha

Ao escolher, o texto some, a câmera se aproxima e os bonecos representam a decisão:

- **Tratar:** você entrega o quinino, o paciente bebe e faz que não com a cabeça, de tão amargo.
- **Admitir:** você tira o chapéu, segura no peito, baixa a cabeça e diz que não sabe.
- **Tônico:** você exibe a garrafa, o paciente bebe, e o parente joga a moeda.

Depois o texto volta, com o que acontece na hora. **E** ou **Enter** pulam a cena.
Nenhuma cena mostra se o paciente vai sarar, porque isso só se descobre dias depois.

## Onde fica cada coisa

| Arquivo | Responsabilidade |
|---|---|
| `vila/encenacao.gd` | Os três roteiros e os gestos. |
| `vila/encenacao.tscn` | A garrafa, o vidro de quinino, a moeda, as faixas pretas e a legenda. |
| `textos/cenas.json` | As falas. Mude as frases aqui, sem mexer no código. |
| `vila/pessoa.tscn` | O boneco ganhou cotovelos (`CotoveloE`, `CotoveloD`) e pescoço (`Pescoco`). |

Nos nomes, `E` é o lado esquerdo e `D` o direito, do ponto de vista do boneco.

## A matemática, do zero

### Árvore de peças: cada uma se mede a partir da outra

O boneco é uma árvore:

```
Tronco
├── BracoE (ombro)
│   └── CotoveloE
│       └── MaoE
└── Pescoco
    └── Chapeu
```

A posição de cada peça é contada **a partir da peça de cima**. Gire o ombro, e o cotovelo e a mão vão junto.
Gire só o cotovelo, e o ombro fica parado. É assim no seu corpo.

Um exemplo no plano, com o braço para a frente. Braço de 0,29 metro e antebraço de 0,28:

- Ombro levantado 90° e cotovelo reto: a mão fica 0,29 + 0,28 = **0,57** à frente e na altura do ombro.
- Ombro levantado 90° e cotovelo dobrado 90° para cima: a mão fica **0,29** à frente e **0,28** acima do ombro.

O ângulo do cotovelo **soma** com o do ombro. No segundo caso, o antebraço aponta para 90° + 90° = 180°, que é para cima.

É por isso que "pegar" um objeto é uma linha só: basta pendurar a garrafa no cotovelo, e ela acompanha o braço para sempre.

### Interpolar é andar uma fração do caminho

Para ir de um valor `a` a um valor `b`, com `t` indo de 0 a 1:

> valor = a + (b − a) × t

Do ombro solto (0°) ao ombro estendido (−74°), na metade do tempo (t = 0,5): 0 + (−74 − 0) × 0,5 = −37°.
O nome disso é **interpolação linear**, ou *lerp*. Um `Tween` faz essa conta a cada quadro.

Só que ninguém move o braço em velocidade constante: começamos devagar, aceleramos e freamos.
`TRANS_SINE` troca a reta por um pedaço de curva de seno, e o gesto fica natural.

### A moeda faz uma parábola

A altura extra da moeda é:

> altura = 4 × máxima × t × (1 − t)

Com máxima = 0,5 metro:

| t | t × (1 − t) | altura |
|---:|---:|---:|
| 0 | 0 | 0 |
| 0,25 | 0,1875 | 0,375 |
| 0,5 | 0,25 | **0,5** |
| 0,75 | 0,1875 | 0,375 |
| 1 | 0 | 0 |

Por que o 4? Porque o maior valor de t × (1 − t) é 0,25, e 4 × 0,25 = 1.
Assim o topo é exatamente a altura que pedimos. Em t = 0 ou t = 1 um dos fatores é zero, e a moeda está na mão de alguém.
Um objeto jogado de verdade também faz uma parábola.

### O espelho

As poses foram escritas só para o braço esquerdo. O direito é a imagem no espelho: levantar para a frente (eixo X)
é igual dos dois lados, mas abrir para fora (eixos Y e Z) é o contrário. Por isso dois ângulos trocam de sinal.

## `vila/encenacao.gd`

### Dados

| Código | O que faz |
|---|---|
| `const POSES := {...}` | Cada pose tem três ângulos do ombro e um do cotovelo, em graus. |
| `var roteiro: Tween` | A fila de gestos da cena que está passando. `null` quando não há cena. |

### `encenar`

| Código | O que faz |
|---|---|
| `elenco: Array[Node3D]` | Os três bonecos, na ordem médico, paciente e parente. |
| `textos[acao].map(func(fala) ...)` | Passa por cada fala e troca `{nome}` e `{Parente}` pelos dados do paciente do dia. |
| `boneco.posando = true` | Avisa o boneco que a cena manda nos braços. Sem isso, a animação de andar os zeraria a cada quadro. |
| `var lugar_da_camera := camera.position` | Guarda o lugar para devolver no fim. |
| `create_tween().set_trans(Tween.TRANS_SINE)` | Cria a fila, com movimento suave. |
| `roteiro.tween_property(camera, "position", CAMERA_DA_CENA, 0.7)` | Primeiro item: a câmera se aproxima em 0,7 segundo. |
| `match acao:` | Escolhe um dos três roteiros, que enche a fila. **Nada se move ainda**: só estamos escrevendo a lista. |
| `for boneco in elenco: ...` | Últimos itens: braços soltos e cabeças retas. |
| `await roteiro.finished` | Agora a fila toca. A função espera aqui até o último gesto. |
| `objeto.reparent(self, false)` | Devolve os objetos ao palco. Sem isso, a garrafa sumiria junto com o paciente. |

### `_unhandled_input`: pular

| Código | O que faz |
|---|---|
| `if roteiro == null: return` | Sem cena, ignora. |
| `roteiro.custom_step(60.0)` | Finge que passou um minuto. Todos os gestos terminam na ordem certa, então pular deixa tudo no mesmo lugar que assistir. |

### Os roteiros

Leia `roteiro_tratar` de cima para baixo, como uma lista de instruções para atores:

| Código | O que faz |
|---|---|
| `dizer(0)` | Mostra a primeira fala. As listas começam em 0. |
| `braco(medico, "E", "peito", 0.5)` | O braço esquerdo do médico vai para a pose "peito" em meio segundo. |
| `pegar(quinino, medico, "E")` | O vidro aparece na mão esquerda. |
| `pausa(1.2)` | Espera, para dar tempo de ler. |
| `entregar(quinino)` | Um passo à frente, as duas mãos se estendem, e o vidro troca de mão. |
| `beber(quinino)` | O paciente leva à boca e inclina a cabeça. |
| `negar(paciente, 2)` | Balança a cabeça duas vezes. |

### Os gestos

| Código | O que faz |
|---|---|
| `return roteiro.parallel() if junto else roteiro` | Por padrão, cada gesto espera o anterior. Com `junto`, os dois acontecem ao mesmo tempo. |
| `Vector3(ombro.x, -ombro.y, -ombro.z)` | O espelho para o braço direito. |
| `tween_property(no, "rotation_degrees", ombro, tempo)` | Leva a rotação até a pose nesse tempo. |
| `tween_callback(func() -> void: ...)` | Um item da fila que não dura nada: só executa um comando na hora certa. |
| `objeto.reparent(cotovelo, false)` | Troca a peça de cima do objeto. `false` faz a posição ser contada a partir da nova peça. |
| `medico.basis.z * PASSO` | `basis.z` é a seta para onde o boneco olha. Vezes 0,25, dá um passo de 25 centímetros. |
| `tween_method(func(t) ..., 0.0, 1.0, 0.7)` | Chama a função a cada quadro, com `t` indo de 0 a 1 em 0,7 segundo. |
| `de.global_position.lerp(ate.global_position, t)` | O ponto da reta entre as duas mãos. |
| `+ Vector3.UP * altura_do_arco(t, 0.5)` | Soma a altura da parábola. |

## O que mudou nos outros arquivos

**`vila/pessoa.gd`**

| Código | O que faz |
|---|---|
| `var curvatura` e `var tremor` | Antes eram números fixos. Agora são variáveis, e uma cena pode mudá-las aos poucos. |
| `if posando: return` | Durante uma cena, `animar` não mexe nos braços. |

**`telas/consulta.gd`**, em `escolher`

| Código | O que faz |
|---|---|
| `var encenar: Callable` | Uma variável que guarda uma **função**. A vila a preenche. Na versão só em texto, ela fica vazia. |
| `registrar(acao, efeito)` | Agora grava **antes** da cena. Se o jogo fechar no meio dela, a decisão já está salva. |
| `if encenar.is_valid():` | Só encena se alguém entregou a função. |
| `hide()`, `await encenar.call(acao)`, `show()` | Esconde o texto, espera a cena e volta. |

**`vila/vila.gd`**: a função `encenar` monta o elenco e chama o palco.

## Testes

`testes/jogar.gd` toca as três cenas, inteiras e puladas, e confere que médico, câmera, chapéu e objetos voltam ao lugar.

## Para experimentar

1. Em `textos/cenas.json`, escreva a sua própria mentira para vender o tônico.
2. Em `pagar`, troque `altura_do_arco(t, 0.5)` por `1.5`. Faça antes a tabela da parábola no papel.
3. Invente uma pose nova em `POSES` e use-a em `roteiro_tonico`.

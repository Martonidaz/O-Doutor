# Passo 24: o controle de videogame

O Xbox e o PlayStation não têm teclado, mouse nem toque. Antes deste passo o jogo não respondia a nenhum
botão de controle. Agora dá para jogar só com ele, no computador também.

| Botão (nomes do Xbox) | No PlayStation | O que faz | No teclado |
| --- | --- | --- | --- |
| Alavanca esquerda | igual | Andar | W A S D |
| Alavanca direita | igual | Girar a câmera | Mouse |
| LB, ou apertar a alavanca esquerda | L1 ou L3 | Correr | Shift |
| A | ✕ | Falar, usar, confirmar | E, Enter |
| B | ○ | Esquivar na rua, voltar nos menus | Espaço, Esc |
| X | □ | Bater, arremessar | F |
| Y | △ | Trocar de arma | X |
| LT | L2 | Defender (segurar) | C |
| RB | R1 | Trocar de protagonista | T |
| RS, apertar a alavanca direita | R3 | Maleta; segurar, chapéu | G, H |
| Direcional para baixo | igual | Dormir | N |
| Os outros lados do direcional | igual | Golpes de capoeira | 1, 2 e 3 |
| View | Create | Mapa | Tab |
| Menu | Options | Menu | M |

Com um controle da Sony, a tela mostra os símbolos dele. Com qualquer outro, os nomes do Xbox.

## Como funciona

**Ações, e não botões.** O jogo nunca pergunta "a tecla E foi apertada?", e sim "a ação `falar` aconteceu?".
A lista de quem dispara cada ação fica no `project.godot`. Por isso quase todo o trabalho foi acrescentar os
botões nessa lista. `ui_accept` e `ui_cancel`, as ações dos menus, também entraram: no Godot 4.8 elas vêm
sem nenhum botão de controle, e o A não apertava nada.

**A alavanca tem meio-termo.** Uma tecla vale 0 ou 1; a alavanca vale qualquer número de -1 a 1 em cada eixo.
`Input.get_vector` junta os dois eixos num vetor. O tamanho dele é a raiz de x² + y², e é ele que diz a
velocidade. Abaixo de 0,2 conta como zero (`deadzone`), porque a alavanca solta treme. Para não haver um
salto nesse ponto, o Godot reescala o resto: força = (tamanho - 0,2) / (1 - 0,2). Com a alavanca em 0,6, a
força é 0,5, e o médico anda a 0,5 × 3,0 = 1,5 metro por segundo.

**`controle/controle.gd`** só descobre se o controle é o aparelho em uso:

- `mexeu(evento)` diz se o evento veio de um botão apertado ou de uma alavanca além de 0,5.
- `_input` liga o modo controle quando `mexeu` é verdade, e desliga com tecla, clique ou toque.
- `ligar` põe ou tira uma tradução que troca "aperte E" por "aperte A" na hora de mostrar, como
  `toque/traducao.gd` já fazia para o celular. Nenhum texto do jogo precisou ser reescrito.

**As escolhas com o jogo andando** (`vila/escolha.gd`) usavam as teclas de 1 a 9. Com o controle, o direcional
marca e o A confirma. Nada vem marcado, para um A apertado por outro motivo não responder sem querer.

**B não abre o menu na rua**, porque lá ele é a esquiva. Dentro do menu, B e Esc agora voltam um passo: das
opções ou das habilidades para o menu, e do menu para o jogo.

## Conferir

    godot --headless --path . --fixed-fps 60 --script res://testes/jogar_controle.gd

O teste joga só com o controle, do menu inicial até dormir, e procura textos que ainda citem teclas.
Ele simula os botões. Falta experimentar com um controle de verdade na mão.

## Escrever sem teclado

`controle/teclado.gd` é um teclado desenhado na tela. Ele abre com o A em cima de qualquer lugar de escrever
(o nome de uma receita, o seu nome em "Jogar junto"), e nenhuma dessas telas precisou saber que ele existe.

- **Ouve antes de todos.** O Godot entrega cada botão primeiro a quem entrou por último na árvore. O teclado entra
  na hora de abrir, pega o evento e chama `set_input_as_handled`: o resto do jogo não vê nada.
- **Repetir.** Segurar o direcional ou o X espera 0,4 segundo e depois repete a cada 0,09 (umas 11 vezes por
  segundo), como um teclado de verdade.
- **Da fileira de dez teclas para a de quatro.** A conta usa o meio da tecla como fração da fileira:
  (coluna + 0,5) / 10. A coluna 7 dá 0,75, e 0,75 × 4 = 3: cai na quarta tecla, a que está embaixo dela.

## Os símbolos do PlayStation

`Input.get_joy_info` dá o número do fabricante, e o da Sony é 0x054C. Se ele não vier, vale o nome do aparelho.
Os textos continuam escritos uma vez só: `no_aparelho` troca A por ✕, LB por L1, e assim por diante.

As fontes do jogo não têm ✕ ○ □ △. `ferramentas/gerar_simbolos.py` desenha os quatro numa fonte de 1 KB, que entra
como reserva das outras: quando falta uma letra, o Godot procura nela.

## Quando o controle desliga

Se acaba a pilha do controle que está na mão, o jogo guarda o lugar: abre o menu, para e avisa.

## Os outros modos gráficos

O jogo usa o Compatibility (OpenGL). Os consoles não têm OpenGL, e a versão do Godot para eles pode exigir outro modo.
Em 1º de janeiro de 2027, `jogar_controle.gd` passou nos três, com imagens, num computador sem placa de vídeo:

| Modo | Falhas | Brilho médio da rua de manhã (0 a 255) |
| --- | --- | --- |
| Compatibility | 0 | 137 |
| Mobile | 0 | 113 |
| Forward+ | 0 | 115 |

A rua fica cerca de 17% mais escura nos outros dois. Se for preciso trocar, o acerto é na força do sol e da luz
ambiente, em `vila/ceu.gd`. Não foram vistos a noite, a chuva, o incêndio nem a velocidade numa placa de verdade.

    godot --path . --rendering-method mobile --fixed-fps 60 --script res://testes/jogar_controle.gd -- pasta

## O que ainda falta para um console

- A ferramenta que exporta o Godot para Xbox e PlayStation, prevista para 2027, e o cadastro como empresa.
- Guardar a partida pelo sistema do console e trocar de usuário, que dependem dos kits oficiais, que são fechados.

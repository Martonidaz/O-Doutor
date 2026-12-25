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
| Direcional para baixo | igual | Dormir | N |
| Os outros lados do direcional | igual | Golpes de capoeira | 1, 2 e 3 |
| View | Create | Mapa | Tab |
| Menu | Options | Menu | M |

Na tela aparecem os nomes do Xbox. Os símbolos do PlayStation ficam para quando houver acesso ao kit da Sony.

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

## O que ainda falta para um console

- Dar nome a uma receita usa o teclado. Com o controle dá para aceitar o nome sugerido, mas não para escrever outro.
- Guardar a partida pelo sistema do console, trocar de usuário e pausar quando o controle desliga dependem dos
  kits oficiais, que são fechados.

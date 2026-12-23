# Passo 12: a capa, as opções e o texto na hora certa

1. O menu inicial virou a capa de um cordel. As escolhas são folhetos pendurados no varal.
2. As opções têm quatro páginas: Som, Tela, Textos e Controles.
3. Os avisos aparecem, esperam a leitura e somem.
4. O varal da rua voltou ao primeiro tamanho. Quem quiser menor escolhe nas opções.

## A capa: `ferramentas/gerar_capa.py`

Usa as mesmas ferramentas dos ícones do passo 11: tinta menos cortes. A capa sai em pedaços, como um boneco de papel, porque cada pedaço se mexe sozinho.

| Código | O que faz |
|---|---|
| `serra(pontos, base)` | Faz o morro e, a cada 13 pontos da crista, crava um corte para baixo. |
| `linhas_da_goiva(area, ...)` | Enche a estrada de cortes deitados. `(linha % 2)` vale 0 ou 1: uma linha sim, outra não, começa deslocada, como tijolos. |
| `if area.contains(corte)` | Só vale o corte que cabe inteiro na área. |
| `7 * sin(2 * pi * x / LARGURA * 3)` | A ondulação do chão. |
| `.buffer(sobra)` | Engorda o contorno. Essa sobra, da cor do papel, separa o preto do Bento do preto do morro. |

**Por que o chão emenda sem marca.** O seno dá uma volta completa a cada `2π` e volta ao valor de onde saiu.
Em `sin(2π · x / 1600 · 3)`, quando `x = 0`, a conta dá `sin(0) = 0`. Quando `x = 1600`, dá `sin(6π)`, que também é 0.
São três voltas inteiras, então a ponta direita tem a mesma altura da esquerda. Com 2,5 voltas, haveria um degrau.

## O movimento: `menu/capa.gd`

| Código | O que faz |
|---|---|
| `if int(tempo * POSES_POR_SEGUNDO) != pose` | Só desenha quando a pose muda: 12 vezes por segundo, e não 60. São `12 ÷ 60 = 20%` dos desenhos. |
| `maxf(size.x / DESENHO.x, size.y / DESENHO.y)` | A escala que cobre a tela sem esticar. |
| `var canto := size - DESENHO * escala` | O que sobra é cortado à esquerda, onde ficam as letras. |
| `fposmod(agora * ESTRADA, DESENHO.x)` | O resto da divisão. Depois de 1.600 pontos, a estrada volta ao zero. |
| `for copia in 2` | Duas estradas, lado a lado: quando uma sai, a outra já está entrando. |
| `sin(fase) * 0.42` e `-sin(fase) * 0.42` | Uma perna vai enquanto a outra volta. 0,42 radiano são uns 24 graus. |
| `absf(cos(fase))` | O corpo sobe quando as pernas se cruzam. |
| `draw_set_transform(lugar, giro, tamanho)` | Tudo o que vier depois gira em volta de "lugar": o quadril, o ombro. |

**A escala que cobre.** O desenho tem 1600 por 720. Numa tela de 1280 por 720, as razões são `1280 ÷ 1600 = 0,8` e `720 ÷ 720 = 1`.
Com 0,8, sobraria um vazio em cima. Com a maior, 1, tudo fica coberto, e `1600 − 1280 = 320` pontos ficam de fora à esquerda.

**Radianos.** Uma volta inteira tem 360 graus, ou `2π` radianos (cerca de 6,28). Então 1 radiano são `360 ÷ 6,28 ≈ 57,3` graus, e `0,42 × 57,3 ≈ 24`.

## Os folhetos do menu: `menu/folheto.gd`

| Código | O que faz |
|---|---|
| `extends Button` | Continua sendo um botão. Mouse, dedo, teclado e controle já funcionam. |
| `func _draw()` | Troca só a aparência: sombra, papel, gravura, nome e prendedor. |
| `pivot_offset = Vector2(size.x / 2, 0)` | O ponto que fica parado no balanço é o do prendedor, no meio de cima. |
| `sin((1.4 - tempo) * 11.0) * 0.09 * tempo / 1.4` | O seno vai e volta. `tempo / 1.4` desce de 1 até 0 e acalma o balanço. |

Em `menu/inicio.gd`, "Novo jogo" com uma partida guardada só pergunta. O segundo toque apaga. Escolher outro folheto desfaz a pergunta.

## As opções: `menu/preferencias.gd` e `menu/opcoes.gd`

`preferencias.gd` guarda os valores. `opcoes.gd` só os mostra. Assim, o varal ou a câmera leem uma escolha sem saber que existe um menu.

| Opção | O que muda |
|---|---|
| Volume geral | Todos os sons juntos |
| Nitidez da imagem | Em quantos pontos o mundo é desenhado antes de ser ampliado |
| Limite de quadros | 30, 60 ou sem limite. Menos quadros gastam menos bateria |
| Sombras do sol | A sombra desenha a vila mais uma vez, vista do céu |
| Mostrar quadros por segundo | O medidor, que agora começa escondido. F3 faz o mesmo |
| Avisos na tela | Só na hora certa, ou o tempo todo, como antes |
| Letra das falas | Normal ou 25% maior |
| Tamanho do varal | Grande (o original), médio ou pequeno |
| Velocidade da câmera e inverter | Valem para o mouse, o dedo e o teclado |

| Código | O que faz |
|---|---|
| `signal mudou(nome)` | Um aviso para todos: "esta escolha mudou". Quem se interessa responde. |
| `(lista.find(atual) + 1) % lista.size()` | O próximo da lista. Com 3 itens, depois da posição 2 vem `(2 + 1) % 3 = 0`: volta ao começo. |
| `typeof(lido) == typeof(valores[nome])` | Confere o arquivo antes de confiar nele. Um valor estranho é ignorado. |
| `linear_to_db(volume)` | O ouvido percebe volume em decibéis: `20 × log₁₀(volume)`. Metade, 0,5, dá cerca de −6 dB. |
| `scaling_3d_scale = 0.5` | Metade da largura e metade da altura: `0,5 × 0,5 = 0,25`, um quarto dos pontos. |
| `node_added.connect(ajustar)` | Cada cena nova já nasce com as escolhas feitas. |

## O texto na hora certa: `vila/aviso.gd`

Antes, o objetivo, as notícias, os controles e o medidor ficavam na tela o dia inteiro. Agora:

- o objetivo aparece quando muda;
- as notícias passam uma por vez;
- a lista de teclas só aparece no primeiro dia, e continua em Opções, Controles;
- numa conversa, na consulta ou numa cena, os avisos somem e o relógio deles para;
- o menu do jogo guarda o objetivo e as últimas notícias, para ler com calma.

O resto do jogo não mudou: ele ainda escreve em `noticias.text`. Só o que se vê é decidido aqui.

| Código | O que faz |
|---|---|
| `self_modulate.a = 0.0` | Esconde as letras deste texto, mas não o que está dentro dele. |
| `FOLEGO + texto.length() / LETRAS_POR_SEGUNDO` | O tempo de leitura. |
| `novo.begins_with(lido)` | Se o texto só ganhou uma linha, mostra só essa linha. |
| `fila.pop_front()` | Tira o primeiro da fila: quem chega primeiro é lido primeiro. |
| `clampf(falta / SUMIR, 0.0, 1.0)` | No último 0,6 segundo, a opacidade desce de 1 até 0. |

**O tempo de leitura** é uma função do primeiro grau, `y = a + b·x`: `x` são as letras, `a = 2` segundos é o fôlego e `b = 1/13` é o custo de cada letra.
Uma frase de 52 letras fica `2 + 52 ÷ 13 = 6` segundos.

## Para experimentar

1. No papel: quantos segundos fica uma frase de 91 letras?
2. Mude `POSES_POR_SEGUNDO` para `4.0` e depois para `60.0`. Qual parece mais teatro de papel?
3. Em `chao()`, troque o `3` do seno por `2.5`, rode o gerador e procure o degrau na estrada.
4. Qual a economia de pontos com a nitidez média? Faça `1 − 0,67 × 0,67`.

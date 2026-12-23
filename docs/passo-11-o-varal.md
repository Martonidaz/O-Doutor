# Passo 11: o varal de cordel

A data, as horas, as moedas, a vida, a fama, a honra e as habilidades agora ficam na tela, sem abrir o menu.
Cada uma é um folheto preso no barbante, porque foi assim, pendurado para vender, que o cordel ganhou o nome.

| Papel | Folhetos |
|---|---|
| Creme e amarelo | Data, horas (sol de dia, lua de noite) e moedas |
| Rosa | Vida, fama e honra. A vida fica vermelha abaixo de 40 |
| Verde | Medicina, oratória, plantas e alquimia. O fio de baixo mostra quanto falta para o próximo nível |
| Azul, à direita | O que há na mala: ervas, tônicos e doses |

Quando um número muda, o folheto balança e mostra a diferença: verde se subiu, vermelho se desceu.
O varal some na consulta, nas conversas e nas cenas da história. O menu mostra os mesmos ícones ao lado das explicações.

## A folhinha: `regras/calendario.gd`

O jogo só sabia o ano e o número do dia. Agora há uma data de verdade.

**A ideia:** guardar cada data como um número só. O computador conta os dias a partir de 1º de janeiro de 1970.
O dia 2 de janeiro de 1970 é 1. O dia 31 de dezembro de 1969 é −1. O nosso começo, 20 de março de 1878, é −33.524.
Assim, "amanhã" é somar 1, e ninguém precisa lembrar que março tem 31 dias ou que 1880 é bissexto.

| Código | O que faz |
|---|---|
| `const SEGUNDOS_POR_DIA := 86400` | `24 × 60 × 60`. O Godot conta o tempo em segundos, e nós, em dias. |
| `const INICIO := -33524` | 20 de março de 1878. |
| `ler("1880-06-23")` | Pede ao Godot os segundos daquela data e divide por 86.400. |
| `partes(data)` | O caminho de volta: multiplica por 86.400 e recebe dia, mês e ano separados. |
| `"%02d/%02d/%d" % [...]` | Monta o texto. `%02d` quer dizer "número com dois algarismos, com zero na frente se faltar". |
| `int(hora * 60)` | `7,5 × 60 = 450` minutos. |
| `minutos / 60` e `minutos % 60` | `450 ÷ 60 = 7`, resto `30`: são 07:30. O `%` devolve o resto da divisão. |
| `recontar(...)` | Dá uma data às partidas guardadas antes deste passo. |

### As datas da história

| Quando | Data | Por quê |
|---|---|---|
| Começo | 20/03/1878 | É o dia seguinte ao de São José. Diz o povo que, sem chuva em São José, o ano é de seca. |
| "Choveu" | 19/03/1880 | Outro São José, dois anos depois. |
| "Noite de São João" | 23/06/1880 | A véspera de São João. |
| "O Santo Doutor" | 31/03/1885 | O dia seguinte cai em 01/04/1885, sete anos depois da cena da dose. |

O roteiro só dizia os anos. O dia e o mês são escolha deste passo. Para mudar, troque o campo `"data"` da cena em `textos/historia.json`.
Em `vila/cena.gd`, `maxi(Partida.data, ...)` fica com a maior das duas datas: a folhinha pula para a frente, mas nunca volta.

As horas continuam andando conforme você atende os doentes, como antes.

## O desenho: `varal/varal.gd`

| Código | O que faz |
|---|---|
| `extends Control` | É uma peça de interface, com posição e tamanho na tela. |
| `espera = 0.1` | Lê os números dez vezes por segundo, e não a cada quadro. |
| `if novos == valores: return` | Se nada mudou, não desenha de novo. Isso poupa o celular. |
| `mudou[nome] = {"falta": BALANCO, "quanto": ...}` | Anota a diferença e quanto tempo o folheto ainda balança. |
| `var t := (x - comeco()) / largura_total() * 2 - 1` | Transforma a posição num número de −1 (ponta esquerda) a 1 (ponta direita). |
| `var escala = Preferencias.valores.varal` | O tamanho escolhido nas opções: 1,0, 0,8 ou 0,7. Vale para a largura e a altura, então com 0,7 a área cai para `0,7 × 0,7 = 0,49`, ou 49%. |
| `TOPO - 6 * t * t` | A curva do barbante. |
| `sin((1.0 - falta) * 22.0) * 0.16 * falta` | O balanço. |
| `maxf(ESQUERDA, minf(...))` | Põe o varal no meio, sem encostar no medidor nem no botão de menu do celular. |

**O barbante é uma parábola.** No meio, `t = 0`, e `13 − 6 × 0 = 13`. Nas pontas, `t = 1`, e `13 − 6 × 1 = 7`.
Na tela, o y cresce para baixo: o meio fica 6 pontos mais baixo que as pontas, como um fio com peso.

**O balanço é um pêndulo que cansa.** O seno vai e volta entre −1 e 1. O `0.16` é o maior giro, em radianos: `0,16 × 180 ÷ 3,14 = 9` graus.
`falta` começa em 1 e termina em 0. Multiplicar por ela encolhe o giro até parar.

**O fio das habilidades.** Do nível 2 (10 pontos) ao 3 (30 pontos) são 20 pontos. Com 15 pontos, você andou `(15 − 10) ÷ (30 − 10) = 0,25`: um quarto do fio.

**O peso no celular.** Papel, figura e prendedor moram em uma imagem só, e o jogo desenha primeiro todas as figuras e depois todas as letras.
Na medição, a rua usava 1.470 pedidos à placa de vídeo sem o varal e 1.509 com ele: 39 a mais, ou 2,7%.

## Os ícones: `ferramentas/gerar_xilogravuras.py`

Na xilogravura, o artista cava a madeira. O que fica alto recebe tinta. O programa faz o mesmo: `tinta` menos `cortes`.

| Código | O que faz |
|---|---|
| `bola`, `forma`, `traco` | Um círculo, um polígono e uma linha grossa. |
| `goiva(x1, y1, x2, y2, largura)` | O corte: um losango comprido, largo perto do começo e fino no fim. |
| `unary_union(tinta).difference(cortes)` | Junta todas as partes pretas e tira os cortes. |
| `curva(inicio, puxa, fim)` | Uma curva de Bézier: a média de três pontos, com pesos que mudam ao longo do caminho. |
| `tremer(anel)` | Desloca cada ponto da borda um pouquinho, ao acaso, para parecer talhado à mão. |

O acaso de `tremer` segue a distribuição normal, a do sino, com desvio-padrão 0,16. Isso quer dizer que cerca de 68% dos pontos andam menos de 0,16 para cada lado.

A letra é a Alfa Slab One, de licença livre (`varal/alfa_slab_one_licenca.txt`).

## Para experimentar

1. No papel: com 45 pontos de medicina, quanto do fio está cheio? Os níveis começam em 0, 10, 30, 60 e 100 pontos.
2. Em `PAPEIS`, no `varal.gd`, troque a cor de um folheto.
3. Em Opções, Textos, troque o tamanho do varal de Grande para Médio e compare a área: `0,8 × 0,8 = 0,64`.
4. Mude `0.16` para `0.5` no balanço e ganhe moedas.

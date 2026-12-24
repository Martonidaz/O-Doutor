# Passo 17: até a capital, linha a linha

O mapa cresceu de 3 para 5 cidades e agora acaba no mar. Há missões fora de Olho d'Água, um exame final em Fortaleza, seis casas de fé, três tipos de animal para montar e um mapa inteiro que se desenha conforme você anda.

## O que há de novo e onde achar

| O quê | Onde ou como |
|---|---|
| Mapa completo | tecla Tab, ou um toque no mapinha redondo |
| Barra das Almas, a quarta cidade | depois do rio e da ponte, com fama 90 |
| Fortaleza, a capital | só com a carta do desembargador, que mora em Barra das Almas |
| Seis casas de fé | ícone roxo com uma chama: duas perto das vilas de sempre, uma em Serra Dourada, uma no rio, duas na capital |
| Oito missões | ícone azul com "!", no mapa e na cabeça de quem espera |
| Jumentos | no curral, em Serra Dourada e em Barra das Almas |
| Mula sem cabeça | no mato ao sul da primeira vila, nas noites de quinta-feira, depois da história de Luzimar. Precisa do freio e de montaria nível 3 |

## As missões

| Missão | Começa em | O que se decide |
|---|---|---|
| A menina do arraial | arraial, depois de Pedra Branca | levar a menina na garupa, operar ali ou vender um tônico |
| Duas cargas d'água | Serra Dourada | de quem é a água |
| O tambor proibido | Serra Dourada, depois de visitar o terreiro | o que escrever num laudo |
| O papel que não enxerga | Barra das Almas, depois de visitar a aldeia | se um mapa pode dizer que ninguém mora onde mora gente |
| A carta de recomendação | Barra das Almas | merecer, comprar ou falsificar |
| Os que não entram na conta | Fortaleza | quantas crianças há no abarracamento |
| Uma passageira | Fortaleza, até 1883 | ajudar alguém a fugir de ser vendida |
| O exame da Junta | Fortaleza, no fim | quatro finais: licença, aprendiz, farsa e prisão |

Depois do exame o jogo continua, e o epílogo da história principal lembra o que você fez.

## O que é verdade e o que é do jogo

As pessoas, os nomes e as conversas são inventados. O pano de fundo tem base histórica, escrita aqui de memória e **sem conferir a fonte uma por uma**, então confira antes de usar num trabalho:

- A Constituição de 1824, no artigo 5º, permitia outras religiões em casas sem aparência de templo.
- Em 1863, um relatório do governo do Ceará dizia que não havia mais índios na província.
- A revolta dos malês foi em Salvador, em 1835, e papéis com orações em árabe foram apreendidos.
- Na seca de 1877 a 1879, Fortaleza abrigou retirantes em abarracamentos.
- Em 1881 os jangadeiros se recusaram a embarcar pessoas escravizadas. O Ceará aboliu a escravidão em março de 1884, e por isso a missão da passageira se fecha no fim de 1883.

## A matemática, do zero

### 1. Contar sem contar tudo: a amostra

Dona Carlota tem 40 barracas e entrou em 4, **sorteadas**. Achou 3, 5, 2 e 4 crianças.

| Passo | Conta | Resultado |
|---|---|---|
| somar o que viu | 3 + 5 + 2 + 4 | 14 |
| dividir pelas barracas vistas: a **média** | 14 ÷ 4 | 3,5 por barraca |
| multiplicar por todas as barracas | 3,5 × 40 | **140** |

Isso se chama **estimativa por amostragem**. Os dois erros comuns são as outras duas respostas do jogo: 14 (esquecer quem não foi visto) e 560 (multiplicar o total em vez da média).

O 140 não é exato. Com outras 4 barracas, a média mudaria. Dá para dizer de quanto, em três passos:

1. **Distância de cada número até a média, ao quadrado:** (3−3,5)² = 0,25; (5−3,5)² = 2,25; (2−3,5)² = 2,25; (4−3,5)² = 0,25. A soma é 5.
2. **Desvio padrão**, o quanto as barracas costumam diferir: raiz de 5 ÷ 3 ≈ 1,29. Divide-se por 3, e não por 4, porque a média já foi calculada com os próprios números.
3. **Erro padrão**, o quanto a média da amostra costuma errar: 1,29 ÷ raiz de 4 ≈ 0,65. Vezes 40 barracas, dá uns **26** para mais ou para menos.

Então o número honesto é "uns 140, com erro típico de 26". Para cortar o erro pela metade não basta o dobro de barracas: a raiz pede o **quádruplo**, 16. É a mesma conta de quando você confere só uma parte das linhas de uma tabela enorme.

### 2. Comparado com o quê? O grupo de controle

O conselheiro Moura deu tônico a 40 doentes, e 30 sararam. Parece ótimo: 30 ÷ 40 = 75%.
Mas, entre 40 que tomaram água com açúcar, 29 sararam: 29 ÷ 40 = 72,5%.

O efeito do tônico é a **diferença**: 75% − 72,5% = 2,5 pontos, ou seja, 1 pessoa em 40. O erro típico dessa diferença é maior que ela:

- erro = raiz de (0,75 × 0,25 ÷ 40 + 0,725 × 0,275 ÷ 40) = raiz de 0,00967 ≈ **0,098**, ou 9,8 pontos.

Uma diferença de 2,5 com erro típico de 9,8 é o que a sorte faz sozinha. Sem o grupo da água, ninguém saberia.

### 3. O mapa é uma tabela numa fila só

O mundo tem 120 por 690 metros. Cortado em quadrados de 10 metros, são 12 colunas e 69 linhas: 12 × 69 = 828 quadrados. Cada um guarda 0 (escuro) ou 1 (visto).

O computador guarda isso numa fila só, linha depois de linha. Para achar o quadrado da coluna 3, linha 2, pulam-se 2 linhas inteiras e mais 3:

`posição = linha × 12 + coluna = 2 × 12 + 3 = 27`

É assim que uma tabela fica na memória, e também a ideia dos formatos que guardam por linha ou por coluna.

**Quais quadrados clarear?** Os que têm o meio a até 24 metros de você. A distância é a de Pitágoras: se o meio está 12 m para o lado e 16 m à frente, 12² + 16² = 400, e a raiz de 400 é 20. Vinte é menor que 24, então clareia.

**A porcentagem** é vistos ÷ 828 × 100.

### 4. Do mundo para o papel: regra de três

O papel tem outra escala. Se ele tem 1.190 pontos de largura para 690 metros, um lugar a 345 metros do norte, a metade do mundo, cai na metade do papel:

`345 ÷ 690 × 1.190 = 595`

Primeiro a divisão diz **que fração** do caminho é, um número de 0 a 1. Depois a multiplicação transforma a fração no tamanho novo. Isso é **normalizar** e **reescalar**, e serve para qualquer troca de unidade. O mundo é comprido e a tela é larga, por isso o mapa aparece deitado, com o sul à direita.

### 5. O peso atrasa o animal

| Animal | Rapidez a pé × | Leva |
|---|---|---|
| jumento | 1,5 | carga |
| cavalo | 2,1 | gente ou carga |
| mula sem cabeça | 2,9 | gente |

A conta multiplica fatores, um para cada coisa que muda a velocidade:

`rapidez × (1 + 0,05 × (nível − 1)) × (1 − peso × (1 − 0,2 × (nível − 1)))`

Exemplo, um cavalo com alguém na garupa (peso 0,2) e montaria nível 3:

1. O nível dá 1 + 0,05 × 2 = **1,10**, dez por cento a mais.
2. O nível também tira parte do atraso: 1 − 0,2 × 2 = 0,6. O peso cai de 0,2 para 0,2 × 0,6 = **0,12**.
3. 2,1 × 1,10 × (1 − 0,12) = 2,1 × 1,10 × 0,88 ≈ **2,03**.

Percentuais assim se **multiplicam**, não se somam. Mais 10% e menos 12% não dá menos 2%: dá 1,10 × 0,88 = 0,968, que é menos 3,2%. Com rendimento e taxa de investimento é a mesma coisa.

## O código

### `regras/descoberta.gd`

| Linha | O que faz |
|---|---|
| `grade.resize(COLUNAS * LINHAS)` | cria a fila de 828 posições, todas com zero |
| `return linha * COLUNAS + coluna` | a conta da posição na fila |
| `var de := maxi(0, floori((ponto.z - raio - NORTE) / LADO))` | a primeira linha que pode estar ao alcance; `maxi(0, ...)` impede sair do mapa |
| `if grade[i] == 0 and ... <= raio` | só mexe no que ainda é escuro e está perto |
| `mudou = true` | avisa que algo clareou |

Só as linhas próximas são examinadas: umas 6 das 69. A conta roda duas vezes por segundo, então vale não olhar o mundo inteiro.

### `vila/mapa_grande.gd`

| Trecho | O que faz |
|---|---|
| `imagem.set_pixel(...)` em `refazer_a_nevoa` | cada quadrado vira **um ponto** de uma imagem de 69 por 12 |
| `draw_texture_rect(nevoa, folha(), false)` | a placa de vídeo estica a imagem e mistura os pontos vizinhos: a borda da névoa sai macia de graça |
| `if vistos == desenhada: return` | se nada mudou, não refaz |
| `no_papel(lugar)` | a regra de três da seção 4 |
| `visto(lugar)` antes de cada ícone | o que você não viu aparece como "?" ou não aparece |

### `regras/jornada.gd` e `textos/jornada.json`

As missões são **dados**, não código. Cada uma é uma lista de etapas, e cada etapa diz quem fala, onde está e o que cada resposta muda.

| Campo | O que quer dizer |
|---|---|
| `onde` | x e z, em metros, no mundo |
| `diario` | a linha que aparece no menu e no mapa |
| `se`, `depois_de`, `ate_ano` | o que precisa ter acontecido para a missão abrir |
| `vai` | o número da próxima etapa; sem ele, a missão acaba |
| `leva` | alguém ou alguma coisa para pôr no animal |
| `espera_carga` | só anda se o animal carregado estiver a menos de 12 metros |
| `provas` e `quantas` | a carta honesta pede duas boas ações de uma lista |
| `convencer` e `falha` | a resposta depende de um sorteio e tem um segundo fim |
| `final` | mostra um dos quatro finais |

`Partida.jornada` guarda só um número por missão: 0 é o começo, 1, 2 e 3 são as etapas, e −1 é acabada. Um sistema assim, que está sempre em **um** estado e muda por regras, se chama **máquina de estados**. É o mesmo desenho de um pedido que passa por "recebido", "pago" e "entregue".

Para criar uma missão nova, escreva outra ficha no arquivo. O teste `testar_jornada` reclama se uma etapa não existe, se ninguém recebe a carga ou se dá para ficar sem saída.

### `vila/montarias.gd`

| Trecho | O que faz |
|---|---|
| `alvos()` | o que a tecla E faz perto de cada animal; montado, a única opção é apear ou pegar o que espera |
| `subir()` | escolhe o animal a até 5 metros que aceita aquele peso |
| `por_em(animal)` | senta a pessoa na garupa ou amarra os barris |
| `if passo < 2.0: cavalgado += passo` | soma os metros andados; um pulo maior que 2 metros num quadro é uma cena mudando você de lugar, e não conta |
| `noite_da_mula()` | três condições ao mesmo tempo: já viu a mula, é quinta e é noite |

## Os testes

```
godot --headless --path . --script res://testes/testar.gd
godot --headless --path . --fixed-fps 60 --script res://testes/jogar_mapa.gd
```

O segundo joga tudo: anda pelas cinco cidades, abre o mapa, monta nos três animais, visita as seis casas, faz as missões e chega aos quatro finais. Com `-- missoes` no fim, joga só aquela parte.

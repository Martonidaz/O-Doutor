# Passo 24: eleições, coronéis e o complô, linha a linha

A vila agora tem Câmara, eleição a cada quatorze dias, quatro coronéis e um bode que podem mandar nela. Quem ganha muda os preços, a rua, as pessoas e o mapa. E coronel que odeia o doutor janta com outro coronel que odeia o doutor.

## O que há de novo e onde achar

| O quê | Onde ou como |
|---|---|
| Câmara Municipal | na vila de Olho d'Água, no fim da rua de trás, a leste. Aparece nos dois mapas |
| Coronel Teodorico | dono de gado, fala baixo e manda flores. Mora em Pedra Branca |
| Dona Hermengarda | dona da mina. O candidato é o marido, Ataliba, que morreu há onze anos. Mora em Serra Dourada |
| Coronel Florêncio | dono do jornal e das ideias. Mora em Barra das Almas |
| Tibúrcio, o cabalista | na rua da vila. Vende pesquisa, explica a eleição e registra o bode |
| Barão, o bode | candidato por 6 moedas |
| Primeira eleição | dia 10. A campanha abre 5 dias antes, com bandeiras e cartazes |
| O complô | de noite, na janela acesa ao lado da Câmara |

### Como influenciar

| O que você faz | Pontos | O preço |
|---|---|---|
| dar a sua palavra a um coronel | 0,6 × palavra, mais ou menos conforme cada turma gosta de você | ele se aproxima, os outros se afastam |
| pedir votos | 0,7 × palavra, se convencer | uma vez por dia com cada turma |
| comprar votos | 15 | 2 moedas por voto, honra e suspeita |
| lembrar que doença volta | 13, se intimidar | a turma se afasta de você |
| dizer "votem em quem quiserem" | ninguém ganha: todos os pontos caem para 40% | o dono da turma fica com raiva, e você ganha honra |
| discursar | até 8 por turma, conforme o tema | um tema agrada uns e irrita outros |
| riscar os mortos da lista | tira 6 votos da conta | quem contava com eles não esquece |
| falar pelos mortos | 30 na turma deles | honra e suspeita |
| encher a urna | 5 papéis | em 35% das vezes o mesário descobre |

### O que cada governo muda

| Governo | Regras | Na vila | Presente, se você ajudou |
|---|---|---|---|
| Honório | preço × 1,1, nenhum ladrão, a polícia esquece devagar | posto da guarda e um soldado no poço | patente |
| Teodorico | mais um doente por dia, a polícia esquece depressa, assalto × 2 | feira de gado | berrante |
| Ataliba, o finado | mais um doente por dia, menos gente na rua | estátua com velas | bengala do finado |
| Florêncio | preço × 1,15, imposto × 1,5, jornal que ajuda ou estraga a sua fama | coreto e seis lampiões | jornal emoldurado |
| Barão | preço × 0,9, nenhum imposto | chafariz aberto | sineta |

As pessoas mudam junto. Seu Juca vira guarda, vaqueiro, modelo de estátua, acendedor de lampião ou secretário do bode, com roupa e falas de cada vida. Dona Zefa, Nicolau, Inácia e quem passa na rua também falam do governo.

### O complô

| Força | O que acontece |
|---|---|
| 25 | a rua cochicha, e a janela da Câmara acende de noite |
| 50 | os coronéis proíbem a gente deles de ir ao consultório: um doente a menos por dia |
| 75 | uma carta sem assinatura chega ao delegado: 30 de suspeita |
| 100 | júri |

Dá para desfazer antes: escute duas noites na janela e leia as provas dentro da Câmara, peça paz, leve presentes ou conte a um coronel o que os outros falam dele. No júri são cinco jurados, você escolhe dois argumentos e precisa de três votos.

## O que é verdade e o que é do jogo

Três palavras do jogo são da época: **fósforo** era quem votava no lugar de outro, **urna grávida** era a urna que já começava cheia, e **cabalista** era quem arrumava votos. A Lei Saraiva, de 1881, apertou a prova de renda, e o eleitorado caiu de cerca de 13% para cerca de 1% da população ([fonte](https://pt.wikipedia.org/wiki/Fraude_eleitoral_no_Imp%C3%A9rio_do_Brasil)). No jogo, a partir de 1881 a lista cai de 41 votos para 7.

Os coronéis, a vila, os números de votos e o prazo de quatorze dias são inventados. A câmara de verdade tinha vários vereadores; aqui há um dono só, para o jogador ver a consequência.

## A matemática, do zero

### 1. De pontos a votos

Cada candidato tem **pontos** em cada turma. Ponto não é voto: é força. Para virar porcentagem, a conta precisa de duas qualidades: nenhum resultado negativo, e a soma sempre 100%.

O número **e** vale perto de 2,718. Elevar e a uma potência dá sempre um número positivo, mesmo que a potência seja negativa. Então:

1. peso = e^(pontos ÷ 10);
2. parte = peso ÷ soma dos pesos de todos.

Entre os devedores de Seu Juca, Honório começa com 14 pontos e os outros três com 0:

| Candidato | Pontos | Conta | Peso | Parte |
|---|---|---|---|---|
| Honório | 14 | e^1,4 | 4,055 | 4,055 ÷ 7,055 = **57%** |
| Teodorico | 0 | e^0 | 1 | 14% |
| Ataliba | 0 | e^0 | 1 | 14% |
| Florêncio | 0 | e^0 | 1 | 14% |
| **soma** | | | **7,055** | 100%, com o arredondamento |

Essa fórmula se chama **softmax**. É a mesma da última camada de uma rede neural que separa imagens em "gato", "cachorro" e "cavalo".

O 10 que divide é a **temperatura**. Com ele, 10 pontos a mais multiplicam o peso por e^1, ou 2,7 vezes. Se fosse 1, dez pontos multiplicariam por 22 mil, e quem estivesse na frente levaria tudo.

### 2. Soltar uma turma

"Votem em quem quiserem" multiplica todos os pontos por 0,4. Honório vai de 14 para 5,6:

- peso: e^0,56 = 1,751;
- parte: 1,751 ÷ (1,751 + 3) = **37%**.

Ele ainda está na frente, mas perdeu vinte pontos percentuais, e você não pediu voto para ninguém. Pontos todos iguais dariam 25% para cada um.

### 3. A pesquisa de Tibúrcio

Ele pergunta a 10 pessoas. A pesquisa erra por dois motivos diferentes.

**O erro da sorte.** Se metade da vila vota em Honório (p = 0,5), dez pessoas quase nunca dão cinco certinho. O tamanho comum desse erro é o **desvio-padrão da proporção**:

`raiz de (p × (1 − p) ÷ n)`

1. 0,5 × 0,5 = 0,25;
2. 0,25 ÷ 10 = 0,025;
3. raiz de 0,025 = 0,158, ou 16 pontos percentuais.

Cerca de 95 em cada 100 pesquisas caem a até 1,96 desvio do valor certo: 1,96 × 0,158 = 0,31. Em dez pessoas, são **três para cada lado**, como Tibúrcio avisa. Para errar a metade é preciso ouvir **quatro** vezes mais gente, porque o n está dentro da raiz.

**O viés.** Os mortos votam e não respondem. Perguntar a mais gente viva não conserta isso: a pesquisa fica cada vez mais certa sobre o grupo errado. Sorte diminui com o tamanho da amostra. Viés, não. Vale para dados de corretora também: olhar só os clientes que ficaram não explica os que saíram.

### 4. O complô

De noite ele anda:

`soma dos ódios ÷ 8 ÷ (1 + discórdia)`, com teto de 15

Honório com ódio 40 e Teodorico com 60:

| Discórdia | Conta | Por noite |
|---|---|---|
| 0 | 100 ÷ 8 | 12,5 |
| 1 | 100 ÷ 8 ÷ 2 | 6,25 |
| 3 | 100 ÷ 8 ÷ 4 | 3,1 |

A discórdia **divide**, por isso a primeira intriga é a que mais rende: tira 6,25, e a segunda tira só mais 2,1. Com menos de dois inimigos não há complô, e a força cai 12 por noite. É mais barato fazer as pazes com um do que brigar com dois.

### 5. O júri: a curva em S

A chance de um jurado dizer "inocente" vem de uma soma:

`x = afinidade + honra ÷ 3 + argumentos − 20`

x pode ser qualquer número, e chance só vai de 0 a 1. A **função logística** faz essa passagem:

`chance = 1 ÷ (1 + e^(−x ÷ 25))`

Com afinidade 0 e honra 30, veja sem argumento e com 45 pontos de argumento:

| | Sem argumento | Com 45 |
|---|---|---|
| x | 0 + 10 + 0 − 20 = −10 | 0 + 10 + 45 − 20 = 35 |
| e^(−x ÷ 25) | e^0,4 = 1,492 | e^−1,4 = 0,247 |
| chance de um jurado | 1 ÷ 2,492 = **40%** | 1 ÷ 1,247 = **80%** |

É a fórmula da **regressão logística**, usada para estimar a chance de um cliente não pagar.

### 6. De um jurado a três

São precisos três votos em cinco. Com p = 0,80 e q = 0,20, some os três jeitos de ganhar. O número da frente é a quantidade de combinações: há 10 maneiras de escolher 3 jurados em 5.

| Votos a favor | Conta | Chance |
|---|---|---|
| 3 | 10 × 0,8³ × 0,2² = 10 × 0,512 × 0,04 | 20,5% |
| 4 | 5 × 0,8⁴ × 0,2 = 5 × 0,4096 × 0,2 | 41,0% |
| 5 | 0,8⁵ | 32,8% |
| **ganhar** | | **94%** |

Com p = 0,40, a mesma conta dá 32%. O grupo exagera a tendência de cada um: 80% viram 94%, e 40% viram 32%. É a **distribuição binomial**.

## O código

### `regras/politica.gd`: só contas

| Linha | O que faz |
|---|---|
| `const BLOCOS` | as seis turmas, com os votos antes e depois da lei de 1881 |
| `const GOVERNOS` | uma linha por governo, só com o que ele muda |
| `muda(chave, senao, partida)` | lê essa tabela. Se o governo não tem a chave, devolve o `senao`, e quem pergunta não precisa de `if` |
| `pesos[quem] = exp(pontos / TEMPERATURA)` | o peso da seção 1 |
| `pesos[quem] /= soma` | a divisão que faz tudo somar 1 |
| `sorte -= fatias[quem]`, `if sorte < 0: break` | a roleta: um número de 0 a 1 anda pelas fatias, e fatia maior prende mais vezes |
| `if not "voto:" + bloco in partida.feito_hoje` | um pedido por dia para cada turma |
| `if politica.governo in na_frente` | no empate, quem já governa ganha |
| `for i in range(papeis.size() - 1, 0, -1)` | embaralha a urna. Cada papel troca com um dos que ainda não foram fixados, e assim toda ordem tem a mesma chance |
| `fase(partida)` | uma palavra só para dizer em que ponto estamos. A Câmara e os dois mapas perguntam a ela |
| `partida.urna` | um sorteador separado: mexer na eleição não muda os outros sorteios do jogo |

### `vila/poder.gd`: o que se vê

| Linha | O que faz |
|---|---|
| `mudou_o_governo()` | apaga a obra antiga e levanta a do governo novo |
| `mudou_a_campanha()` | o mesmo para cartazes, caixote, bandeiras e bode |
| `varal(z, cor, pai)` | as bandeirinhas são um `MultiMesh`: a mesma forma muitas vezes, num pedido só à placa de vídeo |
| `mapa.so_de_perto(...)` | o que está longe não é desenhado |

### `vila/politica.gd`: as conversas

| Linha | O que faz |
|---|---|
| `mudar_as_vidas(textos)` | roda antes de a vila criar os moradores, e troca as frases pelas do governo |
| `painel(titulo, fala, opcoes, voz, embaixo)` | a `fala` tem voz. O que vai em `embaixo` tem números que mudam, e só se lê |
| `em_fila(falas, depois)` | mostra a primeira fala e chama a si mesma com o resto. Quando a lista acaba, chama `depois`. É **recursão** |
| `Partida.guardar()` logo depois de `apurar` | fechar o jogo no meio da contagem não dá direito a outro sorteio |

### `vila/apuracao.gd`: a lousa

Desenha um risco para cada papel e cruza o quinto, como numa contagem à mão. O primeiro toque termina a contagem e o segundo segue.

## Os testes

```
godot --headless --path . --fixed-fps 60 --script res://testes/testar.gd
godot --headless --path . --fixed-fps 60 --script res://testes/jogar_politica.gd
```

O segundo joga uma eleição pelos botões, passa pelos cinco governos, escuta a janela, denuncia o complô, ganha um júri e perde outro. Com `-- campanha` no fim, joga só aquela parte. As outras são `votacao`, `governos`, `complo` e `juri`.

As vozes novas se conferem com `python ferramentas/gerar_vozes.py --conferir`.

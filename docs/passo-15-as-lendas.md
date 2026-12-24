# Passo 15: as lendas, linha a linha

Oito moradores contam uma lenda cada um. Quem cumpre a condição certa encontra o ser, escolhe o que fazer e pode ganhar um item raro.

> **Aviso:** a tabela abaixo entrega as surpresas. Para descobrir jogando, converse com todo mundo e leia o caderno das lendas, na prateleira da casa do Bento.

## Quem conta, quando aparece e o que rende

| Ser | Quem conta | Quando aparece | Item raro e o que ele faz |
|---|---|---|---|
| Saci | Nicolau, na banca | do dia 2 em diante, das 10h às 16h30, sem chuva, na rua | assobio: a suspeita cai 20 por noite, e não 10 |
| Caipora | Dona Zefa | de dia, depois de colher 3 moitas no mesmo dia, no toco | cipó: cada moita rende 2 ervas |
| Comadre Fulozinha | Seu Juca | de dia, com o cavalo, no mato atrás do curral | fita: o cavalo corre 1,2 vez mais |
| Mula sem cabeça | Padre Elias | quinta de noite, sem forró | freio: cada golpe tira um terço a menos |
| Lobisomem | Salustiano | do dia 2 em diante, sexta ou lua cheia, de noite | figa: 25% de chance de se levantar ao cair |
| Fogo corredor | Inácia | de noite, sem chuva, no cemitério | lamparina: clareia o caminho de noite |
| Mãe-d'água | Celeste | de noite, em dia de chuva ou a partir de 1880 | concha: dormir devolve a vida inteira |
| Botija | Honório | de noite, depois de ouvir a lenda e sonhar | caco: 5 pontos a mais para convencer |

1. A lenda aparece quando a conversa do dia com aquele morador já acabou. No começo do jogo eles só têm a conversa de sempre.
2. Ouvir a lenda não é obrigatório para ver o ser, menos na botija. Mas é ela que dá a pista, o ponto no minimapa e a encomenda na banca (peneira, fumo ou mingau).
3. Cada encontro tem duas ou três escolhas, e só uma dá o item raro. As outras mudam honra, fama, dinheiro ou vida.
4. Depois de uma escolha final, aquele ser não volta. O morador comenta o que você fez, e o cego do cordel ganha uma estrofe.

## Onde está cada parte

| Arquivo | O que faz |
|---|---|
| `regras/folclore.gd` | Diz quando cada um aparece e guarda a escolha. Só contas, sem desenho. |
| `vila/seres.gd` | O corpo e o jeito de andar de cada um. |
| `vila/folclore.gd` | Junta os dois: chama, faz sumir, abre a conversa e o caderno. |
| `textos/folclore.json` | Todas as falas, escolhas e pistas. |

## A matemática, do zero

### 1. Que lua faz hoje?

De uma lua nova até a próxima passam, em média, **29,530589 dias**. É um ciclo, como as horas do relógio. Se você sabe uma lua nova, sabe todas: conte os dias desde ela e fique com o **resto da divisão**.

```gdscript
static func idade_da_lua(data: int) -> float:
	return fposmod(data + 0.95 - LUA_NOVA, MES_DA_LUA)

static func lua_cheia(data: int) -> bool:
	return absf(idade_da_lua(data) - MES_DA_LUA / 2) <= FOLGA_DA_LUA
```

1. `data` é um número: os dias contados desde 1º de janeiro de 1970. Datas de 1878 são negativas.
2. `0.95` leva a conta para a noite. Oito da noite no Ceará são quase 23h em Greenwich, e 23 ÷ 24 dá perto de 0,95.
3. `LUA_NOVA` é uma lua nova conhecida, a de 6 de janeiro de 2000.
4. `fposmod` é o resto da divisão que nunca fica negativo. Isso importa porque 1878 vem antes de 2000.
5. A lua cheia fica no meio do ciclo: 29,53 ÷ 2 = 14,77 dias.
6. `absf(a - b)` é a distância entre dois números. Até 1,5 dia antes ou depois, o olho ainda vê a lua cheia.

Na mão, para 17 de abril de 1878:

| Passo | Conta | Resultado |
|---|---|---|
| dias desde 1970 | | −33.496 |
| distância até a lua nova | −33.496 + 0,95 − 10.962,76 | −44.457,81 |
| ciclos completos | −44.457,81 ÷ 29,530589 = −1.505,48, arredondado para baixo | −1.506 |
| o que sobra | −44.457,81 + 1.506 × 29,530589 | **15,26 dias** |

15,26 − 14,77 = 0,49, menos que 1,5: é lua cheia. Conferi com uma efeméride, que é uma tabela astronômica calculada: houve lua cheia em 17 de abril de 1878 e em 26 de março de 1880.

O ciclo verdadeiro varia algumas horas de um mês para outro. A conta usa a **média**, e a folga de 1,5 dia absorve o erro.

### 2. Qual a chance de uma noite servir para o lobisomem?

Ele vem na sexta **ou** na lua cheia.

- Sexta: 1 em cada 7 noites, ou 0,143.
- Lua cheia: 3 dias de cada 29,53, ou 0,102.
- Somar 0,143 + 0,102 conta duas vezes a sexta que também é de lua cheia. Essa parte vale 0,143 × 0,102 = 0,015.

`0,143 + 0,102 − 0,015 = 0,230`. Perto de **uma noite em cada quatro**.

A regra se chama **união de dois eventos**: P(A ou B) = P(A) + P(B) − P(A e B). O mesmo erro de contar duas vezes aparece em SQL, quando um JOIN repete linhas antes de um SUM.

### 3. O assobio que mente

Som normal enfraquece com a distância. O da Comadre Fulozinha faz o contrário, como na lenda: forte quer dizer que ela está longe.

```gdscript
static func volume_do_assobio(metros: float) -> float:
	return lerpf(-26.0, 0.0, clampf((metros - 6.0) / 54.0, 0.0, 1.0))
```

1. `(metros - 6) / 54` transforma a faixa de 6 a 60 metros em um número de 0 a 1.
2. `clampf` prende o resultado entre 0 e 1.
3. `lerpf(a, b, t)` anda de `a` até `b`: com t = 0 dá −26 decibéis, com t = 1 dá 0.

| Distância | t | Volume |
|---|---|---|
| 6 m | 0,00 | −26 dB, quase nada |
| 20 m | 0,26 | −19,3 dB |
| 33 m | 0,50 | −13 dB |
| 60 m | 1,00 | 0 dB, volume cheio |

### 4. O redemoinho do Saci

Ele anda com duas ondas de ritmos diferentes, uma para os lados e outra ao longo da rua:

```
x = 1,9 × sen(0,7 × tempo)          z = −3 + 12 × sen(0,19 × tempo)
```

O seno sempre fica entre −1 e 1. Então x nunca passa de 1,9 metro, e o redemoinho nunca entra numa casa. Como os ritmos não combinam, o caminho demora a se repetir e parece acaso.

### 5. O fogo que corre atrás

O fogo anda a 0,9 da sua rapidez, até 5 metros por segundo, e só quando você se mexe. Quatro segundos parado e ele pousa. O jogo premia quem lembra o conselho da lenda: não corra.

## O que é tradição e o que é do jogo

| Ser | Está na fonte | Inventado para o jogo |
|---|---|---|
| Saci | redemoinho, peneira, gorro, perna perdida na capoeira ([Toda Matéria](https://www.todamateria.com.br/saci-perere/)) | a conversa sobre obedecer |
| Caipora | montada em porco-do-mato, fumo ao pé da árvore ([Toda Matéria](https://www.todamateria.com.br/caipora/)) | a conta de 3 moitas e o cipó |
| Fulozinha | nós na crina, mingau ([Toda Matéria](https://www.todamateria.com.br/lendas-regiao-nordeste/)), assobio que engana ([Recanto das Letras](https://www.recantodasletras.com.br/causos/8742963)) | a fita |
| Mula | noite de quinta, tirar o freio ([Toda Matéria](https://www.todamateria.com.br/mula-sem-cabeca/)) | Luzimar e o poço |
| Lobisomem | sétimo filho, pele amarelada, sexta ou lua cheia ([Wikipédia](https://en.wikipedia.org/wiki/Lobishomen)) | Cícero, e a doença por trás da lenda |
| Fogo corredor | nome nordestino e "fique parado" ([Concursos no Brasil](https://www.concursosnobrasil.com/escola/boitata/)) | a cruz sem nome |
| Mãe-d'água | a sereia loira é imagem do século 19 ([Wikipédia](https://en.wikipedia.org/wiki/Iara_(mythology))) | o pente e a queixa da seca |
| Botija | só acha quem sonhou, e em silêncio ([UFRN, citando Cascudo](https://periodicos.ufrn.br/gelne/article/download/32772/18075/120587)) | a velha do sonho, e cavar sem ninguém por perto |

**O amarelão de Cícero tem base histórica.** Em 1866, na Bahia, o médico Otto Wucherer encontrou vermes no intestino de um doente com essa fraqueza ([Fiocruz](https://agencia.fiocruz.br/sites/agencia.fiocruz.br/files/revistaManguinhosMateriaPdf/RM25pag82e83FiodaHistoria.pdf)). Ligar a doença ao lobisomem é ideia do jogo. Como no passo 14, **nada aqui serve como orientação de saúde.**

## Celular

- A vila só pergunta quem deve aparecer duas vezes por segundo, e não 60.
- Cada ser é criado quando chega e apagado quando vai embora.
- Medido no modo celular, um ser acrescenta de 1 a 71 desenhos por imagem. A Caipora é a mais pesada, porque vem montada.
- O limite do projeto é de 1.000 desenhos por imagem, e a praça já vivia perto dele. Conforme quem passa na rua, ela deu de 854 a 998 sem as lendas e de 803 a 1.073 com elas, medido antes de as casas entrarem no jogo. São poucas medidas para separar o efeito das lendas do acaso, mas a praça pode passar um pouco do limite.

Isso conta desenhos. A velocidade no seu celular ainda não foi medida.

## Como testar

```
godot --headless --path . --script res://testes/testar.gd
godot --headless --path . --fixed-fps 60 --script res://testes/jogar_folclore.gd
```

O segundo vive os oito encontros. Para um só, use a variável `SO`. No PowerShell: `$env:SO="mula"`.

As falas novas têm gravação, e cada ser tem a sua própria voz. Como elas são feitas está em [passo-10-as-vozes.md](passo-10-as-vozes.md).

## Para experimentar

1. No papel: 24 de março de 1878 foi domingo. Que dia da semana foi 21 de março?
2. Mude `FOLGA_DA_LUA` para 3 e refaça a conta da seção 2. Quantas noites servem agora?
3. Em `volume_do_assobio`, troque `-26.0` e `0.0` de lugar. O que muda na busca pela Comadre?

## Como acrescentar um ser

1. Em `regras/folclore.gd`, ponha o nome em `IDS`, o item em `TESOUROS` e a condição em `aparece`.
2. Em `vila/seres.gd`, ponha o ponto em `LUGARES` e desenhe o corpo.
3. Em `textos/folclore.json`, copie um bloco inteiro e troque os textos.
4. Em `textos/cultura.json`, escreva a estrofe `viu_nome`, com seis versos.
5. Rode os testes. Eles reclamam se faltar algum pedaço.

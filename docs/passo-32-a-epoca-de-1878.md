# Passo 32: a época de 1878

O jogo se passa no Império, de 1878 em diante. Agora ele tem o **dinheiro**, os **jornais**, o **telégrafo** e doze **objetos** daquele tempo. Cada fato foi procurado numa fonte, e a lista delas está no fim.

![A banca do jornal, a lista de notícias, o telégrafo e a caixa do correio na rua da vila](imagens/epoca.jpg)

| Arquivo | O que faz |
|---|---|
| `regras/dinheiro.gd` | escreve um número como dinheiro do Império |
| `regras/epoca.gd` | decide que notícia já chegou, onde fica cada objeto e como é o código Morse |
| `textos/epoca.json` | as notícias, os anúncios e os textos dos objetos |
| `idiomas/en/epoca.json` | o mesmo em inglês |
| `vila/epoca.gd` | põe tudo na rua e abre os painéis |
| `testes/testar_epoca.gd` | confere as contas e as datas |
| `testes/jogar_epoca.gd` | lê, acha e telegrafa com a vila aberta |

## 1. O dinheiro

Os preços estavam em "moedas". Agora estão em **mil-réis**. Nenhum valor mudou: o que custava 5 moedas custa 5 mil-réis.

| Escreve-se | Lê-se | Vale |
|---|---|---|
| `$020` | um vintém | 20 réis |
| `$100` | um tostão | 100 réis |
| `1$000` | um mil-réis | 1.000 réis |
| `1:000$000` | um conto de réis | 1.000 mil-réis |

O cifrão fica no meio do número. Antes dele estão os mil-réis, e depois, os réis. O jogo guarda só os mil-réis, num número inteiro, e por isso termina sempre em `$000`.

```gdscript
static func escrever(n: int) -> String:
	var sinal := "-" if n < 0 else ""
	var valor := absi(n)
	if valor < CONTO:
		return "%s%d$000" % [sinal, valor]
	return "%s%d:%03d$000" % [sinal, valor / CONTO, valor % CONTO]
```

- **`var sinal := "-" if n < 0 else ""`**: guarda o sinal de menos à parte. Assim o resto da conta só lida com números positivos.
- **`absi(n)`**: o valor absoluto, que é o número sem o sinal. O `i` do fim é de *inteiro*.
- **`if valor < CONTO`**: abaixo de mil, não há conto para separar.
- **`valor / CONTO`**: divisão de inteiros, que joga o resto fora. 1250 / 1000 dá 1.
- **`valor % CONTO`**: o resto dessa divisão. 1250 % 1000 dá 250.
- **`%03d`**: escreve o número com três casas, com zeros na frente. Sem isso, 1005 sairia `1:5$000`, que é outro valor.

Os dois pedaços sempre remontam o número. Para qualquer `n` positivo, `n = 1000 × (n / 1000) + (n % 1000)`. Com 1250: `1000 × 1 + 250`.

Onde a história fala de moedas de metal, como "trinta moedas de prata", a palavra ficou.

## 2. O jornal

Há uma banca com jornais na rua principal de Olho d'Água. São 25 notícias reais, de 1878 a 1885, e cada uma tem duas datas:

- **`fato`**: quando aconteceu. Se a fonte não dá o dia, fica só o ano ou o mês.
- **`chega`**: quando a folha alcança a vila. Esta data é **inventada**, algumas semanas depois do fato, porque o jornal vinha de vapor e depois de burro.

```gdscript
static func chegaram(edicoes: Array, data: int) -> Array:
	var hoje := em_texto(data)
	var lista := edicoes.filter(func(edicao: Dictionary) -> bool: return edicao.chega <= hoje)
	lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.chega > b.chega)
	return lista
```

- **`em_texto(data)`**: o jogo conta os dias com um número. Aqui ele vira texto, como `"1878-08-20"`.
- **`filter(...)`**: passa por todas as notícias e fica só com as que dão verdadeiro.
- **`edicao.chega <= hoje`**: compara dois textos, letra por letra, da esquerda para a direita. Como o ano vem primeiro, depois o mês, depois o dia, e sempre com o mesmo número de casas, a ordem do alfabeto é a ordem do tempo. Com `"20/08/1878"` isso não funcionaria.
- **`sort_custom(...)`**: ordena com a sua própria regra. `a.chega > b.chega` põe a mais nova em cima.

Uma folha não lida tem a marca `●`. A primeira leitura de cada uma treina a oratória em 1 ponto.

Junto ficam os **anúncios**. Quatro deles são brincadeiras com livros da época: Phileas Fogg, o doutor Watson, o emplasto Brás Cubas e a Casa Verde. O jogo avisa que aqueles nomes são de livro.

## 3. Os doze objetos

| Objeto | Onde |
|---|---|
| Prato de moedas | bodega, Olho d'Água |
| Retrato de Dom Pedro II | coletoria, Olho d'Água |
| Pesos do Quebra-Quilos | ferraria, Olho d'Água |
| Carta do padre Ibiapina | perto da capela, Olho d'Água |
| Caixa do correio, com o olho-de-boi | rua principal, Olho d'Água |
| Aparelho de telégrafo | perto da Câmara, Olho d'Água |
| Máquina de costura | armarinho, Pedra Branca |
| Livro do doutor Chernoviz | botica, Pedra Branca |
| Máquina de escrever do padre Azevedo | livraria, Serra Dourada |
| Lasca do Bendegó | ourives, Serra Dourada |
| Lampião de querosene | armazém, Barra das Almas |
| Remédio e termômetro | drogaria, capital |

Cada um entra no **almanaque**, que se lê na banca de jornal. Quem acha os doze ganha 5 de fama, uma vez só.

O que você já viu fica em `Partida.marcas`, com nomes como `epoca_moedas`. É uma lista que o jogo já guarda, então não foi preciso criar variável nova nem mexer nas partidas antigas.

## 4. O telégrafo

O aparelho conta a ligação feita por Dom Pedro II em 1852 e ensina a mandar a palavra BRASIL. Você vê a tabela, o papel vira, e cada letra pede o toque certo entre três.

```gdscript
static func toques(letra: String, vez: int) -> Array[String]:
	var letras: Array = MORSE.keys()
	var onde := letras.find(letra)
	var lista: Array[String] = []
	for passo: int in [0, 1, 3]:
		lista.append(MORSE[letras[(onde + passo) % letras.size()]])
	for i in vez % 3:
		lista.push_back(lista.pop_front())
	return lista
```

- **`MORSE.keys()`**: as seis letras, na ordem da tabela.
- **`[0, 1, 3]`**: o passo 0 é a própria letra. Os passos 1 e 3 são duas vizinhas, as respostas erradas.
- **`% letras.size()`**: quando a conta passa do fim da lista, volta ao começo, como num relógio. Com 6 letras, `(5 + 3) % 6` dá 2.
- **`lista.push_back(lista.pop_front())`**: tira a primeira da fila e põe no fim. Repetir `vez % 3` vezes muda a certa de lugar.

Não há sorteio aqui. Dois jogadores na mesma vila veem a mesma tela.

Desde abril de 1882, quando o cabo do mar já chegou a Fortaleza, dá para mandar notícias suas aos jornais da capital. Custa 2$000, rende 2 de fama e vale uma vez por dia. O fio de Olho d'Água não existe: a vila é inventada, e um estafeta leva o despacho até a estação.

## 5. Como testar

```
ferramentas/rodar_testes.sh testar_epoca jogar_epoca
```

`testar_epoca` recusa uma notícia que chegue antes do fato. `jogar_epoca` confere se cada objeto está num lugar livre, longe de gente, de porta e do caminho do gado, e se de perto o botão é o dele.

## 6. O que é inventado

São invenção do jogo: as datas em que os jornais chegam, a carta do padre Ibiapina, o peso que voltou do rio, a lasca que o ourives jura ser do Bendegó e o que o povo da vila comenta. Nenhuma frase foi posta na boca de uma pessoa real, fora essa carta, que é só um aviso da Casa de Caridade.

## 7. De onde veio cada fato

| Fato | Fonte |
|---|---|
| Telégrafo de 11 de maio de 1852 | [Revista da SBHC](https://rbhciencia.emnuvens.com.br/rsbhc/article/download/144/109/221) |
| Cabo de Portugal ao Recife, 22 de junho de 1874 | [Biblioteca Nacional](https://bndigital.bn.gov.br/?p=50209), [Pesquisa Fapesp](https://revistapesquisa.fapesp.br/o-primeiro-cabo-telegrafico-transatlantico-no-brasil/) |
| Cabo em Fortaleza, 1882, e a chuva | [Revista de História, USP](https://www.revistas.usp.br/revhistoria/article/view/209111) |
| Fonógrafo em São Paulo, 1878 | [artigo na Dialnet](https://dialnet.unirioja.es/descarga/articulo/7268473.pdf) |
| Padre Azevedo | [Pesquisa Fapesp](https://revistapesquisa.fapesp.br/140-anos-de-uma-injustica/) |
| Varíola de 10 de dezembro de 1878 | O Povo, "Mil mortos em 24 horas" |
| O Besouro e José do Patrocínio | Repositório da UFC (Barbalho, 2005), Redalyc 167013397005 |
| Moedas do Império | [World Coins Info](https://worldcoinsinfo.com/world/brazil-reis-coins.html) |
| Luz elétrica, 1879 e 1883 | Pesquisa Fapesp, "Rotas da eletricidade" |
| Revolta do Vintém | Correio Braziliense, Agência Pública |
| Mulheres nos cursos de medicina, 1879 | [Decreto 7.247, art. 24, § 20](https://www2.camara.leg.br/legin/fed/decret/1824-1899/decreto-7247-19-abril-1879-547933-publicacaooriginal-62862-pe.html) |
| Fim da escravidão no Ceará, 25 de março de 1884 | [O Povo](https://www.opovo.com.br/noticias/ceara/data-magna-do-ceara-entenda-o-feriado-do-dia-25-de-marco.html) |
| Padre Ibiapina | [O Povo](https://www.opovo.com.br/noticias/ceara/2025/04/03/amp/conheca-o-padre-cearense-jose-ibiapina-nomeado-veneravel-pelo-vaticano.html) |
| Dom Pedro II e o telefone, 1876 | [Estado de Minas](https://www.em.com.br/emfoco/2026/12/29/d-pedro-ii-pegou-o-telefone-numa-feira-de-1876-e-a-cena-entrou-para-a-historia-do-aparelho/) |
| Termômetro de Allbutt, 1867 | [Wikipédia, em inglês](https://en.wikipedia.org/wiki/Clifford_Allbutt) |
| Joseph Meister, 1885 | [Wikipédia, em inglês](https://en.wikipedia.org/wiki/Joseph_Meister) |
| Robert Koch, 24 de março de 1882 | PBS |
| Jesuíno Brilhante | O Povo (Flávio Paiva) |

Ficaram sem confirmação numa fonte, e por isso o jogo não dá o dia: a morte do padre Azevedo, a emboscada de Jesuíno Brilhante e a formatura das duas médicas. A caixa do correio diz que o olho-de-boi não tinha rosto porque acharam feio carimbar o imperador. É uma explicação muito repetida, e não achei documento da época que a prove.

# Passo 22: três partidas, legendas, visão e idioma

## As três partidas

O menu inicial guarda até três partidas. **Continuar** e **Novo jogo** abrem a mesma tela, com os três lugares:

- tocar numa partida continua a história dela;
- tocar num lugar vazio começa outra;
- **Apagar** só apaga no segundo toque.

Quem já jogava encontra a sua partida no lugar 1, porque o arquivo dela continua o mesmo.

| Código, em `regras/partida.gd` | O que faz |
|---|---|
| `"partida.save" if lugar == 1 else "partida-%d.save" % lugar` | O lugar 1 usa o nome antigo. Os outros são `partida-2.save` e `partida-3.save`. |
| `escolher(lugar)` | Troca a variável `arquivo`. Dali em diante, `guardar()` e `carregar()` usam esse lugar sem saber dos outros. |
| `ultima()` | Compara a hora em que cada arquivo foi escrito e devolve o mais novo. |
| `resumo(lugar)` | Lê só o dia, o dinheiro e a cidade, sem mexer na partida de agora. |

## Legendas

Em Opções, Idioma:

- **Legendas**: todas as falas, ou só o que não tem voz. Se a voz está no mudo, a legenda volta sozinha.
- **Fundo das legendas**: sem fundo, meio escuro ou escuro.
- **Letra das falas**: normal, grande (1,25 vez) ou muito grande (1,5 vez).

`som/som.gd` guarda em `dita` a última fala que tem gravação. `vila/legenda.gd` compara o texto da tela com ela.

## Visão: brilho, contraste e modo daltônico

`menu/filtro.gd` põe um vidro na frente da tela. O programa `menu/filtro.gdshader` roda uma vez para cada ponto dela.
Com tudo no original, o vidro fica escondido e não custa nada.

### O brilho é uma potência

Cada cor é um número de 0 a 1. Multiplicar por 1,3 levaria 0,9 para 1,17, que não existe: o céu viraria uma mancha branca.
Por isso a conta é `cor ^ (1 / brilho)`:

- `0 ^ x = 0`: o preto continua preto;
- `1 ^ x = 1`: o branco continua branco;
- com brilho 1,3, o expoente é `1 / 1,3 ≈ 0,77`, e `0,2 ^ 0,77 ≈ 0,29`: o escuro clareia.

### O contraste é uma distância

`(cor − 0,5) × contraste + 0,5` mede quanto a cor está longe do meio e estica essa distância.
Com contraste 1,2: `0,8` vira `0,3 × 1,2 + 0,5 = 0,86`, e `0,2` vira `−0,3 × 1,2 + 0,5 = 0,14`.

### O modo daltônico é uma matriz e uma sobra

O olho tem três tipos de sensor. Na protanopia falta o do vermelho; na deuteranopia, o do verde; na tritanopia, o do azul.

1. `pow(cor, 2.2)` passa do número da tela para a quantidade de luz.
2. **A matriz** diz o que a pessoa enxerga. Cada linha é uma soma com pesos. Na protanopia, o vermelho visto é
   `0,152 × R + 1,053 × G − 0,205 × B`: quase todo ele vem do verde. Os pesos são de Machado, Oliveira e Fernandes (2009).
3. **A sobra** é `luz − visto`: o que ela não percebe.
4. A sobra vai para as cores que ela percebe: 70% do vermelho perdido passa para o verde e para o azul.
5. `pow(luz, 1 / 2.2)` volta para o número da tela.

Confira a matriz: a soma de cada linha é 1 (`0,152 + 1,053 − 0,205 = 1`). Por isso o cinza e o branco não mudam.

No mapa pequeno, com o modo ligado, o perigo também vira um quadrado. Quem não separa as cores separa as formas.

O modo ajuda a separar cores, mas não foi testado com pessoas daltônicas.

## Idioma

O jogo continua todo escrito em português, inclusive por dentro: as vozes, as chaves e a partida guardada.
A tradução acontece só na hora de mostrar. O Godot pergunta "como se diz isto?" a cada texto, e `regras/idioma.gd` responde.

As traduções ficam em `idiomas/en/`, em arquivos com a frase em português e a frase em inglês:

```json
{
	"E   Falar com {nome}": "E   Talk to {nome}",
	"%d moedas": "%d coins"
}
```

### Para quem escreve um texto novo

1. Escreva em português, como sempre, no arquivo de `textos/` ou no código.
2. Se puder, ponha a tradução em `idiomas/en/<mesmo nome>.json`. O que está no código vai em `telas.json`.
3. Mantenha as lacunas: `{nome}`, `%d` e `%s` têm de aparecer também na tradução.
4. Em `draw_string`, use `tr(texto)`. Label, Button e Label3D traduzem sozinhos.
5. Rode `godot --headless --path . --script res://testes/testar_idioma.gd -- nome_do_arquivo`: ele lista o que falta, pronto para copiar.

Texto sem tradução não quebra nada: aparece em português.

Se a frase muda em inglês quando quem joga é mulher (`my son` vira `my daughter`), a outra versão vai em `idiomas/en_ela/trocas.json`. Ela passa por cima da primeira.

### Como ele acha a frase

O jogo cola textos uns nos outros: a data, o nome de quem fala, um recado, outro recado, a chance entre parênteses.
Por isso `procurar(texto)` tenta vários caminhos, nesta ordem:

| Tentativa | Exemplo |
|---|---|
| A frase inteira | `Novo jogo` → `New game` |
| Um molde com lacunas | `Falar com Dona Zefa` cabe em `Falar com {nome}` |
| Tirar as aspas ou os parênteses de fora | `(Esse sol não ilumina. Ele cobra.)` |
| Linha por linha, e depois frase por frase | Dois avisos colados num texto só |
| Separar quem fala do que foi dito | `Mestre Aniceto: Isso! De novo!` |
| Um molde que aceita várias frases na lacuna | `{nome}: {recado}` |
| Separar o aviso do fim | `Pedir para entrar     (convencer: 40%)` |
| Separar os itens de uma lista | `2 ervas, peneira, relho` |
| Dois nomes juntos | `Filó e Seu Chico` → `Filó and Seu Chico` |

### Como ele escolhe entre dois caminhos

Cada caminho devolve uma tradução e um número: `faltas`, que conta os pedaços que continuaram em português.

1. Se um caminho tem 0 faltas, ele ganha na hora, e os outros nem são tentados.
2. Se todos têm faltas, ganha o que tem menos. É a busca de um mínimo: guarda o melhor até agora e troca quando aparece um menor.

Exemplo: `Milho: faltam 4 dias com água. Está com sede.`

- Separando pelo `:`, sobra `faltam 4 dias com água`, que sozinho ninguém traduziu. Dá 1 falta.
- Separando pelas frases, a primeira cabe num molde e a segunda é conhecida. Dá 0 faltas, e é este que aparece.

### Por que não fica lento

São centenas de moldes, e testar todos a cada texto custaria caro. Três ideias resolvem:

| Ideia | O que faz |
|---|---|
| `por_palavra` | É um índice, como o do fim de um livro. Cada molde é guardado pela sua palavra mais comprida, e só é testado se o texto tem essa palavra |
| `tem_os_fixos` | Antes da busca com lacunas, confere se as partes fixas estão no texto, na ordem certa. Isso é bem mais barato |
| `ditas` e `memoria` | Guardam as respostas, para a mesma frase não ser procurada duas vezes |

Medido em 14.220 textos que apareceram nos testes, sem nada na memória: 0,1 milissegundo por texto, em média, num computador.

## O que falta

As vozes são em português nos dois idiomas, e as legendas mostram o inglês.
A tradução foi feita por IA e ainda não foi revisada por quem tem o inglês como língua materna.

## Para experimentar

1. No papel: com brilho 2, quanto vira a cor 0,25? (`0,25 ^ 0,5`)
2. Some os pesos de cada linha da matriz da tritanopia. Dá 1?
3. Troque o `0.7` do filtro por `0.0` e veja, no modo protanopia, o que acontece com as seis cores da amostra.

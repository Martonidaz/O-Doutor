# Passo 19: os diálogos maiores, linha a linha

Antes, cada conversa era uma fala, uma escolha e um fim. Agora a resposta da pessoa pode puxar outra escolha sua, até três vezes. Quem passa na rua também conversa.

## O que mudou no jogo

| Quem | Antes | Agora |
|---|---|---|
| Juca, Zefa, Inácia, Padre Elias e Coronel Honório | 3 conversas cada, de uma rodada | 7 cada, quase todas de duas ou três rodadas |
| Irmã Celeste e Salustiano | só o trato do dia | o trato e mais 4 conversas |
| Nicolau | só a banca | a banca e 3 conversas, no botão "Puxar um assunto sério" |
| Faísca | uma frase | 2 conversas, depois dos recados do dia |
| Quem passa, o feirante, o menino e o guarda | uma frase | 2 conversas para cada voz |

São 66 conversas e 519 falas, todas com voz. Cada pessoa tem uma conversa por dia. Depois dela, volta às frases curtas.

As conversas dos principais andam com a história: a do relógio parado do coronel só abre depois do bode, e a da filha de Salustiano só abre depois da vacina. Algumas lembram do que você fez. Se você vendeu água no lugar da vacina, Inácia chega com as contas na mão.

## O que é verdade e o que é do jogo

- **Maria Estrela:** Maria Augusta Generoso Estrela foi estudar medicina em Nova York, era mais nova do que a faculdade aceitava, defendeu o seu caso diante da comissão e entrou em 1876. No Brasil, o ensino superior só se abriu às mulheres em 1879 ([biografia](https://en.wikipedia.org/wiki/Maria_Augusta_Generoso_Estrela), [Pesquisa Fapesp](https://revistapesquisa.fapesp.br/uma-longa-jornada/)).
- **O Amazonas:** retirantes do Ceará foram de navio para o Amazonas durante a seca, com passagens dadas pelo governo ([Barboza, 2015](https://www.scielo.br/j/rbh/a/HHtgr7H83cgfjWqdbbwQ67k/?lang=pt)).
- **É invenção do jogo:** todo o resto, inclusive os números que as pessoas dizem.

## Como uma conversa é escrita

Em `textos/conversas.json`:

```json
{
  "depois_de": "cena_bode",
  "fala": "O senhor reparou no meu relógio, doutor?",
  "respostas": [
    {
      "texto": "\"Por que o senhor não manda consertar?\"",
      "fim": "\"Porque não está quebrado.\"",
      "respostas": [
        { "texto": "Ficar em silêncio com ele", "fim": "...", "honra": 3 }
      ]
    }
  ]
}
```

| Campo | O que faz |
|---|---|
| `depois_de` | A cena da história que precisa ter acontecido. Sem ele, a conversa já está aberta. |
| `lembra` | Outros começos para a mesma conversa. Vale o primeiro cujo `se` você já viveu. |
| `respostas`, dentro de uma resposta | A rodada seguinte. Sem ele, a conversa acaba ali. |
| `falha` | O que acontece se você não convencer. Também pode ter a sua própria rodada seguinte. |
| `intimidar` | A resposta mete medo em vez de convencer. Usa a sua habilidade de intimidação, custa honra e também tem `falha`. |
| `se` e `se_nao` | A resposta só aparece com aquela marca, ou só sem ela. |

Uma resposta guarda respostas, que guardam respostas. Essa forma se chama **árvore**: um tronco que se divide em galhos, e cada galho em outros.

## A matemática, do zero: por que três rodadas

Se cada rodada tem 3 respostas e todas continuam, o número de falas **multiplica** por 3 a cada rodada:

```
1ª rodada: 3
2ª rodada: 3 × 3 = 9
3ª rodada: 3 × 3 × 3 = 27
total: 3 + 9 + 27 = 39 falas para uma conversa só
```

Com quatro rodadas seriam 39 + 81 = 120. É o mesmo crescimento da peste do passo 16. Por isso os galhos aqui são **podados**: só continuam os que têm mais a dizer. São 519 falas em 66 conversas, e 519 ÷ 66 ≈ 8 falas por conversa, em vez de 39.

## O código, linha a linha

### `regras/partida.gd`

```gdscript
func proxima_conversa(quem: String, lista: Array) -> Dictionary:
	var i: int = conversas.get(quem, 0)
	if quem in feito_hoje or i >= lista.size():
		return {}
	return lista[i] if not lista[i].has("depois_de") or lista[i].depois_de in marcas else {}
```

1. `i` é quantas conversas você já teve com a pessoa. Como a contagem de listas começa no 0, esse também é o número da próxima.
2. Se já houve conversa hoje, ou se a lista acabou, devolve um dicionário vazio, que quer dizer "nenhuma".
3. Na última linha, a conversa vale se não espera cena nenhuma **ou** se a cena já está nas suas marcas.

```gdscript
	var primeira := not quem in feito_hoje
	if primeira:
		feito_hoje.append(quem)
		conversas[quem] = conversas.get(quem, 0) + 1
```

`responder` é chamada a cada rodada, mas a conversa só pode contar uma vez. Na primeira resposta a pessoa ainda não está em `feito_hoje`, então conta. Nas seguintes ela já está, e o `if` não entra.

### `vila/vila.gd`

```gdscript
func responder(quem: String, resposta: Dictionary) -> void:
	var efeito := Partida.responder(quem, resposta)
	...
	var segue: Array = efeito.get("respostas", [])
	mostrar_rodada(quem, efeito.fim, segue, ...)
```

1. `efeito` é a própria resposta, ou a `falha` dela se você não convenceu.
2. `segue` é a rodada seguinte. Se não houver, é uma lista vazia.
3. `mostrar_rodada` põe um botão para cada resposta, e cada botão chama `responder` de novo. As duas funções se chamam em roda até a lista vir vazia. É assim que se anda numa árvore: do tronco até a ponta de um galho.

| Função | O que faz |
|---|---|
| `tem_conversa` | Diz se há uma conversa inteira para hoje. Senão, a pessoa diz só uma frase. |
| `corpo_de` | Quem anda na rua tem um corpo que esbarra e, dentro, o boneco. Os gestos precisam do boneco. |
| `chamado` | O nome no alto do painel. Quem passa é "Um homem" ou "Uma mulher". |

### As vozes

No fim de uma conversa, o que está entre aspas é da pessoa. Às vezes, porém, quem fala é Bento, ou alguém que passa. A lista `aspas_de_outro`, em `ferramentas/vozes.json`, diz de quem é cada uma dessas frases.

## Conferir você mesmo

```
godot --headless --path . --script res://testes/testar.gd
godot --headless --path . --fixed-fps 60 --script res://testes/jogar_conversas.gd
```

O primeiro entra em todos os galhos e confere vozes, marcas e a ordem da história. O segundo conversa com Juca, com quem passa e com Nicolau pelos botões, e mede se cada rodada cabe na tela.

## Para experimentar

1. Escreva uma terceira conversa para `"o guarda"`, com duas rodadas. Rode o primeiro teste: ele vai dizer quais falas ainda não têm voz.
2. Numa árvore com 2 respostas por rodada e 4 rodadas, quantas falas há? Some 2 + 4 + 8 + 16 e confira com a fórmula 2⁵ − 2.

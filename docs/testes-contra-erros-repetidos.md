# Testes contra erros repetidos

Cada erro já consertado vira um teste. Se ele voltar, o teste falha no pull request, antes de chegar ao jogo.
O nome disso é **teste de regressão**: regredir é voltar atrás.

## O que um teste impede, e o que não impede

| Problema | O teste impede? | O que resolve |
|---|---|---|
| Duas pessoas mudam a mesma linha, e o Git não sabe qual vale (conflito) | Não | Mexer em linhas e arquivos diferentes, e juntar cedo |
| O conflito é resolvido errado: uma fala some, uma função fica dobrada | Sim | `testar_repetidos.gd` |
| Não há conflito, mas as duas mudanças não combinam: dois moradores no mesmo lugar | Sim | `testar_repetidos.gd` e `jogar_repetidos.gd` |
| Um erro consertado volta | Sim, se o conserto tem teste | Todos os de `testes/` |

O terceiro caso é o mais traiçoeiro, porque o Git junta tudo sem avisar nada.

### De onde vêm os conflitos

Os pull requests 73, 74, 76 e 77 estavam em conflito com a `main` nestes arquivos:

| Arquivo | Em quantos dos 4 |
|---|---|
| `README.md` | 4 |
| `regras/partida.gd` | 4 |
| `vila/vila.gd` | 3 |
| `testes/testar.gd` | 1 |
| `menu/menu.gd` e `menu/menu.tscn` | 1 |

A causa se repete: cada novidade acrescenta uma linha **no fim da mesma lista**, como `GUARDADOS`. Duas
linhas novas no mesmo ponto são sempre um conflito, mesmo que não tenham nada a ver uma com a outra. Três hábitos reduzem isso:

- Teste novo vai num arquivo novo em `testes/`. O executor o encontra pelo nome, sem lista para editar.
- Linha nova numa lista entra perto do assunto dela, e não no fim.
- O texto longo da novidade fica em `docs/`, e o `README.md` só muda quando é preciso.

## Rodar

```bash
ferramentas/rodar_testes.sh                          # todos
ferramentas/rodar_testes.sh testar_repetidos         # só um, em poucos segundos
```

É um script de Bash. No Windows, use o Git Bash, que vem com o Git, e diga onde está o Godot:
`GODOT=/c/caminho/do/godot.exe ferramentas/rodar_testes.sh`.

No GitHub, `.github/workflows/testes.yml` roda tudo em cada pull request que mexe no jogo. Ele testa o pull request
**já somado à `main`**. Enquanto houver conflito, o GitHub não consegue fazer essa soma, e os testes não rodam.

## Os testes de regras: `testes/testar_repetidos.gd`

| Teste | O erro que ele pega |
|---|---|
| nenhum arquivo tem marca de conflito | sobrou um `<<<<<<<` |
| todo script compila | a mesma função veio dos dois lados |
| nenhuma chave se repete | uma fala apagou a outra, em silêncio |
| cada tecla faz uma coisa só | duas novidades escolheram a mesma tecla |
| nenhum texto fala de tecla | o celular mandava apertar Espaço |
| toda variável da partida é guardada | o jogador perde algo ao fechar o jogo |
| partida nova não herda nada | a partida anterior vaza para a nova |
| ninguém fica no lugar de outro | um barra o outro, ou toma a vez na tecla E |
| ninguém nem mato no caminho da boiada | a fila de bois para |
| o bezerro não some dentro da Câmara | não dava para buscá-lo |

### Chave repetida, linha a linha

O JSON aceita `{"a": 1, "a": 2}` e fica calado com o último valor. Por isso é preciso ler o texto cru:

```gdscript
	var pilha: Array[Dictionary] = []
	for achado in RegEx.create_from_string('("(?:[^"\\\\]|\\\\.)*")(\\s*:)?|[{}]').search_all(texto):
		var pedaco := achado.get_string()
		if pedaco == "{":
			pilha.push_back({})
		elif pedaco == "}":
			pilha.pop_back()
		elif achado.get_string(2) != "":
			var chave := achado.get_string(1)
			if pilha[-1].has(chave):
				repetidas.append(chave)
			pilha[-1][chave] = true
```

- **`pilha`:** uma lista em que só se mexe na ponta. Ela lembra dentro de quais `{` estamos.
- **A expressão do `RegEx`:** acha três coisas: um texto entre aspas, um texto seguido de dois-pontos, ou uma chave `{` ou `}`.
  Um `{` dentro das aspas já foi engolido pelo primeiro caso, e não confunde a conta.
- **`push_back({})`:** abriu um objeto. Começa uma lista de nomes vazia para ele.
- **`pop_back()`:** fechou. Joga fora a lista dele e volta para a do objeto de fora.
- **`get_string(2) != ""`:** havia dois-pontos depois, então é o nome de um campo, e não uma fala.
- **`pilha[-1].has(chave)`:** `-1` é o último da lista, o objeto de agora. Se o nome já estava lá, é repetido.

Cada `{` ou nome é visto uma vez só. Dobrar o arquivo dobra o tempo: é um algoritmo **linear**, O(n).

### A distância entre duas pessoas

Pitágoras: entre (x₁, z₁) e (x₂, z₂), a distância é √((x₁ − x₂)² + (z₁ − z₂)²).

Este teste achou um erro novo no primeiro dia. A lavradora dos gafanhotos estava em (−3,2; 17,9), e a placa dos caminhos,
que veio de outro pull request, em (−3,8; 18,7):

- diferença em x: −3,2 − (−3,8) = 0,6, e 0,6² = 0,36
- diferença em z: 17,9 − 18,7 = −0,8, e (−0,8)² = 0,64
- √(0,36 + 0,64) = √1 = **1 metro**, menos que o 1,5 exigido

Para comparar todos com todos, `i` anda pela lista e `j` começa em `i + 1`, para não comparar ninguém consigo mesmo nem
repetir o par. Com n lugares são n × (n − 1) ÷ 2 pares: 10 lugares dão 45.

### Partida nova não herda nada, linha a linha

```gdscript
	for nome: String in regras.GUARDADOS:
		suja.set(nome, sujar(suja.get(nome)))
	suja.comecar()
	conferir("partida nova não herda nada da anterior", regras.GUARDADOS.filter(func(nome: String) -> bool:
		return not nome in ["fila", "semente"] and suja.get(nome) != limpa.get(nome)))
```

- **`for nome in GUARDADOS`:** passa por tudo o que a partida guarda. Variável nova entra no teste sozinha.
- **`sujar`:** estraga o valor: soma 7 ao número, põe "sujo" na lista.
- **`suja.comecar()`:** começa de novo. Isto deveria limpar tudo.
- **`filter`:** fica só com os nomes que continuaram diferentes de uma partida limpa. Lista vazia quer dizer que passou.
- **`fila` e `semente`:** ficam de fora porque são sorteadas, e duas partidas nunca têm as mesmas.

## Os testes da rua: `testes/jogar_repetidos.gd`

Estes abrem a vila de verdade. Cobrem consertos que tinham sido feitos sem teste: o par que perdia o passo no forró, a criança
dentro do cavalo, a cena sem data que nunca chegava e quem aparece em dois lugares.

Para este último, o jogo abre uma manhã com cada um dos 20 doentes e mais seis noites. Cada boneco à vista é reconhecido
por sete medidas do corpo, como altura e nariz, que vêm da ficha e não mudam com a roupa. Duas vezes a mesma pessoa é falha.

## Quem testa o teste

Um teste que nunca falha não prova nada. Cada verificação nova foi provada assim: pôr o erro de volta numa cópia do jogo e
ver o teste falhar. Isso se chama **teste de mutação**. Faça o mesmo com o próximo:

1. Escreva o teste **antes** do conserto e veja falhar.
2. Conserte e veja passar.
3. Guarde os dois no mesmo commit.

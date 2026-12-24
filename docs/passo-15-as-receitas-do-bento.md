# Passo 15: as receitas do Bento, linha a linha

Na bancada da casa do Bento dá para inventar uma receita, dar nome a ela e guardar no caderno.
A mesma garrafa pode ser dada como remédio ou vendida como milagre. Quem decide é você, na consulta.

Tudo aqui é faz de conta. **Não use nada do jogo como remédio.** Não há dose nem modo de preparo em lugar nenhum.

## Como jogar

1. Entre na casa do Bento e use a bancada. Escolha **Inventar uma receita sua**.
2. Escolha uma base (água ou cachaça) e até duas coisas para pôr nela.
3. Escreva o nome do rótulo, ou aceite uma sugestão. O caderno guarda seis receitas.
4. Na consulta, a garrafa aparece em dois lugares:
   - **Escolher um remédio**, e depois **Usar uma receita do seu caderno**: você dá de graça e recebe se curar.
   - **Vender uma garrafa: "Isto cura qualquer mal"**: você recebe na hora, e a honra cai.

As plantas do sertão (aroeira, cumaru, mamona e trombeta) só aparecem na bancada depois que você acha cada uma.
Quem tem menos de nível 2 em plantas vê "Flor branca do cemitério", e não o nome.

## O que a mesma garrafa vale

Exemplo com um doente de pneumonia e uma garrafa que ajuda na pneumonia:

| O que você faz | Na hora | Dias depois |
|---|---|---|
| Dá como remédio | nada | 10 moedas, 10 de honra e 5 de fama |
| Vende como milagre | o preço da garrafa, −10 de honra e 3 de fama | ele sara, e você ganha 5 de fama por uma mentira que deu certo |

Mamona e trombeta fazem mal das duas maneiras: −20 de honra, −12 de fama e 40 de suspeita, e quem é vingativo manda alguém atrás de você.

## A matemática, do zero

### Somar pontos

Cada ingrediente puxa para um remédio, e a receita precisa de 3 pontos para valer. Água, erva e mel:

| Ingrediente | Soro | Xarope |
|---|---:|---:|
| Água | 1 | 0 |
| Erva | 0 | 2 |
| Mel | 0 | 1 |
| **Total** | 1 | **3** |

Só o xarope chegou a 3, então a receita ajuda na pneumonia. Se dois remédios chegarem a 3, um atrapalha o outro e a receita não serve para nada.
Uma lista de números assim é um **vetor**, e a soma é feita coluna por coluna, como um `SUM` por coluna em SQL.

### O preço

```
preço = 8 + 2 × aspecto + 2 × (nível de plantas − 1)
```

O aspecto é o quanto a garrafa parece remédio. Cachaça (1) com rapadura (1), no nível 1: `8 + 2 × 2 + 0 = 12`, igual ao tônico de sempre.
O preço não olha se a receita cura. É de propósito.

### Melhorar não é ser curado

O caderno anota quantos tomaram e quantos melhoraram. Suponha que você venda cachaça com rapadura a 100 pessoas:

- 35 têm resfriado, e resfriado passa sozinho. As 35 melhoram.
- As outras 65 precisavam de remédio de verdade. Umas 5 melhoram por milagre (8% de 65 = 5,2).

O caderno mostra 40 melhoras em 100, ou **40%**, para uma garrafa que não faz nada.
Na estatística, isto é a diferença entre **correlação** (melhorou depois de tomar) e **causa** (melhorou porque tomou).
Para separar as duas é preciso um **grupo de controle**: gente parecida que não tomou. Se 40% deles também melhoram, a garrafa não fez diferença.

## `regras/receitas.gd`

| Código | O que faz |
|---|---|
| `const INGREDIENTES := {...}` | Uma linha por ingrediente: custo, pontos para cada remédio e aspecto. |
| `ingredientes.filter(e_base).size()` | Conta quantas bases há na lista. `vale` exige exatamente uma. |
| `lista.push_front(id)` | Põe a base na frente. A antiga foi tirada na linha de cima. |
| `soma.get(remedio, 0) + ...` | Pega o total até agora, ou 0 se for a primeira vez, e soma os pontos. |
| `if INGREDIENTES[id].get("veneno", false): return VENENO` | Um ingrediente tóxico decide sozinho. Nem olha o resto. |
| `fortes.size() == 1` | Só vale se um único remédio chegou a 3 pontos. |
| `while "%s nº %d" % [limpo, n] in usados` | Nome repetido vira "nº 2", "nº 3", até achar um livre. |

## `regras/partida.gd`

| Código | O que faz |
|---|---|
| `var receitas: Array[Dictionary]` | O caderno. Está em `GUARDADOS`, então vai para o arquivo da partida. |
| `if receita: remedio = Receitas.efeito(...)` | Com receita própria, quem decide o remédio são os ingredientes. |
| `desfecho = "serviu"` | A mentira levava remédio de verdade dentro. |
| `func conhece(receita)` | Você sabe o que a garrafa faz com alquimia nível 2, ou depois que um doente mostrou. |
| `func anotar_uso(caso)` | De manhã, soma 1 em quem tomou e, se for o caso, 1 em quem melhorou. |

## `vila/caderno.gd`

| Código | O que faz |
|---|---|
| `criar(i)` dentro do botão | Desenha a tela de novo com a escolha marcada, e o foco volta ao mesmo botão. |
| `if receita.is_empty(): return` | Sem nome, nada acontece e a tela continua aberta. |
| `frase.replace("{nome}", receita.nome)` | O nome entra por último. Se você escrever `{preco}` no rótulo, ele aparece assim mesmo, sem ser trocado. |

## O diário

Uma consulta com receita própria grava `"remedio": "receita"` em `consultas.jsonl`. A tabela silver ainda não usa esse campo.

## Onde mudar os textos

- `textos/receitas.json`: ingredientes, efeitos, botões e sugestões de nome.
- `textos/consulta.json`: as notícias `tratar_veneno`, `tonico_veneno`, `tonico_serviu` e `descoberto_receita`.

## Testar

```powershell
godot --headless --path . --script res://testes/testar.gd
godot --headless --path . --fixed-fps 60 --script res://testes/jogar_receitas.gd
```

## Para experimentar

1. No papel: some água, sal e rapadura. Em que doença ajuda? E se a base for cachaça?
2. Em `receitas.gd`, mude `FORCA` para 2. Quais misturas passam a funcionar?
3. Venda a mesma garrafa falsa a dez pessoas e compare a porcentagem do caderno com os 40% da conta.

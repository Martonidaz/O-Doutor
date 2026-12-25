# Passo 19: afinidade, conversas vivas e o que cada um sente, linha a linha

Antes, uma conversa era passo e espera: a câmera chegava, a pessoa falava, você apertava um botão e esperava de novo.
Agora você responde na hora que quiser, cala, mente ou vai embora no meio. E quem gosta ou não gosta de você faz
alguma coisa por isso, sem você apertar nada.

## O que mudou ao jogar

- **A conversa abre na hora.** A câmera anda enquanto a pessoa fala. As teclas de 1 a 9 respondem.
- **Esc encerra no meio.** Você já sai andando, e a última frase vem atrás. O assunto fica esperando por você.
- **A barra é a paciência.** Se ela acaba, é como se você tivesse ficado calado, e a pessoa repara. Em Opções, Textos, dá para escolher que elas esperem o tempo todo.
- **Quatro jeitos de falar:** convencer, mentir, intimidar e ignorar. Uma mentira que cola pode aparecer dias depois.
- **Amigo ajuda.** A partir de 45 de afinidade você pede ervas, moedas ou proteção, e a pessoa conta o que a preocupa. São oito missões de amizade novas.
- **Quem não quer ver você** só ouve uma desculpa.
- **Quem sente vem até você.** Um traz cuscuz, outro deixa gorjeta, outro atira uma pedra.
- **No menu,** a lista Gente mostra os seus amigos e os seus desafetos. No minimapa, quem vem é um ponto verde ou vermelho.

## A matemática, do zero

### 1. A afinidade é um número numa régua

Cada pessoa guarda um número de −100 a 100. Zero é "não sei quem é". A régua tem cinco pedaços:

| Afinidade | Degrau |
|---|---|
| de −100 a −16 | inimigo |
| de −15 a 14 | estranho |
| de 15 a 44 | conhecido |
| de 45 a 74 | amigo |
| de 75 a 100 | compadre |

Cada pedaço é um **intervalo**. Para achar o degrau, o código anda do pior ao melhor e guarda o último que coube:

```gdscript
static func nivel(intimidade: int) -> String:
	var degrau := "inimigo"            # começa no pior
	for nome: String in DEGRAUS:       # passa por todos, em ordem
		if intimidade >= DEGRAUS[nome]:  # o número alcança o começo deste?
			degrau = nome                # então é pelo menos este
	return degrau
```

Com 50: passa de −100, −15, 15 e 45, e não passa de 75. O último que coube foi `amigo`.

### 2. A chance de cada jeito

`fala` é a sua chance de convencer, que vem da persuasão, da fama e da honra. `medo` é a de intimidar.

```
convencer = fala + afinidade ÷ 5
mentir    = fala + afinidade ÷ 10
intimidar = medo − afinidade ÷ 5     (só se a afinidade for positiva)
```

Com `fala` 45, `medo` 25 e um amigo de afinidade 50:

```
convencer = 45 + 50 ÷ 5  = 45 + 10 = 55
mentir    = 45 + 50 ÷ 10 = 45 + 5  = 50
intimidar = 25 − 50 ÷ 5  = 25 − 10 = 15
```

Dividir por 5 é um **peso**: diz quanto a afinidade manda na conta. Na mentira ela pesa metade, porque um amigo
conhece você melhor. Na intimidação o sinal vira, porque amigo não tem medo de amigo. No fim, `clampi(conta, 5, 95)`
prende o resultado entre 5 e 95: nada é certo, e nada é impossível.

### 3. Vale a pena mentir? O valor esperado

Uma mentira que cola soma 4 de afinidade. A que não cola tira 10. Com 50 em cada 100 de chance, a média de muitas
tentativas é:

```
0,50 × 4 + 0,50 × (−10) = 2 − 5 = −3
```

Isso se chama **valor esperado**: cada resultado vezes a sua chance, tudo somado. Para empatar, é preciso achar a
chance `p` em que a soma dá zero:

```
4p − 10(1 − p) = 0
4p − 10 + 10p  = 0
14p = 10
p   = 0,714...
```

Só acima de 71% a mentira compensa pela afinidade, e ainda falta contar o risco de aparecer depois, que tira 25.

### 4. A paciência

```
segundos = 12 + letras ÷ 15 + afinidade ÷ 10     (entre 10 e 40)
```

Uma frase de 90 letras dita por um amigo de 50 dá `12 + 6 + 5 = 23` segundos, contados depois que ele acaba de falar.
A barra mostra a **fração** que sobra: `espera ÷ espera_toda`. Com 23 segundos no total e 11,5 restando, a barra está em 0,5.

### 5. O sentimento é uma escada de perguntas

Em `regras/sentimentos.gd`, a primeira pergunta com resposta "sim" decide:

| Ordem | Pergunta | Sentimento |
|---:|---|---|
| 1 | Afinidade −75 ou menos, e é vingativo? | quer matar |
| 2 | −45 ou menos? | odeia |
| 3 | menor que −15? | raiva |
| 4 | É invejoso, não é seu amigo, e você tem 70 de fama ou 80 moedas? | inveja |
| 5 | menor que 15? | ignora |
| 6 | A sua honra é 30 ou mais? | admira |
| 7 | nenhuma das anteriores | gosta |

A ordem importa. Salustiano com 20 de afinidade gostaria de você na pergunta 7. Com 80 moedas no seu bolso, ele
para na 4 e sente inveja. Com 45 de afinidade, vira amigo e a inveja some.

Note o `e` e o `ou` da pergunta 4: `invejoso E não amigo E (fama OU dinheiro)`. Os parênteses fazem o `ou` ser
resolvido primeiro, como a soma dentro de parênteses numa conta.

### 6. A gorjeta

```
moedas = 2 + piso(honra ÷ 25)
```

**Piso** é jogar fora o que vem depois da vírgula. Com 60 de honra, `60 ÷ 25 = 2,4`, o piso é 2, e a gorjeta é 4.

### 7. O costume de cada um: resto da divisão

Quem gosta de você tem quatro costumes possíveis. Dona Rita traz comida sempre, e não um dia comida e outro dia
ervas. Para escolher sem sortear, o código soma o número de cada letra do nome e fica com o **resto** da divisão por 4:

```
R = 82, i = 105, t = 116, a = 97
82 + 105 + 116 + 97 = 400
400 ÷ 4 = 100, resto 0      → o costume número 0, o cuscuz
```

O resto de uma divisão por 4 é sempre 0, 1, 2 ou 3, exatamente as posições da lista. A mesma ideia divide linhas
entre partições no Databricks: soma ou embaralha a chave, e o resto diz para qual partição ela vai. O programa que
grava as vozes repete a conta e grava só a frase que cada pessoa vai mesmo dizer.

## O código, linha a linha

### Quem vem: `Partida.quem_quer_vir`

```gdscript
if feito_hoje.filter(...começa com "veio:"...).size() >= Sentimentos.VISITAS_POR_DIA:
	return lista                     # três visitas por dia bastam
for quem in intimidade.keys() + ...: # todo mundo que já tem um número, e os invejosos
	if not "veio:" + quem in feito_hoje   # ainda não veio hoje
		and not quem in fieis              # o devoto já anda atrás de você
		and not quem in inimigos           # este já mandou alguém
		and not sentimento(quem) in ["ignora", "quer_matar"]:
		lista.append(quem)
lista.sort_custom(...absi(a) > absi(b)...)  # do sentimento mais forte ao mais fraco
```

`absi` é o **valor absoluto**, a distância até o zero. −50 e 50 são igualmente fortes, um para cada lado.

### Como vem: `vila/sentimentos.gd`

1. `_process` conta os segundos só enquanto `livre()` é verdade: na rua, a pé, sem conversa, briga nem cena.
2. `escolher` pega o primeiro da lista que está em casa, ou que está na rua a menos de 4 metros de você.
3. `mandar` põe a pessoa na porta, e `visitar`, em `vila/gente.gd`, faz ela andar até ficar a 1,9 metro.
4. `demonstrar` aplica o efeito, mostra o aviso e diz a frase. O seu controle não é travado em nenhum momento.
5. Bater em quem vinha falar tira 30 de afinidade.

### Quem quer matar: `Partida.jurar_de_morte`

De noite, no máximo um inimigo entra em `inimigos`. De manhã o jogo avisa, e o capanga dele aparece na rua, com a
briga do passo 18. Se ele perdoa você, ou se você cai, `fazer_as_pazes` sobe a afinidade para −40. Isso cai na
pergunta 3: ele continua com raiva, mas para de mandar gente. Sem essa linha, ele juraria de novo toda noite.

### A conversa que se encerra: `vila/prosa.gd`

- `assunto` abre o painel já e chama `aproximar` **sem** `await`. `await` quer dizer "espere acabar". Sem ele, a câmera anda e o painel funciona ao mesmo tempo. Foi isso que tirou o passo e espera.
- `rodada` mostra uma fala e as respostas. Se a resposta escolhida traz outra lista dentro dela, vem outra rodada, como explica o passo dos diálogos maiores.
- `deixar` é o botão de ir embora. Antes da primeira resposta, ele não marca o assunto como gasto.
- `ignorar` é o silêncio. Ele marca o assunto e tira 4 de afinidade, mas só na primeira rodada: depois dela você já respondeu alguma coisa.
- `despedir_falando` devolve o controle primeiro e só depois diz a última frase.

## Para mudar

- **As falas e os efeitos:** `textos/sentimentos.json` e `textos/prosas.json`. Depois rode `python3 ferramentas/gerar_vozes.py`.
- **Os limites:** as constantes no começo de `regras/sentimentos.gd` e de `regras/prosa.gd`.
- **Os testes:** `testes/testar.gd` confere as contas, e `testes/jogar_prosa.gd` joga as conversas de verdade.

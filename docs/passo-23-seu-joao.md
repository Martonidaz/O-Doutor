# Passo 23: Seu João, que nunca acaba uma história

Seu João tem um tamborete, um vidrinho vazio no pescoço e uma resposta para tudo. Ele está no jogo para contar mentiras tão grandes que dá gosto acreditar. Você decide o que faz com elas: acredita, aumenta ou desmascara. Tudo tem voz.

Se você ainda não jogou, leia só até "Como a amizade anda". Depois disso o texto conta o segredo dele e o final.

## Como a amizade anda

Cada história começa com uma chamada na rua ("O senhor sabe nadar no seco?") e corre em rodadas, com a pergunta que ele mais gosta de ouvir: "E depois?".

| O que você faz | Afinidade | O que mais acontece |
|---|---|---|
| Responde a primeira vez no dia | +6 | é a regra de todas as conversas |
| Acredita | +4 | |
| Aumenta a história | +6 | na terceira vez, você aprende a contar |
| Desmascara | −14 | ele fica dias sem contar nada |
| Pergunta "E depois, Seu João?" quando ele está magoado | +5 | a história volta no dia seguinte |
| Pede desculpa pela história que era verdade | +20 | só aparece para quem duvidou dela |

Quem já é conhecido dele (15 de afinidade) encontra Seu João em todas as cidades. Ele sempre chegou antes, e sempre tem uma explicação.

Ele também comenta cada capítulo da história, do jeito dele, traz peixe já salgado, espalha seus feitos na praça e, se for compadre, despista os soldados.

## O que é fato e o que é invenção

Quase tudo é mentira, e esse é o assunto. Duas coisas são verdade:

- **Os camelos.** Catorze camelos vindos da Argélia desembarcaram em Fortaleza em 1859, para carregar carga no sertão. O povo olhou de longe, e o plano não vingou. [Diário do Nordeste](https://diariodonordeste.verdesmares.com.br/verso/camelos-ja-desembarcaram-no-ceara-para-substituir-mulas-conheca-detalhes-dessa-expedicao-cientifica-1.3148361) e [Pesquisa FAPESP](https://revistapesquisa.fapesp.br/wp-content/uploads/2018/12/090-093_Memoria_274.pdf). É a única história sem prova que ele conta, e a única que ninguém acredita.
- **A seca de 1845** aconteceu no Ceará. Seu João e a família dele são inventados.

As histórias foram escritas para este jogo.

## O segredo e o final

O vidrinho já foi água, espirro, sombra e suspiro. Quem chega a amigo ouve para quem ele era: Rosa, a filha, que na seca de 45 pedia a história da canoa para esquecer a fome. Ele nunca contou o fim a ninguém.

Em 1885, se ele for seu compadre e você souber de Rosa, um homem armado chega à procura de um doutor que "fala bonito e mente muito bem". Seu João diz que é ele. O que você faz decide se ele vive:

1. **Calar.** Ele acaba a história, e morre no seu lugar.
2. **Dizer a verdade.** Se você convence, a vila inteira vira doutor. Se não, ele corre na frente do tiro.
3. **Contar uma história.** Só para quem aumentou três: ninguém atira antes de saber o fim.

Se ele morre, sobram o tamborete e o chapéu. Sente nele.

## A matemática, do zero

### 1. Quantas histórias para virar compadre

Compadre é 75 de afinidade. Uma história ouvida e acreditada vale 6 + 4 = 10. Chame de `h` o número de histórias:

```
10 × h ≥ 75
h ≥ 75 ÷ 10
h ≥ 7,5
```

Não existe meia história, então arredondamos para cima: **8**. Há 11 no total, e sobram 3 de folga.

### 2. Quanto custa desmascarar uma vez

Se você desmascara no fim da conversa, já tinha ganhado os 6 da primeira resposta: 6 − 14 = −8. Acreditando, teria ganhado 10. A diferença é o preço de verdade:

```
10 − (−8) = 10 + 8 = 18
```

Quase duas histórias. Isso se chama **custo de oportunidade**: não basta olhar o que você perdeu, é preciso somar o que deixou de ganhar.

### 3. O silêncio que dobra

Os dias de silêncio são uma **progressão geométrica**: cada número é o anterior vezes 2.

```
vez 1: 2¹ = 2 dias
vez 2: 2² = 2 × 2 = 4 dias
vez 3: 2³ = 2 × 2 × 2 = 8 dias
vez 4: 2⁴ = 16, mas o teto é 8
```

Por que um teto? Sem ele, a quinta vez daria 32 dias, mais do que o jogo inteiro. Quem dobra cresce depressa: é a mesma conta dos juros compostos e da peste do passo 9.

## O código, linha a linha

As contas estão em `regras/contador.gd`:

```gdscript
static func silencio(vezes: int) -> int:
	return mini(int(pow(2, vezes)), MAIOR_SILENCIO) if vezes > 0 else 0
```

1. `static func` é uma função que não guarda nada: a mesma entrada dá sempre a mesma saída. Por isso dá para testar sem abrir o jogo.
2. `pow(2, vezes)` é 2 elevado a `vezes`. O resultado é um número com vírgula, e `int(...)` tira a vírgula.
3. `mini(a, b)` devolve o menor dos dois. É ele que faz o teto.
4. `if vezes > 0 else 0` cuida de quem nunca desmascarou. Sem isso, `pow(2, 0)` daria 1, e ele se calaria um dia à toa: todo número elevado a zero é 1.

```gdscript
"desmascarou":
	contos.volta = dia + silencio(contos.desmascarou) + 1
```

`volta` é o primeiro dia em que ele conta de novo. No dia 5, na primeira vez: 5 + 2 + 1 = 8. Ele se cala nos dias 6 e 7 e volta no 8. O `+ 1` está ali porque o dia de hoje já teve a conversa dele, e não conta como silêncio.

O jogo pergunta assim se ele está calado:

```gdscript
static func calado(contos: Dictionary, dia: int) -> bool:
	return dia < contos.volta
```

Um número guardado no lugar de uma contagem regressiva. A contagem precisaria ser diminuída toda noite, e um esquecimento estragaria tudo. O dia da volta, não: basta comparar.

Em `regras/partida.gd`, a resposta escolhida decide o caminho:

```gdscript
if efeito.has("conto"):
	ouvir_conto(efeito.conto)
elif not resposta.has("jeito") and (primeira or pesa < 0):
	aproximar(quem, 6 if pesa >= 0 else -6)
```

1. Se a resposta diz o que fez com a história, valem os números de Seu João.
2. Se não diz, vale a regra de todo mundo: 6 pontos na primeira resposta do dia.
3. `elif` garante que nunca valem as duas ao mesmo tempo.

Em `textos/conversas.json`, uma história é igual às outras conversas, com três palavras novas: `gancho` é a chamada na rua, `conto` é o que a resposta faz, e `amizade` é o degrau que abre a história.

O corpo, o tamborete e as falas da rua estão em `vila/joao.gd`. Os três pés do tamborete ficam a um terço de volta um do outro (360° ÷ 3 = 120°). Três pontos sempre assentam no chão, até no torto: por isso tamborete de três pés não balança.

## Um conserto que veio junto

Depois das cenas de rua e das conversas de fim de tarde, a tela ficava preta até você fazer outra coisa que a clareasse. A cena fechava a cortina para desmontar o palco e não abria de novo. Agora abre, e o teste confere.

## Conferir você mesmo

```
godot --headless --path . --fixed-fps 60 --script res://testes/testar.gd
godot --headless --path . --fixed-fps 60 --script res://testes/jogar_joao.gd
```

O primeiro confere as contas, as vozes e se toda história dá para acreditar e para desmascarar. O segundo joga a amizade pelos botões, vai às cinco cidades e vive os finais.

## Para experimentar

1. Troque `MAIOR_SILENCIO` para 100 e desmascare Seu João cinco vezes. Em que dia ele volta?
2. Se acreditar valesse 1 em vez de 4, quantas histórias faltariam para virar compadre? Dá tempo, com 11?
3. Escreva a sua história: copie um bloco em `conversas.json`, troque o texto e rode `ferramentas/gerar_vozes.py`. Todo contador começou aumentando a dos outros.

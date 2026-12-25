# Passo 23: missões, estranhos e o segredo do Bento, linha a linha

Até aqui o doutor atendia, conversava e brigava. Agora a vila também pede coisas a ele: ler uma carta para quem não sabe ler, levar um pote sem correr, conduzir um cego até a capela, seguir um homem à noite. E quem sabe que ele não é doutor passa a fazer alguma coisa com isso.

## O que há de novo no jogo

| Tipo | Cor do sinal | Quantas | Exemplo |
|---|---|---|---|
| Pedido | azul | 6 | A carta do Amazonas, que Chico não sabe ler |
| Estranho | amarelo | 8 | O homem que vende chuva, o que só fala em verso, a mulher que guarda nomes |
| Trama | laranja | 2 | A farinha que não chegou, os cochichos |
| Rival | lilás | 3 | O doutor Praxedes, que tem diploma e a mão que treme |
| Segredo | vermelho | 4 | Damião quer contar, Salustiano quer sociedade, alguém manda dois homens |

O `?` é uma história que ninguém começou. O `!` é uma que espera por você. Os dois aparecem na rua e no minimapa, e o menu lista tudo o que você prometeu fazer.

## Os arquivos

| Arquivo | O que tem |
|---|---|
| `textos/missoes.json` | As 23 missões, com todas as falas e escolhas |
| `regras/missoes.gd` | As contas das missões. Não sabe que existe tela |
| `regras/segredo.gd` | As contas do segredo, do boato e do rival |
| `vila/missoes.gd` | Põe tudo na rua: bonecos, sinais, painel, luta |
| `vila/companheiro.gd` | Quem anda junto com o médico, ou é seguido por ele |

Separar conta de tela deixa testar a conta sem abrir o jogo.

## Uma missão é um mapa de passos

```json
"passos": {
  "inicio": { "tipo": "conversa", "com": "Socorro", "fala": "...",
              "respostas": [ { "texto": "Levar o pote", "vai": "levar" } ] },
  "levar":  { "tipo": "conversa", "com": "Carminha", "fragil": true, "falhou": "quebrou" },
  "quebrou": { "tipo": "conversa", "com": "Socorro" }
}
```

Cada passo diz para onde se vai depois. Em computação isso se chama **máquina de estados**: você está sempre em um passo só, e uma escolha leva a outro. A partida guarda apenas o nome do passo e o dia em que ele começou:

```gdscript
static func ir_para(partida: Object, id: String, passo: String, como := "") -> void:
	partida.missoes[id] = {"passo": passo, "dia": partida.dia, "fim": como}
```

- `partida.missoes` é um dicionário: a chave é o nome da missão.
- `"passo"` é onde ela está. Um passo vazio, `""`, quer dizer que acabou.
- `"dia"` serve para contar espera e prazo.
- `"fim"` guarda como acabou, por exemplo `"pego"` ou `"casamento"`.

Os tipos de passo:

| Tipo | O que o jogador faz |
|---|---|
| `conversa` | Fala com alguém. Pode ter uma `carta` para ler ou `rodadas` para escrever uma |
| `conduzir` | Leva a pessoa, a pé ou na garupa |
| `seguir` | Anda atrás de alguém sem ser visto |
| `procurar` | Olha em vários lugares até achar |
| `emboscada` | Luta, ou corre |
| `esperar` | Nada: passam alguns dias |
| `desvio` | Nada: o jogo escolhe o caminho pelo que você já fez |

Cada resposta tem **um** destino: `vai` (outro passo), `acaba` (fim) ou `fica` (nada muda). Um teste percorre todos os passos e reclama se uma resposta não leva a lugar nenhum.

## Quem aparece hoje

```gdscript
static func sorte(nome: String, dia: int) -> int:
	return rand_from_seed(hash("%s no dia %d" % [nome, dia]))[0] % 100
```

De dentro para fora:

1. `"%s no dia %d" % [nome, dia]` monta um texto, como `"rima_torta no dia 9"`.
2. `hash(...)` transforma o texto em um número grande. O mesmo texto dá sempre o mesmo número.
3. `rand_from_seed(...)` embaralha esse número e devolve uma lista. O `[0]` pega o primeiro item dela.
4. `% 100` é o **resto da divisão** por 100. O resto de 12.345 por 100 é 45. O resultado fica sempre entre 0 e 99.

O jogo dá um número a cada missão, põe em ordem e fica com as duas primeiras de cada tipo. Fechar e abrir o jogo não muda quem está na rua, porque não houve sorteio de verdade: houve uma conta.

**Um erro que o teste achou.** A primeira versão não tinha o `rand_from_seed`. Em trinta dias seguidos, dois estranhos nunca apareceram. O `hash` do Godot lê o texto letra por letra, multiplicando por 33 e somando. Como o fim do texto é igual para todos (`" no dia 9"`), a **diferença** entre dois nomes é quase a mesma todos os dias. Se um ficava atrás no dia 9, ficava atrás no dia 10. Cada número, sozinho, parecia ao acaso, mas eles andavam juntos. Em estatística isso se chama **correlação**, e é por isso que o teste conferiu trinta dias, e não um.

## O pote que racha

```gdscript
static func rachar(rachadura: float, velocidade: float, delta: float) -> float:
	return minf(1.0, rachadura + (RACHA * delta if velocidade > CORRENDO else 0.0))
```

- `rachadura` vai de 0 (inteiro) a 1 (quebrado).
- `delta` é o tempo desde o quadro anterior, em segundos. A 60 quadros por segundo, é 1/60.
- `CORRENDO` é 4 metros por segundo. O médico anda a 3 e corre a 6.
- `RACHA` é 0,55. Somando `0,55 × delta` a cada quadro, um segundo inteiro soma 0,55, não importa quantos quadros o celular consiga fazer.
- `minf(1.0, ...)` fica com o menor dos dois, para nunca passar de 1.

Quanto tempo dá para correr? 1 ÷ 0,55 = 1,8 segundo.

Quem é seguido desconfia do mesmo jeito: sobe 0,8 por segundo enquanto vê você e desce 0,2 fora da vista. São 1 ÷ 0,8 = 1,25 segundo à vista para ele perceber.

## Quem sabe o segredo

Cada pessoa que sabe tem uma **postura**, e ela sai de uma soma:

```gdscript
var soma := intimidade + roundi(honra / 5.0) + indole
```

- `intimidade` é o quanto ela gosta de você, e entra inteira.
- `honra` é dividida por 5: pesa, mas pouco.
- `indole` é o que a pessoa já era. O coronel começa em -40 e Dona Zefa, em 25.

| Soma | Postura | O que faz |
|---|---|---|
| 30 ou mais | ajuda | Desmente o boato |
| de 0 a 29 | cala | Nada |
| de -35 a -1 | cobra | Vem pedir alguma coisa |
| abaixo de -35 | ataca | Espalha o boato ou manda alguém |

Exemplo com o coronel: intimidade -10 e honra 20. A soma é -10 + 4 - 40 = **-46**, e ele ataca. Com intimidade 10, seria 10 + 4 - 40 = **-26**, e ele só cobra. A pessoa não muda, mas a relação muda o que ela faz.

## A matemática do boato, do zero

`boato` é quantas pessoas, em cada cem, já ouviram que o doutor não é doutor.

```gdscript
var parte := boato / 100.0
var novos := CONTAGIO * parte * (1.0 - parte) * 100.0
return clampi(roundi(boato + novos / (1 + defensores)) - ESFRIA, 0, 100)
```

Para o boato crescer é preciso um **encontro** entre quem sabe e quem não sabe.

- `parte` é a fração que sabe. Com 20 em 100, é 0,2.
- `1 - parte` é a fração que não sabe: 0,8.
- Multiplicar as duas dá a chance de um encontro desses: 0,2 × 0,8 = 0,16.
- `CONTAGIO` é 0,45: nem todo encontro vira fofoca. 0,45 × 0,16 × 100 = 7,2 pessoas novas.
- `ESFRIA` é 4: toda noite o boato perde 4, porque aparece outro assunto.

De 20, ele vai para 20 + 7,2 - 4, que arredondado dá **23**. As noites seguintes:

```
20  23  27  32  38  45  52  59  66  72  77  81  84
```

Ele anda devagar, dispara no meio e volta a andar devagar. É a **curva logística**, em forma de S. No começo há pouca gente para contar e, no fim, falta a quem contar. Uma epidemia cresce assim também, trocando fofoca por contágio.

**Onde ele para?** Quando ganha tanto quanto perde: `45 × p × (1 - p) = 4`. Os dois valores de `p` que resolvem isso são cerca de 0,1 e 0,9.

- Abaixo de 10, ele perde mais do que ganha, e morre sozinho.
- Acima de 10, ele cresce até perto de 90, e fica.

**E com amigos?** Cada defensor divide os novos: com 3 defensores, por 4. O maior valor possível de `p × (1 - p)` é 0,25, quando metade sabe. Então o máximo que o boato ganha é 45 × 0,25 ÷ 4 = 2,8 por noite, menos que os 4 que ele perde. Três amigos que ajudam acabam com **qualquer** boato. Com dois, o máximo é 45 × 0,25 ÷ 3 = 3,75, quase um empate: como o jogo arredonda para números inteiros, um boato grande encolhe até perto de 60 e estaciona ali.

## O rival

```gdscript
rival + clampi(roundi((60 - fama) / 6.0), -4, 6)
```

O nome do doutor Praxedes sobe quando a sua fama está abaixo de 60 e desce quando está acima. Com fama 30, (60 - 30) ÷ 6 = 5 pontos por noite. O `clampi(..., -4, 6)` prende o resultado entre -4 e 6: ele nunca despenca nem dispara numa noite só. Se o nome dele passa da sua fama, um dos seus doentes bate na porta dele no dia seguinte, mas pelo menos um sempre fica.

## Mentir, convencer e intimidar

A chance aparece no botão e vem do sistema de afinidade, o mesmo das outras conversas. Mentir e ser pego custa intimidade, honra e boato. Mentir e dar certo também deixa rastro: em algumas missões a conta chega dias depois, como a do cobrador de Chico.

## O que é verdade e o que é do jogo

Todas as pessoas e histórias daqui são inventadas. A grande seca de 1877 a 1879 e a ida de cearenses para os seringais do Amazonas aconteceram.

## Para testar

```
godot --headless --path . --script res://testes/testar.gd
godot --headless --path . --fixed-fps 60 --script res://testes/jogar_missoes.gd
```

O segundo joga de verdade: abre as 63 conversas, leva o pote andando e correndo, monta com o cego na garupa, segue três pessoas, luta na emboscada e confere as 283 gravações. `SO=carta` antes do comando joga só uma parte.

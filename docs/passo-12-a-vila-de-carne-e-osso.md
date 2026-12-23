# Passo 12: a vila de carne e osso

O que você apontou, a causa de cada defeito e o que mudou.

| Você viu | A causa | Agora |
|---|---|---|
| Gente passando por dentro de gente | Quem ficava parado era só desenho, sem corpo na física. Quem andava só enxergava parede | Todos têm corpo, e o cavalo também |
| Bento atravessando as pessoas na chegada | Ele andava enquanto o narrador falava, e a fala ficou mais comprida que a rua | Cada um tem uma distância certa para andar e depois espera |
| Não dava para falar com todo mundo | Quem passava na rua não entrava na lista. Quem já tinha conversado no dia saía dela | Todos respondem |
| "Bater" em quase tudo | A porta chamava a 2,6 m, quase a rua toda, e o soco tinha o mesmo nome no celular | A porta só chama a 1,2 m, com "Chamar na porta". O soco virou "Soco" |
| Bebedeira comprida | Cada copo levava 70 segundos para passar | 25 segundos |
| Dançar sozinho | Não havia quem chamar | No forró, uma moça e um vaqueiro esperam sem par |
| Não achar a casa do Bento | Parecia igual às outras, e a placa era minúscula | É a única azul, perto da capela, com "Sua casa" visível até por trás das paredes |

## Camadas de física: quem esbarra em quem

Cada corpo tem dois números. A **camada** (`collision_layer`) diz o que ele *é*. A **máscara** (`collision_mask`)
diz o que ele *enxerga* na frente.

| Valor | Quem é |
|---|---|
| 1 | O mundo: paredes, chão, barris |
| 2 | O médico |
| 4 | As outras pessoas |

**Por que 1, 2 e 4, e não 1, 2 e 3?** Porque são potências de 2, e a soma delas nunca se confunde:

```
1 = 001    2 = 010    4 = 100
1 + 4     = 101 = 5   o mundo e as pessoas
1 + 2 + 4 = 111 = 7   todos
```

Cada algarismo é um interruptor: 1 é ligado, 0 é desligado. Se as pessoas fossem 3, `011` seria o mundo
e o médico ao mesmo tempo, e o jogo não teria como saber.

Antes, quem andava tinha máscara 1: só via parede. Agora tem 7. O médico já tinha 5, então já esbarrava em pessoas,
mas quem ficava parado não tinha corpo nenhum para esbarrar.

## O corpo de quem fica parado: `vila/pessoa.gd`

| Código | O que faz |
|---|---|
| `func ficar_na_rua(quem := "")` | Dá corpo à pessoa. Se vier um nome, dá também assunto. |
| `CapsuleShape3D` | Um cilindro com as pontas redondas. Redondo, ele deixa o outro escorregar pelo lado em vez de prender na quina. |
| `radius = 0.25` | O corpo tem 50 cm de largura. O do médico tem 60 cm. |
| `corpo.collision_layer = 4` | "Sou uma pessoa." |
| `corpo.collision_mask = 0` | Ela não anda, então não precisa enxergar ninguém. |
| `corpo.scale = Vector3.ONE / dono.scale` | Um menino tem escala 0,66. Dividir 1 por 0,66 dá 1,52, e `0,66 × 1,52 = 1`: o corpo volta ao tamanho normal, que é o que a física pede. |
| `visibility_changed.connect(ligar)` | Quem some da rua durante uma cena também sai do caminho. |

**A conta da distância.** Dois círculos encostam quando a distância entre os centros é a soma dos raios:
`0,30 + 0,25 = 0,55 m`. O teste mede exatamente isso, 0,55, quando o médico anda contra Seu Juca.

## Dar a volta: `vila/gente.gd`

Quem encontra um obstáculo anda ao longo dele. Para isso, o jogo usa a **normal**: uma seta que sai da parede, reta para fora.

| Código | O que faz |
|---|---|
| `parede = get_wall_normal()` | A seta que sai do obstáculo. |
| `parede.cross(Vector3.UP)` | O produto vetorial: recebe duas setas e devolve uma terceira, em ângulo reto com as duas. Reto para fora e reto para cima, só sobra "para o lado". |
| `.dot(direcao)` | O produto escalar: positivo se as duas setas apontam para o mesmo rumo, negativo se são contrárias. Diz qual lado está mais perto do destino. |
| `if lado == 0.0: lado = ...` | Escolhe o lado **uma vez**. |
| `if solto < 0.3` | Continua de lado por três décimos de segundo depois de desencostar, para passar da quina. |
| `elif solto > 1.0: lado = 0.0` | Um segundo longe: esquece o obstáculo. |

**Por que escolher uma vez?** Com o destino bem atrás do obstáculo, a cada passo o outro lado parecia melhor.
A pessoa ia e voltava para sempre. O teste pegou um soldado preso assim atrás do cavalo.

## A chegada: `abertura/abertura.gd`

| Código | O que faz |
|---|---|
| `[bento, 1.2, 4.6]` | Quem anda, a velocidade (1,2 m/s) e quantos metros ainda faltam. |
| `minf(item[1] * delta, item[2])` | O passo deste quadro: velocidade × tempo. Se falta menos que isso, anda só o que falta. |
| `item[2] -= passo` | Desconta. Quando chega a zero, o passo vira zero e a pessoa para. |
| `quem.animar(passo / delta, delta)` | Distância ÷ tempo = velocidade. Parado, a velocidade é zero, e as pernas param também. |

**A conta.** Bento sai de −1,0 e anda 4,6: para em −5,6. Tonho sai de −8,6 e vem 1,4 ao encontro: para em −7,2.
Entre os dois sobram `7,2 − 5,6 = 1,6 m`. Antes, Bento andava `1,2 × 5,5 = 6,6 m` e passava do ponto.

## Falar com todos: `vila/vila.gd`

`alvos()` é a lista do que a tecla E pode fazer. O jogo escolhe o alvo mais perto.
`"cede"` soma metros de mentira: um alvo com `"cede": 1.0` só ganha se estiver um metro mais perto que os outros.

| Alvo | Cede | Por quê |
|---|---|---|
| Moradores e pacientes | 0 | São o principal |
| Feirantes, guardas, meninos, músicos | 0,3 | |
| Quem passa na rua | 0,8 | Não pode roubar a conversa com Dona Zefa |
| Porta | 1,0 | Gente antes de porta |
| Bichos | 1,2 | O cachorro amigo anda colado em você |

`prosear(...)` faz a conversa curta, sem painel: os dois se viram, a pessoa fala uma frase, e a rua continua.
A legenda aparece só enquanto a pessoa fala.
As frases ficam em `textos/vila.json`, em `"prosa"`. Para mudar uma, mude o texto lá.

## Chamar para dançar

| Código | O que faz |
|---|---|
| `Partida.embriaguez > 0.5` | Com dois copos seguidos, os dois recusam. |
| `Partida.dado.randf()` | Sorteia um número entre 0 e 1. |
| `>= convite.chance` | A moça tem chance 0,85: ela recusa se o número der 0,85 ou mais, 15 vezes em 100. O vaqueiro tem 0,15: recusa 85 vezes em 100. |
| `festejar()` | Honra e fama sobem uma vez por noite. Depois, é só pela dança. |
| `boneco.global_basis.z * 0.6` | O par fica 60 cm à frente do médico, para onde ele estiver virado. |
| `rotation.y + PI` | PI é meia-volta: os dois ficam de frente um para o outro. |

Para o vaqueiro aceitar mais, aumente `"chance"` dele em `textos/vila.json`.

## Os travamentos que a busca de bugs achou

| O que acontecia | A causa | O conserto |
|---|---|---|
| Colher a primeira erva e usar a bancada travava o jogo para sempre | A bancada pedia o desenho emprestado da erva do chão. Colhida, ela não estava mais lá | A bancada pede o desenho ao catálogo de plantas, que nunca some |
| Um pote que quebrava na hora de ser pego também travava | A mão tentava segurar um objeto que já não existia | `is_instance_valid(objeto)` pergunta "ainda existe?" antes de pegar |
| Mudar de cidade depois do último paciente parava no meio | Os pacientes eram apagados (`queue_free`) | Agora são só escondidos (`hide`) |
| Apertar N no meio do tiroteio recomeçava a cena | Dormir não olhava o que estava acontecendo | `if tiroteio.ligado: return` |
| Dormir montado levava o cavalo para a cena | Ninguém apeava | Bento apeia antes de dormir |
| Depois de uma cena de dia, o relógio ficava na hora da cena | O céu não era acertado de novo | `andar_o_dia(true)` acerta a hora |
| A bolsa podia ficar negativa | A escolha de 6 moedas de Damião não tinha preço | `"custo": 6` |
| No Android, sair do jogo não guardava a partida | Só o X da janela guardava | Ir para segundo plano também guarda |

`testes/jogar_consertos.gd` repete quase todos esses defeitos, para eles não voltarem. O do pote e o de Damião não têm teste.

## Como conferir

```
godot --headless --path . --fixed-fps 60 --script res://testes/jogar_rua.gd
```

O teste faz duas pessoas andarem uma contra a outra, joga o médico contra cinco corpos, confere se alguém na vila ficou mudo,
mede a distância na chegada e chama os dois para dançar.

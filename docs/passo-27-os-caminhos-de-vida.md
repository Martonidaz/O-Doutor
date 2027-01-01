# Passo 27: os caminhos de vida e o namoro, linha a linha

Até aqui, Bento só podia ser doutor. Agora há uma placa com sete tábuas na rua de baixo, uma para cada vida. O jogador escolhe a sua, muda quando quiser e também decide se quer namorar e casar, ou se a história segue sem isso.

## O que há de novo e onde achar

| O quê | Como é no jogo |
|---|---|
| A encruzilhada | A placa fica na rua de baixo, com o ícone próprio no mapa. **E** lê as sete tábuas |
| Os sete caminhos | Doutor, comerciante, coronel, santo, cangaceiro, bandido e vendedor de veneno |
| Os mestres | Cada caminho tem alguém que ensina. "Marcar no mapa" mostra onde a pessoa está |
| Os trabalhos | Cada caminho tem três. O botão mostra o custo, a chance e quanto rende em média |
| Os degraus | Com 3, 8 e 16 trabalhos bem-feitos, você sobe. Cada degrau rende mais por noite |
| Dois trabalhos são brigas | A volante e o cobrador vêm pela rua, e a luta é a de sempre |
| O doutor candidato | No segundo degrau de coronel, dá para pôr o próprio nome na lista da Câmara |
| Namorar ou não | A pergunta está na placa, com Dona Zefa e no menu, em **A sua vida** |
| Casar | Amizade, namoro, aliança (Gaudêncio vende), pedido, três noites de noivado e a capela |

A medicina continua sendo a história principal. Quem escolhe outra vida ainda pode atender, e as cenas da história esperam.

### O que se pede e o que se ganha

| Caminho | Para entrar | Cada noite, por degrau |
|---|---|---|
| Doutor | nada | nada |
| Comerciante | 20 moedas | +3 moedas |
| Coronel | fama 60 e 40 moedas | +5 moedas, −1 de honra, −4 de suspeita |
| Santo | honra 15 | +1 de honra, +1 de fama |
| Cangaceiro | uma briga vencida | +3 moedas, +4 de suspeita |
| Bandido | honra 0 ou menos | +2 moedas, +3 de suspeita |
| Vendedor de veneno | alquimia no nível 2 | +2 de suspeita, e um veneno por noite |

O santo com honra abaixo de 0 e o coronel com fama abaixo de 30 perdem o posto e voltam a ser só o doutor.

## 1. A chance de um trabalho dar certo

```gdscript
static func chance(p: Object, id: String) -> int:
	var qual := trabalho(p, id)
	return clampi(int(qual.chance) + POR_NIVEL * (p.nivel(qual.usa) - 1) + POR_DEGRAU * degrau(p), 5, 95)
```

- `p` é a partida, com tudo o que muda durante o jogo. `id` é o nome do trabalho, como `"sal"`.
- `trabalho(p, id)` busca a ficha desse trabalho na tabela `LISTA`, no caminho que o jogador segue.
- `qual.chance` é a chance de quem está começando. Para o sal, é 75.
- `qual.usa` diz qual habilidade ajuda. Para o sal, é o carisma.
- `POR_NIVEL * (nivel - 1)` soma 7 pontos por nível acima do primeiro. O `- 1` existe porque todos começam no nível 1, e o primeiro nível não dá bônus.
- `POR_DEGRAU * degrau(p)` soma 4 pontos por degrau.
- `clampi(x, 5, 95)` prende o resultado entre 5 e 95. Nada é certo, e nada é impossível.

## 2. Quanto rende em média: o valor esperado

Levar sal à serra custa 10 moedas. Dá certo em 75% das vezes e paga 16. Quando chove no sal, paga 4. Vale a pena?

Imagine fazer isso 100 vezes. Cerca de 75 pagam 16, e cerca de 25 pagam 4:

```
75 × 16 + 25 × 4 = 1200 + 100 = 1300 moedas recebidas
100 × 10         = 1000 moedas gastas
sobram 300, ou 3 moedas por vez
```

Dividindo tudo por 100, a conta fica direta:

```
0,75 × 16 + 0,25 × 4 − 10 = 12 + 1 − 10 = 3
```

Isso é o **valor esperado**: cada resultado multiplicado pela sua chance, e tudo somado. É o número "em média +3,0" do botão.

```gdscript
static func media(p: Object, id: String) -> float:
	var qual := trabalho(p, id)
	var parte := chance(p, id) / 100.0
	return parte * qual.sim.get("dinheiro", 0) + (1.0 - parte) * qual.nao.get("dinheiro", 0) - qual.get("custo", 0)
```

- `/ 100.0` transforma 75 em 0,75. O `.0` importa: com `/ 100`, a divisão seria entre inteiros e 75 viraria 0.
- `qual.sim` e `qual.nao` são os dois fins possíveis.
- `.get("dinheiro", 0)` lê o valor, ou devolve 0 se aquele fim não mexe em dinheiro.
- `1.0 - parte` é a chance de dar errado. As duas chances somam 1.

Repare que nenhuma viagem rende 3 moedas: ela rende 6 ou perde 6. O valor esperado descreve muitas viagens, não a próxima. Numa corretora é igual: o retorno esperado de uma carteira não diz o que acontece amanhã, e por isso se olha também o **risco**.

### O risco

O **desvio-padrão** mede o quanto o resultado costuma se afastar da média. Quando só há dois fins possíveis, a fórmula é curta:

```
desvio = |fim bom − fim ruim| × √(p × (1 − p))
sal    = |16 − 4| × √(0,75 × 0,25) = 12 × 0,433 ≈ 5,2 moedas
```

Uma média de 3 com desvio de 5,2 quer dizer: numa viagem, o resultado é quase sorte. Em muitas, a média aparece.

## 3. Como o teste sabe que o sorteio está certo

O teste faz cada trabalho 4000 vezes e compara a média com a conta. Mas a média de 4000 sorteios nunca dá o número exato. Quanto de diferença é aceitável?

```gdscript
var erro := 4.0 * tamanho * sqrt(parte * (1.0 - parte)) / sqrt(4000.0) + 0.001
```

- `tamanho * sqrt(parte * (1.0 - parte))` é o desvio-padrão da seção anterior.
- Dividir por `sqrt(4000.0)` dá o **erro-padrão da média**. A média de `n` sorteios erra `√n` vezes menos do que um sorteio só.
- `4.0 *` aceita até quatro erros-padrão. Numa curva normal, passar disso por acaso acontece cerca de 6 vezes em 100 mil.
- `+ 0.001` é folga para o arredondamento do computador.

Para o sal: `5,2 / √4000 ≈ 0,082`, e quatro vezes isso é 0,33. Se a média sair entre 2,67 e 3,33, o sorteio e a conta concordam.

O `√n` tem uma consequência prática: para errar a metade, é preciso quatro vezes mais dados. Dobrar a amostra melhora só 1,41 vez.

## 4. O sorteio

```gdscript
static func trabalhar(p: Object, id: String) -> Dictionary:
	if not pode_trabalhar(p, id):
		return {}
	var deu: bool = p.rumo.randf() * 100 < chance(p, id)
	pagar(p, id)
	p.praticar(trabalho(p, id).usa, p.PONTOS_POR_USO)
	return acabar(p, id, deu)
```

- `pode_trabalhar` confere a hora, o degrau, as moedas e o veneno. Sem isso, devolve um dicionário vazio e nada acontece.
- `p.rumo.randf()` sorteia um número entre 0 e 1. Vezes 100, fica entre 0 e 100. Com chance 75, três quartos dos números caem abaixo de 75.
- `rumo` é um sorteador só dos caminhos. Se ele fosse o mesmo dos doentes, trabalhar mudaria a doença de quem vem depois.
- O sorteio vem **antes** de `praticar`. A prática pode subir o nível, e o jogador deve ter a chance que leu no botão, não outra.
- `acabar` aplica o efeito, conta o feito e vê se houve degrau novo. As brigas chamam `acabar` direto, porque nelas quem decide é a luta.

Cada trabalho gasta a vez de um doente. Depois do último, cabe mais um, no serão. Essa é a troca do jogo: uma hora vendendo sal é uma hora sem curar.

## 5. Os degraus

```gdscript
const DEGRAUS: Array[int] = [3, 8, 16]

static func degrau(p: Object, qual := "") -> int:
	var tem := feitos(p, qual if qual else p.caminho.qual)
	return DEGRAUS.filter(func(pede: int) -> bool: return tem >= pede).size()
```

- `feitos` conta os trabalhos que deram certo. Para o doutor, conta os doentes curados.
- `filter` percorre `[3, 8, 16]` e guarda só os números que já foram alcançados. Com 9 feitos, sobra `[3, 8]`.
- `.size()` conta quantos sobraram: 2. É o degrau.

As distâncias crescem: 3, depois 5, depois 8. O primeiro degrau chega cedo, para mostrar que o caminho anda, e os outros pedem compromisso. Quem larga um caminho não perde os feitos.

### Nenhuma vida pode ser boa demais

O teste joga 20 dias de cada caminho, 60 vezes, sempre no trabalho que mais rende. Isto é uma **simulação de Monte Carlo**: em vez de resolver a conta, repete-se o sorteio e mede-se a média.

| Caminho | Moedas por dia |
|---|---|
| Bandido | 77 |
| Coronel | 63 |
| Cangaceiro | 59 |
| Comerciante | 57 |
| Vendedor de veneno | 47 |
| Santo | 0 |

O teste supõe que ninguém prende o bandido, porque zera a suspeita toda noite. No jogo a polícia aparece, e o que sobra é menos. Foi essa simulação que mostrou que o algodão rendia 130 moedas por dia na primeira versão. A chance e o prêmio baixaram por causa dela.

## 6. O namoro e o cosseno

Cada morador tem uma opinião sobre três assuntos: igreja, coronel e ciência. São três números, de −2 a 2. Três números formam uma **flecha** no espaço. Cada caminho também tem a sua.

Duas flechas que apontam para o mesmo lado pensam parecido. O **cosseno** do ângulo entre elas mede isso:

| Cosseno | O que quer dizer |
|---|---|
| 1 | apontam para o mesmo lado |
| 0 | um assunto não tem a ver com o outro |
| −1 | apontam para lados opostos |

```gdscript
static func combina(p: Object, id: String) -> float:
	var a: Array = Vida.ficha(id).opina
	var b: Array = Caminhos.LISTA[p.caminho.qual].opina
	var u := Vector3(a[0], a[1], a[2])
	var v := Vector3(b[0], b[1], b[2])
	return 0.0 if u.is_zero_approx() else u.dot(v) / (u.length() * v.length())
```

- `a` é a opinião da pessoa, e `b`, a do caminho.
- `u.dot(v)` é o **produto escalar**: multiplica os números de mesma posição e soma.
- `u.length()` é o tamanho da flecha, por Pitágoras: a raiz da soma dos quadrados.
- Dividir pelos tamanhos deixa só a direção. Quem tem opinião forte não ganha por gritar.
- `is_zero_approx()` protege de dividir por zero, se alguém não tiver opinião nenhuma.

Com Dona Rita, que pensa `(1, −2, 1)`, e o cangaceiro, que é `(0, −1, 0)`:

```
produto escalar = 1×0 + (−2)×(−1) + 1×0 = 2
tamanho de Rita = √(1² + (−2)² + 1²) = √6 ≈ 2,449
tamanho do cangaceiro = 1
cosseno = 2 / 2,449 ≈ 0,816
```

Rita não gosta de coronel, e o cangaceiro enfrenta coronéis. Por isso o passeio, que vale 8, passa a valer 11:

```
8 × (1 + 0,5 × 0,816) = 8 × 1,408 ≈ 11,3 → 11
```

Para um coronel, o cosseno é −0,816, e o mesmo passeio vale 5. É a mesma **similaridade de cosseno** que os sistemas de recomendação usam para achar clientes parecidos.

## 7. Querer ou não querer

```gdscript
static func decidir(p: Object, quer: bool) -> bool:
	if not quer and p.coracao.com != "":
		return false
	p.coracao.quer = "sim" if quer else "nao"
	p.marcas.erase("viveu_so")
	if not quer:
		p.marcas.append("viveu_so")
	return true
```

- `quer` tem três estados: vazio (ainda não disse), `"sim"` e `"nao"`. Com dois, o jogo não saberia a diferença entre recusar e nunca ter sido perguntado.
- Quem já namora precisa terminar antes de dizer que não quer. Assim ninguém some da história sem uma conversa.
- `viveu_so` é uma marca que o epílogo lê. Viver só tem o seu próprio fim, e não é um castigo.
- Quem diz não deixa de ver qualquer opção de romance. A escolha pode mudar a qualquer hora.

Só se namora quem tem 21 anos ou mais, é livre, não está de luto e já é seu amigo.

### Do primeiro passeio à capela

| Passo | Regra |
|---|---|
| Começo | 20 de amor |
| Gestos | passeio 8, chita 14 (custa 5), verso 12 (pode dar errado e tirar 3). Um de cada por dia |
| Sem gesto | −3 por noite. Depois de casar, −1 |
| Pedido | precisa de 60 de amor e da aliança. A chance é `amor + 20 × cosseno`, de 5 a 95 |
| Recusa | −15 de amor. A aliança fica com você |
| Noivado | 3 noites. Quem falta à capela e perde também o dia seguinte perde o par, 5 de honra e 6 de fama |
| Casados | a pessoa mora com você. Cada noite dá +10 de vida e +2 moedas |

## 8. O doutor candidato

```gdscript
static func pode_se_candidatar(partida: Object) -> bool:
	return em_campanha(partida) and partida.politica.apoio == "" and partida.dinheiro >= REGISTRO_DO_DOUTOR \
		and partida.caminho.qual == "coronel" and Caminhos.degrau(partida) >= DEGRAU_DO_CANDIDATO
```

É uma lista de condições ligadas por `and`: todas precisam valer. Tem de haver campanha, você não pode ter prometido apoio a outro, precisa de 30 moedas, ser coronel e estar no segundo degrau.

O teste faz 200 eleições de cada jeito:

| O que o doutor fez | Vitórias em 200 |
|---|---|
| Só pôs o nome | 32 |
| Quatro dias de discurso e pedido de voto | 200 |

A primeira linha é 16%, e uma amostra tem margem. Com 95% de confiança, ela é `1,96 × √(0,16 × 0,84 / 200) ≈ 5` pontos. A chance real está perto de 11% a 21%.

## Onde está cada coisa

| Arquivo | O que faz |
|---|---|
| `regras/caminhos.gd` | Só contas: chances, trabalhos, degraus e o que muda à noite |
| `regras/namoro.gd` | Só contas: querer, gestos, pedido, casamento e fim |
| `textos/caminhos.json` | Todos os textos, com a tradução em `idiomas/en/caminhos.json` |
| `vila/caminhos.gd` | A placa, os mestres, os painéis, as brigas do ofício e a capela |
| `menu/caminho.gd` | A página **A sua vida** |
| `regras/politica.gd` | A candidatura do doutor |
| `ferramentas/vozes.json` | As vozes dos seis mestres |

Para criar um trabalho novo, ponha uma linha em `LISTA`, em `regras/caminhos.gd`, e os três textos (`texto`, `sim` e `nao`) em `caminhos.json`. O botão, a chance e a média aparecem sozinhos.

## O que é verdade e o que é do jogo

Mascates, coronéis, beatos e cangaceiros existiram no sertão. Os números foram escolhidos para equilibrar o jogo, não medidos. O jogo não ensina a fazer veneno: ele só existe como um vidro na mala.

## Conferir

```
godot --headless --fixed-fps 60 --path . -s testes/testar_caminhos.gd
godot --headless --fixed-fps 60 --path . -s testes/jogar_caminhos.gd
```

O primeiro confere as contas. O segundo joga pelos botões: lê a placa, segue os caminhos, briga, namora e casa.

## Para treinar

1. O couro custa 25 moedas, paga 48 com chance de 60% e 8 quando dá errado. Quanto rende em média no primeiro nível de carisma e no degrau 0? Confira: `0,6 × 48 + 0,4 × 8 − 25 = 7`. Ele só abre no degrau 1. Refaça a conta com os 4 pontos a mais.
2. Qual tem mais risco, o sal ou o couro? Calcule os dois desvios.
3. Quantas repetições o teste precisaria para que a margem do sal caísse de 0,33 para 0,11?
4. Calcule o cosseno entre Dona Rita e o santo, `(1, 0, 0)`. O passeio vale mais ou menos do que 8?

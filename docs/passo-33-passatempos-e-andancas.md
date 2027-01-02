# Passo 33: passatempos de rua, lugares para explorar e oito missões

Entraram três coisas que não dependem da história principal:

- **seis jogos novos**, em oito pontos da rua;
- **cinco lugares para explorar**, com 17 coisas para examinar, 12 folhas de um cordel perdido e 12 bichos para desenhar;
- **oito missões secundárias**, e algumas delas usam os jogos e os lugares.

| Arquivo | O que faz |
|---|---|
| `regras/passatempos.gd` | as contas dos seis jogos |
| `telas/queda.gd`, `malha.gd`, `badoque.gd`, `coco.gd`, `adivinhas.gd` | as telas |
| `vila/passatempos.gd` | o rival na rua, o convite e a aposta |
| `vila/argolinhas.gd` | a corrida a cavalo, na própria estrada |
| `regras/andancas.gd` | onde fica cada lugar, achado e folha, e o que já foi achado |
| `vila/andancas.gd` e `vila/gruta.gd` | constroem os lugares |
| `menu/andancas.gd` | a página "Caderno de andanças" do menu |
| `textos/passatempos.json` e `textos/andancas.json` | todas as frases |
| `vila/missoes.gd` | dois tipos novos de passo: `jogo` e `juntar` |
| `testes/testar_passatempos.gd` | confere as contas |
| `testes/jogar_passatempos.gd` | joga e explora com a vila aberta |

## 1. Onde está cada coisa

| Jogo | Com quem | Onde |
|---|---|---|
| Queda de braço | Zé Bigorna e Avelino Pé-de-Cabra | Olho d'Água e Serra Dourada |
| Malha | Seu Lourenço | Olho d'Água |
| Badoque | Dona Bastiana | Olho d'Água |
| Adivinhas | Vó Merência | Olho d'Água |
| Argolinhas | Mestre Liberato | entrada de Pedra Branca |
| Roda de coco | Jovelina do Coco e Mestre Hilário | Pedra Branca e Barra das Almas |

| Lugar | O que há |
|---|---|
| Gruta dos Letreiros | um labirinto com pinturas, um dente enorme e a arca do holandês |
| Casa de farinha | a roda de ralar, o cocho da manipueira e o forno |
| Engenho de fogo morto | a moenda, o bueiro e as formas de açúcar |
| Pedra do Mirante | a vista, o marco dos engenheiros e os ex-votos |
| Navio encalhado | o casco, a carga e a figura de proa, na praia de Fortaleza |

Só os jogos valem dinheiro, com o mesmo limite por dia das mesas de xadrez e baralho.

## 2. A malha: energia que vira atrito

Você escolhe a direção e a força. O disco corre no chão até parar. Onde ele para?

O disco sai com energia de movimento, `m v² / 2`. O atrito gasta essa energia: a força dele é `μ m g`, e ao longo de `d` metros ela gasta `μ m g d`. O disco para quando as duas se igualam:

```
m v² / 2 = μ m g d
```

A massa `m` está dos dois lados e some. Sobra a distância:

```
d = v² / (2 μ g)
```

No código é uma linha:

```gdscript
static func corrida_do_disco(velocidade: float) -> float:
	return velocidade * velocidade / (2.0 * ATRITO * G)
```

- **`static`**: a função não guarda nada, só faz a conta com o que recebe.
- **`velocidade * velocidade`**: é o `v²`.
- **`ATRITO`** é 0,45 (o μ do ferro no chão batido, um valor que escolhi para o jogo) e **`G`** é 9,8.

Com números: `2 × 0,45 × 9,8 = 8,82`. Para chegar aos 11 metros do pino, `v = √(11 × 8,82) = 9,85` metros por segundo.

Como `v` está ao quadrado, **dobrar a força leva o disco quatro vezes mais longe**. É o que Seu Lourenço avisa quando conversa com você.

## 3. O rival erra na curva do sino

```gdscript
static func disco_do_rival(descuido: float, dado: RandomNumberGenerator) -> Vector2:
	var erro := 0.25 + ESPALHA * descuido
	return Vector2(dado.randfn(0.0, erro), PINO + dado.randfn(0.0, erro))
```

- **`descuido`** vai de 0 a 1. Cada vitória sua diminui o descuido dele: o rival aprende.
- **`erro`** é o desvio padrão, em metros. Com descuido 0,4 dá `0,25 + 0,9 × 0,4 = 0,61`.
- **`randfn(0.0, erro)`** sorteia na curva normal: média zero, e esse desvio. Cerca de 68% dos sorteios caem a menos de um desvio da média.
- São dois sorteios: um para o lado e outro para a frente.

A distância até o pino é `√(x² + y²)`. Quando `x` e `y` são normais com o mesmo desvio σ, essa distância segue a curva de **Rayleigh**, e a média dela é `σ × √(π/2) = 1,2533 σ`. Aqui dá `1,2533 × 0,61 = 0,765` metro. O teste sorteia dez mil discos e confere esse número.

## 4. O badoque: mirar acima

O badoque é um arco que joga bolinha de barro, a 26 metros por segundo.

```gdscript
static func queda(metros: float) -> float:
	return G * pow(tempo_de_voo(metros), 2) / 2.0
```

- **`tempo_de_voo(metros)`** é a distância dividida por 26.
- **`pow(x, 2)`** é `x` ao quadrado.
- O todo é a queda livre, `g t² / 2`.

| Distância | Tempo | Quanto cai |
|---|---|---|
| 9 m | 0,35 s | 0,59 m |
| 14 m | 0,54 s | 1,42 m |
| 20 m | 0,77 s | 2,90 m |

Para acertar a cabaça de 20 metros, mira-se quase três metros acima. E ela balança: é preciso mirar onde ela **vai estar** dali a 0,77 segundo.

## 5. Quantas o rival acerta: a binomial

```gdscript
static func acertos(tentativas: int, descuido: float, dado: RandomNumberGenerator) -> int:
	var certos := 0
	for i in tentativas:
		certos += int(dado.randf() >= descuido)
	return certos
```

- **`dado.randf()`** sorteia um número de 0 a 1, todos com a mesma chance.
- **`>= descuido`** é verdadeiro em `1 - descuido` das vezes.
- **`int(...)`** transforma verdadeiro em 1 e falso em 0.
- **`certos +=`** soma.

Somar moedas tortas dá a distribuição **binomial**. A média é `n (1 − p)` e o desvio padrão é `√(n p (1 − p))`. Com 10 tentativas e 40% de erro: média 6, desvio 1,55.

O teste repete isso dez mil vezes. A média de dez mil rodadas varia bem menos: o desvio dela é `1,55 / √10000 = 0,0155`. O teste aceita quatro desvios, 0,062. A chance de falhar por azar é de umas 6 em cem mil, e a semente fixa do sorteio faz o resultado ser sempre o mesmo.

## 6. As adivinhas de conta

Das 18 adivinhas, umas são do povo e outras são de matemática. Três valem a pena para o seu trabalho com dados:

**A febre rara.** De mil pessoas, dez têm a febre. A mancha aparece em nove dessas dez e também em 99 das 990 sãs. Quem tem a mancha tem a febre?

```
doentes com mancha:  9
todos com mancha:    9 + 99 = 108
chance:              9 / 108 = 1/12 ≈ 8%
```

É o **teorema de Bayes**. Um alerta de fraude com 90% de acerto pode errar quase sempre, se a fraude for rara.

**As três caixas.** A sua caixa tem 1/3. As outras duas, juntas, têm 2/3, e quem sabe abriu a vazia. Trocar ganha duas em três. O teste joga 30 mil vezes e confere.

**O aniversário.** A chance de **ninguém** repetir o dia é `365/365 × 364/365 × 363/365...`. Com 23 pessoas ela cai para 49,3%, então a de haver repetição é 50,7%. Chaves que parecem raras colidem muito antes do que se imagina.

## 7. O labirinto da gruta

A gruta é um desenho de letras:

```gdscript
const GRUTA: Array[String] = [
	"###########",
	"#V..#O..#R#",
```

`#` é pedra, `.` é caminho, e as outras letras são o que há para ver. Quem constrói as paredes lê esse desenho. Para mudar o labirinto, muda-se o desenho.

O teste precisa garantir que se chega a tudo. Ele usa a **busca em largura**:

```gdscript
	var fila: Array[Vector2i] = [casa_da_gruta("E")]
	var longe := {fila[0]: 0}
	while not fila.is_empty():
		var aqui: Vector2i = fila.pop_front()
		if aqui == destino:
			return longe[aqui]
		for lado: Vector2i in LADOS:
			if not e_pedra(aqui + lado) and not longe.has(aqui + lado):
				longe[aqui + lado] = longe[aqui] + 1
				fila.append(aqui + lado)
	return -1
```

- **`fila`** começa com a entrada. É uma fila mesmo: entra atrás, sai pela frente.
- **`longe`** guarda a quantos passos está cada casa. A entrada está a zero.
- **`pop_front()`** tira a primeira da fila.
- **`if aqui == destino`**: chegou, devolve a distância.
- **`for lado in LADOS`**: olha os quatro vizinhos.
- **`not e_pedra(...) and not longe.has(...)`**: só os que são caminho e ainda não foram vistos.
- **`longe[aqui] + 1`**: o vizinho está um passo além.
- **`return -1`**: a fila acabou e o destino não apareceu. Não há caminho.

Como as casas saem na ordem da distância, a primeira vez que se chega a uma é pelo caminho mais curto. É o mesmo que fazer o `WITH RECURSIVE` do SQL para achar todos os descendentes de uma tabela.

## 8. As missões

| Missão | Onde | Do que trata |
|---|---|---|
| Os dois poços | Pedra Branca | qual poço adoece mais: 12 em 60 ou 9 em 15? |
| A farinha que tonteia | Olho d'Água | investigar um veneno até a casa de farinha |
| O burro da aposta | Olho d'Água | ganhar um burro na queda de braço |
| Folhas ao vento | Pedra Branca | juntar as folhas do cordel de Romão do Vento |
| O caçador de lápis | Olho d'Água | desenhar cinco bichos para um naturalista |
| A luz no engenho | Pedra Branca | quem se esconde no engenho velho? |
| O ouro do holandês | Olho d'Água | um mapa falso para uma arca verdadeira |
| O sino do Boa Ventura | Fortaleza | por que ninguém ouviu o sino na noite do naufrágio |

"Os dois poços" é a diferença entre **contagem e taxa**. Doze doentes parecem mais que nove. Mas `12/60 = 20%` e `9/15 = 60%`.

### Os dois passos novos

Uma missão é uma lista de passos em `textos/missoes.json`. Cada passo tem um tipo. Entraram dois:

```json
"cocho": {"tipo": "juntar", "pede": {"achados": ["cocho"]}, "vai": "forneiro"}
```

**`juntar`** espera você ter o que `pede` e então anda sozinho para o passo de `vai`. Quem já tinha achado antes de receber a missão não precisa voltar lá.

```json
"disputa": {"tipo": "jogo", "com": "Bigorna", "jogo": "queda",
	"resultados": [{"minimo": 1, "vai": "devolver"}, {"minimo": 0, "fica": true}, {"minimo": -1, "fica": true}]}
```

**`jogo`** abre um passatempo. O jogo devolve 1, 0 ou -1, e a missão usa o primeiro resultado cujo `minimo` é menor ou igual a esse número. `"fica": true` quer dizer que dá para tentar de novo.

Uma resposta também pode dar um item: `"item": "caderno_de_campo"`.

## 9. O que se guarda

Tudo fica em `Partida.andancas`:

```gdscript
{"lugares": [], "achados": [], "folhas": [], "desenhos": [], "adivinhas": []}
```

Uma partida guardada antes desta versão não tem essa chave. Ao carregar, ela começa vazia e nada se perde. Jogando junto, cada pessoa tem as suas.

## 10. Como conferir

```
godot --headless --fixed-fps 60 --path . --script res://testes/testar_passatempos.gd
godot --headless --fixed-fps 60 --path . --script res://testes/jogar_passatempos.gd
godot --headless --fixed-fps 60 --path . --script res://testes/jogar_missoes.gd
```

O segundo aceita uma parte só: `-- jogos`, `corrida`, `lugares` ou `caderno`.

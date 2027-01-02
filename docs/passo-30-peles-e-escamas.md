# Passo 30: peles, escamas e o banco de couro

Antes, um bicho vencido virava moeda na hora. Agora ele deixa **coisas**: couro, pele, escama, dente, carne e sebo. Você vende cru ou trabalha na bancada de casa. Vale para quem joga só e para quem joga junto.

| Arquivo | O que faz |
|---|---|
| `regras/despojos.gd` | o que cada bicho deixa |
| `regras/oficio.gd` | o preço de cada coisa e as receitas do banco de couro |
| `vila/bicho.gd` | veado, raposa e tatu agora podem cair |
| `vila/feras.gd` | a escolha diante do bicho caído |
| `vila/propriedade.gd` | os painéis do banco de couro e da venda |
| `testes/testar_despojos.gd` | confere as contas |
| `testes/jogar_despojos.gd` | caça, trabalha, veste e vende com a vila aberta |

## 1. O que cada bicho deixa

| Bicho | Deixa |
|---|---|
| Cascavel | 1 couro de cascavel |
| Teiú | 1 couro, 1 sebo, 1 carne |
| Caititu | 1 couro, 2 carnes |
| Jacaré | 1 couro, 2 carnes |
| Onça-parda e onça-pintada | 1 pele, 1 dente |
| Veado | 1 couro, 3 carnes |
| Raposa | 1 pele |
| Tatu | 1 casco, 1 carne |
| Preá, mocó e cutia | 1 couro miúdo e a carne de antes |
| Piaba, piau, traíra, curimatã, cioba e garoupa | 1 escama por posta |

Estes números são do bicho de porte comum. O grande deixa mais, e o mirrado, menos: veja o [passo 32](passo-32-cada-um-com-a-sua-dificuldade.md).

Cangati e jundiá não têm escama: são peixes de couro. Agulha e cavala têm escama miúda demais.

No código, isso é uma tabela. A chave é o bicho, e o valor diz quantas unidades saem de cada coisa:

```gdscript
const DEIXA := {
	"veado": {"couro_de_veado": 1, "caca": 3},
```

Quem usa a tabela é esta função:

```gdscript
static func levar(bicho: String, partida: Object) -> void:
	for coisa: String in DEIXA[bicho]:
		partida.Oficio.por(coisa, DEIXA[bicho][coisa], partida)
```

- **`static func levar(...)`**: `static` quer dizer que a função não guarda nada. Ela só recebe o bicho e a partida.
- **`-> void`**: ela não devolve valor.
- **`for coisa in DEIXA[bicho]`**: percorrer um dicionário dá as chaves. Para o veado, `coisa` vale `"couro_de_veado"` e depois `"caca"`.
- **`DEIXA[bicho][coisa]`**: primeiro acha a linha do veado, depois o número daquela coisa.
- **`Oficio.por(...)`**: soma esse número ao que já há na despensa.

Com isso, um bicho novo pede uma linha na tabela, e nenhuma linha de código.

## 2. Veado, raposa e tatu

Eles só fugiam. Agora têm fôlego: veado 4, raposa 2 e tatu 2. A garrucha tira 4, então um tiro certo derruba qualquer um. Soco e cacete também servem, se você chegar perto.

```gdscript
	vida -= dano
	if vida <= 0:
		cair()
	elif not Feras.LISTA.has(tipo):
		fugir(4.0)
```

- **`vida -= dano`**: tira o dano do golpe.
- **`if vida <= 0`**: acabou o fôlego, ele cai, e aparece a escolha: curar, tirar o que serve ou deixar.
- **`elif not Feras.LISTA.has(tipo)`**: ainda tem fôlego e não é dos que brigam.
- **`fugir(4.0)`**: corre por quatro segundos.

Eles contam no limite da caça: **mais de quatro bichos em sete dias** fecham o mato por três dias, como já acontecia com preá, mocó e cutia. Onça, cobra e os outros que atacam não contam.

## 3. O banco de couro

Fica na bancada de casa, em **Trabalhar couro, pele e escama**.

| Obra | Leva | Dias | Serve para |
|---|---|---|---|
| Correia | 2 couros miúdos | na hora | vender por 3, ou usar em outras obras |
| Cola de escama | 4 escamas | na hora | vender por 5, ou usar em outras obras |
| Flor de escama | 3 escamas | na hora | vender por 5 |
| Bainha de teiú | 1 couro de teiú | 1 | vender por 5 |
| Cinto de cascavel | 1 couro de cascavel | 1 | vender por 6 |
| Cesta de casco de tatu | 1 casco | 1 | vender por 6 |
| Gola de raposa | 1 pele de raposa | 1 | vender por 8 |
| Bolsa de jacaré | 1 couro de jacaré, 1 cola | 2 | vender por 24 |
| Botas | 2 couros de caititu, 1 cola | 2 | andar 10% mais depressa |
| Alforje | 1 couro de veado, 1 correia | 2 | levar carga sem perder o passo |
| Sela | 2 couros de veado, 2 correias, 1 cola | 3 | o cavalo rende mais |
| Gibão de veado | 2 couros de veado, 1 correia | 3 | vestir |
| Chapéu com fita de cascavel | 1 couro de veado, 1 de cascavel | 2 | vestir |
| Dente de onça no cordão | 1 dente, 1 correia | na hora | vestir |

Os que se vestem ou se usam ficam com você para sempre, e por isso só se faz um de cada. Também dá para comprá-los prontos: o dente no ourives, e o resto na selaria.

```gdscript
static func entregar(produto: String, partida: Object) -> void:
	if not regra(produto).has("item"):
		por(produto, regra(produto).rende, partida)
	elif not regra(produto).item in partida.itens:
		partida.itens.append(regra(produto).item)
```

- **`if not regra(produto).has("item")`**: é coisa de vender, como a bolsa?
- **`por(...)`**: então vai para a despensa.
- **`elif not ... in partida.itens`**: é coisa de usar, e você ainda não tem. Esta checagem cobre o caso de ter comprado botas enquanto as suas curtiam.
- **`append`**: entra na lista do que é seu.

## 4. Quanto vale

Quem compra é a **selaria**, a feira e o engenho. A primeira unidade do dia vale o preço cheio, e cada uma igual vale 85% da anterior:

preço da unidade *n* = preço cheio × 0,85ⁿ⁻¹

Duas peles de onça-parda, no mesmo dia:

- primeira: 15 × 0,85⁰ = 15 × 1 = **15**
- segunda: 15 × 0,85¹ = 12,75, que arredonda para **13**
- total: **28**, e não 30

Por isso compensa vender coisas variadas, ou esperar o dia seguinte.

**Trabalhar compensa?** Para a bolsa de jacaré: o couro vale 12 e a cola vale 5, 17 no total. A bolsa vale 24. O ganho é 24 − 17 = 7 moedas, ou 7 ÷ 17 ≈ 41%. Um teste confere que toda obra de vender vale mais que o material cru, e no máximo duas vezes e meia.

Os preços dos couros dos bichos que atacam são os que o jogo já pagava em moeda. O que muda é que agora é preciso levar o couro a quem compra.

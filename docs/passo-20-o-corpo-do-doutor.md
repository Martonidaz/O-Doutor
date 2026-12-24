# O corpo do doutor: bebida, pijama e asseio, linha a linha

O estado do doutor agora muda a conversa, a consulta, a porta dos outros, o fôlego, a tela e a reputação. E todo dia começa em casa, de pijama.
Os números foram inventados para o jogo e não servem como informação médica.

## Como ver no jogo

1. Durma. Você acorda ao lado da cama, de pijama e touca.
2. No **baú**, a tecla E veste a roupa. Se esquecer, a **porta** pergunta antes de você sair.
3. A **tina e o espelho** ficam no canto, perto da porta: banho, barba e cabelo.
4. No menu (**M**), a linha "Você está..." diz como o corpo vai.

### O que cada estado muda

| Estado | Quando | Convencer | Porta dos outros | Cada consulta | Mais |
|---|---|---:|---:|---|---|
| Alegre | uma dose | +10 | | | |
| Tonto | mais de 0,35 de bebida | +10 | | −1 honra | uma pergunta a menos |
| Bêbado | mais de 0,5 | −10 | −20 | −3 honra, −3 fama | os números do caderno somem, 70% do fôlego |
| Ressaca | dormiu tonto ou bêbado | −5 | | | uma pergunta a menos, 80% do fôlego. Água cura |
| Doente | pegou uma doença | −5 | −10 | −1 fama | uma pergunta a menos |
| De pijama | não trocou de roupa | −15 | −15 | −3 fama | a rua comenta |
| Sujo | 4 noites sem banho | −10 | −10 | −2 fama | 30% mais risco de adoecer |
| Desgrenhado | 5 noites sem barba ou 20 sem cabelo | −5 | −5 | | aparece no corpo |
| Bem | banho hoje, sem fome, sem sede e nada do resto | +5 | | | 15% mais fôlego |

Várias coisas a menos nunca tiram mais de **uma** pergunta, e a chance de convencer nunca fica abaixo de 5%.

### De pijama na rua

A primeira pessoa que vê custa 3 de fama e soma 10 de suspeita. Cada uma das outras, de 9 em 9 segundos, custa 1 de fama e soma 6 de suspeita. Depois de seis pessoas, a vila cansa do assunto. O soldado aparece com 25 de suspeita e pode prender.

### Onde você acorda

Quem dorme noutra cidade acorda num quarto de pouso, e a porta dá naquela cidade. Quem foi preso, caiu na rua ou bebeu até apagar não dormiu em cama: acorda na rua, com a roupa de ontem, e suja o equivalente a três noites.

## A matemática, do zero

### 1. O que se soma e o que se multiplica

Bêbado (−10) e de pijama (−15), a chance de convencer muda assim:

```
−10 + (−15) = −25 pontos
```

O fôlego é diferente. Ele é uma **parte** do que você tem: 0,7 quer dizer "sobram 70%". Bêbado (0,7) e de ressaca (0,8):

```
0,7 × 0,8 = 0,56     sobram 56%
```

Por que não somar aqui? Porque a ressaca tira 20% **do que sobrou**, e não do total. O começo de cada conta também muda: a soma começa em **0** e a multiplicação começa em **1**, porque são os números que não mudam nada (`x + 0 = x` e `x × 1 = x`). Eles se chamam *elementos neutros*.

### 2. Quando o soldado aparece

A suspeita depois de `n` pessoas é uma reta: começa em 10 e sobe 6 a cada nova pessoa.

```
s(n) = 10 + 6 × (n − 1)
```

Queremos `s(n) ≥ 25`:

```
10 + 6 × (n − 1) ≥ 25
     6 × (n − 1) ≥ 15        tirando 10 dos dois lados
          n − 1  ≥ 2,5       dividindo por 6
               n ≥ 3,5
```

Não existe meia pessoa, então é na **quarta**. São cerca de `2 + 3 × 9 = 29` segundos de rua, se sempre houver alguém por perto.

## O código, linha a linha

### `regras/estado.gd`

```gdscript
const PESOS := {
	"bebado": {"palavra": -10, "porta": -20, "pergunta": 1, ...},
	...
}
```

Uma tabela: cada estado aponta para o que ele muda. Um campo que não aparece não muda nada. Criar um estado novo é escrever uma linha aqui, e não espalhar `if` pelo jogo.

```gdscript
static func soma(estados: Array[String], campo: String) -> int:
	var total := 0
	for estado in estados:
		total += int(PESOS[estado].get(campo, 0))
	return total
```

1. `total` começa no elemento neutro da soma.
2. O `for` passa por cada estado de agora.
3. `get(campo, 0)` procura o peso e devolve 0 se ele não existir.
4. `vezes` é igual, com `1.0` no lugar do 0 e `*=` no lugar do `+=`.

```gdscript
	if lista.is_empty() and partida.asseio.banho == 0 and ...:
		lista.append("bem")
```

"Bem" é a falta de tudo o mais. Por isso ele é conferido por último.

### `regras/partida.gd`

| Código | O que faz |
|---|---|
| `estados()` | A lista do que vale agora. Qualquer parte do jogo pode perguntar. |
| `asseio` | Quantas noites desde o último banho, a última barba e o último corte. |
| `cuidar_de_si("banho")` | Volta aquele contador para zero. |
| `dormir(na_cama)` | `true`, que é o normal, dá pijama. `false` é a cadeia ou o chão. |
| `visto_de_pijama()` | Cobra a fama e a suspeita. Devolve falso depois da sexta vez no dia. |

### Os outros arquivos

| Arquivo | O que mudou |
|---|---|
| `vila/asseio.gd` | A tina, o espelho, a manhã, a pergunta na porta, os olhares na rua e as bordas da tela. |
| `regras/guarda_roupa.gd` | `no_corpo` põe o pijama **por cima** da roupa escolhida, sem apagar a escolha. |
| `vila/figurino.gd` | O desenho do pijama, da touca, da barba por fazer e do cabelo grande. |
| `telas/consulta.gd` | Bêbado, as porcentagens viram `??`, e a ordem delas deixa de ajudar. |
| `vila/moradas.gd` | Quem abre a porta repara em como você está. |

## Conferir você mesmo

```
godot --headless --path . --script res://testes/testar.gd
godot --headless --path . --fixed-fps 60 --script res://testes/jogar_asseio.gd
```

## Para experimentar

1. No papel: sujo e desgrenhado, quantos pontos você perde para convencer? E se também estiver de pijama?
2. Mude `VEXAME_DE_NOVO` para somar 3 de suspeita. Refaça a conta da seção 2: com seis pessoas no máximo, o soldado ainda aparece?
3. Troque o `1.0` de `vezes` por `0.0` e rode os testes. Por que tudo dá zero?

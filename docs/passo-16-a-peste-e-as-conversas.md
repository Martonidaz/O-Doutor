# Passo 16: os dias da bexiga e as conversas de fim de tarde, linha a linha

Quatro cenas novas entre dezembro de 1878 e janeiro de 1879, e seis conversas para depois do trabalho. O texto veio do roteiro que você aprovou.

## Como ver no jogo

| O quê | Quando aparece |
|---|---|
| As casas marcadas | na praça, um dia depois da cena de Fortaleza |
| Sessenta doses | na noite do dia seguinte |
| O braço do povo | na frente da igreja, no outro dia |
| A terra de ninguém | na noite seguinte, já em janeiro de 1879 |
| Conversas de fim de tarde | depois do último doente, uma por dia, com um **!** em cima de quem chama |

As conversas são opcionais. Quem está com o **!** atende no **E**, e aparece no minimapa.

| Conversa | Quem chama | Abre depois de |
|---|---|---|
| A alça da mala | Luzia | Damião |
| O homem que mandou lavar as mãos | Dona Zefa | a noite da bexiga |
| O anel do pastor | Salustiano | o mapa das mortes |
| Quem bate à porta | Padre Elias | o acampamento do bando |
| A mesma palavra | Inácia | a cadeia |
| Os homens da jangada | Joana, na estrada | a volta de 1885, e só até a última consulta |

Quem já passou desse ponto da história numa partida guardada não volta para a peste. Para ver as quatro cenas, comece uma partida nova.

## O que é verdade e o que é do jogo

- **Fortaleza, 1878:** o roteiro traz as fontes dos 1.004 enterros num só dia de dezembro. Nicolau arredonda para mil.
- **As mãos:** o doutor de Viena é Ignaz Semmelweis. A enfermaria dele caiu de cerca de 18% de mortes, em abril de 1847, para 1,2% em julho do mesmo ano ([tabela da época](https://en.wikipedia.org/wiki/Historical_mortality_rates_of_puerperal_fever)).
- **A lei de 1871** é a do Ventre Livre. **O Ceará** acabou com a escravidão em [25 de março de 1884](https://www.unifor.br/web/guest/-/data-magna-no-ceara-entenda-o-feriado-e-a-importancia-do-marco-historico-na-luta-contra-a-escravidao), depois da [greve dos jangadeiros](https://mais.opovo.com.br/reportagens-especiais/dragoes-do-ceara/2021/08/28/140-anos-da-greve-contra-a-escravidao-a-jangada-perdida-do-dragao-do-mar.html), de 1881.
- **É invenção do jogo:** a vila de 400 pessoas, as doses, quanto cada escolha protege e todos os personagens de Olho d'Água.

## A matemática, do zero

### 1. Por que a peste cresce

Inácia conta: 4 doentes, cada um passa para 3.

```
4 × 3 = 12        12 × 3 = 36        36 × 3 = 108
```

Cada passo **multiplica** por 3. Isso se chama **crescimento exponencial**. O número 3 tem nome: é o **R₀** (lê-se "erre zero"), quantas pessoas um doente contamina quando ninguém está protegido.

### 2. Quantos precisam estar protegidos

Agora imagine que metade da vila já não pega a doença. O doente continua encontrando 3 pessoas, mas só metade delas adoece:

```
3 × metade = 3 × 0,5 = 1,5
```

A doença ainda cresce, porque 1,5 é maior que 1. Ela só encolhe se cada doente passar para **menos de 1**. Vamos achar o ponto exato. Chame de `p` a parte protegida. A parte que ainda pega é o resto, `1 − p`:

```
3 × (1 − p) = 1           cada doente passa para exatamente um
    (1 − p) = 1 ÷ 3       divide os dois lados por 3
          p = 1 − 1/3     passa o p para um lado e o 1/3 para o outro
          p = 2/3
```

Dois terços. Em 400 pessoas:

```
400 × 2/3 = 266,66...
```

Não existe 0,66 de pessoa, e 266 ainda não chega. Então arredonda para cima: **267**. Isso se chama **imunidade de grupo**: quem não se vacinou também fica protegido, porque a doença não encontra caminho até ele.

A fórmula geral é `1 − 1/R₀`. Quanto mais contagiosa a doença, mais gente precisa se proteger:

| R₀ | 1 − 1/R₀ | Parte da vila |
|---|---|---|
| 2 | 1 − 0,5 | 50% |
| 3 | 1 − 0,333 | 67% |
| 5 | 1 − 0,2 | 80% |

### 3. A conta das suas escolhas

A vila começa com 40 pessoas que já tiveram a doença. Cada escolha soma:

| Cena | Escolha | Protege |
|---|---|---|
| As casas marcadas | fechar as casas e levar comida | 90 |
| | expulsar os doentes | 40 |
| | vender um passe | 0 |
| Sessenta doses | vacinar quem cuida | 60 |
| | vender a quem paga mais | 30 |
| | vender água | 0, e nada mais soma depois |
| O braço do povo | dizer a verdade | 70, ou 100 com oratória no nível 3 |
| | dizer que é bênção | 100 |
| | chamar os soldados | 50 |

| Total | A vila |
|---|---|
| 267 ou mais | **salva**: doze enterros |
| de 150 a 266 | **ferida**: 110 pessoas a menos |
| menos de 150 | **quase morta**: restam 110 |

O melhor caminho honesto, para quem nunca treinou a fala, dá `40 + 90 + 60 + 70 = 260`. **Faltam 7.** Com oratória no nível 3, dá 290. Com a mentira da bênção, também dá 290. Os dois salvam, e a pergunta do jogo é se são a mesma coisa.

A mesma habilidade serve às duas escolhas, como você pediu: a oratória é neutra.

## O código, linha a linha

### `regras/historia.gd`

```gdscript
const VILA := 400
const PASSA_PARA := 3.0

static func precisa_proteger() -> int:
	return ceili(VILA * (1.0 - 1.0 / PASSA_PARA))
```

1. `VILA` e `PASSA_PARA` são as duas únicas entradas da conta. Troque o 3.0 por 5.0 e todo o resto se ajusta.
2. `3.0` tem ponto de propósito. Com `3`, a divisão `1 / 3` entre inteiros daria **0**, e a vila inteira precisaria de vacina.
3. `ceili` arredonda para cima e devolve um inteiro. O nome vem de *ceiling*, teto.

```gdscript
static func vila_depois(protegidos: int) -> String:
	if protegidos >= precisa_proteger():
		return "peste_salva"
	return "peste_ferida" if protegidos >= 150 else "peste_morta"
```

1. Recebe um número e devolve uma **marca**, a palavra que a história guarda.
2. O primeiro `if` já sai da função. Por isso a última linha só decide entre as duas que sobram.

```gdscript
	if parte.has("se_nao") and parte.se_nao in marcas:
		return false
```

`se_nao` é o contrário do `se` que já existia: a fala aparece só se a marca **não** estiver lá. O `has` vem primeiro porque o `and` para no primeiro falso. Sem ele, o jogo procuraria um campo que a maioria das falas não tem.

`tarde` escolhe a conversa de hoje. Ela devolve um dicionário vazio se ainda há doente, se já houve conversa hoje ou se nenhuma abriu. A da jangada é a primeira da lista porque é a única que tem prazo.

### `regras/partida.gd`

```gdscript
	if efeitos.has("protege") and not "peste_agua" in marcas:
		var fala_bem: bool = efeitos.has("protege_bem") and nivel("oratoria") >= 3
		protegidos += int(efeitos.protege_bem if fala_bem else efeitos.protege)
```

1. Só entra se a escolha protege alguém e se você não vendeu água por vacina.
2. `fala_bem` é verdade se aquela escolha tem um segundo valor **e** a sua oratória chegou ao nível 3.
3. `A if condição else B` escolhe um dos dois valores. `int` está ali porque todo número que vem de um arquivo `.json` chega com vírgula.

`protegidos` entrou na lista `GUARDADOS`, que é o que vai para o arquivo da partida.

### `vila/cena.gd`

| Função | O que faz |
|---|---|
| `convidar` | Põe o **!** em cima de quem chama. Luzia e Joana não moram na rua, então ganham um boneco. |
| `conversar` | Guarda a cena da noite numa variável, toca a conversa e devolve a cena da noite ao lugar. |
| `falas` | Na fala com `caderno`, troca `{caderno}` por uma resposta sua, sorteada. Quem nunca parou para conversar não vê essa fala. |

`conversar` não toca nada por conta própria: usa `tocar`, a mesma função das cenas da história.

### Outros arquivos

- `vila/moradas.gd`: quem está chamando para conversar não vai para casa enquanto espera.
- `vila/perigo.gd`: a praça tinha 9 pessoas andando. Com a vila ferida são 6, e com a vila quase morta são 3.
- `textos/historia.json`: as cenas estão em `cenas`, e as conversas em `tardes`. O efeito `protege` é o número da tabela acima.

## O que muda depois

- A chuva, o São João e a última consulta têm uma fala diferente para cada vila que sobrou. Na última consulta também muda quanta gente está na rua.
- Quem aceitou metade da terra recebe 5 moedas por noite a partir de 1885.
- O final lembra a peste, a água vendida e a terra.
- Se você entregou Joana, na conversa com Zefa ou dentro da casa dela, o armário da sacristia está vazio. Em 1885, só o filho dela vem pela estrada.

## Conferir você mesmo

```
godot --headless --path . --script res://testes/testar.gd
godot --headless --path . --fixed-fps 60 --script res://testes/jogar_historia.gd
```

O primeiro confere as contas, inclusive os sete que faltam. O segundo joga a história inteira por dois caminhos, com as quatro cenas e as seis conversas.

## Para experimentar

1. Mude `PASSA_PARA` para `2.0`. Quantos precisam estar protegidos? Faça a conta no papel antes de rodar.
2. Com `PASSA_PARA := 5.0`, algum caminho ainda salva a vila? Some os maiores valores da tabela e compare com 320.

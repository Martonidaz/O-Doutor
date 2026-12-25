# Passo 23: a roça, a pesca, a caça e o gado

Até aqui o doutor só trabalhava com gente. Este passo dá a ele a vida em volta da vila: um pedaço de chão para plantar, três águas para pescar, rastros para seguir e uma boiada que atravessa a rua duas vezes por dia, com dois vaqueiros que falam com todo mundo.

## O que dá para fazer

| Onde | O quê | Como |
|---|---|---|
| Perto do açude | Roça com 8 canteiros e 11 plantas | Escolha a semente, regue e espere os dias |
| Açude, rio e mar | Pesca de vara com 10 peixes | Seu Libório vende a vara. Fique na beira e olhe para a água |
| Mato em volta | Dois rastros por dia, de preá, mocó ou cutia | Siga, ande quando o bicho come e pare quando ele olha |
| Rua do meio | A boiada do coronel | De manhã vai ao açude, à tarde volta ao curral |

A colheita, o peixe e a carne vão para a despensa. Dá para comer, vender na feira ou, com três comidas, montar uma cesta para quem tem fome.

## As sementes que a história traz

A partida começa com feijão, milho e mandioca. As outras oito chegam assim:

| Semente | Quando chega |
|---|---|
| Jerimum | depois da cena dos retirantes |
| Mastruz | quando Zefa vira amiga, ou depois da cena dos meninos |
| Capim-santo | no nível 2 de plantas |
| Babosa | no nível 3 de plantas, ou depois da bexiga |
| Gergelim | depois da cena de Damião |
| Melancia | depois da cena da chuva |
| Cana | com duas cidades abertas |
| Algodão mocó | com três cidades abertas |

Chega no máximo uma por manhã, para cada uma ter a sua notícia.

## Os arquivos

As contas ficam em `regras/` e não sabem que existe uma tela. O que se vê fica em `vila/`. Assim o teste roda centenas de noites em segundos.

| Conta | Desenho |
|---|---|
| `regras/roca.gd` | `vila/roca.gd` e `vila/lavoura.gd` (as plantas) |
| `regras/pesca.gd` | `vila/pesca.gd` |
| `regras/caca.gd` | `vila/caca.gd` |
| `regras/gado.gd` | `vila/gado.gd` e `vila/boi.gd` (o corpo do boi) |

`vila/campo.gd` junta os quatro. Todo texto está em `textos/campo.json`.

## A roça, linha a linha

Esta é a noite de um canteiro:

```gdscript
if canteiro.regado:
	canteiro.cresceu = minf(canteiro.cresceu + 1.0, regra.dias)
	canteiro.seco = 0
elif not madura(canteiro):
	canteiro.seco += 1
	if regra.rustica:
		canteiro.cresceu = minf(canteiro.cresceu + NO_SECO, regra.dias)
	elif canteiro.seco >= SEDE:
		canteiro.merge(vazio(), true)
		return "morreu"
```

1. `if canteiro.regado`: houve água hoje, da cabaça ou da chuva?
2. `cresceu + 1.0`: um dia com água vale um dia de crescimento. `minf` devolve o menor de dois números, e aqui impede a planta de passar do tamanho de madura.
3. `seco = 0`: a contagem de sede recomeça. São três dias **seguidos** que matam, e não três no total.
4. `elif not madura`: planta madura não sofre. Ela espera a colheita.
5. `seco += 1`: mais um dia sem água.
6. `if regra.rustica`: mandioca, babosa, gergelim e algodão crescem meio dia (`NO_SECO = 0,5`) em vez de morrer.
7. `elif seco >= SEDE`: nas outras, o terceiro dia seco apaga o canteiro.
8. `merge(vazio(), true)` escreve um canteiro vazio por cima do velho. O `true` quer dizer "pode sobrescrever".

**Exemplo.** A mandioca pede 5 dias. Regada sempre, fica pronta em 5 noites. Sem nenhuma rega, em `5 ÷ 0,5 = 10` noites. O milho, sem rega, morre na terceira.

### Vale a pena cercar?

O gado anda solto. Sem cerca, em cada noite com alguma coisa madura há 30% de chance de ele comer um canteiro.

A chance de escapar **uma** noite é `1 − 0,3 = 0,7`. Para escapar de várias seguidas, multiplica-se, porque cada noite é um sorteio novo:

| Noites com coisa madura | Chance de escapar de todas |
|---|---|
| 1 | 0,7 = 70% |
| 2 | 0,7 × 0,7 = 49% |
| 5 | 0,7⁵ = 17% |

Quem colhe no mesmo dia nunca corre risco. Quem deixa madurar e esquece precisa da cerca, que custa 25 moedas.

## A pesca, linha a linha

### Que peixe morde

Cada peixe tem um peso no sorteio. Peso não é porcentagem: é só "quantas fichas ele tem na urna".

```
chance de um peixe = fichas dele ÷ fichas de todos
```

No açude, sem isca, há 30 fichas de piaba, 20 de cangati, 18 de piau e 12 de traíra. São 80. Antes disso, 5% das vezes vem uma bota, então os peixes dividem os 95% que sobram:

```
traíra sem isca = 12 ÷ 80 × 95% = 14,2%
```

A minhoca multiplica as fichas da traíra por 2 e as do cangati por 1,5. O total vira `30 + 30 + 18 + 24 = 102`:

```
traíra com isca = 24 ÷ 102 × 95% = 22,4%
```

As fichas dobraram, mas a chance não: o total também cresceu.

### O tamanho

```gdscript
lerpf(regra.kg[0], regra.kg[1], pow(dado.randf(), 2.0))
```

1. `randf()` sorteia um número de 0 a 1.
2. `pow(x, 2.0)` é `x × x`. Entre 0 e 1, isso sempre diminui: `0,5 × 0,5 = 0,25`.
3. `lerpf(a, b, t)` anda de `a` até `b`: com `t = 0` dá `a`, com `t = 1` dá `b`.

Resultado: metade das traíras (0,5 a 2,5 kg) pesa menos de `0,5 + 2,0 × 0,25 = 1 kg`. Peixe grande existe, mas é raro.

### A briga

A linha tem uma tensão de 0 a 1. Se chega a 1, arrebenta.

- Cada puxada soma `0,22 × força do peixe`. Se ele está correndo, soma 2,2 vezes isso.
- O tempo tira 0,38 por segundo.

Numa piaba (força 0,5) a puxada custa 0,11. Numa garoupa (força 1,75) custa 0,385, e durante a corrida custa 0,85: duas seguidas arrebentam. No teste, um jogador calmo simulado tirou 200 de 200 peixes de cada espécie. Um que só aperta sem parar perdeu todas as espécies, menos a piaba.

## A caça

O bicho alterna entre comer e olhar em volta. Comendo, só ouve quem corre. Olhando, percebe qualquer passo dentro da distância de medo dele. Chegando a 1,7 metro dá para agarrar, e aí a escolha é levar ou soltar. Algumas são fêmeas com filhote.

Passar de quatro bichos em sete dias fecha o mato por três dias. A regra existe para a caça não virar fonte de comida sem fim.

A arapuca trabalha de noite. A chance é 50% no nível 1 de bichos e sobe 8 pontos por nível, até 90%.

**Como testar uma coisa que depende de sorte?** O teste arma mil arapucas no nível 2, em que a chance é 58%. O esperado é 580, mas quase nunca dá 580 certo. O desvio típico é:

```
raiz de (1000 × 0,58 × 0,42) = raiz de 243,6 ≈ 15,6
```

O teste aceita até 48 para cada lado, que são uns 3 desvios. Deu 581. Se alguém mudar a regra para 50%, o resultado cai perto de 500 e o teste acusa.

## O gado e os vaqueiros

Gonçalo e Dimas são personagens com voz, conversa e amizade. Dimas vai na frente e Gonçalo atrás. No caminho trocam frases com Mocinha, Gerôncio, Juca, Maroca e Libório, e cada um responde.

De seis em seis dias acontece uma coisa: um bezerro se perde e berra até você achar, ou uma vaca adoece. Dá para tratar com erva, vender tônico (que não cura) ou dizer que não sabe. Para quem é conhecido, há uma caneca de leite.

### Como cinco bois andam em fila

```gdscript
var metros := frente - sentido() * (i * Gado.FILA - adiante)
```

1. `frente` é quantos metros o primeiro da fila já andou.
2. `i` é o lugar na fila: 0 é o primeiro.
3. `FILA` é 2,3 metros, o espaço entre um e outro.
4. `sentido()` vale 1 na ida e −1 na volta. Na volta os metros diminuem, e "atrás" passa a ser o número maior.
5. `adiante` serve para perguntar "onde ele estará daqui a pouco?", e assim saber para onde olhar.

Só um número muda por quadro (`frente`), e todos os lugares saem dele. Por isso nenhum boi entra no outro. Se o médico para na frente, a fila espera.

A hora do jogo pula a cada paciente. Quem estiver no meio da rua acaba a viagem antes de mudar de rumo, senão os bois cortariam caminho por dentro das casas.

## O que é fato e o que é invenção

As pessoas, as falas e os preços são inventados. O resto foi conferido, ou está marcado:

- **Gado solto.** Processos da segunda metade do século XIX, no Ceará, falam de animais soltos que "entravam nas roças de outro e as danificavam", e de vizinhos acusados de "manterem roças sem cercas". [Santos, UFC](https://repositorio.ufc.br/bitstream/riufc/29717/1/2008_art_mssantos.pdf). É de onde saíram a cerca e a dívida de Gonçalo.
- **Tilápia não havia.** As primeiras foram postas nos açudes a partir de 1957. [Torres, UFC](https://repositorio.ufc.br/ri/bitstream/riufc/43880/1/1995_tcc_imtorres.pdf). O tucunaré também ficou de fora como peixe trazido de fora, mas não achei o ano em que chegou.
- **Algodão mocó.** É perene e aguenta ano de seca. O primeiro registro no Seridó é de cerca de 1860, e a origem dele é discutida. [Embrapa](https://www.infoteca.cnptia.embrapa.br/infoteca/bitstream/doc/262793/1/ALGODOEIROMOCO.pdf).
- **Não conferido em fonte:** a lista de peixes que sobrou e a pelagem dos bois são do meu conhecimento geral. Os remédios de planta são costume popular, e não recomendação médica.
- **Encurtado de propósito:** milho leva meses, e aqui leva 4 dias.

## Escolhas que são fáceis de mudar

- Caça não dá dinheiro alto e tem limite por semana.
- A erva plantada é a mesma erva da mala: mastruz, capim-santo e babosa rendem "ervas".
- Quem perde a última semente ganha uma de um vizinho. Ninguém fica travado.
- Todos os números estão no começo de cada arquivo de `regras/`.

## Quanto pesa no celular

Medido com `testes/medir.gd` antes e depois, em 18 vistas. A média foi de 654 para 666 desenhos por quadro (+2%, juntando duas medidas de depois). A pior vista, da estrada para a vila, foi de 1.289 para cerca de 1.408 (+9%): é a boiada na rua, e só de manhã. A mesma medida, repetida sem mudar nada, varia até 54 desenhos por causa de quem está passando.

Cada boi custa sete desenhos: cada parte que se mexe é uma malha só, com a cor guardada em cada ponta. As plantas de um canteiro também são uma malha só.

## Conferir você mesmo

```
godot --headless --path . --script res://testes/testar_campo.gd
godot --headless --path . --fixed-fps 60 --script res://testes/jogar_campo.gd
```

O primeiro confere as contas. O segundo joga de verdade: planta, colhe, pesca nas três águas, segue um rastro, leva o bezerro e espera a boiada atravessar a rua.

## Para experimentar

1. Mude `SEDE` para 2 e rode o primeiro teste. Quais linhas falham?
2. Com `CHANCE_DO_GADO = 0,1`, qual é a chance de escapar de 5 noites? (Dica: `0,9⁵`.)
3. Dê 60 fichas à traíra. A chance dela sem isca vai para quanto? Faça a conta antes de olhar no jogo.

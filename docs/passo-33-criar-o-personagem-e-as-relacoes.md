# Passo 33: criar o personagem, o preconceito e os afetos

Antes de começar, você segue com Bento, segue com Teresa ou cria outra pessoa. O corpo e o passado mudam como certos moradores tratam você. Alguns recusam atendimento por causa da cor ou do sexo, outros fazem piada, e você decide o que fazer. Entre eles também há puxa-sacos, admiradores, amores calados e implicâncias.

| Arquivo | O que faz |
|---|---|
| `regras/criacao.gd` | os corpos possíveis e os passados |
| `regras/preconceito.gd` | quanto cada um desconfia, e o que faz mudar |
| `regras/afetos.gd` | quem sente o quê por quem |
| `menu/criar.gd` | a tela de criar |
| `telas/desconfianca.gd` | a recusa, antes da consulta |
| `vila/preconceito.gd` | a piada na rua e o pedido de desculpa |
| `vila/afetos.gd` | as perguntas na conversa e o livro da vila |
| `textos/criacao.json`, `textos/preconceito.json`, `textos/afetos.json` | as falas |
| `testes/testar_preconceito.gd` | confere as contas |
| `testes/jogar_criacao.gd` | cria alguém no menu e vive na vila com ela |

## 1. Os três caminhos

| Caminho | O que traz |
|---|---|
| Bento | vigor e oratória. A gente do braço gosta dele, e o coronel, não |
| Teresa | plantas e carisma. As mulheres da vila a recebem bem, e parte dos homens não aceita mulher na medicina |
| Criar | você escolhe sexo, pele, altura, corpo, rosto, nariz, olhos, cabelo e um de cinco passados |

![A tela de criar o personagem, com o corpo à esquerda e as escolhas à direita](imagens/criar.jpg)

O jogo tem dois irmãos, e isso continua. Quem você cria fica no lugar de Bento ou de Teresa, conforme o sexo, e o outro vem junto com a pele parecida.

Tudo o que a tela decide cabe num dicionário:

```gdscript
{"origem": "enfermaria", "corpo": {"pele": 8, "altura": 1.6, "peso": 0.5, ...}, "cabelo": "trancas"}
```

Ele pode vir de um arquivo estragado ou de outro aparelho, pela rede. Por isso passa por um filtro:

```gdscript
limpo.altura = clampf(numero(vindo, "altura", limpo.altura), ALTURA.x, ALTURA.y)
```

- **`numero(vindo, "altura", ...)`**: devolve a altura que veio, se for um número de verdade. Se for texto, infinito ou nada, devolve a comum.
- **`clampf(x, menor, maior)`**: se `x` passa da ponta, fica na ponta. Uma altura de 9 metros vira 1,95.

## 2. Quanto alguém desconfia

Cada pessoa com preconceito tem dois números, de 0 a 100: onde começa e até onde consegue descer.

```gdscript
"cor": {"Honorio": [85, 40], "Belmira": [60, 0], ...}
```

Dona Belmira pode mudar por completo. O coronel, não: o mínimo dele é 40.

O **grau** de hoje é:

```
grau = limitar(começo × força + mudou, mínimo × força, 100)
```

- **força** diz quanto aquele motivo vale para quem está jogando. Vai de 0 a 1.
- **mudou** é a soma de tudo o que você já fez com aquela pessoa.

Para o sexo, a força é 1 se você joga com ela e 0 se joga com ele. Para a cor, ela sobe com o tom da pele, que vai de 0 a 9:

```
força = limitar((tom - 3) / 3, 0, 1)
```

| Tom | Conta | Força |
|---|---|---|
| 3 ou menos | (3 - 3) / 3 | 0 |
| 4 | 1 / 3 | 0,33 |
| 5 | 2 / 3 | 0,67 |
| 6 ou mais | 3 / 3 | 1 |

Isto se chama **rampa**: parada no começo, sobe em linha reta e para no fim. Escolhi uma rampa, e não um "sim ou não", porque o preconceito da época também variava com o tom.

O grau diz o que a pessoa faz:

| Grau | O que acontece |
|---|---|
| 50 ou mais | diz na cara, faz piada e pode recusar a consulta |
| 20 a 49 | desconfia calada: escuta menos e abre menos a porta |
| menos de 20 | passou |

## 3. No consultório

Antes da primeira pergunta, a pessoa diz que não quer ser atendida por você. São quatro respostas:

| Resposta | Se dá certo | Se não dá |
|---|---|---|
| Responder à altura | o grau cai 12, +1 de fama | atende com uma pergunta a menos |
| Não responder | +1 de honra, atende com uma pergunta a menos | |
| Exigir respeito | o grau cai 4, mas a amizade também | ela vai embora, e a fama cai |
| Mandar procurar outro | ela vai embora, a fama cai 2 | |

![Dona Belmira recusa a consulta, e há quatro respostas](imagens/recusa.jpg)

Não há outro médico por perto. Quem vai embora volta no dia seguinte, com a mesma doença e com menos orgulho: o grau cai 22.

O código lê uma tabela em vez de ter um `if` para cada caso:

```gdscript
var regra: Dictionary = onde[como]
var deu: bool = not regra.has("jeito") or p.dado.randf() * 100 < p.chance_do_jeito(regra.jeito, quem)
var efeito: Dictionary = regra["sim" if deu else "nao"]
```

- **`onde[como]`**: a linha da tabela para a resposta escolhida.
- **`not regra.has("jeito")`**: ignorar não depende de sorte, então já deu certo.
- **`randf() * 100 < chance`**: `randf()` sorteia um número de 0 a 1. Vezes 100, ele fica abaixo de 33 em 33% das vezes. É assim que uma chance vira um "sim" ou um "não".
- **`regra["sim" if deu else "nao"]`**: pega a coluna certa.

## 4. O que faz alguém mudar

Curar pesa mais que qualquer resposta. Cada caso que vira notícia mexe no grau de quem se tratou:

| Notícia | Grau |
|---|---|
| remédio certo | -18 |
| melhorou sozinho | -12 |
| errado | +10 |
| envenenou | +25 |
| descobriu que foi enganado | +12 a mais |

Dona Belmira começa em 60. Uma cura certa leva a 42, e ela passa do limite de 50: **pede desculpa**. Duas curas levam a 24. Com a desculpa aceita, que vale -15, ela chega a 9: **aprendeu**, e fala bem de você na feira.

Quem tem o mínimo acima de 20, como o coronel, nunca pede desculpa. O melhor que acontece é ele se calar, e a vila comenta o silêncio.

Você pode aceitar a desculpa, pedir que a pessoa diga aquilo na feira, ou não aceitar. O jogo não castiga quem não aceita.

Certos moradores compram a briga por você, se já gostam de você: Dona Rita, Seu Bastião, Luzia, Dona Zefa, Irmã Celeste e outros.

## 5. Os afetos

Cada afeto é uma seta, de quem sente para quem é o alvo. Seu Januário bajula o coronel, e o coronel nem repara.

| Tipo | Exemplo | No laço dos dois | No eco |
|---|---|---|---|
| bajula | Seu Ambrósio, do coronel | +25 | 30% |
| admira | Chico, da professora Luzia | +20 | 30% |
| ama | Juca, de Dona Rita | +20 | 30% |
| despeito | Seu Bastião, de Juca | -25 | -20% |
| preconceito | Seu Ambrósio, de Seu Jacó | -30 | 0 |

O **eco** é o que chega em quem gosta da pessoa que você agradou. Se a amizade do coronel sobe 20, a de Seu Ambrósio sobe 30% disso, que dá 6. Com sinal negativo é ao contrário: ajudar Juca desagrada Seu Bastião.

Há dois limites de propósito:

- **O eco anda só um passo.** Se ele tivesse eco, e esse eco tivesse outro, um agrado daria a volta na vila inteira.
- **O eco ruim para em -10.** Abaixo de -15 a pessoa vira inimiga, e ninguém deve virar seu inimigo só porque você ajudou um rival.

Na conversa, pergunte de quem a pessoa gosta. Depois dá para levar um recado de amor, que soma 24 ao laço dos dois e pode acabar em casamento, ou discordar de uma implicância. O livro da vila, na página **Quem se dá com quem**, guarda o que você ouviu.

Com fama de 75 para cima, aparecem os puxa-sacos do doutor. Abaixo de 45 eles somem. São dois números, e não um, para ninguém ficar indo e voltando quando a fama treme perto do limite. Esse truque se chama **histerese**, e é o mesmo do termostato de uma geladeira.

## 6. O que é da época

- **Mulher na medicina.** Em 1878, o ano em que o jogo começa, as faculdades do Brasil ainda não aceitavam mulheres. Isso mudou com a [reforma do ensino de 1879](https://revistapesquisa.fapesp.br/uma-longa-jornada/). Maria Augusta Generoso Estrela estudava em Nova York desde 1876 e [se formou em 1881](https://en.wikipedia.org/wiki/Maria_Augusta_Generoso_Estrela). É dela que Teresa fala na consulta.
- **Um homem negro com diploma.** [Luiz Gama](https://revistapesquisa.fapesp.br/escravo-e-abolicionista/) teve licença para advogar em 1869 e libertou mais de 500 pessoas escravizadas.
- **As falas.** O preconceito aparece como atitude de certas pessoas, com o vocabulário da época e sem xingamento. O jogo não dá razão a ele em nenhum final.

Os moradores e as falas são inventados.

## 7. Como conferir

```bash
ferramentas/rodar_testes.sh testar_preconceito jogar_criacao
```

O primeiro confere as contas sem abrir a vila. O segundo cria a Dandara no menu, ouve a piada do coronel, atende Dona Belmira, manda Seu Ambrósio embora, recebe ele no dia seguinte e leva o recado de Juca.

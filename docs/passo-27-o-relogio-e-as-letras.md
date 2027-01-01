# Passo 27: o relógio, as letras e o passeio

Neste passo a hora passou a andar sozinha, cada missão ganhou a letra de quem a pede, e o jogo passou a mostrar a casa, o consultório e o que fazer para a história avançar.

## O defeito: por que o dia não passava

Antes, a hora não era guardada em lugar nenhum. Ela era **calculada** a partir de quantos doentes você já tinha atendido:

```gdscript
static func hora_do_dia(atendidos: int, total: int) -> float:
	return lerpf(7.5, 17.4, clampf(float(atendidos) / total, 0.0, 1.0))
```

`lerpf(a, b, t)` é a **interpolação linear**: começa em `a`, termina em `b`, e `t` diz que fração do caminho já foi andada. A conta é `a + (b − a) × t`.

- Com 0 de 2 doentes, t = 0, e a hora é 7,5 (7h30).
- Com 1 de 2, t = 0,5, e a hora é 7,5 + 9,9 × 0,5 = 12,45 (12h27).
- Com 2 de 2, t = 1, e a hora é 17,4 (17h24).

Quem não atendia ninguém ficava com t = 0 para sempre. O sol parava às 7h30. E como dormir exigia ter atendido todos, o dia também não virava.

## A hora que anda (`regras/tempo.gd` e `vila/relogio.gd`)

Agora existe uma variável, `Partida.relogio`, que vai para o arquivo da partida. A cada quadro ela cresce um pouco:

```gdscript
const HORAS_POR_SEGUNDO := 1.0 / 60.0
...
Partida.relogio = minf(vila.hora_de_agora() + delta * Tempo.HORAS_POR_SEGUNDO, Tempo.AMANHECE)
```

- **`1.0 / 60.0`:** em 60 segundos seus passa 1 hora na vila. Então 1 segundo vale 1/60 de hora, que é 1 minuto.
- **`delta`:** quantos segundos se passaram desde o quadro anterior. A 60 quadros por segundo, é perto de 0,0167.
- **`delta * HORAS_POR_SEGUNDO`:** o pedaço de hora deste quadro. Multiplicar por `delta` faz a hora andar igual num celular lento e num computador rápido: menos quadros, mas cada um maior.
- **`minf(..., AMANHECE)`:** fica com o menor dos dois, e por isso a hora nunca passa do nascer do sol.

De 7h30 até 5h30 do dia seguinte são 22 horas, ou **22 minutos seus** para um dia inteiro sem atender ninguém.

### Depois da meia-noite: 24, 25, 26...

A hora não volta a zero à meia-noite. Uma da madrugada é 25, porque ainda é a noite do mesmo dia. Assim `hora > 18.2` continua a querer dizer "é noite" sem nenhum caso especial. Só na hora de escrever na tela se usa o **resto da divisão** por 24: 25,5 dividido por 24 dá 1 e sobra 1,5, que é 1h30.

### Atender ainda adianta o dia

```gdscript
return maxf(Partida.relogio, Tempo.hora_do_dia(Partida.atendidos_hoje, Partida.vagas))
```

`maxf` fica com o **maior**. Se o relógio marca 9h e você atende o primeiro de dois doentes, a conta antiga diz 12h27 e ela ganha. Se já são 15h, o relógio ganha. A hora só anda para a frente. Cada consulta também soma pelo menos uma hora (`CONSULTA`).

### O que acontece em cada hora

| Hora | O que muda |
|---|---|
| 11h | A manhã acaba. Quem trabalha na rua troca de lugar |
| 18h12 | O consultório fecha. Quem esperava volta amanhã, e a fama cai 1 ponto por pessoa |
| 21h30 | Madrugada. Quase todo mundo vai para casa |
| 2h | Um aviso: durma, ou o sol nasce com você acordado |
| 5h30 | O dia vira sozinho. Você continua onde estava, mas a vida não se recupera |

A hora **espera** durante conversas, consultas, cenas e com o menu aberto. E a vila não troca de período nem de dia no meio de uma briga, de uma fuga, de um incêndio ou de uma pescaria: a função `livre()` confere tudo isso antes.

## As letras (`vila/letreiro.gd`)

Em vez de "!" e "?", quem tem uma missão mostra a inicial do nome num disco, na rua e nos dois mapas.

```gdscript
static func inicial(nome: String) -> String:
	var palavras := nome.split(" ", false)
	for palavra in palavras:
		if palavra.to_lower() not in TRATAMENTOS:
			return palavra.left(1).to_upper()
	return palavras[0].left(1).to_upper() if palavras else "?"
```

- **`nome.split(" ", false)`:** corta o nome nos espaços. "Dona Zefa" vira ["Dona", "Zefa"].
- **`for palavra in palavras`:** olha uma palavra de cada vez, na ordem.
- **`not in TRATAMENTOS`:** pula "Dona", "Seu", "Padre" e outros. Sem isto, metade da vila seria "D" e a outra metade "S".
- **`palavra.left(1).to_upper()`:** a primeira letra, maiúscula. Para "Zefa", é Z.
- **última linha:** se todas as palavras eram tratamento, como em "Doutor", usa a primeira.

| Disco | O que quer dizer |
|---|---|
| Dourado | A história principal |
| Verde | O paciente do alpendre |
| Outras cores | As missões da vila |
| Cheio | Espera por você agora |
| Vazado | Uma história que ninguém começou |

O disco é uma imagem feita por conta: para cada ponto, mede-se a distância até o centro. Menor que o raio, pinta; maior, fica transparente. É a equação do círculo, x² + y² ≤ r².

## O passeio (`vila/passeio.gd`)

Na primeira vez que a vila abre, a câmera mostra o consultório, a casa por fora, a bancada, a cama e a letra de um paciente, com o narrador. E ou clique avança um plano; Esc pula tudo.

Cada plano tem três pontos: de onde a câmera sai, até onde vai e para onde olha. Quem suaviza é `smoothstep`, a curva t² × (3 − 2t):

- No começo, t = 0,1 dá 0,028: quase parada.
- No meio, t = 0,5 dá 0,5: na velocidade maior.
- No fim, t = 0,9 dá 0,972: quase parada de novo.

É por isso que a câmera arranca e freia devagar, sem tranco.

## Como avançar (`menu/guia.gd`)

No menu (tecla M) há uma página nova, "Como avançar". A primeira linha muda com a partida e diz o que fazer **agora**. Quem decide é `regras/guia.gd`, nesta ordem: cena da história, paciente, convite para conversar, missão começada e, se não há mais nada, dormir. De lá também se vê o passeio outra vez.

## Ninguém em dois lugares

**O defeito.** Inácia tem dois bonecos. Um é `Moradores/Inacia`, que anda pela vila. O outro é `Pacientes/Filha`, que acompanha o doente no alpendre: quando o doente é Seu Tonho, o parente dele é Inácia. O jogo só escondia o primeiro boneco no dia 1. Quando Seu Tonho voltava a adoecer, os dois apareciam juntos.

**O conserto**, em `vila/moradas.gd`:

```gdscript
func com_o_pai() -> bool:
	return Partida.dia == 1 or Partida.tem_paciente() and Partida.fila[0] == posicao_na_fila(COM_A_ROTINA_DO_PAI.Inacia)
```

- `func com_o_pai() -> bool:` cria uma pergunta que só responde verdadeiro ou falso (`bool`).
- `Partida.dia == 1` é verdade no primeiro dia.
- `or` quer dizer "ou": basta um dos lados ser verdade. O `and` ("e") exige os dois lados, e é resolvido antes do `or`.
- `Partida.tem_paciente()` diz se ainda há alguém para atender hoje.
- `Partida.fila[0]` é o número do primeiro da fila. Listas contam a partir do zero.
- `posicao_na_fila(...)` é o número da ficha de Seu Tonho. Se os dois números são iguais, é a vez dele.

Quando a resposta é verdadeira, `recolher()` tira da rua o boneco de Inácia. Quando a consulta acaba, ele volta.

**O mesmo defeito nas cenas.** Uma cena da história que espera na rua monta os próprios bonecos. Se o doente do dia fosse do elenco, ele ficava na cena e no alpendre. Em `vila/vila.gd`, `passar_a_vez()` procura na fila o primeiro que não está na cena, nem tem parente nela, e o traz para a frente. Quem cedeu a vez continua na fila.

O teste `testes/jogar_dois_lugares.gd` abre a vila com cada um dos 20 pacientes e com cada cena em que o doente pode ser do elenco. Em seis horas do dia, ele conta os bonecos à vista pela marca `pessoa`. Se alguém aparece duas vezes, o teste falha.

## Conferir

```bash
godot --headless --path . --fixed-fps 60 --script res://testes/jogar_tempo.gd
```

Nos outros testes o relógio começa parado (`Partida.relogio_ligado`), para a hora só mudar quando o teste quer.

# Passo 21: capoeira e o risco de morrer pelo que se fez

Este passo tem duas partes. Na primeira, o doutor aprende três golpes com Mestre Aniceto, que é inventado. Na segunda, quem foi muito prejudicado por ele pode mandar matá-lo, e o jogo pode acabar.

## Onde está cada coisa

| Arquivo | O que faz |
|---|---|
| `regras/capoeira.gd` | os golpes, a aula e a lei de 1890, só com números |
| `vila/roda.gd` | o mestre, a música, as palmas e a aula |
| `ferramentas/gerar_roda.py` | fabrica as seis músicas da roda |
| `regras/sina.gd` | quem jura, por quê e quando vem |
| `vila/sina.gd` | acertar as contas, o matador e a tela do fim |
| `vila/briga.gd` | `jogar_capoeira`, `quem_leva` e `gingar` |
| `vila/placar.gd` | os botões dos golpes, que também aceitam o dedo |
| `testes/jogar_capoeira.gd` | joga tudo isto sozinho e tira fotos |

## 1. A roda

A roda fica no largo ao sul da vila, de manhã e à tarde. No mapa do canto é o ponto laranja.

### A aula é um jogo

Cada rodada tem três tempos, em `rodada()`:

```gdscript
Luta.armar(mestre, golpe, AVISO * 0.8)     # 1. ele arma o golpe: é o aviso
await esperar(AVISO)                       #    0,62 segundo depois...
Luta.bater(mestre, golpe, 0.1, 0.4)        # 2. ...o pé chega
if vila.jogador.esquiva <= 0 and ...       #    quem não esquivou nem se afastou, errou
esperando = true                           # 3. a brecha abre
await esperar(BRECHA, func() -> bool: return respondeu)   # e fecha em 1,9 segundo
```

- `esquiva` é um número que desce de 0,3 até zero depois do Espaço. Maior que zero quer dizer "no meio do salto".
- `esperar(segundos, ate)` devolve cedo se `ate` virar verdade ou se o doutor sair da roda. Por isso a aula não trava nada: andar para longe é a maneira de desistir.
- Três respostas certas ensinam o golpe. Três erros mandam voltar amanhã. A conta é `Regras.aula(certos, erros)`.

**A chance de passar.** Se você acerta cada rodada com chance `p`, passar é acertar 3 antes de errar 3. Isso é o mesmo que acertar pelo menos 3 em 5 rodadas, mesmo que a aula acabe antes da quinta:

`P = 10·p³·(1−p)² + 5·p⁴·(1−p) + p⁵`

O 10 e o 5 contam de quantas ordens dá para acertar 3 em 5 e 4 em 5. Com `p = 0,5` a conta dá 0,5. Com `p = 0,7`, dá 0,84: melhorar um pouco cada resposta melhora muito a aula inteira.

### Os três golpes

| Tecla | Golpe | Dano | Fôlego | Descanso | Para quê |
|---|---|---|---|---|---|
| 1 | Rasteira | 1 | 14 | 4 s | deixa o outro 1,8 s sem reagir |
| 2 | Meia-lua | 2 | 20 | 7 s | acerta todos os que cercam você |
| 3 | Martelo | 3 | 24 | 9 s | o golpe mais forte |

O soco obedece a uma sequência. Estes não: cada um tem o próprio relógio, em `descanso`. A cada quadro o relógio perde o tempo que passou, e a barrinha amarela mostra o quanto já descansou:

```gdscript
descanso[i] = maxf(0.0, descanso[i] - delta)          # nunca passa de zero
return 1.0 - clampf(falta / GOLPES[golpe].descanso, 0.0, 1.0)   # 0 é cansado, 1 é pronto
```

Com 4 segundos de descanso e 1 faltando, a conta é `1 − 1/4 = 0,75`: três quartos da barra.

**A volta da meia-lua** é um giro de `TAU`, que é 2π radianos, ou 360 graus. O `as_relative()` quer dizer "some isto ao ângulo de agora". Por isso o boneco termina olhando para onde começou.

```gdscript
boneco.create_tween().tween_property(boneco, "rotation:y", TAU, 0.34).as_relative()
```

Quem aprendeu o primeiro golpe também **ginga** quando briga de mãos limpas, e a esquiva passa a gastar metade do fôlego.

**A lei.** O Código Penal de 1890 tornou crime a capoeira na rua. A partir desse ano, usá-la numa briga soma 8 de suspeita, uma vez por briga.

### A música da roda

Antes, a roda tinha só um berimbau repetindo, e a viola da vila tocava por cima dele. Agora são seis músicas cantadas, compostas para o jogo na forma tradicional: um puxa o verso, e a roda responde.

| Ficha | Música | Quando toca | Toque do berimbau |
|---|---|---|---|
| `olhar`, a primeira | "Balança, maré", 88 batidas por minuto | o dia todo, enquanto você assiste | Angola, lento |
| `jogar`, a primeira | "O chão ensina", 112 batidas por minuto | da entrada na roda até o fim da aula ou do jogo | São Bento Grande, rápido |

As outras quatro estão em [Passo 29](passo-29-musica-na-rua.md). A primeira conta a vida de Mestre Aniceto, que comprou a própria liberdade carregando saco no porto.

**A ficha**, em `textos/capoeira.json`:

| Campo | O que é |
|---|---|
| `bpm` | batidas por minuto |
| `entrada` | quantas batidas só de instrumentos, antes da voz |
| `batidas_por_verso` | 8: todo verso ocupa dois compassos de 4 |
| `palmas` | 4, uma em cada batida, ou 3, com a quarta em silêncio |
| `coro` | os números dos versos que a roda responde. O primeiro verso é o 0 |
| `letra` | os versos, na ordem |

**Que verso está sendo cantado?** A conta está em `regras/trilha.gd`, e o forró usa a mesma:

```gdscript
static func verso(musica: Dictionary, segundos: float) -> int:
	var numero := floori((segundos * musica.bpm / 60.0 - musica.entrada) / musica.batidas_por_verso)
	return clampi(numero, -1, musica.letra.size() - 1)
```

- **`segundos * musica.bpm / 60.0`**: em que batida a gravação está. Um minuto tem 60 segundos, então 88 batidas por minuto são 88 ÷ 60 = 1,47 batida por segundo. Aos 20 segundos, 20 × 1,47 = 29,3 batidas.
- **`- musica.entrada`**: tira as 16 batidas sem voz. Sobram 13,3.
- **`/ musica.batidas_por_verso`**: 13,3 ÷ 8 = 1,67 verso.
- **`floori`**: arredonda para baixo. Dá 1, o segundo verso, porque a contagem começa no 0.
- **`clampi(numero, -1, ...)`**: prende o resultado entre −1 e o último verso. O −1 quer dizer "ainda não começou a cantar".

**As mãos batem junto com o som**, em `acompanhar()`, de `vila/roda.gd`:

```gdscript
var batida: float = som.get_playback_position() * musica.bpm / 60.0
var aberta := absf(sin(PI * batida))
```

- **Linha 1**: a batida sai da posição da gravação. Um relógio separado se atrasaria aos poucos.
- **Linha 2**: o seno de π vezes um número inteiro é zero. Então, nas batidas 0, 1, 2 e 3, `aberta` é 0 e as mãos se encontram. No meio do caminho, em 0,5, o seno vale 1 e elas estão abertas. `absf` tira o sinal de menos.

**Quem se cala para quem.** A 11 metros da roda, a trilha da vila para. Ela só volta a 13 metros. Se os dois números fossem iguais, quem parasse bem na beirada ouviria a música ligar e desligar.

```gdscript
perto = som.playing and not som.stream_paused and distancia() < (VOLTA if perto else CALA)
```

- **`VOLTA if perto else CALA`**: quem já está perto precisa passar dos 13 metros para sair. Quem está longe precisa chegar a 11 para entrar. O nome disso é **histerese**, e o termostato da geladeira faz igual.

O som está no canal `Forro`, que obedece ao volume da Música e abaixa quando alguém fala.

### Como a música é fabricada

`ferramentas/gerar_roda.py` faz tudo com contas, sem gravação de ninguém:

- **Berimbau**: um arame vibra na nota e nos múltiplos dela. A função `arame` soma oito senos, e os mais agudos somem antes. São duas notas, de 146,8 e 164,8 hertz, e um chiado, que é a pedra encostada no arame.
- **Atabaque**: a função `couro` faz uma nota que escorrega para baixo, como a pele que relaxa depois do tapa.
- **Pandeiro e palmas**: ruído filtrado que some depressa. Cada palma são três estalos quase juntos, porque três pessoas nunca batem no mesmo instante.
- **Vozes**: a mesma técnica do forró, em `gerar_canto.py`. O coro são quatro vozes, três de homem e uma de mulher, com até 35 milésimos de segundo de atraso entre elas.

Para mudar um verso, edite `textos/capoeira.json` e rode `python ferramentas/gerar_roda.py angola`, `sao_bento`, `cabaca`, `jangada`, `poeira` ou `samba`. Cada uma leva cerca de um minuto.

## 2. O risco de morrer

A regra mais importante: **ninguém morre sem aviso**. Entre a jura e o matador há sempre um dia inteiro.

### Como alguém jura

| Motivo | O que aconteceu |
|---|---|
| `engano` | três noites mandando capanga sem você resolver |
| `odio` | o mesmo, e a pessoa odiava você a ponto de querer matar |
| `veneno` | o seu remédio matou alguém dela. Começa a contar uma noite antes |
| `povo` | honra em −60 ou menos: 30% de chance por noite de a vila se juntar |

```gdscript
cobrancas[quem] = cobrancas.get(quem, 0) + 1    # mais uma noite sem resposta
if cobrancas[quem] >= Sina.COBRANCAS:           # na terceira...
	jurar(quem)                                 # ...ele para de mandar recado
```

`get(quem, 0)` devolve zero para quem ainda não está na lista. Assim a primeira noite não precisa de um caso à parte.

**Quanto tempo o povo aguenta.** Com 30% por noite, a chance de nada acontecer em `n` noites é `0,7ⁿ`. Em 2 noites é 49%, e em 5 é 17%. Em média, a jura vem em `1 / 0,3 ≈ 3,3` noites.

### Como escapar

1. **Acertar as contas**, na rua ou na porta de quem jurou: devolver 15 moedas, pedir perdão ou ameaçar. Quem ameaça mal faz o homem vir no mesmo dia. Pelo povo, quem ouve é o Padre Elias.
2. **Melhorar a relação.** Se a afinidade chega a −40, a pessoa desiste sozinha. O povo desiste quando a honra passa de −40.
3. **Pagar o matador**, 30 moedas, ou convencê-lo.
4. **Vencer a luta.** Ele tem 6 de resistência e um facão.
5. **Correr.** Isso compra um dia, e a jura continua.

### O fim

Só o matador mata. O valentão, o capanga e o assaltante continuam fazendo o doutor acordar no dia seguinte. O que separa um do outro é uma anotação no boneco:

```gdscript
if is_instance_valid(quem) and quem.has_meta("mata"):   # quem deu o golpe foi pago para matar?
	sina.morrer(quem.get_meta("mata"))
	return
```

A tela diz a causa, quantas pessoas você curou e quem foi ao enterro. Vai quem tem afinidade de 45 para cima. Depois há dois botões: voltar ao último dia guardado, com a jura ainda de pé, ou começar outra vida.

Enquanto `Partida.morto` é verdade, `guardar()` não escreve nada. Sem isso, fechar o jogo naquela tela trocaria o último dia vivo por um dia morto.

## Para as outras partes do jogo

- `Partida.jurar("Firmino")` faz alguém jurar, e o matador vem no dia seguinte. Se for uma pessoa sem casa na vila, só dá para resolver com o matador.
- `Partida.perdoar("Firmino")` desfaz a jura e avisa pelo sinal `desistiu`.
- `Partida.capoeira` vai de 0 a 3.

## Como testar

```
godot --headless --path . --fixed-fps 60 --script res://testes/jogar_capoeira.gd
godot --headless --path . --fixed-fps 60 --script res://testes/testar.gd
```

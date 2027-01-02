# Passo 29: música na rua

Duas coisas novas:

- A roda de capoeira passou de duas para **seis músicas**.
- De vez em quando, **alguém na rua tira um instrumento e canta**. Quem está perto para e bate palma.

Todas são composições originais, feitas por contas, sem gravação de ninguém. Para pedir uma música sua a quem toca, veja o [passo 34](passo-34-a-sua-musica.md).

| Arquivo | O que faz |
|---|---|
| `regras/cantoria.gd` | quem pode cantar o quê, e a espera entre uma música e outra |
| `vila/cantoria.gd` | escolhe a pessoa, põe o instrumento na mão, mexe os braços e mostra a letra |
| `textos/cantorias.json` | as oito músicas da rua |
| `textos/capoeira.json` | as seis músicas da roda |
| `ferramentas/gerar_cantorias.py` | fabrica as músicas da rua |
| `ferramentas/gerar_roda.py` | fabrica as músicas da roda |
| `testes/jogar_cantoria.gd` | confere tudo isto sozinho e tira fotos |

## 1. As músicas

### Da roda

| Música | Toque | Batidas por minuto | Quando |
|---|---|---|---|
| Balança, maré | Angola | 88 | enquanto você assiste |
| Cabaça vazia | Angola | 82 | enquanto você assiste |
| Jangada sem dono | Benguela | 94 | enquanto você assiste |
| O chão ensina | São Bento Grande | 112 | na aula ou no jogo |
| Poeira do largo | São Bento Grande | 118 | na aula ou no jogo |
| Samba do lampião | samba de roda | 104 | na aula ou no jogo |

A roda começa pela primeira da lista. Quando ela acaba, há 2,5 segundos de pausa, e vem outra por sorteio, nunca a mesma.

### Da rua

| Música | Instrumento | Quem |
|---|---|---|
| O rio que eu conheci | viola | homem que passa |
| Romance da moça e do espelho | rabeca | homem que passa, e Venâncio, à noite |
| Carta sem selo | sanfona | homem que passa |
| Calango no muro | pífano, sem letra | qualquer um que passa |
| Coco da peneira | pandeiro | mulher que passa |
| Vento no arame | berimbau, com letra de capoeira | homem que passa |
| Água que leva | só a voz e a roupa batendo | mulher que lava, amassa, costura ou varre |
| Enxada e sombra | só a voz e o ferro na terra | homem que cava, puxa, ceifa ou martela |

## 2. O momento aleatório

`_process` roda a cada quadro. "delta" é quanto tempo passou desde o quadro anterior, em segundos.

```gdscript
if pode():
	falta -= delta
	if falta <= 0:
		falta = 5.0
		sortear()
```

- **`if pode():`** só conta o tempo com a rua calma: sem conversa, cena, briga, chuva, forró ou roda de capoeira por perto.
- **`falta -= delta`** tira o tempo que passou. Com 60 quadros por segundo, cada quadro tira 1/60 = 0,017 segundo.
- **`if falta <= 0:`** chegou a hora.
- **`falta = 5.0`** se não houver ninguém para cantar, tenta de novo em 5 segundos. Se houver, `parar()` troca este número no fim da música.
- **`sortear()`** procura quem está entre 5 e 20 metros, embaralha, e a primeira pessoa que souber alguma música canta.

**De quanto em quanto tempo?** A espera é sorteada assim:

```gdscript
falta = randf_range(Regras.ESPERA.x, Regras.ESPERA.y)   # de 60 a 150 segundos
```

`randf_range` dá qualquer número do intervalo com a mesma chance. É a **distribuição uniforme**, e a média dela é o meio do caminho: (60 + 150) ÷ 2 = **105 segundos**. Somando uns 45 segundos de música, dá uma cantoria a cada 2 minutos e meio, mais ou menos. Para ouvir mais ou menos música, mude `ESPERA`.

Por que não um tempo fixo? Porque depois de duas vezes você saberia a hora da terceira, e a rua pareceria um relógio.

## 3. Quem pode cantar o quê

```gdscript
static func serve(musica: Dictionary, mulher: bool, lida: String, periodo: String) -> bool:
	if not periodo in musica.horas:
		return false
	if musica.quem != "qualquer" and (musica.quem == "mulher") != mulher:
		return false
	if lida == "tocar":
		return musica.instrumento == "rabeca"
	return lida in musica.get("na_lida", [""])
```

- **Linha 1**: recebe a ficha da música, se a pessoa é mulher, o trabalho dela e a parte do dia. Responde sim ou não.
- **Linhas 2 e 3**: a música não é desta hora, então não serve.
- **Linhas 4 e 5**: a voz gravada é de homem ou de mulher, e tem de combinar com o corpo. `(a) != (b)` entre dois valores de sim ou não pergunta "são diferentes?".
- **Linhas 6 e 7**: quem trabalha de rabequeiro já está com a rabeca na mão.
- **Linha 8**: `get("na_lida", [""])` pega a lista de trabalhos da música. Se ela não tem essa lista, vale `[""]`, uma lista com o texto vazio. Quem só passa tem `lida` vazia. Assim a mesma linha resolve os dois casos.

## 4. As mãos no ritmo

```gdscript
var agora := som.get_playback_position()
var batida := Trilha.batida(musica, agora)   # agora * musica.bpm / 60.0
var aberta := Regras.abertura(batida)        # absf(sin(PI * batida))
```

- **Linha 1**: em que segundo a gravação está.
- **Linha 2**: em que batida isso cai. A 88 por minuto, aos 30 segundos: 30 × 88 ÷ 60 = **batida 44**.
- **Linha 3**: o seno de π vezes um número inteiro é zero. Então, em cada batida, `aberta` é 0 e as palmas se encontram. Na metade do caminho ela vale 1, e as mãos estão longe.

O cotovelo de quem toca usa o mesmo número: `pose + balanço × aberta`. Na viola, o esquerdo vai de −74 a −62 graus.

## 5. O que faz a música parar

```gdscript
func acabou() -> bool:
	if not is_instance_valid(quem) or not quem.is_visible_in_tree() or not pode() or vila.distancia(quem) > PARA:
		return true
	return quem.estado != "tocando" if lida == "" else not vila.vida.na_lida.has(lida)
```

- **`is_instance_valid(quem)`**: a pessoa ainda existe? Sem esta pergunta, mexer nela derrubaria o jogo.
- **`not pode()`**: começou uma conversa, uma briga, uma cena.
- **`> PARA`**: você está a mais de 30 metros.
- **`quem.estado != "tocando"`**: outra parte do jogo mudou a pessoa. Um susto a põe para fugir, por exemplo. A cantoria não precisa saber de cada motivo: basta ver que o estado mudou.

## 6. Como a música é fabricada

Em `ferramentas/gerar_cantorias.py`, cada verso é uma linha:

```python
("G", "C", [(67, 1), (71, 1), (74, 1), (71, 1), (72, 1), (71, 1), (69, 1), (67, 1)]),
```

- **`"G", "C"`**: os dois acordes, sol e dó, com 4 batidas cada.
- **`(67, 1)`**: a nota 67 por uma batida. 69 é o lá de 440 hertz, e cada número a mais multiplica a frequência por 2^(1/12) = 1,0595. A nota 67 fica dois abaixo: 440 ÷ 1,0595² = **392 hertz**, o sol.
- As durações somam 8. A função `conferir` recusa o verso se não somarem, ou se a nota do tempo forte não for do acorde.

Para mudar um verso, edite `textos/cantorias.json` e rode `python ferramentas/gerar_cantorias.py viola`. Para pôr uma música nova, acrescente a ficha no mesmo arquivo e a melodia em `CANCOES`.

## Como testar

```
godot --headless --path . --fixed-fps 60 --script res://testes/jogar_cantoria.gd
godot --headless --path . --fixed-fps 60 --script res://testes/ouvir.gd
```

**Dá para entender a letra?** Um programa que transforma fala em texto ouviu os primeiros versos de cada música, com os instrumentos junto. A semelhança com a letra ficou em 97% na sanfona, perto de 90% na viola, no berimbau, no pandeiro e na enxada, e perto de 70% na rabeca e na lavadeira. Na roda, o solista se entende melhor que o coro. Por isso a letra aparece na tela.

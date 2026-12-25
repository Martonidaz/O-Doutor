# Passo 13: a trilha e os músicos, linha a linha

A música agora muda com o lugar, a hora e a história. O tema toca só no menu. Na praça, quem toca e canta são os músicos.

## O que estava errado

| O que se ouvia | A causa |
|---|---|
| O tema do menu tocava o jogo inteiro | A música da vila usava a **mesma melodia e os mesmos acordes** do tema. A abertura tocava o próprio tema. |
| Os músicos não tocavam nem cantavam | O forró saía pelo mesmo tocador da trilha, igual em todo lugar. A letra só aparecia escrita: ninguém cantava. |
| Na Noite de São João o forró sumia | Duas trocas de música seguidas. A primeira, ao acabar, mandava parar o tocador que já estava com a segunda. |

## Que música toca em cada momento

| Momento | Músicas |
|---|---|
| Menu inicial | tema |
| Abertura | estrada, depois luto, depois a da vila |
| Olho d'Água | manhã, feira, sesta |
| Pedra Branca | pedra, sesta, feira |
| Serra Dourada | serra, manhã, sesta |
| Depois da chuva de 1880 | verde, manhã, feira |
| Noite sem festa | noite, sereno |
| Noite de forró | nenhuma: só os músicos |
| Consulta, casa do Bento, perseguição, tiroteio | uma para cada |
| Cenas da história | cômica, romance, luto, lembrança, bando, tensão ou capela |

Na cena da capela, o texto diz que a rabeca toca a música do velório de Zé. Agora é verdade: é a melodia da cena do defunto, mais devagar e sem zabumba.

Para mudar uma escolha, edite `textos/musicas.json`. Não precisa mexer em código.

## A matemática, do zero

### Por que o som enfraquece com a distância

O som se espalha para todos os lados. No dobro da distância, a força cai pela metade:

```
força = 10 ÷ distância        a 10 m: 1        a 20 m: 0,5        a 40 m: 0,25
```

O volume é medido em **decibéis**: `20 × log₁₀(força)`. O logaritmo de base 10 pergunta "10 elevado a quanto dá este número?".

- 10 elevado a 0 dá 1. Então, a 10 m, são `20 × 0 = 0` decibéis.
- 10 elevado a −0,30 dá quase 0,5. Então, a 20 m, são `20 × (−0,30) ≈ −6` decibéis.

Guarde isto: **cada vez que a distância dobra, saem 6 decibéis.**

### Medir o volume de um som

Um som é uma lista de números que sobem e descem em volta de zero, então a média deles dá zero e não serve.
Por isso se eleva ao quadrado antes, tira-se a média, e no fim a raiz. Para a lista (3, −4, 0, 5):

```
quadrados: 9, 16, 0, 25        média: 50 ÷ 4 = 12,5        raiz: ≈ 3,54
```

É a **raiz da média dos quadrados** (RMS). Na estatística, é o desvio padrão de uma lista com média zero.
Toda música sai do gerador com RMS 0,09, para nenhuma assustar quando entra.

### O que foi medido no jogo

| Lugar | Forró com o vento e os grilos | Só vento e grilos |
|---|---:|---:|
| A 6 m dos músicos | −21,9 dB | −30,4 dB |
| A 25 m | −29,6 dB | −30,4 dB |
| A 50 m | −31,4 dB | −31,9 dB |

De perto, a festa fica 8,5 decibéis acima do fundo. Quando alguém fala, a trilha desce de −21,2 para −26,9 dB.

### Uma fala que vira canto

Cantar é falar com duas coisas trocadas: a **altura** e a **duração**.

1. O Kokoro fala o verso e diz quanto durou cada som.
2. O programa WORLD separa a fala em altura, formato da boca e sopro.
3. A altura é trocada pela da melodia. A fórmula é a do passo 8: `440 × 2^((nota − 69) ÷ 12)`.
4. Cada vogal é esticada até a sílaba seguinte. A consoante fica curta: ninguém canta "ssssapo".

O verso tem 8 batidas e umas 15 sílabas. O encaixe tenta pôr as sílabas fortes nas batidas. Testar tudo
seria demais: com 6 durações para cada uma de 15 sílabas, são `6¹⁵ ≈ 470 bilhões` de jeitos.
A saída é a **programação dinâmica**: para cada sílaba e cada lugar, guarda-se só o melhor caminho que chega ali.
Se dois caminhos chegam ao mesmo lugar, o pior nunca mais precisa ser olhado.

**Como conferi se dá para entender:** outro programa ouviu os 32 versos e escreveu o que entendeu. Só com a voz,
o texto ficou em média 95% igual à letra. Com os instrumentos junto, 83%: ele erra mais, como nós numa festa.
A letra continua na tela.

## `regras/trilha.gd`

| Código | O que faz |
|---|---|
| `static func do_momento(agora)` | Recebe um dicionário com o que acontece agora e devolve o nome do lugar musical. |
| `if agora.consulta: return "consulta"` | A ordem importa: a primeira resposta que serve ganha. |
| `if agora.forro or agora.roda: return ""` | Vazio é silêncio. A trilha se cala para os músicos e para a roda de capoeira. |
| `return Cidades.LISTA[agora.cidade].id` | De dia, sem nada de especial, é a música da cidade. |
| `lista.filter(... item != anterior)` | Tira do sorteio a que acabou de tocar. |

## `som/som.gd`

| Código | O que faz |
|---|---|
| `if lugar == musica_atual: return` | A rua chama esta função 60 vezes por segundo. Só faz algo quando o lugar muda. |
| `troca.kill()` | Cancela a transição anterior. Sem isto, ela terminava depois e calava a música nova. |
| `carregar(..., lista.size() == 1)` | Uma música sozinha repete. Com várias, ela acaba e dá a vez. |
| `descanso.start(randf_range(6.0, 14.0))` | De 6 a 14 segundos só de vento e bichos entre duas músicas. |
| `AudioServer.set_bus_send(numero, "Musica")` | Os canais `Trilha` e `Forro` passam pelo canal `Musica`, então o volume da Música vale para os dois. |
| `compressor.sidechain = "Voz"` | O compressor escuta a voz e abaixa a música enquanto alguém fala. |

## `vila/forro.gd`

| Código | O que faz |
|---|---|
| `AudioStreamPlayer3D` | Um som com lugar no mundo: enfraquece de longe e vem do lado certo do fone. |
| `som.unit_size = 10.0` | O 10 da conta da distância. |
| `som.get_playback_position() * musica.bpm / 60.0` | Segundos vezes batidas por minuto, dividido por 60, dá a batida em que a gravação está. |
| `floori((batida - musica.entrada) / musica.batidas_por_verso)` | O número do verso. Na batida 30, com 16 de entrada e 8 por verso: `14 ÷ 8 = 1,75`, que arredonda para baixo em 1, o segundo verso. |
| `move_toward(som.volume_db, ...)` | Numa perseguição, os músicos se calam aos poucos. Depois, voltam. |

## `ferramentas/gerar_musicas.py`

| Código | O que faz |
|---|---|
| `MUSICAS` | Cada música em uma ficha: ritmo, velocidade, acordes, melodia e instrumentos. |
| `def pifano(...)` | Um seno quase puro, mais o sopro que escapa. |
| `def rabeca(...)` | O arco prende e solta a corda: uma onda em dente de serra, com harmônicos 1, 1/2, 1/3... |
| `solos=["pifano", "viola"]` | Na primeira volta o pífano faz a melodia, na segunda, a viola. |
| `dupla=True` | Dois pífanos juntos, um deles uma terça ou sexta abaixo, como nas bandas de pífano. |
| `def igualar(som)` | Divide pelo RMS e multiplica por 0,09. |

## Para mudar uma música

```
pip install numpy
python ferramentas/gerar_musicas.py romance casa
```

Os forrós precisam também de `pip install kokoro-onnx==0.6.1 onnx pyworld scipy "setuptools<81"`:

```
python ferramentas/gerar_musicas.py moeda cerca barao fogo
```

## Testar

```
godot --headless --path . --fixed-fps 60 --script res://testes/ouvir.gd
```

Ele abre o menu, a abertura, a vila, a consulta, o forró e a perseguição, e confere que música está tocando em cada um.

## Para experimentar

1. No papel: quantos decibéis o forró perde de 10 m para 40 m?
2. Calcule o RMS da lista (1, −1, 1, −1). E o da lista (2, −2, 2, −2)?
3. Em `musicas.json`, troque a música da consulta por `["casa"]` e jogue. O clima muda?

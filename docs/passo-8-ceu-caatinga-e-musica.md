# Passo 8: céu, caatinga e música, linha a linha

O dia passa, a seca muda a cor de tudo e a música do jogo é feita com contas.

## O que mudou ao jogar

- **Hora do dia:** cada doente atendido empurra o sol. Depois do último, anoitece.
- **Tempo:** estio, seca, chuva com trovão e o verde depois da chuva.
- **Caatinga:** mandacaru, facheiro, xiquexique, coroa-de-frade, palma, macambira, catingueira, umbuzeiro, juazeiro e carnaúba. Na seca caem quase todas as folhas. O juazeiro e a carnaúba ficam verdes.
- **Forró na praça:** de três em três noites, com pares, sanfona, zabumba, triângulo, fogueira e bumba meu boi. Aperte **E** para arrastar o pé.
- **Suas músicas:** em **Opções**, o botão "Abrir a pasta das minhas músicas" abre uma pasta. Os arquivos `.mp3` e `.ogg` que você puser nela entram no sorteio do forró.

### Sobre as músicas

*Xote das Meninas*, *Pagode Russo* e *Asa Branca* têm dono: letra e melodia são protegidas por direito autoral.
Por isso o jogo tem quatro forrós **originais**, escritos para ele. As suas cópias podem tocar no seu computador, pela pasta, mas não podem ir no jogo publicado.

| Arquivo | Ritmo | Assunto |
|---|---|---|
| `forro_moeda` | xote | Guardar ou gastar |
| `forro_cerca` | baião | Quem cercou tudo e ficou sozinho |
| `forro_barao` | arrasta-pé | O bode do coronel |
| `forro_fogo` | xote em tom menor | O mesmo fogo assa o pão e queima o roçado |

**Liberdade com a época:** em 1878 a sanfona ainda era rara no sertão, e o forró como o conhecemos é do século XX. O jogo usa os dois porque a festa fica reconhecível.

## A matemática, do zero

### Misturar duas cores, ou dois ângulos

O sol fica a 40° às 8 horas e a 72° ao meio-dia. E às 10?

```
parte do caminho = (10 − 8) ÷ (12 − 8) = 0,5
altura           = 40 + (72 − 40) × 0,5 = 56°
```

Isso se chama **interpolação linear**, e no Godot é `lerpf(40, 72, 0.5)`.
Com cores é igual, porque uma cor são três números: vermelho, verde e azul. Mistura-se um de cada vez.

### Um círculo que vira cacto

Os pontos de um círculo de raio 1 são `(cos(θ), sen(θ))`, com o ângulo `θ` dando a volta.
Para fazer gomos, o raio sobe e desce durante a volta:

```
raio = 1 + 0,2 × cos(8 × θ)
```

O cosseno vai a 1 e volta a −1 uma vez por ciclo. Com o 8 na frente do ângulo, ele faz oito ciclos numa volta: oito gomos.
O raio varia entre 0,8 e 1,2. Repetindo o círculo ao longo de uma linha, sai o tubo do mandacaru.

### Som é uma lista de números

O alto-falante vai para a frente e para trás. O programa escreve a posição dele 22.050 vezes por segundo.
Uma nota é um vaivém que se repete. O lá do diapasão se repete 440 vezes por segundo, ou 440 **hertz**.

A cada 12 notas do piano, a frequência dobra. Então cada nota multiplica a anterior pelo mesmo número:

```
frequência = 440 × 2 ^ ((nota − 69) ÷ 12)
```

O lá de 440 Hz é a nota 69. O sol logo abaixo é a 67: `440 × 2^(−2/12) = 392 Hz`.

### A corda da viola

O método se chama **Karplus-Strong**:

1. Sorteie números: é o estalo do dedo na corda.
2. Toque essa lista de novo e de novo. O tamanho da lista decide a nota.
3. A cada volta, troque cada número pela média de quatro vizinhos.

A média apaga primeiro as mudanças rápidas, que são o som agudo. O som começa brilhante e vai ficando macio, como uma corda de verdade.

### O tempo do xote

O xote do jogo tem 84 batidas por minuto e 16 compassos de 4 batidas:

```
16 × 4 = 64 batidas        64 × 60 ÷ 84 = 45,7 segundos
```

## `regras/tempo.gd`

| Código | O que faz |
|---|---|
| `const HORAS` | Nove momentos do dia, com as cores do céu, a força da luz e a altura do sol. |
| `while HORAS[i + 1].hora < hora: i += 1` | Anda na tabela até achar as duas linhas em volta da hora pedida. |
| `var t := (hora - de.hora) / (ate.hora - de.hora)` | A parte do caminho entre elas. |
| `Color(...).lerp(Color(...), t)` | A mistura das cores. |
| `func hora_do_dia(atendidos, total)` | Zero atendidos é 7h30. Todos atendidos é 17h24. |
| `func tempo_do_dia(dia, ano)` | Antes de 1880, só estio e seca. A chuva é um acontecimento da história. |

## `vila/ceu.gd`

| Código | O que faz |
|---|---|
| `hora = move_toward(hora, hora_certa, delta * 0.5)` | O sol anda meia hora de jogo por segundo, sem pular. |
| `agora.alto * tinge` | Multiplicar duas cores escurece e puxa para uma delas. É assim que a seca amarela o céu. |
| `nuvem.global_position = jogador.global_position + ...` | Só chove em volta do médico. O resto do mapa não gasta a placa de vídeo. |
| `await ... randf_range(0.6, 2.0)` | O trovão atrasa. O som anda uns 340 metros por segundo: 2 segundos são 680 metros. |

## `vila/plantas.gd`

| Código | O que faz |
|---|---|
| `var rumo := (depois - antes).normalized()` | Para onde a linha vai naquele ponto. |
| `rumo.cross(...)` | O **produto vetorial** devolve uma seta perpendicular a outras duas. Com duas perpendiculares ao rumo, dá para desenhar o círculo em qualquer posição. |
| `raio *= 1.0 + 0.2 * cos(gomos * angulo)` | Os gomos. |
| `cor.darkened(0.38)` | O fundo do gomo é mais escuro, como sombra. |
| `quadro(malha, [...])` | Liga um anel ao seguinte com dois triângulos. Toda forma 3D é feita de triângulos. |

## `vila/caatinga.gd`

| Código | O que faz |
|---|---|
| `const ESPECIES` | Quantas de cada, em faixas de 60 metros. |
| `MultiMesh` | Desenha centenas de plantas iguais com um pedido só à placa de vídeo. Pedidos demais travam mais que triângulos demais. |
| `const VERSOES := 3` | Três formas por espécie, para o olho não notar a repetição. |
| `verdejar(quanto)` | Mistura a cor seca com a cor verde e mostra ou esconde as copas. |

## `ferramentas/gerar_sons.py`

| Código | O que faz |
|---|---|
| `np.fft.rfft(som)` | A **transformada de Fourier**: separa o som nas frequências que o formam. |
| `ganho = 1 / (1 + (hertz / agudo) ** 6)` | Perto de 1 nas frequências baixas e perto de 0 nas altas. O filtro é multiplicar por isso. |
| `som * 0.5 ** (t / meia_vida)` | O volume cai pela metade a cada `meia_vida` segundos. É a mesma conta de um remédio saindo do corpo. |

Para refazer os efeitos, na raiz do repositório: `python ferramentas/gerar_sons.py`. Ele precisa do numpy e do ffmpeg.

## `ferramentas/gerar_musicas.py`

As músicas e o canto estão explicados no [passo 13](passo-13-a-trilha.md).

| Código | O que faz |
|---|---|
| `def sanfona(...)` | Duas notas quase iguais, a 0,45% uma da outra. As duas se somam e se cancelam em ondas, e o som balança. |
| `LEVADAS` | Em que batida do compasso entram o grave da zabumba, o estalo e o triângulo. É o que separa o xote do baião. |
| `def conferir(...)` | Para o programa se a melodia pisa fora do acorde no tempo forte, ou se sobra batida no fim. |

## `som/som.gd`

| Código | O que faz |
|---|---|
| `linear_to_db(valor)` | O ouvido percebe volume em **decibéis**: o botão na metade são −6 dB. |
| `carregar("silaba%d" ...)` | Fala ainda sem gravação: toca sílabas sem sentido no ritmo do texto. As vozes estão no [passo 10](passo-10-as-vozes.md). |

## Para experimentar

1. No papel: que altura o sol tem às 9 horas? E às 11?
2. Em `plantas.gd`, no mandacaru, troque o número de gomos por 5.
3. Em `gerar_musicas.py`, mude o 84 de `moeda` para 100 e gere de novo. Calcule antes quantos segundos ele passa a durar.

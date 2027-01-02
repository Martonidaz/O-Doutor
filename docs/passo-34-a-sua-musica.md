# Passo 34: a sua música, tocada pela vila

Você traz um arquivo de música, chega em quem está tocando e pede. A pessoa toca **o próprio arquivo**, com a letra na tela e o corpo no ritmo. Ou cobra, ou não quer.

| Arquivo | O que faz |
|---|---|
| `som/minhas.gd` | guarda, lê e apaga os arquivos, e "ouve" a gravação para achar a batida |
| `regras/minhas.gd` | as contas: ler a letra, achar a batida, decidir a resposta |
| `menu/minhas.gd` | a página **Opções, Som, Minhas músicas** |
| `vila/pedidos.gd` | a conversa com quem toca |
| `textos/pedidos.json` | o que se diz |
| `regras/trilha.gd` | diz em que batida e em que verso a gravação está. Serve às músicas do jogo e às suas |

## 1. Como usar

1. Abra **Opções, Som, Minhas músicas, Trazer uma música** e escolha um `.mp3`, `.ogg` ou `.wav` de até 80 megabytes.
2. Dê a letra, se quiser: um arquivo `.lrc` ou `.txt`, ou um texto copiado.
3. Na vila, chegue perto de quem toca na rua, do sanfoneiro do forró ou de quem canta na roda de capoeira. Escolha **Pedir uma música minha**.

O arquivo fica em `user://musicas`, só no seu aparelho. Ele não vai para o repositório nem para quem joga junto: o outro jogador continua ouvindo a vila dele. O jogo também não traz a letra de música de ninguém pronta, porque letra tem dono. Quem a dá é você.

No iPhone, o Godot 4.8 não abre a janela de arquivos. Lá a música entra pelo aplicativo Arquivos, na pasta `musicas` do jogo.

## 2. A letra

Um `.lrc` é um texto com a hora de cada verso:

```
[00:12.50]Um verso
[00:16.00]Outro verso
```

- **`00:12.50`** são 0 minutos e 12,5 segundos. Em segundos: 0 × 60 + 12,5 = **12,5**.
- Uma linha com hora e sem texto limpa a tela: é o trecho só de instrumentos.

Um texto comum não tem hora. O jogo dá a cada verso um pedaço da música do tamanho dele, o que é só um palpite. Para acertar, use **Acertar a hora dos versos**: a música toca, e você aperta o botão quando cada verso começa.

## 3. Como o jogo acha a batida

O braço do músico precisa bater junto com a zabumba, e um `.mp3` não diz onde ela está. O jogo descobre em três contas.

### Onde o som cresce

A gravação é cortada em 50 pedaços por segundo. Em cada um se mede a força do som, e interessa quanto ela **cresceu**:

```gdscript
var agora := Vector2(log(forca.x + 0.0001), log(forca.y + 0.0001))
ataques.append(maxf(agora.x - antes.x, 0.0) + maxf(agora.y - antes.y, 0.0))
```

- **`forca.x`** é a força do grave (a zabumba) e **`forca.y`** a do resto.
- **`log(...)`** é o logaritmo. O ouvido compara por vezes, e não por diferença: ir de 1 para 2 soa como ir de 10 para 20. O logaritmo transforma "quantas vezes" em subtração: log 2 − log 1 = log 20 − log 10 = **0,69**.
- **`+ 0.0001`** existe porque o logaritmo de zero não existe.
- **`maxf(..., 0.0)`** joga fora as descidas. Batida é som que aparece, e não som que some.

### De quanto em quanto tempo

`achar_passo` compara a lista com ela mesma atrasada, e soma os produtos:

```gdscript
for i in range(atraso, usa):
	soma += forte[i] * forte[i - atraso]
```

Se o atraso é o tempo de uma batida, pico cai em cima de pico, e grande × grande dá muito. Se não é, pico cai em cima de vale, e a soma fica pequena. Isso se chama **autocorrelação**. Você usa a mesma conta para achar sazonalidade numa série de preços ou de vendas: o atraso com a maior soma é o período.

Exemplo: o melhor atraso foi 27,8 pedaços. São 27,8 ÷ 50 = 0,556 segundo por batida, e 60 ÷ 0,556 = **108 batidas por minuto**.

### Onde está cada uma

Gente de verdade acelera e atrasa, e por isso um número só não basta. `achar_batidas` procura a melhor **corrente** de batidas:

```gdscript
for d in range(de, mini(ate, i) + 1):
	var nota := soma[i - d] - preco[d - de]
```

- **`soma[i - d]`** é a melhor nota de uma corrente que acaba `d` pedaços atrás.
- **`preco`** é a multa por sair do passo: 100 × (logaritmo de `d ÷ passo`)². No passo certo, log 1 = 0 e a multa é zero. Com 10% de atraso, 100 × 0,0953² = **0,9**.
- Cada instante guarda a melhor nota e de onde ela veio. No fim, o programa volta pelo caminho.

Guardar a resposta dos pedaços menores para montar a maior se chama **programação dinâmica**. Testar todas as correntes, uma por uma, não acabaria nunca. O método é de Daniel Ellis, de 2007.

**Funciona?** O teste passa quatro músicas do jogo, de andamento conhecido, por este ouvido:

| Música | Feita a | Achada a |
|---|---|---|
| canto_viola | 88 | 89,4 |
| canto_pandeiro | 104 | 104,2 |
| forro_cerca | 108 | 108,0 |
| forro_moeda | 84 | 168,0 |

Na última ele achou o dobro. É o erro mais comum destes programas. O músico balança duas vezes mais depressa, mas continua em cima da batida.

## 4. A resposta

```gdscript
return afinidade + roundi((fama - 50) / 2.0) + roundi(honra / 8.0) + sorte
```

- **`afinidade`** vai de −100 a 100, e pesa inteira. Só vale para quem tem nome. Na roda de capoeira, cada golpe aprendido conta 6.
- **`(fama - 50) / 2.0`**: fama 50 não muda nada, e fama 90 soma 20.
- **`honra / 8.0`**: honra 40 soma 5.
- **`sorte`** vai de −10 a 10 e é a mesma o dia inteiro. Pedir de novo não adianta; voltar amanhã, sim.

| Soma | Resposta |
|---|---|
| 22 ou mais | toca de bom grado, olha para você e balança bastante |
| de 2 a 21 | toca por tocar, sem olhar e quase parado |
| de −25 a 1 | cobra de 2 a 6 moedas |
| abaixo de −25, ou inimigo | recusa |

Exemplo: fama 60, honra 0, sorte 3, um desconhecido. A soma é 0 + 5 + 0 + 3 = **8**: toca por tocar.

## Como testar

```
godot --headless --path . --fixed-fps 60 --script res://testes/testar_minhas.gd
godot --headless --path . --fixed-fps 60 --script res://testes/jogar_pedidos.gd
```

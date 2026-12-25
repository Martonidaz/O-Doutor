# Passo 21: as cenas fluidas, linha a linha

Antes, cada fala da história esperava um clique em "Seguir". Agora a cena corre como um filme e só para quando a resposta é sua.

## O que mudou ao jogar

- **As falas passam sozinhas**, quando a voz acaba. **E**, **Enter**, um clique ou um toque adiantam.
- **O botão só aparece na escolha.** Ela espera o tempo que for.
- **As pessoas chegam andando**, viram a cabeça para quem fala e reagem ao que ouvem.
- **O tiroteio de São João virou um filme:** os soldados, o bando, a sanfona que para, a praça vazia, os três feridos. Depois vem a escolha, e o jogo continua do mesmo lugar, sem tela preta.
- **Quem se esconde** vê o fim de trás do barril. **Quem socorre** vê as armas baixarem.
- **Parado por 9 segundos**, Bento faz alguma coisa: ajeita o chapéu, olha o relógio, risca o chão, cumprimenta quem está perto. Às vezes pensa em voz alta, sobre a sede, a chuva ou o que ele anda fazendo.

Quem prefere ler com calma muda em **Opções, Textos, Falas nas cenas: Esperam um toque**.

## A matemática, do zero

### Quanto tempo uma fala fica na tela

Se a fala tem voz gravada, a conta é uma soma:

```
tempo = duração da voz + 0,5 segundo de respiro
```

Se não tem, o jogo calcula o tempo de ler. Uma pessoa lê com calma umas 15 letras por segundo:

```
tempo = letras ÷ 15 + 0,5
```

Uma fala de 150 letras fica `150 ÷ 15 + 0,5 = 10,5` segundos. Uma fala de três letras daria 0,7 segundo, rápido demais.
Por isso existe um mínimo de 1,6: `maxf(1.6, conta)` devolve o maior dos dois números.

### Ir de um ponto a outro: `lerp`

Quase todo movimento de câmera e de gente usa a mesma conta. `t` vai de 0 a 1, e diz que parte do caminho já foi feita:

```
posição = começo + (fim − começo) × t
```

De 4 até 10, com `t = 0,25`: `4 + (10 − 4) × 0,25 = 5,5`. Com `t = 0` dá o começo, e com `t = 1`, o fim.
Num ponto do espaço, a conta é feita três vezes: para x, para y e para z.

### Andar sem escorregar

Quem entra em cena anda a 1,25 metro por segundo. O tempo do passeio sai da distância:

```
tempo = distância ÷ velocidade
```

O coronel, no mapa, sai do ponto (3,6; 2,0) e vai até (1,6; −0,2). A distância vem de Pitágoras:

```
anda para o lado: 3,6 − 1,6 = 2,0
anda para o fundo: 2,0 − (−0,2) = 2,2
distância = √(2,0² + 2,2²) = √(4 + 4,84) = √8,84 ≈ 2,97 metros
tempo = 2,97 ÷ 1,25 ≈ 2,4 segundos
```

### Para que lado virar a cabeça: `atan2`

`atan2(x, z)` recebe quanto o alvo está para o lado (`x`) e quanto está para a frente (`z`), e devolve o ângulo.
Se os dois são iguais, o alvo está na diagonal: 45 graus. Pescoço de gente tem limite, então `clampf` corta:

```
clampf(45, −40, 40) = 40
```

Quem escuta vira até 40 graus. Quem fala, só até 20, para não esconder o rosto da câmera.

### Câmera lenta

`Engine.time_scale = 0.3` faz um segundo do relógio valer 0,3 segundo de cena. O pedaço da sanfona dura 0,55 segundo de cena:

```
tempo no relógio = 0,55 ÷ 0,3 ≈ 1,8 segundo
```

### Pensar em voz alta é um sorteio

Em cada gesto, `randf() < 0.55` dá um pensamento em 55 de cada 100 vezes. A chance de três gestos seguidos sem
nenhum pensamento é a do "não" multiplicada três vezes:

```
0,45 × 0,45 × 0,45 ≈ 0,09
```

São 9 em 100. Cada frase sai uma vez por dia. Quando acabam, ele só se mexe.

## `vila/cena.gd`: a fala que passa sozinha

```gdscript
func _process(delta: float) -> void:
	if falta <= 0.0:
		return
	falta -= delta
	vila.gestos.camera.translate_object_local(Vector3(0, 0, -DERIVA * delta))
	if falta <= 0.0:
		avancou.emit()
```

- `_process` roda a cada quadro. `delta` são os segundos desde o quadro anterior.
- `if falta <= 0.0: return`: nenhuma fala contando, nada a fazer.
- `falta -= delta`: gasta o tempo, como um relógio de areia.
- `translate_object_local(...)`: a câmera avança 5 centímetros por segundo. Quase não se vê, mas a imagem parece viva.
- `avancou.emit()`: avisa que acabou. A função `falas()` estava parada em `await avancou`, e segue para a próxima.

| Código | O que faz |
|---|---|
| `legendar(true)` | Abaixa a faixa e esconde o botão. Ele continua lá, para a opção "Esperam um toque". |
| `mudar_de_plano(passo, tempo)` | Só move a câmera se quem fala mudou. Senão ela voltaria ao começo a cada frase. |
| `create_timer(0.6, false)` | A escolha demora 0,6 segundo, para quem adiantava as falas não escolher sem querer. |
| `await entrar(passo.entram)` | Espera a pessoa chegar antes de ela falar. |
| `reagir(id, pose)` | Um susto ou uma festa de quem não está falando. São as poses da luta. |

## Uma fila que sabe pular para o fim

Um `Tween` é uma fila de movimentos. O filme inteiro é uma fila só, e isso resolve um problema difícil: se o jogador pular
no meio, onde fica cada um?

```gdscript
func pular() -> void:
	pulando = true
	roteiro.custom_step(60.0)
	pulando = false
```

- `pulando = true`: enquanto isto vale, nenhum tiro nem voz toca. Senão, tocariam todos juntos.
- `custom_step(60.0)`: diz à fila que passaram 60 segundos. Ela faz tudo o que faltava, na ordem, de uma vez.
- O resultado é o mesmo de quem assistiu até o fim: os três feridos no mesmo lugar. O teste confere os dois jeitos.

## `vila/filme.gd`: as peças do tiroteio

| Código | O que faz |
|---|---|
| `plano(de, ate, alvo, segundos)` | A câmera corta para `de` e desliza até `ate`, sempre olhando para `alvo`. |
| `levar(quem, ate, segundos)` | Alguém anda até um ponto. As pernas usam `sin`, que vai e volta entre −1 e 1. |
| `apontar(quem, sobe, tempo)` | Sobe ou baixa a arma. |
| `derrubar(alguem)` | Gira um quarto de volta (`-PI / 2`, que são 90 graus) e deixa a pessoa deitada. |
| `disparar(de, ate)` | O som, o risco da bala e a fumaça. É só imagem: não fere ninguém. |
| `dizer(numero)` | Mostra e fala uma linha de `tiroteio.filme`, em `textos/vila.json`. |

Em `vila/tiroteio.gd`, `atirando` diz que há balas no ar, e `ligado`, que o jogo começou. No filme só o primeiro vale. Por
isso, bala nenhuma tira a sua vida antes de você responder.

## `regras/ocio.gd` e `vila/ocio.gd`: Bento parado

As regras decidem o que ele pensa, sem saber nada da tela. Por isso, são fáceis de testar:

```gdscript
for situacao in situacoes(agora):
	for ficha: Dictionary in pensamentos:
		if ficha.quando != situacao:
			continue
		for fala: String in ficha.falas:
			if fala not in ditas:
				return {"gesto": ficha.gesto, "fala": fala}
return {}
```

- `situacoes(agora)` devolve o que é verdade agora, do mais urgente ao mais comum: sede vem antes de noite.
- `continue` passa para a próxima ficha, porque esta é de outra situação.
- `if fala not in ditas`: a primeira frase que ele ainda não disse hoje.
- `return {}`: já disse todas. Ele fica calado.

| Código | O que faz |
|---|---|
| `livre()` | Só vale parado de verdade: sem conversa, briga, perseguição, cavalo ou nado. |
| `parado += delta` | Conta os segundos sem comando. Qualquer tecla põe em zero. |
| `proximo = parado + randf_range(10, 17)` | O próximo gesto vem entre 10 e 17 segundos depois. |
| `POSES` | O ângulo do ombro, o do cotovelo e o da cabeça em cada gesto. |
| `largar()` | Solta os braços na hora em que você volta a jogar. |

## Para experimentar

1. No papel: quanto tempo fica na tela uma fala sem voz de 60 letras?
2. Em `vila/cena.gd`, mude `DERIVA` de 0,05 para 0,3. O que acontece numa fala comprida?
3. Em `textos/ocio.json`, escreva um pensamento novo para `chuva`. Sem voz gravada, ele aparece só por escrito.
4. Em `textos/historia.json`, ponha `"entram": {"Zefa": [4, -5]}` numa fala de uma cena em que ela está.

## Para testar

```
godot --headless --path . --fixed-fps 60 --script res://testes/jogar_cenas.gd
```

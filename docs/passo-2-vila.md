# Passo 2: andar pela vila em 3D, linha a linha

Você controla o médico numa rua com casas, capela e consultório. Seu Tonho espera no alpendre.
Chegue perto, aperte **E**, e a consulta do passo 1 abre ali mesmo.

## Como rodar

Abra o projeto no Godot 4.8 e aperte **F5**.

| Tecla | O que faz |
|---|---|
| W A S D ou setas | Andar |
| Shift | Correr |
| Mouse, ou Q e R | Girar a câmera |
| E | Falar com o paciente do dia |
| N | Dormir até o dia seguinte, depois da consulta ([passo 3](passo-3-consequencias.md)) |
| M | Abrir ou fechar o menu |
| Esc | Soltar o mouse (clique no jogo para prender de novo) |
| F3 | Mostrar ou esconder o medidor, que começa escondido |

**Se o jogo não responder**, clique uma vez dentro dele. Se continuar parado e ele estiver rodando dentro da
aba Game do editor, desligue ali a opção de rodar embutido, para o jogo abrir em janela própria.

Testes, no terminal, na pasta do `project.godot`:

```
godot --headless --path . --script res://testes/testar.gd
godot --headless --path . --fixed-fps 60 --script res://testes/jogar.gd
```

O primeiro confere as contas. O segundo joga sozinho: anda até o Tonho, escolhe e volta para a rua.
Ele grava num arquivo de teste, e não em `dados/bronze`.

## Medir no seu notebook

O canto da tela mostra algo assim:

```
58 quadros por segundo (17.2 ms cada)
Pior segundo: 49
1280 x 720, NVIDIA GeForce 940MX
```

- **Quadro** é uma imagem desenhada. A meta é 30 por segundo ou mais, em 1280 x 720.
- **Milissegundos (ms)** é o tempo de cada quadro: 1000 ÷ 58 = 17,2. Para 30 quadros, o limite é 1000 ÷ 30 = 33,3 ms.
- **Pior segundo** importa mais que a média: uma média de 50 pode esconder um segundo a 12, e é ele que você sente como travada.
  Os 3 primeiros segundos não contam, porque o jogo ainda está carregando.
- **O nome da placa** diz quem está desenhando. Se aparecer Intel, o Windows não está usando a GeForce. Para trocar:
  Configurações > Sistema > Tela > Elementos gráficos, adicione o executável do Godot e escolha "Alto desempenho".

## Onde fica cada coisa

| Arquivo | Responsabilidade |
|---|---|
| `regras/movimento.gd` | A matemática dos vetores. Não sabe que existe teclado. |
| `vila/jogador.gd` e `.tscn` | Lê as teclas, anda e leva a câmera. |
| `vila/pessoa.gd` e `.tscn` | O boneco. Médico, Tonho e filha são o mesmo, com outras cores. |
| `vila/casa.gd` e `.tscn` | Uma casa. As cores mudam no Inspetor. |
| `vila/vila.gd` e `.tscn` | A rua montada, e a conversa com o Tonho. |
| `vila/medidor.gd` | Conta os quadros. |
| `textos/vila.json` | As frases que aparecem na rua. |
| `testes/jogar.gd` | Joga sozinho, para conferir tudo junto. |

## A matemática, do zero

### Vetor é uma seta

No 3D, um lugar precisa de três números. No Godot:

- **X**: positivo para a direita
- **Y**: positivo para cima
- **Z**: positivo para trás, **negativo para a frente**

`Vector3(2, 0, -5)` é a seta "2 metros para a direita, nada para cima, 5 para a frente".
O mesmo trio serve para um **lugar** (onde estou) e para um **deslocamento** (quanto andei).

**Somar** é emendar setas, número com número. Você está em (1, 0, 4) e anda (2, 0, −5):

> (1 + 2, 0 + 0, 4 − 5) = (3, 0, −1)

**Multiplicar por um número** estica a seta sem mudar a direção. Direção (0, 0, −1) a 3 metros por segundo:

> (0, 0, −1) × 3 = (0, 0, −3)

### Andar é velocidade vezes tempo

`delta` é o tempo de um quadro, em segundos. A 60 quadros por segundo, `delta` = 1 ÷ 60 ≈ 0,0167.

> 3 metros por segundo × 0,0167 segundo = 0,05 metro por quadro

Em um segundo são 60 quadros × 0,05 = 3 metros. A 30 quadros, cada passo tem 0,10 metro e são 30 deles: também 3 metros.
Por isso multiplicamos por `delta`: o computador lento e o rápido andam igual.

### Tamanho da seta: Pitágoras

O tamanho de (3, 0, 4) é a diagonal de um retângulo de 3 por 4:

> √(3² + 4²) = √(9 + 16) = √25 = 5

Isso resolve dois problemas do jogo.

**1. A que distância está o Tonho?** Subtraia os lugares e meça a seta que sobra. Médico em (4, 0, −7), Tonho em (6, 0, −9):

> (6 − 4, 0, −9 − (−7)) = (2, 0, −2), e √(2² + 2²) = √8 ≈ 2,83 metros

O alcance da conversa é 2,6, então falta um passo.

**2. Andar na diagonal seria mais rápido.** W e D juntos dariam a seta (1, −1), de tamanho √2 ≈ 1,41: 41% mais velocidade.
A solução é dividir a seta pelo próprio tamanho: (1 ÷ 1,41, −1 ÷ 1,41) ≈ (0,71, −0,71), que tem tamanho 1.
Isso se chama **normalizar**. `Input.get_vector` já faz isso.

### Girar a seta com a câmera

"Para a frente" precisa ser para onde a câmera olha. Então giramos a seta das teclas pelo mesmo ângulo da câmera.

O Godot mede ângulos em **radianos**: meia volta (180°) é π ≈ 3,14, e 90° é π ÷ 2 ≈ 1,57.
Para converter: graus × π ÷ 180.

Num círculo de raio 1, **cosseno** é quanto o ponto anda na horizontal e **seno** é quanto anda na vertical:

| Ângulo | cos | sen |
|---|---:|---:|
| 0° | 1 | 0 |
| 90° | 0 | 1 |
| 180° | −1 | 0 |

Girar uma seta no chão por um ângulo `g` é:

```
x novo =  x × cos(g) + z × sen(g)
z novo = −x × sen(g) + z × cos(g)
```

Confira com W apertado (x = 0, z = −1) e a câmera girada 90° para a esquerda (cos = 0, sen = 1):

```
x novo =  0 × 0 + (−1) × 1 = −1
z novo = −0 × 1 + (−1) × 0 =  0
```

Deu (−1, 0, 0): esquerda. É exatamente para onde a câmera está olhando. Há um teste para esse caso.

### O caminho de volta: da seta para o ângulo

O boneco precisa olhar para onde anda. Agora temos a seta e queremos o ângulo, e quem faz isso é `atan2`.
O rosto do boneco aponta para +Z, então o ângulo é `atan2(x, z)`.
Andando para +X, `atan2(1, 0)` = 1,57 radiano = 90°.

### Suavizar sem depender do computador

Se o boneco virasse de uma vez, pareceria um robô. A cada quadro ele anda só uma fração do que falta:

> fração = 1 − e^(−12 × delta)

`e` ≈ 2,718, e e^(−algo) é um número que encolhe de 1 até 0. Repare que o resultado não depende dos quadros por segundo:

| | Falta depois de um quadro | Falta depois de 1/30 de segundo |
|---|---:|---:|
| 60 quadros | e^(−0,2) = 0,819 | 0,819 × 0,819 = **0,670** (dois quadros) |
| 30 quadros | e^(−0,4) = 0,670 | **0,670** (um quadro) |

Usar uma fração fixa, como 0,2, é um erro comum: o jogo ficaria mais "mole" num computador lento.

### Passada é uma onda

`sin(fase)` sobe e desce entre −1 e 1 para sempre. Multiplicado por 0,6 radiano (34°), vira o balanço das pernas.
Uma perna usa `+` e a outra `−`, e assim elas alternam. A `fase` cresce com os metros andados, então correr acelera as pernas.

## `regras/movimento.gd`

| Código | O que faz |
|---|---|
| `Vector3(entrada.x, 0, entrada.y)` | As teclas são uma seta plana (x, y). No chão, o segundo número vira Z, e Y fica 0 porque não voamos. |
| `.rotated(Vector3.UP, giro)` | Gira a seta em torno do eixo vertical. É a conta de seno e cosseno acima. |
| `atan2(direcao.x, direcao.z)` | Da seta para o ângulo. |
| `1.0 - exp(-rapidez * delta)` | A fração do que falta. `exp(a)` é e elevado a `a`. |

## `vila/jogador.gd`

| Código | O que faz |
|---|---|
| `extends CharacterBody3D` | Um corpo que nós movemos por código e que o Godot impede de atravessar paredes. |
| `const ACELERACAO := 20.0` | Ganha 20 m/s a cada segundo. De 0 a 3 m/s leva 3 ÷ 20 = 0,15 segundo. |
| `var ativo := true` | A vila desliga isto durante a consulta, e o médico para. |
| `$BracoDaCamera` | `$` busca um nó filho pelo nome. |

### `_unhandled_input`: o mouse

| Código | O que faz |
|---|---|
| `func _unhandled_input(evento)` | O Godot a chama a cada tecla ou movimento que nenhum botão da tela usou. |
| `evento is InputEventMouseMotion and Input.mouse_mode == ...CAPTURED` | Só gira a câmera se o mouse se moveu **e** está preso ao jogo. |
| `-evento.relative.x * MOUSE` | `relative` é quanto o mouse andou. 100 pontos × 0,003 = 0,3 radiano, uns 17°. O sinal de menos existe porque girar no sentido positivo é virar à esquerda. |
| `evento is InputEventMouseButton and evento.pressed` | Um clique prende o mouse. |
| `is_action_pressed("ui_cancel")` | Esc solta o mouse. |

### `_physics_process`: andar

O Godot a chama 60 vezes por segundo.

| Código | O que faz |
|---|---|
| `var entrada := Vector2.ZERO` | Começa parado: (0, 0). |
| `Input.get_vector("esquerda", "direita", "frente", "tras")` | Junta as quatro teclas numa seta de tamanho até 1. As teclas de cada nome estão em Projeto > Configurações do Projeto > Mapa de Entrada. |
| `Input.get_axis("camera_direita", "camera_esquerda")` | −1, 0 ou +1. Vezes a velocidade de giro e `delta`, dá o giro deste quadro. |
| `Movimento.direcao_no_chao(entrada, braco.rotation.y)` | Gira a seta das teclas pelo ângulo da câmera. |
| `CORRER if ... else ANDAR` | 6 m/s com Shift, 3 sem. |
| `var no_chao := Vector3(velocity.x, 0, velocity.z)` | A velocidade atual, sem a parte vertical. |
| `no_chao.move_toward(direcao * rapidez, ACELERACAO * delta)` | Aproxima a velocidade atual da desejada, no máximo 20 × 0,0167 ≈ 0,33 m/s por quadro. |
| `velocity.y - GRAVIDADE * delta` | A gravidade puxa para baixo: 9,8 m/s a cada segundo. |
| `move_and_slide()` | Move o corpo. Se encontrar parede, desliza nela em vez de grudar. Já multiplica por `delta`. |
| `if direcao != Vector3.ZERO:` | Parado, o boneco continua olhando para onde estava. |
| `lerp_angle(atual, desejado, fração)` | Anda uma fração do caminho entre os ângulos, pelo lado mais curto. |
| `get_real_velocity()` | Quanto ele andou de verdade. Empurrando a parede é quase zero, e as pernas param. |

### `girar_camera`

| Código | O que faz |
|---|---|
| `braco.rotation.y += lados` | Gira em torno do médico. |
| `clampf(valor, CAMERA_BAIXO, CAMERA_CIMA)` | Prende o valor entre os limites, para a câmera não passar por cima da cabeça. |

O `BracoDaCamera` é um `SpringArm3D`: um braço de 4,2 metros que encolhe quando há uma parede atrás do médico.

## `vila/vila.gd`

| Código | O que faz |
|---|---|
| `const ALCANCE := 2.6` | A distância máxima para conversar, em metros. |
| `dica.visible = pode_falar()` | A cada quadro, mostra ou esconde "E Falar com Seu Tonho". |
| `if conversando or not Partida.tem_paciente(): return false` | Uma consulta por dia. |
| `jogador.global_position.distance_to(tonho.global_position) <= ALCANCE` | O Pitágoras da distância, pronto. |

### `abrir_consulta`

| Código | O que faz |
|---|---|
| `conversando = true` e `jogador.ativo = false` | Trava o médico e impede abrir duas consultas. |
| `await escurecer(1.0)` | `await` espera terminar antes de seguir, sem congelar o jogo. A tela fica preta. |
| `jogador.global_position = lugar_do_medico.global_position` | No escuro, põe o médico na frente do Tonho. `LugarDoMedico` é um marcador que você pode arrastar no editor. |
| `camera_da_conversa.make_current()` | Troca para uma câmera fixa, como num corte de filme. |
| `TelaConsulta.instantiate()` | Cria uma tela de consulta a partir da cena do passo 1. |
| `tela.na_vila = true` | Pede a versão que ocupa só o lado direito. |
| `tela.terminou.connect(fechar_consulta.bind(tela))` | **Sinal**: quando a tela avisar "terminei", chame `fechar_consulta`. A consulta não precisa saber que a vila existe. |
| `lugar_da_consulta.add_child(tela)` | Só agora ela aparece no jogo. |

### `fechar_consulta` e `escurecer`

| Código | O que faz |
|---|---|
| `tela.queue_free()` e `pacientes.queue_free()` | Apaga a tela, e Tonho e a filha vão embora. |
| `create_tween()` | Um animador de valores. |
| `tween_property(cortina, "modulate:a", opacidade, 0.3)` | Leva a opacidade da cortina preta até o valor pedido em 0,3 segundo. |

## `vila/pessoa.gd`

| Código | O que faz |
|---|---|
| `@tool` | O script também roda no editor, e as cores aparecem lá. |
| `@export var cor_roupa := ...` | Aparece no Inspetor, para mudar sem mexer no código. |
| `set(valor): cor_roupa = valor; vestir()` | Toda vez que a cor muda, pinta de novo. |
| `if Engine.is_editor_hint(): return` | No editor, não anima. |
| `%Tronco.position.y = QUADRIL + 0.01 * sin(tempo * 2.0)` | Respiração: 1 cm para cima e para baixo. |
| `0.012 * sin(tempo * 38.0)` | O tremor da febre: uma onda pequena e rápida, 38 ÷ 6,28 ≈ 6 vezes por segundo. |
| `fase += velocidade * PASSOS_POR_METRO * delta` | Velocidade × delta são os metros andados neste quadro. |
| `clampf(velocidade / 3.0, 0.0, 1.3)` | Parado, balanço zero. A 3 m/s, balanço completo. Correndo, 30% maior. |
| `material_override = tinta` | Pinta uma peça sem mudar a cor das outras pessoas. |

## `vila/casa.gd`

`pintar` cria um material com a cor da parede e outro com a cor dos detalhes, e os aplica às peças. É a mesma ideia da pessoa.

## `vila/medidor.gd`

| Código | O que faz |
|---|---|
| `var pior := INF` | Começa em infinito, para que qualquer medida seja menor. |
| `quadros += 1` e `tempo += delta` | Conta quadros e soma o tempo. |
| `if tempo < 1.0: return` | Espera juntar um segundo. |
| `quadros / tempo` | Quadros por segundo: uma média de verdade, não um chute de um quadro só. |
| `minf(pior, por_segundo)` | Fica com o menor dos dois. |

## O que mudou na consulta

- `signal terminou` avisa que acabou, e o botão final vira "Voltar para a rua".
- `na_vila` deixa livre 42% da tela à esquerda, para ver os personagens.
- `caminho_do_diario` virou uma variável, para o teste gravar em outro lugar. Os campos gravados são os mesmos.
- A primeira frase agora diz que Tonho **espera no alpendre**.

A versão só em texto ainda funciona: abra `telas/consulta.tscn` e aperte **F6**.

## Para experimentar

1. Em `vila/jogador.gd`, mude `ACELERACAO` para `3.0`. O chão vira sabão. Quanto tempo ele leva para chegar a 3 m/s?
2. Selecione uma casa em `vila/vila.tscn` e mude `Cor Parede` no Inspetor.
3. No papel: médico em (3, 0, −8) e Tonho em (6, 0, −9). Dá para conversar? Faça a conta antes de testar.

# Passo 7: gestos, física, cavalo e polícia, linha a linha

A rua agora reage. Este passo explica como alguém enxerga, como um pote voa e quando a polícia aparece.

## O que mudou ao jogar

- **Gestos:** o médico se abaixa para colher, puxa a planta, cheira e guarda. Ele também mexe o tacho, abre portas e faz carinho em bicho.
- **Bichos:** cachorros, gatos e calangos. O cachorro que ganha carinho passa a seguir você.
- **Física:** potes, pedras, caixotes e barris têm peso. Pote arremessado quebra.
- **F ou clique:** arremessa o que está na mão. De mão vazia, dá um soco.
- **Cavalo:** aperte **E** perto dele para montar e **E** de novo para descer.
- **Polícia:** mentira descoberta e agressão levantam suspeita. Com suspeita, aparecem estrelas e soldados.
- **Vingança e devoção:** alguns pacientes enganados mandam um capanga. Alguns curados seguem você e seguram o soldado.
- **Freira e charlatão:** Irmã Celeste e Salustiano propõem um trato por dia. Quem cumpre ganha, quem falha perde.
- **Cidades:** Pedra Branca abre com 65 de fama e Serra Dourada com 85. Nelas o paciente paga 1,5 e 2 vezes mais.
- **Partida guardada:** o jogo continua de onde parou, pelo menu inicial.

## A matemática, do zero

### Como o soldado enxerga

O soldado vê um cone: até 14 metros, e até 60 graus para cada lado do nariz dele.

Pense em duas setas de tamanho 1 saindo dele. Uma aponta para a frente e a outra aponta para você.
Uma conta diz o quanto elas concordam: multiplique as partes iguais e some.

```
frente      = (0, 1)
até você    = (0,6, 0,8)
produto     = 0 × 0,6 + 1 × 0,8 = 0,8
```

Esse é o **produto escalar**. Com setas de tamanho 1, ele vai de 1 (mesma direção) a −1 (direção oposta) e é igual ao **cosseno** do ângulo entre elas:

| Ângulo | Cosseno |
|---:|---:|
| 0° | 1,0 |
| 60° | 0,5 |
| 90° | 0,0 |
| 180° | −1,0 |

O cosseno de 60° é 0,5. Como 0,8 é maior que 0,5, você está dentro do cone.
Falta uma pergunta: existe parede no meio? O jogo traça uma reta do olho dele até você. Se a reta bate em algo, ele não vê.

### O voo do pote

Ao sair da mão, o pote tem duas velocidades que não se misturam:

- para a frente, 11 metros por segundo, e quase nada a freia;
- para cima, 2,6 metros por segundo, e a gravidade tira 9,8 a cada segundo.

A altura depois de `t` segundos, saindo de 1,5 metro do chão:

```
altura = 1,5 + 2,6 × t − 4,9 × t²
```

O 4,9 é metade de 9,8. A metade aparece porque a velocidade de queda começa em zero e cresce aos poucos: na média, vale metade da final.

A altura chega a zero perto de `t = 0,88`. Nesse tempo o pote andou `11 × 0,88 = 9,7 metros`. A curva desse voo se chama **parábola**.

### Por que o caixote anda mais que o barril

```
força = massa × aceleração      então      aceleração = força ÷ massa
```

O médico empurra com 260 newtons. Sem contar o atrito:

```
caixote de 12 kg:   260 ÷ 12 = 21,7 metros por segundo, a cada segundo
barril de 22 kg:    260 ÷ 22 = 11,8
```

### Da suspeita às estrelas

```
estrelas = arredonda para cima ( (suspeita − 24) ÷ 25 ),      entre 0 e 3
```

| Suspeita | Conta | Estrelas | Soldados |
|---:|---:|---:|---:|
| 24 | 0 ÷ 25 = 0 | 0 | 0 |
| 25 | 1 ÷ 25 = 0,04 | 1 | 1 |
| 50 | 26 ÷ 25 = 1,04 | 2 | 2 |
| 100 | 76 ÷ 25 = 3,04 | 3 | 4 |

Cada noite tira 10 da suspeita. Quem quer sossego espera.

## `regras/vista.gd`

| Código | O que faz |
|---|---|
| `if ate_o_alvo.length() > alcance` | Longe demais: nem faz a conta do ângulo. |
| `frente.normalized()` | Encolhe ou estica a seta até o tamanho 1. |
| `.dot(...)` | O produto escalar. |
| `>= cos(deg_to_rad(abertura))` | Transforma graus em radianos e compara com o cosseno do limite. |

O mesmo arquivo decide se o seu soco pega: 1,5 metro e 55 graus.

## `vila/gente.gd`

Passante, soldado, capanga e devoto usam o mesmo arquivo. Muda só a decisão.

| Código | O que faz |
|---|---|
| `const PAPEIS := {...}` | Velocidade e resistência de cada um. O soldado corre a 4,9 e você a 6, então dá para fugir. |
| `var estado := "passear"` | O que a pessoa está fazendo agora: passear, perseguir, fugir, conversa ou caido. Isso se chama **máquina de estados**. |
| `match papel:` | Escolhe a função de decidir conforme o papel. |
| `sem_ver += delta` | Conta há quanto tempo o soldado não vê você. |
| `if sem_ver > DESISTE` | Depois de 8 segundos ele volta a passear. Até lá, vai ao último lugar onde viu você. |
| `golpe += delta` | O golpe do capanga demora 0,55 segundo para sair. Dá tempo de recuar. |
| `move_toward(direcao * rapidez, 12.0 * delta)` | Ninguém para nem arranca de repente. |
| `is_on_wall()` | Encostou na parede: anda ao longo dela em vez de empurrar. |

## `vila/objeto_solto.gd`

| Código | O que faz |
|---|---|
| `extends RigidBody3D` | Um corpo que o motor de física move sozinho. |
| `mass = ficha.massa` | A massa, em quilos. |
| `continuous_cd = ficha.leve` | Confere o caminho inteiro entre dois quadros. Sem isto, uma pedra rápida atravessa a parede. |
| `rapidez_antes = linear_velocity.length()` | Guarda a velocidade de antes da batida. Depois dela, a física já freou o objeto. |
| `if rapidez_antes >= TIPOS[tipo].quebra` | O pote quebra a partir de 4 metros por segundo. |
| `linear_velocity * 0.3 + Vector3(...)` | Cada caco herda um pedaço do movimento e ganha um empurrão sorteado. |

## `vila/porta.gd`

Um objeto gira em volta do próprio meio, mas uma porta gira na dobradiça. São três passos: leva a dobradiça para o ponto zero, gira e devolve.

```
lugar final = devolver × girar × levar
```

As transformações são lidas da direita para a esquerda. Trocar a ordem muda o resultado.

## `vila/cavalo.gd`

| Código | O que faz |
|---|---|
| `fase += velocidade * 1.7 * delta` | A passada avança com o chão percorrido, e não com o tempo. Por isso a pata não escorrega. |
| `[0.0, PI, PI * 1.5, PI * 0.5]` | No passo, cada pata tem a sua vez: quatro batidas separadas. |
| `[0.0, 0.5, PI, PI + 0.5]` | No galope, as duas da frente vão quase juntas, e as de trás também. |
| `lerpf(passo, galope, passada)` | Mistura os dois jeitos conforme a velocidade. |

## `regras/partida.gd`

| Código | O que faz |
|---|---|
| `const PERIGOSOS := {...}` | Quem denuncia, quem se vinga e quem vira devoto. As fichas dão a pista. |
| `func reagir(caso)` | Roda de noite, para cada caso que virou notícia. |
| `randf() * 100 < fama` | Quem melhorou vira devoto com chance igual à sua fama, tenha sido remédio ou sorte. |
| `const GUARDADOS` | A lista dos campos que vão para o arquivo da partida. |
| `if tudo.has(campo)` | Uma partida de versão antiga pode não ter o campo. Nesse caso fica o valor inicial. |

## Para experimentar

1. No papel: você está a 45 graus do nariz do soldado, a 10 metros. Ele vê? O cosseno de 45° é 0,71.
2. Em `gente.gd`, mude `"correr"` do soldado para 6,5. Ainda dá para fugir a pé? E a cavalo?
3. Em `gestos.gd`, troque `Vector3.UP * 2.6` por `Vector3.UP * 5.0`. Calcule antes: o pote vai mais longe?

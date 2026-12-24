# Passo 18: as brigas e as armas, linha a linha

Antes, uma briga era um soco e um texto. Agora alguém atravessa a rua atrás do doutor, grita, empurra e espera a
resposta. Você corre, briga ou conversa.

## O que mudou ao jogar

- **Quem procura briga:** a partir do terceiro dia, alguém aparece na rua e vem até você. Pode ser um bêbado, um valentão, um rapaz nervoso ou um jagunço.
- **Três saídas:** correr, brigar ou conversar. O humor dele fecha algumas conversas, e o botão diz por quê.
- **F ou clique:** bate. De mão vazia são três golpes em sequência: soco, maletada e chute.
- **C ou botão direito:** segura a guarda. No celular aparece o botão **Defender** durante a briga.
- **Espaço:** esquiva. A escolha sem parar o jogo e a esquiva estão no [passo 19](passo-19-a-rua-apronta.md).
- **X:** troca de arma. No celular, o botão **Arma**.
- **Armas:** Nicolau guarda quatro debaixo da banca. Também dá para tomar a de quem você venceu.
- **O fim é seu:** com ele no chão, você cuida dele, estende a mão, toma a arma ou vai embora.
- **Começar também vale:** quem apanha de graça às vezes se levanta e revida, e aí a culpa é sua.

## A matemática, do zero

### A guarda: três respostas para o mesmo golpe

O jogo conta há quantos segundos a guarda está levantada, e chama isso de `guarda_ha`.

| `guarda_ha` | O que quer dizer | De um golpe de 25 passam |
|---:|---|---:|
| negativo | abaixada | 25 |
| de 0 a 0,28 s | levantou em cima da hora | 0, e ele fica tonto |
| mais que 0,28 s | já estava levantada | 25 × 0,25 = 6,25, que sobe para 7 |

O golpe dele demora 0,55 segundo para sair. Esse é o aviso: o braço vai para trás, e você tem meio segundo para decidir.

### A chance de meter medo

É uma soma. Cada parcela vale pontos de cem:

```
chance = habilidade + humor dele + arma + 2 × vitórias (até 5) + 25 se ele já apanhou
```

Um exemplo, com intimidação no nível 1 (25), contra o rapaz nervoso (30), de facão na mão (20) e com duas vitórias (4):

```
25 + 30 + 20 + 4 = 79
```

O resultado fica sempre entre 5 e 95. Assim nada é certo nem impossível.

### Uma chance em sequência: a guarda dele

O jagunço segura 35 de cada 100 golpes. A chance de um soco passar é `1 − 0,35 = 0,65`. A chance de três passarem
seguidos é o produto:

```
0,65 × 0,65 × 0,65 = 0,27
```

Multiplica-se porque cada golpe é um sorteio novo, que não depende do anterior. Mas o chute **fura** a guarda: nele
a chance é 1. Com soco, maletada e chute, a conta vira `0,65 × 0,65 × 1 = 0,42`.

### Quando aparece alguém

Depois da primeira briga, a chance é de 0,3 por dia. Em média, isso dá uma briga a cada `1 ÷ 0,3 = 3,3` dias. Com honra
de −20 ou menos, a chance sobe para 0,5: uma a cada 2 dias.

### Andar em círculo

Entre um golpe e outro, ele roda em volta de você. A seta que vai dele até você, girada um quarto de volta (π ÷ 2
radianos, ou 90°), aponta para o lado:

```gdscript
destino = global_position + ate_o_medico().normalized().rotated(Vector3.UP, roda * PI / 2) * 2.0
```

- `ate_o_medico()` é a seta dele até você.
- `.normalized()` deixa a seta com tamanho 1.
- `.rotated(Vector3.UP, ...)` gira a seta em torno do eixo que aponta para cima.
- `roda` vale 1 ou −1, e decide se ele vai pela esquerda ou pela direita.
- `* 2.0` põe o destino a dois metros. Refeita a cada quadro, a conta desenha um círculo.

## O que cada fim muda

| Fim | Honra | Fama |
|---|---:|---:|
| Venceu | 0 | +4 |
| Resolveu na conversa | +3 | +2 |
| Meteu medo | −3 | +3 |
| Pagou | 0 | −1 |
| Fugiu | 0 | −2 |
| Perdeu | 0 | −3 |
| **Se você começou**, soma | −5 | −4 |

Vencer com arma quem estava de mão vazia tira mais 3 de honra e levanta suspeita. Cuidar de quem você derrubou rende
6 de honra e 3 de fama.

## Os humores

| Humor | Não adianta | Funciona melhor | Segura |
|---|---|---|---:|
| Bêbado | acalmar | pedir desculpa | 8% |
| Bravo | pagar, até apanhar bastante | brigar | 20% |
| Nervoso | nada é fechado | falar grosso | 30% |
| Jagunço | falar grosso, pedir desculpa | pagar | 35% |

## As armas

| Arma | Moedas | Dano | Alcance | O que tem de diferente |
|---|---:|---:|---:|---|
| Cacete de jucá | 8 | 2 | 1,9 m | barato |
| Relho | 12 | 1 | 2,7 m | fura a guarda e desarma |
| Facão | 22 | 3 | 1,8 m | mete medo |
| Garrucha | 45 | 4 | 14 m | um tiro de cada vez, e a rua inteira corre |

O chumbo custa 4 moedas por 3 tiros. Cada tiro levanta 10 de suspeita.

## `vila/luta.gd`: como se anima um golpe

Um golpe tem três poses: **antes**, **bate** e a volta para a guarda. Cada pose é uma lista de ângulos.

```gdscript
"soco": {
	"antes": {"e": [Vector3(-12, 6, 16), -128.0], "t": 22.0, "c": 0.08},
	"bate": {"e": [Vector3(-94, -8, -10), -4.0], "t": -30.0, "c": 0.16}},
```

- `"e"` é o braço esquerdo: três ângulos do ombro e um do cotovelo, em graus.
- No **antes**, o cotovelo dobra 128° e a mão fica perto do peito.
- No **bate**, o ombro vai a 94° (braço na horizontal) e o cotovelo quase estica.
- `"t"` torce o tronco. Vai de 22° a −30°: são 52° de giro, e é o que faz o soco parecer pesado.
- `"c"` é a curva das costas, em radianos.

| Código | O que faz |
|---|---|
| `boneco.create_tween()` | Cria uma animação que leva um número de um valor a outro. |
| `gesto.parallel()` | Faz esta junta andar ao mesmo tempo que a anterior. |
| `Vector3(ombro.x, -ombro.y, -ombro.z)` | Espelha a pose para o braço direito. |
| `boneco.luta = 1` | Avisa o boneco que os braços são da briga. As pernas continuam andando. |
| `antigo.kill()` | Interrompe o golpe anterior. Sem isto, duas animações puxariam o mesmo braço. |

## `vila/gente.gd`: como ele decide

| Código | O que faz |
|---|---|
| `if tonto > 0` | Aparado em cima da hora, ele não faz nada por 1,4 segundo. |
| `golpe += delta` | Conta o tempo desde que o braço foi para trás. |
| `if golpe >= PREPARO` | Passou o meio segundo: o golpe sai. |
| `if longe <= ALCANCE_DO_GOLPE` | Só acerta se você ainda está perto. Recuar também é defesa. |
| `randf() < guarda` | Sorteia se ele segura o seu golpe. |
| `vida == 1 and randf() < medo` | Com um fio de vida, quem tem medo pode se render. |

## Para experimentar

1. No papel: qual é a chance de quatro socos seguidos passarem pela guarda do valentão, que segura 20%?
2. Em `regras/briga.gd`, mude `APARAR` de 0,28 para 0,5. Ficou fácil demais?
3. Em `vila/luta.gd`, troque o `-94` do soco por `-140` e veja para onde vai a mão.

## Para testar

```
godot --headless --path . --fixed-fps 60 --script res://testes/jogar_briga.gd
```

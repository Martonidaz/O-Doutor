# Passo 20: a rua apronta, linha a linha

Até aqui, a briga parava o jogo para perguntar. Agora nada para: você escolhe andando, e a rua também tem as suas ideias.

## O que mudou ao jogar

- **Escolher sem parar:** a pergunta aparece embaixo da tela. Aperte de **1 a 9**, ou toque na opção. Se você demorar 9 segundos, ele bate. Se for embora andando, também.
- **Responder com a mão:** bater no meio da conversa vale como "Brigar".
- **Esquivar:** a tecla **Espaço** (ou **Esquiva**, no celular) dá um salto curto. Durante ele, golpe nenhum pega.
- **Emendar:** clicar no meio de um golpe já pede o próximo, e quem ataca também emenda golpes.
- **O boteco:** três bêbados vivem em volta da mesa de Zé. Pague uma dose, converse ou peça que larguem a cachaça.
- **De que lado eles ficam:** quem gosta de você entra na sua briga, até Zé. Quem não gosta entra contra, ou começa uma.
- **Briga de bar:** dois se pegam. Você aparta, toma partido, só olha ou cuida de quem cair.
- **Ao acaso:** ladrão, assalto, briga de desconhecidos e emboscada. São no máximo três por dia.

Quem escolheu conversas no ritmo **calmo**, nas opções, não tem relógio nenhum aqui.

## A matemática, do zero

### Um sorteio com pesos: a roleta

Quatro acasos podem acontecer, mas não com a mesma chance. Cada um tem um **peso**, que é o tamanho da sua fatia numa
roleta. A chance é a fatia dividida pela roleta inteira:

```
chance = peso ÷ soma dos pesos
```

De noite, com 60 moedas e sem inimigos:

| Acaso | Peso | Conta | Chance |
|---|---:|---|---:|
| Roubo | 5 | 5 ÷ 14 | 36% |
| Assalto | 6 | 6 ÷ 14 | 43% |
| Emboscada | 0 | 0 ÷ 14 | 0% |
| Briga dos outros | 3 | 3 ÷ 14 | 21% |

O peso do roubo é 3, mais 1 a cada 25 moedas: `3 + 2 = 5`. Quem mostra dinheiro chama ladrão.

O código gira a roleta assim:

```gdscript
var onde := sorte * soma
for nome: String in quanto:
	onde -= int(quanto[nome])
	if onde < 0:
		return nome
```

- `sorte` é um número entre 0 e 1, sorteado antes.
- `sorte * soma` é o lugar onde a bolinha parou. Com sorte 0,5, é `0,5 × 14 = 7`.
- O laço desconta uma fatia por vez. `7 − 5 = 2`, ainda positivo: não foi roubo. `2 − 6 = −4`, negativo: a bolinha está na fatia do assalto.

### Emboscada não é azar

O peso dela é zero enquanto ninguém tem raiva de você. Ele só aparece com inimigos, com gente que não quer ver você, ou
com honra de −20 para baixo. É a conta do que o doutor fez.

### De que lado o bêbado fica

Primeiro, uma soma diz para onde ele pende:

```
pende = afinidade + (fama − 50) ÷ 2 + honra ÷ 3
```

A amizade pesa inteira, porque é dele. A fama vale metade e a honra, um terço, porque são só o que ele ouviu dizer. Com
afinidade 40, fama 60 e honra 15:

```
40 + (60 − 50) ÷ 2 + 15 ÷ 3 = 40 + 5 + 5 = 50
```

De 15 para cima ele pode defender você. A chance é `0,3 + pende ÷ 120`:

```
0,3 + 50 ÷ 120 = 0,3 + 0,42 = 0,72
```

São 72 em 100. De −15 para baixo a conta é parecida, e ele ataca. No meio, ele olha e bebe.

### Quanto o ladrão leva

`lerpf(0.15, 0.35, sorte)` anda de 0,15 até 0,35 conforme a sorte vai de 0 a 1. É uma régua:

```
parte = 0,15 + (0,35 − 0,15) × sorte
```

Com sorte 0,5, a parte é 0,25. De 60 moedas ele leva 15.

### Dá para alcançar o ladrão?

Ele corre a 5,5 metros por segundo, e você a 6. A diferença é meio metro por segundo. Se ele abriu 4 metros:

```
tempo = distância ÷ diferença = 4 ÷ 0,5 = 8 segundos
```

Oito segundos correndo gastam fôlego. Sair na hora vale mais que ter vigor.

## `vila/escolha.gd`: perguntar com o jogo andando

| Código | O que faz |
|---|---|
| `falta -= delta` | Gasta o tempo de responder. `delta` são os segundos desde o último quadro. |
| `tempo.value = falta / toda` | A barra mostra a parte que sobra, de 1 até 0. |
| `visible = not vila.conversando` | Se uma cena tapa a rua, a pergunta espera sem gastar tempo. |
| `vigia.call()` | Pergunta a cada quadro se ainda faz sentido: ele está perto? está de pé? |
| `ao_cansar` | A função que roda se ninguém respondeu. Aqui, ele bate. |
| `evento.physical_keycode - KEY_1` | A tecla 1 dá 0, a 2 dá 1: vira o número da opção na lista. |

## `vila/gente.gd`: brigar com qualquer um

Antes, todo golpe ia para o médico. Agora cada um tem um **alvo**:

```gdscript
func alvo() -> Node3D:
	return rival if tem_rival() else medico
```

- `rival` é outra pessoa da rua. Quem defende você tem como rival quem ataca você.
- Se o rival cai, `tem_rival()` passa a ser falso, e o alvo volta a ser o médico.
- `alheia` diz que a briga dele não é com você. Por isso, dois bêbados se batendo não põem você em guarda.

| Código | O que faz |
|---|---|
| `alguem_ja_bate(outro)` | Numa emboscada, um bate por vez. Os outros rodam em volta. |
| `emendou < 2 and randf() < 0.35` | Quem acerta às vezes emenda mais um golpe, até dois. |
| `outro.apanhar(..., self)` | Diz quem bateu. O que os outros fazem não vira culpa do médico. |

## `vila/jogador.gd`: a esquiva

```gdscript
esquiva = maxf(esquiva - delta, -DESCANSO_DA_ESQUIVA)
```

Um número só faz dois trabalhos. Positivo, é o tempo que falta do salto: começa em 0,3 segundo. Negativo, é o descanso:
desce até −0,55, e só ali dá para saltar de novo. O salto custa 12 de fôlego.

## Para experimentar

1. No papel: com 100 moedas, de dia, qual é a chance de roubo? O assalto de dia pesa 2.
2. Em `regras/acasos.gd`, mude `PENDE_DE_VERDADE` de 15 para 40. Quem ainda defende você?
3. Em `textos/acasos.json`, escreva um motivo novo para a briga de bar.

## Para testar

```
godot --headless --path . --fixed-fps 60 --script res://testes/jogar_acasos.gd
```

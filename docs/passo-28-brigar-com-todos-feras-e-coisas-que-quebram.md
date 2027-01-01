# Passo 28: brigar com todos, feras e coisas que quebram

Antes, o golpe só procurava quem estava andando na rua. A freira, Seu João e o Coronel ficam parados, então o soco passava por eles. Agora o golpe procura quatro coisas: gente andando, gente parada, bicho e coisa que quebra.

## O que há de novo

**Brigar com qualquer morador.** Dê um golpe (F) ou escolha "Partir para a briga" na conversa. Bater em quem estava quieto custa honra, fama e 20 pontos de amizade, e a polícia fica sabendo. Chamar para a briga na conversa custa menos: 2 de honra e 8 de amizade. Algumas pessoas têm quem as defenda, uma vez por dia. Em criança e no paciente que está esperando, o jogo não deixa bater.

**Gente que procura você.**

| Quem | Quando |
|---|---|
| Um morador com raiva | Você passa a menos de 6 metros e a amizade está em -15 ou menos. Uma chance por dia. |
| Alguém que passa | Esbarra em você de propósito. É mais comum para quem tem a honra baixa. |
| Um valente | Há um em cada cidade. Ele desafia, e dá para apostar moedas. |

**Bichos do mato.** Caititu, teiú, cascavel, jacaré, onça-parda e onça-pintada. Eles rodeiam, se abaixam e pulam. Quem perde fica no chão, e você escolhe: fazer um curativo, levar o couro ou deixar.

**Coisas que quebram.** Banca, banco, cercado, vaso, placa, lenha, varal, espantalho, prateleira, carrinho, a mesa do boteco, barris, caixotes e potes. Uma pessoa jogada em cima de uma delas também a quebra. No dia seguinte está tudo consertado.

## A matemática: a chance de o morador vir

`chance = 25 + (-15 - amizade)`, no máximo 85.

Com amizade -40: `-15 - (-40) = -15 + 40 = 25`, e `25 + 25 = 50`. Metade das vezes ele vem.

Menos com menos vira mais porque tirar uma dívida é o mesmo que ganhar: quem devia 40 e deixou de dever ficou 40 mais rico.

E em três dias seguidos? A chance de ele **não** vir num dia é `1 - 0,5 = 0,5`. Nos três dias, multiplicamos: `0,5 × 0,5 × 0,5 = 0,125`. Então a chance de ele vir pelo menos uma vez é `1 - 0,125 = 0,875`, quase 88%.

## A matemática: o círculo da onça

Para rodear você, a onça mira um ponto a 3,4 metros, sempre um pouco à frente de onde está. "Um pouco à frente" é um giro de 0,6 radiano.

Um radiano é o ângulo em que o pedaço de curva tem o mesmo tamanho do raio. Por isso a conta do caminho é só uma multiplicação:

`caminho = raio × ângulo = 3,4 × 0,6 = 2,04 metros`

## `regras/rixas.gd`: as contas

| Código | O que faz |
|---|---|
| `if afinidade > -15: return 0` | Quem não tem raiva não vem. |
| `mini(25 + (-15 - afinidade), 85)` | Soma um ponto de chance para cada ponto de raiva. `mini` fica com o menor dos dois e segura em 85. |
| `floori(dano / 2.0)` | A mão nua tira metade de uma coisa de madeira. `floori` arredonda para baixo. |
| `maxi(1, ...)` | Mas nunca menos que 1, senão o soco fraco não quebraria nada. |
| `static func dela(boneco)` | Decide entre a frase de homem e a de mulher. Batina não conta como saia. |

## `vila/parado.gd` e `vila/rixa.gd`: trocar de corpo

| Código | O que faz |
|---|---|
| `corpo.set_script(Parado)` | Em `vila/pessoa.gd`. O corpo de quem está parado aprende a levar golpe. |
| `rixa.levantar(dono)` | Esconde o boneco parado e põe no lugar uma pessoa que sabe lutar. |
| `Aparencia.copiar(pessoa, alguem.boneco)` | Copia a cara e a roupa, para ninguém notar a troca. |
| `de_pe[alguem] = pessoa` | Anota de quem é o lugar. É um dicionário: a chave é quem luta, o valor é o boneco escondido. |
| `func desfazer(alguem)` | Quando ele chega de volta ao lugar, tira o lutador e mostra o boneco. |

## `vila/briga.gd`: escolher o alvo

| Código | O que faz |
|---|---|
| `gente_na_mira(...)` | Primeiro, a gente que anda. Quem já briga com você passa na frente de todos. |
| `if rival and rival is Gente and not alvo.is_in_group("quebravel")` | No meio de uma briga com gente, o golpe não acerta quem só está olhando. |
| `ate.length() - folga` | Mede até a beirada da coisa, e não até o meio. Uma mesa é larga. |
| `longe += 5.0` | Um bicho manso só leva o golpe se não houver mais nada na frente. |

## `vila/bicho.gd`: um passo de cada vez

| Passo | O que acontece | O que você pode fazer |
|---|---|---|
| `"ronda"` | gira em volta | bater, se ela chegar perto |
| `"arma"` | se abaixa por meio segundo | levantar a guarda ou sair do lugar |
| `"bote"` | pula para onde você estava | esquivar |
| `"recua"` | se afasta, sem defesa | bater |

Isto se chama máquina de estados: o bicho está sempre em um passo só, e cada passo sabe qual é o próximo.

| Código | O que faz |
|---|---|
| `conta -= delta` | `delta` é o tempo desde o último quadro. Quando a conta chega a zero, muda o passo. |
| `destino = ... + ate.normalized() * 1.2` | Mira 1,2 metro depois de você. `normalized` guarda só a direção, com tamanho 1. |
| `if passo == "bote": recuar(1.0)` | Se você aparou, ela já saiu tonta, e esta linha não faz nada. |

## `vila/quebravel.gd`: virar pedaços

| Código | O que faz |
|---|---|
| `vida -= dano` | Cada coisa aguenta alguns golpes. A tabela está em `regras/quebraveis.gd`. |
| `treme.tween_property(...)` | Balança para os dois lados, cada vez menos. |
| `global_transform * Vector3(...)` | Sorteia um ponto dentro da coisa e o converte para o mapa, já com o giro dela. |
| `novo.collision_layer = 0` | Os pedaços caem no chão, mas ninguém tropeça neles. |
| `mapa.juntar(molde)` | Une as peças do mesmo material, para o celular desenhar menos. |

## Para experimentar

1. No papel: com amizade -60, qual é a chance de o morador vir? E de ele vir pelo menos uma vez em dois dias?
2. Em `regras/feras.gd`, mude o `"arma"` da onça de 0.5 para 1.5 e veja como fica fácil se defender.
3. Em `regras/quebraveis.gd`, dê vida 1 ao cercado e jogue alguém em cima dele.

## Para testar

```
godot --headless --path . --fixed-fps 60 --script res://testes/jogar_rixas.gd
```

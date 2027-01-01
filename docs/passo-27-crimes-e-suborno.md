# Passo 27: crimes, procurados e suborno, linha a linha

Antes, o soldado só sabia falar do xarope. Agora cada crime deixa uma acusação própria, e o soldado fala do que mais pesa.

## O que há de novo

| O que você faz | Suspeita | Honra | Fama | Observação |
|---|---|---|---|---|
| bater em alguém | 30 | -5 | -3 | começar uma briga soma mais |
| quebrar o que é dos outros | 15 | -3 | -2 | incêndio provocado e visto soma 35 de suspeita |
| roubar | 25 | -10 | -4 | o bolso de quem caiu, a gaveta de uma casa vazia ou o animal de alguém |
| pagar um soldado com gente olhando | 20 | -4 | -2 | além da honra que o suborno já custa |
| bater em bicho manso | 15 | -6 | -4 | e perde a amizade dele |

Sem testemunha a menos de 12 metros, a polícia e a fama não mudam, mas a honra muda. O roubo e a destruição deixam falta: mesmo sem testemunha, um terço da suspeita aparece. Invadir casa, imposto atrasado, remédio falso, capoeira depois de 1890 e andar de pijama também têm nome e fala.

Cada 25 pontos de suspeita, a partir de 25, valem uma estrela. O motivo aparece embaixo das estrelas.

## O suborno

Fale com o soldado (E). A segunda opção mostra o preço e a chance de ele aceitar.

| Estrelas | Preço | Chance |
|---|---|---|
| 1 | 12 moedas | 75% |
| 2 | 25 moedas | 60% |
| 3 | 45 moedas | 45% |

- Cada suborno dos últimos 10 dias soma metade do preço e tira 10 pontos da chance. Cada nível de carisma acima do primeiro soma 3.
- Se ele aceita, a suspeita e as acusações somem. Se recusa, você fica com as moedas, ganha a acusação de suborno e tem 3 segundos para correr.
- Com alguém a menos de 8 metros, o suborno aceito vira uma acusação nova.

## A matemática: vale a pena pagar?

O valor esperado é a média do que acontece se você repetir a mesma escolha muitas vezes. Com uma estrela e `m` moedas, entregar-se custa metade, `m / 2`. O suborno custa 12 moedas em 75% das vezes, e nada em moedas nas outras 25%:

`custo médio = 0,75 × 12 + 0,25 × 0 = 9 moedas`

As duas contas empatam quando `m / 2 = 9`, ou seja, `m = 18`. Só em moedas, quem tem mais de 18 paga menos subornando. A conta deixa de fora a honra e o risco de ser preso depois da recusa.

## `regras/crimes.gd`: as contas

| Código | O que faz |
|---|---|
| `const LISTA := {...}` | O custo de cada crime visto: suspeita, honra e fama. |
| `static func custo(crime, visto)` | Se ninguém viu, zera a fama e a suspeita, menos a do que deixa falta. |
| `floori(ficha.suspeita / 3.0)` | Divide por três e arredonda para baixo. |
| `lista.sort_custom(...)` | Põe a acusação de mais pontos na frente. Empate segue a ordem de `TODOS`. |
| `static func principal(acusacoes)` | Devolve a primeira da lista, que é a que o soldado lê. |
| `PRECO[...] * (1.0 + MAIS_CARO * recentes)` | Com dois subornos recentes, o preço dobra: 1 + 0,5 × 2 = 2. |
| `clampi(..., 10, 95)` | A chance nunca é certeza, nem para sim nem para não. |

## `regras/partida.gd`: a memória

| Código | O que faz |
|---|---|
| `func levantar_suspeita(quanto, crime := "queixa")` | Soma a suspeita e anota de que crime ela veio. Sem nome, é uma queixa qualquer. |
| `acusacoes[crime] = acusacoes.get(crime, 0) + quanto` | `get` devolve 0 quando o crime ainda não está na lista. |
| `func caducar()` | Suspeita em zero apaga as acusações. |
| `func cometer(crime, quem := "", visto := true)` | A entrada única para o resto do jogo: anota na crônica, tira honra e fama e avisa a polícia. |
| `func subornar()` | Devolve `"aceitou"`, `"recusou"` ou `""` quando falta dinheiro. |

## `vila/perigo.gd`: a rua

| Código | O que faz |
|---|---|
| `func ha_testemunha(onde, longe, menos)` | Procura alguém de pé e visível perto do ponto. `menos` é quem não conta, como a vítima. |
| `func maltratou(bicho)` | Aplica a penalidade, faz o bicho fugir e sorteia se ele morde de volta. Bicho do mato não entra. |
| `func destruiu(dono)` | Quem quebra alguma coisa com dono chama esta função. |
| `func fala_do_soldado()` | Escolhe a fala pela acusação principal. |

## Para experimentar

1. No papel: com duas estrelas, a partir de quantas moedas o suborno sai mais barato do que a cadeia?
2. Em `regras/crimes.gd`, mude `TESTEMUNHA` de 12 para 30 e tente roubar no meio da vila.

## Para testar

```
godot --headless --path . --fixed-fps 60 --script res://testes/jogar_crimes.gd
```

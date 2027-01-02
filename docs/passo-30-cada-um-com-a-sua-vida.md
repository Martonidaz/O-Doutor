# Passo 30: cada um com a sua vida, na mesma vila

No [passo 29](passo-29-a-mesma-vila.md), a vila inteira era dividida, até o dinheiro. Agora a **vila** é de todos e a **vida** é de
cada um. Um pode ser médico e santo enquanto o outro é cangaceiro rico. A história anda para os dois, e quem quiser participa.

## O que é de todos e o que é de cada um

| De todos | De cada um |
|---|---|
| Dia, hora, ano e clima | Dinheiro, impostos, honra e fama |
| Doentes, fila e prontuário | Casa, despensa, roça e itens |
| Moradores: quem vive, parte e morre | Quanto cada morador gosta de você |
| História, missões e eleição | Habilidades, carreira e namoro |
| Obras, incêndios e mudanças na vila | Inimigos, devotos, promessas e juras |
| O rival e os boatos | Suspeita da polícia e acusações |

O que você ganha na vila de um amigo volta com você para a sua.

**Carreira livre.** Sozinho, cada trabalho gasta a vez de um doente. Acompanhado, não: o seu dia é só seu, e quem quer dormir
não precisa esperar o colega terminar a fila. Quando todos se deitam, os doentes que sobraram voltam no dia seguinte.

## Dar, trocar e interceder

Chegue perto do outro doutor e aperte E.

- **Dar**: dinheiro, ervas, remédios, chumbo, o que há na despensa ou um item.
- **Propor uma troca**: você escolhe o que quer dele e o que oferece. Ele aceita ou recusa.
- **Falar bem ao povo**: usa a sua fama para melhorar a dele. Pode não dar certo.
- **Assumir metade da culpa**: a polícia esfria com ele e esquenta com você.

As duas últimas valem uma vez por dia para cada pessoa, e ninguém é obrigado a ajudar.

### A conta de "falar bem"

```
chance = 40 + 0,4 × minha fama + 0,2 × minha honra − 0,4 × suspeita dele      (entre 10% e 90%)
ganho  = (minha fama − fama dele) ÷ 4                                        (entre 1 e 15)
custo  = 1 + suspeita dele ÷ 25, sem a parte quebrada
```

Exemplo: fama 60 e honra 20, ajudando alguém com fama 20 e suspeita 50.

```
chance = 40 + 0,4 × 60 + 0,2 × 20 − 0,4 × 50 = 40 + 24 + 4 − 20 = 48%
ganho  = (60 − 20) ÷ 4 = 10
custo  = 1 + 50 ÷ 25 = 3
```

Em média ele ganha `48% de 10 = 0,48 × 10 = 4,8` de fama. Essa média se chama **valor esperado**: se vocês repetissem isso
muitas vezes, a soma dividida pelo número de tentativas chegaria perto de 4,8. Num dia só, sai 10 ou sai 0.

## A história em grupo

1. Alguém chega ao ponto da cena e aperta E. Os outros recebem um convite por 15 segundos.
2. Quem aceita vê a cena, ao lado de quem chamou. Quem recusa segue o próprio dia. A história anda sem ele.
3. As falas andam juntas. Depois que o primeiro passa, os outros têm 7 segundos.
4. Na hora de decidir, todos veem o voto de todos e podem mudar. Com todos de acordo, a cena segue na hora.
5. Sem acordo, são 15 segundos para conversar. Depois vale a resposta mais votada.

**Empate?** Vale o voto do doutor que a pessoa da cena **prefere**. Se ela não prefere ninguém, vale o de quem chamou.

**Quem fala por todos?** Entre os que votaram na resposta vencedora, quem tem a maior chance de convencer.
Cada colega que apoia soma 5 pontos, e ser o preferido soma 10:

```
Ana convence com 40% e votou em mentir.
Beto (30%) e Caio (60%) votaram em dizer a verdade.
Vence "a verdade", 2 a 1. Fala Caio:  60 + 5 (apoio de Beto) = 65%
```

**O que fica com cada um.** Honra, fama e suspeita pesam em quem votou na resposta vencedora. O dinheiro ganho se divide entre
eles. Quem falou paga o que a resposta custa, e o inimigo que ela fizer é dele.

## O preferido

Cada morador guarda quanto gosta de cada doutor. O preferido é quem tem o maior número, a partir de 45, o mesmo "amigo" do resto do
jogo. Empate no alto: ninguém é o preferido. Quando muda, aparece um aviso como "Inácia agora gosta mais de você". Um morador que já
namora um doutor não aceita o outro.

## O código, parte por parte

### `regras/companhia.gd`: só contas

| Código | O que faz |
|---|---|
| `clampi(valor, 10, 90)` | Prende o valor entre 10 e 90. Nunca é impossível, nunca é certo. |
| `roundi((minha_fama - fama_dele) / 4.0)` | Divide por `4.0`, e não por `4`, para guardar a parte quebrada, e só depois arredonda. |
| `melhor = -absi(melhor)` | Empate no alto vira número negativo, que quer dizer "ninguém por enquanto". |
| `conta.get(escolha, 0) + 1` | Conta votos: pega o que já há, ou 0 se é o primeiro, e soma 1. |
| `for quem in [chamou, prefere]` | No empate, o último da lista escreve por cima. Por isso o preferido manda mais. |

### `regras/trocas.gd`: o que passa de mão

Um bem é `{"tipo": "mala", "id": "ervas", "n": 3}`, e quer dizer três ervas.

| Código | O que faz |
|---|---|
| `serve(bem)` | Confere o que chegou pela rede. Quantidade negativa daria dinheiro a quem paga, então é recusada. |
| `partida.fisco.renda -= bem.n` | Receber dinheiro soma na renda da semana. Presente de amigo não é renda, e esta linha desfaz a soma. |
| `cabe(bem, partida)` | Item é um de cada. Quem já tem uma sela não recebe outra. |

### `rede/tratos.gd`: a troca sem sumir nem dobrar

O perigo é a internet cair no meio. Por isso a troca tem três passos, como um cartório:

```
1. Ana oferece:  as 10 moedas saem do bolso dela e vão para a mesa.
2. Beto aceita:  as 2 ervas saem da mala dele e vão para a mesa.
3. Ana confere que a oferta ainda vale, pega as ervas e manda Beto pegar as moedas.
```

| Código | O que faz |
|---|---|
| `na_mesa` | O que saiu do meu bolso e espera resposta. |
| `aceitas` | O que eu pus na mesa para fechar a troca do outro. |
| `desistir(numero)` | Passaram 60 segundos, ou o outro saiu: volta tudo para o bolso. |

Resta um caso raro: se a conexão cair entre o passo 3 de um aparelho e o do outro, a troca pode ficar pela metade.

### `rede/cenas.gd`: a mesa

O aparelho de quem abriu a vila faz a **mesa**, mesmo que o doutor dele não entre na cena.

| Código | O que faz |
|---|---|
| `mesa.fase` | `"convite"` enquanto espera respostas, e depois `"cena"`. |
| `passei(fala)` | Um aparelho avisa: "já li a fala número tal". |
| `if fala != mesa.cursor: return` | Um aviso atrasado, de fala que já passou, não conta. |
| `mesa.prontos.size() >= mesa.gente.size()` | Todos leram: a mesa manda todos adiante. |
| `mesa.todos_votaram` | Um cronômetro. Vale `-1` enquanto está parado. |
| `guardar()` | Escreve na vila o que aconteceu. `mesa.guardada` garante que é uma vez só. |

### `regras/partida.gd`: de quem é o doente

| Código | O que faz |
|---|---|
| `caso["medico"] = quem_sou` | O doente atendido por uma visita leva o número sorteado do aparelho dela. |
| `caso_meu(caso)` | De manhã, cada um recebe a paga, a fama e a culpa só dos seus doentes. |
| `amanhecer_fora()` | A noite de quem está na vila de outro: a casa, a roça, as promessas e os impostos dele. |
| `viver_em_mim()` e `viver_na_vila()` | Uma cena tem duas partes: a de cada doutor e a da vila. |

Esse número é sorteado uma vez, fica no aparelho e não diz quem joga.

### As marcas

`marcas` é a lista do que já aconteceu. Quase tudo nela é da vila, mas "casou" é de uma pessoa. Em `regras/vila_junta.gd`,
`valor()` separa as que viajam, e `por()` devolve as suas ao lugar depois que a lista da vila chega.

## O que ainda não é dividido

- Cada um vê os próprios bichos soltos e as próprias feras.
- A casa do outro ainda não pode ser visitada.
- Só um doutor por vez pode ser candidato na eleição.
- Quem sente alguma coisa e vem procurar o doutor só procura quem abriu a vila.

## Os testes

```
godot --headless --path . --script res://testes/testar_companhia.gd
godot --headless --path . --script res://testes/jogar_vila_junta.gd
```

O primeiro confere as contas desta página. O segundo abre três jogos de verdade: dois trocam moedas por ervas, um assume a culpa do
outro, e os dois votam na cena do bode até concordar.

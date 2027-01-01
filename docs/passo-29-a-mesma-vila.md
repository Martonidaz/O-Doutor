# Passo 29: a mesma vila, e de casas diferentes

No [passo 23](passo-23-jogar-junto.md), cada um via o outro andando dentro da própria partida. Agora até quatro pessoas
jogam **na mesma partida**, no mesmo Wi-Fi ou pela internet.

## Como jogar

**No mesmo Wi-Fi.** Um abre *Jogar junto* e toca em **Abrir a vila neste Wi-Fi**. Os outros escolhem o nome dele na lista.

**De casas diferentes.** Um toca em **Abrir a vila pela internet** e manda o código, como `GTY T2L`, por mensagem. Os outros
escrevem o código em *Jogar junto*. Esta opção só aparece depois que o servidor é publicado: veja [servidor/](../servidor/README.md).

## O que é de todos e o que é de cada um

| De todos | De cada um |
|---|---|
| Doentes, fila do dia, prontuário e notícias | Vida, fome, sede, doença, banho e roupa |
| Moradores: o que sentem e o que já conversaram | Habilidades, mala, itens, receitas e armas |
| Dinheiro, honra, fama e impostos | Suspeita da polícia e acusações |
| Inimigos, juras e devotos | Animais, veículos, namoro e caminho de vida |
| Dia, hora, casa, roça e missões | Os dois irmãos e qual deles está em uso |

Regras que nascem disso:

- **Um doente, um doutor.** Quem chega depois lê "Ana já está atendendo este doente".
- **O dia vira quando todos se deitam**, ou quando o sol nasce no aparelho de quem abriu a vila.
- **O inimigo procura o doutor mais perto.** Você pode bater no inimigo do seu amigo.
- **Cair ou ser preso** custa dinheiro de todos, mas não vira o dia dos outros.
- **Ao sair**, a sua vila volta como estava. O que você aprendeu e pôs na mala vai com você.

Ainda não são divididos: as cenas da história (só quem abriu a vila as vê), os bichos e as feras, a mobília quebrada, o incêndio enquanto
acontece e as falas de quem passa. Com o menu aberto no aparelho do dono, quem passa na rua para para todos.

## A ideia central: mandar a mudança, e não o total

Ana e Beto têm 20 moedas. No mesmo instante, Ana gasta 4 e Beto ganha 10.

```
Mandando o total:    Ana diz "16", Beto diz "30". Quem chega por último apaga o outro.
Mandando a mudança:  Ana diz "−4", Beto diz "+10".   20 − 4 + 10 = 26
```

Somar dá no mesmo em qualquer ordem: `20 − 4 + 10` é igual a `20 + 10 − 4`. Em matemática isso se chama **comutar**.
Por isso não importa qual recado chega primeiro.

### E enquanto a resposta não vem?

Pela internet, um recado demora. Se Beto esperasse a resposta, cada compra travaria a tela. Então ele muda a própria cópia
na hora e guarda a mudança numa lista de **enviadas**. Quando o dono responde, a conta certa é:

```
certo = o que o dono confirmou + o que eu mandei e ele ainda não viu
```

Exemplo, com a base em 20:

| Momento | Base | Enviadas | Na tela |
|---|---|---|---|
| Beto ganha 10 | 20 | +10 | 30 |
| Chega "Ana gastou 4" | 16 | +10 | 26 |
| O dono confirma o +10 | 26 | nada | 26 |

A tela nunca mostrou um número errado por muito tempo, e no fim os dois têm o mesmo.

### Listas

A fila `[5, 6, 7]` vira `[6, 7]`. Viaja só o miolo que mudou: "na posição 0, sai o 5, não entra nada". Se o outro
aparelho já tinha tirado o 5, ele procura, não acha, e nada acontece. O mesmo doente não sai duas vezes.

## O código: `regras/vila_junta.gd`

Só contas. Dá para testar sem rede.

| Código | O que faz |
|---|---|
| `const DE_TODOS` | Os nomes das variáveis da `Partida` que são da vila. O que não está aqui é do corpo. |
| `"fisco"]` no fim | Pôr dinheiro soma na renda da semana. O fisco vem depois, para corrigir essa soma. |
| `if antes == agora: return null` | O que não mudou não viaja. |
| `return {"+": agora - antes}` | Um número vira a diferença. |
| `while comeco < menor and antes[comeco] == agora[comeco]` | Anda pela lista enquanto as duas são iguais. O que sobra é o miolo. |
| `antes[-1 - fim]` | Índice negativo conta do fim: `-1` é o último. |
| `diferenca(antes[chave], agora[chave])` dentro dela mesma | **Recursão**: para comparar um dicionário dentro de outro, a função chama a si mesma. |
| `atual.clear()` e `atual.merge(...)` | Troca o conteúdo sem trocar o dicionário. Quem já o tinha na mão continua vendo o certo. |
| `var_to_bytes(tudo).compress(...)` | Transforma em bytes e aperta. Uma vila nova inteira cabe em uns 2 KB. |

## `rede/junta.gd`: quem manda

Quem abriu a vila é o **dono**, e a conta dele é a que vale.

| Código | O que faz |
|---|---|
| `INTERVALO := 0.2` | Cinco vezes por segundo, cada um vê o que mudou desde a última vez. |
| `sombra` | A cópia da última vez. Mudança é a diferença entre a partida e a sombra. |
| `contar_ao_dono()` | A visita manda as mudanças dela, numeradas. |
| `receber_da_visita()` | O dono soma. Na próxima conta, a mudança vai a todos. |
| `while enviadas[0].numero <= recebidas` | O dono disse até que número já viu. Essas saem da lista. |
| `entrar_na_vila()` | Guarda a vila da visita em `Partida.da_casa`, põe a do dono no lugar e monta a cena de novo. |
| `largar()` | O caminho de volta. |
| `barrado(alvo)` | Antes da tecla E, vê se outro doutor já está com aquela pessoa. |
| `espera_os_outros()` | Antes de virar o dia, vê se falta alguém se deitar. |

Em `Partida.guardar()`, a linha `da_casa.get(nome, get(nome))` quer dizer: "se há uma vila na gaveta, é ela que vai para o
arquivo". Assim o jogo pode fechar no meio da visita, e a partida do convidado continua inteira.

## `rede/vultos.gd`: a gente da rua

Cada pessoa tem **um aparelho só que pensa por ela**. Nos outros anda um **vulto**, que copia os movimentos.

| Código | O que faz |
|---|---|
| `contar()` | Dez vezes por segundo, manda o corpo de quem está a menos de 55 metros de outro doutor. |
| `encolher()` | 28 números em 62 bytes, e não 112. O ângulo 1,234 viaja como o inteiro 1234, que ocupa metade. |
| `bater()` | Você acertou um vulto: a pancada vai ao aparelho que pensa por ele. |
| `passar_adiante()` | Uma vez por segundo, cada inimigo à solta vê quem está mais perto e, se for outro, muda de aparelho. |
| `TROCA := 4.0` | O outro precisa estar 4 metros **mais** perto. Sem essa folga, um inimigo no meio do caminho ficaria trocando sem parar. |

Quanto isso gasta, com dez pessoas por perto: `10 pessoas × 62 bytes × 10 vezes = 6.200 bytes por segundo`, uns 6 KB.

## Pela internet: por que precisa de um servidor

O roteador de casa deixa sair, mas barra quem chega sem ser chamado. Com dois roteadores, um barra o outro. A saída é os
dois **ligarem para fora**, para o mesmo lugar, que repassa os recados. Esse lugar é a pasta `servidor/`.

`rede/sala.gd` faz o papel da ponte do Wi-Fi. O resto do jogo não sabe a diferença.

| Código | O que faz |
|---|---|
| `extends MultiplayerPeerExtension` | O modelo do Godot para quem quer fazer a própria ponte. |
| `WebSocketPeer` | Uma ligação que fica aberta e leva recados nos dois sentidos. |
| `sortear_codigo()` | 6 letras de um alfabeto de 32, sem I, O, 0 e 1, que se confundem. |
| `A_CADA := 0.06` | Junta os recados e manda uns 15 pacotes por segundo, em vez de dezenas. |
| `if ... > ENTUPIU: return OK` | Com a internet lenta, foto velha do corpo é jogada fora. Dinheiro e doente nunca são. |

**Dá para adivinhar um código?** São 32 opções em cada um dos 6 lugares: `32 × 32 × 32 × 32 × 32 × 32 = 1.073.741.824`.
Com 100 salas abertas, um chute acerta uma vez em cada 10 milhões, mais ou menos.

**Quanto cabe no plano grátis?** O limite é de 100.000 pedidos por dia, e 20 recados contam como 1 pedido:

```
15 recados por segundo ÷ 20     = 0,75 pedido por segundo, por pessoa
2 pessoas                       = 1,5 pedido por segundo
100.000 ÷ 1,5 ÷ 3.600 segundos  = 18,5 horas por dia
```

Com quatro pessoas, a metade: 9 horas. É a soma de todas as salas do dia. Passou disso, a internet para até as 21 h de Brasília,
quando o limite recomeça, e ninguém é cobrado. Fonte: [preços da Cloudflare](https://developers.cloudflare.com/durable-objects/platform/pricing/).

## Não confiar no que chega

- Uma mudança que não combina com o tipo do valor é ignorada.
- A visita não pode mudar o dia nem a hora.
- Só dados são lidos: um pacote não pode trazer código.
- Honra, fama e dinheiro não passam dos limites.
- O servidor carimba quem mandou cada recado. Ninguém se passa por outro.

Ainda assim, quem joga com você pode trapacear no dinheiro da sua vila. Mande o código só a quem você conhece.

## Quando mexer aqui

- Variável nova na `Partida`? Se é da vila, ponha em `DE_TODOS`. Se não puser, ela fica com cada um.
- Mudou `DE_TODOS` ou algum recado? Aumente `VERSAO`, em `regras/rede.gd`.

## Os testes

```
godot --headless --path . --script res://testes/testar_vila_junta.gd
godot --headless --path . --script res://testes/jogar_vila_junta.gd
```

O segundo abre **três jogos de verdade**. Para repetir passando pelo servidor, ligue-o antes, em outra janela:

```
cd servidor && npm install && npx wrangler dev --port 8787
godot --headless --path . --script res://testes/jogar_vila_junta.gd -- ws://127.0.0.1:8787
```

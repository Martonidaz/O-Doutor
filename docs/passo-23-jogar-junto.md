# Passo 23: jogar junto, linha a linha

Até quatro aparelhos, celular ou computador, se encontram na mesma vila.

## Como jogar

1. Ponha os dois aparelhos no **mesmo Wi-Fi**, com a **mesma versão** do jogo.
2. No primeiro: **Jogar junto**, no menu inicial ou no menu da tecla M. Escreva seu nome e escolha **Abrir a minha vila**.
3. No segundo: **Jogar junto**. O nome do primeiro aparece na lista. Escolha **Entrar na vila de ...**.
4. Quem fez isso no menu inicial volta e escolhe **Continuar** ou **Novo jogo**.

Se o nome não aparecer, escreva no segundo aparelho o endereço que o primeiro mostra, como `192.168.0.7`.
No Windows, na primeira vez, o firewall pergunta se o jogo pode usar a rede. Permita em redes privadas.

Perto do outro doutor, **E** abre as frases prontas. **Ir até ...**, no painel, leva você para o lado dele.

## O que é dividido e o que não é

| Vocês dividem | Cada um tem o seu |
|---|---|
| O corpo: andar, correr, nadar, brigar, dançar, montar | Os doentes, o dinheiro, a fama e a história |
| O nome, a roupa e as frases | A hora do dia e quem passa na rua |

Por isso, se um bate num valentão, o outro vê os golpes, mas não o valentão. Dividir também os moradores exige que um
aparelho mande no mundo e os outros obedeçam. É um passo bem maior, porque hoje toda a vila lê uma partida só.

## A ideia central: fotos do corpo

Mandar vídeo seria pesado. Mandar "ele está andando" exigiria um código para cada ação. O jogo manda uma **foto do corpo**:
28 números com o lugar, o giro e o ângulo de cada junta, 20 vezes por segundo.

```
28 números × 4 bytes  = 112 bytes por foto
112 × 20 por segundo  = 2.240 bytes por segundo, uns 2 KB
```

Uma música em MP3 comum gasta 16 KB por segundo, sete vezes mais.

## A matemática, do zero

### O meio do caminho: interpolação

Chegam 20 fotos por segundo, mas a tela desenha 60 quadros. Sem conta nenhuma, o outro andaria aos pulinhos.
Entre duas fotos, o jogo inventa os quadros do meio:

```
agora = antes + (depois − antes) × t
```

`t` vai de 0 (a foto velha) a 1 (a nova). Se ele estava em 2 metros e foi para 4, com `t = 0,5` está em `2 + (4 − 2) × 0,5 = 3`.

### Ângulo tem dois caminhos

De 350 para 10 graus, a conta de cima daria a volta inteira para trás: 340 graus. O caminho curto tem 20, passando pelo zero.
`lerp_angle` escolhe sempre o curto. Por isso as posições usam `lerpf`, e os ângulos usam `lerp_angle`.

### Por que 75 milésimos, e não 50

20 fotos por segundo são uma a cada `1 ÷ 20 = 0,05` segundo. O boneco leva `1,5 ÷ 20 = 0,075` para chegar à foto nova.
Se a próxima atrasa um pouco, ele ainda está andando e não dá tranco. O preço é um atraso pequeno: correndo a 6 metros por segundo,
ele aparece uns `6 × 0,075 = 0,45` metro atrás, mais a demora da rede.

## O código

| Arquivo | O que faz |
|---|---|
| `regras/rede.gd` | Só contas e conferências. Não abre conexão, então se testa sem rede. |
| `rede/rede.gd` | Abre, procura, entra, manda e recebe. Vive fora da vila, e por isso resiste à noite, quando a vila recomeça. |
| `rede/companheiro.gd` | O boneco do outro. |
| `rede/painel.gd` | A folha "Jogar junto". |
| `textos/rede.json` | Os textos e as frases prontas. |

Nos arquivos comuns entrou o mínimo: uma linha em `vila/vila.gd`, um botão em cada menu e as permissões do Android.

### `rede/rede.gd`

| Código | O que faz |
|---|---|
| `process_mode = PROCESS_MODE_ALWAYS` | Continua rodando com o menu aberto. O seu jogo para, mas os outros não. |
| `ENetMultiplayerPeer.new()` | A ponte. ENet é um jeito de mandar mensagens por UDP, que é rápido. |
| `create_server(PORTA, GENTE - 1)` | Abre a vila para mais três. A porta é o número que separa o jogo dos outros programas do aparelho. |
| `create_client(endereco, porta)` | Entra na vila de alguém. |
| `busca.set_broadcast_enabled(true)` | Deixa perguntar à rede toda de uma vez. No Android, também deixa ouvir essas perguntas. |
| `@rpc("any_peer", "call_remote", "reliable")` | Esta função pode ser chamada de outro aparelho. `reliable` repete até chegar: serve para o nome e as frases. |
| `"unreliable_ordered"` | Sem repetir. Uma foto perdida não faz falta, porque a próxima já vem. |
| `multiplayer.get_remote_sender_id()` | O número de quem mandou. Cada um só mexe no próprio boneco. |
| `if foto != ultima_foto or desde_a_foto >= 0.5` | Quem está parado manda só duas fotos por segundo, e poupa bateria. |

### Como a vila é achada

Quem procura manda, a cada segundo, uma pergunta para `255.255.255.255`, que quer dizer "todos nesta rede".
Quem tem a vila aberta responde com o nome. Um número sorteado na abertura evita que a mesma vila apareça duas vezes na lista.

O iPhone não ouve esse tipo de pergunta, então uma em cada quatro vai também a cada endereço da rede, um por um.
A conta está em [O jogo no iPhone](iphone.md).

### Não confiar no que chega

Outro programa poderia mandar qualquer coisa para a porta do jogo. Tudo passa por `regras/rede.gd` antes de ser usado:

- Uma foto com tamanho errado, com um "não é número" ou fora do mundo é jogada fora.
- Uma roupa ou montaria que não existe vira a comum.
- O nome tem no máximo 16 letras.
- As frases são só o **número** delas na lista. Ninguém escreve o que quiser na tela do outro.

## Pela internet

O mesmo código funciona, mas o roteador de casa barra quem vem de fora. Há dois jeitos hoje, sem servidor nosso:

1. **Uma rede particular**, com um programa que faz os dois aparelhos parecerem estar na mesma casa. Usa-se o endereço que ele mostra.
2. **Liberar a porta** 24878, UDP, no roteador de quem abre a vila. O outro escreve o endereço público dele.

Para funcionar com um código de sala, sem configurar nada, é preciso um servidor no meio, que custa dinheiro por mês.

## Permissões do Android

`export_presets.cfg` agora pede internet, estado da rede e do Wi-Fi, e ouvir perguntas feitas à rede toda. Nenhuma abre pergunta ao jogador hoje.
Quando o jogo passar a mirar o Android 17 (API 37), entra uma permissão nova, para a rede local, que o jogador precisa aceitar:
<https://developer.android.com/privacy-and-security/local-network-permission>.

O texto "Sobre", nas opções, dizia que o jogo não usa a internet. Ele foi corrigido.

## Quando mexer aqui

Mudou a ordem ou a quantidade de números da foto, ou os campos da ficha? Aumente `VERSAO`, em `regras/rede.gd`.
Assim, dois jogos diferentes avisam em vez de se entenderem errado.

## Os testes

```
godot --headless --path . --script res://testes/testar_rede.gd
godot --headless --path . --script res://testes/jogar_junto.gd
```

O segundo abre **dois jogos de verdade** neste computador, e um procura o outro. Ele roda sem `--fixed-fps`, porque a rede corre no relógio de verdade.

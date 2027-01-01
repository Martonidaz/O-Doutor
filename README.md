# O Doutor

![A capa do jogo: um homem de maleta e um bode andam por uma vila do sertão, desenhados como xilogravura de cordel](docs/imagens/capa.jpg)

Sertão, 1878, no meio de uma grande seca. Bento carregava a mala de um médico da capital. O médico morreu na estrada, e a vila de Olho d'Água recebeu Bento como se ele fosse o doutor. Ele não desmentiu.

**O Doutor** é um jogo em 3D, em português, sobre o que esse homem faz com a mentira. O mesmo projeto roda no computador e no celular Android. Foi feito no [Godot](https://godotengine.org) 4.8, com visual inspirado na literatura de cordel.

> Esta é uma obra de ficção. As doenças, as chances e os remédios do jogo têm números inventados e não servem como informação médica.

**Atalhos:** [O jogo](#o-jogo) · [Como rodar](#como-rodar) · [Controles](#controles) · [A matemática](#a-matemática-por-trás) · [Os dados](#os-dados-da-consulta-à-tabela) · [O código](#como-o-código-é-organizado) · [Testes](#testes) · [Documentação](#documentação-linha-a-linha) · [Limites](#limites-conhecidos)

## O jogo

| | |
|---|---|
| ![A rua da vila de manhã, com moradores conversando e a capela ao fundo](docs/imagens/vila.jpg) | ![Uma consulta: a filha, o vaqueiro doente, o doutor, o caderno com a chance de cada doença e as perguntas possíveis](docs/imagens/consulta.jpg) |
| **A vila** tem moradores com casa, trabalho e opinião sobre você. | **A consulta** mostra a chance de cada doença, que muda a cada pergunta. |
| ![Forró à noite, com fogueira, bandeirinhas e pares dançando](docs/imagens/forro.jpg) | ![O doutor dentro de uma casa em chamas, com o ar em 90%](docs/imagens/incendio.jpg) |
| **O forró** tem letra na tela, fogueira e par para dançar. | **O incêndio** pode ter gente dentro, e o ar acaba. |

- **Medicina e mentira.** Em cada consulta você trata, admite que não sabe ou vende um tônico que não cura nada. Cada caminho mexe com o dinheiro, a fama e a honra.
- **Dois protagonistas.** Comece com um homem ou uma mulher, escolha os nomes e troque de um para o outro durante o jogo.
- **História.** São 33 cenas, de 1878 a 1885, e nove finais. Nenhuma partida mostra todas.
- **Efeito borboleta.** 58 regras ligam o que você fez a algo que acontece dias depois, em outro lugar.
- **Política.** Há eleição a cada quatorze dias, com quatro coronéis e um bode candidato.
- **Cultura.** Forró, capoeira, festa junina e 15 seres das lendas.
- **Vida no sertão.** 23 missões, roça, pesca, gado, comércio, escambo, jogos de mesa e viagens até Fortaleza.
- **Jogar junto.** Até quatro aparelhos no mesmo Wi-Fi, celular ou computador, na mesma vila. Os doentes e a história continuam sendo de cada um.
- **Três partidas guardadas**, legendas e opções de visão.

### No celular

![A mesma vila no formato do celular, com o direcional e o botão de ação na tela](docs/imagens/celular.jpg)

O projeto é um só. Mudam os comandos, que viram botões na tela, e alguns ajustes de desenho para o jogo pesar menos. Os detalhes estão em [O jogo no celular](docs/celular.md) e em [O jogo liso no celular](docs/desempenho.md).

## Como rodar

### No computador

1. Instale o [Godot 4.8](https://godotengine.org/download), na versão padrão. Não precisa da versão .NET.
2. Clone este repositório. São algumas centenas de megabytes, quase tudo voz gravada.
3. No Godot, escolha **Importar** e aponte para o `project.godot`, dentro da pasta `jogo/`.
4. Espere a primeira importação terminar e aperte **F5**.

### No Android

Copie o arquivo `.apk` para o aparelho, abra e permita a instalação quando o Android pedir. Para gerar o seu próprio `.apk`, siga [O jogo no celular](docs/celular.md).

## Controles

| Ação | Teclado e mouse | Controle (nomes do Xbox) | Toque |
|---|---|---|---|
| Andar | W A S D ou setas | Alavanca esquerda | Arrastar na metade esquerda |
| Correr | Shift | LB | Arrastar até a borda do círculo |
| Girar a câmera | Mouse, ou Q e R | Alavanca direita | Arrastar na metade direita |
| Falar e usar | E | A | Botão grande com o nome da ação |
| Bater ou lançar | F | X | Botão **Soco** ou **Lançar** |
| Defender | C | LT | Botão na tela, durante a briga |
| Esquivar | Espaço | B | Botão na tela, durante a briga |
| Trocar de protagonista | T | RB | Botão com o nome do irmão |
| Soltar ou pegar a maleta | G | Apertar a alavanca direita | Botão **Maleta** |
| Tirar ou pôr o chapéu | H | Segurar a alavanca direita | Botão **Chapéu** |
| Dormir | N | Direcional para baixo | Botão **Dormir** |
| Mapa | Tab | View | Tocar no mapa pequeno |
| Menu | M | Menu | Botão de três riscos |

## A matemática por trás

O jogo usa contas de verdade com números de mentira. Três exemplos:

### A consulta é o teorema de Bayes

Antes de qualquer pergunta, a maleita (nome antigo da malária) tem 25% de chance e o resfriado forte tem 35%. O paciente diz que tem calafrio. No jogo, 90% de quem tem maleita sente calafrio, contra 20% de quem está resfriado.

Para cada doença, multiplique a chance de antes pela chance do sinal:

| Doença | Antes | Calafrio, se tiver a doença | Antes × sinal | Depois |
|---|---:|---:|---:|---:|
| Maleita | 0,25 | 0,90 | 0,2250 | **61%** |
| Resfriado forte | 0,35 | 0,20 | 0,0700 | 19% |
| Pneumonia | 0,12 | 0,35 | 0,0420 | 11% |
| Disenteria | 0,18 | 0,15 | 0,0270 | 7% |
| Escorbuto | 0,10 | 0,05 | 0,0050 | 1% |
| **Soma** | 1,00 | | **0,3690** | |

A coluna "Depois" é cada produto dividido pela soma: 0,2250 ÷ 0,3690 ≈ 0,61. A divisão faz as chances voltarem a somar 100%, a menos do arredondamento. São os números que aparecem na foto da consulta. O código está em `regras/doencas.gd`, na função `chances`.

### A fuga do incêndio é uma curva exponencial

Quanto tempo alguém leva para perceber o fogo e sair? O jogo sorteia um número `u` entre 0 e 1 e calcula `tempo = -média × ln(1 - u)`. De dia, a média é de 12 segundos. A chance de alguém ainda estar lá dentro depois de 20 segundos é `e^(-20/12)`, perto de 19%. A explicação completa está no [passo 26](docs/passo-26-o-incendio-com-gente-dentro.md).

### Uma voz nova é uma média ponderada

No programa que gera as falas, cada voz é uma lista de 256 números. Misturar 60% de uma com 40% de outra, posição por posição, cria uma pessoa que não existia. A conta está em [As vozes](docs/passo-10-as-vozes.md).

## Os dados: da consulta à tabela

Quando o jogo roda de dentro do repositório, a decisão de cada atendimento vira uma linha em `dados/bronze/consultas.jsonl`. Um projeto [dbt](https://www.getdbt.com) com [DuckDB](https://duckdb.org) transforma essas linhas em três camadas:

```mermaid
flowchart LR
    A[Consulta no jogo] -->|uma linha JSON| B[(Bronze<br>o dado como chegou)]
    B -->|tira repetidos<br>e ajusta os tipos| C[(Silver<br>uma linha por consulta)]
    C -->|soma por ação| D[(Gold<br>resumo das escolhas)]
```

| Camada | Modelo | O que faz |
|---|---|---|
| Bronze | `bronze_consultas` | Lê o arquivo sem mudar nada |
| Silver | `silver_consultas` | Remove linhas repetidas, converte os tipos e descarta evento sem identificador |
| Gold | `gold_resumo_acoes` | Conta as consultas e soma o dinheiro e a honra de cada ação |

Três testes conferem a camada silver: o identificador não se repete, não é vazio, e a ação é uma das quatro que o jogo grava: tratar, admitir, vender o tônico ou responder a um pedido.

Para rodar, na raiz do repositório (no Windows, troque a segunda linha por `.venv\Scripts\activate`):

```bash
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
cd transformacao
dbt build
dbt show --select gold_resumo_acoes
```

O `dbt build` deve terminar com `PASS=6`: três modelos e três testes. No `.apk`, sem o repositório por perto, as decisões ficam só no aparelho do jogador.

## Como o código é organizado

```
dados/          as decisões das consultas, em JSONL
docs/           um texto linha a linha para cada parte do jogo
ferramentas/    programas em Python que geram vozes, músicas, sons e gravuras
jogo/           o projeto do Godot
transformacao/  o projeto dbt
```

Dentro do projeto do Godot:

| Pasta | O que guarda |
|---|---|
| `regras/` | As contas e as consequências. Não sabe que existe uma tela, e por isso é fácil de testar. |
| `vila/` | O mundo em 3D: moradores, bichos, casas, céu e festas |
| `telas/` | A consulta e os jogos de mesa |
| `textos/` | As falas, em JSON. Dá para mudar a história sem mexer no código. |
| `idiomas/` | A tradução para o inglês, ainda parcial |
| `menu/`, `abertura/`, `varal/` | Os menus, a cena de abertura e o painel de folhetos no alto da tela |
| `toque/`, `controle/` | Os comandos do celular e do controle de videogame |
| `rede/` | O modo de jogar junto |
| `registro/` | A gravação de cada decisão |
| `som/` | As falas gravadas, as músicas e os efeitos |
| `testes/` | Os testes que jogam sozinhos |

Em números, na versão 0.23: cerca de 40 mil linhas de GDScript no jogo, 14 mil nos testes e 7.610 falas gravadas.

As músicas, os efeitos e as gravuras saem de contas feitas pelos programas em `ferramentas/`. As falas são sintéticas.

## Testes

Os testes rodam sem abrir janela, na pasta do `project.godot`. Troque `godot` pelo caminho do seu executável, se ele não estiver no PATH.

```bash
# As regras: contas, consequências e textos
godot --headless --path . --script res://testes/testar.gd

# Uma partida de verdade: anda, atende, compra e conversa
godot --headless --path . --fixed-fps 60 --script res://testes/jogar.gd
```

O teste passou quando a saída diz `Falhas: 0` e não mostra nenhum `SCRIPT ERROR`. O `--fixed-fps 60` faz cada quadro valer o mesmo tempo, para o resultado não depender da velocidade do computador. Cada parte do jogo tem o seu arquivo em `testes/`, como `jogar_capoeira.gd` e `jogar_incendio.gd`.

## Documentação linha a linha

A pasta [`docs/`](docs) explica o código para quem está aprendendo, com a matemática feita do zero. Boas portas de entrada:

| Se você quer entender... | Leia |
|---|---|
| A consulta e o teorema de Bayes | [Passo 1: a primeira consulta](docs/passo-1-consulta.md) |
| O mundo em 3D | [Passo 2: andar pela vila](docs/passo-2-vila.md) |
| A história e os finais (conta partes do enredo) | [Passo 9: a história](docs/passo-9-a-historia.md) |
| As vozes | [Passo 10: as vozes](docs/passo-10-as-vozes.md) |
| As músicas feitas por cálculo | [Passo 13: a trilha](docs/passo-13-a-trilha.md) |
| Como uma escolha volta dias depois | [Passo 22: o efeito borboleta](docs/passo-22-o-efeito-borboleta.md) |
| A rede entre aparelhos | [Passo 23: jogar junto](docs/passo-23-jogar-junto.md) |
| As eleições | [Eleições, coronéis e o complô](docs/passo-25-eleicoes-e-coroneis.md) |
| Os dois protagonistas | [Passo 28: dois protagonistas](docs/passo-28-dois-protagonistas.md) |
| O desempenho no celular | [O jogo liso no celular](docs/desempenho.md) |

## Como foi feito

As ideias, as decisões e os testes no celular são de [Marton](https://github.com/Martonidaz). O código, os textos e os sons foram produzidos com o [Claude Code](https://claude.com/claude-code), uma ferramenta de programação com inteligência artificial, a partir dos pedidos dele. O histórico de commits e de pull requests mostra cada etapa.

## Limites conhecidos

- O jogo está em desenvolvimento. A versão atual é a 0.23.
- No celular, foi testado até agora em um único aparelho, e ainda não há medida de quadros por segundo.
- A tradução para o inglês está incompleta. O que falta aparece em português.
- O modo de jogar junto só funciona dentro da mesma rede Wi-Fi.

## Créditos e licença

- Motor: [Godot](https://godotengine.org), licença MIT.
- Vozes: [Kokoro](https://github.com/hexgrad/kokoro), licença Apache 2.0.
- Letra dos cartazes: Alfa Slab One, [licença OFL](jogo/jogo-do-médico/varal/alfa_slab_one_licenca.txt).

Copyright © 2026 Daniel Marton Barbosa. Você pode usar, estudar e modificar O Doutor, desde que mantenha o crédito:

- **Código:** [AGPL-3.0 ou posterior](LICENSE). Quem distribuir uma versão modificada, ou a oferecer pela rede, publica o código dela sob a mesma licença.
- **História, textos, desenhos, músicas e vozes:** [CC BY-NC-SA 4.0](LICENSE-ARTE). Pode adaptar e compartilhar com crédito, sob a mesma licença e sem uso comercial.

O crédito a manter está no [NOTICE](NOTICE). Para uso comercial da arte ou da história, peça antes.

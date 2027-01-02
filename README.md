# O Doutor

![A capa do jogo: um homem de maleta e um bode andam por uma vila do sertão, desenhados como xilogravura de cordel](docs/imagens/capa.jpg)

Sertão, 1878, no meio de uma grande seca. Bento carregava a mala de um médico da capital. O médico morreu na estrada, e a vila de Olho d'Água recebeu Bento como se ele fosse o doutor. Ele não desmentiu.

**O Doutor** é um jogo em 3D, em português, sobre o que esse homem faz com a mentira. O mesmo projeto roda no computador e no celular Android. Foi feito no [Godot](https://godotengine.org) 4.8, com visual inspirado na literatura de cordel.

> Esta é uma obra de ficção. As doenças, as chances e os remédios do jogo têm números inventados e não servem como informação médica.

## O jogo

| | |
|---|---|
| ![A rua da vila de manhã, com moradores conversando e a capela ao fundo](docs/imagens/vila.jpg) | ![Uma consulta: a filha, o vaqueiro doente, o doutor, o caderno com a chance de cada doença e as perguntas possíveis](docs/imagens/consulta.jpg) |
| **A vila** tem moradores com casa, trabalho e opinião sobre você. | **A consulta** mostra a chance de cada doença, que muda a cada pergunta. |
| ![Forró à noite, com fogueira, bandeirinhas e pares dançando](docs/imagens/forro.jpg) | ![O doutor dentro de uma casa em chamas, com o ar em 90%](docs/imagens/incendio.jpg) |
| **O forró** tem letra na tela, fogueira e par para dançar. | **O incêndio** pode ter gente dentro, e o ar acaba. |

- **Medicina e mentira.** Em cada consulta você trata, admite que não sabe ou vende um tônico que não cura nada. Cada caminho mexe com o dinheiro, a fama e a honra.
- **Dois protagonistas.** Bento e a irmã, Teresa. Você escolhe com quem começa, dá nome aos dois e troca quando quiser. Sem a maleta na mão, a consulta fica mais limitada.
- **Ou o seu personagem.** Crie outra pessoa: sexo, pele, altura, corpo, rosto, cabelo e de onde ela vem. A vila de 1878 repara. Alguns recusam atendimento ou fazem piada, e a sua resposta muda a fama, a amizade e até a cabeça deles.
- **Caminhos de vida.** Doutor, comerciante, coronel, cangaceiro, bandido, santo ou vendedor de veneno. Também dá para namorar e casar, se você quiser.
- **Crime e briga.** A polícia diz de que acusa você, e um soldado pode aceitar suborno ou não. Dá para brigar com os moradores, enfrentar bichos do mato e quebrar coisas.
- **Um relógio que anda.** Um minuto seu é uma hora na vila, e o dia vira mesmo para quem não dorme.
- **História.** São 33 cenas, de 1878 a 1885, e nove finais. Nenhuma partida mostra todas.
- **Efeito borboleta.** 58 regras ligam o que você fez a algo que acontece dias depois, em outro lugar.
- **Política.** Há eleição a cada quatorze dias, com quatro coronéis e um bode candidato.
- **Cultura.** Forró, capoeira, festa junina e 15 seres das lendas.
- **Vida no sertão.** 23 missões, roça, pesca, gado, comércio, escambo, jogos de mesa e viagens até Fortaleza.
- **Jogar junto.** Até quatro aparelhos no mesmo Wi-Fi, celular ou computador, na mesma vila. Os doentes e a história continuam sendo de cada um.
- **Três partidas guardadas**, legendas e opções de visão.

## Como rodar

### No computador

1. Instale o [Godot 4.8](https://godotengine.org/download), na versão padrão. Não precisa da versão .NET.
2. Clone este repositório. São algumas centenas de megabytes, quase tudo voz gravada.
3. No Godot, escolha **Importar** e aponte para o `project.godot`, dentro da pasta `jogo/`.
4. Espere a primeira importação terminar e aperte **F5**.

No computador, ande com W A S D e use E para falar e agir. A [lista completa de controles](docs/GUIA.md#controles) inclui controle de videogame e toque.

### No Android

Copie o arquivo `.apk` para o aparelho, abra e permita a instalação quando o Android pedir. Para gerar o seu próprio `.apk`, siga [O jogo no celular](docs/celular.md).

### No navegador

Abra [martonidaz.github.io/O-Doutor](https://martonidaz.github.io/O-Doutor/), no computador ou no Edge do Xbox. Como ela é montada está em [O jogo no navegador](docs/navegador.md).

## O que há por trás

- **Teorema de Bayes.** Um sinal muda a chance de cada doença. Quem diz que tem calafrio passa de 25% para 61% de
  chance de maleita, o nome antigo da malária. [Veja a conta](docs/GUIA.md#a-matemática-por-trás).
- **Um pipeline de dados.** Cada decisão vira uma linha, que o dbt e o DuckDB levam do bronze ao gold, com testes.
  [Veja as camadas](docs/GUIA.md#os-dados-da-consulta-à-tabela).
- **Testes que jogam sozinhos.** Eles andam, atendem, compram e conversam, sem abrir janela.
  [Veja como rodar](docs/GUIA.md#testes).

Há também uma versão para o motor Unreal em construção, em [unreal/](unreal/LEIA.md). Ela já abre e dá para jogar, mas ainda não tem tudo o que a do Godot tem.

O [guia](docs/GUIA.md) reúne os detalhes e indica por onde começar a ler o código.

## Limites conhecidos

- O jogo está em desenvolvimento. A versão atual é a 0.24.
- No celular, foi testado até agora em um único aparelho, e ainda não há medida de quadros por segundo.
- No modo inglês, os textos estão traduzidos, mas as vozes continuam em português. A tradução ainda não foi revisada por um falante nativo.
- Jogar junto pela internet depende de publicar o servidor da pasta `servidor/`. No mesmo Wi-Fi, já funciona.

## Créditos e licença

- Motor: [Godot](https://godotengine.org), licença MIT.
- Vozes: [Kokoro](https://github.com/hexgrad/kokoro), licença Apache 2.0.
- Letra dos cartazes: Alfa Slab One, [licença OFL](jogo/jogo-do-médico/varal/alfa_slab_one_licenca.txt).

Copyright © 2026 Daniel Marton Barbosa. Você pode usar, estudar e modificar O Doutor, desde que mantenha o crédito:

- **Código:** [AGPL-3.0 ou posterior](LICENSE). Quem distribuir uma versão modificada, ou a oferecer pela rede, publica o código dela sob a mesma licença.
- **História, textos, desenhos, músicas e vozes:** [CC BY-NC-SA 4.0](LICENSE-ARTE). Pode adaptar e compartilhar com crédito, sob a mesma licença e sem uso comercial.

O crédito a manter está no [NOTICE](NOTICE). Para uso comercial da arte ou da história, peça antes.

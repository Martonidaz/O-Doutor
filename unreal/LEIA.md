# O Doutor no Unreal

Esta pasta tem a versão do jogo feita para o motor Unreal. A versão do Godot, em `jogo/`, continua sendo a principal. O que muda nas regras, nos rostos e nas serras vale para as duas; o que é só do Unreal está em `unreal/arte/`.

## Em que pé está

| Parte | Situação |
|---|---|
| Regras do jogo, consultas, conversas, portas, loja e bancada em C++ | Prontas e comparadas com o Godot: os mesmos botões dão os mesmos textos |
| A vila em 3D, as 109 pessoas, as falas gravadas | Exportadas do Godot e lidas pelo C++, com testes |
| O projeto do Unreal: vila, pessoas, câmera, céu, painéis | Compila no Unreal 5.8.4 e abre. Andar, esbarrar nas casas, consultar, conversar, usar a bancada e ver o dia virar foram testados lá dentro, por roteiro |
| Casas, igreja, poço e árvores refeitos só para o Unreal (`unreal/arte/`), e corpos e rostos com mais detalhe | Prontos e fotografados |
| Cada pessoa com andar, repouso e cacoete próprios | Prontos no C++ e testados; dentro do Unreal, só foram vistos parados e em fotos |
| A cara e a voz do doente | Prontas nos dois motores ([passo 33](../docs/passo-33-gente-sem-copia.md)). O corpo é refeito na hora, com a conta do Godot. Foi fotografado na consulta; na rua, só foi conferido pelos testes, e a voz ninguém ouviu |
| Chuva, seca e verde | A chuva cai em riscos, molha o chão e junta poças que refletem o céu. Na seca a folha cai, o açude encolhe e o vento levanta poeira. Raio primeiro, trovão depois |
| Música e som de fundo | As mesmas músicas do Godot, trocadas sem corte conforme a hora, o tempo e o lugar. Abaixam quando alguém fala. **Ninguém ouviu ainda**: aqui não há placa de som |
| Bichos e gente que anda | Dez espécies esculpidas só para o Unreal (`arte/bichos.gd`): vira-lata, gato, galinha, calango, cabra, bode, jumento, caititu, asa-branca e urubu. Nove pessoas passeiam de dia e três de noite. Dá para fazer carinho; quem não quer só se afasta, porque a mordida vem com as lutas |
| As vozes dentro do Unreal | Tocam sem erro, mas ninguém as ouviu ainda: a máquina do teste não tem som |
| Velocidade | Não medida: a máquina do teste não tem placa de vídeo |
| Brigas, cavalo, folclore, política, namoro e o resto da lista no fim | Ainda não vieram |

![A rua de manhã, no Unreal](../docs/imagens/unreal/manha.jpg)

![A vila em quatro horas do dia, com nuvens, sol e estrelas](../docs/imagens/unreal/ceu.jpg)

![A mesma vila com chuva, na seca, no verde e numa noite de chuva](../docs/imagens/unreal/tempo.jpg)

![Cabras na rua de trás, gato e cachorro na principal, a asa-branca no açude e o jumento na feira](../docs/imagens/unreal/bichos.jpg)

![Uma serra de granito depois da cerca](../docs/imagens/unreal/serra.jpg)

![O pôr do sol, no Unreal](../docs/imagens/unreal/poente.jpg)

![Uma consulta, no Unreal](../docs/imagens/unreal/consulta.jpg)

![O mesmo paciente com seis doenças, no Unreal](../docs/imagens/unreal/doencas.jpg)

## Como abrir

Você precisa do Unreal 5.8, do Visual Studio 2026 com a parte de jogos em C++, do Godot 4.8 no PATH e de uns 100 GB livres. A Epic recomenda 32 GB de memória e uma placa de vídeo de 8 GB. Um notebook com placa de 2 GB talvez rode o jogo pronto com tudo no mínimo, mas não é lugar para trabalhar no editor.

1. Exporte a vila do Godot: `unreal/exportar.sh` (no Windows, pelo Git Bash). Ela vai para `unreal/ODoutor/Content/Dados`, que não fica no GitHub porque se refaz em segundos.
2. Clique com o botão direito em `unreal/ODoutor/ODoutor.uproject` e escolha "Generate Visual Studio project files".
3. Abra o `.uproject`. Na primeira vez ele pergunta se pode compilar: responda que sim.
4. O editor roda sozinho `Content/Python/init_unreal.py`, que faz os materiais em `Content/Tintas`. Se esse arquivo mudou desde a última vez, apague a pasta `Tintas` antes: ele só faz o que falta.
5. Aperte Play. A vila nasce do C++, por isso o mapa aparece vazio antes disso.

Teclas: W A S D anda, Shift corre, o mouse gira a câmera (Q e R também), E age, N dorme quando não há mais doente, 1 a 9 apertam os botões, e Esc ou Tab vai embora. Com `-novo` na linha de comando, a partida guardada é ignorada.

### Gerar o jogo pronto

No editor, menu Platforms, Windows, Package Project. O resultado roda em computador sem o Unreal. No Linux isto já foi feito e testado: a pasta tem 976 MB, e 366 MB são as falas, os textos e as formas da vila. Antes de passar o jogo pronto a outras pessoas, leia a parte das licenças, no fim.

O que é carregado pelo nome, em C++, o empacotador não vê. Por isso as tintas estão em `DefaultGame.ini`, e o que vem do próprio motor é pedido no construtor de `AVila`. Sem isso, o jogo funciona no editor e sai com sombras pretas no pacote.

### Jogar por roteiro

Com `-roteiro=arquivo.txt`, o jogo segue ordens e tira fotos sozinho. Serve para conferir a imagem sem ninguém no teclado:

```
ir 3 6 -40        vai para x = 3 e z = 6, virado para -40 graus (medidas do Godot)
esperar 2         espera 2 segundos
tempo chuva       muda o tempo: chuva, verde, seca ou estio
foto manha        grava manha.png na pasta do roteiro
hora 17.6         muda a hora da vila
agir              a tecla E
apertar 1         o primeiro botão do painel
doenca gota       o paciente da vez mostra essa doença
sair              fecha o jogo
```

Sem placa de vídeo, acrescente `-RenderOffscreen -AllowCPUDevices`: o processador desenha no lugar dela, devagar.

## Como as partes se ligam

```
jogo/ (GDScript) ──ferramentas/gd_para_cpp.py──> Source/Regras   C++ comum, sem nada do Unreal
jogo/ (cenas 3D) ──unreal/exportar.sh──────────> Content/Dados   formas, cores, frases e gravações
                                                     │
                      Source/ODoutor  <──────────────┘           a parte que mostra, toca e lê o teclado
```

`Source/ODoutor` só conhece dois arquivos das regras: `Motor/Jogo.h` (perguntas como "o que está escrito na tela agora?") e `Motor/Mundo.h` (a vila em 3D). Por isso dá para jogar 60 dias inteiros num teste, sem motor nenhum: o teste usa a mesma porta que o Unreal.

**Nunca edite à mão** um arquivo que comece com o aviso de que foi gerado. Mude o GDScript e rode:

```
python3 ferramentas/gd_para_cpp.py     # escreve o C++ de novo
unreal/exportar.sh                     # se mudou cena, frase ou gravação
unreal/testes/conferir.sh              # compara os dois motores
```

Isto vale quando muda algo em `regras/`, `telas/consulta.gd`, `telas/painel.gd`, `vila/prosa.gd`, `vila/caderno.gd`, `vila/vila.gd`, `vila/moradas.gd`, `vila/malha.gd`, `vila/corpo.gd`, `vila/rosto.gd` ou `vila/jeitos.gd`.

## Seis trechos, linha a linha

### 1. De um ponto do Godot para um do Unreal (`Motor/Mundo.cpp`)

Os dois motores discordam sobre os eixos. No Godot, y aponta para cima e a frente é −z, em metros. No Unreal, z aponta para cima e a frente é x, em centímetros.

```cpp
unreal[0] = -godot[2] * vezes;
unreal[1] =  godot[0] * vezes;
unreal[2] =  godot[1] * vezes;
```

- Linha 1: a frente do Unreal (x, posição 0) é a frente do Godot, que é z com o sinal trocado (posição 2). `vezes` é 100, porque 1 metro tem 100 centímetros.
- Linha 2: a direita do Unreal (y) é a direita do Godot (x).
- Linha 3: o alto do Unreal (z) é o alto do Godot (y).

Exemplo: o ponto (2, 3, −5) do Godot, 5 metros à frente, 2 à direita e 3 acima, vira (500, 200, 300). O teste `jogar.cpp` confere essa conta.

### 2. Saber se uma peça está torta (`Motor/Mundo.cpp`)

O Unreal guarda de cada peça o lugar, o giro e o tamanho. Com isso um quadrado vira retângulo, mas nunca losango. Umas cem peças da vila são losangos, e é preciso achá-las:

```cpp
return std::abs(p[0] * q[0] + p[1] * q[1] + p[2] * q[2]) > 0.02 * tamanho(p) * tamanho(q);
```

- `p` e `q` são dois eixos da peça: duas setas, com três números cada uma.
- `p[0] * q[0] + p[1] * q[1] + p[2] * q[2]` é o **produto escalar**. Ele vale o tamanho de `p`, vezes o tamanho de `q`, vezes o cosseno do ângulo entre as duas.
- O cosseno de 90 graus é 0. Logo, setas em ângulo reto dão soma zero, e quanto mais longe de zero, mais torta é a peça.
- `std::abs` tira o sinal: interessa quanto entortou, e não para que lado.
- Dividir pelos dois tamanhos deixaria só o cosseno. Passá-los multiplicando para o outro lado dá no mesmo e evita dividir por zero.
- `0.02` é o cosseno de 88,9 graus: aceita-se um erro de pouco mais de 1 grau, que não se vê.

### 3. Um instante de jogo (`ODoutor/Comando.cpp`)

O Unreal chama `PlayerTick` a cada quadro desenhado.

```cpp
const FVector Aqui = Doutor->GetActorLocation();
doutor::Jogo::passar(Segundos, Aqui.Y / 100.0, -Aqui.X / 100.0);
if (doutor::Jogo::tirar_destino(X, Y, Z, Giro))
{
	Doutor->IrPara(FVector(-Z, X, Y) * 100.0, Giro);
}
```

- Linha 1: pergunta ao Unreal onde o doutor está.
- Linha 2: conta às regras quanto tempo passou e onde ele está. É a conta do trecho 1 ao contrário: o x do Godot é o y do Unreal, e o z do Godot é o x do Unreal com o sinal trocado. Dividir por 100 volta a metros. `Segundos` muda de quadro para quadro, e usá-lo faz o jogo andar igual em computador lento e rápido.
- Linha 3: pergunta se as regras querem o doutor noutro lugar, por exemplo ao entrar numa casa. Só responde "sim" uma vez.
- Linha 5: se sim, muda o doutor de lugar, agora com a conta do trecho 1 no sentido normal.

### 4. O relógio da vila (`aldeia/aldeia.gd`)

Um minuto de verdade é uma hora na vila.

```gdscript
Partida.relogio = minf(hora_de_agora() + segundos * Tempo.HORAS_POR_SEGUNDO, Tempo.AMANHECE)
if Partida.relogio >= Tempo.AMANHECE:
	virar_a_noite()
```

- `segundos` é quanto tempo passou desde o quadro anterior: perto de 0,016 quando o jogo desenha 60 quadros por segundo.
- `HORAS_POR_SEGUNDO` vale 1/60. Multiplicar segundos por horas-por-segundo dá horas: a unidade "segundo" se cancela, como numa fração. Em 60 segundos, 60 × 1/60 = 1 hora.
- Somar à hora de agora faz o relógio andar. 60 quadros de 0,016 s ou 30 quadros de 0,033 s somam o mesmo segundo, e por isso a hora não depende da velocidade do computador.
- `minf` fica com o menor dos dois números. `AMANHECE` é 29,5: depois da meia-noite a conta segue (24, 25...), porque ainda é a noite do mesmo dia, e 29,5 é cinco e meia da manhã. O relógio nunca passa disso.
- Ao chegar lá, o dia vira, mesmo com o doutor acordado no meio da rua.

### 5. Esculpir um bicho (`arte/bichos.gd`)

O corpo da cabra é um tubo que engorda e afina. Dão-se nove seções, do rabo ao peito, e uma curva liga umas às outras. Cada anel do tubo sai daqui:

```gdscript
for j in lados + 1:
	var a := TAU * j / lados
	anel.append(meios[i] + lado * sin(a) * raios[i].x + cima * cos(a) * raios[i].y)
```

- Linha 1: dá a volta no tubo em `lados` passos. O `+ 1` repete o primeiro ponto no fim, para o anel fechar.
- Linha 2: `TAU` é uma volta inteira em radianos, perto de 6,283. Com 24 lados, o passo 6 é um quarto de volta.
- Linha 3: `meios[i]` é o meio do tubo ali. `sin` e `cos` dizem quanto andar para o lado e para cima: no passo 0, sin = 0 e cos = 1, só para cima; no passo 6, sin = 1 e cos = 0, só para o lado. Como os dois raios são diferentes, o anel é uma **elipse**, e não um círculo. Uma cabra é mais alta do que larga, e por isso o raio de cima é maior.

A pata gira com `sin(fase) * 0.6`. `fase` cresce com os metros andados, e não com o tempo: bicho parado não mexe a pata, e bicho correndo mexe mais depressa. As patas em diagonal giram juntas e as outras duas com o sinal trocado, como num trote.

### 6. Os pingos na poça (`OLHO`, em `Content/Python/init_unreal.py`)

Nenhum pingo é uma peça. A placa de vídeo faz a conta em cada ponto do chão, e o anel aparece onde ela manda:

```hlsl
float3 quadra = floor(float3(P.xy / 38, 0));
float sorte = acaso.dado(quadra + 5);
float idade = frac(Tempo * 1.4 + sorte);
float anel = smoothstep(1.6, 0, abs(length(P.xy - pingo) - idade * 13)) * (1 - idade);
```

- Linha 1: `P` é onde está este ponto, em centímetros. Dividir por 38 e cortar a parte quebrada (`floor`) separa o chão em quadrados de 38 cm. Todos os pontos de um quadrado recebem o mesmo número.
- Linha 2: um sorteio que dá sempre o mesmo resultado para o mesmo quadrado, entre 0 e 1.
- Linha 3: `frac` fica só com a parte quebrada: 2,7 vira 0,7. Com o tempo crescendo, `idade` vai de 0 a 1 e volta a 0, 1,4 vez por segundo. Somar `sorte` faz cada quadrado começar num instante diferente; sem isso, todos pingariam juntos.
- Linha 4: `length(P.xy - pingo)` é a distância até o pingo, pelo teorema de Pitágoras. O anel tem raio `idade * 13`: cresce de 0 a 13 cm. `abs(distância - raio)` mede quão perto do anel este ponto está. Zero é em cima dele, e a 1,6 cm ele já não aparece. Multiplicar por `1 - idade` apaga o anel enquanto ele cresce.

A poça reflete mais quando se olha rente ao chão, como no mundo de verdade. Isso é `pow(raso, 4)`: com `raso` em 1 dá 1, e com 0,5 dá 0,06.

## Como se confere que é o mesmo jogo

`unreal/testes/conferir.sh` leva uns três minutos e não precisa do Unreal:

1. O C++ guardado é o que sai do GDScript de agora?
2. Compila com `clang++` (ou, com `CXX=g++`, no outro compilador).
3. Roda em C++ cinco arquivos de teste do próprio jogo.
4. Joga a mesma partida nos dois motores, com os mesmos sorteios e os mesmos botões, e compara os textos letra por letra.
5. Faz 17 corpos, sãos e doentes, nos dois motores e compara ponto por ponto.
6. Joga uns 60 dias ao acaso pela porta que o Unreal usa, e confere a vila em 3D: triângulos de costas, peças tortas, juntas fora do lugar.

O que isto **não** confere é a imagem, o som e o teclado dentro do Unreal. A imagem se confere com um roteiro. O brilho do sol e da sombra (`SOL_DO_GODOT` e `SOMBRA_DO_GODOT`, em `ODoutor/Vila.cpp`) foi acertado medindo a cor das mesmas paredes nos dois motores; elas ficam a uns 15% uma da outra.

## O plano até a versão completa

Cada etapa acaba com o jogo abrindo e jogável.

1. **Compilar e abrir.** Feito, menos ouvir as vozes e medir quadros por segundo, que pedem um computador com som e placa de vídeo.
2. **A rua viva.** Gente que anda e bichos já estão. Chuva, seca e música também. Faltam carroça e objetos que se empurram.
3. **Por dentro das casas.** Consultório, casa do doutor e as 66 portas em 3D. Hoje a visita acontece só no painel.
4. **As histórias.** Brigas, folclore, política, caminhos de vida, namoro e a propriedade.
5. **Mais longe.** Cavalo, sertão, as outras cidades, mapa e mapa pequeno no canto.
6. **O acabamento.** Os dois irmãos, menu, controle, inglês, letras grandes, jogar junto e pela internet, instalador.

Diferenças já conhecidas na parte pronta: os dois irmãos existem nas regras, mas a troca (tecla T) e a escolha no começo ainda não; a maleta vai sempre com o doutor; o parente que acompanha o doente não aparece; não há mapa nem letras sobre as pessoas; as falas saem sempre no masculino; o relevo fino das texturas ficou de fora; e pilares redondos viraram cápsulas na hora de esbarrar.

## Licenças

O código deste repositório é AGPL-3.0, e a arte é CC BY-NC-SA. O contrato do Unreal não aceita que o motor seja distribuído junto com código sob licenças como a AGPL. Quem é dono de todo o código pode dar uma exceção a si mesmo, por escrito, antes de distribuir um jogo pronto. **Isto é uma decisão do dono do projeto, e nada foi mudado.** Para estudar e testar no próprio computador, não há o que resolver. A Epic cobra 5% só do que passar de 1 milhão de dólares por produto.

`Private/Externo/stb_vorbis.inl` lê arquivos `.ogg`. É de Sean Barrett, em domínio público ou MIT, e está sem mudanças.

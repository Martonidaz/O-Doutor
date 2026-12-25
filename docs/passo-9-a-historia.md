# Passo 9: a história, o tiroteio e os milagres, linha a linha

O jogo agora tem 29 cenas, de 1878 a 1885, e nove finais. Você não vê todas em uma partida: algumas dependem do que escolheu.
**Este texto conta partes da história.** Para jogar sem saber, pule a tabela abaixo.

## As cenas, na ordem

| Dia | Cena | O que está em jogo |
|---:|---|---|
| 2 | O defunto que espirrou | Verdade ou fama fácil |
| 3 | O bode do coronel | Quem bebe a água da vila |
| 4 | A moça no telhado | Liberdade, e o que os outros vão dizer |
| 5 | A cozinha da venda | Dizer ou não o próprio nome a Cravina |
| 6 | Gente que a seca tange | Recursos poucos para muita gente |
| 7 | Os meninos da olaria | Confiança, roubo e abandono |
| 8 | O homem que sabe | Curar quem pode denunciar você |
| 9 | A bexiga | Isolar ou esconder a doença |
| 10 | O mapa da água | Assinar ou não uma mentira do coronel |
| 11 | O bando de Capitão Sereno | Curar quem mata |
| 12 | Um homem para a forca | O coronel quer escolher quem você cura |
| 13 | Uma dose | Um menino ou um homem rico |
| 13 | A manhã seguinte | Quem viveu pergunta por quê |
| 14 | A mala | A lembrança do doutor Anselmo |
| 15 | Choveu | 1880, se você salvou o rico |
| 15 | Choveu | 1880, se você salvou Ismael |
| 16 | A porta fechada de Dona Iria | Violência dentro de casa |
| 17 | Uma música só | Só se Cravina sabe o seu nome |
| 17 | Noite de São João | Forró e tiroteio |
| 18 | A irmã | Clara pergunta como o irmão morreu |
| 19 | O voto e o cabresto | Política e medo |
| 20 | O Santo Doutor | 1885: rezam para você em vez de tomar remédio |
| 20 | O telhado de novo | Só se Cravina sabe o seu nome |
| 21 | Quem você salvou | A escolha da dose volta, se você salvou o rico |
| 21 | Quem você salvou | A escolha da dose volta, se você salvou Ismael |
| 22 | A mesma febre | A última dose, no caminho do rico |
| 22 | A mesma febre | A última dose, no caminho de Ismael |
| 22 | A última consulta | Dizer ou não quem você é |
| 22 | A primeira pergunta | O que Inácia aprendeu com você |

O dia é o mínimo. Sai uma cena por dia, sempre na ordem. A exceção é a cena que emenda em outra, na mesma noite. A morte de Anselmo continua sem resposta, como você decidiu.

## De onde vêm as ideias

O jogo presta homenagem a livros, sem copiar trechos nem personagens:

- **Jorge Amado:** meninos que vivem juntos e sem casa, uma moça no telhado, retirantes na estrada.
- **Euclides da Cunha:** a frase de *Os Sertões* na abertura de um capítulo. O livro é de 1902 e já está em domínio público.
- **Monster:** salvar alguém e depois descobrir em quem essa pessoa se transformou.

**História de verdade:** a Grande Seca foi de 1877 a 1880 e matou cerca de 500 mil pessoas, com a varíola, chamada de bexiga, no meio. Fonte: [Senado Federal](https://www12.senado.leg.br/noticias/especiais/arquivo-s/500-mil-mortes-doenca-fome-desvio-de-verbas-e-pedido-de-cpi-o-retrato-da-grande-seca-do-imperio).

**Liberdades com a época:** o chapéu enfeitado de cangaceiro é do século XX. O cordel impresso se espalhou no fim do século XIX, então antes de 1885 os versos do jogo aparecem copiados à mão.

## A matemática, do zero

### Um milagre em cada doze

Quando o remédio estava errado, ou nem era remédio, a pessoa ainda pode sarar sozinha: 8 vezes em 100.

E a chance de ver **pelo menos um** milagre em dez casos perdidos? Não é 80%. O caminho é contar o contrário:

```
chance de um caso não ter milagre       = 1 − 0,08 = 0,92
chance de os dez não terem              = 0,92 × 0,92 × ... = 0,92 ^ 10 = 0,43
chance de pelo menos um                 = 1 − 0,43 = 0,57      57%
```

O jogo não diz que foi milagre. Você visita a pessoa e decide o que contar: foi o remédio, foi Deus ou ninguém sabe.

Aqui mora uma armadilha da estatística. Quem vende tônico em cem casos perdidos verá uns oito sararem, e esses oito vão jurar que o tônico funciona. Quem não sarou não volta para contar. O nome disso é **viés de sobrevivência**.

O médico também tem a sorte dele: quando cairia, levanta 12 vezes em 100.

### Nove finais: três vezes três

São duas perguntas. Dentro da casa: dar o remédio, fechar o frasco ou entregá-lo a Inácia. Na porta: dizer o nome, só cuidar ou falar como santo.
Cada resposta da primeira combina com cada resposta da segunda, então multiplica: `3 × 3 = 9`. O nome do final junta as duas, como "O MÉDICO, O HOMEM".

### O que Inácia herda: um sorteio com pesos

O jogo conta a sua vida inteira. Suponha 20 consultas: 12 em que você tratou, 5 em que admitiu não saber e 3 em que vendeu tônico.

```
total    = 12 + 5 + 3 = 20
tratar   = 12 ÷ 20 = 0,60      60%
admitir  =  5 ÷ 20 = 0,25      25%
tônico   =  3 ÷ 20 = 0,15      15%
```

Agora imagine uma régua de 0 a 1, pintada em três pedaços: de 0 a 0,60, de 0,60 a 0,85 e de 0,85 a 1.
O computador sorteia um ponto da régua. O pedaço maior recebe o ponto mais vezes, mas os menores também podem receber.
Por isso quem quase nunca vendeu tônico ainda pode ver Inácia estender a mão para a garrafa. Um exemplo ruim pesa pouco, mas pesa.

### A bala é uma reta

Cada tiro sai do cano, anda até 26 metros e erra um pouco para o lado, até 4,5 metros para cada lado no fim.
Na metade do caminho o erro também é metade: `4,5 × 13 ÷ 26 = 2,25 metros`. Longe dos atiradores, a bala espalha mais.

A reta para na primeira coisa que encontra. Por isso barril e parede protegem de verdade.

## `textos/historia.json`

Para mudar uma cena, você só precisa deste arquivo. Uma cena tem esta forma:

```json
{
  "id": "bode",
  "capitulo": "Capítulo 2",
  "titulo": "O bode do coronel",
  "quando": "rua",
  "dia": 3,
  "lugar": "praca",
  "hora": 15,
  "elenco": [{"id": "Honorio", "nome": "Coronel Honório", "como": "Honorio", "x": -1.4, "z": -0.3}],
  "passos": [{"quem": "Honorio", "fala": "Doutor! Graças a Deus.", "plano": "geral"}],
  "escolhas": [{"texto": "Dizer a verdade", "efeitos": {"honra": 4}, "marca": "bode_verdade", "recado": "O Barão melhorou.", "passos": []}]
}
```

| Campo | O que faz |
|---|---|
| `quando` | `rua` mostra um **!** e espera o **E**. `noite` começa quando você vai dormir. |
| `lugar` | `praca`, `entrada`, `estrada`, `acampamento`, `venda`, `olaria`, `porta` ou `dentro` (uma sala montada longe da vila). |
| `como` | Empresta a roupa de um morador, que some da rua enquanto a cena toca. |
| `plano` | Para quem a câmera olha: `geral`, `medico` ou o `id` de alguém. |
| `marca` | Um nome que o jogo guarda para sempre. |
| `se` | A fala, a pessoa, o objeto, a escolha ou a cena inteira só existe se você tem aquela marca. |
| `emenda` | Lista de cenas. Esta começa assim que uma delas acaba, sem esperar outro dia. |
| `ano` | Leva o jogo para esse ano. |
| `medico` | Onde Bento fica: `[x, z]`, ou `[x, z, altura]` no telhado. |
| `sem_medico` | Bento não aparece. |
| `alto`, `longe`, `fundo` | A altura, a distância e a profundidade do ponto que a câmera olha. |
| `giro` | Para que lado a pessoa olha, em graus. |
| `arma`, `armas` | O que a pessoa segura, e se todos levantam ou abaixam. |
| `gesto` | O que Bento faz com o corpo: `paleto`, `ajoelhar` ou `bracos`. |
| `entram`, `saem` | Quem chega ou vai embora andando naquela fala, e o ponto de onde vem ou para onde vai: `{"Honorio": [3.6, 2.0]}`. |
| `faz` | O gesto de quem não está falando: `festejou`, `chamou` ou `apanhou`. |
| `filme` | Um filme de `vila/filme.gd` antes da escolha (na cena) ou depois dela (na escolha). |
| `recados` | Notícias da manhã seguinte que dependem de uma marca. |
| `convencer` | A escolha pode falhar. Nesse caso vale o que está em `falha`. |
| `recado` | O que a vila conta na manhã seguinte. |

## `regras/historia.gd`

| Código | O que faz |
|---|---|
| `if partida.ultima_cena == partida.dia: return {}` | Já houve uma cena hoje. |
| `if not "cena_" + cena.id in partida.marcas` | A primeira que ainda não aconteceu. |
| `return cena if partida.dia >= int(cena.dia) else {}` | Se não chegou o dia dela, nenhuma passa na frente. |
| `emenda(cenas, marcas, acabou)` | A próxima cena, mas só se `acabou` está na lista `emenda` dela. |
| `humor(honra, fama)` | Vira uma marca como `vila_ri` ou `vila_pedra`, e as falas da porta mudam com ela. |
| `heranca(conta, sorte)` | O sorteio com pesos de Inácia. `sorte` é o ponto da régua, de 0 a 1. |
| `partes.filter(vale)` | Tira da lista o que depende de uma marca que você não tem. |

## `vila/cena.gd`

| Código | O que faz |
|---|---|
| `montar()` | Põe o elenco e os objetos no lugar. |
| `await falas(cena.passos)` | Mostra uma fala por vez. O `await` espera a voz acabar, ou o seu toque, antes da próxima. Veja o [passo 21](passo-21-as-cenas-fluidas.md). |
| `filmar(passo, tempo)` | Põe a câmera na frente de quem fala. `looking_at` calcula o giro para ela mirar no rosto. |
| `v_offset = baixo` | A legenda ocupa a parte de baixo, então o assunto sobe na tela. |
| `esconder_a_rua(true)` | Para e esconde quem está na rua, para ninguém atravessar a cena. |
| `Partida.viver(cena, resultado)` | Aplica honra, fama e moedas, e guarda a marca. |

## `vila/cenario.gd`

Monta os objetos das cenas com blocos: sala, mesa, cadeira, papéis, mapa da água, mala, prateleira, lampião, mula, capela e potes.

| Código | O que faz |
|---|---|
| `por(tipo, lugar, ficha) -> bool` | Monta o objeto. Devolve `false` se não conhece esse nome, e aí `cena.gd` tenta os dele. |
| `sala(cor, ceu)` | Chão, três paredes, teto e janela. A quarta parede falta de propósito: é por ali que a câmera olha. |
| `risco.rotation.z = 0.7` | Inclina o traço vermelho do mapa. 0,7 radiano é cerca de 40 graus: `0,7 × 180 ÷ 3,14`. |

## `vila/tiroteio.gd`

Você não tem arma. Há três feridos: um soldado, um cangaceiro e Filó. Chegue perto e aperte **E**. O jogo não pergunta de que lado você está.

| Código | O que faz |
|---|---|
| `PhysicsRayQueryParameters3D.create(cano, fim, 3)` | Prepara a reta. O 3 escolhe em que camadas ela pode bater. |
| `intersect_ray(reta)` | Devolve a primeira coisa atingida e o ponto. |
| `apply_impulse(frente * 6.0, ...)` | A bala empurra barril e caixote. O pote quebra. |
| `alguem.falta -= delta` | O tempo de cada ferido, em segundos, em cima dele. |

## `regras/partida.gd`

| Código | O que faz |
|---|---|
| `dado.randf() < CHANCE_DE_MILAGRE` | Só para casos `errado` ou `doente`, na noite em que a notícia chega. |
| `mini(20 + 15 * nivel("medicina"), 90)` | A chance nas cenas que pedem medicina: 35% no nível 1, até 90%. |
| `clampi(vida + ..., 10, 100)` | Uma cena machuca, mas não derruba. |

## Os testes

Na pasta do jogo, sem abrir janela:

```
godot --headless --path . --script res://testes/testar.gd
godot --headless --path . --fixed-fps 60 --script res://testes/jogar.gd
godot --headless --path . --fixed-fps 60 --script res://testes/jogar_rua.gd
godot --headless --path . --fixed-fps 60 --script res://testes/jogar_historia.gd -- menino
godot --headless --path . --fixed-fps 60 --script res://testes/jogar_historia.gd -- ricaço
```

O primeiro confere as contas. Os outros jogam sozinhos. Os dois últimos vão do começo ao fim da história, um por cada lado da escolha da dose.

## Para experimentar

1. No papel: com 5 casos perdidos, qual a chance de pelo menos um milagre?
2. Em `historia.json`, mude uma fala do coronel e jogue a cena.
3. Dê a uma escolha a `marca` `"minha_marca"`. Numa cena depois, ponha uma fala com `"se": "minha_marca"`.

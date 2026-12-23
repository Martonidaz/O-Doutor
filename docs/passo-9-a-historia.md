# Passo 9: a história, o tiroteio e os milagres, linha a linha

O jogo agora tem 16 cenas, de 1878 a 1885, e três finais.
**Este texto conta partes da história.** Para jogar sem saber, pule a tabela abaixo.

## As cenas, na ordem

| Dia | Cena | O que está em jogo |
|---:|---|---|
| 2 | O defunto que espirrou | Verdade ou fama fácil |
| 3 | O bode do coronel | Quem bebe a água da vila |
| 4 | A moça no telhado | Liberdade, e o que os outros vão dizer |
| 5 | Gente que a seca tange | Recursos poucos para muita gente |
| 6 | Os meninos da olaria | Confiança, roubo e abandono |
| 7 | A bexiga | Isolar ou esconder a doença |
| 8 | O bando de Capitão Sereno | Curar quem mata |
| 9 | Um homem para a forca | O coronel quer escolher quem você cura |
| 10 | Uma dose | Um menino ou um homem rico |
| 11 | A mala | A lembrança do doutor Anselmo |
| 12 | Choveu | O tempo passa: 1880 |
| 13 | A porta fechada de Dona Iria | Violência dentro de casa |
| 14 | Noite de São João | Forró e tiroteio |
| 15 | O voto e o cabresto | Política e medo |
| 16 | Quem você salvou | 1885: a escolha da dose volta |
| 18 | A mesma febre | O final |

O dia é o mínimo. Sai uma cena por dia, sempre na ordem. A morte de Anselmo continua sem resposta, como você decidiu.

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
| `lugar` | `praca`, `entrada`, `estrada`, `acampamento`, `venda` ou `olaria`. |
| `como` | Empresta a roupa de um morador, que some da rua enquanto a cena toca. |
| `plano` | Para quem a câmera olha: `geral`, `medico` ou o `id` de alguém. |
| `marca` | Um nome que o jogo guarda para sempre. |
| `se` | A fala, a pessoa ou a escolha só existe se você tem aquela marca. |
| `convencer` | A escolha pode falhar. Nesse caso vale o que está em `falha`. |
| `recado` | O que a vila conta na manhã seguinte. |

## `regras/historia.gd`

| Código | O que faz |
|---|---|
| `if partida.ultima_cena == partida.dia: return {}` | Já houve uma cena hoje. |
| `if not "cena_" + cena.id in partida.marcas` | A primeira que ainda não aconteceu. |
| `return cena if partida.dia >= int(cena.dia) else {}` | Se não chegou o dia dela, nenhuma passa na frente. |
| `partes.filter(vale)` | Tira da lista o que depende de uma marca que você não tem. |

## `vila/cena.gd`

| Código | O que faz |
|---|---|
| `montar()` | Põe o elenco e os objetos no lugar. |
| `await falas(cena.passos)` | Mostra uma fala por vez. O `await` espera você seguir antes da próxima. |
| `filmar(passo, tempo)` | Põe a câmera na frente de quem fala. `looking_at` calcula o giro para ela mirar no rosto. |
| `v_offset = -0.15 * distância` | A legenda ocupa a parte de baixo, então o assunto sobe na tela. |
| `esconder_a_rua(true)` | Para e esconde quem está na rua, para ninguém atravessar a cena. |
| `Partida.viver(cena, resultado)` | Aplica honra, fama e moedas, e guarda a marca. |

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

# Passo 33: gente sem cópia, doença que se vê e serras de pedra

Três mudanças que valem no Godot e no Unreal:

1. Ninguém é igual a ninguém: rosto, corpo, marcas, andar, repouso, cacoete e briga são de cada um.
2. O doente muda de cara, de voz e de andar conforme a doença, antes, durante e depois da consulta.
3. Os morros de areia saíram. No lugar entraram serras de granito, como as do sertão de Pernambuco.

| Arquivo | O que faz |
|---|---|
| `textos/tracos.json` | o que já está decidido sobre cada pessoa com nome: cicatriz, repouso, cacoete, estilo de luta |
| `vila/tracos.gd` | sorteia o que não está escrito, sempre igual para a mesma pessoa |
| `vila/rosto.gd`, `vila/corpo.gd` | transformam os números em rosto e corpo |
| `regras/quadro.gd` | o que cada uma das 27 doenças faz no corpo |
| `regras/passada.gd` | a conta do andar |
| `vila/luta.gd` | 11 estilos de briga, cada um com guarda e cinco golpes |
| `vila/serras.gd` | as serras em volta da vila |
| `testes/testar_gente.gd` | confere que não há duas pessoas nem duas doenças iguais |

## 1. Como saber se duas pessoas são parecidas

Cada pessoa vira uma lista de números entre −1 e 1: testa 0,4, queixo −0,7, altura 0,1 e assim por diante. Comparar duas pessoas é medir a distância entre duas listas. O teste faz isto em `testes/testar_gente.gd`:

```gdscript
var soma := 0.0
for k in filas[i].size():
	var d := filas[i][k] - filas[j][k]
	soma += d * d
if soma < menor:
	menor = soma
```

- `soma` começa em zero: é onde a conta se acumula.
- `for k in ...` passa por cada número da lista: primeiro a testa, depois as maçãs do rosto, até o fim.
- `d` é a diferença entre as duas pessoas naquele traço. Testa 0,4 contra −0,1 dá 0,5.
- `soma += d * d` eleva ao quadrado e acumula. O quadrado faz duas coisas: some com o sinal (−0,5 e 0,5 valem o mesmo) e dá mais peso às diferenças grandes.
- `if soma < menor` guarda o par mais parecido encontrado até ali.

No fim tira-se a raiz quadrada. É o **teorema de Pitágoras**: num mapa, andar 3 para o lado e 4 para cima deixa você a √(3² + 4²) = 5 do começo. Aqui o mapa tem 53 direções em vez de 2, e a conta é a mesma.

**Por que o limite é 2,5?** Se dois números são sorteados por igual entre −1 e 1, a média do quadrado da diferença é 2/3. Com 53 traços, a distância esperada fica perto de √(53 × 2/3) ≈ 5,9. O par mais parecido entre as pessoas com nome está a 3,92, e com 400 passantes sorteados, a 3,67. O limite de 2,5 é escolha nossa: avisa se alguém, um dia, ficar parecido demais.

## 2. Um sorteio que sempre dá o mesmo resultado

```gdscript
var dado := RandomNumberGenerator.new()
dado.seed = hash("tracos %s" % semente)
t[campo] = snappedf(dado.randf_range(-1.0, 1.0), 0.001)
```

- Linha 1: cria um dado só para esta pessoa.
- Linha 2: `semente` é o nome dela. `hash` transforma o nome num número, e esse número decide toda a sequência do dado. Mesmo nome, mesma sequência, mesma cara, em qualquer computador.
- Linha 3: tira um número entre −1 e 1 e arredonda para três casas.

O que a história decidiu, como a cicatriz de um jagunço, está em `textos/tracos.json` e vale mais que o dado.

## 3. Como a doença aparece

![O mesmo homem, com resfriado, maleita, disenteria, pneumonia, gota, leptospirose, um corte no braço e são](imagens/doencas.jpg)

Da esquerda para a direita, o mesmo homem com resfriado, maleita, disenteria, pneumonia, gota, leptospirose, um corte e são.

Cada doença tem uma ficha em `regras/quadro.gd`. O resfriado, por exemplo, dá palidez 0,45, nariz vermelho 1, olheira 0,65, suor 0,6 e voz rouca. A disenteria afunda os olhos, seca o lábio e dobra o corpo para a frente. A gota incha e avermelha um pé e faz a pessoa mancar. A leptospirose, que no jogo se chama febre da enchente, amarela a pele e avermelha os olhos.

```gdscript
var forca := quanto * (0.7 + 0.15 * fase)
quadro[campo] = float(base[campo]) * forca * vezes(quem, campo)
```

- `quanto` é o que resta da doença: 1 para quem está doente agora, 0 para quem sarou.
- `fase` vai de 1 a 3. `0.7 + 0.15 * fase` dá 0,85 no começo, 1 no meio e 1,15 no fim: a doença avança.
- `base[campo]` é o número da ficha, como a palidez 0,45.
- `vezes(quem, campo)` é um número entre 0,75 e 1,25, sempre o mesmo para a mesma pessoa. Por isso dois resfriados não ficam iguais.

Exemplo: palidez do resfriado na segunda fase, numa pessoa com `vezes` de 1,2: 0,45 × 1 × 1,2 = 0,54.

Depois do remédio certo, `quanto` cai um pouco por dia: 1, 0,55, 0,3, 0,12 e some. Sem ele, sobe: 1, 1,1, 1,2, 1,3. Abaixo de 0,5 a pessoa deixa de andar curvada, e abaixo de 0,2 para de tossir.

A cara é uma **pista**, e não a resposta. Palidez aparece em várias doenças: o exame continua decidindo.

Doença nova precisa de uma ficha em `regras/quadro.gd`. O teste `testar_gente` falha se faltar, ou se duas fichas forem iguais.

## 4. O mesmo doente, no Unreal

![Seu Tonho no Unreal, com resfriado, disenteria, febre da enchente, gota, osso quebrado e barriga d'água](imagens/unreal/doencas.jpg)

O Unreal não tem uma foto pronta de cada doença: seriam 109 pessoas vezes 27 doenças vezes três fases, mais de oito mil corpos. Ele guarda só a ficha de cada pessoa e refaz o corpo na hora, com a mesma conta do Godot, traduzida para C++ por `ferramentas/gd_para_cpp.py`. É o começo de `adoecer`, em `Motor/Mundo.cpp`:

```cpp
if (quadro.is_empty() || !desembrulhar(sao.ficha, i, f)) {
	return sao;
}
Manequim m = sao;
f["quadro"] = quadro;
const Var formas = Corpo::fazer(f), juntas = Corpo::juntas(f);
```

- Linha 1: `quadro` é o que a doença faz no corpo, a ficha da parte 3. `desembrulhar` abre os traços da pessoa e os põe em `f`. O `||` quer dizer "ou": sem doença, ou sem ficha, não há o que refazer.
- Linha 2: nesse caso devolve o corpo são, sem mudar nada.
- Linha 4: `m` começa como cópia do corpo são. O são fica guardado, e é para ele que se volta quando a pessoa sara.
- Linha 5: junta a doença aos traços da pessoa.
- Linha 6: `Corpo::fazer` devolve as 11 partes novas (tronco, cabeça, mangas...) e `Corpo::juntas` diz onde cada uma se prende. Quem incha tem o ombro noutro lugar.

O andar e o jeito de parar vêm logo depois:

```cpp
m.passo["abre"] = m.passo.at("abre").f() * (1.0 - 0.35 * std::fmin(quadro.get("fraqueza", 0.0).f(), 1.0));
m.postura = std::fmin(sao.postura + quadro.get("curva", 0.0).f(), 0.55);
```

- Linha 1: `abre` é quanto a perna abre a cada passo. `fmin` fica com o menor dos dois números, e assim a fraqueza nunca passa de 1. Com fraqueza 0,6, a conta é 1 − 0,35 × 0,6 = 0,79: o passo encolhe 21%.
- Linha 2: soma a curva da doença à que a pessoa já tinha. O limite de 0,55 radiano, uns 32 graus, impede que um velho curvado e doente encoste o nariz no chão.

A voz rouca é uma conta sobre a onda do som, em `Motor/Jogo.cpp`:

```cpp
x = std::tanh(x * 4.5) * 0.42;
```

- `x` é a altura da onda naquele instante, entre −1 e 1.
- `x * 4.5` aumenta a onda. `tanh`, a tangente hiperbólica, cresce quase em linha reta perto do zero e vai achatando até parar em 1. Sai uma onda de topo achatado, e é esse topo que raspa no ouvido.
- `* 0.42` abaixa de novo, para o rouco não gritar.

**Como se sabe que os dois motores fazem o mesmo corpo?** `unreal/testes/espelho_corpo.gd` faz 17 corpos no Godot, sãos e doentes, e `espelho_corpo.cpp` faz os mesmos em C++ e compara ponto por ponto. Nos 615.429 pontos, a maior diferença foi menor que um milésimo de milímetro.

Trocar o corpo levou de 0,13 a 0,22 segundo na máquina do teste, que não tem placa de vídeo. Isso só acontece quando alguém adoece, piora, melhora ou é tratado.

## 5. As serras

O sertão de Pernambuco é quase plano, e dele sobem de repente morros de granito, os inselbergues. Não há duna. A altura de cada ponto sai desta conta, em `vila/serras.gd`:

```gdscript
var longe := Vector2(x / meia.x, z / meia.y).length() + ruido.get_noise_2d(x, z) * 0.5
var perfil := 1.0 - pow(maxf(longe, 0.0), ficha[3])
```

- Linha 1: `x / meia.x` e `z / meia.y` medem a distância até o meio da serra em "larguras de serra": 0 no centro, 1 na beira. O ruído soma ou tira um pouco, porque nenhuma serra é redonda.
- Linha 2: eleva essa distância a uma potência. Na metade do caminho (0,5), com potência 1,3 sobra 1 − 0,41 = 0,59 da altura: encosta mansa. Com potência 4 sobra 1 − 0,06 = 0,94: o topo fica largo e a beira cai quase a prumo, como um paredão.

No Unreal, `Serras.detalhe = 3` faz nove vezes mais quadrinhos e acrescenta fendas e manchas de enxurrada. No Godot fica 1, para o celular aguentar.

## 6. O céu e as roupas

![A mesma vila às 9 h, ao meio-dia, no fim da tarde e à meia-noite](imagens/unreal/ceu.jpg)

No Unreal o céu agora tem nuvens que andam, sol, lua e estrelas. Nada é foto: cada ponto sai de uma conta, em `Content/Python/init_unreal.py`. A das nuvens começa por uma soma de ruídos:

```hlsl
float total = 0, peso = 0.52;
for (int k = 0; k < 5; k++)
{
	total += liso(p) * peso;
	p = p * 2.03 + 11.7;
	peso *= 0.5;
}
```

- Linha 1: `total` guarda a soma. `peso` é a força da primeira camada.
- Linha 2: repete cinco vezes.
- Linha 4: `liso(p)` é um sorteio suave, entre 0 e 1, que dá sempre o mesmo número no mesmo lugar. A primeira camada faz os blocos grandes da nuvem.
- Linha 5: multiplicar o lugar por 2,03 aperta o desenho pela metade: a camada seguinte tem manchas duas vezes menores. Somar 11,7 evita que as camadas se alinhem.
- Linha 6: cada camada vale metade da anterior. Os pesos são 0,52, 0,26, 0,13, 0,065 e 0,0325, e a soma deles é 1,0075. É uma **progressão geométrica** de razão 1/2, e por isso o total nunca passa muito de 1.

Onde o total passa de um corte, há nuvem. Na seca o corte é alto, e quase nada passa; na chuva é baixo, e o céu fecha.

As roupas mudaram nos dois motores. O povo veste algodão cru e panos desbotados, em tons de anil, casca de pau e barro. Há mais pé descalço e chapéu de couro, e menos colete e chapéu-coco. O chapéu do cangaceiro perdeu as estrelas: os enfeites desse tipo são descritos no bando de Lampião, uns 50 anos depois da história do jogo.

**O pijama virou camisolão.** O pijama só virou roupa de dormir no Ocidente a partir de uns 1870 ([Wikipedia](https://en.wikipedia.org/wiki/Pajamas)), e em espanhol a palavra só aparece com esse sentido em 1896 ([dicionário histórico da RAE](https://www.rae.es/dhle/pijama)). Que no sertão se dormisse de camisolão é dedução minha, e não achei fonte que o diga. Mudaram o texto, a voz, o inglês e a roupa no corpo. Por dentro, o nome continua `pijama`, para as partidas guardadas abrirem.

## Dois erros que o teste de jogar junto achou

**A voz que não podia mudar.** A ficha de cada doença vem de uma tabela `const`, e uma tabela assim é só de leitura. O quadro do doente guardava a própria linha da tabela, e não uma cópia. Jogando sozinho, ninguém percebe. Na vila em comum, quem visita recebe as mudanças do dono e as escreve *no mesmo lugar*: aí o Godot recusava, e a voz do doente não mudava. A correção, em `regras/quadro.gd`:

```gdscript
if quadro.has("voz"):
	quadro.voz = quadro.voz.duplicate()
```

- Linha 1: nem todo quadro tem voz. Quem está quase bom pode não ter.
- Linha 2: `duplicate()` faz um dicionário novo com os mesmos valores. A tabela fica intacta, e a cópia pode mudar.

**A rua que sumia.** O rosto esculpido pesava o dobro do antigo. Com mais de cem pessoas montadas no mesmo quadro, o jogo parava por segundos, a rede perdia posições e a gente da rua sumia para quem visitava. Três mudanças:

- `f.get("tracos", {})` cria um dicionário vazio a cada pergunta, e um rosto faz milhares delas. Agora o vazio é um só, `NADA`.
- Da orelha para trás não há lábio, olho nem barba. Ali a conta da cor para mais cedo.
- Os corpos são esculpidos em paralelo, um por núcleo do aparelho (`montar_a_fila`, em `vila/pessoa.gd`). Com 133 pessoas e 4 núcleos, a entrada na vila caiu de uns 5,5 para 3,7 a 4,6 segundos nesta máquina. A versão antiga leva de 3,1 a 3,7.

A prova "e eles andam" também mudou: media uma vez só, em 3 segundos. Agora espera até 20, e continua exigindo que alguém ande meio metro.

## De onde veio

Lido:

- Relevo do semiárido: [Revista do Regne, UFRN](https://periodicos.ufrn.br/revistadoregne/article/download/9556/6870/26018)
- Plantas da caatinga: [Revista Brasileira de Botânica](https://scielo.br/j/rbb/a/JB9Prm8q64jmdGpqb73pCzf) e [Embrapa](https://www.alice.cnptia.embrapa.br/alice/bitstream/doc/154284/1/Artigo2Caatinga.pdf)
- Casas do sertão: [Universidade do Minho](https://repositorium.sdum.uminho.pt/bitstream/1822/67493/1/3099-arquitetura%20vernacula%20-%20sertao.pdf)
- Enfeites do cangaço nos anos 1920 e 1930: [Pesquisa Fapesp](https://revistapesquisa.fapesp.br/a-cor-que-invadiu-o-sert%C3%A3o/) e [Dobras](https://dobras.emnuvens.com.br/dobras/article/download/1652/823/5676)
- A palma só se espalhou no começo do século 20, e por isso não aparece: [Dialnet](https://dialnet.unirioja.es/descarga/articulo/7422272.pdf)

Visto só no resumo de uma busca, sem ler a página: os sinais da leptospirose ([Manual MSD](https://www.msdmanuals.com/professional/infectious-diseases/spirochetes/leptospirosis), [LITFL](https://litfl.com/weil-disease/)) e o uso do salgueiro em 1876 ([James Lind Library](https://www.jameslindlibrary.org/maclagan-t-1876/)).

Não conferido em fonte, e escrito com o que o Claude já sabia: as cores e os panos do povo em 1878, os outros sinais das doenças em `regras/quadro.gd` e a dose do cólquico. O jogo não serve de conselho médico.

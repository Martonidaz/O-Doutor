# O jogo liso no celular, linha a linha

Um quadro a 60 por segundo tem 1000 ÷ 60 = **16,7 milésimos de segundo** para ficar pronto. A 30 por segundo,
33,3. Se a conta passa disso, o jogo trava. Este texto mostra o que gastava o tempo e o que foi cortado.

## Para onde vai o tempo

| Custo | O que é | Quem paga |
|---|---|---|
| Desenhos | cada peça com seu material é um pedido à placa de vídeo | processador |
| Triângulos | todo objeto é feito deles | placa de vídeo |
| Pontos da tela | a cor de cada ponto é calculada, lendo texturas | placa de vídeo |

A **sombra do sol** multiplica os dois primeiros: para saber o que faz sombra, a placa desenha tudo de novo.

## O que foi medido

Soma de seis vistas (três lugares, olhando para os dois lados), em 1280 x 720:

| | Antes | Agora, como celular | Mudança |
|---|---|---|---|
| Desenhos | 8.635 | 4.819 | -44% |
| Triângulos | 6,35 milhões | 2,14 milhões | -66% |
| Tempo de desenho | 4.184 ms | 980 ms | 4,3 vezes mais rápido |

A mudança em porcentagem é `(depois - antes) / antes`: (4.819 - 8.635) / 8.635 = -0,44.

**Cuidado com o tempo.** Ele foi medido num computador sem placa de vídeo, que desenha tudo no processador.
Serve para comparar antes e depois, não para prever os quadros por segundo de um celular.

Depois, cada personagem ganhou corpo, rosto e roupa próprios, e os desenhos caíram mais 10%. A tabela e o motivo
estão no [passo 16](passo-16-cada-um-do-seu-jeito.md).

## O que mudou só no celular

O Godot aceita `.mobile` no fim de uma configuração: ela só vale no celular. No código, a pergunta é
`OS.has_feature("mobile")`.

```ini
scaling_3d/scale.mobile=0.67
anti_aliasing/quality/msaa_3d.mobile=0
run/max_fps.mobile=60
```

- **Linha 1:** o 3D é desenhado com 67% da largura e 67% da altura, e depois esticado. Como a tela tem duas
  dimensões, sobram 0,67 × 0,67 = 0,45 dos pontos: **menos da metade do trabalho**. Textos e botões ficam nítidos,
  porque são 2D.
- **Linha 2:** desliga o MSAA, que suaviza bordas calculando cada borda mais de uma vez.
- **Linha 3:** não passa de 60 quadros, mesmo em tela de 120, para o aparelho esquentar menos.

```gdscript
static var com_relevo := not OS.has_feature("mobile")
```

Em `materiais.gd`, o relevo é uma segunda textura. Como as nossas são projetadas pelos três eixos (triplanar),
cada ponto lia 3 de cor e 3 de relevo. Sem relevo, lê 3.

```gdscript
	if OS.has_feature("mobile"):
		sol.directional_shadow_max_distance = 25.0
```

Em `ceu.gd`, só o que está a até 25 metros faz sombra. No computador continuam 45. De noite, no celular, são 10,
porque a sombra do luar é fraca e quase não se vê de longe.

## O que mudou em todo lugar

**O que está longe não é desenhado.** `visibility_range_end` é a distância, em metros, a partir da qual a peça some:

```gdscript
	for peca: MeshInstance3D in find_children("*", "MeshInstance3D"):
		var miudo := peca.name in MIUDOS
		peca.visibility_range_end = 20.0 if miudo else 70.0
		if miudo:
			peca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
```

- **Linha 1:** passa por todas as peças do boneco.
- **Linha 2:** é uma peça miúda, como olho, nariz ou orelha?
- **Linha 3:** as miúdas somem a 20 metros, e o boneco inteiro, a 70.
- **Linhas 4 e 5:** a sombra de um nariz cai em cima do próprio rosto, então ninguém sente falta.

**As plantas têm menos triângulos.** Em `plantas.gd`, uma folha era um losango (dois triângulos) e virou um
triângulo só. A área é a mesma: o losango tem `2a × 2b / 2 = 2ab`, e o triângulo tem base `2b` e altura `2a`,
que também dá `2b × 2a / 2 = 2ab`. Os galhos com menos de 4 cm de raio têm três lados em vez de sete.

**A fogueira só faz sombra de perto.** A luz dela, no acampamento, redesenhava a caatinga em volta mesmo vista da
praça. `distance_fade_shadow = 25.0` apaga essa sombra a mais de 25 metros. No celular ela nunca é ligada.

**Bicho longe não pensa.** Em `bicho.gd`, a mais de 45 metros ele não é desenhado, então a função volta na hora.

**As bandeirinhas do forró são um desenho só.** Eram 68 peças, cada uma um pedido à placa. Um `MultiMesh` manda a
forma uma vez, com uma lista de lugares e cores:

```gdscript
todas.use_colors = true
todas.mesh = forma
todas.instance_count = 4 * 17
```

- **Linha 1:** cada cópia pode ter a sua cor.
- **Linha 2:** a forma que se repete.
- **Linha 3:** quantas cópias: 4 varais de 17 bandeirinhas. O lugar de cada uma vem depois, com `set_instance_transform`.

**Mãos, ombros e cabelo não fazem sombra**, porque a deles cai dentro da sombra do corpo (`SEM_SOMBRA`, em `pessoa.gd`).

Na noite de forró, a cena mais pesada do jogo, os desenhos caíram de 2.229 para 1.599 (-28%) e os triângulos,
de 535 mil para 400 mil (-25%).

**Peças paradas da mesma cor viram uma só.** Cada loja nova tinha umas 60 peças: tábuas, tiras do toldo, mercadorias.
Em `mapa.gd`, `juntar` põe na mesma malha tudo o que usa o mesmo material:

```gdscript
var chave := [peca.material_override, peca.visibility_range_end < 60.0]
grupos[chave].append(peca)
malha.append_from(peca.mesh, 0, peca.transform)
```

- **Linha 1:** a chave do grupo é o material e se a peça some cedo. É como um `GROUP BY` de duas colunas em SQL.
- **Linha 2:** a peça entra no grupo dela.
- **Linha 3:** copia os triângulos da peça para a malha do grupo, já no lugar certo (`transform`).

Os triângulos continuam os mesmos; o que cai é o número de pedidos. Só serve para o que nunca se mexe, porque
depois de juntas as peças não se separam mais. As duas janelas de cada casa seguem a mesma ideia, em `casa.gd`.

Na estrada, olhando para a vila, os desenhos caíram de 1.089 para 897 (-18%).

## Medir de novo

```powershell
godot --path . --script res://testes/medir.gd
```

Rode antes e depois de pôr algo novo na vila. Para medir como celular, veja o começo de `testes/medir.gd`.
Se um celular ainda travar, o próximo corte é baixar `scale.mobile` para 0.5 e, depois, desligar a sombra do sol.

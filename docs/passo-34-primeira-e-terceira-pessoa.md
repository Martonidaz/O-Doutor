# Passo 34: primeira e terceira pessoa

Agora você escolhe de onde vê a vila: de trás do doutor, como sempre foi, ou pelos olhos dele.

![A mesma rua vista de trás e pelos olhos, a vista em cima do cavalo e os punhos levantados numa briga](imagens/visao.jpg)

| Onde | Como trocar |
|---|---|
| Teclado | V |
| Controle | RT (R2 no PlayStation) |
| Celular | botão **Visão** |
| Menu | Opções, Tela, Câmera |

A escolha fica guardada no aparelho, junto com o volume e o brilho, e não na partida. Quando duas pessoas jogam juntas, cada uma usa a sua.

Conversas, consultas e cenas da história continuam filmadas de fora, para você ver o rosto de quem fala e o do doutor.

| Arquivo | O que mudou |
|---|---|
| `vila/jogador.gd` | a troca, o lugar dos olhos e a cabeça que some |
| `vila/briga.gd` | a câmera não se afasta nem sai para o lado em primeira pessoa |
| `vila/ocio.gd` | os gestos de quem está parado não mexem a sua vista |
| `menu/preferencias.gd` | a escolha `visao` |
| `testes/jogar_visao.gd` | confere tudo isto sozinho e tira fotos |

## 1. Uma câmera só, na ponta de um braço

A câmera do jogo está presa num `SpringArm3D`, um braço de mola. Ele aponta para trás do doutor e encolhe quando encontra uma parede. O comprimento dele é `spring_length`.

```gdscript
func arrumar_a_visao() -> void:
	primeira = Preferencias.valores.visao == "primeira"
	braco.spring_length = 0.0 if primeira else longe
	braco.get_node("Camera").h_offset = 0.0
	girar_camera(0.0, 0.0)
	olhos = lugar_dos_olhos()
	esconder_a_cabeca()
```

- **Linha 1**: a função não recebe nada e não devolve nada (`void`).
- **Linha 2**: compara a escolha guardada com o texto "primeira". O resultado é verdadeiro ou falso.
- **Linha 3**: com o braço em 0 metro, a câmera fica exatamente no começo dele, que é onde estão os olhos. Em terceira pessoa ele volta a `longe`, que são 4,2 metros.
- **Linha 4**: numa briga a câmera sai um pouco para o lado. Aqui esse desvio é zerado.
- **Linha 5**: gira zero, e parece inútil. Mas `girar_camera` também aplica o limite para cima e para baixo, e cada visão tem o seu.
- **Linha 6**: põe os olhos já no lugar certo, sem viagem.
- **Linha 7**: tira a cabeça da frente. É a parte 3.

Os limites estão em **radianos**. Uma volta inteira, 360 graus, são 2π = 6,283 radianos. Então 1 radiano = 360 ÷ 6,283 = 57,3 graus.

| | Para baixo | Para cima |
|---|---|---|
| Terceira pessoa | −0,9 (52 graus) | 0,25 (14 graus) |
| Primeira pessoa | −1,3 (74 graus) | 1,2 (69 graus) |

Nenhum chega a 90 graus. Passando disso, a imagem viraria de ponta-cabeça.

## 2. Onde ficam os olhos

```gdscript
func lugar_dos_olhos() -> Vector3:
	var lugar := to_local(boneco.get_node("%Pescoco").to_global(OLHOS))
	lugar -= Vector3.BACK.rotated(Vector3.UP, braco.rotation.y) * TESTA
	if nadando:
		return lugar
	var no_chao := Vector2(lugar.x, lugar.z).limit_length(SOBRA)
	return Vector3(no_chao.x, lugar.y, no_chao.y)
```

- **Linha 1**: devolve um ponto com três números: lado (x), altura (y) e profundidade (z).
- **Linha 2**: `OLHOS` é 19 cm acima do pescoço. `to_global` responde onde isso cai no mundo, já contando se o boneco se abaixou, montou ou é mais alto. `to_local` passa o ponto para as medidas do jogador, que começam nos pés dele.
- **Linha 3**: `Vector3.BACK` é um passo para trás. `rotated` o gira para a direção do olhar. Tirar 10 cm "para trás" é o mesmo que andar 10 cm para a frente: o olho sai do meio da cabeça e vai para o rosto.
- **Linhas 4 e 5**: nadando, o corpo deita e a cabeça vai bem à frente. Vale o ponto como está.
- **Linha 6**: olha só o chão (x e z) e corta a distância em 22 cm.
- **Linha 7**: junta de volta com a altura.

**Por que 22 cm?** O corpo, para a física, é uma cápsula com 30 cm de raio. A parede sempre para a 30 cm do centro. Com o olho a no máximo 22 cm, sobram 30 − 22 = 8 cm até ela. A câmera não desenha nada a menos de 5 cm, e 8 é mais que 5: o olho nunca enxerga através da parede. O teste corre contra uma parede por 90 quadros e mede isso.

### O balanço do passo

Ao correr, a cabeça sobe e desce umas três vezes por segundo. Copiar isso inteiro cansa e pode enjoar. Por isso os olhos seguem a cabeça com atraso:

```gdscript
olhos = olhos.lerp(lugar_dos_olhos(), Movimento.suavizar(10.0, delta))
```

- **`lerp(destino, parte)`** anda uma parte do caminho até o destino.
- **`suavizar(10.0, delta)`** calcula essa parte: 1 − e^(−10 × delta). Com 60 quadros por segundo, delta = 1/60 e a conta dá 1 − e^(−0,167) = **0,154**. A cada quadro, os olhos andam 15% do que falta.

Um seguidor assim deixa passar o movimento lento e diminui o rápido. A parte que passa é 10 ÷ √(10² + ω²), em que ω = 2π × vezes por segundo.

| Movimento | Vezes por segundo | ω | Quanto passa |
|---|---|---|---|
| Abaixar-se devagar | 0,3 | 1,9 | 98% |
| O passo de quem corre | 3 | 18,8 | 47% |

Quem se abaixa vê a vista descer quase junto. Quem corre sente só metade do balanço.

## 3. A cabeça que some só para você

Com a câmera dentro da cabeça, apareceriam o nariz e a aba do chapéu por dentro. Esconder a cabeça com `hide()` daria dois erros: a sombra no chão ficaria sem cabeça, e nas conversas, filmadas de fora, o doutor apareceria decapitado.

O Godot tem 20 **camadas** de desenho. Cada peça diz em quais está, e cada câmera diz quais enxerga.

```gdscript
const DA_CABECA := 1 << 19
```

Cada camada é um **bit**, um algarismo que só vale 0 ou 1. `1 << 19` pega o número 1 e o empurra 19 casas para a esquerda. É 2 elevado a 19 = 524.288, o número em que só o vigésimo bit está ligado.

```gdscript
camera.set_cull_mask_value(20, not (primeira and braco.spring_length < 0.5))
```

- **`set_cull_mask_value(20, ...)`** liga ou desliga a camada 20 para esta câmera.
- **`primeira and braco.spring_length < 0.5`**: só desliga em primeira pessoa **e** com o braço curto. Na troca entre Bento e Teresa a câmera sobe até o céu, e de lá a cabeça precisa aparecer.

A luz do sol tem a própria lista de camadas, com todas ligadas. Por isso a sombra continua inteira.

Na briga a maleta usa o mesmo truque: de guarda, a mão que a segura fica na frente do rosto, e ela taparia o adversário.

## 4. O corpo vai com o olhar

```gdscript
if primeira and ativo and cavalo == null and destino == Vector3.INF:
	boneco.rotation.y = braco.rotation.y + PI
elif direcao != Vector3.ZERO and esquiva <= 0:
```

- **Linha 1**: vale em primeira pessoa, com o jogo na sua mão, a pé, e sem uma cena levando o doutor a algum lugar.
- **Linha 2**: a câmera olha para −Z e o boneco foi desenhado de frente para +Z. São sentidos opostos, e meia volta é π radianos. Somar π acerta os dois.
- **Linha 3**: a regra antiga, em que o corpo vira para onde anda, continua para a terceira pessoa e para o cavalo.

O soco sai para onde o corpo aponta. Então, em primeira pessoa, ele sai para onde você olha. A cavalo é diferente: quem vira é o cavalo, conforme anda, e você pode olhar em volta sem que ele gire.

## 5. O gatilho que avisa várias vezes

O RT não é um botão de ligado e desligado. Ele manda a força, de 0 a 1, várias vezes enquanto desce: 0,2, 0,6, 0,8, 1,0. Três desses valores passam de 0,5, e sem cuidado a visão trocaria três vezes num aperto só.

```gdscript
if Input.is_action_just_pressed("visao") and trocou_em != Engine.get_process_frames():
```

- **`is_action_just_pressed`** só é verdadeiro no quadro em que a ação passou de solta para apertada.
- **`trocou_em != Engine.get_process_frames()`**: dois avisos podem chegar no mesmo quadro. O número do quadro da última troca impede a segunda.

## Como conferir

```bash
ferramentas/rodar_testes.sh jogar_visao
```

Para ver as fotos, é preciso uma janela: `FOTOS=/uma/pasta godot --path . --fixed-fps 60 --script res://testes/jogar_visao.gd`, dentro da pasta do jogo.

# O jogo no celular, linha a linha

O mesmo projeto roda no computador e no Android. O Godot leva o motor dele para cada sistema, e as cenas,
regras e textos são os mesmos. Só duas coisas mudam: **como o jogador comanda** e **como o jogo é empacotado**.

## Como jogar por toque

| Dedo | O que faz | No teclado |
|---|---|---|
| Arrastar na metade esquerda | anda; até a borda do círculo, corre | W A S D e Shift |
| Arrastar na metade direita | gira a câmera | mouse, Q e R |
| Botão **E** | fala, visita, colhe, pula a cena | E |
| Botão **F** | arremessa o que está na mão ou dá um soco | F ou clique |
| Botão **M**, ou Voltar do Android | abre e fecha o menu | M |
| Botão **N** | passa o dia, quando ninguém mais espera | N |

Os botões têm a mesma letra do teclado para que as frases do jogo ("Aperte N para dormir") sirvam nos dois.
Vale o que foi usado por último: tocar na tela mostra os controles, e apertar uma tecla os esconde.

No toque, o mapa sobe para o canto de cima, porque ficaria debaixo do direcional, e os botões dos menus
ficam mais altos, para caberem num dedo. Isso é feito em `arrumar_a_tela` e `engrossar`, em `toque/toque.gd`.

## Onde fica cada coisa

| Arquivo | Responsabilidade |
|---|---|
| `toque/toque.gd` | Lê os dedos, aperta as ações e desenha os botões. |
| `toque/toque.tscn` | Uma camada por cima da tela, que funciona até com o jogo em pausa. |
| `testes/tocar.gd` | Joga só com toques simulados. |
| `export_presets.cfg` | A receita para gerar o `.apk`. |
| `project.godot` | Carrega `Toque` ao abrir o jogo e prepara as texturas no formato dos celulares. |

## A ideia central: ações, e não teclas

O médico não pergunta "a tecla W está apertada?". Ele pergunta "a **ação** `frente` está ativa?".
Quem liga a tecla à ação é o `project.godot`. O toque só precisa ligar o dedo às mesmas ações:

```gdscript
func forcar(acao: String, forca: float) -> void:
	if forca > 0:
		Input.action_press(acao, forca)
	else:
		Input.action_release(acao)
```

- **Linha 1:** recebe o nome da ação e uma força, de 0 a 1.
- **Linhas 2 e 3:** com força, aperta a ação. Uma tecla só tem 0 ou 1; o dedo pode mandar 0,6.
- **Linhas 4 e 5:** sem força, solta.

Em engenharia de dados, a mesma ideia aparece quando várias fontes são convertidas para um só formato:
quem lê depois não precisa saber de onde o dado veio.

## A matemática do direcional, do zero

```gdscript
static func medir_alavanca(desvio: Vector2) -> Vector2:
	var medida := (desvio / RAIO).limit_length(1.0)
	return medida if medida.length() > ZONA_MORTA else Vector2.ZERO
```

- **`desvio`** é onde o dedo está menos onde ele encostou. Um vetor é isto: quanto andou para o lado (`x`)
  e quanto andou para baixo (`y`).
- **`/ RAIO`** troca pontos da tela por uma fração do círculo. Isso se chama **normalizar**. Com raio 90,
  um desvio de `(0, -45)` vira `(0, -0,5)`: metade do caminho, para cima. O `y` da tela cresce para baixo.
- **`length()`** é o tamanho do vetor, pelo Teorema de Pitágoras: √(x² + y²). Para `(0,3; 0,4)`,
  0,09 + 0,16 = 0,25, e a raiz é 0,5.
- **`limit_length(1.0)`** encurta o vetor se ele passar de 1, sem mudar a direção. Sem isso, um dedo longe
  do círculo faria o médico passar da velocidade máxima.
- **A zona morta** descarta tudo até 0,15. Um dedo parado treme um pouco, e o médico não deve tremer junto.

O Godot aplica depois a zona morta da própria ação, que é 0,2, e estica o que sobra para ir de 0 a 1:

```
força final = (força - 0,2) / (1 - 0,2)
0,6 vira (0,6 - 0,2) / 0,8 = 0,5
```

Andar a 3 m/s com força 0,5 dá 1,5 m/s, exatamente o que o teste mede.

## Quando a tela tem mais de um dedo

O Android numera os dedos. O código guarda o número de quem anda e o de quem gira a câmera:

```gdscript
	if lugar.x < size.x / 2:
		if dedo_de_andar == NENHUM:
			dedo_de_andar = dedo
			centro = lugar
	elif dedo_da_camera == NENHUM:
		dedo_da_camera = dedo
```

- **Linha 1:** a metade esquerda da tela é para andar.
- **Linhas 2 a 4:** se ninguém está andando, este dedo assume, e o centro do círculo vai para onde ele encostou.
- **Linhas 5 e 6:** na outra metade, o dedo assume a câmera.

Ao arrastar ou levantar, o código compara o número do dedo. Assim, soltar a câmera não para o médico.

## O mouse que ninguém mexeu

O Godot repete cada toque como se fosse um clique do mouse. É por isso que as respostas da consulta já
funcionavam no celular sem mudar nada. Na rua, porém, o dedo de andar também giraria a câmera. A saída:

```gdscript
	elif evento is InputEventMouse and evento.device == InputEvent.DEVICE_ID_EMULATION and andando():
		get_viewport().set_input_as_handled()
```

- **Linha 1:** é um evento de mouse, foi inventado a partir de um toque, e o médico está na rua?
- **Linha 2:** então marca como resolvido, e ninguém mais o recebe. O mouse de verdade continua passando.

## Gerar o .apk no seu Windows

1. **Project > Setup Android Build:** baixa o Java e as ferramentas do Android. Só uma vez.
2. **Editor > Manage Export Templates:** instala os modelos de exportação do Godot 4.8. Só uma vez por versão.
3. **Project > Export > Android > Export Project:** salve como `JogoDoMedico.apk`, fora do repositório.
   Deixe **Export With Debug** ligado enquanto for teste.

O Android só atualiza um app se a versão nova tiver a **mesma assinatura** da antiga. Se aparecer
"App não instalado", desinstale o jogo e instale de novo. Isso apaga as decisões gravadas no celular.

## Testar

```powershell
godot --headless --path . --fixed-fps 60 --script res://testes/tocar.gd
```

- **`--headless`** roda sem abrir janela. **`--path .`** diz que o projeto está na pasta atual.
- **`--fixed-fps 60`** faz cada quadro valer 1/60 de segundo, para o resultado ser sempre o mesmo.
- **`--script`** troca o jogo pelo teste. No fim deve aparecer `Falhas: 0`.

# O jogo no celular, linha a linha

O mesmo projeto roda no computador e no Android. O Godot leva o motor dele para cada sistema, e as cenas,
regras e textos são os mesmos. Só duas coisas mudam: **como o jogador comanda** e **como o jogo é empacotado**.

Para o iPhone, veja [O jogo no iPhone](iphone.md).

## Como jogar por toque

| Dedo | O que faz | No teclado |
|---|---|---|
| Arrastar na metade esquerda | anda; até a borda do círculo, corre | W A S D e Shift |
| Arrastar na metade direita | gira a câmera | mouse, Q e R |
| Botão grande, que diz a ação: **Falar**, **Montar**, **Colher** | faz o que está escrito nele | E |
| Botão **Soco**, ou **Lançar** com algo na mão | dá um soco ou arremessa | F ou clique |
| Três riscos, ou Voltar do Android | abre e fecha o menu | M |
| Botão **Dormir** | passa o dia, quando ninguém mais espera | N |
| Botão **Pular** | pula a cena ou a abertura | E ou Esc |

Vale o que foi usado por último: tocar na tela mostra os controles, e apertar uma tecla os esconde.

No toque, o mapa sobe para o canto de cima, porque ficaria debaixo do direcional, e os botões dos menus
ficam mais altos, para caberem num dedo. Isso é feito em `arrumar_a_tela` e `engrossar`, em `toque/toque.gd`.

## Onde fica cada coisa

| Arquivo | Responsabilidade |
|---|---|
| `toque/toque.gd` | Lê os dedos, aperta as ações e desenha os botões. |
| `toque/traducao.gd` | Troca as frases que falam de teclas. |
| `toque/ultimo_fim.gd` | Só na versão de teste: mostra por que o jogo fechou da última vez. |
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

## Frases sem teclas

Os textos do jogo foram escritos para o teclado: "Aperte N para dormir". No celular, essa frase tem de virar
"Toque em Dormir para dormir". Em vez de escrever cada texto duas vezes, o jogo usa a **tradução** do Godot,
o mesmo recurso que trocaria português por inglês:

```gdscript
func _get_message(texto: StringName, _contexto: StringName) -> StringName:
	var novo := String(texto)
	for regra: RegEx in regras:
		novo = regra.sub(novo, regras[regra], true)
	return &"" if novo == String(texto) else StringName(novo)
```

- **Linha 1:** o Godot chama esta função para cada texto que vai para a tela.
- **Linha 2:** começa com o texto original.
- **Linhas 3 e 4:** cada regra procura um padrão e o troca. O `true` troca todas as vezes que ele aparece.
- **Linha 5:** se nada mudou, devolve vazio, que quer dizer "não tenho tradução", e o original aparece.

`RegEx` é uma **expressão regular**, a mesma do `REGEXP_REPLACE` do SQL. Em `^E {2,}`, o `^` é o começo do
texto, e ` {2,}` são dois ou mais espaços. Assim, "E   Montar no cavalo" vira "Montar no cavalo", mas uma fala
que começa com "E eu" fica como está.

O teste passa todos os arquivos de `textos/` por essa função e falha se sobrar alguma tecla.

## Quando o jogo fecha sozinho

O Android 11 ou mais novo guarda por que cada aplicativo fechou: falta de memória, erro do motor ou travamento.
Na versão de teste, `ultimo_fim.gd` lê esse registro ao abrir e mostra um aviso com o botão **Copiar o relatório**.
Ele também anota, a cada dois segundos, a cena, os quadros por segundo e a memória. Nada é enviado sozinho.

## Gerar o .apk no seu Windows

1. **Project > Setup Android Build:** baixa o Java e as ferramentas do Android. Só uma vez.
2. **Editor > Manage Export Templates:** instala os modelos de exportação do Godot 4.8. Só uma vez por versão.
3. **Project > Export > Android > Export Project:** salve como `ODoutor-versao.apk`, fora do repositório.
   Troque `versao` pelo valor de `version/name` em `export_presets.cfg`: `ODoutor-0.13.apk`, por exemplo.
   Deixe **Export With Debug** ligado enquanto for teste.

Nem toda versão precisa de `.apk` novo: veja [Atualizar sem reinstalar](atualizacao.md). O número em `versao.txt`
tem de ser o mesmo de `version/name` quando se gera um.

O Android só atualiza um app se a versão nova tiver a **mesma assinatura** da antiga. Se aparecer
"App não instalado", desinstale o jogo e instale de novo. Isso apaga as decisões gravadas no celular.

## O ícone

O ícone é a maleta do doutor na frente do sol, no mesmo estilo de xilogravura da capa. Ele não foi desenhado à mão:
`ferramentas/gerar_capa.py` cria os arquivos, na função `icone()`.

O Android não usa uma imagem só. Cada celular corta o ícone de um jeito (círculo, gota, quadrado), então ele pede camadas:

| Arquivo em `icone/` | Para que serve |
|---|---|
| `fundo.svg` | a cor de trás, que vai até a borda e pode ser cortada |
| `frente.svg` | a maleta e o sol, dentro do círculo do meio, que nenhum celular corta |
| `uma_cor.svg` | só a silhueta, para os ícones que mudam de cor com o papel de parede (Android 13 ou mais novo) |
| `inteiro.svg` | tudo junto, para celulares antigos |

`export_presets.cfg` diz ao Godot onde está cada um, nas linhas que começam com `launcher_icons/`. O arquivo `.gdignore`
deixa a pasta fora do jogo, porque só quem monta o .apk precisa dela. No computador, a janela usa `icon.svg`.

## Gerar o pacote da Play Store no seu Windows

A loja não aceita o `.apk`. Ela pede um `.aab`, assinado com uma chave que só você tem. A receita "Play Store",
em `export_presets.cfg`, já vem pronta para isso.

**1. Criar a chave de envio, uma vez só.** O `keytool` fica na pasta `bin` do Java que o Godot instalou
(o caminho está em **Editor > Editor Settings > Export > Android > Java SDK Path**):

```powershell
keytool -genkeypair -v -keystore C:\Chaves\doutor-da-vila.keystore -alias envio -keyalg RSA -keysize 4096 -validity 10000
```

- **`-genkeypair`** cria um par de chaves. A privada assina; a pública, que qualquer um pode ver, confere a assinatura.
- **`-keystore`** é o arquivo onde o par fica guardado, trancado por uma senha. Crie a pasta antes, fora do repositório.
- **`-alias envio`** é o nome da chave dentro do arquivo, porque ele pode guardar várias.
- **`-keyalg RSA -keysize 4096`** é o tipo e o tamanho. O Google exige RSA com 2048 bits ou mais.
- **`-validity 10000`** são os dias de validade, uns 27 anos.

Guarde uma cópia do arquivo e da senha num lugar seguro. Não ponha nenhum dos dois no GitHub nem na pasta do projeto.

**2. Copiar o jogo para um caminho sem acento.** O Gradle, que monta o `.aab`, pode falhar por causa do "é" de
`jogo-do-médico`. Na pasta do repositório:

```powershell
robocopy "jogo\jogo-do-médico" C:\odoutor /MIR /XD android .godot
```

- **`robocopy`** é o copiador de pastas do Windows.
- **`/MIR`** deixa `C:\odoutor` igual à origem, e por isso **apaga** o que só existe lá. Use essa pasta só para isto.
- **`/XD android .godot`** pula essas duas pastas, que guardam o modelo do Gradle e a configuração da chave.

Abra `C:\odoutor` no Godot e faça os próximos passos nela. Rode a cópia de novo a cada versão.

**3. Instalar o modelo do Gradle, uma vez por versão do Godot.** **Project > Install Android Build Template**.
Ele cria a pasta `android/`, que o `.gitignore` já deixa de fora.

**4. Exportar.** Em **Project > Export > Play Store**, preencha **Keystore**: **Release** com o arquivo,
**Release User** com `envio` e **Release Password** com a senha. O Godot guarda isso em `.godot/`, que também não vai
para o GitHub. Depois, **Export Project**, com **Export With Debug desligado**, e salve como `ODoutor-versao.aab`.

**A cada envio**, suba `version/code` em um. A loja recusa um número repetido. Mude nas duas receitas, para não se perder.

| Receita | Arquivo | Identificador | Para quê |
|---|---|---|---|
| Android | `.apk` | `com.martonidaz.jogodomedico` | testar no seu celular |
| Play Store | `.aab` | `com.martonidaz.odoutordavila` | enviar para a loja |

Como os identificadores são diferentes, o celular trata os dois como jogos separados, e a partida de um não aparece no outro.

## Testar

```powershell
godot --headless --path . --fixed-fps 60 --script res://testes/tocar.gd
```

- **`--headless`** roda sem abrir janela. **`--path .`** diz que o projeto está na pasta atual.
- **`--fixed-fps 60`** faz cada quadro valer 1/60 de segundo, para o resultado ser sempre o mesmo.
- **`--script`** troca o jogo pelo teste. No fim deve aparecer `Falhas: 0`.

# O jogo no iPhone, linha a linha

É o mesmo projeto do Android. Os comandos de toque, os ajustes de desenho e as regras não mudam. O que muda é
**quem pode montar o jogo**, **como ele entra no aparelho** e quatro detalhes de código.

## Por que precisa de um Mac

O Android aceita um `.apk` montado em qualquer computador. O iPhone só aceita um programa montado pelo **Xcode**, da
Apple, e o Xcode só existe para Mac. Quem não tem um usa o que o GitHub empresta: em repositório público, é de graça.

O caminho inteiro:

| Etapa | Quem faz | O que sai |
|---|---|---|
| 1. Exportar | Godot | um projeto do Xcode, com o motor e o jogo dentro |
| 2. Montar | Xcode, no Mac do GitHub | um `.ipa`, que é o `.apk` do iPhone |
| 3. Assinar | a sua conta da Apple | o mesmo `.ipa`, com um carimbo que diz quem o fez |
| 4. Instalar | Sideloadly, TestFlight ou App Store | o jogo no aparelho |

As etapas 1 e 2 rodam sozinhas. A 3 depende da sua conta, e por isso o arquivo sai **sem assinatura**.

## Instalar no seu iPhone a partir do Windows

1. No GitHub, abra **Actions > iPhone**, entre na última execução verde e baixe **ODoutor-iPhone**.
   Descompacte o `.zip`: dentro está o `ODoutor-sem-assinatura.ipa`. O GitHub apaga o arquivo depois de 14 dias.
2. Instale o [Sideloadly](https://sideloadly.io) no Windows e ligue o iPhone pelo cabo.
3. Arraste o `.ipa` para o Sideloadly, escreva a sua conta da Apple e aperte **Start**. É ele que assina.
   O Sideloadly não é da Apple. Prefira uma conta da Apple criada só para isso.
4. No iPhone, ligue **Ajustes > Privacidade e Segurança > Modo de Desenvolvedor** (do iOS 16 em diante).
5. Em **Ajustes > Geral > VPN e Gerenciamento de Dispositivo**, confie na sua conta.

Com a conta gratuita, o jogo abre por **7 dias** e depois precisa ser instalado de novo, com a mesma conta. Cabem 3 jogos
assim por aparelho ([limites do Sideloadly](https://sideloadly.io/faq)).

## Pôr no TestFlight e na App Store

| | Conta gratuita | Apple Developer Program |
|---|---|---|
| Preço | nada | [US$ 99 por ano](https://developer.apple.com/br/support/enrollment/) |
| Vale por | 7 dias | até 1 ano |
| Mandar para os amigos | não | sim, pelo TestFlight |
| App Store | não | sim, depois da revisão da Apple |

A inscrição de pessoa física pede maioridade, verificação em duas etapas e cartão no seu nome. O nome civil aparece
na loja como vendedor. Com a conta aberta, falta ligar a assinatura à montagem: as chaves ficam em
**Settings > Secrets** do GitHub, nunca no código.

A Apple só recebe jogos feitos com o [Xcode 26 ou mais novo](https://developer.apple.com/news/upcoming-requirements/).
A máquina `macos-26` do GitHub já cumpre isso.

## A receita: `export_presets.cfg`

| Linha | O que faz |
|---|---|
| `platform="iOS"` | Escolhe os modelos do Godot para iPhone e iPad. |
| `application/app_store_team_id="0000000000"` | O número da sua conta de desenvolvedor. O Godot não exporta com ele vazio, então este é de mentira até haver uma conta. |
| `application/bundle_identifier="com.martonidaz.odoutor"` | O nome único do jogo na Apple. Depois do primeiro envio, não muda mais. |
| `application/short_version` e `version` | `0.24` é a versão que se vê. `24` é a contagem, que sobe a cada envio, como o `version/code` do Android. |
| `application/targeted_device_family=2` | Serve no iPhone e no iPad. |
| `application/export_project_only=true` | O Godot para no projeto do Xcode. Quem monta é a etapa seguinte. |
| `application/additional_plist_content` | O motivo que o iPhone mostra ao perguntar se o jogo pode usar o Wi-Fi da casa. |
| `icons/icon_1024x1024` | O ícone quadrado e sem transparência. O iPhone mesmo arredonda os cantos. |

No `project.godot`, `window/handheld/orientation.ios=4` deixa o jogo deitado para os dois lados. O `.ios` no fim faz a
linha valer só ali.

## A montagem: `.github/workflows/iphone.yml`

| Trecho | O que faz |
|---|---|
| `workflow_dispatch` | Põe o botão **Run workflow** na página Actions, para montar quando quiser. |
| `pull_request` com `paths` | Monta sozinho quando um pull request mexe na receita. |
| `permissions: contents: read` | O robô só pode ler o repositório. |
| `concurrency` | Uma montagem nova cancela a velha do mesmo ramo. |
| `runs-on: macos-26` | O Mac emprestado. |
| `shasum -a 512 -c` | Confere se o Godot baixado é igual ao que foi publicado: um byte trocado muda a soma inteira. |
| `--import` e `--export-release iOS` | Prepara as imagens e os sons, e gera o projeto do Xcode. |
| `CODE_SIGNING_ALLOWED=NO` | Monta sem pedir uma conta da Apple. |
| `Payload` e `zip` | Um `.ipa` é um `.zip` com o jogo dentro de uma pasta chamada `Payload`. |
| `ARCHS=x86_64` e `macos-26-intel` | O motor do Godot para o simulador só vem para processador Intel. Então o segundo trabalho, `abrir`, roda num Mac Intel. |
| `vazia.c` | Falta ao Godot 4.8 a peça de acessibilidade para esse processador. Entra uma que não faz nada, só no simulador. O `.ipa` leva a verdadeira. |
| `simctl` | Abre o jogo num iPhone simulado, espera um minuto e meio e fotografa a tela. |

## O que muda no código

**1. O recorte da câmera.** Deitado, o iPhone tem de um lado a câmera, que cobre parte da tela. O sistema conta qual é a
parte segura, em pontos do aparelho, e o jogo desenha em outra escala:

```gdscript
static func medir_margens(segura: Rect2i, janela: Vector2i, largura: float) -> Vector2:
	if janela.x <= 0 or segura.size.x <= 0:
		return Vector2.ZERO
	return Vector2(maxf(segura.position.x, 0), maxf(janela.x - segura.end.x, 0)) * largura / janela.x
```

- **Linha 1:** recebe a parte segura, o tamanho da janela e a largura em que o jogo desenha.
- **Linhas 2 e 3:** sem uma medida que preste, não há margem. Isso também evita dividir por zero.
- **Linha 4:** o que sobra à esquerda e o que sobra à direita, passados para a escala do jogo por **regra de três**.

Num iPhone 15 são 2556 pontos de largura, com 177 fora de cada lado. O jogo desenha em 1560:

```
2556 está para 177, assim como 1560 está para x
x = 177 × 1560 ÷ 2556 ≈ 108
```

`fugir_do_recorte` afasta as peças presas aos lados, e `no_canto` faz o mesmo com os botões de toque.

**2. O botão Sair.** No iPhone, quem fecha os programas é o aparelho. O botão some nos dois menus.

**3. Jogar junto.** Para achar uma vila, o jogo pergunta à rede toda de uma vez (`255.255.255.255`). A Apple só permite
isso a quem pede uma [licença especial](https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.developer.networking.multicast).
Então, a cada quatro perguntas, o jogo também bate de porta em porta: numa casa com `192.168.0.7`, vai de
`192.168.0.1` a `192.168.0.254`, pulando a si mesmo. São 254 casas menos uma, 253 recados de poucos bytes.
Isso vale em todos os aparelhos, porque um Android também precisa achar a vila aberta num iPhone.
**Os dois precisam ter esta versão.** Se um não achar o outro, ainda dá para escrever o endereço.

**4. A pergunta do Wi-Fi.** Na primeira vez em **Jogar junto**, o iPhone pergunta se o jogo pode usar a rede local.
Com "Não", ninguém se acha. Dá para mudar em **Ajustes > Privacidade e Segurança > Rede Local**.

## O que ainda não foi provado

O simulador mostra que o jogo monta e abre. Ele não mede a velocidade, o calor, o toque de verdade nem o Wi-Fi entre
dois aparelhos. Isso só se sabe com um iPhone na mão.

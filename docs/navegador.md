# O jogo no navegador, linha a linha

O mesmo projeto também vira uma página da internet, em **https://martonidaz.github.io/O-Doutor/**.
Ela serve para jogar no computador sem instalar nada e, principalmente, para experimentar o jogo num Xbox:
o Xbox One e o Xbox Series têm o navegador Edge, e ele abre a página como qualquer computador abriria.

## Jogar no Xbox

1. No Xbox, abra **Meus jogos e aplicativos** e depois o **Microsoft Edge**.
2. Digite o endereço acima e espere a barra encher. São uns 400 MB, baixados na primeira vez.
3. Aperte **A** com a seta em cima do jogo. O navegador só libera o som depois de um clique.
4. Segure o botão **Menu** (o das três linhas), vá até **Use game controls** e aperte **A**. Até fazer isso, o
   controle mexe a seta do navegador, e não o doutor. Para voltar à seta, segure **Menu** de novo.
5. Com a seta, segurar **View** (o dos dois quadrados) põe a página em tela cheia.

Os passos 4 e 5 vêm do [guia do webЯcade](https://docs.webrcade.com/platforms/xbox/), outro jogo de navegador que roda no Xbox.

Ainda não foi testado num Xbox de verdade. O risco é a memória: aberto, o jogo ocupou 410 MB no Chromium, e um
console antigo pode fechar a página. O que foi testado está em [Conferir](#conferir).

## O que muda no navegador

| O que | Por quê |
|---|---|
| Não há **Sair** | Quem fecha uma página é o navegador. |
| Não há **Jogar junto** | O navegador proíbe a ligação direta entre aparelhos que o jogo usa no Wi-Fi. |
| Não há a pasta das minhas músicas | Uma página não enxerga as pastas do aparelho. |
| A partida fica guardada no navegador | Limpar os dados do site apaga a partida. Ela não passa para outro aparelho. |
| O celular deve usar o `.apk` | A página leva só as texturas de computador. |

As três primeiras linhas são três condições no código, em `menu/inicio.gd`, `menu/menu.gd` e `menu/opcoes.gd`:

```gdscript
%Sair.visible = OS.get_name() not in ["iOS", "Web"]
%AbrirJunto.visible = OS.get_name() != "Web"
```

`OS.get_name()` devolve o nome do sistema. `not in` pergunta se ele está fora da lista. O resultado é
verdadeiro ou falso, e vai direto para `visible`, que mostra ou esconde o botão.

## A receita

Está em `export_presets.cfg`, com o nome `Navegador`:

| Linha | O que faz |
|---|---|
| `platform="Web"` | Gera uma página em vez de um aplicativo. |
| `include_filter="textos/*.json, ..."` | Leva também os textos, que o Godot não reconhece como recursos. |
| `exclude_filter="testes/*"` | Deixa os testes de fora. |
| `variant/thread_support=false` | O jogo usa um só fio de execução. Com vários, o navegador exigiria dois cabeçalhos de segurança que o GitHub Pages não deixa configurar. |
| `variant/extensions_support=false` | O jogo não usa extensões em C++, e sem elas o motor fica menor. |
| `vram_texture_compression/for_desktop=true` | Leva as texturas no formato das placas de vídeo de computador. |
| `html/canvas_resize_policy=2` | O jogo ocupa a janela inteira e acompanha o tamanho dela. |
| `html/focus_canvas_on_start=true` | O teclado funciona sem precisar clicar antes. |

Ela não tem a marca `atualiza_sozinho`: a página é sempre a mais nova, então não há o que baixar.

O resultado são quatro arquivos principais:

- `index.html`: a página;
- `index.js`: liga o navegador ao motor;
- `index.wasm`: o motor do Godot, em WebAssembly, um código que o navegador roda quase na velocidade de um programa comum;
- `index.pck`: o jogo, com cenas, vozes e músicas. É quase todo o peso.

## A publicação

`.github/workflows/navegador.yml` faz tudo sozinho, no computador do GitHub:

1. **`on: push` na `main`, em `jogo/**`**: começa quando algo do jogo muda na `main`. Num pull request que mexe na
   receita, só monta, para provar que funciona, e não publica.
2. **`permissions: contents: read`**: por padrão, o robô só lê. Só a etapa `publicar` recebe `pages: write`
   (mexer na página) e `id-token: write` (provar ao GitHub quem ela é).
3. **Instalar o Godot**: baixa e confere o `sha512sum`, a impressão digital do arquivo. Se um único byte mudar, o
   número muda e o trabalho para.
4. **Procurar o molde guardado**: os moldes de exportação pesam 1,35 GB, e só dois arquivos interessam. Eles ficam
   guardados entre uma vez e outra.
5. **Montar a página**: importa os recursos, exporta e confere com `test -s` que cada arquivo existe e não está vazio.
6. **`upload-pages-artifact` e `deploy-pages`**: entregam a pasta ao GitHub Pages. O jogo não pode ir pelo Git, porque
   o Git do GitHub recusa arquivos acima de 100 MB.

### Ligar o Pages, uma vez só

Em [Settings, Pages](https://github.com/Martonidaz/O-Doutor/settings/pages), escolha **GitHub Actions** em **Source**.
Sem isso, a etapa `publicar` falha. Depois de ligar, rode de novo em **Actions, Publicar no navegador, Run workflow**.

### Os limites

O GitHub Pages aceita sites de até 1 GB e sugere no máximo 100 GB por mês de tráfego. Com 400 MB por pessoa:

`100.000 MB ÷ 400 MB = 250 primeiras visitas por mês`

É bastante para testar com amigos, e pouco para divulgar o jogo.

## Conferir

```bash
cd jogo/jogo-do-médico
mkdir -p /tmp/pagina
godot --headless --import
godot --headless --export-release Navegador /tmp/pagina/index.html
python3 -m http.server 8000 --directory /tmp/pagina
```

Abra `http://localhost:8000`. Abrir o `index.html` direto da pasta não funciona: o navegador só carrega o motor por `http`.

Testado no Chromium, com um controle de Xbox simulado: abrir, começar, pular a abertura, andar até o menu, guardar,
recarregar a página e encontrar **Continuar**.

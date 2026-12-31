#!/usr/bin/env bash
# Exporta o jogo, faz uma versão 99.0 com uma mudança e joga a atualização inteira contra um servidor local.
#   ferramentas/testar_atualizacao.sh
set -euo pipefail

GODOT="${GODOT:-godot}"
raiz=$(cd "$(dirname "$0")/.." && pwd)
jogo=$(dirname "$(ls "$raiz"/jogo/*/project.godot)")
tmp=$(mktemp -d)
servidor=
trap '[ -z "$servidor" ] || kill "$servidor"; rm -rf "$tmp"' EXIT
export XDG_DATA_HOME="$tmp/dados"  # nunca as partidas de verdade

base=$(tr -d '[:space:]' < "$jogo/versao.txt")
cp -r "$jogo" "$tmp/novo"
printf 99.0 > "$tmp/novo/versao.txt"
echo '{"prova": true}' > "$tmp/novo/textos/prova_da_atualizacao.json"
printf '\nconst PROVA_DA_ATUALIZACAO := 99\n' >> "$tmp/novo/regras/partida.gd"
"$raiz/ferramentas/preparar_atualizacao.sh" "$jogo" "$tmp/novo" "$tmp/saida"

# O GitHub de mentira: /bom tem tudo certo, /ruim entrega um pacote com um byte a mais, /apk pede outra base.
for caso in bom ruim apk; do
	mkdir -p "$tmp/web/$caso/latest/download" "$tmp/web/$caso/download/v99.0"
	cp "$tmp/saida/atualizacao.json" "$tmp/web/$caso/latest/download/"
	cp "$tmp/saida/atualizacao.pck" "$tmp/web/$caso/download/v99.0/"
done
echo >> "$tmp/web/ruim/download/v99.0/atualizacao.pck"
echo '{"versao":"99.0","base":"99.0","sha256":"","tamanho":0}' > "$tmp/web/apk/latest/download/atualizacao.json"
python3 -m http.server 8765 --bind 127.0.0.1 --directory "$tmp/web" > /dev/null 2>&1 &
servidor=$!
for _ in $(seq 50); do (exec 3<> /dev/tcp/127.0.0.1/8765) 2> /dev/null && break; sleep 0.1; done

abrir() { (cd "$tmp" && timeout 120 "$GODOT" --headless --main-pack "$1" --script "$jogo/testes/jogar_atualizacao.gd" -- "$2" "$base" 99.0); }
abrir saida/base.pck 1
abrir saida/base.pck 2
abrir saida/base.pck caiu || true
abrir saida/base.pck caiu || true
abrir saida/base.pck 3
rm -rf "$tmp/dados"
abrir saida/base.pck 1
# Um .apk mais novo, instalado por cima com o pacote antigo ainda guardado.
printf 100.0 > "$tmp/novo/versao.txt"
"$GODOT" --headless --path "$tmp/novo" --export-pack Android "$tmp/apk-novo.pck" > /dev/null 2>&1
abrir apk-novo.pck 4
echo "A atualização funciona do começo ao fim."

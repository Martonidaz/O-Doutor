#!/usr/bin/env bash
# Compara o jogo de um .apk já publicado com o de agora e junta num pacote só o que mudou.
#   ferramentas/preparar_atualizacao.sh <jogo do .apk> <jogo de agora> <pasta de saída>
# Saem atualizacao.pck e atualizacao.json. Precisa do Godot 4.8; aponte com GODOT=... se ele tiver outro nome.
set -euo pipefail

GODOT="${GODOT:-godot}"
base=$(realpath "$1"); agora=$(realpath "$2"); mkdir -p "$3"; saida=$(realpath "$3")
versao_base=$(tr -d '[:space:]' < "$base/versao.txt")
versao=$(tr -d '[:space:]' < "$agora/versao.txt")

# O jogo instalado já leu estes dois quando o pacote entra, então mudá-los num pacote não teria efeito.
for arquivo in project.godot atualizacao/atualizador.gd; do
	if ! cmp -s "$base/$arquivo" "$agora/$arquivo"; then
		echo "$arquivo mudou desde a $versao_base: esta versão precisa de um .apk novo. Veja docs/atualizacao.md." >&2
		exit 1
	fi
done

exportar() {  # pasta do jogo, arquivo de saída, opções do Godot
	local jogo=$1 arquivo=$2; shift 2
	"$GODOT" --headless --path "$jogo" --import > "$arquivo.log" 2>&1 || { tail -30 "$arquivo.log" >&2; return 1; }
	"$GODOT" --headless --path "$jogo" "$@" "$arquivo" ${PATCHES:+--patches "$PATCHES"} >> "$arquivo.log" 2>&1 || { tail -30 "$arquivo.log" >&2; return 1; }
	[ -s "$arquivo" ] || { echo "O Godot não criou $arquivo" >&2; tail -30 "$arquivo.log" >&2; return 1; }
}

exportar "$base" "$saida/base.pck" --export-pack Android
PATCHES="$saida/base.pck" exportar "$agora" "$saida/atualizacao.pck" --export-patch Android

# Antes de publicar, abre o jogo do .apk com o pacote por cima, chega até a vila e procura erro de código.
prova=$(mktemp -d); trap 'rm -rf "$prova"' EXIT
pasta="$prova/Godot/app_userdata/O Doutor da Vila/atualizacoes"
mkdir -p "$pasta"; cp "$saida/atualizacao.pck" "$pasta/nova.pck"
(cd "$prova" && XDG_DATA_HOME="$prova" timeout 300 "$GODOT" --headless --main-pack "$saida/base.pck" \
	--script "$agora/testes/jogar_atualizacao.gd" -- abre "$versao_base" "$versao") > "$saida/prova.log" 2>&1 || { cat "$saida/prova.log" >&2; exit 1; }
if grep -E "SCRIPT ERROR|Parse Error|Failed loading" "$saida/prova.log" >&2; then exit 1; fi

tamanho=$(stat -c %s "$saida/atualizacao.pck")
resumo=$(sha256sum "$saida/atualizacao.pck" | cut -d' ' -f1)
printf '{"versao":"%s","base":"%s","sha256":"%s","tamanho":%s}\n' "$versao" "$versao_base" "$resumo" "$tamanho" > "$saida/atualizacao.json"
cat "$saida/atualizacao.json"

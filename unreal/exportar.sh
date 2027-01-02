#!/usr/bin/env bash
# Exporta a vila e as pessoas do Godot para unreal/ODoutor/Content/Dados. Leva perto de um minuto.
# Precisa do godot no PATH e de uma janela: sem monitor, usa o xvfb-run.
set -euo pipefail
cd "$(dirname "$0")/../jogo"/*/
TELA=()
[ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ] || [ "$(uname)" != Linux ] || TELA=(xvfb-run -a)
"${TELA[@]}" godot --path . --fixed-fps 60 --rendering-method gl_compatibility --audio-driver Dummy --script ../../unreal/exportar_mundo.gd
# As frases e as gravações vão como estão: o C++ lê os mesmos arquivos que o Godot.
DADOS=../../unreal/ODoutor/Content/Dados
mkdir -p "$DADOS/som"
rm -rf "$DADOS/textos" "$DADOS/som/falas" "$DADOS/som/arquivos"
cp -r textos "$DADOS/textos"
cp -r som/falas som/arquivos "$DADOS/som/"
find "$DADOS" -name "*.import" -delete
echo "$(ls "$DADOS/som/falas" | wc -l) falas, $(ls "$DADOS/textos" | wc -l) arquivos de texto. Tudo em unreal/ODoutor/Content/Dados"

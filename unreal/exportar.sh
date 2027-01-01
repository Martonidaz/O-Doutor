#!/usr/bin/env bash
# Exporta a vila e as pessoas do Godot para unreal/ODoutor/Content/Dados. Leva uns 15 segundos.
# Precisa do godot no PATH e de uma janela: sem monitor, usa o xvfb-run.
set -euo pipefail
cd "$(dirname "$0")/../jogo"/*/
TELA=()
[ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ] || [ "$(uname)" != Linux ] || TELA=(xvfb-run -a)
"${TELA[@]}" godot --path . --fixed-fps 60 --rendering-method gl_compatibility --audio-driver Dummy --script ../../unreal/exportar_mundo.gd

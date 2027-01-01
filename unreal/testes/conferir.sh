#!/usr/bin/env bash
# Confere se as regras em C++ dão o mesmo que as do Godot. Não precisa do Unreal.
#   unreal/testes/conferir.sh          usa o clang++
#   CXX=g++ unreal/testes/conferir.sh  usa o g++
# Precisa de: python3, um compilador de C++20 e o godot no PATH. Leva cerca de um minuto e meio.
set -euo pipefail

RAIZ=$(cd "$(dirname "$0")/../.." && pwd)
JOGO=$(echo "$RAIZ"/jogo/*/)
FONTE=$RAIZ/unreal/ODoutor/Source/Regras
CXX=${CXX:-clang++}
OBRA=$(mktemp -d)
trap 'rm -rf "$OBRA"' EXIT
mkdir -p "$OBRA"/{regras,testes,espelho,jogador}

echo "1. O C++ foi escrito a partir do GDScript de agora?"
python3 "$RAIZ/ferramentas/gd_para_cpp.py" --confere

echo "2. Compilando com $CXX"
python3 "$RAIZ/ferramentas/gd_para_cpp.py" --testes "$OBRA/testes" "$JOGO"testes/testar{,_caminhos,_campo,_jogos,_posses}.gd | grep "frases puladas"
python3 "$RAIZ/ferramentas/gd_para_cpp.py" --testes "$OBRA/espelho" "$RAIZ/unreal/testes/espelho.gd" > /dev/null
# Uma fila só, quatro por vez, e os maiores primeiro. Os testes vão sem otimizar: são longos e rodam uma vez.
{
	for f in "$OBRA"/testes/*.cpp "$OBRA"/espelho/*.cpp; do echo "-O0 -I$(dirname "$f") $f ${f%.cpp}.o"; done
	for f in $(ls -S "$FONTE"/Private/*/*.cpp); do echo "-O1 -I. $f $OBRA/regras/$(basename "$f" .cpp).o"; done
} | xargs -P4 -L1 sh -c "$CXX -std=c++20 \$0 \$1 -I'$FONTE/Public' -c \$2 -o \$3"
"$CXX" -o "$OBRA/testar" "$OBRA"/regras/*.o "$OBRA"/testes/*.o
"$CXX" -o "$OBRA/espelhar" "$OBRA"/regras/*.o "$OBRA"/espelho/*.o

echo "3. Os testes do jogo, em C++"
"$OBRA/testar" "${JOGO%/}" "$OBRA/jogador" > "$OBRA/testes.txt" || { grep -v "^ok" "$OBRA/testes.txt"; exit 1; }
echo "   $(grep -c "^ok" "$OBRA/testes.txt") conferências certas"

echo "4. A mesma partida nos dois motores"
"$OBRA/espelhar" "${JOGO%/}" "$OBRA/jogador" > "$OBRA/cpp.txt" &
(cd "$JOGO" && godot --headless --path . --script "$RAIZ/unreal/testes/espelho.gd" > "$OBRA/godot.txt" 2> "$OBRA/godot.err")
wait $!
# O Godot abre com duas linhas de apresentação, e marca com & os textos curtos que guarda num lugar só.
tail -n +3 "$OBRA/godot.txt" | sed 's/&"/"/g' > "$OBRA/a"
grep -v "^Falhas: " "$OBRA/cpp.txt" > "$OBRA/b"
if grep -q "ERROR" "$OBRA/godot.err"; then
	grep -m3 -A2 "ERROR" "$OBRA/godot.err"
	exit 1
fi
if ! cmp -s "$OBRA/a" "$OBRA/b"; then
	diff "$OBRA/a" "$OBRA/b" | head -4 | cut -c1-600
	exit 1
fi
echo "   $(wc -l < "$OBRA/a") linhas iguais, letra por letra"

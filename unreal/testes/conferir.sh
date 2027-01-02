#!/usr/bin/env bash
# Confere se as regras em C++ dão o mesmo que as do Godot. Não precisa do Unreal.
#   unreal/testes/conferir.sh          usa o clang++
#   CXX=g++ unreal/testes/conferir.sh  usa o g++
# Precisa de: python3, um compilador de C++20 e o godot no PATH. Leva uns três minutos.
set -euo pipefail

RAIZ=$(cd "$(dirname "$0")/../.." && pwd)
JOGO=$(echo "$RAIZ"/jogo/*/)
FONTE=$RAIZ/unreal/ODoutor/Source/Regras
CXX=${CXX:-clang++}
OBRA=$(mktemp -d)
trap 'rm -rf "$OBRA"' EXIT
mkdir -p "$OBRA"/{regras,testes,espelho,telas,jogador}

echo "1. O C++ foi escrito a partir do GDScript de agora?"
python3 "$RAIZ/ferramentas/gd_para_cpp.py" --confere

echo "2. Compilando com $CXX"
python3 "$RAIZ/ferramentas/gd_para_cpp.py" --testes "$OBRA/testes" "$JOGO"testes/testar{,_caminhos,_campo,_jogos,_posses}.gd | grep "frases puladas"
python3 "$RAIZ/ferramentas/gd_para_cpp.py" --testes "$OBRA/espelho" "$RAIZ/unreal/testes/espelho.gd" > /dev/null
python3 "$RAIZ/ferramentas/gd_para_cpp.py" --testes "$OBRA/telas" "$RAIZ/unreal/testes/espelho_telas.gd" > /dev/null
python3 "$RAIZ/ferramentas/gd_para_cpp.py" --recortes "$OBRA/aldeia"
# Uma fila só, quatro por vez, e os maiores primeiro. Os testes vão sem otimizar: são longos e rodam uma vez.
{
	for f in "$OBRA"/testes/*.cpp "$OBRA"/espelho/*.cpp "$OBRA"/telas/*.cpp; do echo "-O0 -I$(dirname "$f") $f ${f%.cpp}.o"; done
	for f in $(ls -S "$FONTE"/Private/*/*.cpp); do echo "-O1 -I. $f $OBRA/regras/$(basename "$f" .cpp).o"; done
} | xargs -P4 -L1 sh -c "$CXX -std=c++20 \$0 \$1 -I'$FONTE/Public' -c \$2 -o \$3"
"$CXX" -o "$OBRA/testar" "$OBRA"/regras/*.o "$OBRA"/testes/*.o
"$CXX" -o "$OBRA/espelhar" "$OBRA"/regras/*.o "$OBRA"/espelho/*.o
"$CXX" -o "$OBRA/apertar" "$OBRA"/regras/*.o "$OBRA"/telas/*.o

echo "3. Os testes do jogo, em C++"
"$OBRA/testar" "${JOGO%/}" "$OBRA/jogador" > "$OBRA/testes.txt" || { grep -v "^ok" "$OBRA/testes.txt"; exit 1; }
echo "   $(grep -c "^ok" "$OBRA/testes.txt") conferências certas"

# Roda o mesmo roteiro nos dois motores e compara o que cada um escreveu.
comparar() {
	local programa=$1 roteiro=$2 saida=$OBRA/$1
	"$OBRA/$programa" "${JOGO%/}" "$OBRA/jogador" > "$saida.cpp.txt" 2> "$saida.cpp.err" &
	(cd "$JOGO" && ALDEIA="$OBRA/aldeia" godot --headless --path . --script "$RAIZ/unreal/testes/$roteiro.gd" > "$saida.godot.txt" 2> "$saida.godot.err")
	wait $! || { head -3 "$saida.cpp.err"; return 1; }
	# O Godot abre com duas linhas de apresentação, e marca com & os textos curtos que guarda num lugar só.
	tail -n +3 "$saida.godot.txt" | sed 's/&"/"/g' > "$saida.a"
	grep -v "^Falhas: " "$saida.cpp.txt" > "$saida.b"
	if grep "ERROR" "$saida.godot.err" | grep -vq "at exit"; then  # ao fechar, ele reclama do que o teste não soltou
		grep "ERROR" "$saida.godot.err" | grep -v "at exit" | head -3
		return 1
	fi
	if ! cmp -s "$saida.a" "$saida.b"; then
		diff "$saida.a" "$saida.b" | head -4 | cut -c1-600
		return 1
	fi
	echo "   $roteiro: $(wc -l < "$saida.a") linhas iguais, letra por letra"
}
echo "4. A mesma partida e os mesmos botões nos dois motores"
(cd "$JOGO" && SAIDA="$OBRA" godot --headless --path . --script "$RAIZ/unreal/testes/espelho_corpo.gd" > "$OBRA/corpos.txt" 2>&1) &
ESCULPE=$!
comparar apertar espelho_telas & TELAS=$!
comparar espelhar espelho
wait $TELAS
echo "5. Os mesmos corpos, sãos e doentes, ponto por ponto"
"$CXX" -std=c++20 -O1 -I"$FONTE/Public" "$RAIZ/unreal/testes/espelho_corpo.cpp" "$OBRA"/regras/*.o -o "$OBRA/corpos"
wait $ESCULPE || { tail -5 "$OBRA/corpos.txt"; exit 1; }
"$OBRA/corpos" "${JOGO%/}" "$OBRA/corpos.bin"

echo "6. Jogar pela porta que o Unreal usa"
DADOS=$RAIZ/unreal/ODoutor/Content/Dados
if [ -f "$DADOS/lugares.json" ]; then
	"$CXX" -std=c++20 -O1 -I"$FONTE/Public" "$RAIZ/unreal/testes/jogar.cpp" "$OBRA"/regras/*.o -o "$OBRA/jogar"
	mkdir "$OBRA/jogador2"
	"$OBRA/jogar" "$DADOS" "$OBRA/jogador2"
else
	echo "   pulado: rode unreal/exportar.sh antes"
fi

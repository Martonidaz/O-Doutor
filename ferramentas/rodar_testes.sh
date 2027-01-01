#!/usr/bin/env bash
# Roda os testes do jogo, vários ao mesmo tempo, e diz no fim quais falharam.
#   ferramentas/rodar_testes.sh                 todos
#   ferramentas/rodar_testes.sh testar jogar_rua  só estes, pelo nome do arquivo em testes/
#   PARTE=2/4 ferramentas/rodar_testes.sh       a segunda de quatro partes (o GitHub divide assim)
# GODOT é o caminho do Godot, e JUNTOS é quantos rodam ao mesmo tempo.
set -uo pipefail

export GODOT="${GODOT:-godot}"
JUNTOS="${JUNTOS:-$(nproc)}"
PARTE="${PARTE:-1/1}"
raiz=$(cd "$(dirname "$0")/.." && pwd)
cd "$(dirname "$(ls "$raiz"/jogo/*/project.godot)")"
export saidas
saidas=$(mktemp -d)

# Os testes gravam consultas no diário do repositório. No fim, ele volta a ser o que era.
diario="$raiz/dados/bronze/consultas.jsonl"
cp "$diario" "$saidas/diario"
trap 'cp "$saidas/diario" "$diario"; rm -rf "$saidas"' EXIT

nomes=("$@")
if [ ${#nomes[@]} -eq 0 ]; then
	for arquivo in testes/testar*.gd testes/tocar.gd testes/jogar*.gd; do
		nome=$(basename "$arquivo" .gd)
		case $nome in
			jogar_atualizacao) ;;  # precisa de um jogo exportado: ferramentas/testar_atualizacao.sh
			*) nomes+=("$nome") ;;
		esac
	done
fi
qual=${PARTE%/*} de=${PARTE#*/}
minhas=()
for i in "${!nomes[@]}"; do
	[ $((i % de + 1)) -eq "$qual" ] && minhas+=("${nomes[$i]}")
done

[ -d .godot/imported ] || "$GODOT" --headless --import > "$saidas/importar.txt" 2>&1 || { cat "$saidas/importar.txt"; exit 1; }

# Um teste passa quando sai com 0, diz "Falhas: 0" e não mostra nenhum erro de script.
# Cada um tem a sua pasta de partidas guardadas, para não mexer na do jogador nem na do vizinho.
um() {
	local nome=$1 saida="$saidas/$1.txt" antes=$SECONDS codigo=0 ritmo="--fixed-fps 60"
	[[ "$nome" != *junt[ao] ]] || ritmo=  # a rede corre no relógio de verdade
	XDG_DATA_HOME="$saidas/$nome" timeout "${LIMITE:-900}" "$GODOT" --headless --path . $ritmo --script "res://testes/$nome.gd" > "$saida" 2>&1 || codigo=$?
	if [ $codigo -eq 0 ] && grep -q '^Falhas: 0' "$saida" && ! grep -qE 'SCRIPT ERROR|Parse Error' "$saida"; then
		echo "ok      $nome ($((SECONDS - antes)) s)"
	else
		echo "FALHOU  $nome ($((SECONDS - antes)) s, código $codigo)"
		touch "$saidas/$nome.falhou"
	fi
}
export -f um
# Estes medem a rede no relógio de verdade: vão no fim, um de cada vez, para os vizinhos não os atrasarem.
SOZINHOS='jogar_junto|jogar_vila_junta'
printf '%s\n' "${minhas[@]}" | grep -vxE "$SOZINHOS" | xargs -r -P "$JUNTOS" -I{} bash -c 'um {}'
for nome in $(printf '%s\n' "${minhas[@]}" | grep -xE "$SOZINHOS"); do um "$nome"; done

falharam=("$saidas"/*.falhou)
if [ ! -e "${falharam[0]}" ]; then
	echo "Todos os ${#minhas[@]} passaram."
	exit 0
fi
for arquivo in "${falharam[@]}"; do
	nome=$(basename "$arquivo" .falhou)
	echo; echo "=== $nome"
	grep -nE -A4 'FALHOU|SCRIPT ERROR|Parse Error' "$saidas/$nome.txt" | head -60 || true
	tail -n 5 "$saidas/$nome.txt"
done
echo; echo "${#falharam[@]} de ${#minhas[@]} falharam."
exit 1

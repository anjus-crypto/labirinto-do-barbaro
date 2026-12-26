#!/bin/sh
# Roda todos os testes em partes ao mesmo tempo. Falha também se o Godot mostrar erro de script.
G="${GODOT:-/c/Users/Win 11/Downloads/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe}"
P="$(dirname "$0")/.."; T=$(mktemp -d); N=4; R=0
for i in $(seq 0 $N); do
	( "$G" --headless --path "$P" -s res://testes/run.gd -- --parte $i/$N "$@" >"$T/$i" 2>&1; echo "saida $?" >>"$T/$i" ) &
done
wait
for i in $(seq 0 $N); do
	E=$(grep -v "resources still in use" "$T/$i" | grep -A5 "ERROR\|FALHOU" | head -30)
	[ -n "$E" ] && { echo "$E"; R=1; }
	grep "vit\|certas" "$T/$i"
	grep -q "^saida 0" "$T/$i" || R=1
done
rm -r "$T"
[ $R = 0 ] && echo "TUDO CERTO" || echo "HOUVE FALHA"
exit $R

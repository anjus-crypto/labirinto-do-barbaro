#!/bin/sh
# Vários jogadores automáticos ao mesmo tempo. Uso: sh testes/macacos.sh [segundos] [primeira semente]
G="${GODOT:-/c/Users/Win 11/Downloads/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe}"
P="$(dirname "$0")/.."; T=$(mktemp -d); S=${1:-40}; I=${2:-1}
for i in $(seq $I $((I+5))); do
	timeout $((S+30)) "$G" --headless --fixed-fps 60 --path "$P" -s res://testes/macaco.gd -- --semente $i --segundos $S >"$T/$i" 2>&1 &
done
wait
grep -h "MACACO" "$T"/*
grep -h "MENUS" "$T"/* | sed 's/^MENUS //' | tr ',' '\n' | sed 's/^ //' | sort | uniq -c | sort -rn | awk '{$1="";printf "%s;",$0} END{print ""}'
grep -h -A2 "ERROR\|FALHOU" "$T"/* | grep -v "^--\|still in use\|core/io/resource" | sort | uniq -c | sort -rn | head -40
rm -r "$T"
for i in $(seq $I $((I+5))); do rm -rf "$APPDATA/Godot/app_userdata/Labirinto do Bárbaro/teste_$i"; done

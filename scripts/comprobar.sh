#!/usr/bin/env bash
# Comprueba el proyecto: tipos con luau-lsp y construcción con Rojo.
# Uso (desde la raíz del proyecto, en Git Bash): bash scripts/comprobar.sh
set -euo pipefail

TIPOS=".herramientas/globalTypes.d.luau"
URL_TIPOS="https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/1.53.0/scripts/globalTypes.d.luau"
# La versión de los tipos debe ser la misma que la de luau-lsp en rokit.toml.
mkdir -p .herramientas

# Los tipos de Roblox (Instance, Players, Vector3...) no vienen con luau-lsp:
# se descargan una vez y se guardan en .herramientas/ (ignorado por git).
if [ ! -f "$TIPOS" ]; then
	echo "Descargando tipos de Roblox..."
	curl -sSfL -o "$TIPOS" "$URL_TIPOS"
fi

# El sourcemap le dice a luau-lsp dónde termina cada archivo dentro del
# juego (por ejemplo, src/shared → ReplicatedStorage.Compartido).
rojo sourcemap default.project.json --output sourcemap.json

echo "== luau-lsp analyze =="
luau-lsp analyze --definitions="$TIPOS" --sourcemap=sourcemap.json src

echo "== rojo build =="
rojo build default.project.json --output .herramientas/prueba.rbxlx

echo "Todo bien: sin errores de tipos y el proyecto se construye."

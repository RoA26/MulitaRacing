#!/usr/bin/env bash
# Comprueba el proyecto: tipos con luau-lsp, pruebas con luau y construcción con Rojo.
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

echo "== requires en círculo =="
# Necesita Python; si no está, se avisa y se sigue.
if command -v python >/dev/null 2>&1; then
	python scripts/ciclos.py
else
	echo "(sin Python: no se revisaron los requires en círculo)"
fi

echo "== pruebas con luau =="
# El programa luau no conoce Vector3 ni Color3. Para que las pruebas usen los
# números REALES de la configuración, pegamos unos reemplazos arriba de cada
# módulo de configuración y guardamos la copia en .herramientas/pruebas/.
mkdir -p .herramientas/pruebas
for archivo in src/shared/Configuracion*.luau; do
	cat pruebas/reemplazos-roblox.luau "$archivo" > ".herramientas/pruebas/$(basename "$archivo")"
done
# Cada archivo pruebas/*.prueba.luau es una prueba; si una falla, se detiene todo.
for prueba in pruebas/*.prueba.luau; do
	luau "$prueba"
done

echo "== rojo build =="
rojo build default.project.json --output .herramientas/prueba.rbxlx

echo "Todo bien: sin errores de tipos, las pruebas pasan y el proyecto se construye."

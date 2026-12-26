# Busca requires en círculo entre los módulos (A requiere a B y B requiere a A).
# luau-lsp y rojo no lo detectan, y en Roblox falla recién al darle Play.
import glob
import os
import re
import sys

# La consola de Windows no siempre muestra bien las tildes: forzamos UTF-8.
sys.stdout.reconfigure(encoding="utf-8")

def grafo(carpeta, patron):
    g = {}
    for archivo in glob.glob(os.path.join(carpeta, "*.luau")):
        nombre = os.path.basename(archivo).split(".")[0]
        with open(archivo, encoding="utf-8") as f:
            g[nombre] = set(re.findall(patron, f.read()))
    return g

def buscar_ciclo(g):
    for inicio in g:
        pila = [(inicio, [inicio])]
        while pila:
            nodo, camino = pila.pop()
            for siguiente in g.get(nodo, ()):
                if siguiente == inicio:
                    return camino + [inicio]
                if siguiente in g and siguiente not in camino:
                    pila.append((siguiente, camino + [siguiente]))
    return None

hubo = False
for carpeta, patron in (
    ("src/server", r"require\((?:script\.Parent|Servidor)\.(\w+)\)"),
    ("src/shared", r"Compartido\.(\w+)\)"),
    ("src/client", r"require\(script\.Parent\.(\w+)\)"),
):
    ciclo = buscar_ciclo(grafo(carpeta, patron))
    if ciclo:
        print("Require en círculo en " + carpeta + ": " + " -> ".join(ciclo))
        hubo = True
if hubo:
    sys.exit(1)
print("Sin requires en círculo.")

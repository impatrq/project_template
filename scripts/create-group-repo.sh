#!/usr/bin/env bash
# Crea el repositorio de un grupo a partir de esta plantilla y lo deja configurado.
#
# Uso:
#   scripts/create-group-repo.sh <org/nombre-repo> [opciones de setup-repo.sh]
#
# Ejemplos:
#   scripts/create-group-repo.sh impatrq/7mo-grupo-1
#   scripts/create-group-repo.sh impatrq/7mo-grupo-2 --template-project 3
#
# Los alumnos no se invitan: forkean el repo y envían PRs desde su fork. Cuando un
# docente aprueba su primer PR y se mergea, promote-contributor.yml les da permiso
# de escritura para que puedan aprobar los PRs de sus compañeros.
#
# Variables de entorno:
#   TEMPLATE_REPO   Repo plantilla (por defecto: impatrq/project_template)
#   VISIBILITY      public | private | internal (por defecto: public; los rulesets en repos
#                   privados requieren GitHub Team/Pro, y los forks de repos privados
#                   tienen que estar habilitados en la organización)

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TEMPLATE_REPO="${TEMPLATE_REPO:-impatrq/project_template}"
VISIBILITY="${VISIBILITY:-public}"

[ $# -ge 1 ] && [ "${1#-}" = "$1" ] || { awk 'NR>1 && /^#/ {sub(/^# ?/, ""); print; next} NR>1 {exit}' "$0"; exit 1; }
REPO="$1"; shift

printf '\033[1;34m==>\033[0m Creando %s desde %s (%s)\n' "$REPO" "$TEMPLATE_REPO" "$VISIBILITY"
gh repo create "$REPO" --template "$TEMPLATE_REPO" "--$VISIBILITY" --clone=false

# La copia de los archivos de la plantilla es asíncrona: esperar a que main exista.
for i in $(seq 1 20); do
  gh api "repos/$REPO/branches/main" --silent 2>/dev/null && break
  [ "$i" = 20 ] && { echo "main no apareció en $REPO" >&2; exit 1; }
  sleep 2
done

"$SCRIPT_DIR/setup-repo.sh" "$@" "$REPO"

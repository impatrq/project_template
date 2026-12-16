#!/usr/bin/env bash
# Configura un repositorio creado a partir de esta plantilla:
#   1. Ajustes del repo (solo squash merge, título del PR como mensaje, borrar ramas al mergear)
#   2. Ruleset de protección de main (.github/rulesets/main.json)
#   3. Labels de .github/labels.json (borra los que trae GitHub por defecto)
#   4. Tablero Kanban en GitHub Projects, vinculado al repo
#   5. Verifica que exista el secret COLLABORATOR_TOKEN (para promote-contributor.yml)
#
# Uso:
#   scripts/setup-repo.sh [opciones] [owner/repo]
#
# Si no se indica owner/repo, se usa el repo del directorio actual.
#
# Opciones:
#   --project-title "Título"     Título del tablero (por defecto: "Kanban - <repo>")
#   --template-project N         Copiar el tablero N del owner (o --template-owner) en vez de crear uno vacío.
#                                Recomendado: copia vistas, columnas y automatizaciones.
#   --template-owner OWNER       Owner del tablero plantilla (por defecto: el owner del repo)
#   --skip-settings              No modificar los ajustes del repo
#   --skip-ruleset               No crear la protección de main
#   --skip-labels                No sincronizar labels
#   --keep-labels                Crear/actualizar labels sin borrar los que no están en labels.json
#   --skip-project               No crear el tablero
#
# Requisitos: gh (GitHub CLI) autenticado con permisos de admin sobre el repo, y jq.
#   Para el tablero hace falta el scope "project":  gh auth refresh -s project

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RULESET_FILE="$SCRIPT_DIR/../.github/rulesets/main.json"
LABELS_FILE="$SCRIPT_DIR/../.github/labels.json"

REPO=""
PROJECT_TITLE=""
TEMPLATE_PROJECT=""
TEMPLATE_OWNER=""
DO_SETTINGS=1
DO_RULESET=1
DO_LABELS=1
PRUNE_LABELS=1
DO_PROJECT=1

usage() { awk 'NR>1 && /^#/ {sub(/^# ?/, ""); print; next} NR>1 {exit}' "$0"; exit "${1:-0}"; }
info()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()    { printf '\033[1;32m ✓\033[0m %s\n' "$*"; }
warn()  { printf '\033[1;33m !\033[0m %s\n' "$*" >&2; }
die()   { printf '\033[1;31m ✗\033[0m %s\n' "$*" >&2; exit 1; }

while [ $# -gt 0 ]; do
  case "$1" in
    --project-title)    PROJECT_TITLE="$2"; shift 2 ;;
    --template-project) TEMPLATE_PROJECT="$2"; shift 2 ;;
    --template-owner)   TEMPLATE_OWNER="$2"; shift 2 ;;
    --skip-settings)    DO_SETTINGS=0; shift ;;
    --skip-ruleset)     DO_RULESET=0; shift ;;
    --skip-labels)      DO_LABELS=0; shift ;;
    --keep-labels)      PRUNE_LABELS=0; shift ;;
    --skip-project)     DO_PROJECT=0; shift ;;
    -h|--help)          usage 0 ;;
    -*)                 warn "Opción desconocida: $1"; usage 1 ;;
    *)                  REPO="$1"; shift ;;
  esac
done

command -v gh >/dev/null || die "Falta GitHub CLI (gh): https://cli.github.com"
gh auth status >/dev/null 2>&1 || die "gh no está autenticado. Ejecutá: gh auth login"

if [ -z "$REPO" ]; then
  REPO="$(gh repo view --json nameWithOwner --jq .nameWithOwner)" || die "No se pudo detectar el repo. Pasalo como owner/repo."
fi
OWNER="${REPO%%/*}"
NAME="${REPO##*/}"
PROJECT_TITLE="${PROJECT_TITLE:-Kanban - $NAME}"
TEMPLATE_OWNER="${TEMPLATE_OWNER:-$OWNER}"

info "Configurando $REPO"

# ---------------------------------------------------------------------------
# 1. Ajustes del repo
# ---------------------------------------------------------------------------
if [ "$DO_SETTINGS" = 1 ]; then
  info "Ajustes del repo"
  gh api -X PATCH "repos/$REPO" --silent \
    -F has_issues=true \
    -F has_projects=true \
    -F allow_squash_merge=true \
    -F allow_merge_commit=false \
    -F allow_rebase_merge=false \
    -F delete_branch_on_merge=true \
    -F allow_update_branch=true \
    -f squash_merge_commit_title=PR_TITLE \
    -f squash_merge_commit_message=PR_BODY
  ok "Solo squash merge (el título del PR queda como commit en main), borrar ramas al mergear"
fi

# ---------------------------------------------------------------------------
# 2. Protección de main
# ---------------------------------------------------------------------------
if [ "$DO_RULESET" = 1 ]; then
  info "Protección de main"
  [ -f "$RULESET_FILE" ] || die "No se encontró $RULESET_FILE"
  RULESET_NAME="$(sed -n 's/^  "name": "\(.*\)",$/\1/p' "$RULESET_FILE")"
  EXISTING_ID="$(gh api "repos/$REPO/rulesets" --jq ".[] | select(.name == \"$RULESET_NAME\") | .id" 2>/dev/null || true)"
  if [ -n "$EXISTING_ID" ]; then
    gh api -X PUT "repos/$REPO/rulesets/$EXISTING_ID" --input "$RULESET_FILE" --silent \
      && ok "Ruleset \"$RULESET_NAME\" actualizado" \
      || warn "No se pudo actualizar el ruleset"
  else
    if gh api -X POST "repos/$REPO/rulesets" --input "$RULESET_FILE" --silent; then
      ok "Ruleset \"$RULESET_NAME\" creado: PR obligatorio, 1 aprobación, check de convenciones requerido"
    else
      warn "No se pudo crear el ruleset. En repos privados hace falta GitHub Team/Pro (gratis con GitHub Education)."
    fi
  fi
fi

# ---------------------------------------------------------------------------
# 3. Labels
# ---------------------------------------------------------------------------
if [ "$DO_LABELS" = 1 ]; then
  info "Labels"
  command -v jq >/dev/null || die "Falta jq (brew install jq / apt install jq)"
  [ -f "$LABELS_FILE" ] || die "No se encontró $LABELS_FILE"

  # gh label create --force crea el label o actualiza color y descripción si ya existe.
  CREATED=0
  while IFS=$'\t' read -r name color description; do
    gh label create "$name" -R "$REPO" --color "$color" --description "$description" --force >/dev/null </dev/null
    CREATED=$((CREATED + 1))
  done < <(jq -r '.[] | [.name, .color, (.description // "")] | @tsv' "$LABELS_FILE")
  ok "$CREATED labels creados o actualizados"

  if [ "$PRUNE_LABELS" = 1 ]; then
    WANTED="$(jq -r '.[].name' "$LABELS_FILE")"
    DELETED=0
    while IFS= read -r name; do
      if ! printf '%s\n' "$WANTED" | grep -Fqx -- "$name"; then
        gh label delete "$name" -R "$REPO" --yes >/dev/null </dev/null
        DELETED=$((DELETED + 1))
      fi
    done < <(gh label list -R "$REPO" --limit 500 --json name --jq '.[].name')
    ok "$DELETED labels que no estaban en labels.json borrados"
  fi
fi

# ---------------------------------------------------------------------------
# 4. Tablero Kanban
# ---------------------------------------------------------------------------
if [ "$DO_PROJECT" = 1 ]; then
  info "Tablero Kanban"
  if ! gh auth status 2>&1 | grep -q "'project'"; then
    warn "El token de gh no tiene el scope 'project'. Ejecutá: gh auth refresh -s project"
    warn "Se omite la creación del tablero."
  else
    NUMBER="$(gh project list --owner "$OWNER" --format json --limit 200 \
      --jq ".projects[] | select(.title == \"$PROJECT_TITLE\") | .number" | head -n1)"

    if [ -n "$NUMBER" ]; then
      ok "Ya existe el tablero \"$PROJECT_TITLE\" (#$NUMBER)"
    elif [ -n "$TEMPLATE_PROJECT" ]; then
      NUMBER="$(gh project copy "$TEMPLATE_PROJECT" --source-owner "$TEMPLATE_OWNER" \
        --target-owner "$OWNER" --title "$PROJECT_TITLE" --format json --jq .number)"
      ok "Tablero copiado de $TEMPLATE_OWNER/#$TEMPLATE_PROJECT → #$NUMBER"
    else
      NUMBER="$(gh project create --owner "$OWNER" --title "$PROJECT_TITLE" --format json --jq .number)"
      ok "Tablero creado (#$NUMBER)"

      # Reemplazar las columnas por defecto (Todo / In Progress / Done) por las del curso.
      FIELD_ID="$(gh project field-list "$NUMBER" --owner "$OWNER" --format json \
        --jq '.fields[] | select(.name == "Status") | .id')"
      if [ -n "$FIELD_ID" ] && gh api graphql --silent -f fieldId="$FIELD_ID" -f query='
        mutation($fieldId: ID!) {
          updateProjectV2Field(input: {
            fieldId: $fieldId
            singleSelectOptions: [
              { name: "Backlog",     color: GRAY,   description: "Ideas y tareas sin priorizar" }
              { name: "Por hacer",   color: BLUE,   description: "Priorizado para esta etapa" }
              { name: "En progreso", color: YELLOW, description: "Alguien está trabajando en esto" }
              { name: "En revisión", color: PURPLE, description: "PR abierto, esperando aprobación" }
              { name: "Hecho",       color: GREEN,  description: "Mergeado o terminado" }
            ]
          }) { projectV2Field { ... on ProjectV2SingleSelectField { id } } }
        }' 2>/dev/null; then
        ok "Columnas: Backlog → Por hacer → En progreso → En revisión → Hecho"
      else
        warn "No se pudieron cambiar las columnas; quedan las de GitHub (Todo / In Progress / Done)."
      fi
      warn "La API no permite crear vistas: abrí el tablero y cambiá la vista a 'Board' (o usá --template-project)."
    fi

    gh project link "$NUMBER" --owner "$OWNER" --repo "$REPO" >/dev/null 2>&1 \
      && ok "Tablero vinculado a $REPO" \
      || warn "No se pudo vincular el tablero al repo (puede que ya lo esté)"
    URL="$(gh project view "$NUMBER" --owner "$OWNER" --format json --jq .url)"
    ok "Tablero: $URL"
  fi
fi

# ---------------------------------------------------------------------------
# 5. Secret para dar permisos a los alumnos tras su primer PR
# ---------------------------------------------------------------------------
info "Secret COLLABORATOR_TOKEN"
if { gh api "repos/$REPO/actions/organization-secrets" --jq '.secrets[].name' 2>/dev/null
     gh api "repos/$REPO/actions/secrets" --jq '.secrets[].name' 2>/dev/null; } | grep -qx COLLABORATOR_TOKEN; then
  ok "Disponible: los alumnos reciben permisos al mergearse su primer PR aprobado por un docente"
else
  warn "No se encontró COLLABORATOR_TOKEN (ni en la organización ni en el repo)."
  warn "Sin él, promote-contributor.yml no puede dar permisos a los alumnos. Ver docs/plantilla.md."
fi

info "Listo: https://github.com/$REPO"

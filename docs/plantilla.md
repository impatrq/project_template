# Plantilla de proyectos: guía para docentes

Este repositorio es la plantilla para los proyectos de 7mo. Al crear un repo a partir de ella, cada grupo recibe:

| Qué | Dónde |
|---|---|
| Plantilla de PR con checklist | `.github/pull_request_template.md` |
| Plantillas de issues (bug y feature) | `.github/ISSUE_TEMPLATE/` |
| Bot que valida cada PR y asigna labels de área | `.github/workflows/pr-checks.yml` |
| Bot que da permisos tras el primer PR aprobado | `.github/workflows/promote-contributor.yml` |
| Labels (área, tipo, prioridad, estado) | `.github/labels.json` (los crea el script) |
| Protección de `main` | `.github/rulesets/main.json` (la aplica el script) |
| Hook local de commits | `.githooks/commit-msg` |
| Tablero Kanban | lo crea el script |
| README, CONTRIBUTING y `.gitignore` | raíz del repo |

## Cómo trabajan los alumnos

1. El docente crea el repo del grupo en la organización con `scripts/create-group-repo.sh`.
2. Cada alumno hace un **fork**, trabaja en su fork y abre PRs hacia el repo del grupo.
3. Al principio ningún alumno tiene permisos en el repo del grupo. GitHub solo cuenta las aprobaciones de quien tiene permiso de escritura, así que **el primer PR de cada alumno lo tiene que aprobar un docente**.
4. Cuando ese PR se mergea, `promote-contributor.yml` invita al alumno como colaborador con permiso `write`. Cuando acepta la invitación, sus aprobaciones cuentan para mergear los PRs de sus compañeros, y puede mover tarjetas en el tablero.
5. El alumno sigue trabajando desde su fork. Con permiso `write` también podría pushear ramas al repo del grupo, pero `main` sigue protegida: todo entra por PR, con aprobación y con el check del bot en verde.

El permiso se otorga solo si el PR mergeado tiene una aprobación de un admin o maintainer del repo. Si a un alumno nuevo le aprueba el primer PR un compañero, el PR se mergea igual, pero el bot no le da permisos y le avisa en un comentario.

## Qué no se copia desde la plantilla

GitHub copia los **archivos** de una plantilla, pero no la configuración. Labels, protección de ramas, ajustes de merge y tableros hay que crearlos en cada repo. Para eso está `scripts/setup-repo.sh`, que `create-group-repo.sh` ejecuta solo.

## Preparación (una sola vez)

1. **Marcar este repo como plantilla:**
   ```bash
   gh repo edit impatrq/project_template --template
   ```

2. **Instalar las herramientas** y darle a `gh` permiso sobre los tableros:
   ```bash
   brew install gh jq
   gh auth login
   gh auth refresh -s project
   ```

3. **Crear el token para dar permisos a los alumnos.** El `GITHUB_TOKEN` de Actions no puede agregar colaboradores, así que `promote-contributor.yml` usa un token de un docente:
   - Si la organización no los permite todavía, habilitar los tokens fine-grained en *Organization settings → Personal access tokens*.
   - En la cuenta del docente: *Settings → Developer settings → Personal access tokens → Fine-grained tokens → Generate new token*.
     - **Resource owner:** `impatrq`.
     - **Repository access:** *All repositories*.
     - **Permissions → Repository → Administration:** *Read and write*.
     - **Expiration:** hasta fin del ciclo lectivo. Anotá la fecha para renovarlo.
   - Guardarlo como secret de la organización, disponible para todos los repos:
     ```bash
     gh secret set COLLABORATOR_TOKEN --org impatrq --visibility all
     ```
   Las invitaciones salen a nombre del docente dueño del token. Si esa persona deja la organización, el token deja de funcionar y hay que crear otro.

   **¿Sirve para los repos que se creen después?** Sí, si se cumplen estas condiciones:
   - El token tiene *All repositories*. Esa opción incluye los repos que se creen más adelante en `impatrq`. Con *Only select repositories* habría que editar el token cada vez que se crea un grupo.
   - El secret tiene `--visibility all`, así está disponible en todos los repos de la organización, también los nuevos. Con `--visibility selected` habría que agregar cada repo a mano.
   - Quien crea el token es admin de los repos, porque el token nunca puede hacer más que su dueño. Lo más simple es que lo cree un **owner de la organización**, que es admin de todos los repos. Si lo crea un docente que no es owner, funciona solo en los repos que esa persona creó con el script.
   - Si la organización exige aprobar los tokens fine-grained, un owner lo aprueba una vez y la aprobación vale para todos los repos.
   - Cuando el token vence, la promoción deja de funcionar en todos los repos a la vez: `promote-contributor.yml` falla en Actions y ningún alumno recibe permisos. Para renovarlo, creá un token nuevo y volvé a ejecutar `gh secret set COLLABORATOR_TOKEN --org impatrq --visibility all`.

4. **(Recomendado) Crear un tablero plantilla** en la organización, porque la API de GitHub no permite crear vistas:
   - Crear un Project en la org, por ejemplo "Plantilla Kanban 7mo".
   - Vista **Board**, agrupada por **Status**, con las columnas `Backlog`, `Por hacer`, `En progreso`, `En revisión` y `Hecho`.
   - En **Workflows** del Project, activar:
     - *Auto-add to project*: issues y PRs del repo.
     - *Item closed* y *Pull request merged*: mover a `Hecho`.
   - Anotar su número (está en la URL: `.../projects/3` → `3`).

   Al copiarlo con `--template-project`, el tablero nuevo conserva vistas, columnas y workflows. El workflow *Auto-add* hay que revisarlo después de copiar, porque apunta a un repo.

## Crear el repo de un grupo

```bash
scripts/create-group-repo.sh impatrq/7mo-grupo-1 --template-project 3
```

El script crea el repo (público por defecto) desde esta plantilla y ejecuta `setup-repo.sh`, que:

- Deja solo **Squash and merge**, usando el título del PR como commit, y borra las ramas al mergear.
- Crea el ruleset **Proteger main**:
  - No se puede pushear directo ni borrar `main`, y todo entra por PR con 1 aprobación.
  - La aprobación tiene que ser de alguien distinto de quien hizo el último push.
  - Hay que resolver las conversaciones y el check del bot tiene que pasar.
  - **Los admins de la organización y del repo están exceptuados**: pueden pushear directo a `main` o mergear sin aprobación.
- Crea los labels de `labels.json` y borra los que trae GitHub por defecto. Con `--keep-labels` no borra ninguno.
- Crea (o copia) el tablero Kanban y lo vincula al repo.
- Verifica que el secret `COLLABORATOR_TOKEN` esté disponible.

Después, compartí el link del repo con el grupo para que hagan el fork.

Para un repo que ya existe, o para volver a aplicar la configuración (por ejemplo, después de cambiar `labels.json` o el ruleset):

```bash
scripts/setup-repo.sh impatrq/7mo-grupo-1
scripts/setup-repo.sh --help   # todas las opciones
```

El script se puede ejecutar más de una vez: actualiza el ruleset y los labels, y no duplica el tablero.

## Qué valida el bot en cada PR

| Chequeo | Regla |
|---|---|
| Rama | `<tipo>/<autor>/<cambio>`, en minúsculas y con guiones. Si no cumple, **cierra el PR** (`CLOSE_ON_INVALID_BRANCH`). |
| Título del PR | Conventional Commits, hasta 100 caracteres, sin punto final. |
| Descripción | Secciones *Descripción*, *Issue relacionado* y *¿Cómo se probó?* completas, al menos un *Tipo de cambio* marcado y todo el *Checklist* tildado. |
| Commits | Todos en Conventional Commits (Angular). Se ignoran los merges y los `Revert "..."` de GitHub. |
| Labels | Al menos uno que empiece con `area: `. El bot lo asigna solo según las carpetas que toca el PR o el alcance del título (`AREA_RULES`), porque desde un fork sin permisos no se pueden poner labels. Si no detecta ninguna área, un docente puede agregar el label a mano y el chequeo se vuelve a ejecutar. |
| Archivos protegidos | No puede modificar nada en `.github/` (`PROTECTED_PATHS`). Si lo hace, **cierra el PR** (`CLOSE_ON_PROTECTED_CHANGES`). Los admins y maintainers del repo están exceptuados. |

Si algo falla, el bot publica un único comentario (que actualiza en cada ejecución) con la lista de problemas, agrega el label `no cumple convenciones` y deja el check en rojo. Como el check es requerido por el ruleset, el PR no se puede mergear. Cuando todo pasa, el comentario cambia a ✅ y el label se quita. En el primer PR de cada alumno, el comentario también avisa que lo tiene que aprobar un docente.

Los PRs de bots (Dependabot, etc.) no se validan.

Las opciones están al principio de `pr-checks.yml`, en `env:`.

## Seguridad

- Los dos workflows usan `pull_request_target`, así que siempre se ejecuta la versión que está en `main`, aunque el PR la modifique. Por eso un alumno no puede desactivar los chequeos desde su fork.
- Ninguno de los dos hace checkout ni ejecuta código del PR, que es la condición para que `pull_request_target` sea seguro con PRs de forks.
- `COLLABORATOR_TOKEN` solo se usa en `promote-contributor.yml`, después de que el PR se mergeó.

## Limitaciones

- **Rulesets en repos privados**: requieren GitHub Team o Pro. Las organizaciones educativas lo tienen gratis con [GitHub Education](https://education.github.com/). En repos públicos funcionan siempre. Además, para forkear un repo privado hay que habilitar los forks de repos privados en la organización.
- **El permiso se da al mergear, no al aprobar**: los eventos de review en PRs desde forks no reciben secrets, así que no se puede invitar al alumno en el momento de la aprobación.
- **Un alumno ya promovido puede aprobar el primer PR de otro**: GitHub no permite exigir que la primera aprobación sea de un docente. El PR se mergea, pero el autor no recibe permisos hasta que un docente le apruebe uno.
- **Invitaciones pendientes**: el alumno tiene que aceptar la invitación (por mail o en `https://github.com/<org>/<repo>/invitations`). Hasta entonces, sus aprobaciones no cuentan.
- **Tablero sin plantilla**: si no se usa `--template-project`, el tablero se crea con la vista de tabla. Hay que cambiarla a *Board* a mano.

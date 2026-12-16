# Cómo trabajar en este repositorio

Trabajás en **tu fork** del repositorio y enviás los cambios con un **Pull Request (PR)** al repo del grupo. Todo cambio llega a `main` con un PR aprobado por otra persona. Nadie puede pushear directo a `main`.

**Tu primer PR lo revisa un docente.** Cuando se aprueba y se mergea, recibís una invitación como colaborador. Aceptala: a partir de ahí podés revisar y aprobar los PRs de tus compañeros y mover tarjetas en el tablero.

Un bot revisa cada PR. Si algo no cumple estas convenciones, comenta qué corregir, le pone el label `no cumple convenciones` y no deja mergear hasta que esté resuelto.

> **No modifiques nada dentro de `.github/`.** Ahí están las plantillas y automatizaciones del repo, y solo las pueden cambiar los docentes. Si un PR toca esos archivos, el bot lo cierra. Si necesitás un cambio, pedilo en un issue.

## Preparación (una sola vez)

1. En la página del repo del grupo, tocá **Fork** para crear tu copia en tu cuenta.
2. Cloná tu fork y agregá el repo del grupo como `upstream`:
   ```bash
   git clone https://github.com/<tu-usuario>/<repo>.git
   cd <repo>
   git remote add upstream https://github.com/<organizacion>/<repo>.git
   git config core.hooksPath .githooks
   ```

`origin` es tu fork (donde pusheás) y `upstream` es el repo del grupo (de donde traés los cambios de los demás).

## Flujo de trabajo

1. Tomá un issue del tablero (o creá uno). Si ya tenés permisos, movelo a **En progreso**.
2. Traé lo último de `upstream` y creá tu rama a partir de ahí:
   ```bash
   git fetch upstream
   git switch -c feat/jperez/sensor-temperatura upstream/main
   ```
3. Trabajá y hacé commits chicos con mensajes convencionales.
4. Subí la rama a tu fork:
   ```bash
   git push -u origin HEAD
   ```
5. En GitHub, abrí el PR desde tu fork hacia `main` del repo del grupo. Completá la plantilla y pedí revisión.
6. Cuando el PR tiene aprobación y el check del bot está en verde, se mergea con **Squash and merge**.

Si `main` avanzó mientras trabajabas, actualizá tu rama:

```bash
git fetch upstream
git rebase upstream/main
git push --force-with-lease
```

## Nombre de las ramas

```
<tipo>/<autor>/<cambio>
```

- **tipo**: uno de los tipos de commit de la tabla de abajo.
- **autor**: tu usuario de GitHub o apellido, en minúsculas.
- **cambio**: descripción corta en minúsculas, con palabras separadas por guiones.

| ✅ Bien | ❌ Mal |
|---|---|
| `feat/jperez/sensor-temperatura` | `sensor` |
| `fix/mgomez/footprint-regulador` | `feat/sensor-temperatura` (falta el autor) |
| `docs/lrodriguez/manual-usuario` | `Feat/JPerez/Sensor_Temperatura` |

> Si abrís un PR con una rama mal nombrada, el bot lo cierra. Creá una rama nueva con el nombre correcto y abrí otro PR.

## Mensajes de commit

Usamos [Conventional Commits](https://www.conventionalcommits.org/es/v1.0.0/) con los tipos de Angular:

```
<tipo>(<alcance opcional>): <descripción en imperativo, sin punto final>
```

| Tipo | Cuándo usarlo |
|---|---|
| `feat` | Nueva funcionalidad |
| `fix` | Corrección de un error |
| `docs` | Solo documentación |
| `style` | Formato, espacios, sin cambio de lógica |
| `refactor` | Reorganizar código sin cambiar el comportamiento |
| `perf` | Mejora de rendimiento |
| `test` | Agregar o corregir pruebas |
| `build` | Sistema de compilación, dependencias, BOM |
| `ci` | Automatizaciones (GitHub Actions) |
| `chore` | Tareas de mantenimiento que no entran en otro tipo |
| `revert` | Revertir un commit anterior |

El **alcance** es opcional e indica la parte del proyecto: `hardware`, `firmware`, `software`, `mecanica`, `docs`, etc.

Ejemplos:

```
feat(firmware): agregar lectura del sensor de temperatura
fix(hardware): corregir footprint del regulador de 3.3 V
docs: agregar diagrama de bloques al README
refactor(software)!: cambiar el formato de los mensajes seriales
```

El `!` indica un cambio incompatible con lo anterior.

El **título del PR** sigue el mismo formato, porque al mergear con squash queda como el commit en `main`.

### Validar los commits en tu computadora

Para que git rechace un mensaje inválido antes de que llegue al PR, ejecutá esto una vez en tu clon:

```bash
git config core.hooksPath .githooks
```

### Corregir commits ya hechos

```bash
# El último commit
git commit --amend -m "feat(firmware): mensaje correcto"
git push --force-with-lease

# Varios commits: cambiá "pick" por "reword" en los que quieras corregir
git rebase -i upstream/main
git push --force-with-lease
```

## Labels

Cada PR necesita al menos un label de **área**. El bot los asigna solo según las carpetas que modifica el PR (`hardware/`, `firmware/`, `software/`, `docs/`, ...) o el alcance del título: `feat(firmware): ...` → `area: firmware`. Si no puede detectarlo, usá un alcance en el título.

| Label | Para |
|---|---|
| `area: hardware` | Esquemáticos, PCB, BOM |
| `area: firmware` | Código del microcontrolador |
| `area: software` | Aplicaciones de PC, web, móvil |
| `area: mecánica` | Gabinete, piezas 3D |
| `area: testing` | Pruebas y mediciones |
| `area: documentación` | README, informes, manuales |
| `area: ci/infra` | Automatizaciones y herramientas |

También hay labels de **tipo** (`tipo: bug`, `tipo: feature`, ...), de **prioridad** (`prioridad: alta`, ...) y de estado (`bloqueado`, `necesita ayuda`) para organizar los issues.

## Tablero Kanban

El tablero del proyecto (pestaña **Projects** del repo) tiene estas columnas:

**Backlog** → **Por hacer** → **En progreso** → **En revisión** → **Hecho**

- Cada tarea es un issue. Si no hay issue, no está en el tablero.
- Para mover tarjetas necesitás permisos de colaborador, que recibís con tu primer PR aprobado.
- Movés tu tarea a **En progreso** cuando empezás y a **En revisión** cuando abrís el PR.
- Escribí `Closes #N` en el PR para que el issue se cierre al mergear.

# Nombre del proyecto

> Una oración que explique qué hace el proyecto.

**Grupo:** N · **Curso:** 7mo · **Año:** 2027

| Integrante | Usuario de GitHub | Rol |
|---|---|---|
| Nombre Apellido | @usuario | Hardware |
| Nombre Apellido | @usuario | Firmware |
| Nombre Apellido | @usuario | Software |

## Descripción

¿Qué problema resuelve el proyecto? ¿Para quién es? ¿Cómo funciona, a grandes rasgos?

<!-- Agregá un diagrama en bloques o una foto del prototipo: ![Diagrama en bloques](docs/diagrama-bloques.png) -->

## Estructura del repositorio

```
├── hardware/   Esquemáticos, PCB, BOM, archivos de fabricación
├── firmware/   Código del microcontrolador
├── software/   Aplicaciones de PC, web o móvil
├── docs/       Informes, diagramas, hojas de datos, fotos
└── .github/    Plantillas y automatizaciones del repositorio
```

## Cómo empezar

### Requisitos

- Herramientas y versiones necesarias (KiCad 9, PlatformIO, Python 3.12, ...)

### Compilar y cargar el firmware

```bash
# Comandos para compilar y cargar
```

### Ejecutar el software

```bash
# Comandos para instalar dependencias y ejecutar
```

## Cómo contribuir

Antes de tu primer cambio, leé [CONTRIBUTING.md](CONTRIBUTING.md): explica cómo nombrar ramas, escribir commits y abrir Pull Requests. En resumen:

- Hacé un fork del repo, trabajá en tu fork y abrí PRs hacia este repo
- Rama: `<tipo>/<autor>/<cambio>`, por ejemplo `feat/jperez/sensor-temperatura`
- Commits y título del PR: `feat(firmware): agregar lectura del sensor`
- Todo cambio entra a `main` por PR, con al menos una aprobación
- Tu primer PR lo revisa un docente. Cuando se mergea, recibís permisos para aprobar los PRs de tus compañeros

Las tareas se organizan en el tablero Kanban de la pestaña **Projects**.

---

<sub>Repositorio creado a partir de la [plantilla de proyectos](docs/plantilla.md).</sub>

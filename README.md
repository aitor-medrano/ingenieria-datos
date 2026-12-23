# Curso de ingeniería de datos para profesorado

Sitio del curso, hecho con [Zensical](https://zensical.org/) 0.1.7.

## Probarlo en local

Hace falta Python 3.11 o superior.

En Windows (PowerShell):

```powershell
python -m venv .venv
.venv\Scripts\Activate.ps1
pip install -r requirements.txt
zensical serve
```

En Linux o macOS:

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
zensical serve
```

Abre <http://localhost:8000>. Al guardar un fichero de `docs/`, la página se recarga sola.

Para generar el sitio en `site/` y detenerse si hay avisos (enlaces rotos, páginas fuera del menú):

```bash
zensical build --strict
```

## Estructura

```text
zensical.toml          configuración y menú (nav)
docs/index.md          página de inicio
docs/sesiones/         una página por sesión (sesion-01.md … sesion-10.md)
.github/workflows/     publicación en GitHub Pages al hacer push a main
```

Para cambiar el título de una sesión, cámbialo en su página y en `nav` de `zensical.toml`. Los nombres de fichero llevan solo el número, así que no hace falta renombrarlos.

## Publicarlo

1. Crea el repositorio en GitHub y sube el contenido de esta carpeta.
2. En Settings › Pages, elige GitHub Actions como origen.
3. Ajusta `site_url` en `zensical.toml` a la URL final.

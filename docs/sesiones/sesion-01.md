---
title: "Sesión 1. Stack, ciclo de vida y formatos"
description: "Puesta en marcha del stack Docker, ciclo de vida del dato y formatos: de un CSV con datos personales a Parquet y JSON"
---

# Sesión 1. Stack, ciclo de vida y formatos

Semana 1 · 3 h

En esta sesión dejamos el entorno funcionando en todos los equipos, situamos cada herramienta del curso en el ciclo de vida del dato y comprobamos con nuestros propios ficheros por qué el formato importa.

## Objetivos

Al terminar la sesión, serás capaz de:

- Arrancar, comprobar, parar y reiniciar una receta del stack, y resolver los fallos más habituales.
- Situar cada herramienta del curso en una fase del ciclo de vida del dato.
- Explicar la diferencia entre ETL y ELT.
- Elegir entre CSV, JSON y Parquet según el uso que se le vaya a dar al dato.
- Leer y escribir esos formatos con DuckDB desde Python, seudonimizando los datos personales.

## Plan de la sesión

| Tiempo | Qué hacemos |
| --- | --- |
| 15 min | Presentación del curso y de los participantes |
| 45 min | Stack Docker: recetas, prueba de humo y fallos típicos |
| 35 min | Ciclo de vida del dato, ETL frente a ELT y arquitecturas |
| 15 min | Pausa |
| 30 min | Formatos: filas frente a columnas, Parquet y compresión |
| 35 min | Actividad |
| 5 min | Cierre y trabajo hasta la próxima sesión |

## Ideas clave

1. El stack no se arranca entero. Cada sesión usa una receta, que levanta solo los contenedores necesarios.
2. `stop` conserva los contenedores, `down` los elimina pero conserva los datos, y `down -v` borra también los datos.
3. El dato pasa por generación, almacenamiento, ingesta, transformación y explotación. Cada herramienta del curso resuelve una parte.
4. En ELT cargamos primero el dato en crudo y lo transformamos después, dentro del motor analítico. Es el enfoque de todo el curso.
5. Un único equipo basta para la mayoría de los volúmenes con los que trabajan las empresas. Distribuir es una decisión, no el punto de partida.
6. CSV y JSON sirven para intercambiar datos. Parquet sirve para analizarlos: guarda el esquema, comprime por columnas y permite leer solo lo necesario.
7. Seudonimizar no es anonimizar. Si alguien puede reconstruir la correspondencia, el dato sigue siendo personal.

## Antes de empezar

Necesitas el [stack del curso](https://aitor-medrano.github.io/iabd/de/stack-docker-de.html#obtener-el-stack) clonado y las imágenes descargadas. La primera vez puede tardar varios minutos, así que conviene hacerlo antes de la sesión.

```bash
git clone https://github.com/aitor-medrano/iabd-docker-stack.git
cd iabd-docker-stack
docker compose --profile fuentes up -d
```

Comprobamos que todo responde. Cada paso debe mostrar `[OK]`:

```bash
docker compose exec lab python /workspace/smoke/fuentes.py
```

Ya podemos abrir JupyterLab en <http://localhost:8888>.

## Qué leer

| Apuntes | En la sesión | Para profundizar |
| --- | --- | --- |
| [Stack Docker](https://aitor-medrano.github.io/iabd/de/stack-docker-de.html) | [Recetas](https://aitor-medrano.github.io/iabd/de/stack-docker-de.html#recetas) y [pruebas de humo](https://aitor-medrano.github.io/iabd/de/stack-docker-de.html#pruebas-de-humo) | [Los contenedores](https://aitor-medrano.github.io/iabd/de/stack-docker-de.html#los-contenedores) |
| [Ciclo de vida del dato](https://aitor-medrano.github.io/iabd/de/ciclo.html) | [Fases](https://aitor-medrano.github.io/iabd/de/ciclo.html#fases-del-ciclo-de-vida), [ETL vs ELT](https://aitor-medrano.github.io/iabd/de/ciclo.html#etl-vs-elt) y [lakehouse de nodo único](https://aitor-medrano.github.io/iabd/de/ciclo.html#arquitectura-de-referencia-lakehouse-de-nodo-unico) | [Arquitecturas de datos](https://aitor-medrano.github.io/iabd/de/ciclo.html#arquitecturas-de-datos) y [estado de la industria](https://aitor-medrano.github.io/iabd/de/ciclo.html#estado-actual-de-la-industria) |
| [Formatos de datos](https://aitor-medrano.github.io/iabd/de/formatos.html) | [Filas vs columnas](https://aitor-medrano.github.io/iabd/de/formatos.html#filas-vs-columnas) y [Parquet](https://aitor-medrano.github.io/iabd/de/formatos.html#parquet) | [Leyendo menos datos](https://aitor-medrano.github.io/iabd/de/formatos.html#leyendo-menos-datos), [Avro](https://aitor-medrano.github.io/iabd/de/formatos.html#avro) y [compresión](https://aitor-medrano.github.io/iabd/de/formatos.html#compresion) |

## Actividad de la sesión

Partimos de los CSV de `retail_db`, que el contenedor `lab` tiene en `/sample-data/retail_db`. Crea un cuaderno en `/workspace/notebooks` y empieza con:

```python
import os
import duckdb

ORIGEN = "/sample-data/retail_db"
DESTINO = "/workspace/notebooks"
con = duckdb.connect()
```

1. Convierte las líneas de pedido a Parquet y compara el tamaño de los dos ficheros. ¿Cuántas veces ocupa menos?

    ```python
    con.sql(f"""
        COPY (FROM '{ORIGEN}/retail_db_order_items.csv')
        TO '{DESTINO}/order_items.parquet' (COMPRESSION zstd)
    """)

    print(os.path.getsize(f"{ORIGEN}/retail_db_order_items.csv"))
    print(os.path.getsize(f"{DESTINO}/order_items.parquet"))
    # 5409001
    # 671910
    ```

2. El fichero de clientes contiene nombres y direcciones. Crea una versión que se pueda compartir: sustituye el identificador por un *hash* y quédate solo con las columnas geográficas.

    ```python
    con.sql(f"""
        CREATE TABLE clientes AS
        SELECT sha256(concat('sal-del-curso', customer_id)) AS cliente_hash,
               customer_city, customer_state, customer_zipcode
        FROM read_csv('{ORIGEN}/retail_db_customers.csv',
                      types = {{'customer_zipcode': 'VARCHAR'}})
    """)
    ```

3. Guarda la tabla `clientes` en JSON y en Parquet, y compara los tamaños.

    ```python
    con.sql(f"COPY clientes TO '{DESTINO}/clientes.json'")
    con.sql(f"COPY clientes TO '{DESTINO}/clientes.parquet'")
    ```

4. Responde en una celda Markdown:
    - ¿Por qué fijamos el código postal como texto? Busca los que empiezan por cero.
    - Si alguien conoce la sal, ¿cuánto le costaría averiguar a qué cliente corresponde cada *hash*? ¿Dónde guardarías la sal?
    - ¿Qué formato entregarías a otro departamento y cuál dejarías en el lago?

## En tu aula

!!! tip "Traslado al aula"
    - RA y CE: RA.ETL01 (a, e), RA.ETL06 (b, c, d), RA.ETL07 (b, c, e) y RA.BDA01 (c).
    - Secuenciación: con el alumnado, estos contenidos ocupan unas 8 h, 4 h de ciclo de vida y 4 h de formatos. Reserva además tiempo para instalar el stack.
    - Actividades para el alumnado: las del [ciclo de vida](https://aitor-medrano.github.io/iabd/de/ciclo.html#actividades) y las de [formatos](https://aitor-medrano.github.io/iabd/de/formatos.html#actividades).

    Errores típicos:

    - Lanzar `docker compose up -d` sin `--profile` y pensar que el stack no funciona, porque no arranca nada.
    - Usar `down -v` para apagar el equipo y perder los datos.
    - Tener un MySQL local ocupando el puerto.
    - Elegir Parquet para todo, también para un fichero que alguien va a abrir con una hoja de cálculo.

## Hasta la próxima sesión

Lee el [caso 0 de SQL analítico](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#caso-0-cuando-los-datos-no-caben-en-excel) y deja la receta parada:

```bash
docker compose --profile fuentes stop
```

## Diapositivas

Por publicar.

---

[Inicio](../index.md) · [Sesión 2](sesion-02.md)

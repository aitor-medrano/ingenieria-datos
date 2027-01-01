---
title: "Sesión 1. Stack, ciclo de vida y formatos"
description: "Puesta en marcha del stack Docker, ciclo de vida del dato y formatos: de MySQL y CSV a Parquet"
---

# Sesión 1. Stack, ciclo de vida y formatos

En esta sesión dejamos el entorno funcionando en todos los equipos, situamos cada herramienta del curso en el ciclo de vida del dato y comprobamos con nuestros propios ficheros por qué el formato importa.


## Objetivos

Al terminar la sesión, serás capaz de:

- Arrancar, comprobar, parar y reiniciar una receta del stack, y resolver los fallos más habituales.
- Situar cada herramienta del curso en una fase del ciclo de vida del dato.
- Explicar la diferencia entre ETL y ELT.
- Comprobar si dos orígenes contienen los mismos datos.
- Elegir entre CSV, JSON y Parquet según el uso que se le vaya a dar al dato.
- Leer datos de MySQL y de CSV, y guardarlos en Parquet con DuckDB desde Python.
- Identificar los datos personales de un origen y decidir cuáles se pueden compartir.

## Dónde estamos

<figure markdown="1">
  <picture>
    <source media="(max-width: 600px)" srcset="../images/01ciclo-dato-movil.svg">
    <img src="../images/01ciclo-dato.svg" alt="Ciclo del dato del curso, con la parte de esta sesión resaltada: Orígenes">
  </picture>
  <figcaption>En color, lo que trabajamos hoy. En gris, lo que veremos más adelante.</figcaption>
</figure>


## Plan de la sesión

En cada sesión hay un bloque de teoría, una actividad y un bloque de traslado al aula. La actividad se hace mediante un cuaderno *Jupyter* que deberás crear en `/workspace/notebooks`, que está en el contenedor `lab`. El traslado al aula es una guía para adaptar la sesión a tu alumnado.

La sesión está planificada para 3h de duración, con tiempo para la lectura y la propuesta de actividad. Los bloques suman 2 h y 40 min, y el resto queda de margen. 

| Tiempo | Qué hacemos |
| --- | --- |
| 25 min | Stack Docker: recetas, prueba de humo y fallos típicos |
| 25 min | Ciclo de vida del dato, ETL frente a ELT y arquitecturas |
| 45 min | Formatos: filas frente a columnas y Parquet |
| 65 min | Actividad |

La cápsula [¿Y con IA?](../ia/sesion-01.md) es opcional y no cuenta en las 3 h.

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

Ya podemos abrir *JupyterLab* en <http://localhost:8888>.

## Orden de lectura

A continuación, se indican los apartados de los apuntes que se van a cubrir en la sesión, con enlaces directos a ellos. En la columna "En la sesión" se indican los apartados que se van a leer y comentar, y en la columna "Para profundizar" los que conviene leer después para completar la sesión. Finalmente, en la columna "Cuaderno" se comparten los cuadernos con todo el código que aparece en la sesión para poder seguirla de una manera más ágil.

Comenzaremos con el stack para ponerlo en marcha y entender cómo está montado el entorno. A continuación, conoceremos el ciclo de vida del dato, incidiendo en las diferentes fases, destacando el cambio de paradigma de ETL hacia ELT y el uso de arquitecturas de un solo nodo para procesar grandes volúmenes de datos. Una vez que ya tenemos el *stack* funcionando y conocemos el ciclo de vida del dato, volveremos al *stack* para concretar en tecnologías y contenedores los elementos que hemos visto en el ciclo de vida del dato. Finalmente, pasaremos a los formatos de datos, comparando CSV, JSON y *Parquet*, y viendo cómo se leen y escriben con *DuckDB* desde *Python*.

Las lecturas de la sesión están en tres páginas de los apuntes: [Stack Docker](https://aitor-medrano.github.io/iabd/de/stack-docker-de.html), [Ciclo de vida del dato](https://aitor-medrano.github.io/iabd/de/ciclo.html) y [Formatos de datos](https://aitor-medrano.github.io/iabd/de/formatos.html). Cada fila de la tabla es uno de los bloques del [plan de la sesión](#plan-de-la-sesion), con la página y los apartados que le corresponden:

| Bloque | En la sesión | Para profundizar | Cuaderno |
| --- | --- | --- | --- |
| Stack Docker: recetas, prueba de humo y fallos típicos (25 min) | Stack Docker: [recetas](https://aitor-medrano.github.io/iabd/de/stack-docker-de.html#recetas), [pruebas de humo](https://aitor-medrano.github.io/iabd/de/stack-docker-de.html#pruebas-de-humo) y [FAQ](https://aitor-medrano.github.io/iabd/de/stack-docker-de.html#faq) | | |
| Ciclo de vida del dato, ETL frente a ELT y arquitecturas (25 min) | Ciclo de vida del dato: [fases del ciclo de vida](https://aitor-medrano.github.io/iabd/de/ciclo.html#fases-del-ciclo-de-vida), [ETL vs ELT](https://aitor-medrano.github.io/iabd/de/ciclo.html#etl-vs-elt) y [lakehouse de nodo único](https://aitor-medrano.github.io/iabd/de/ciclo.html#arquitectura-de-referencia-lakehouse-de-nodo-unico)<br>Stack Docker: [arquitectura del bloque](https://aitor-medrano.github.io/iabd/de/stack-docker-de.html#arquitectura-del-bloque) | Ciclo de vida del dato: [arquitecturas de datos](https://aitor-medrano.github.io/iabd/de/ciclo.html#arquitecturas-de-datos) y [estado actual de la industria](https://aitor-medrano.github.io/iabd/de/ciclo.html#estado-actual-de-la-industria)<br>Stack Docker: [los contenedores](https://aitor-medrano.github.io/iabd/de/stack-docker-de.html#los-contenedores) | |
| Formatos: filas frente a columnas y Parquet (45 min) | Formatos de datos: [filas vs columnas](https://aitor-medrano.github.io/iabd/de/formatos.html#filas-vs-columnas)<br>[Parquet](https://aitor-medrano.github.io/iabd/de/formatos.html#parquet): [formato](https://aitor-medrano.github.io/iabd/de/formatos.html#formato_1), [Parquet y Pandas](https://aitor-medrano.github.io/iabd/de/formatos.html#parquet-y-pandas) y [Parquet y DuckDB](https://aitor-medrano.github.io/iabd/de/formatos.html#parquet-y-duckdb)<br>[Leyendo menos datos](https://aitor-medrano.github.io/iabd/de/formatos.html#leyendo-menos-datos): [*pushdown*](https://aitor-medrano.github.io/iabd/de/formatos.html#pushdown) | [Seudonimizar al exportar](https://aitor-medrano.github.io/iabd/de/formatos.html#seudonimizar-al-exportar), [datos anidados](https://aitor-medrano.github.io/iabd/de/formatos.html#datos-anidados), [particionado](https://aitor-medrano.github.io/iabd/de/formatos.html#particionado), [Avro](https://aitor-medrano.github.io/iabd/de/formatos.html#avro) y [compresión](https://aitor-medrano.github.io/iabd/de/formatos.html#compresion) | [formatos.ipynb](https://aitor-medrano.github.io/iabd/de/jupyter/formatos.ipynb) |

Los elementos más importantes vienen resumidos en las [diapositivas de la sesión](../slides/slides-01.pdf). Conviene leerlas después de la sesión para repasar los conceptos.

<iframe src="../slides/slides-01.pdf#navpanes=0&view=FitH"
        title="Diapositivas de la sesión 1" loading="lazy"
        style="width: 100%; aspect-ratio: 16 / 10; border: 0;"></iframe>

## Ideas clave

1. El *stack* no se arranca entero. Cada sesión usa una receta, que levanta solo los contenedores necesarios.
2. `stop` conserva los contenedores, `down` los elimina pero conserva los datos, y `down -v` borra también los datos.
3. El dato se genera, se almacena y se consume. Sobre el almacenamiento se apoyan la ingesta, la transformación y el *serving*. Cada herramienta del curso resuelve una parte.
4. En ELT cargamos primero el dato en crudo y lo transformamos después, dentro del motor analítico. Es el enfoque de todo el curso.
5. Un único equipo basta para la mayoría de los volúmenes con los que trabajan las empresas. Distribuir es una decisión, no el punto de partida.
6. CSV y JSON sirven para intercambiar datos. *Parquet* sirve para analizarlos: guarda el esquema, comprime por columnas y permite leer solo lo necesario.
7. Seudonimizar no es anonimizar. Si alguien puede reconstruir la correspondencia, el dato sigue siendo personal.
8. A un asistente de IA se le pasa el esquema de los datos, no filas con datos personales. Para ayudarnos con el código, casi siempre le basta.

## Actividad de la sesión

Empezamos el proyecto del curso: vamos a construir la plataforma de datos de `retail_db`, una tienda de artículos deportivos. Antes de construir nada hay que conocer los orígenes. La tienda guarda sus datos en *MySQL*, y además nos ha pasado una copia en CSV. Y llega la primera pregunta que queremos resolver: ¿son los mismos datos?

Si un paso te lleva más de cinco minutos, abre su pista. Lo importante es entender el resultado, no escribir todo el código.

Crea el cuaderno `/workspace/notebooks/sesion-01.ipynb` y conéctate a los dos orígenes. *DuckDB* puede [leer directamente de *MySQL*](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#cargando-datos), como veremos con más detalle en la sesión 2:

```python
import os
import duckdb

ORIGEN = "/sample-data/retail_db"
PROYECTO = "/workspace/notebooks/proyecto"
os.makedirs(PROYECTO, exist_ok=True)

con = duckdb.connect()
con.sql("INSTALL mysql; LOAD mysql;")
con.sql(f"""
    ATTACH 'host={os.environ["MYSQL_HOST"]} user={os.environ["MYSQL_USER"]}
            password={os.environ["MYSQL_PASSWORD"]} database=retail_db'
    AS tienda (TYPE mysql, READ_ONLY)
""")
```

1. Investiga la base de datos.

    1. ¿Qué tablas hay, cuántas filas tienen y qué restricciones declara *MySQL*?

        ```python
        con.sql("SHOW TABLES FROM tienda").show()
        ...
        ```

        ??? tip "Pista"
            ```python
            TABLAS = ["departments", "categories", "products", "customers", "orders", "order_items"]

            for tabla in TABLAS:
                filas = con.sql(f"SELECT count(*) FROM tienda.{tabla}").fetchone()[0]
                print(tabla, filas)
            ```

            Las restricciones no aparecen en `SHOW TABLES`. Las verás en los dos apartados siguientes.

    1. Mira también los tipos de `order_items` y sus claves ajenas.

        ```python
        con.sql("DESCRIBE tienda.order_items").show()
        ```

    1. Compara lo que has obtenido con lo que responde *MySQL* si le preguntas directamente. Hazlo en un terminal de tu equipo, desde la carpeta del *stack*, y repítelo con la tabla `products`:

        ```bash
        docker compose exec mysql-retail mysql -u iabd -piabd retail_db -e "SHOW CREATE TABLE order_items"
        ```

    1. ¿Hay alguna clave ajena? ¿Quién garantiza entonces que cada producto tenga una categoría que existe? Comprueba si se da el caso y cuenta cuántos productos no tienen categoría:

        ```python
        con.sql("""
            SELECT count(*) AS sin_categoria
            FROM tienda.products p
            LEFT JOIN tienda.categories c
            ON p.product_category_id = c.category_id
            WHERE c.category_id IS NULL
        """).show()
        ```

2. Compara las líneas de pedido con su CSV. Tienen las mismas filas, pero ¿suman lo mismo?

    ```python
    for origen in ["tienda.order_items", f"'{ORIGEN}/retail_db_order_items.csv'"]:
        con.sql(f"""
            SELECT count(*) AS lineas, round(sum(order_item_subtotal), 2) AS total
            FROM {origen}
        """).show()
    ```

    1. Busca la causa en los tipos del paso 1 y repite la suma con `order_item_subtotal::DECIMAL(10,2)`.

        ??? tip "Pista"
            Cambia solo la segunda columna del bucle anterior:

            ```sql
            sum(order_item_subtotal::DECIMAL(10,2)) AS total
            ```

    1. ¿Están mal los datos o el tipo con el que se guardaron? Justifica la respuesta y decide si lo corregirías en la fase de ingesta o en la de transformación.

3. Guarda las seis tablas en *Parquet*, tal como llegan de MySQL, y compara el tamaño con el de los CSV:

    ```python
    for tabla in ["departments", "categories", "products",
                  "customers", "orders", "order_items"]:
        con.sql(f"""
            COPY tienda.{tabla} TO '{PROYECTO}/{tabla}.parquet' (COMPRESSION zstd)
        """)
        print(tabla,
              os.path.getsize(f"{ORIGEN}/retail_db_{tabla}.csv"),
              os.path.getsize(f"{PROYECTO}/{tabla}.parquet"))
    ```

    ¿En qué tablas no compensa? No corrijas todavía el tipo de los importes: en ELT, el dato en crudo se guarda como llega y se corrige al transformarlo.

4. Escribe la ficha del origen, que ampliaremos durante el curso, en una celda *Markdown*, con:
    - Tablas, número de filas y clave de cada una. Puedes partir de esta tabla:

        | Tabla | Filas | Clave | Problemas encontrados | Datos personales |
        | --- | --- | --- | --- | --- |
        | `departments` | 6 | `department_id` |  | No |
        | `categories` |  |  |  |  |
        | ... |  |  |  |  |

    - Problemas encontrados y en qué fase del ciclo de vida los corregirías.
    - Columnas con datos personales. ¿Cuáles compartirías con otro departamento y cuáles no?
    - De los dos orígenes (la base de datos transaccional y los archivos CSV), ¿cuál usarías para cargar los datos cada día?

!!! abstract "Para ir más allá"
    - Compara el resto de tablas con `EXCEPT`. Cuatro son idénticas y en `products` no coincide ninguna fila. Además del precio, hay otra columna que cambia. ¿Cuál es?
    - Prepara una versión de los clientes que se pueda compartir, tal como se explica en [Seudonimizar al exportar](https://aitor-medrano.github.io/iabd/de/formatos.html#seudonimizar-al-exportar).

!!! example "¿Y con IA? (opcional, 15-20 min)"
    Pide a un asistente que clasifique las columnas de la tabla de clientes y comprueba si distingue entre anonimizar y seudonimizar. Está en la cápsula [Qué datos puedo darle a un asistente](../ia/sesion-01.md).

## En tu aula

!!! tip "Traslado al aula"
    - RA y CE: RAETL.1 (CEETL.1a y CEETL.1e), RAETL.6 (CEETL.6b, CEETL.6c y CEETL.6d), RAETL.7 (CEETL.7b, CEETL.7c y CEETL.7e) y RABDA.1 (CEBDA.1c).
    - Secuenciación: con el alumnado, estos contenidos ocupan unas 8 h, 4 h de ciclo de vida y 4 h de formatos. Reserva además tiempo para instalar el stack.
    - Actividades para el alumnado: las del [ciclo de vida](https://aitor-medrano.github.io/iabd/de/ciclo.html#actividades) y las de [formatos](https://aitor-medrano.github.io/iabd/de/formatos.html#actividades).

    Errores típicos:

    - Lanzar `docker compose up -d` sin `--profile` y pensar que el *stack* no funciona, porque no arranca nada.
    - Usar `down -v` para apagar el equipo y perder los datos.
    - Tener otro *Jupyter* (8888) o un *MongoDB* local (27017) ocupando el puerto.
    - Pegar en un asistente de IA filas con datos personales, cuando bastaba con el esquema.
    - Elegir *Parquet* para todo, también para un fichero que alguien va a abrir con una hoja de cálculo.

---
title: "Sesión 5. Extracción y carga con dlt"
description: "Ingesta con dlt: carga completa e incremental, idempotencia, credenciales fuera del código y extracción desde MySQL"
---

# Sesión 5. Extracción y carga con dlt

En la sesión 1 copiamos a mano las tablas de MySQL. En esta sesión sustituimos esa copia por un *script* que se puede repetir tantas veces como haga falta, y comprobamos qué cambios del origen detecta una carga incremental y cuáles se le escapan.

## Objetivos

Al terminar la sesión, serás capaz de:

- Decidir entre una carga completa y una incremental según el origen.
- Explicar qué hace que una carga sea idempotente.
- Extraer tablas de MySQL con dlt, sin escribir credenciales en el código.
- Comprobar qué ha cargado un *pipeline* y qué cambios no ha detectado.

## Dónde estamos

<figure markdown="1">
  <picture>
    <source media="(max-width: 600px)" srcset="../images/05ciclo-dato-movil.svg">
    <img src="../images/05ciclo-dato.svg" alt="Ciclo del dato del curso, con la parte de esta sesión resaltada: Ingesta con dlt">
  </picture>
  <figcaption>En color, lo que trabajamos hoy. En tono suave, lo que ya hemos visto. En gris, lo que veremos más adelante.</figcaption>
</figure>

## Plan de la sesión

Igual que en las sesiones anteriores, hay un bloque de teoría, una actividad y un bloque de traslado al aula. La actividad continúa el proyecto del curso, y se hace con un *script* de *Python* y un cuaderno *Jupyter* nuevo.

La sesión está planificada para 3h de duración, con tiempo para la lectura y la propuesta de actividad. Los bloques suman 2 h y 40 min, y el resto queda de margen.

| Tiempo | Qué hacemos |
| --- | --- |
| 20 min | Patrones de ingesta: carga completa, incremental e idempotencia |
| 30 min | dlt: el primer *pipeline* y la carga incremental |
| 35 min | Credenciales y extracción desde MySQL |
| 75 min | Actividad |

La cápsula [¿Y con IA?](../ia/sesion-05.md) es opcional y no cuenta en las 3 h.

## Antes de empezar

Usamos la misma receta, que incluye MySQL y el contenedor `lab`:

```bash
docker compose --profile fuentes up -d
```

Comprueba que dlt está disponible:

```bash
docker compose exec lab dlt --version
# dlt 1.32.0
```

Para la actividad necesitas el fichero `referencia.parquet`, que guardaste en la [actividad de la sesión 2](sesion-02.md#actividad-de-la-sesion) y debe estar en `/workspace/notebooks/proyecto`.

## Orden de lectura

Igual que en las sesiones anteriores, la columna "En la sesión" indica los apartados que se van a leer y comentar, y la columna "Para profundizar", los que conviene leer después.

Comenzaremos con las ideas que comparten todas las herramientas de ingesta: por qué se carga el dato en crudo, qué diferencia hay entre traerlo todo o solo lo nuevo, y cómo conseguir que repetir una carga no duplique filas. A continuación, veremos cómo resuelve *dlt* esos problemas con un ejemplo de pocas filas. Finalmente, sacaremos las credenciales del código y extraeremos los pedidos de *MySQL*, que es el caso que continúa la actividad.

Todas las lecturas de la sesión están en la misma página de los apuntes, [Extracción y carga con dlt](https://aitor-medrano.github.io/iabd/de/dlt.html). Cada fila de la tabla es uno de los bloques del [plan de la sesión](#plan-de-la-sesion), con los apartados que le corresponden:

| Bloque | En la sesión | Para profundizar |
| --- | --- | --- |
| Patrones de ingesta: carga completa, incremental e idempotencia (20 min) | [EL antes que T](https://aitor-medrano.github.io/iabd/de/dlt.html#el-antes-que-t)<br>[Patrones de ingesta](https://aitor-medrano.github.io/iabd/de/dlt.html#patrones-de-ingesta): [*full load* vs carga incremental](https://aitor-medrano.github.io/iabd/de/dlt.html#full-load-vs-carga-incremental) e [idempotencia](https://aitor-medrano.github.io/iabd/de/dlt.html#idempotencia) | [*Backfills*](https://aitor-medrano.github.io/iabd/de/dlt.html#backfills) y [APIs y paginación](https://aitor-medrano.github.io/iabd/de/dlt.html#apis-y-paginacion) |
| dlt: el primer *pipeline* y la carga incremental (30 min) | [dlt](https://aitor-medrano.github.io/iabd/de/dlt.html#dlt): [hola dlt](https://aitor-medrano.github.io/iabd/de/dlt.html#hola-dlt) y [carga incremental idempotente](https://aitor-medrano.github.io/iabd/de/dlt.html#carga-incremental-idempotente) | [Caso 1: usando un API](https://aitor-medrano.github.io/iabd/de/dlt.html#caso-1-usando-un-api) |
| Credenciales y extracción desde MySQL (35 min) | [Configuración y credenciales](https://aitor-medrano.github.io/iabd/de/dlt.html#configuracion-y-credenciales)<br>[Caso 3: extrayendo de una base de datos relacional](https://aitor-medrano.github.io/iabd/de/dlt.html#caso-3-extrayendo-de-una-base-de-datos-relacional), completo | [Caso 2: carga en MinIO](https://aitor-medrano.github.io/iabd/de/dlt.html#caso-2-carga-en-minio), [caso 4: extrayendo de una base de datos documental](https://aitor-medrano.github.io/iabd/de/dlt.html#caso-4-extrayendo-de-una-base-de-datos-documental) y [alternativas a dlt](https://aitor-medrano.github.io/iabd/de/dlt.html#alternativas-a-dlt) |

Los elementos más importantes vienen resumidos en las [diapositivas de la sesión](../slides/slides-05.pdf). Conviene leerlas después de la sesión para repasar los conceptos.

<iframe src="../slides/slides-05.pdf#navpanes=0&view=FitH"
        title="Diapositivas de la sesión 5" loading="lazy"
        style="width: 100%; aspect-ratio: 16 / 10; border: 0;"></iframe>

## Ideas clave

1. La ingesta mueve el dato tal como llega. Si conservamos el original, siempre podemos volver a transformarlo.
2. Una carga completa es la opción más sencilla y no se deja nada. Compensa mientras el origen sea pequeño.
3. Una carga incremental solo pide lo que supera el último valor del cursor. Lo que cambie por debajo de ese valor no llega.
4. Una carga es idempotente si repetirla deja el destino igual. Se consigue con `replace`, o con `merge` y una clave primaria.
5. *dlt* deduce el esquema, crea las tablas y guarda el estado de cada carga en tablas que empiezan por `_dlt`.
6. Un borrado en el origen no deja rastro. Una carga incremental no lo ve.
7. Las credenciales van en `secrets.toml` o en variables de entorno, nunca en el código ni en el repositorio.

## Actividad de la sesión

Al terminar la sesión 4 anotamos los pasos que habría que repetir a mano si entraran pedidos nuevos. Hoy eliminamos el primero, la copia de las tablas de *MySQL*. El resultado será un *script* que deja los datos en crudo en una base de datos nueva, `retail_elt.duckdb`, sobre la que trabajaremos con *dbt* en la sesión 6.

Si un paso te lleva más de cinco minutos, abre su pista. Lo importante es entender el resultado, no escribir todo el código.

Abre un terminal en *JupyterLab* (*File → New → Terminal*) y sitúate en la carpeta del proyecto:

```bash
cd /workspace/notebooks/proyecto
mkdir -p .dlt
```

1. Guarda en `.dlt/secrets.toml` la conexión con *MySQL*. El usuario `iabd` solo puede leer y modificar las filas de la tienda:

    ```bash
    cat > .dlt/secrets.toml <<'EOF'
    [sources.sql_database.credentials]
    drivername = "mysql+pymysql"
    username = "iabd"
    password = "iabd"
    host = "mysql-retail"
    port = 3306
    database = "retail_db"
    EOF
    ```

    Después, crea en la misma carpeta el *script* `carga.py` y complétalo para que lleve las seis tablas a *DuckDB*, al esquema `raw`, y las sustituya por completo en cada ejecución:

    ```python
    import dlt
    from dlt.sources.sql_database import sql_database

    pipeline = dlt.pipeline(
        pipeline_name="retail_elt",
        destination=...,
        dataset_name=...,
    )

    fuente = sql_database(
        table_names=["departments", "categories", "products",
                     "customers", "orders", "order_items"],
    )

    info = pipeline.run(fuente, write_disposition=...)
    print(info)
    print(pipeline.last_trace.last_normalize_info.row_counts)
    ```

    Ejecútalo con `python carga.py`. Se creará el fichero `retail_elt.duckdb`, con el nombre del *pipeline*.

    La tabla `order_items` debe tener 172.198 filas.

    ??? tip "Pista"
        El destino es `"duckdb"`, el *dataset* es el esquema donde se crean las tablas, `"raw"`, y la forma de escritura que vacía la tabla antes de cargarla es `"replace"`.

    !!! tip "Avisos sobre el tipo FLOAT"
        Aparecen tres avisos `unknown data type FLOAT`, uno por cada columna con importes. La carga termina bien. Lo revisamos en el siguiente paso.

2. Crea el cuaderno `/workspace/notebooks/sesion-05.ipynb` y abre la base de datos en modo de solo lectura:

    ```python
    import duckdb

    PROYECTO = "/workspace/notebooks/proyecto"
    con = duckdb.connect(f"{PROYECTO}/retail_elt.duckdb", read_only=True)
    con.sql("SHOW ALL TABLES").show()
    ```

    ¿Qué columnas ha añadido *dlt* y para qué sirven? ¿Con qué tipo han llegado los importes? Calcula los ingresos por departamento sobre el esquema `raw`, corrigiendo el tipo dentro de la consulta, y compáralos con la referencia:

    ```sql
    SELECT ...
    FROM raw.order_items oi
    ...
    EXCEPT
    FROM '/workspace/notebooks/proyecto/referencia.parquet';
    ```

    ??? tip "Pista"
        Es la consulta de la sesión 2, con el esquema `raw` y el tipo corregido:

        ```sql
        SELECT d.department_name AS departamento,
               sum(oi.order_item_subtotal::DECIMAL(10,2)) AS ingresos
        FROM raw.order_items oi
        JOIN raw.products p    ON p.product_id = oi.order_item_product_id
        JOIN raw.categories c  ON c.category_id = p.product_category_id
        JOIN raw.departments d ON d.department_id = c.category_department_id
        GROUP BY ALL
        ```

3. Cierra la conexión con `con.close()` y vuelve a ejecutar `carga.py`. ¿Cuántas filas tiene ahora `raw.order_items`? ¿Y `raw._dlt_loads`? ¿Qué habría pasado con `append`?

    ??? tip "Pista"
        ```python
        con = duckdb.connect(f"{PROYECTO}/retail_elt.duckdb", read_only=True)
        con.sql("""
            SELECT (SELECT count(*) FROM raw.order_items) AS lineas,
                   (SELECT count(*) FROM raw._dlt_loads)  AS cargas
        """).show()
        con.close()
        ```

4. Ahora probamos una carga incremental de los pedidos, en un *pipeline* aparte para no tocar el del proyecto. En el cuaderno:

    ```python
    import datetime
    import os

    os.chdir(PROYECTO)   # aquí está la carpeta .dlt

    import dlt
    from dlt.sources.sql_database import sql_table

    def cargar_pedidos():
        pipeline = dlt.pipeline(
            pipeline_name="prueba_incremental",
            destination="duckdb",
            dataset_name="raw",
        )
        pedidos = sql_table(
            table="orders",
            incremental=dlt.sources.incremental(
                "order_date", initial_value=datetime.datetime(2013, 1, 1)),
            write_disposition="merge",
            primary_key="order_id",
        )
        pipeline.run(pedidos)
        filas = pipeline.last_trace.last_normalize_info.row_counts
        return filas.get("orders", 0)

    cargar_pedidos()
    ```

    Esta función enseña lo que ha quedado en el destino:

    ```python
    def destino():
        with duckdb.connect("prueba_incremental.duckdb", read_only=True) as con:
            con.sql("""
                SELECT count(*) AS pedidos, max(order_id) AS ultimo,
                       max(order_status) FILTER (order_id = 2) AS estado_pedido_2
                FROM raw.orders
            """).show()

    destino()
    ```

    En otro terminal de tu equipo, desde la carpeta del *stack*, abre un cliente de *MySQL*:

    ```bash
    docker compose exec mysql-retail mysql -u iabd -piabd retail_db
    ```

    Haz los cambios de uno en uno:

    ```sql
    -- a) Sin cambios

    -- b) Entra un pedido
    INSERT INTO orders (order_date, order_customer_id, order_status)
    VALUES ('2014-07-25', 101, 'PENDING');

    -- c) Se completa el pedido 2, que estaba en PENDING_PAYMENT
    UPDATE orders SET order_status = 'COMPLETE' WHERE order_id = 2;

    -- d) Se borra el pedido que acabamos de añadir
    DELETE FROM orders WHERE order_id > 68883;
    ```

    Antes de cada uno, predice cuántas filas se cargarán. Después, ejecuta `cargar_pedidos()` y `destino()`, y completa la tabla:

    | Cambio | Predicción | Filas cargadas | ¿Coincide el destino con el origen? |
    | --- | --- | --- | --- |
    | a) Ninguno |  |  |  |
    | b) Pedido nuevo |  |  |  |
    | c) Cambio de estado |  |  |  |
    | d) Pedido borrado |  |  |  |

    ¿Ha fallado alguna ejecución?

5. Decide con qué estrategia se queda el proyecto, `replace` o `merge`, y justifícalo con lo que has visto, el tamaño de las tablas y las columnas que tiene el origen. ¿Qué columna le pedirías a quien mantiene la tienda para poder usar la otra?

6. Deja *MySQL* como estaba, ejecuta `carga.py` por última vez y repite la comparación con la referencia:

    ```sql
    UPDATE orders SET order_status = 'PENDING_PAYMENT' WHERE order_id = 2;
    ```

    !!! tip "Restaurar la tienda"
        Si has perdido la cuenta de los cambios, `docker compose --profile fuentes up retail-init` vuelve a cargar los datos originales en *MySQL*.

7. Amplía la ficha del origen en una celda *Markdown*:
    - Qué estrategia de carga usa cada tabla y qué cambios no detectaría la otra.
    - Dónde están las credenciales y qué ficheros de la carpeta no subirías a un repositorio.

!!! abstract "Para ir más allá"
    - Copia `carga.py` y cambia el destino para dejar las tablas en el *bucket* `raw-data`, en *Parquet*, como en el [caso 2](https://aitor-medrano.github.io/iabd/de/dlt.html#caso-2-carga-en-minio). Usa `http://minio:9000` como dirección del almacén y `proyecto_dlt` como nombre del *dataset*. ¿Qué ha guardado *dlt* además de los datos?
    - Las líneas de pedido no tienen fecha. Repite la prueba incremental con `order_items` y elige otro cursor. ¿Detecta una línea nueva? ¿Y un cambio de cantidad?

!!! example "¿Y con IA? (opcional, 15-20 min)"
    Pide a un asistente el *pipeline* de los pedidos y comprueba qué cursor elige y qué cambios se le escapan. Está en la cápsula [Un pipeline de dlt escrito por un asistente](../ia/sesion-05.md).

## En tu aula

!!! tip "Traslado al aula"
    - RA y CE: RABDA.1 (CEBDA.1b y CEBDA.1d) y RASBD.3 (CESBD.3a).
    - Secuenciación: con el alumnado, la sesión completa ocupa unas 4 h. Empieza por el ejemplo de pocas filas, porque permite ver en pantalla qué ocurre en cada ejecución. Si hay que recortar, deja la API o *MongoDB* como ampliación.
    - Actividades para el alumnado: las de [Extracción y carga con dlt](https://aitor-medrano.github.io/iabd/de/dlt.html#actividades). Las tres primeras trabajan una API pública de terremotos y la última, los pedidos de *MySQL*.

    Errores típicos:

    - Elegir como cursor una fecha de creación y dar por hecho que también detecta las modificaciones.
    - Pensar que la carga es correcta porque ha terminado sin errores.
    - Usar `append` y duplicar las filas al repetir la carga.
    - Pasar el valor inicial del cursor como texto cuando la columna es una fecha.
    - Escribir la contraseña en el *script* o subir `secrets.toml` al repositorio.
    - Dejar abierto un cuaderno con la base de datos en escritura y encontrarse con `Could not set lock on file`.

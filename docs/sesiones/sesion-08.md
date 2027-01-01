---
title: "Sesión 8. Lakehouse con Iceberg"
description: "Tablas Iceberg en un catálogo compartido: snapshots, viaje en el tiempo, MERGE y publicación con vuelta atrás"
---

# Sesión 8. Lakehouse con Iceberg

En la sesión 7 publicamos el informe como un fichero *Parquet* en *MinIO*. Cada publicación sustituye a la anterior, y si la nueva está mal, la buena ya no existe. En esta sesión guardamos el proyecto en tablas *Iceberg*, que añaden al almacenamiento de objetos lo que echamos de menos de una base de datos: transacciones, modificaciones de filas e historia.

## Objetivos

Al terminar la sesión, serás capaz de:

- Explicar qué añade un formato de tabla a una carpeta de ficheros *Parquet*.
- Crear y consultar tablas *Iceberg* desde *DuckDB* y *PyIceberg* con un catálogo común.
- Aplicar cambios con `MERGE` y comprobar que se puede repetir.
- Consultar una versión anterior de una tabla y volver a ella.

## Dónde estamos

<figure markdown="1">
  <picture>
    <source media="(max-width: 600px)" srcset="../images/08ciclo-dato-movil.svg">
    <img src="../images/08ciclo-dato.svg" alt="Ciclo del dato del curso, con la parte de esta sesión resaltada: Lakehouse">
  </picture>
  <figcaption>En color, lo que trabajamos hoy. En tono suave, lo que ya hemos visto. En gris, lo que veremos más adelante.</figcaption>
</figure>

## Plan de la sesión

Igual que en las sesiones anteriores, hay un bloque de teoría, una actividad y un bloque de traslado al aula. La actividad continúa el proyecto del curso.

La sesión está planificada para 3h de duración, con tiempo para la lectura y la propuesta de actividad. Los bloques suman 2 h y 40 min, y el resto queda de margen.

| Tiempo | Qué hacemos |
| --- | --- |
| 35 min | Del *data lake* al *lakehouse*: formato de tabla, anatomía y catálogo |
| 25 min | Capa *bronze*: *snapshots* y viaje en el tiempo |
| 30 min | Capa *silver*: `MERGE` y ficheros de borrado |
| 70 min | Actividad |

La cápsula [¿Y con IA?](../ia/sesion-08.md) es opcional y no cuenta en las 3 h.

## Antes de empezar

Detén la receta de la sesión anterior y arranca el nodo `lab` con *Polaris*, el catálogo que usaremos:

```bash
docker compose --profile elt down
docker compose --profile lab --profile polaris up -d
```

Comprueba que los dos motores pueden leer y escribir en el *lakehouse*:

```bash
docker compose exec lab python /workspace/smoke/lakehouse.py
```

Para la actividad necesitas dos ficheros de `/workspace/notebooks/proyecto`: `retail_elt.duckdb`, tal como quedó al final de la [sesión 7](sesion-07.md#actividad-de-la-sesion), y `referencia.parquet`.

## Orden de lectura

Igual que en las sesiones anteriores, la columna "En la sesión" indica los apartados que se van a leer y comentar, y la columna "Para profundizar", los que conviene leer después.

Comenzaremos con lo que le falta a un *data lake* hecho solo de ficheros y con las piezas de una tabla *Iceberg*. A continuación, veremos para qué sirve un catálogo y conectaremos con el nuestro. Finalmente, seguiremos los casos 1 y 2: el primero carga pedidos en *bronze* y viaja en el tiempo, y el segundo lleva los cambios a *silver* con `MERGE`.

Todas las lecturas de la sesión están en la misma página de los apuntes, [Lakehouse con Iceberg](https://aitor-medrano.github.io/iabd/de/lakehouse-iceberg.html). Cada fila de la tabla es uno de los bloques del [plan de la sesión](#plan-de-la-sesion), con los apartados que le corresponden:

| Bloque | En la sesión | Para profundizar |
| --- | --- | --- |
| Del *data lake* al *lakehouse*: formato de tabla, anatomía y catálogo (35 min) | [Del *data swamp* a los formatos de tabla](https://aitor-medrano.github.io/iabd/de/lakehouse-iceberg.html#del-data-swamp-a-los-formatos-de-tabla): [formato de tabla](https://aitor-medrano.github.io/iabd/de/lakehouse-iceberg.html#formato-de-tabla), [anatomía de una tabla Iceberg](https://aitor-medrano.github.io/iabd/de/lakehouse-iceberg.html#anatomia-de-una-tabla-iceberg) y [características de Iceberg](https://aitor-medrano.github.io/iabd/de/lakehouse-iceberg.html#caracteristicas-de-iceberg)<br>[El catálogo](https://aitor-medrano.github.io/iabd/de/lakehouse-iceberg.html#el-catalogo): [Apache Polaris](https://aitor-medrano.github.io/iabd/de/lakehouse-iceberg.html#apache-polaris) y [conectando con el catálogo](https://aitor-medrano.github.io/iabd/de/lakehouse-iceberg.html#conectando-con-el-catalogo)<br>[La arquitectura *medallion*](https://aitor-medrano.github.io/iabd/de/lakehouse-iceberg.html#la-arquitectura-medallion) | [Las cinco capas del *lakehouse*](https://aitor-medrano.github.io/iabd/de/lakehouse-iceberg.html#las-cinco-capas-del-lakehouse), [alternativas a Iceberg](https://aitor-medrano.github.io/iabd/de/lakehouse-iceberg.html#alternativas-a-iceberg) y [Polaris en nuestro *stack*](https://aitor-medrano.github.io/iabd/de/lakehouse-iceberg.html#polaris-en-nuestro-stack) |
| Capa *bronze*: *snapshots* y viaje en el tiempo (25 min) | [Caso 1: la capa *bronze* con PyIceberg](https://aitor-medrano.github.io/iabd/de/lakehouse-iceberg.html#caso-1-la-capa-bronze-con-pyiceberg), completo | [Caso 0: hola Iceberg](https://aitor-medrano.github.io/iabd/de/lakehouse-iceberg.html#caso-0-hola-iceberg) |
| Capa *silver*: `MERGE` y ficheros de borrado (30 min) | [Caso 2: la capa *silver* con DuckDB](https://aitor-medrano.github.io/iabd/de/lakehouse-iceberg.html#caso-2-la-capa-silver-con-duckdb): [creando *silver* con *time travel*](https://aitor-medrano.github.io/iabd/de/lakehouse-iceberg.html#creando-silver-con-time-travel), [la última versión de cada pedido](https://aitor-medrano.github.io/iabd/de/lakehouse-iceberg.html#la-ultima-version-de-cada-pedido) y [aplicando cambios con `MERGE`](https://aitor-medrano.github.io/iabd/de/lakehouse-iceberg.html#aplicando-cambios-con-merge) | [Comparando con *copy-on-write*](https://aitor-medrano.github.io/iabd/de/lakehouse-iceberg.html#comparando-con-copy-on-write) y [caso 3: evolución sin reescribir](https://aitor-medrano.github.io/iabd/de/lakehouse-iceberg.html#caso-3-evolucion-sin-reescribir) |

Los elementos más importantes vienen resumidos en las [diapositivas de la sesión](../slides/slides-08.pdf). Conviene leerlas después de la sesión para repasar los conceptos.

<iframe src="../slides/slides-08.pdf#navpanes=0&view=FitH"
        title="Diapositivas de la sesión 8" loading="lazy"
        style="width: 100%; aspect-ratio: 16 / 10; border: 0;"></iframe>

## Ideas clave

1. *Iceberg* no es un motor ni un formato de fichero. Es una capa de metadatos que dice qué ficheros *Parquet* forman la tabla en cada momento.
2. Los ficheros de datos nunca se modifican. Cada cambio escribe ficheros nuevos y crea un *snapshot*.
3. Quien lee ve siempre un *snapshot* completo, aunque otro proceso esté escribiendo.
4. El catálogo guarda cuál es la versión actual de cada tabla. Por eso varios motores pueden compartirla.
5. *Bronze* acumula lo que llega del origen, *silver* tiene una fila por entidad y *gold* contiene lo que consume el negocio.
6. `MERGE` actualiza las filas que han cambiado e inserta las nuevas. La fuente debe tener una sola fila por clave.
7. Volver atrás es cambiar a qué *snapshot* apunta la tabla. Funciona mientras no hayamos borrado los *snapshots* antiguos.

## Actividad de la sesión

Pasamos el proyecto al *lakehouse*. Cargaremos las tablas en *bronze*, veremos cómo llegan los cambios de la tienda, mantendremos los pedidos al día en *silver* y publicaremos el informe en *gold*. Después publicaremos uno equivocado a propósito y volveremos atrás.

Si un paso te lleva más de cinco minutos, abre su pista. Lo importante es entender el resultado, no escribir todo el código.

Usaremos los *namespaces* `proyecto_bronze`, `proyecto_silver` y `proyecto_gold`, para no mezclar estas tablas con las de los apuntes.

Crea el cuaderno `/workspace/notebooks/sesion-08.ipynb`. El módulo [`lago.py`](https://aitor-medrano.github.io/iabd/de/lakehouse-iceberg.html#conectando-con-el-catalogo) contiene las conexiones:

```python
import sys
sys.path.append("/workspace/iceberg")
from lago import catalogo, duckdb_lago, duckdb_retail

PROYECTO = "/workspace/notebooks/proyecto"
cat = catalogo()          # PyIceberg
con = duckdb_lago()       # DuckDB, con el catálogo adjunto como lago
con.execute(f"ATTACH '{PROYECTO}/retail_elt.duckdb' AS elt (READ_ONLY)")
```

1. Carga las seis tablas en *bronze*.

    1. Ejecuta la carga. Se añade a cada fila el momento en que se extrajo:

        ```python
        con.execute("CREATE SCHEMA IF NOT EXISTS lago.proyecto_bronze")

        for tabla in ["departments", "categories", "products",
                      "customers", "orders", "order_items"]:
            con.execute(f"DROP TABLE IF EXISTS lago.proyecto_bronze.{tabla}")
            con.execute(f"""
                CREATE TABLE lago.proyecto_bronze.{tabla} AS
                SELECT * EXCLUDE (_dlt_load_id, _dlt_id),
                       now()::TIMESTAMP AS _ingested_at
                FROM elt.raw.{tabla}
            """)
        ```

    1. Comprueba que no se ha perdido nada: cuenta las líneas de pedido y suma sus importes. Deben ser 172.198 líneas y 34.322.619,93.

        ??? tip "Pista"
            ```python
            con.sql("""
                SELECT count(*) AS lineas,
                       sum(order_item_subtotal::DECIMAL(10,2)) AS total
                FROM lago.proyecto_bronze.order_items
            """).show()
            ```

    1. Los importes siguen siendo `DOUBLE`. ¿Los corregirías en *bronze*? Justifica la respuesta.

2. Mira qué hay detrás de una tabla.

    1. Lista los *snapshots* y los ficheros de datos de los pedidos:

        ```python
        pedidos = cat.load_table("proyecto_bronze.orders")
        pedidos.inspect.snapshots().select(["committed_at", "snapshot_id", "operation"]).to_pandas()
        ```

        ```python
        pedidos.inspect.files().select(["file_path", "record_count", "file_size_in_bytes"]).to_pandas()
        ```

    1. Busca esa misma ruta en la consola de *MinIO* (<http://localhost:9001>). ¿Qué hay en la carpeta `metadata` y qué hay en `data`?

    1. Si alguien copiara un *Parquet* más en la carpeta `data`, ¿aparecería en la tabla? ¿Y en la sesión 4, cuando leíamos la carpeta con un comodín?

3. Simula un día de actividad en la tienda: se completa el pedido 2 y entra uno nuevo.

    1. Aplica los cambios en *MySQL* y repite la extracción de los pedidos:

        ```python
        duckdb_retail(con)    # adjunta MySQL como retail

        con.execute("UPDATE retail.orders SET order_status = 'COMPLETE' WHERE order_id = 2")
        con.execute("""
            INSERT INTO retail.orders (order_id, order_date, order_customer_id, order_status)
            VALUES (68884, now()::TIMESTAMP, 1, 'PENDING')
        """)

        con.execute("""
            INSERT INTO lago.proyecto_bronze.orders
            SELECT order_id, order_date, order_customer_id, order_status, now()::TIMESTAMP
            FROM retail.orders
        """)
        ```

    1. Antes de contar las filas de `proyecto_bronze.orders`, calcula cuántas debe haber. ¿Son demasiadas o es lo que esperas de *bronze*?

    1. Consulta cómo estaba la tabla después de la primera carga:

        ```python
        pedidos = cat.load_table("proyecto_bronze.orders")
        primera = pedidos.history()[0].snapshot_id

        con.sql(f"""
            SELECT count(*) FROM lago.proyecto_bronze.orders AT (VERSION => {primera})
        """).show()
        ```

    1. Muestra las filas de los pedidos 2 y 68884:

        ```python
        con.sql("""
            SELECT * FROM lago.proyecto_bronze.orders
            WHERE order_id IN (2, 68884)
            ORDER BY order_id, _ingested_at
        """).show()
        ```

        ¿Podrías saber en qué momento se completó el pedido 2? Compara con lo que ocurría en la [sesión 5](sesion-05.md#actividad-de-la-sesion), cuando cada carga sustituía a la anterior.

4. Mantén en *silver* una sola fila por pedido.

    1. Crea la tabla con el estado de la primera carga y nombres más claros:

        ```python
        con.execute("CREATE SCHEMA IF NOT EXISTS lago.proyecto_silver")
        con.execute("DROP TABLE IF EXISTS lago.proyecto_silver.pedidos")
        con.execute(f"""
            CREATE TABLE lago.proyecto_silver.pedidos AS
            SELECT order_id AS pedido_id, order_date::DATE AS fecha,
                   order_customer_id AS cliente_id, order_status AS estado
            FROM lago.proyecto_bronze.orders AT (VERSION => {primera})
        """)
        ```

    1. Completa la consulta que devuelve la última versión de cada pedido que hay en *bronze*, y comprueba que no repite ninguno. Las dos cuentas deben dar 68.884:

        ```python
        ULTIMA = """
            SELECT order_id AS pedido_id, order_date::DATE AS fecha,
                   order_customer_id AS cliente_id, order_status AS estado
            FROM lago.proyecto_bronze.orders
            QUALIFY row_number() OVER (PARTITION BY ... ORDER BY ...) = 1
        """
        con.sql(f"SELECT count(*) AS filas, count(DISTINCT pedido_id) AS pedidos FROM ({ULTIMA})").show()
        ```

        ??? tip "Pista"
            Hay que numerar las versiones de cada pedido, de la más reciente a la más antigua:

            ```sql
            QUALIFY row_number() OVER (PARTITION BY order_id ORDER BY _ingested_at DESC) = 1
            ```

    1. Completa el `MERGE` y ejecútalo. Solo hay que actualizar los pedidos cuyo estado ha cambiado. ¿Cuántas filas ha modificado?

        ```python
        MERGE = f"""
            MERGE INTO lago.proyecto_silver.pedidos AS s
            USING ({ULTIMA}) AS b
            ON ...
            WHEN MATCHED AND ... THEN
                UPDATE SET estado = b.estado
            WHEN NOT MATCHED THEN
                INSERT (pedido_id, fecha, cliente_id, estado)
                VALUES (b.pedido_id, b.fecha, b.cliente_id, b.estado)
        """
        con.execute(MERGE).fetchall()
        ```

        ??? tip "Pista"
            Se unen por `s.pedido_id = b.pedido_id`, y la condición para actualizar es `s.estado <> b.estado`.

    1. Ejecútalo otra vez. ¿Qué debe devolver si es idempotente?

    1. Lista los ficheros de la tabla. ¿Se ha reescrito el fichero grande para cambiar un pedido?

        ```python
        con.sql("""
            SELECT content, record_count
            FROM iceberg_metadata(lago.proyecto_silver.pedidos)
        """).show()
        ```

5. Publica el informe en *gold*.

    1. Crea la tabla y una función que sustituya su contenido dentro de una transacción. Completa la consulta con las tablas de *bronze* y `proyecto_silver.pedidos`:

        ```python
        con.execute("CREATE SCHEMA IF NOT EXISTS lago.proyecto_gold")
        con.execute("DROP TABLE IF EXISTS lago.proyecto_gold.ingresos_por_departamento")
        con.execute("""
            CREATE TABLE lago.proyecto_gold.ingresos_por_departamento (
                departamento VARCHAR, ingresos DECIMAL(38,2))
        """)

        def publicar(filtro=""):
            con.execute("BEGIN")
            con.execute("DELETE FROM lago.proyecto_gold.ingresos_por_departamento")
            con.execute(f"""
                INSERT INTO lago.proyecto_gold.ingresos_por_departamento
                SELECT d.department_name AS departamento,
                       ... AS ingresos
                FROM lago.proyecto_bronze.order_items i
                JOIN lago.proyecto_silver.pedidos o ON o.pedido_id = i.order_item_order_id
                ...
                {filtro}
                GROUP BY ALL
            """)
            con.execute("COMMIT")

        publicar()
        ```

        ??? tip "Pista"
            Las combinaciones que faltan son las de siempre, con las tablas de *bronze*:

            ```sql
            JOIN lago.proyecto_bronze.products p    ON p.product_id = i.order_item_product_id
            JOIN lago.proyecto_bronze.categories c  ON c.category_id = p.product_category_id
            JOIN lago.proyecto_bronze.departments d ON d.department_id = c.category_department_id
            ```

            El importe se corrige al sumarlo: `sum(i.order_item_subtotal::DECIMAL(10,2))`.

    1. Compáralo con la referencia. No debe quedar ninguna fila:

        ```python
        def diferencias():
            con.sql(f"""
                SELECT departamento, ingresos FROM lago.proyecto_gold.ingresos_por_departamento
                EXCEPT
                FROM '{PROYECTO}/referencia.parquet'
            """).show()

        diferencias()
        ```

    1. Anota el identificador de esta versión, que es la buena:

        ```python
        gold = cat.load_table("proyecto_gold.ingresos_por_departamento")
        buena = gold.current_snapshot().snapshot_id
        ```

6. Publica un informe equivocado y arréglalo.

    1. Alguien decide que solo cuentan los pedidos completados y publica sin avisar. Ejecuta `publicar("WHERE o.estado = 'COMPLETE'")` y vuelve a llamar a `diferencias()`.

    1. Vuelve a la versión buena y compruébalo:

        ```python
        gold = cat.load_table("proyecto_gold.ingresos_por_departamento")
        gold.manage_snapshots().rollback_to_snapshot(buena).commit()
        diferencias()
        ```

    1. ¿Ha desaparecido la versión equivocada? Búscala en los *snapshots* de la tabla, como hiciste en el paso 2. ¿Para qué podría servirte conservarla?

    1. ¿Qué habría pasado con el fichero que publicábamos en la sesión 7? ¿Qué habrías tenido que hacer para recuperar el informe bueno?

7. Amplía la ficha del origen en una celda *Markdown*:
    - Qué guarda cada capa del proyecto y qué tablas tiene ahora.
    - Durante cuánto tiempo conservarías los *snapshots* y qué perderías al borrarlos.
    - Qué ventajas ha tenido pasar de ficheros a tablas *Iceberg* con este volumen de datos, y qué coste.

!!! abstract "Para ir más allá"
    - Añade a `proyecto_silver.pedidos` una columna `canal` y comprueba qué devuelven los pedidos antiguos. ¿Se ha reescrito algún fichero?
    - Pon a la versión buena del informe un *tag* con el nombre `cierre_enero`. ¿En qué se diferencia de apuntar su identificador?

!!! example "¿Y con IA? (opcional, 15-20 min)"
    Decide qué permisos darías en el catálogo a un agente que consulta los datos. Está en la cápsula [Qué permisos le doy a un agente](../ia/sesion-08.md).

## En tu aula

!!! tip "Traslado al aula"
    - RA y CE: RABDA.3 (CEBDA.3a y CEBDA.3b) y RABDA.1 (CEBDA.1c y CEBDA.1d).
    - Secuenciación: con el alumnado, la sesión completa ocupa unas 5 h. Los conceptos se entienden mejor si abren la carpeta de la tabla en *MinIO* antes y después de cada cambio. Si hay que recortar, el caso 3 puede quedar como ampliación.
    - Actividades para el alumnado: las de [Lakehouse con Iceberg](https://aitor-medrano.github.io/iabd/de/lakehouse-iceberg.html#actividades). La publicación equivocada del punto 6 también funciona por parejas: una persona estropea la tabla y la otra tiene que averiguar qué ha pasado y recuperarla.

    Errores típicos:

    - Decir que *Iceberg* sustituye a *Parquet*. Los datos siguen en ficheros *Parquet*.
    - Leer directamente la carpeta `data` y contar filas que ya se habían borrado.
    - Pasar al `MERGE` todo *bronze*, con varias versiones de cada pedido. No falla, pero el resultado puede ser incorrecto.
    - Volver a arrancar el *stack* a mitad de la actividad. *MySQL* recupera sus datos originales y la siguiente extracción deshace los cambios.
    - Seguir usando el objeto de *PyIceberg* que se cargó antes de que otro motor escribiera. Hay que volver a llamar a `load_table`.

    Para cerrar la semana 4, elige una de las actividades de estas dos sesiones, adáptala a tu módulo y anota qué RA y CE evaluarías con ella.

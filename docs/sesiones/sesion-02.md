---
title: "Sesión 2. SQL analítico con DuckDB"
description: "DuckDB como motor analítico: SQL amigable, agregaciones, funciones de ventana y validación de consultas generadas con IA"
---

# Sesión 2. SQL analítico con DuckDB

En esta sesión respondemos preguntas de negocio sobre `retail_db` con *DuckDB*. La pregunta principal, los ingresos por departamento, volverá a aparecer cuando transformemos los datos con *dbt* y con *Spark*.

## Objetivos

Al terminar la sesión, serás capaz de:

- Consultar ficheros con DuckDB sin importarlos antes.
- Combinar y agregar tablas aprovechando el SQL amigable de DuckDB.
- Decidir cuándo una pregunta necesita `GROUP BY` y cuándo una función de ventana.
- Guardar el resultado de una consulta para usarlo como referencia.
- Validar una consulta generada con un asistente de IA contra un resultado conocido.

## Dónde estamos

<figure markdown="1">
  <picture>
    <source media="(max-width: 600px)" srcset="../images/02ciclo-dato-movil.svg">
    <img src="../images/02ciclo-dato.svg" alt="Ciclo del dato del curso, con la parte de esta sesión resaltada: Análisis">
  </picture>
  <figcaption>En color, lo que trabajamos hoy. En tono suave, lo que ya hemos visto. En gris, lo que veremos más adelante.</figcaption>
</figure>

## Plan de la sesión

Igual que en la sesión anterior, hay un bloque de teoría, una actividad y un bloque de traslado al aula. La actividad continúa el proyecto del curso, y se hace en un cuaderno *Jupyter* nuevo, dentro de `/workspace/notebooks`.

La sesión está planificada para 3h de duración, con tiempo para la lectura y la propuesta de actividad. Los bloques suman 2 h y 40 min, y el resto queda de margen.

| Tiempo | Qué hacemos |
| --- | --- |
| 40 min | DuckDB: cuándo basta con él, carga de datos y SQL amigable |
| 30 min | Agrupar y combinar: agregaciones y CTE |
| 30 min | Funciones de ventana: *ranking* y desplazamiento |
| 60 min | Actividad |

La cápsula [¿Y con IA?](../ia/sesion-02.md) es opcional y no cuenta en las 3 h.

## Antes de empezar

Usamos la misma receta que en la sesión 1:

```bash
docker compose --profile fuentes up -d
```

Para la actividad necesitas los seis ficheros *Parquet* que guardaste en la [actividad de la sesión 1](sesion-01.md#actividad-de-la-sesion). Deben estar en `/workspace/notebooks/proyecto`.

## Orden de lectura

Igual que en la sesión 1, la columna "En la sesión" indica los apartados que se van a leer y comentar, y la columna "Para profundizar", los que conviene leer después. En la columna "Cuaderno" tienes todo el código de los apuntes, para seguir la sesión sin copiar y pegar.

Comenzaremos con un caso que no cabe en una hoja de cálculo, para entender qué aporta *DuckDB* y cuándo basta con él. A continuación, veremos cómo carga datos desde ficheros y desde *MySQL*, que es lo que hicimos en la sesión anterior, cómo guarda las tablas en disco y qué atajos añade a SQL. Con esa base, combinaremos y agregaremos tablas, comprobando siempre qué le ocurre al número de filas, y ordenaremos las consultas largas mediante CTE. Finalmente, pasaremos a las funciones de ventana, que permiten comparar cada fila con su grupo sin perder el detalle.

Todas las lecturas de la sesión están en la misma página de los apuntes, [SQL analítico](https://aitor-medrano.github.io/iabd/de/sql-analitico.html). Cada fila de la tabla es uno de los bloques del [plan de la sesión](#plan-de-la-sesion), con los apartados que le corresponden:

| Bloque | En la sesión | Para profundizar | Cuaderno |
| --- | --- | --- | --- |
| DuckDB: cuándo basta con él, carga de datos y SQL amigable (40 min) | [Caso 0: cuando los datos no caben en Excel](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#caso-0-cuando-los-datos-no-caben-en-excel), completo<br>[DuckDB](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#duckdb): [primeros pasos](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#primeros-pasos), [cargando datos](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#cargando-datos), [guardando datos](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#guardando-datos) y [SQL amigable](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#sql-amigable) | [Cuando la detección automática no basta](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#cuando-la-deteccion-automatica-no-basta), [expresiones más cómodas](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#expresiones-mas-comodas), con su autoevaluación, y [manejando ficheros grandes](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#manejando-ficheros-grandes) | [sql-analitico.ipynb](https://aitor-medrano.github.io/iabd/de/jupyter/sql-analitico.ipynb) |
| Agrupar y combinar: agregaciones y CTE (30 min) | [Nivel 2: agrupar y combinar](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#nivel-2-agrupar-y-combinar): [combinaciones y agregaciones](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#combinaciones-y-agregaciones) y [CTE](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#cte) | [Agregaciones multinivel](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#agregaciones-multinivel) y [pivotar](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#pivotar) | El mismo |
| Funciones de ventana: *ranking* y desplazamiento (30 min) | [Nivel 3: funciones de ventana](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#nivel-3-funciones-de-ventana): [sintaxis](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#sintaxis), [funciones de *ranking*](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#funciones-de-ranking) y [desplazamiento](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#desplazamiento) | [Agregados como ventana](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#agregados-como-ventana) y [caso 1: analítica de ventas](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#caso-1-analitica-de-ventas) | El mismo |

Los elementos más importantes vienen resumidos en las [diapositivas de la sesión](../slides/slides-02.pdf). Conviene leerlas después de la sesión para repasar los conceptos.

<iframe src="../slides/slides-02.pdf#navpanes=0&view=FitH"
        title="Diapositivas de la sesión 2" loading="lazy"
        style="width: 100%; aspect-ratio: 16 / 10; border: 0;"></iframe>

## Ideas clave

1. DuckDB se ejecuta dentro de nuestro proceso, sin servidor. Es a la analítica lo que SQLite a las aplicaciones.
2. Un fichero CSV, JSON o Parquet se consulta como si fuera una tabla.
3. `GROUP BY` reduce las filas. Una función de ventana calcula sobre un grupo sin perder el detalle.
4. `GROUP BY ALL`, `EXCLUDE` y `QUALIFY` acortan las consultas, pero no todos los motores los admiten.
5. Antes de dar por buena una agregación, comprobamos que cuadra con el total.
6. Una consulta generada con IA puede ejecutarse sin errores y estar mal. Hay que validarla con un resultado conocido.

## Actividad de la sesión

Continuamos el proyecto del curso. En la sesión 1 conocimos los orígenes y guardamos una primera copia. Ahora respondemos a la pregunta que nos acompañará hasta el final: ¿cuánto ingresa cada departamento?

Si un paso te lleva más de cinco minutos, abre su pista. Lo importante es entender el resultado, no escribir todo el código.

Crea el cuaderno `/workspace/notebooks/sesion-02.ipynb` y carga los ficheros en una base de datos persistente. Es el momento de corregir el tipo de los importes, que dejamos pendiente:

```python
import duckdb

PROYECTO = "/workspace/notebooks/proyecto"
con = duckdb.connect(f"{PROYECTO}/retail.duckdb")

for tabla in ["departments", "categories", "products",
              "customers", "orders", "order_items"]:
    con.sql(f"""
        CREATE OR REPLACE TABLE {tabla} AS
        FROM '{PROYECTO}/{tabla}.parquet'
    """)

for tabla, columna in [("products", "product_price"),
                       ("order_items", "order_item_subtotal"),
                       ("order_items", "order_item_product_price")]:
    con.sql(f"ALTER TABLE {tabla} ALTER {columna} TYPE DECIMAL(10,2)")
```

1. Calcula los ingresos por departamento y guárdalos en una tabla llamada `referencia`, con las columnas `departamento` e `ingresos`. Tendrás que combinar cuatro tablas. Al final del bloque tienes el resultado que deberías obtener:

    ```python
    con.sql("""
        CREATE OR REPLACE TABLE referencia AS
        ...
    """)
    con.sql("FROM referencia ORDER BY ingresos DESC").show()
    # ┌──────────────┬───────────────┐
    # │ departamento │   ingresos    │
    # │   varchar    │ decimal(38,2) │
    # ├──────────────┼───────────────┤
    # │ Fan Shop     │   17107765.88 │
    # │ Apparel      │    7323700.20 │
    # │ Golf         │    4609028.22 │
    # │ Footwear     │    4006498.77 │
    # │ Outdoors     │     995582.72 │
    # │ Fitness      │     280044.14 │
    # └──────────────┴───────────────┘
    ```

    ??? tip "Pista"
        Cada línea de pedido tiene un producto, cada producto una categoría y cada categoría un departamento. Completa las dos combinaciones que faltan:

        ```sql
        SELECT d.department_name AS departamento,
               sum(oi.order_item_subtotal) AS ingresos
        FROM order_items oi
        JOIN products p    ON p.product_id = oi.order_item_product_id
        JOIN categories c  ON ...
        JOIN departments d ON ...
        GROUP BY ALL
        ```

2. Antes de dar por bueno el resultado, comprueba que la suma de todos los departamentos coincide con el total de `order_items`.

    1. ¿Coinciden? ¿Por qué?

        ??? tip "Pista"
            ```python
            con.sql("""
                SELECT (SELECT sum(ingresos) FROM referencia)             AS suma_departamentos,
                       (SELECT sum(order_item_subtotal) FROM order_items) AS total_lineas
            """).show()
            ```

    1. En la sesión 1 vimos que hay productos con una categoría que no existe. ¿Por qué no han afectado al total?

        ??? tip "Pista"
            Comprueba si se ha vendido alguno:

            ```python
            con.sql("""
                SELECT count(DISTINCT p.product_id) AS productos_sin_departamento,
                       count(oi.order_item_id)      AS lineas_vendidas
                FROM products p
                LEFT JOIN categories c   ON c.category_id = p.product_category_id
                LEFT JOIN departments d  ON d.department_id = c.category_department_id
                LEFT JOIN order_items oi ON oi.order_item_product_id = p.product_id
                WHERE d.department_id IS NULL
            """).show()
            ```

    1. ¿Qué pasaría si mañana se vendiera uno de esos productos? ¿Preferirías que la consulta lo descartara o que lo mostrara aparte? Justifica la respuesta.

3. Guarda la referencia en un fichero y muestra su contenido. En las próximas sesiones cambiaremos de herramienta varias veces, y siempre comprobaremos que el resultado es este:

    ```python
    con.sql(f"COPY referencia TO '{PROYECTO}/referencia.parquet'")
    con.sql(f"SELECT count(*) AS filas, sum(ingresos) AS total FROM '{PROYECTO}/referencia.parquet'").show()
    ```

4. Obtén los tres clientes con más ingresos mediante `rank()` y `QUALIFY`. ¿Obtendrías lo mismo con `ORDER BY` y `LIMIT 3`? ¿En qué caso no?

    !!! tip "Agrupa antes en una CTE"
        DuckDB todavía no permite combinar `QUALIFY` con `GROUP BY ALL` en la misma consulta. Calcula primero los ingresos por cliente en una CTE y aplica el *ranking* después.

    ??? tip "Pista"
        ```sql
        WITH por_cliente AS (
            SELECT o.order_customer_id AS cliente,
                   sum(oi.order_item_subtotal) AS ingresos
            FROM orders o
            JOIN order_items oi ON oi.order_item_order_id = o.order_id
            GROUP BY ALL
        )
        SELECT rank() OVER (ORDER BY ...) AS puesto, cliente, ingresos
        FROM por_cliente
        QUALIFY ...
        ORDER BY puesto
        ```

5. Amplía la ficha del origen en una celda *Markdown*:
    - Qué hemos contado como ingreso. ¿Incluye los pedidos cancelados?
    - Qué correcciones hemos aplicado a los datos en crudo.

!!! abstract "Para ir más allá"
    - Muestra `referencia` con el porcentaje que supone cada departamento sobre el total, con una única consulta y sin escribir el total a mano.

        ```sql
        -- ┌──────────────┬───────────────┬────────────┐
        -- │ departamento │   ingresos    │ porcentaje │
        -- │   varchar    │ decimal(38,2) │   double   │
        -- ├──────────────┼───────────────┼────────────┤
        -- │ Fan Shop     │   17107765.88 │       49.8 │
        -- │ Apparel      │    7323700.20 │       21.3 │
        -- │ Golf         │    4609028.22 │       13.4 │
        -- │ Footwear     │    4006498.77 │       11.7 │
        -- │ Outdoors     │     995582.72 │        2.9 │
        -- │ Fitness      │     280044.14 │        0.8 │
        -- └──────────────┴───────────────┴────────────┘
        ```

    - ¿Cuántos productos del catálogo no se han vendido nunca?

        ```sql
        -- ┌────────────┬──────────┐
        -- │ sin_ventas │ catalogo │
        -- │   int64    │  int64   │
        -- ├────────────┼──────────┤
        -- │       1245 │     1345 │
        -- └────────────┴──────────┘
        ```

!!! example "¿Y con IA? (opcional, 15-20 min)"
    Pide a un asistente la evolución mensual de los ingresos y averigua qué pedidos ha contado como venta. Está en la cápsula [Preguntar a los datos en lenguaje natural](../ia/sesion-02.md).

## En tu aula

!!! tip "Traslado al aula"
    - RA y CE: RASBD.3 (CESBD.3a).
    - Secuenciación: con el alumnado, SQL analítico ocupa unas 8 h. Los tres niveles de los apuntes (fila a fila, agrupar y ventanas) marcan el orden.
    - Actividades para el alumnado: las de [SQL analítico](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#actividades), que usan un conjunto de datos distinto.

    Errores típicos:

    - Contar pedidos después de combinarlos con sus líneas, sin `DISTINCT`.
    - Filtrar una función de ventana en el `WHERE`.
    - Usar `LAG` sin `ORDER BY` dentro de la ventana.
    - Entregar una consulta generada con IA sin haberla contrastado.

    (opcional) Para cerrar la semana 1, elige una de las actividades de estas dos sesiones, adáptala a tu módulo y anota qué RA y CE evaluarías con ella.
